import math
from decimal import Decimal

from fastapi import APIRouter, Depends, Query, Request
from pydantic import BaseModel, Field
from sqlalchemy import delete, func, select
from sqlalchemy.orm import Session, selectinload

from app.api.deps import current_user, lang_of
from app.core import clock
from app.core.db import get_db
from app.core.errors import NotFound
from app.core.text import normalize
from app.models import (
    FavoriteRecipe,
    Ingredient,
    IngredientSubstitution,
    KitchenEquipment,
    Recipe,
    RecipeCategory,
    RecipeCategoryLink,
    RecipeRating,
    Store,
    User,
)
from app.services.accounts import household_for
from app.services.estimates import estimate_ingredient
from app.services.nutrition import recipe_nutrition_per_serving
from app.services.planner import build_context, week_monday
from app.services.recipe_filter import filter_recipe

router = APIRouter(prefix="/recipes", tags=["recipes"])


def _title(r: Recipe, lang: str, attr="title"):
    by = {t.lang: t for t in r.translations}
    t = by.get(lang) or by.get("pl")
    return getattr(t, attr) if t else None


def _step_ingredients(text: str, ingredients: list[tuple[str, list[str]]]) -> list[str]:
    words = normalize(text).split()
    out = []
    for code, aliases in ingredients:
        for a in aliases:
            stem = a.split()[0]
            stem = stem[: max(4, len(stem) - 2)]
            if any(w.startswith(stem) for w in words):
                out.append(code)
                break
    return out


@router.get("")
def list_recipes(
    request: Request,
    q: str | None = Query(default=None, max_length=80),
    category: str | None = None,
    meal_type: str | None = None,
    max_minutes: int | None = None,
    eligible_only: bool = False,
    favorites_only: bool = False,
    limit: int = Query(default=50, le=200),
    offset: int = 0,
    db: Session = Depends(get_db),
    user: User = Depends(current_user),
):
    lang = lang_of(request, user)
    stmt = select(Recipe).options(selectinload(Recipe.translations)).where(Recipe.is_published.is_(True))
    if category:
        stmt = stmt.where(
            Recipe.id.in_(
                select(RecipeCategoryLink.recipe_id)
                .join(RecipeCategory, RecipeCategory.id == RecipeCategoryLink.category_id)
                .where(RecipeCategory.code == category)
            )
        )
    if max_minutes:
        stmt = stmt.where(Recipe.prep_minutes + Recipe.cook_minutes <= max_minutes)
    favs = set(db.scalars(select(FavoriteRecipe.recipe_id).where(FavoriteRecipe.user_id == user.id)))
    rows = list(db.scalars(stmt.order_by(Recipe.code)))
    if meal_type:
        rows = [r for r in rows if meal_type in r.meal_types]
    if q:
        nq = normalize(q)
        rows = [r for r in rows if any(nq in normalize(t.title) for t in r.translations)]
    if favorites_only:
        rows = [r for r in rows if r.id in favs]
    hh = household_for(db, user)
    ctx = build_context(db, user, hh, week_monday(clock.today()), lang=lang)
    out = []
    for r in rows:
        data = ctx.recipes.get(r.id)
        fr = filter_recipe(data, ctx.ingredients, ctx.constraints) if data else None
        if eligible_only and not (fr and fr.eligible):
            continue
        n = recipe_nutrition_per_serving(data, ctx.ingredients) if data else None
        out.append(
            {
                "id": r.id,
                "code": r.code,
                "title": _title(r, lang),
                "image_url": r.image_url,
                "meal_types": r.meal_types,
                "total_minutes": r.prep_minutes + r.cook_minutes,
                "difficulty": r.difficulty,
                "servings": r.servings,
                "tags": r.tags,
                "kcal_per_serving": round(n.kcal) if n else None,
                "is_favorite": r.id in favs,
                "eligible": fr.eligible if fr else None,
                "ineligible_reasons": fr.reasons if fr else [],
            }
        )
    total = len(out)
    return {"items": out[offset : offset + limit], "total": total, "limit": limit, "offset": offset}


