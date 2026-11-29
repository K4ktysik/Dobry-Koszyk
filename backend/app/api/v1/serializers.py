from decimal import Decimal

from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

from app.models import MealPlan, Recipe, ShoppingList, Store
from app.services.catalog import load_ingredients, load_recipes
from app.services.nutrition import recipe_nutrition_per_serving
from app.services.shopping import list_totals


def plan_dict(db: Session, plan: MealPlan, lang: str) -> dict:
    recipes = {
        r.id: r
        for r in db.scalars(
            select(Recipe)
            .options(selectinload(Recipe.translations))
            .where(Recipe.id.in_({i.recipe_id for i in plan.items}))
        )
    }
    datas = load_recipes(db, lang, only_published=False)
    ings = load_ingredients(db, lang)
    stores = {s.id: {"code": s.code, "name": s.name} for s in db.scalars(select(Store))}
    items = []
    for it in sorted(plan.items, key=lambda i: (i.day, i.slot_order)):
        r = recipes[it.recipe_id]
        title = next((t.title for t in r.translations if t.lang == lang), None) or r.code
        n = recipe_nutrition_per_serving(datas[r.id], ings)
        portions = Decimal(it.portions_pct) / 100
        items.append(
            {
                "id": it.id,
                "day": it.day,
                "meal_type": it.meal_type,
                "recipe_id": r.id,
                "recipe_code": r.code,
                "title": title,
                "image_url": r.image_url,
                "total_minutes": r.prep_minutes + r.cook_minutes,
                "kcal_per_portion": round(n.kcal),
                "portions": float(portions),
                "portions_pct": it.portions_pct,
                "cost_grosze": it.cost_grosze,
                "cost_per_portion_grosze": round(Decimal(it.cost_grosze) / portions)
                if it.cost_grosze is not None
                else None,
                "prep_day": it.prep_day,
                "cooked": it.cooked_at is not None,
                "notes": it.notes or {},
            }
        )
    summary = dict(plan.summary or {})
    summary["stores"] = [{**s, **stores.get(s["store_id"], {})} for s in summary.get("stores", [])]
    sl = db.scalar(select(ShoppingList).where(ShoppingList.meal_plan_id == plan.id))
    return {
        "id": plan.id,
        "week_start": plan.week_start,
        "status": plan.status,
        "version": plan.version,
        "optimization_mode": plan.optimization_mode,
        "solver_status": plan.solver_status,
        "summary": summary,
        "items": items,
        "shopping_list_id": sl.id if sl else None,
    }


def shopping_dict(db: Session, sl: ShoppingList) -> dict:
    stores = {s.id: {"code": s.code, "name": s.name, "brand_color": s.brand_color} for s in db.scalars(select(Store))}
    return {
        "id": sl.id,
        "name": sl.name,
        "meal_plan_id": sl.meal_plan_id,
        "version": sl.version,
        "updated_at": sl.updated_at,
        "totals": list_totals(sl),
        "items": [
            {
                "id": i.id,
                "client_uuid": i.client_uuid,
                "name": i.name,
                "category": i.category,
                "ingredient_id": i.ingredient_id,
                "store": stores.get(i.store_id),
                "quantity_needed": i.quantity_needed,
                "unit": i.unit,
                "package_count": i.package_count,
                "package_quantity": i.package_quantity,
                "regular_total_grosze": i.regular_total_grosze,
                "final_total_grosze": i.final_total_grosze,
                "savings_grosze": i.savings_grosze,
                "promo_note": i.promo_note,
                "promo_valid_to": i.promo_valid_to,
                "price_confidence": i.price_confidence,
                "note": i.note,
                "is_manual": i.is_manual,
                "is_checked": i.is_checked,
                "added_to_pantry": i.added_to_pantry,
            }
            for i in sl.items
        ],
    }
