"""CP-SAT meal-plan + basket optimizer.

Decision variables
  x[s,r]   1 if recipe r is served in slot s (exactly one per slot)
  n[o]     number of packages bought of offer o (integer)
  cost[o]  = cost_table_o[n[o]]  (exact promo-aware price via AddElement)
  p[i]     amount of pantry stock of ingredient i used (≤ known, non-expired stock, ≤ need)
  y[st]    store st is visited

Hard constraints: one recipe per slot, ingredient coverage (packages + pantry ≥ need),
store limit, budget (unless the user explicitly allowed exceeding it). Allergen/diet/equipment/time
constraints are enforced *before* this model by candidate filtering (recipe_filter).

Objective (minimise, all terms in grosze × K): basket cost + repeat penalty + nutrition deviation
+ cooking time + leftover value − pantry usage value − preference rewards + store visits.
"""

from __future__ import annotations

import math
from dataclasses import dataclass, field
from datetime import date
from decimal import Decimal

from ortools.sat.python import cp_model

from app.services.domain import IngredientData, RecipeIngredientData
from app.services.pricing import OfferSpec, ShopperContext, cost_table

SCALE = 100  # quantities are modelled in 1/100 of the base unit
K = 1000  # objective scale: 1 grosz == K
MAX_PACKAGES = 60


@dataclass(frozen=True)
class Weights:
    variety_gr: int = 600  # per repeated serving of the same recipe
    kcal_dev_gr: Decimal = Decimal("1")  # per kcal of daily deviation (standard portion)
    protein_short_gr: Decimal = Decimal("5")  # per gram below daily protein target
    minute_gr: Decimal = Decimal("3")
    waste_factor: Decimal = Decimal("0.5")  # × value of purchased-but-unused quantity
    pantry_factor: Decimal = Decimal("1.2")  # × value of pantry stock used
    expiring_factor: Decimal = Decimal("3")  # replaces pantry_factor for soon-expiring stock
    store_gr: int = 300
    pref_factor: Decimal = Decimal("1")
    pantry_item_gr: int = 0  # fixed reward for each pantry ingredient used at all (doubled if expiring soon)


MODES: dict[str, tuple[Weights, int | None]] = {
    "cheapest": (
        Weights(150, Decimal(0), Decimal(0), Decimal(0), Decimal("0.2"), Decimal(1), Decimal(2), 100, Decimal("0.3")),
        None,
    ),
    "balanced": (Weights(600, Decimal(3), Decimal(8), Decimal(3)), None),
    "variety": (Weights(variety_gr=3000), None),
    "min_time": (Weights(minute_gr=Decimal(40)), None),
    "pantry": (
        Weights(waste_factor=Decimal("0.8"), pantry_factor=Decimal(3), expiring_factor=Decimal(6), pantry_item_gr=400),
        None,
    ),
    "single_store": (Weights(), 1),
    "multi_store": (Weights(store_gr=50), None),
}


@dataclass(frozen=True)
class Slot:
    key: int
    day: date
    meal_type: str
    portions_pct: int
    candidates: tuple[int, ...]
    locked_recipe_id: int | None = None
    prep_day: date | None = None


@dataclass(frozen=True)
class PantryStock:
    ingredient_id: int
    available: Decimal  # base units, known quantity of non-expired stock
    expiring_soon: bool = False


