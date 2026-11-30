"""Meal-plan generation: builds the planning context from the DB, filters recipes, runs the optimizer,
recomputes the basket with the pricing engine (single source of truth for money), explains failures,
and persists the plan + shopping list.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from datetime import date, timedelta
from decimal import ROUND_HALF_UP, Decimal

from sqlalchemy import and_, or_, select
from sqlalchemy.orm import Session, selectinload

from app.core import clock
from app.core.config import get_settings
from app.core.errors import AppError
from app.core.text import normalize
from app.models import (
    Allergen,
    Budget,
    ExcludedIngredient,
    FavoriteRecipe,
    Household,
    KitchenEquipment,
    MealPlan,
    MealPlanItem,
    MemberAllergy,
    NutritionGoal,
    PantryItem,
    Product,
    ProductOffer,
    Store,
    User,
    UserEquipment,
    UserLoyaltyProgram,
    UserStore,
)
from app.optimizer.model import MODES, OptimizerInput, PantryStock, Slot, greedy_solution, solve
from app.services.catalog import load_ingredients, load_recipes
from app.services.domain import IngredientData, RecipeData
from app.services.imports import AUTO_MATCH_MIN_CONFIDENCE
from app.services.nutrition import recipe_nutrition_per_serving
from app.services.pricing import (
    CONFIRMED_CONFIDENCE,
    OfferSpec,
    PriceQuote,
    PromoSpec,
    ShopperContext,
    apply_basket_thresholds,
    offer_is_valid,
    quote,
)
from app.services.recipe_filter import Constraints, FilterResult, filter_recipe

MEAL_ORDER = ["breakfast", "second_breakfast", "lunch", "afternoon_snack", "dinner", "snack"]
# Share of daily energy per meal (approximate, transparent; documented in MEAL_OPTIMIZER.md).
MEAL_SHARE = {"breakfast": 25, "second_breakfast": 10, "lunch": 35, "afternoon_snack": 10, "dinner": 25, "snack": 5}
STYLE_TAGS = {
    "quick": "quick",
    "one_pan": "one_pan",
    "minimal_dishes": "minimal_dishes",
    "batch_cooking": "batch",
    "family": "family",
    "classic": "classic",
    "more_veg": "more_veg",
    "more_fiber": "high_fiber",
    "restaurant": "restaurant",
    "takeaway": "takeaway",
    "budget": "budget",
}
TIME_CAPS = {"under_15": 15, "under_30": 30, "under_60": 60}
STYLE_REWARD_GR = 150
FAVORITE_REWARD_GR = 250
EXPIRING_DAYS = 3


class StageTimer:
    """Measures the real duration of planning stages (shown on the generation screen)."""

    def __init__(self):
        import time

        self._time = time.perf_counter
        self._last = self._time()
        self.stages: list[dict] = []

    def mark(self, code: str, **info) -> None:
        now = self._time()
        self.stages.append({"code": code, "ms": round((now - self._last) * 1000), **info})
        self._last = now


class PlanningError(AppError):
    status_code = 422
    code = "planning_failed"


@dataclass
class PlanningContext:
    user: User
    household: Household
    lang: str
    mode: str
    constraints: Constraints
    portions_pct: int
    meal_types: list[str]
    plan_days: list[int]
    cook_days: list[int]
    styles: list[str]
    diet_preferences: list[str]
    store_ids: list[int]
    stores_without_data: list[str]
    shopper: ShopperContext
    budget_grosze: int | None
    budget_info: dict
    enforce_budget: bool
    max_stores: int | None
    pantry: dict[int, PantryStock]
    pantry_unknown_qty: set[int]
    offers: dict[int, list[OfferSpec]]
    daily_kcal_target: int | None
    daily_protein_target: int | None
    favorites: set[int]
    ingredients: dict[int, IngredientData] = field(default_factory=dict)
    recipes: dict[int, RecipeData] = field(default_factory=dict)


def week_monday(d: date) -> date:
    return d - timedelta(days=d.weekday())


def weekly_budget(amount: int, period: str, n_days: int) -> int:
    """Convert a budget to the plan horizon (one week of selected days). Integer grosze, rounded down."""
    if period == "day":
        return amount * n_days
    if period == "week":
        return amount
    if period == "two_weeks":
        return amount // 2
    if period == "month":
        return amount * 7 // 30
    raise ValueError(period)


def _offers_for(
    db: Session, store_ids: list[int], ingredients: dict[int, IngredientData], shopper: ShopperContext
) -> dict[int, list[OfferSpec]]:
    q = (
        select(ProductOffer)
        .join(Product, Product.id == ProductOffer.product_id)
        .options(selectinload(ProductOffer.promotions), selectinload(ProductOffer.product))
        .where(
            ProductOffer.is_active.is_(True),
            ProductOffer.store_id.in_(store_ids),
            Product.ingredient_id.isnot(None),
            or_(
                Product.match_status == "confirmed",
                and_(Product.match_status == "auto", Product.match_confidence >= AUTO_MATCH_MIN_CONFIDENCE),
            ),
        )
    )
    out: dict[int, list[OfferSpec]] = {}
    for o in db.scalars(q):
        ing = ingredients.get(o.product.ingredient_id)
        if ing is None or o.product.package_unit != ing.base_unit:
            continue
        spec = OfferSpec(
            id=o.id,
            store_id=o.store_id,
            product_id=o.product_id,
            ingredient_id=ing.id,
            product_name=o.product.name,
            package_quantity=o.product.package_quantity,
            regular_price_grosze=o.regular_price_grosze,
            confidence=o.confidence,
            fetched_at=o.fetched_at,
            valid_from=o.valid_from,
            valid_to=o.valid_to,
            region=o.region,
            promotions=tuple(
                PromoSpec(
                    id=p.id,
                    kind=p.kind,
                    params=p.params,
                    valid_from=p.valid_from,
                    valid_to=p.valid_to,
                    requires_loyalty_program_id=p.requires_loyalty_program_id,
                    requires_coupon_activation=p.requires_coupon_activation,
                    min_qty=p.min_qty,
                    max_qty=p.max_qty,
                    days_of_week=tuple(p.days_of_week) if p.days_of_week is not None else None,
                    region=p.region,
                    min_basket_grosze=p.min_basket_grosze,
                    description=p.description,
                    confidence=p.confidence,
                )
                for p in o.promotions
            ),
        )
        if offer_is_valid(spec, shopper):
            out.setdefault(ing.id, []).append(spec)
    return prefer_real_prices(out)


SOURCE_RANK = {"demo": 0, "estimated": 0, "user_observed": 1, "manual": 2, "live": 2, "my_price": 3}


def prefer_real_prices(offers: dict[int, list[OfferSpec]]) -> dict[int, list[OfferSpec]]:
    """Per store+ingredient keep only offers from the best available source:
    user's own paid price > official/licensed (live, manual) > crowd observations > demo."""
    out: dict[int, list[OfferSpec]] = {}
    for iid, lst in offers.items():
        best: dict[int, int] = {}
        for o in lst:
            best[o.store_id] = max(best.get(o.store_id, -1), SOURCE_RANK.get(o.confidence, 0))
        kept = [o for o in lst if SOURCE_RANK.get(o.confidence, 0) == best[o.store_id]]
        out[iid] = sorted(kept, key=lambda s: s.id)  # deterministic order
    return out