@router.get("/{recipe_id}")
def recipe_detail(
    recipe_id: int,
    request: Request,
    servings: int | None = Query(default=None, ge=1, le=40),
    db: Session = Depends(get_db),
    user: User = Depends(current_user),
):
    lang = lang_of(request, user)
    r = db.get(Recipe, recipe_id)
    if r is None or not r.is_published:
        raise NotFound("Recipe not found")
    hh = household_for(db, user)
    ctx = build_context(db, user, hh, week_monday(clock.today()), lang=lang)
    data = ctx.recipes[r.id]
    fr = filter_recipe(data, ctx.ingredients, ctx.constraints)
    servings = servings or r.servings
    factor = Decimal(servings) / Decimal(r.servings)
    n = recipe_nutrition_per_serving(data, ctx.ingredients)
    stores = {s.id: s.name for s in db.scalars(select(Store))}
    eq_names = {e.code: e.names.get(lang, e.names["pl"]) for e in db.scalars(select(KitchenEquipment))}
    ing_rows = {
        i.id: i
        for i in db.scalars(
            select(Ingredient)
            .options(selectinload(Ingredient.aliases))
            .where(Ingredient.id.in_([ri.ingredient_id for ri in r.ingredients]))
        )
    }
    subs = {}
    for s in db.scalars(select(IngredientSubstitution).where(IngredientSubstitution.ingredient_id.in_(list(ing_rows)))):
        subs.setdefault(s.ingredient_id, []).append(
            {"ingredient_id": s.substitute_id, "ratio_pct": s.ratio_pct, "note": (s.note or {}).get(lang)}
        )
    ingredients, allergens = [], {}
    used_total = package_total = 0
    unknown_prices = []
    for ri in r.ingredients:
        ing = ctx.ingredients[ri.ingredient_id]
        qty = ri.quantity * factor
        dropped = ri.ingredient_id in fr.dropped_optional
        est = None
        if not ri.is_optional:
            est = estimate_ingredient(ctx.offers.get(ing.id, []), qty, ctx.shopper)
            if est:
                used_total += est["used_cost_grosze"]
                package_total += est["package_cost_grosze"]
                est["store"] = stores.get(est["store_id"])
            else:
                unknown_prices.append(ing.code)
        for code, level in ing.allergens.items():
            if allergens.get(code) != "contains":
                allergens[code] = level
        ingredients.append(
            {
                "ingredient_id": ing.id,
                "code": ing.code,
                "name": ing.name,
                "quantity": qty.normalize(),
                "unit": ing.base_unit,
                "optional": ri.is_optional,
                "dropped_for_you": dropped,
                "category": ing.category,
                "allergens": ing.allergens,
                "estimate": est,
                "substitutions": subs.get(ing.id, []),
            }
        )
    step_ings = [
        (ctx.ingredients[ri.ingredient_id].code, [a for a in ctx.ingredients[ri.ingredient_id].aliases])
        for ri in r.ingredients
    ]
    rating = db.execute(select(func.avg(RecipeRating.rating), func.count()).where(RecipeRating.recipe_id == r.id)).one()
    my_rating = db.scalar(
        select(RecipeRating.rating).where(RecipeRating.recipe_id == r.id, RecipeRating.user_id == user.id)
    )
    return {
        "id": r.id,
        "code": r.code,
        "title": _title(r, lang),
        "description": _title(r, lang, "description"),
        "storage_notes": _title(r, lang, "storage_notes"),
        "image_url": r.image_url,
        "difficulty": r.difficulty,
        "prep_minutes": r.prep_minutes,
        "cook_minutes": r.cook_minutes,
        "base_servings": r.servings,
        "servings": servings,
        "meal_types": r.meal_types,
        "tags": r.tags,
        "cuisine": r.cuisine,
        "categories": list(data.categories),
        "fridge_days": r.fridge_days,
        "freezable": r.freezable,
        "source": r.source,
        "is_verified": r.is_verified,
        "nutrition_per_serving": n.as_dict(),
        "nutrition_total": n.scaled(Decimal(servings)).as_dict(),
        "cost": {
            "used_ingredients_grosze": used_total,
            "packages_grosze": package_total,
            "per_serving_grosze": math.floor(used_total / servings + 0.5) if servings else None,
            "unknown_prices": unknown_prices,
            "demo_prices": any(i["estimate"] and i["estimate"]["confidence"] == "demo" for i in ingredients),
        },
        "equipment": [
            {
                "code": e.equipment_code,
                "name": eq_names.get(e.equipment_code),
                "alternative": e.alternative_code,
                "alternative_name": eq_names.get(e.alternative_code) if e.alternative_code else None,
                "alternative_note": (e.alternative_note or {}).get(lang),
                "using_alternative": e.equipment_code in fr.used_alternatives,
            }
            for e in r.equipment
        ],
        "allergens": allergens,
        "allergen_disclaimer": "check_packaging",
        "ingredients": ingredients,
        "steps": [
            {
                "position": s.position + 1,
                "text": s.text.get(lang) or s.text["pl"],
                "timer_seconds": s.timer_seconds,
                "ingredient_codes": _step_ingredients(s.text.get("pl", ""), step_ings),
            }
            for s in r.steps
        ],
        "eligible": fr.eligible,
        "ineligible_reasons": fr.reasons,
        "warnings": fr.warnings,
        "is_favorite": db.scalar(
            select(FavoriteRecipe.id).where(FavoriteRecipe.user_id == user.id, FavoriteRecipe.recipe_id == r.id)
        )
        is not None,
        "rating": {"average": float(rating[0]) if rating[0] else None, "count": rating[1], "mine": my_rating},
    }


@router.put("/{recipe_id}/favorite", status_code=204)
def favorite(recipe_id: int, db: Session = Depends(get_db), user: User = Depends(current_user)):
    if db.get(Recipe, recipe_id) is None:
        raise NotFound("Recipe not found")
    if not db.scalar(
        select(FavoriteRecipe).where(FavoriteRecipe.user_id == user.id, FavoriteRecipe.recipe_id == recipe_id)
    ):
        db.add(FavoriteRecipe(user_id=user.id, recipe_id=recipe_id))
    db.commit()


@router.delete("/{recipe_id}/favorite", status_code=204)
def unfavorite(recipe_id: int, db: Session = Depends(get_db), user: User = Depends(current_user)):
    db.execute(delete(FavoriteRecipe).where(FavoriteRecipe.user_id == user.id, FavoriteRecipe.recipe_id == recipe_id))
    db.commit()


class RatingIn(BaseModel):
    rating: int = Field(ge=1, le=5)
    comment: str | None = Field(default=None, max_length=1000)


@router.put("/{recipe_id}/rating")
def rate(recipe_id: int, body: RatingIn, db: Session = Depends(get_db), user: User = Depends(current_user)):
    if db.get(Recipe, recipe_id) is None:
        raise NotFound("Recipe not found")
    rr = db.scalar(select(RecipeRating).where(RecipeRating.user_id == user.id, RecipeRating.recipe_id == recipe_id))
    if rr is None:
        rr = RecipeRating(user_id=user.id, recipe_id=recipe_id, rating=body.rating)
        db.add(rr)
    rr.rating, rr.comment = body.rating, body.comment
    db.commit()
    return {"rating": rr.rating}