@dataclass
class OptimizerInput:
    slots: list[Slot]
    recipe_ingredients: dict[int, tuple[RecipeIngredientData, ...]]  # effective, non-optional
    recipe_servings: dict[int, int]
    recipe_minutes: dict[int, int]
    ingredients: dict[int, IngredientData]
    offers: dict[int, list[OfferSpec]]  # by ingredient id
    pantry: dict[int, PantryStock]
    ctx: ShopperContext
    budget_grosze: int | None = None
    enforce_budget: bool = True
    max_stores: int | None = None
    weights: Weights = field(default_factory=Weights)
    recipe_rewards_gr: dict[int, int] = field(default_factory=dict)
    kcal_per_serving: dict[int, int] = field(default_factory=dict)
    protein_per_serving: dict[int, int] = field(default_factory=dict)
    daily_kcal_target: int | None = None  # for the planned meals of one standard portion
    daily_protein_target: int | None = None
    time_limit_s: float = 10.0
    workers: int = 8
    objective: str = "full"  # full | cost_only (used for diagnostics)
    max_repeats: int | None = None  # max servings of one recipe in the plan
    relative_gap: float = 0.01  # stop when proven within 1% of the optimum


@dataclass
class OptimizerResult:
    status: str  # optimal | feasible | infeasible | model_invalid | unknown
    assignment: dict[int, int] = field(default_factory=dict)  # slot key -> recipe id
    units: dict[int, int] = field(default_factory=dict)  # offer id -> packages
    pantry_used: dict[int, Decimal] = field(default_factory=dict)  # ingredient id -> base units
    model_cost: int | None = None
    objective: float | None = None
    best_bound: float | None = None
    wall_time: float = 0.0

    @property
    def gap(self) -> float | None:
        if self.objective is None or self.best_bound is None or self.objective == 0:
            return None
        return abs(self.objective - self.best_bound) / max(1.0, abs(self.objective))


def need_scaled(qty: Decimal, portions_pct: int, servings: int) -> int:
    return math.ceil(qty * portions_pct * SCALE / (100 * servings))


def _int(v: Decimal | float) -> int:
    return int(round(v))