def build_context(
    db: Session, user: User, household: Household, week_start: date, mode: str | None = None, lang: str | None = None
) -> PlanningContext:
    prefs = user.preferences
    lang = lang or user.language
    mode = mode or prefs.optimization_mode
    if mode not in MODES:
        raise PlanningError(f"Unknown optimization mode '{mode}'", code="invalid_mode")
    today = clock.today()
    ingredients = load_ingredients(db, lang)

    members = household.members
    member_ids = [m.id for m in members]
    portions = sum(m.portion_pct for m in members) or 100
    allergen_codes = {a.id: a.code for a in db.scalars(select(Allergen))}
    allergies: dict[str, bool] = {}
    for a in db.scalars(select(MemberAllergy).where(MemberAllergy.member_id.in_(member_ids))):
        code = allergen_codes[a.allergen_id]
        allergies[code] = allergies.get(code, False) or a.avoid_traces
    excluded = frozenset(
        e.ingredient_id
        for e in db.scalars(select(ExcludedIngredient).where(ExcludedIngredient.member_id.in_(member_ids)))
    )
    # Custom allergens (health data) and free-text dislikes ("dislike:<text>" preferences) are both matched
    # as keywords against ingredient names in all languages.
    keywords = [k for m in members for k in (m.custom_allergens or [])]
    keywords += [p.split(":", 1)[1] for m in members for p in (m.preferences or []) if p.startswith("dislike:")]
    custom = tuple(sorted({normalize(k) for k in keywords if k.strip()}))
    avoid_spicy = any("no_spicy" in (m.preferences or []) for m in members)

    owned = [ue.equipment_code for ue in db.scalars(select(UserEquipment).where(UserEquipment.user_id == user.id))]
    eq_rows = {e.code: e for e in db.scalars(select(KitchenEquipment))}
    caps = set(owned)
    for code in owned:
        if code in eq_rows:
            caps.update(eq_rows[code].provides or [])

    styles = list(prefs.cooking_styles or [])
    caps_time = [TIME_CAPS[s] for s in styles if s in TIME_CAPS]
    if prefs.max_total_minutes:
        caps_time.append(prefs.max_total_minutes)
    constraints = Constraints(
        allergens=allergies,
        custom_allergen_keywords=custom,
        excluded_ingredient_ids=excluded,
        avoid_spicy=avoid_spicy,
        diet_type=prefs.diet_type,
        capabilities=frozenset(caps),
        max_total_minutes=min(caps_time) if caps_time else None,
    )

    selected = [us.store_id for us in db.scalars(select(UserStore).where(UserStore.user_id == user.id))]
    stores = {s.id: s for s in db.scalars(select(Store).where(Store.id.in_(selected)))} if selected else {}
    with_data = [sid for sid, s in stores.items() if s.integration_status != "none"]
    without = [s.name for sid, s in stores.items() if s.integration_status == "none"]

    progs = list(db.scalars(select(UserLoyaltyProgram).where(UserLoyaltyProgram.user_id == user.id)))
    region = None  # region-specific promotions need a verified region mapping (KNOWN_ISSUES)
    shopper = ShopperContext(
        shopping_date=max(today, week_start),
        loyalty_program_ids=frozenset(p.loyalty_program_id for p in progs),
        coupon_program_ids=frozenset(p.loyalty_program_id for p in progs if p.activates_coupons),
        region=region,
    )

    plan_days = sorted(set(prefs.plan_days or []))
    budget = db.scalar(select(Budget).where(Budget.user_id == user.id))
    budget_grosze = weekly_budget(budget.amount_grosze, budget.period, len(plan_days)) if budget else None
    budget_info = (
        {
            "amount_grosze": budget.amount_grosze,
            "period": budget.period,
            "plan_budget_grosze": budget_grosze,
            "plan_days": len(plan_days),
        }
        if budget
        else {}
    )

    pantry: dict[int, PantryStock] = {}
    unknown: set[int] = set()
    acc: dict[int, list] = {}
    for p in db.scalars(
        select(PantryItem).where(PantryItem.household_id == household.id, PantryItem.ingredient_id.isnot(None))
    ):
        if p.expires_on is not None and p.expires_on < today:
            continue  # expired stock never counts as usable
        ing = ingredients.get(p.ingredient_id)
        if ing is None or p.unit != ing.base_unit:
            continue
        if not p.quantity_known or p.quantity is None:
            unknown.add(p.ingredient_id)
            continue
        if p.quantity <= 0:
            continue
        a = acc.setdefault(p.ingredient_id, [Decimal(0), False])
        a[0] += p.quantity
        a[1] = a[1] or (p.expires_on is not None and p.expires_on <= today + timedelta(days=EXPIRING_DAYS))
    for iid, (qty, exp) in acc.items():
        pantry[iid] = PantryStock(iid, qty, exp)

    goal = db.scalar(select(NutritionGoal).where(NutritionGoal.user_id == user.id))
    share = min(100, sum(MEAL_SHARE.get(m, 0) for m in prefs.meal_types or []))
    kcal_t = int(goal.kcal * share / 100) if goal and goal.mode != "none" and goal.kcal else None
    prot_t = int(goal.protein_g * share / 100) if goal and goal.mode != "none" and goal.protein_g else None

    favorites = set(db.scalars(select(FavoriteRecipe.recipe_id).where(FavoriteRecipe.user_id == user.id)))
    weights, forced_max = MODES[mode]
    max_stores = forced_max or prefs.max_stores

    ctx = PlanningContext(
        user=user,
        household=household,
        lang=lang,
        mode=mode,
        constraints=constraints,
        portions_pct=portions,
        meal_types=[m for m in MEAL_ORDER if m in (prefs.meal_types or [])],
        plan_days=plan_days,
        cook_days=sorted(set(prefs.cook_days or [])) or plan_days,
        styles=styles,
        diet_preferences=list(prefs.diet_preferences or []),
        store_ids=with_data,
        stores_without_data=without,
        shopper=shopper,
        budget_grosze=budget_grosze,
        budget_info=budget_info,
        enforce_budget=not prefs.allow_over_budget,
        max_stores=max_stores,
        pantry=pantry,
        pantry_unknown_qty=unknown,
        offers={},
        daily_kcal_target=kcal_t,
        daily_protein_target=prot_t,
        favorites=favorites,
        ingredients=ingredients,
    )
    ctx.offers = _offers_for(db, with_data, ingredients, shopper) if with_data else {}
    ctx.recipes = load_recipes(db, lang)
    return ctx


