from datetime import date

from fastapi import APIRouter, Depends, Request
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.deps import Idempotency, current_user, idempotency, lang_of
from app.api.v1.serializers import plan_dict
from app.core import clock
from app.core.db import get_db
from app.core.errors import NotFound
from app.models import MealPlan, MealPlanItem, User
from app.services.accounts import household_for
from app.services.estimates import estimate_ingredient
from app.services.pantry import consume_for_meal, revert_meal_consumption
from app.services.planner import build_context, default_week_start, generate_plan, recompute_plan, week_monday
from app.services.recipe_filter import filter_recipe

router = APIRouter(prefix="/meal-plans", tags=["meal-plans"])


class GenerateIn(BaseModel):
    week_start: date | None = None
    mode: str | None = None


class ReplaceIn(BaseModel):
    recipe_id: int | None = None


class ItemPatch(BaseModel):
    portions_pct: int = Field(ge=10, le=2000)


class CookedIn(BaseModel):
    cooked: bool = True
    update_pantry: bool = True


def _plan(db: Session, user: User, plan_id: int, min_role="viewer") -> MealPlan:
    plan = db.get(MealPlan, plan_id)
    if plan is None:
        raise NotFound("Plan not found")
    household_for(db, user, plan.household_id, min_role)  # raises if user has no access
    return plan


def _item(plan: MealPlan, item_id: int) -> MealPlanItem:
    it = next((i for i in plan.items if i.id == item_id), None)
    if it is None:
        raise NotFound("Plan item not found")
    return it


@router.post("/generate", status_code=201)
def generate(
    body: GenerateIn,
    request: Request,
    db: Session = Depends(get_db),
    user: User = Depends(current_user),
    idem: Idempotency = Depends(idempotency),
):
    if (cached := idem.cached()) is not None:
        return cached
    hh = household_for(db, user, min_role="editor")
    plan = generate_plan(db, user, hh, body.week_start, body.mode)
    out = plan_dict(db, plan, lang_of(request, user))
    idem.store(_jsonable(out))
    db.commit()
    return out


def _jsonable(o):
    from fastapi.encoders import jsonable_encoder

    return jsonable_encoder(o)


@router.get("/current")
def current(
    request: Request, week_start: date | None = None, db: Session = Depends(get_db), user: User = Depends(current_user)
):
    hh = household_for(db, user)
    if week_start:
        plan = db.scalar(
            select(MealPlan)
            .where(
                MealPlan.household_id == hh.id,
                MealPlan.week_start == week_monday(week_start),
                MealPlan.status == "active",
            )
            .order_by(MealPlan.id.desc())
        )
    else:  # upcoming plan if it exists, otherwise the current week's
        candidates = [default_week_start(clock.today()), week_monday(clock.today())]
        plan = None
        for ws in candidates:
            plan = db.scalar(
                select(MealPlan)
                .where(MealPlan.household_id == hh.id, MealPlan.week_start == ws, MealPlan.status == "active")
                .order_by(MealPlan.id.desc())
            )
            if plan:
                break
    if plan is None:
        raise NotFound("No plan for this week", code="no_plan")
    return plan_dict(db, plan, lang_of(request, user))


@router.get("")
def history(db: Session = Depends(get_db), user: User = Depends(current_user)):
    hh = household_for(db, user)
    return [
        {
            "id": p.id,
            "week_start": p.week_start,
            "status": p.status,
            "basket_total_grosze": (p.summary or {}).get("basket_total_grosze"),
        }
        for p in db.scalars(
            select(MealPlan)
            .where(MealPlan.household_id == hh.id)
            .order_by(MealPlan.week_start.desc(), MealPlan.id.desc())
            .limit(52)
        )
    ]


@router.get("/{plan_id}")
def get_plan(plan_id: int, request: Request, db: Session = Depends(get_db), user: User = Depends(current_user)):
    return plan_dict(db, _plan(db, user, plan_id), lang_of(request, user))


@router.get("/{plan_id}/items/{item_id}/alternatives")
def alternatives(
    plan_id: int, item_id: int, request: Request, db: Session = Depends(get_db), user: User = Depends(current_user)
):
    """Eligible recipes for this slot with an estimated cost for the slot's portions (stand-alone estimate)."""
    plan = _plan(db, user, plan_id)
    it = _item(plan, item_id)
    hh = household_for(db, user, plan.household_id)
    ctx = build_context(db, user, hh, plan.week_start, plan.optimization_mode, lang_of(request, user))
    out = []
    for rid, r in ctx.recipes.items():
        if it.meal_type not in r.meal_types or rid == it.recipe_id:
            continue
        fr = filter_recipe(r, ctx.ingredients, ctx.constraints)
        if not fr.eligible:
            continue
        cost, unknown = 0, False
        for ri in fr.effective_ingredients:
            if ri.optional:
                continue
            need = ri.quantity * it.portions_pct / (100 * r.servings)
            est = estimate_ingredient(ctx.offers.get(ri.ingredient_id, []), need, ctx.shopper)
            if est is None:
                unknown = ri.ingredient_id not in ctx.pantry
                continue
            cost += est["used_cost_grosze"]
        if unknown:
            continue
        out.append(
            {
                "recipe_id": rid,
                "title": r.title,
                "total_minutes": r.total_minutes,
                "estimated_cost_grosze": cost,
                "tags": list(r.tags),
            }
        )
    out.sort(key=lambda x: (x["estimated_cost_grosze"], x["recipe_id"]))
    return {"items": out[:30], "note": "Estimates ignore shared packages; the plan is re-optimised on replace."}


@router.post("/{plan_id}/items/{item_id}/replace")
def replace(
    plan_id: int,
    item_id: int,
    body: ReplaceIn,
    request: Request,
    db: Session = Depends(get_db),
    user: User = Depends(current_user),
):
    plan = _plan(db, user, plan_id, "editor")
    _item(plan, item_id)
    plan = recompute_plan(db, user, plan, replace_item_id=item_id, replace_with=body.recipe_id)
    db.commit()
    return plan_dict(db, plan, lang_of(request, user))


@router.patch("/{plan_id}/items/{item_id}")
def patch_item(
    plan_id: int,
    item_id: int,
    body: ItemPatch,
    request: Request,
    db: Session = Depends(get_db),
    user: User = Depends(current_user),
):
    plan = _plan(db, user, plan_id, "editor")
    _item(plan, item_id)
    plan = recompute_plan(db, user, plan, portions_override={item_id: body.portions_pct})
    db.commit()
    return plan_dict(db, plan, lang_of(request, user))


@router.post("/{plan_id}/items/{item_id}/cooked")
def cooked(
    plan_id: int,
    item_id: int,
    body: CookedIn,
    request: Request,
    db: Session = Depends(get_db),
    user: User = Depends(current_user),
):
    plan = _plan(db, user, plan_id, "editor")
    it = _item(plan, item_id)
    result = {"consumed": [], "not_in_pantry": [], "reverted": 0}
    if body.cooked and it.cooked_at is None:
        it.cooked_at = clock.now()
        if body.update_pantry:
            result.update(consume_for_meal(db, it, plan.household_id, user.id))
    elif not body.cooked and it.cooked_at is not None:
        it.cooked_at = None
        result["reverted"] = revert_meal_consumption(db, it, user.id)
    db.commit()
    return {"plan": plan_dict(db, plan, lang_of(request, user)), "pantry": result}
