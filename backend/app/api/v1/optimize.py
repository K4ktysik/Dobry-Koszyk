"""Stateless exact optimisation for the offline-first app (no account).

The request carries the planning settings stored on the phone. They are applied to a transient user inside a
database transaction that is ALWAYS rolled back, so nothing (including allergy data) is persisted or logged.
Only the meal assignment is returned; the phone recomputes all money with its own pricing engine and keeps
whichever plan is cheaper. Everything is exchanged by stable codes, never by database ids.
"""

from datetime import date
from decimal import Decimal

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.db import get_db
from app.core.errors import AppError
from app.models import (
    Allergen,
    Budget,
    ExcludedIngredient,
    HouseholdMember,
    Ingredient,
    KitchenEquipment,
    LoyaltyProgram,
    MemberAllergy,
    NutritionGoal,
    PantryItem,
    Recipe,
    Store,
    UserEquipment,
    UserLoyaltyProgram,
    UserStore,
)
from app.services.accounts import create_user, household_for
from app.services.planner import compute_plan, week_monday

router = APIRouter(tags=["optimize"])

PREF_FIELDS = (
    "diet_type",
    "diet_preferences",
    "cooking_styles",
    "meal_types",
    "plan_days",
    "cook_days",
    "max_total_minutes",
    "optimization_mode",
    "max_stores",
    "allow_over_budget",
)


class PantryIn(BaseModel):
    ingredient_code: str
    quantity: Decimal | None = None
    unit: str
    expires_on: date | None = None


class OptimizeIn(BaseModel):
    profile: dict
    pantry: list[PantryIn] = Field(default_factory=list, max_length=500)
    week_start: date
    mode: str | None = None
    locked: dict[str, str | None] = Field(default_factory=dict)  # "YYYY-MM-DD|meal" -> recipe code


def _apply(db: Session, body: OptimizeIn):
    p = body.profile
    prefs = p.get("preferences") or {}
    user = create_user(db, language=(p.get("user") or {}).get("language", "pl"))
    for k in PREF_FIELDS:
        if k in prefs:
            setattr(user.preferences, k, prefs[k])
    hh = household_for(db, user)
    hh.members.clear()
    db.flush()
    allergens = {a.code: a.id for a in db.scalars(select(Allergen))}
    ingredients = {i.code: i for i in db.scalars(select(Ingredient))}
    for m in p.get("members") or []:
        member = HouseholdMember(
            household_id=hh.id,
            name=str(m.get("name", "?"))[:80],
            age_group=m.get("age_group", "adult"),
            portion_pct=int(m.get("portion_pct", 100)),
            custom_allergens=m.get("custom_allergens") or [],
            preferences=m.get("preferences") or [],
        )
        hh.members.append(member)
        db.flush()
        for code in set(m.get("allergens") or []):
            if code not in allergens:
                raise AppError(f"Unknown allergen {code}", code="unknown_codes")
            db.add(
                MemberAllergy(
                    member_id=member.id, allergen_id=allergens[code], avoid_traces=bool(m.get("avoid_traces", True))
                )
            )
        for code in set(m.get("excluded_ingredients") or []):
            if code in ingredients:
                db.add(ExcludedIngredient(member_id=member.id, ingredient_id=ingredients[code].id))
    eq = {e.code for e in db.scalars(select(KitchenEquipment))}
    for code in set(p.get("equipment") or []):
        if code in eq:
            db.add(UserEquipment(user_id=user.id, equipment_code=code))
    stores = {s.code: s.id for s in db.scalars(select(Store))}
    for code in set(p.get("stores") or []):
        if code in stores:
            db.add(UserStore(user_id=user.id, store_id=stores[code]))
    progs = {lp.code: lp.id for lp in db.scalars(select(LoyaltyProgram))}
    for lp in p.get("loyalty_programs") or []:
        if lp.get("code") in progs:
            db.add(
                UserLoyaltyProgram(
                    user_id=user.id,
                    loyalty_program_id=progs[lp["code"]],
                    activates_coupons=bool(lp.get("activates_coupons")),
                )
            )
    if p.get("budget"):
        db.add(Budget(user_id=user.id, amount_grosze=int(p["budget"]["amount_grosze"]), period=p["budget"]["period"]))
    goal = p.get("nutrition_goal")
    if goal and goal.get("mode") not in (None, "none"):
        db.add(
            NutritionGoal(
                user_id=user.id,
                mode=goal["mode"],
                goal=goal.get("goal"),
                kcal=goal.get("kcal"),
                protein_g=goal.get("protein_g"),
            )
        )
    for item in body.pantry:
        ing = ingredients.get(item.ingredient_code)
        if ing is None or item.unit != ing.base_unit:
            continue
        db.add(
            PantryItem(
                household_id=hh.id,
                ingredient_id=ing.id,
                name=ing.code,
                unit=ing.base_unit,
                quantity=item.quantity,
                quantity_known=item.quantity is not None,
                expires_on=item.expires_on,
            )
        )
    db.flush()
    db.refresh(user)
    return user, hh


@router.post("/optimize")
def optimize(body: OptimizeIn, db: Session = Depends(get_db)):
    try:
        user, hh = _apply(db, body)
        codes = {r.code: r.id for r in db.scalars(select(Recipe))}
        locked = {}
        for key, code in body.locked.items():
            day, meal = key.split("|", 1)
            if code in codes:
                locked[(date.fromisoformat(day), meal)] = codes[code]
        comp = compute_plan(db, user, hh, week_monday(body.week_start), body.mode, locked=locked)
        by_id = {v: k for k, v in codes.items()}
        assignment = {
            f"{m.slot.day.isoformat()}|{m.slot.meal_type}": by_id[comp.assignment[m.slot.key]] for m in comp.metas
        }
        return {
            "assignment": assignment,
            "solver": comp.solver_status,
            "gap_pct": round(100 * comp.gap, 2) if comp.gap is not None else None,
        }
    finally:
        db.rollback()  # nothing from this request is ever stored