@dataclass
class SlotMeta:
    slot: Slot
    gap_days: int


def build_slots(
    ctx: PlanningContext,
    week_start: date,
    eligible: dict[int, FilterResult],
    locked: dict[tuple[date, str], int] | None = None,
    excluded: dict[tuple[date, str], set[int]] | None = None,
    portions: dict[tuple[date, str], int] | None = None,
) -> list[SlotMeta]:
    locked, excluded, portions = locked or {}, excluded or {}, portions or {}
    metas: list[SlotMeta] = []
    key = 0
    for wd in ctx.plan_days:
        day = week_start + timedelta(days=wd)
        gap = 0
        if wd not in ctx.cook_days:
            gap = next((g for g in range(1, 7) if (wd - g) % 7 in ctx.cook_days), 0)
        for _order, meal in enumerate(ctx.meal_types):
            cands = []
            for rid, fr in eligible.items():
                r = fr.recipe
                if meal not in r.meal_types or rid in excluded.get((day, meal), set()):
                    continue
                if gap and not ((r.fridge_days or 0) >= gap or r.freezable):
                    continue
                cands.append(rid)
            cands.sort()
            metas.append(
                SlotMeta(
                    Slot(
                        key,
                        day,
                        meal,
                        portions.get((day, meal), ctx.portions_pct),
                        tuple(cands),
                        locked.get((day, meal)),
                        day - timedelta(days=gap),
                    ),
                    gap,
                )
            )
            key += 1
    return metas


