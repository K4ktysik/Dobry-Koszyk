"""Shopping lists generated from plans (+ manual items), offline-friendly via client UUIDs."""

from __future__ import annotations

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core import clock
from app.models import MealPlan, ShoppingList, ShoppingListItem


def sync_shopping_list(db: Session, plan: MealPlan, lines, ctx) -> ShoppingList:
    sl = db.scalar(select(ShoppingList).where(ShoppingList.meal_plan_id == plan.id))
    if sl is None:
        sl = ShoppingList(
            household_id=plan.household_id,
            meal_plan_id=plan.id,
            name=f"Zakupy {plan.week_start.isoformat()}",
            version=0,
        )
        db.add(sl)
        db.flush()
    existing = {(i.ingredient_id, i.offer_id): i for i in sl.items if not i.is_manual}
    keep: set[int] = set()
    for line in lines:
        o, q = line.offer, line.quote
        ing = ctx.ingredients[line.ingredient_id]
        item = existing.get((ing.id, o.id))
        if item is None:
            item = ShoppingListItem(ingredient_id=ing.id, offer_id=o.id)
            sl.items.append(item)
        item.store_id = o.store_id
        item.name = o.product_name
        item.category = ing.category
        item.quantity_needed = line.needed
        item.unit = ing.base_unit
        item.package_count = q.units
        item.package_quantity = o.package_quantity
        item.regular_total_grosze = q.regular_total
        item.final_total_grosze = q.final_total
        item.savings_grosze = q.savings
        item.promotion_id = q.promotion.id if q.promotion else None
        item.promo_note = q.promotion.description if q.promotion else None
        item.promo_valid_to = q.promotion.valid_to if q.promotion else None
        item.price_confidence = o.confidence
        item.note = "pantry_unknown_quantity" if ing.id in ctx.pantry_unknown_qty else None
        db.flush()
        keep.add(item.id)
    for item in list(sl.items):
        if not item.is_manual and item.id not in keep:
            sl.items.remove(item)
    sl.version += 1
    db.flush()
    return sl


def list_totals(sl: ShoppingList) -> dict:
    priced = [i for i in sl.items if i.final_total_grosze is not None]
    return {
        "total_grosze": sum(i.final_total_grosze for i in priced),
        "regular_grosze": sum(i.regular_total_grosze or 0 for i in priced),
        "savings_grosze": sum(i.savings_grosze for i in priced),
        "remaining_grosze": sum(i.final_total_grosze for i in priced if not i.is_checked),
        "checked_count": sum(1 for i in sl.items if i.is_checked),
        "count": len(sl.items),
        "unpriced_count": len(sl.items) - len(priced),
    }


def set_checked(item: ShoppingListItem, checked: bool) -> None:
    item.is_checked = checked
    item.checked_at = clock.now() if checked else None
