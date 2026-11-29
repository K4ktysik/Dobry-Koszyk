"""Profile, onboarding answers and privacy operations (export / delete / consent)."""

from datetime import datetime
from decimal import Decimal
from typing import Literal

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field
from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from app.api.deps import current_user
from app.core import clock
from app.core.db import get_db
from app.core.errors import AppError
from app.models import (
    Allergen,
    Budget,
    ExcludedIngredient,
    FavoriteRecipe,
    HouseholdMember,
    Ingredient,
    KitchenEquipment,
    LoyaltyProgram,
    MealPlan,
    MemberAllergy,
    NutritionGoal,
    PantryItem,
    PantryTransaction,
    ShoppingList,
    Store,
    User,
    UserEquipment,
    UserLoyaltyProgram,
    UserStore,
)
from app.services.accounts import audit, household_for
from app.services.nutrition import estimate_adult_energy

router = APIRouter(prefix="/profiles", tags=["profiles"])

MealType = Literal["breakfast", "second_breakfast", "lunch", "afternoon_snack", "dinner", "snack"]
DietType = Literal[
    "none",
    "vegetarian",
    "vegan",
    "pescetarian",
    "keto",
    "low_carb",
    "high_protein",
    "mediterranean",
    "fasting",
    "home",
    "lactose_free",
    "gluten_free",
    "custom",
]
Mode = Literal["cheapest", "balanced", "variety", "min_time", "pantry", "single_store", "multi_store"]
Style = Literal[
    "quick",
    "under_15",
    "under_30",
    "under_60",
    "one_pan",
    "minimal_dishes",
    "batch_cooking",
    "family",
    "classic",
    "more_veg",
    "more_fiber",
    "restaurant",
    "takeaway",
    "budget",
]


class PreferencesIn(BaseModel):
    display_name: str | None = Field(default=None, max_length=80)
    language: Literal["pl", "en", "ru"] | None = None
    city: str | None = Field(default=None, max_length=120)
    postal_code: str | None = Field(default=None, pattern=r"^\d{2}-\d{3}$")
    onboarding_step: int | None = Field(default=None, ge=0, le=20)
    onboarding_completed: bool | None = None
    diet_type: DietType | None = None
    diet_preferences: list[str] | None = None
    cooking_styles: list[Style] | None = None
    meal_types: list[MealType] | None = None
    plan_days: list[int] | None = None
    cook_days: list[int] | None = None
    max_total_minutes: int | None = Field(default=None, ge=5, le=600)
    optimization_mode: Mode | None = None
    max_stores: int | None = Field(default=None, ge=1, le=5)
    allow_over_budget: bool | None = None
    notifications: dict | None = None
    quiet_hours: dict | None = None


class MemberIn(BaseModel):
    id: int | None = None
    name: str = Field(min_length=1, max_length=80)
    age_group: Literal["adult", "teen", "child"] = "adult"
    portion_pct: int = Field(default=100, ge=10, le=300)
    allergens: list[str] = []
    avoid_traces: bool = True
    excluded_ingredients: list[str] = []
    custom_allergens: list[str] = []
    preferences: list[str] = []


class MembersIn(BaseModel):
    members: list[MemberIn] = Field(min_length=1, max_length=12)


class CodesIn(BaseModel):
    codes: list[str]


class LoyaltyIn(BaseModel):
    programs: list[dict]  # [{"code": "lidl_plus", "activates_coupons": true}]


class BudgetIn(BaseModel):
    amount_pln: Decimal = Field(gt=0, le=100000)
    period: Literal["day", "week", "two_weeks", "month"] = "week"


class NutritionIn(BaseModel):
    mode: Literal["none", "manual", "estimated"]
    goal: Literal["maintain", "gain", "lose"] | None = None
    kcal: int | None = Field(default=None, ge=800, le=6000)
    protein_g: int | None = Field(default=None, ge=0, le=400)
    fat_g: int | None = Field(default=None, ge=0, le=400)
    carbs_g: int | None = Field(default=None, ge=0, le=900)
    fiber_g: int | None = Field(default=None, ge=0, le=150)