def solve(inp: OptimizerInput, hint: OptimizerResult | None = None) -> OptimizerResult:
    m = cp_model.CpModel()
    w = inp.weights
    full = inp.objective == "full"

    # --- recipe assignment -------------------------------------------------------------
    x: dict[tuple[int, int], cp_model.IntVar] = {}
    for s in inp.slots:
        cands = (s.locked_recipe_id,) if s.locked_recipe_id else s.candidates
        if not cands:
            return OptimizerResult("infeasible")
        for r in cands:
            x[s.key, r] = m.NewBoolVar(f"x_{s.key}_{r}")
        m.AddExactlyOne(x[s.key, r] for r in cands)

    if inp.max_repeats:
        by_r: dict[int, list] = {}
        for (_sk, r), var in x.items():
            by_r.setdefault(r, []).append(var)
        locked_count: dict[int, int] = {}
        for s_ in inp.slots:
            if s_.locked_recipe_id:
                locked_count[s_.locked_recipe_id] = locked_count.get(s_.locked_recipe_id, 0) + 1
        for r, vars_ in by_r.items():
            cap = max(inp.max_repeats, locked_count.get(r, 0))
            if len(vars_) > cap:
                m.Add(sum(vars_) <= cap)

    # --- ingredient needs ---------------------------------------------------------------
    need_terms: dict[int, list[tuple[cp_model.IntVar, int]]] = {}
    max_need: dict[int, int] = {}
    for s in inp.slots:
        per_slot_max: dict[int, int] = {}
        for (sk, r), var in x.items():
            if sk != s.key:
                continue
            for ri in inp.recipe_ingredients[r]:
                q = need_scaled(ri.quantity, s.portions_pct, inp.recipe_servings[r])
                need_terms.setdefault(ri.ingredient_id, []).append((var, q))
                per_slot_max[ri.ingredient_id] = max(per_slot_max.get(ri.ingredient_id, 0), q)
        for i, q in per_slot_max.items():
            max_need[i] = max_need.get(i, 0) + q

    cost_vars: list[cp_model.IntVar] = []
    n_vars: dict[int, cp_model.IntVar] = {}
    pantry_vars: dict[int, cp_model.IntVar] = {}
    store_vars: dict[int, cp_model.IntVar] = {}
    obj_terms: list = []

    for i, terms in need_terms.items():
        need = sum(var * q for var, q in terms)
        supply_terms = []
        stock = inp.pantry.get(i)
        pantry_cap = min(int(stock.available * SCALE), max_need[i]) if stock else 0
        if pantry_cap > 0:
            p = m.NewIntVar(0, pantry_cap, f"p_{i}")
            m.Add(p <= need)
            pantry_vars[i] = p
            supply_terms.append(p)
            if full and w.pantry_item_gr:
                used = m.NewBoolVar(f"pu_{i}")
                m.Add(p >= 1).OnlyEnforceIf(used)
                bonus = w.pantry_item_gr * (2 if stock.expiring_soon else 1)
                obj_terms.append(-K * bonus * used)
        offers = inp.offers.get(i, [])
        cheapest_unit_value = None  # grosze per scaled unit
        purchased = []
        for o in offers:
            pkg = int(o.package_quantity * SCALE)
            if pkg <= 0:
                continue
            nmax = min(MAX_PACKAGES, math.ceil(max_need[i] / pkg))
            if nmax <= 0:
                continue
            n = m.NewIntVar(0, nmax, f"n_{o.id}")
            table = cost_table(o, nmax, inp.ctx)
            if all(table[k] == k * o.regular_price_grosze for k in range(len(table))):
                cost_vars.append(n * o.regular_price_grosze)  # no applicable promotion: linear cost
            else:
                c = m.NewIntVar(0, max(table), f"c_{o.id}")
                m.AddElement(n, table, c)
                cost_vars.append(c)
            n_vars[o.id] = n
            purchased.append(n * pkg)
            unit_value = Decimal(o.regular_price_grosze) / pkg
            cheapest_unit_value = unit_value if cheapest_unit_value is None else min(cheapest_unit_value, unit_value)
            if o.store_id not in store_vars:
                store_vars[o.store_id] = m.NewBoolVar(f"y_{o.store_id}")
            m.Add(n <= nmax * store_vars[o.store_id])
        supply_terms.extend(purchased)
        if not supply_terms:
            # Nothing can cover this ingredient: every recipe using it is impossible.
            for var, q in terms:
                if q > 0:
                    m.Add(var == 0)
            continue
        m.Add(sum(supply_terms) >= need)
        if full and cheapest_unit_value is not None:
            if purchased:
                # leftover of purchased packages = purchased − (need − pantry_used)
                leftover = sum(purchased) - need + (pantry_vars[i] if i in pantry_vars else 0)
                coef = _int(K * cheapest_unit_value * w.waste_factor)
                if coef:
                    obj_terms.append(coef * leftover)
            if i in pantry_vars:
                factor = w.expiring_factor if stock and stock.expiring_soon else w.pantry_factor
                coef = _int(K * cheapest_unit_value * factor)
                if coef:
                    obj_terms.append(-coef * pantry_vars[i])
        elif full and i in pantry_vars:
            # No price known (pantry-only ingredient): still prefer using what is at home.
            obj_terms.append(-K * pantry_vars[i])

    total_cost = sum(cost_vars) if cost_vars else 0
    if inp.max_stores is not None and store_vars:
        m.Add(sum(store_vars.values()) <= inp.max_stores)
    if inp.enforce_budget and inp.budget_grosze is not None:
        m.Add(total_cost <= inp.budget_grosze)

    obj_terms.append(K * total_cost)
    if full:
        # variety: penalise every serving of a recipe beyond the first
        by_recipe: dict[int, list] = {}
        for (_sk, r), var in x.items():
            by_recipe.setdefault(r, []).append(var)
        for r, vars_ in by_recipe.items():
            if len(vars_) > 1 and w.variety_gr:
                # convex: 2nd serving costs variety_gr, every serving from the 3rd costs 3× more
                extra = m.NewIntVar(0, len(vars_), f"rep_{r}")
                m.Add(extra >= sum(vars_) - 1)
                extra2 = m.NewIntVar(0, len(vars_), f"rep2_{r}")
                m.Add(extra2 >= sum(vars_) - 2)
                obj_terms.append(K * w.variety_gr * extra + 3 * K * w.variety_gr * extra2)
        # same recipe twice on one day is strongly discouraged
        by_day_recipe: dict[tuple[date, int], list] = {}
        slot_day = {s.key: s.day for s in inp.slots}
        for (sk, r), var in x.items():
            by_day_recipe.setdefault((slot_day[sk], r), []).append(var)
        for (d, r), vars_ in by_day_recipe.items():
            if len(vars_) > 1:
                dup = m.NewIntVar(0, len(vars_), f"dup_{d}_{r}")
                m.Add(dup >= sum(vars_) - 1)
                obj_terms.append(K * 2000 * dup)
        # time & preferences
        for (_sk, r), var in x.items():
            coef = _int(K * w.minute_gr * inp.recipe_minutes.get(r, 0)) - _int(
                K * w.pref_factor * inp.recipe_rewards_gr.get(r, 0)
            )
            if coef:
                obj_terms.append(coef * var)
        # nutrition (per standard portion, per day)
        if inp.daily_kcal_target and w.kcal_dev_gr:
            days = sorted({s.day for s in inp.slots})
            for d in days:
                kcal = sum(var * inp.kcal_per_serving.get(r, 0) for (sk, r), var in x.items() if slot_day[sk] == d)
                dev = m.NewIntVar(0, 20000, f"kdev_{d}")
                m.Add(dev >= kcal - inp.daily_kcal_target)
                m.Add(dev >= inp.daily_kcal_target - kcal)
                obj_terms.append(_int(K * w.kcal_dev_gr) * dev)
                if inp.daily_protein_target and w.protein_short_gr:
                    prot = sum(
                        var * inp.protein_per_serving.get(r, 0) for (sk, r), var in x.items() if slot_day[sk] == d
                    )
                    short = m.NewIntVar(0, 1000, f"pshort_{d}")
                    m.Add(short >= inp.daily_protein_target - prot)
                    obj_terms.append(_int(K * w.protein_short_gr) * short)
        if store_vars and w.store_gr:
            obj_terms.append(K * w.store_gr * sum(store_vars.values()))

    if hint is not None and hint.assignment:
        for (sk, r), var in x.items():
            m.AddHint(var, 1 if hint.assignment.get(sk) == r else 0)
        for oid, n in n_vars.items():
            m.AddHint(n, hint.units.get(oid, 0))
    m.Minimize(sum(obj_terms))
    solver = cp_model.CpSolver()
    solver.parameters.max_time_in_seconds = inp.time_limit_s
    solver.parameters.num_workers = inp.workers
    solver.parameters.random_seed = 7
    solver.parameters.relative_gap_limit = inp.relative_gap
    code = solver.Solve(m)
    status = {
        cp_model.OPTIMAL: "optimal",
        cp_model.FEASIBLE: "feasible",
        cp_model.INFEASIBLE: "infeasible",
        cp_model.MODEL_INVALID: "model_invalid",
    }.get(code, "unknown")
    res = OptimizerResult(status, wall_time=solver.WallTime())
    if status not in ("optimal", "feasible"):
        return res
    for (sk, r), var in x.items():
        if solver.Value(var):
            res.assignment[sk] = r
    res.units = {oid: solver.Value(v) for oid, v in n_vars.items() if solver.Value(v) > 0}
    res.pantry_used = {i: Decimal(solver.Value(v)) / SCALE for i, v in pantry_vars.items() if solver.Value(v) > 0}
    res.model_cost = int(solver.Value(total_cost)) if cost_vars else 0
    res.objective = solver.ObjectiveValue()
    res.best_bound = solver.BestObjectiveBound()
    return res