def _rewards(ctx: PlanningContext, nutrition: dict[int, tuple[int, int, Decimal]]) -> dict[int, int]:
    wanted = {STYLE_TAGS[s] for s in ctx.styles if s in STYLE_TAGS}
    out = {}
    for rid, r in ctx.recipes.items():
        score = STYLE_REWARD_GR * len(wanted & set(r.tags))
        if rid in ctx.favorites:
            score += FAVORITE_REWARD_GR
        _, protein, carbs = nutrition.get(rid, (0, 0, Decimal(0)))
        if "high_protein" in ctx.diet_preferences and protein >= 25:
            score += 300
        if "low_carb" in ctx.diet_preferences and carbs <= 35:
            score += 200
        if "more_veg" in ctx.diet_preferences and "more_veg" in r.tags:
            score += 200
        if score:
            out[rid] = score
    return out


def _exclusion_summary(results: list[FilterResult]) -> dict[str, int]:
    counts: dict[str, int] = {}
    for fr in results:
        for reason in fr.reasons:
            k = reason.split(":")[0] + (
                ":" + reason.split(":")[1] if reason.startswith(("allergen:", "diet:", "equipment:")) else ""
            )
            counts[k] = counts.get(k, 0) + 1
    return dict(sorted(counts.items(), key=lambda kv: -kv[1]))


@dataclass
class PlanComputation:
    ctx: PlanningContext
    metas: list[SlotMeta]
    eligible: dict[int, FilterResult]
    assignment: dict[int, int]
    units: dict[int, int]
    pantry_used: dict[int, Decimal]
    solver_status: str
    wall_time: float
    nutrition: dict[int, object]
    gap: float | None = None
    timer: StageTimer | None = None


def compute_plan(
    db: Session,
    user: User,
    household: Household,
    week_start: date,
    mode: str | None = None,
    locked=None,
    excluded=None,
    portions=None,
) -> PlanComputation:
    s = get_settings()
    timer = StageTimer()
    ctx = build_context(db, user, household, week_start, mode)
    timer.mark("fetch_offers", offers=sum(len(v) for v in ctx.offers.values()))
    timer.mark("check_pantry", items=len(ctx.pantry) + len(ctx.pantry_unknown_qty))
    if not ctx.meal_types or not ctx.plan_days:
        raise PlanningError("Choose at least one meal type and one day.", code="nothing_to_plan")
    if not ctx.store_ids:
        raise PlanningError(
            "None of the selected stores has price data yet.",
            code="no_price_data",
            details={"stores_without_data": ctx.stores_without_data},
        )
    results = [filter_recipe(r, ctx.ingredients, ctx.constraints) for r in ctx.recipes.values()]
    eligible = {fr.recipe.id: fr for fr in results if fr.eligible}
    # Recipes needing an ingredient that can be neither bought nor taken from the pantry are dropped here
    # so that the explanation is precise.
    for rid, fr in list(eligible.items()):
        missing = [
            ri.ingredient_id
            for ri in fr.effective_ingredients
            if not ri.optional and ri.ingredient_id not in ctx.offers and ri.ingredient_id not in ctx.pantry
        ]
        if missing:
            fr.reasons.append("no_price:" + ",".join(ctx.ingredients[i].code for i in missing))
            fr.eligible = False
            del eligible[rid]

    timer.mark("filter_recipes", eligible=len(eligible), total=len(results))
    metas = build_slots(ctx, week_start, eligible, locked, excluded, portions)
    empty = [m.slot for m in metas if not m.slot.candidates and not m.slot.locked_recipe_id]
    if empty:
        raise PlanningError(
            "No recipe satisfies your constraints for some meals.",
            code="no_recipes_for_slot",
            details={
                "slots": [{"day": sl.day.isoformat(), "meal_type": sl.meal_type} for sl in empty[:10]],
                "exclusion_reasons": _exclusion_summary(results),
                "suggestions": ["add_equipment", "relax_time_limit", "add_meal_types_to_recipes", "add_stores"],
            },
        )

    nutrition = {rid: recipe_nutrition_per_serving(fr.recipe, ctx.ingredients) for rid, fr in eligible.items()}
    nut_small = {rid: (int(n.kcal), int(n.protein), n.carbs) for rid, n in nutrition.items()}
    weights, _ = MODES[ctx.mode]
    inp = OptimizerInput(
        slots=[m.slot for m in metas],
        recipe_ingredients={
            rid: tuple(ri for ri in fr.effective_ingredients if not ri.optional) for rid, fr in eligible.items()
        },
        recipe_servings={rid: fr.recipe.servings for rid, fr in eligible.items()},
        recipe_minutes={rid: fr.recipe.total_minutes for rid, fr in eligible.items()},
        ingredients=ctx.ingredients,
        offers=ctx.offers,
        pantry=ctx.pantry,
        ctx=ctx.shopper,
        budget_grosze=ctx.budget_grosze,
        enforce_budget=ctx.enforce_budget,
        max_stores=ctx.max_stores,
        weights=weights,
        recipe_rewards_gr=_rewards(ctx, nut_small),
        kcal_per_serving={r: v[0] for r, v in nut_small.items()},
        protein_per_serving={r: v[1] for r, v in nut_small.items()},
        daily_kcal_target=ctx.daily_kcal_target,
        daily_protein_target=ctx.daily_protein_target,
        time_limit_s=s.optimizer_time_limit_seconds,
        workers=s.optimizer_workers,
        max_repeats=_max_repeats(ctx, metas),
    )
    res = two_phase_solve(inp)
    if res.status not in ("optimal", "feasible", "heuristic"):
        _explain_infeasible(inp, ctx, res.status, getattr(res, "phase1", None))
    timer.mark("optimize_menu_and_basket", solver=res.status)
    return PlanComputation(
        ctx,
        metas,
        eligible,
        res.assignment,
        res.units,
        res.pantry_used,
        res.status,
        res.wall_time,
        nutrition,
        res.gap,
        timer=timer,
    )