class EstimateIn(BaseModel):
    sex: Literal["male", "female"]
    age: int = Field(ge=18, le=110)
    weight_kg: Decimal = Field(gt=30, lt=350)
    height_cm: Decimal = Field(gt=120, lt=250)
    activity: Literal["sedentary", "light", "moderate", "active"] = "light"
    goal: Literal["maintain", "gain", "lose"] = "maintain"


class ConsentIn(BaseModel):
    health_data: bool | None = None
    ai_processing: bool | None = None


def profile_dict(db: Session, user: User) -> dict:
    hh = household_for(db, user)
    p = user.preferences
    allergen_codes = {a.id: a.code for a in db.scalars(select(Allergen))}
    ing_codes = {i.id: i.code for i in db.scalars(select(Ingredient))}
    members = []
    for m in hh.members:
        allergies = list(db.scalars(select(MemberAllergy).where(MemberAllergy.member_id == m.id)))
        members.append(
            {
                "id": m.id,
                "name": m.name,
                "age_group": m.age_group,
                "portion_pct": m.portion_pct,
                "user_id": m.user_id,
                "allergens": sorted(allergen_codes[a.allergen_id] for a in allergies),
                "avoid_traces": all(a.avoid_traces for a in allergies) if allergies else True,
                "excluded_ingredients": sorted(
                    ing_codes[e.ingredient_id]
                    for e in db.scalars(select(ExcludedIngredient).where(ExcludedIngredient.member_id == m.id))
                ),
                "custom_allergens": m.custom_allergens or [],
                "preferences": m.preferences or [],
            }
        )
    stores = {s.id: s.code for s in db.scalars(select(Store))}
    progs = {lp.id: lp.code for lp in db.scalars(select(LoyaltyProgram))}
    budget = db.scalar(select(Budget).where(Budget.user_id == user.id))
    goal = db.scalar(select(NutritionGoal).where(NutritionGoal.user_id == user.id))
    return {
        "user": {
            "id": user.id,
            "email": user.email,
            "is_guest": user.is_guest,
            "is_admin": user.is_admin,
            "display_name": user.display_name,
            "language": user.language,
            "city": user.city,
            "postal_code": user.postal_code,
            "consent_health_data": user.consent_health_data_at is not None,
            "consent_ai_processing": user.consent_ai_processing_at is not None,
        },
        "household": {
            "id": hh.id,
            "name": hh.name,
            "invite_code": hh.invite_code if hh.owner_user_id == user.id else None,
        },
        "preferences": {
            k: getattr(p, k)
            for k in (
                "onboarding_step",
                "onboarding_completed",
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
                "notifications",
                "quiet_hours",
            )
        },
        "members": members,
        "equipment": sorted(
            ue.equipment_code for ue in db.scalars(select(UserEquipment).where(UserEquipment.user_id == user.id))
        ),
        "stores": sorted(
            stores[us.store_id] for us in db.scalars(select(UserStore).where(UserStore.user_id == user.id))
        ),
        "loyalty_programs": [
            {"code": progs[u.loyalty_program_id], "activates_coupons": u.activates_coupons}
            for u in db.scalars(select(UserLoyaltyProgram).where(UserLoyaltyProgram.user_id == user.id))
        ],
        "budget": {"amount_grosze": budget.amount_grosze, "period": budget.period} if budget else None,
        "nutrition_goal": {
            k: getattr(goal, k) for k in ("mode", "goal", "kcal", "protein_g", "fat_g", "carbs_g", "fiber_g")
        }
        if goal
        else None,
    }


@router.get("/me")
def get_me(db: Session = Depends(get_db), user: User = Depends(current_user)):
    return profile_dict(db, user)


@router.patch("/me/preferences")
def update_preferences(body: PreferencesIn, db: Session = Depends(get_db), user: User = Depends(current_user)):
    data = body.model_dump(exclude_unset=True)
    for days in ("plan_days", "cook_days"):
        if days in data and any(d < 0 or d > 6 for d in data[days]):
            raise AppError("Days must be 0 (Mon) .. 6 (Sun)", code="invalid_days")
    for k in ("display_name", "language", "city", "postal_code"):
        if k in data:
            setattr(user, k, data.pop(k))
    for k, v in data.items():
        setattr(user.preferences, k, v)
    db.commit()
    return profile_dict(db, user)