def greedy_solution(inp: OptimizerInput) -> OptimizerResult | None:
    """Constructive heuristic used as a CP-SAT hint and as a last-resort fallback.

    Stores: the `max_stores` stores covering the most needed ingredients (cheapest first on ties).
    Slots: cheapest candidate by stand-alone ingredient cost, respecting the repeat cap and avoiding the
    same recipe twice a day. Packages: the cheapest offer per ingredient within the chosen stores, enough
    packages to cover the need left after pantry stock. Returns None if no complete assignment exists.
    """
    all_offers = [o for lst in inp.offers.values() for o in lst]
    coverage: dict[int, set[int]] = {}
    for o in all_offers:
        coverage.setdefault(o.store_id, set()).add(o.ingredient_id)
    stores = sorted(coverage, key=lambda s: (-len(coverage[s]), s))
    if inp.max_stores is not None:
        stores = stores[: inp.max_stores]
    allowed = set(stores)

    def unit_cost(i: int) -> Decimal | None:
        best = None
        for o in inp.offers.get(i, []):
            if o.store_id in allowed:
                c = Decimal(o.regular_price_grosze) / o.package_quantity
                best = c if best is None else min(best, c)
        return best

    unit = {i: unit_cost(i) for i in inp.ingredients}
    pantry_left = {i: s.available for i, s in inp.pantry.items()}
    counts: dict[int, int] = {}
    day_used: set[tuple[date, int]] = set()
    assignment: dict[int, int] = {}
    need: dict[int, Decimal] = {}
    cap = inp.max_repeats or 10**6
    for s in inp.slots:
        cands = (s.locked_recipe_id,) if s.locked_recipe_id else s.candidates
        best, best_cost = None, None
        for r in cands:
            if not s.locked_recipe_id and (counts.get(r, 0) >= cap or (s.day, r) in day_used):
                continue
            cost, ok = Decimal(0), True
            for ri in inp.recipe_ingredients[r]:
                q = ri.quantity * s.portions_pct / (100 * inp.recipe_servings[r])
                free = min(q, pantry_left.get(ri.ingredient_id, Decimal(0)))
                if q - free > 0:
                    u = unit[ri.ingredient_id] if ri.ingredient_id in unit else None
                    if u is None:
                        ok = False
                        break
                    cost += (q - free) * u
            if ok and (best_cost is None or cost < best_cost):
                best, best_cost = r, cost
        if best is None:
            return None
        assignment[s.key] = best
        counts[best] = counts.get(best, 0) + 1
        day_used.add((s.day, best))
        for ri in inp.recipe_ingredients[best]:
            q = ri.quantity * s.portions_pct / (100 * inp.recipe_servings[best])
            take = min(q, pantry_left.get(ri.ingredient_id, Decimal(0)))
            if take:
                pantry_left[ri.ingredient_id] -= take
            need[ri.ingredient_id] = need.get(ri.ingredient_id, Decimal(0)) + q

    res = OptimizerResult("heuristic", assignment=assignment)
    total = 0
    for i, q in need.items():
        stock = inp.pantry.get(i)
        used = min(q, stock.available) if stock else Decimal(0)
        if used:
            res.pantry_used[i] = used
        rest = q - used
        if rest <= 0:
            continue
        offers = [o for o in inp.offers.get(i, []) if o.store_id in allowed]
        if not offers:
            return None
        o = min(offers, key=lambda o: (Decimal(o.regular_price_grosze) / o.package_quantity, o.id))
        # Need is modelled rounded up to 1/SCALE units; cover that rounded amount.
        n = max(1, math.ceil(Decimal(math.ceil(rest * SCALE)) / int(o.package_quantity * SCALE)))
        res.units[o.id] = res.units.get(o.id, 0) + n
        total += cost_table(o, n, inp.ctx)[-1]
    res.model_cost = total
    if inp.enforce_budget and inp.budget_grosze is not None and total > inp.budget_grosze:
        res.status = "heuristic_over_budget"
    return res