def _max_repeats(ctx: PlanningContext, metas: list[SlotMeta]) -> int:
    """Default 2 servings of a recipe per week (3 with batch cooking); raised automatically when there are
    too few distinct candidates to fill the slots of a meal type."""
    cap = 3 if ("batch_cooking" in ctx.styles or len(ctx.cook_days) < len(ctx.plan_days)) else 2
    by_meal: dict[str, tuple[int, set]] = {}
    for m in metas:
        n, c = by_meal.get(m.slot.meal_type, (0, set()))
        by_meal[m.slot.meal_type] = (n + 1, c | set(m.slot.candidates))
    for n, cands in by_meal.values():
        if cands:
            cap = max(cap, -(-n // len(cands)))
    return cap


def two_phase_solve(inp: OptimizerInput):
    """Phase 1: minimise basket cost only (no budget) — fast, always feasible if ingredients exist, and the
    evidence for 'budget too low'. Phase 2: full objective with budget, warm-started from phase 1."""
    p1_input = OptimizerInput(
        **{
            **inp.__dict__,
            "enforce_budget": False,
            "objective": "cost_only",
            "time_limit_s": max(1.0, inp.time_limit_s * 0.35),
        }
    )
    greedy = greedy_solution(p1_input)
    p1 = solve(p1_input, hint=greedy)
    if p1.status not in ("optimal", "feasible") and greedy is not None and greedy.status == "heuristic":
        # The heuristic satisfies the phase-one constraints, which exclude the budget.
        p1 = greedy
    if p1.status not in ("optimal", "feasible", "heuristic"):
        p1.phase1 = p1
        return p1
    within_budget = not inp.enforce_budget or inp.budget_grosze is None or (p1.model_cost or 0) <= inp.budget_grosze
    p2_input = OptimizerInput(**{**inp.__dict__, "time_limit_s": max(1.0, inp.time_limit_s * 0.65)})
    p2 = solve(p2_input, hint=p1 if within_budget else None)
    if p2.status in ("optimal", "feasible"):
        p2.phase1 = p1
        return p2
    if within_budget and p2.status == "unknown":
        if p1.status != "heuristic":
            p1.status = "feasible"  # fall back to the cheapest plan found
        p1.phase1 = p1
        return p1
    p2.phase1 = p1
    return p2


def _explain_infeasible(inp: OptimizerInput, ctx: PlanningContext, status: str, phase1=None) -> None:
    if (
        phase1 is not None
        and phase1.status in ("optimal", "feasible", "heuristic")
        and inp.enforce_budget
        and inp.budget_grosze is not None
        and (phase1.model_cost or 0) > inp.budget_grosze
    ):
        raise PlanningError(
            "The budget is too low for the selected meals and constraints.",
            code="budget_too_low",
            details={
                "budget_grosze": inp.budget_grosze,
                "min_cost_grosze": phase1.model_cost,
                "min_cost_proven": phase1.status == "optimal",
                "missing_grosze": (phase1.model_cost or 0) - inp.budget_grosze,
                "suggestions": [
                    "increase_budget",
                    "fewer_meals_or_days",
                    "add_stores",
                    "use_pantry",
                    "allow_over_budget",
                ],
                "note": "Allergen and diet restrictions are never relaxed to fit the budget.",
            },
        )
    if status == "unknown":
        raise PlanningError(
            "The optimizer did not find a plan within the time limit. Try again or simplify.", code="optimizer_timeout"
        )
    if inp.enforce_budget and inp.budget_grosze is not None:
        relaxed = OptimizerInput(**{**inp.__dict__, "enforce_budget": False, "objective": "cost_only"})
        r = solve(relaxed)
        if r.status in ("optimal", "feasible"):
            raise PlanningError(
                "The budget is too low for the selected meals and constraints.",
                code="budget_too_low",
                details={
                    "budget_grosze": inp.budget_grosze,
                    "min_cost_grosze": r.model_cost,
                    "missing_grosze": (r.model_cost or 0) - inp.budget_grosze,
                    "suggestions": [
                        "increase_budget",
                        "fewer_meals_or_days",
                        "add_stores",
                        "use_pantry",
                        "allow_over_budget",
                    ],
                    "note": "Allergen and diet restrictions are never relaxed to fit the budget.",
                },
            )
    if inp.max_stores is not None:
        relaxed = OptimizerInput(
            **{**inp.__dict__, "max_stores": None, "enforce_budget": False, "objective": "cost_only"}
        )
        if solve(relaxed).status in ("optimal", "feasible"):
            raise PlanningError(
                "Not all ingredients are available within the store limit.",
                code="store_limit",
                details={"max_stores": inp.max_stores, "suggestions": ["increase_max_stores"]},
            )
    raise PlanningError(
        "No feasible plan: required ingredients are unavailable in the selected stores.",
        code="ingredients_unavailable",
        details={"suggestions": ["add_stores", "add_pantry_items"]},
    )


# --------------------------------------------------------------------------------------------- basket


def _round(d: Decimal) -> int:
    return int(d.quantize(Decimal(1), rounding=ROUND_HALF_UP))


@dataclass
class BasketLine:
    offer: OfferSpec
    quote: PriceQuote
    ingredient_id: int
    needed: Decimal  # portion of the need covered by this line (base units)


def compute_basket(comp: PlanComputation) -> tuple[dict, list[BasketLine], dict[int, int]]:
    ctx = comp.ctx
    offers_by_id = {o.id: o for lst in ctx.offers.values() for o in lst}
    lines = [(offers_by_id[oid], quote(offers_by_id[oid], n, ctx.shopper)) for oid, n in sorted(comp.units.items())]
    lines = apply_basket_thresholds(lines, ctx.shopper)

    # exact needs per ingredient and per slot
    need_total: dict[int, Decimal] = {}
    need_slot: dict[tuple[int, int], Decimal] = {}
    for meta in comp.metas:
        rid = comp.assignment[meta.slot.key]
        fr = comp.eligible[rid]
        for ri in fr.effective_ingredients:
            if ri.optional:
                continue
            q = ri.quantity * meta.slot.portions_pct / (100 * fr.recipe.servings)
            need_total[ri.ingredient_id] = need_total.get(ri.ingredient_id, Decimal(0)) + q
            need_slot[meta.slot.key, ri.ingredient_id] = (
                need_slot.get((meta.slot.key, ri.ingredient_id), Decimal(0)) + q
            )

    by_ing: dict[int, list[tuple[OfferSpec, PriceQuote]]] = {}
    for o, q in lines:
        by_ing.setdefault(o.ingredient_id, []).append((o, q))
    used_cost: dict[int, int] = {}
    basket_lines: list[BasketLine] = []
    for iid, ol in by_ing.items():
        purchased = sum(o.package_quantity * q.units for o, q in ol)
        from_purchase = max(Decimal(0), need_total.get(iid, Decimal(0)) - comp.pantry_used.get(iid, Decimal(0)))
        spend = sum(q.final_total for _, q in ol)
        ratio = min(Decimal(1), from_purchase / purchased) if purchased else Decimal(0)
        used_cost[iid] = _round(spend * ratio)
        remaining = from_purchase
        for o, q in ol:
            supply = o.package_quantity * q.units
            take = min(remaining, supply)
            remaining -= take
            basket_lines.append(BasketLine(o, q, iid, take))

    slot_cost: dict[int, int] = {}
    for meta in comp.metas:
        total = Decimal(0)
        for (sk, iid), q in need_slot.items():
            if sk == meta.slot.key and need_total.get(iid) and iid in used_cost:
                total += Decimal(used_cost[iid]) * q / need_total[iid]
        slot_cost[meta.slot.key] = _round(total)

    regular = sum(q.regular_total for _, q in lines)
    final = sum(q.final_total for _, q in lines)
    confirmed_value = sum(q.final_total for o, q in lines if o.confidence in CONFIRMED_CONFIDENCE)
    promo_savings = sum(q.savings for _, q in lines if q.promotion)
    promo_conf = sum(q.savings for o, q in lines if q.promotion and q.promotion.confidence in CONFIRMED_CONFIDENCE)
    stale_after = timedelta(hours=get_settings().price_stale_after_hours)
    now = clock.now()
    stale = sum(1 for o, _ in lines if o.fetched_at and now - o.fetched_at > stale_after)
    portions = sum(Decimal(m.slot.portions_pct) / 100 for m in comp.metas)
    used_total = sum(used_cost.values())
    stores: dict[int, dict] = {}
    for o, q in lines:
        st = stores.setdefault(o.store_id, {"store_id": o.store_id, "total_grosze": 0, "items": 0, "savings_grosze": 0})
        st["total_grosze"] += q.final_total
        st["items"] += 1
        st["savings_grosze"] += q.savings
    oldest = min((o.fetched_at for o, _ in lines if o.fetched_at), default=None)

    daily: dict[date, list[Decimal]] = {}
    for meta in comp.metas:
        n = comp.nutrition[comp.assignment[meta.slot.key]]
        d = daily.setdefault(meta.slot.day, [Decimal(0)] * 5)
        for k, v in enumerate((n.kcal, n.protein, n.fat, n.carbs, n.fiber)):
            d[k] += v
    nd = len(daily) or 1
    avg = [sum(v[k] for v in daily.values()) / nd for k in range(5)]

    summary = {
        "budget": ctx.budget_info,
        "budget_grosze": ctx.budget_grosze,
        "basket_total_grosze": final,
        "basket_regular_grosze": regular,
        "promo_savings_grosze": promo_savings,
        "promo_savings_confirmed_grosze": promo_conf,
        "used_ingredients_cost_grosze": used_total,
        "leftover_value_grosze": final - used_total,
        "budget_remaining_grosze": (ctx.budget_grosze - final) if ctx.budget_grosze is not None else None,
        "over_budget": ctx.budget_grosze is not None and final > ctx.budget_grosze,
        "portions": float(portions),
        "cost_per_portion_grosze": _round(Decimal(used_total) / portions) if portions else None,
        "packages_count": sum(q.units for _, q in lines),
        "items_count": len(lines),
        "stores": list(stores.values()),
        "price_coverage_pct": round(100 * confirmed_value / final) if final else 0,
        "demo_prices": any(o.confidence == "demo" for o, _ in lines),
        "stale_prices_count": stale,
        "prices_as_of": oldest.isoformat() if oldest else None,
        "pantry_used": [
            {"ingredient_id": i, "quantity": str(q), "unit": ctx.ingredients[i].base_unit}
            for i, q in sorted(comp.pantry_used.items())
        ],
        "pantry_unknown_quantity_ingredients": sorted(ctx.pantry_unknown_qty & set(need_total)),
        "stores_without_data": ctx.stores_without_data,
        "shopping_date": ctx.shopper.shopping_date.isoformat(),
        "mode": ctx.mode,
        "nutrition_daily_avg_per_portion": {
            "kcal": float(round(avg[0])),
            "protein_g": float(round(avg[1], 1)),
            "fat_g": float(round(avg[2], 1)),
            "carbs_g": float(round(avg[3], 1)),
            "fiber_g": float(round(avg[4], 1)),
            "approximate": True,
        },
        "daily_kcal_target": ctx.daily_kcal_target,
        "solver": {
            "status": comp.solver_status,
            "wall_time_s": round(comp.wall_time, 3),
            "gap_pct": round(100 * comp.gap, 2) if comp.gap is not None else None,
        },
    }
    return summary, basket_lines, slot_cost


# ------------------------------------------------------------------------------------------- persist


def persist_plan(
    db: Session,
    comp: PlanComputation,
    week_start: date,
    plan: MealPlan | None = None,
    locked_keys: set[tuple[date, str]] | None = None,
) -> MealPlan:
    from app.services.shopping import sync_shopping_list

    summary, lines, slot_cost = compute_basket(comp)
    timer = comp.timer or StageTimer()
    timer.mark("calculate_packages", lines=len(lines))
    _verify_constraints(comp, summary)
    timer.mark("verify_constraints")
    ctx = comp.ctx
    if plan is None:
        for old in db.scalars(
            select(MealPlan).where(
                MealPlan.household_id == ctx.household.id,
                MealPlan.week_start == week_start,
                MealPlan.status == "active",
            )
        ):
            old.status = "archived"
        plan = MealPlan(household_id=ctx.household.id, week_start=week_start, status="active", version=1)
        db.add(plan)
    else:
        plan.version += 1
    plan.budget_grosze = ctx.budget_grosze
    plan.optimization_mode = ctx.mode
    plan.solver_status = comp.solver_status
    plan.summary = summary
    plan.params = {
        "meal_types": ctx.meal_types,
        "plan_days": ctx.plan_days,
        "cook_days": ctx.cook_days,
        "portions_pct": ctx.portions_pct,
        "store_ids": ctx.store_ids,
        "max_stores": ctx.max_stores,
        "enforce_budget": ctx.enforce_budget,
    }
    existing = {(i.day, i.meal_type): i for i in plan.items}
    locked_keys = locked_keys or set()
    seen = set()
    for meta in comp.metas:
        sl = meta.slot
        rid = comp.assignment[sl.key]
        fr = comp.eligible[rid]
        notes = {}
        if fr.used_alternatives:
            notes["alternatives"] = fr.used_alternatives
        if fr.dropped_optional:
            notes["dropped_optional"] = [ctx.ingredients[i].code for i in fr.dropped_optional]
        if fr.warnings:
            notes["warnings"] = fr.warnings
        if meta.gap_days:
            notes["prepared_ahead_days"] = meta.gap_days
            if (fr.recipe.fridge_days or 0) < meta.gap_days:
                notes["freeze"] = True
        item = existing.get((sl.day, sl.meal_type))
        if item is None:
            item = MealPlanItem(day=sl.day, meal_type=sl.meal_type)
            plan.items.append(item)
        if item.recipe_id != rid:
            item.cooked_at = None
        item.slot_order = MEAL_ORDER.index(sl.meal_type)
        item.recipe_id = rid
        item.portions_pct = sl.portions_pct
        item.prep_day = sl.prep_day
        item.cost_grosze = slot_cost.get(sl.key)
        item.notes = notes
        item.is_locked = (sl.day, sl.meal_type) in locked_keys and item.is_locked
        seen.add((sl.day, sl.meal_type))
    for k, item in existing.items():
        if k not in seen:
            plan.items.remove(item)
    db.flush()
    sync_shopping_list(db, plan, lines, ctx)
    timer.mark("build_shopping_list")
    plan.summary = {**summary, "stages": timer.stages}
    return plan


def _verify_constraints(comp: PlanComputation, summary: dict) -> None:
    """Independent post-check of the solution against hard constraints (defence in depth)."""
    ctx = comp.ctx
    for meta in comp.metas:
        fr = filter_recipe(ctx.recipes[comp.assignment[meta.slot.key]], ctx.ingredients, ctx.constraints)
        if not fr.eligible:
            raise PlanningError(
                "Internal check failed: a meal violates your constraints.",
                code="internal_check",
                status_code=500,
                details={"reasons": fr.reasons},
            )
    if ctx.enforce_budget and ctx.budget_grosze is not None and summary["basket_total_grosze"] > ctx.budget_grosze:
        raise PlanningError("Internal check failed: budget exceeded.", code="internal_check", status_code=500)


def default_week_start(today: date) -> date:
    """Mon–Thu: plan the current week; Fri–Sun: plan the upcoming week."""
    monday = week_monday(today)
    return monday + timedelta(days=7) if today.weekday() >= 4 else monday


def generate_plan(
    db: Session, user: User, household: Household, week_start: date | None = None, mode: str | None = None
) -> MealPlan:
    week_start = week_monday(week_start) if week_start else default_week_start(clock.today())
    comp = compute_plan(db, user, household, week_start, mode)
    return persist_plan(db, comp, week_start)


def recompute_plan(
    db: Session,
    user: User,
    plan: MealPlan,
    *,
    replace_item_id: int | None = None,
    replace_with: int | None = None,
    portions_override: dict[int, int] | None = None,
) -> MealPlan:
    """Keep all meals fixed except the one being replaced, re-optimise the basket and the shopping list."""
    household = db.get(Household, plan.household_id)
    locked, excluded, portions = {}, {}, {}
    for it in plan.items:
        key = (it.day, it.meal_type)
        portions[key] = (portions_override or {}).get(it.id, it.portions_pct)
        if it.id == replace_item_id:
            if replace_with:
                locked[key] = replace_with
            else:
                excluded[key] = {it.recipe_id}
        else:
            locked[key] = it.recipe_id
    if replace_with:
        ctx_check = build_context(db, user, household, plan.week_start, plan.optimization_mode)
        recipe = ctx_check.recipes.get(replace_with)
        if recipe is None:
            raise PlanningError("Recipe not found", code="recipe_not_found", status_code=404)
        fr = filter_recipe(recipe, ctx_check.ingredients, ctx_check.constraints)
        if not fr.eligible:
            raise PlanningError(
                "This recipe does not meet your constraints.",
                code="recipe_not_allowed",
                details={"reasons": fr.reasons},
            )
    # Locked recipes must remain eligible (e.g. a new allergy was added): re-filter them.
    comp = compute_plan(
        db,
        user,
        household,
        plan.week_start,
        plan.optimization_mode,
        locked=_still_allowed(db, user, household, plan, locked),
        excluded=excluded,
        portions=portions,
    )
    return persist_plan(db, comp, plan.week_start, plan)


def _still_allowed(db, user, household, plan, locked):
    ctx = build_context(db, user, household, plan.week_start, plan.optimization_mode)
    out = {}
    for key, rid in locked.items():
        r = ctx.recipes.get(rid)
        if r and filter_recipe(r, ctx.ingredients, ctx.constraints).eligible:
            out[key] = rid
    return out