@router.put("/me/members")
def put_members(body: MembersIn, db: Session = Depends(get_db), user: User = Depends(current_user)):
    hh = household_for(db, user, min_role="editor")
    allergens = {a.code: a.id for a in db.scalars(select(Allergen))}
    ingredients = {i.code: i.id for i in db.scalars(select(Ingredient))}
    has_health_data = any(m.allergens or m.custom_allergens for m in body.members)
    if has_health_data and user.consent_health_data_at is None:
        raise AppError("Consent for processing allergy data is required.", code="consent_required", status_code=403)
    unknown = [c for m in body.members for c in m.allergens if c not in allergens] + [
        c for m in body.members for c in m.excluded_ingredients if c not in ingredients
    ]
    if unknown:
        raise AppError("Unknown allergen or ingredient codes", code="unknown_codes", details=unknown)
    existing = {m.id: m for m in hh.members}
    keep = set()
    for mi in body.members:
        m = existing.get(mi.id) if mi.id else None
        if m is None:
            m = HouseholdMember(household_id=hh.id)
            hh.members.append(m)
        m.name, m.age_group, m.portion_pct = mi.name, mi.age_group, mi.portion_pct
        m.custom_allergens = [c.strip() for c in mi.custom_allergens if c.strip()]
        m.preferences = mi.preferences
        db.flush()
        keep.add(m.id)
        db.execute(delete(MemberAllergy).where(MemberAllergy.member_id == m.id))
        db.execute(delete(ExcludedIngredient).where(ExcludedIngredient.member_id == m.id))
        for c in sorted(set(mi.allergens)):
            db.add(MemberAllergy(member_id=m.id, allergen_id=allergens[c], avoid_traces=mi.avoid_traces))
        for c in sorted(set(mi.excluded_ingredients)):
            db.add(ExcludedIngredient(member_id=m.id, ingredient_id=ingredients[c]))
    for mid, m in existing.items():
        if mid not in keep:
            hh.members.remove(m)
    audit(db, user.id, "update", "household_members", hh.id, after={"count": len(body.members)})
    db.commit()
    return profile_dict(db, user)


@router.put("/me/equipment")
def put_equipment(body: CodesIn, db: Session = Depends(get_db), user: User = Depends(current_user)):
    valid = {e.code for e in db.scalars(select(KitchenEquipment).where(KitchenEquipment.kind == "appliance"))}
    bad = [c for c in body.codes if c not in valid]
    if bad:
        raise AppError("Unknown equipment", code="unknown_codes", details=bad)
    db.execute(delete(UserEquipment).where(UserEquipment.user_id == user.id))
    for c in sorted(set(body.codes)):
        db.add(UserEquipment(user_id=user.id, equipment_code=c))
    db.commit()
    return profile_dict(db, user)


@router.put("/me/stores")
def put_stores(body: CodesIn, db: Session = Depends(get_db), user: User = Depends(current_user)):
    stores = {s.code: s.id for s in db.scalars(select(Store))}
    bad = [c for c in body.codes if c not in stores]
    if bad:
        raise AppError("Unknown store", code="unknown_codes", details=bad)
    db.execute(delete(UserStore).where(UserStore.user_id == user.id))
    for c in sorted(set(body.codes)):
        db.add(UserStore(user_id=user.id, store_id=stores[c]))
    db.commit()
    return profile_dict(db, user)


@router.put("/me/loyalty")
def put_loyalty(body: LoyaltyIn, db: Session = Depends(get_db), user: User = Depends(current_user)):
    progs = {p.code: p.id for p in db.scalars(select(LoyaltyProgram))}
    db.execute(delete(UserLoyaltyProgram).where(UserLoyaltyProgram.user_id == user.id))
    for p in body.programs:
        code = p.get("code")
        if code not in progs:
            raise AppError("Unknown loyalty program", code="unknown_codes", details=[code])
        db.add(
            UserLoyaltyProgram(
                user_id=user.id,
                loyalty_program_id=progs[code],
                activates_coupons=bool(p.get("activates_coupons", False)),
            )
        )
    db.commit()
    return profile_dict(db, user)


@router.put("/me/budget")
def put_budget(body: BudgetIn, db: Session = Depends(get_db), user: User = Depends(current_user)):
    from app.core.money import pln_to_grosze

    b = db.scalar(select(Budget).where(Budget.user_id == user.id)) or Budget(user_id=user.id)
    b.amount_grosze, b.period = pln_to_grosze(body.amount_pln), body.period
    db.add(b)
    db.commit()
    return profile_dict(db, user)


@router.put("/me/nutrition")
def put_nutrition(body: NutritionIn, db: Session = Depends(get_db), user: User = Depends(current_user)):
    g = db.scalar(select(NutritionGoal).where(NutritionGoal.user_id == user.id)) or NutritionGoal(user_id=user.id)
    for k, v in body.model_dump().items():
        setattr(g, k, v)
    if body.mode == "none":
        g.kcal = g.protein_g = g.fat_g = g.carbs_g = g.fiber_g = None
    db.add(g)
    db.commit()
    return profile_dict(db, user)


@router.post("/me/nutrition/estimate")
def estimate(body: EstimateIn, user: User = Depends(current_user)):
    """Transparent, approximate adult estimate. Never applied to children; not medical advice."""
    return estimate_adult_energy(body.sex, body.age, body.weight_kg, body.height_cm, body.activity, body.goal)


@router.post("/me/consents")
def consents(body: ConsentIn, db: Session = Depends(get_db), user: User = Depends(current_user)):
    now = clock.now()
    if body.health_data is not None:
        user.consent_health_data_at = now if body.health_data else None
        if not body.health_data:
            # Withdrawal: health data (allergies, custom allergens) is deleted.
            hh = household_for(db, user)
            ids = [m.id for m in hh.members]
            db.execute(delete(MemberAllergy).where(MemberAllergy.member_id.in_(ids)))
            for m in hh.members:
                m.custom_allergens = []
    if body.ai_processing is not None:
        user.consent_ai_processing_at = now if body.ai_processing else None
    audit(db, user.id, "consent", "users", user.id, after=body.model_dump())
    db.commit()
    return profile_dict(db, user)


@router.get("/me/export")
def export(db: Session = Depends(get_db), user: User = Depends(current_user)):
    """RODO/GDPR data export (JSON)."""
    hh = household_for(db, user)
    data = profile_dict(db, user)
    data["pantry"] = [
        {
            "name": p.name,
            "quantity": str(p.quantity) if p.quantity is not None else None,
            "unit": p.unit,
            "expires_on": p.expires_on.isoformat() if p.expires_on else None,
        }
        for p in db.scalars(select(PantryItem).where(PantryItem.household_id == hh.id))
    ]
    data["meal_plans"] = [
        {"week_start": m.week_start.isoformat(), "status": m.status, "summary": m.summary}
        for m in db.scalars(select(MealPlan).where(MealPlan.household_id == hh.id))
    ]
    data["favorites"] = list(db.scalars(select(FavoriteRecipe.recipe_id).where(FavoriteRecipe.user_id == user.id)))
    data["shopping_lists"] = [
        {"name": s.name, "items": [{"name": i.name, "checked": i.is_checked} for i in s.items]}
        for s in db.scalars(select(ShoppingList).where(ShoppingList.household_id == hh.id))
    ]
    data["exported_at"] = datetime.now().isoformat()
    return data


@router.delete("/me", status_code=204)
def delete_me(db: Session = Depends(get_db), user: User = Depends(current_user)):
    """Permanently deletes the account and households it owns (cascade). Irreversible."""
    from app.models import Household

    audit(db, None, "delete_account", "users", user.id)
    for hh in db.scalars(select(Household).where(Household.owner_user_id == user.id)):
        ids = [p.id for p in db.scalars(select(PantryItem).where(PantryItem.household_id == hh.id))]
        if ids:
            db.execute(delete(PantryTransaction).where(PantryTransaction.pantry_item_id.in_(ids)))
        db.delete(hh)
    db.delete(user)
    db.commit()
