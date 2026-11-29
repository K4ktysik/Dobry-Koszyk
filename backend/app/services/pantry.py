"""Virtual fridge. Quantities change ONLY through transactions (add/consume/adjust/discard/undo).

PantryItem.quantity is a cached sum of its transactions, updated in the same DB transaction.
"""

from __future__ import annotations

from datetime import date, timedelta
from decimal import Decimal

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core import clock
from app.core.errors import AppError, Conflict
from app.models import Ingredient, MealPlanItem, PantryItem, PantryTransaction, Recipe, ShoppingList


def _tx(
    db: Session,
    item: PantryItem,
    kind: str,
    delta: Decimal | None,
    user_id: int | None,
    reason=None,
    ref_type=None,
    ref_id=None,
) -> PantryTransaction:
    t = PantryTransaction(
        pantry_item_id=item.id,
        user_id=user_id,
        kind=kind,
        delta=delta,
        reason=reason,
        ref_type=ref_type,
        ref_id=ref_id,
        created_at=clock.now(),
    )
    db.add(t)
    db.flush()
    return t


def add_item(
    db: Session,
    household_id: int,
    *,
    name: str,
    unit: str,
    quantity: Decimal | None,
    ingredient_id: int | None = None,
    storage: str = "cupboard",
    expires_on: date | None = None,
    purchased_on: date | None = None,
    category: str | None = None,
    user_id: int | None = None,
    ref_type: str | None = None,
    ref_id: int | None = None,
) -> PantryItem:
    if ingredient_id is not None:
        ing = db.get(Ingredient, ingredient_id)
        if ing is None:
            raise AppError("Unknown ingredient", code="unknown_ingredient", status_code=404)
        if unit != ing.base_unit:
            raise AppError(f"Unit must be '{ing.base_unit}' for this ingredient", code="unit_mismatch")
        category = category or ing.category
    if quantity is not None and quantity < 0:
        raise AppError("Quantity cannot be negative", code="negative_quantity")
    item = PantryItem(
        household_id=household_id,
        ingredient_id=ingredient_id,
        name=name,
        unit=unit,
        quantity=Decimal(0) if quantity is not None else None,
        quantity_known=quantity is not None,
        storage=storage,
        expires_on=expires_on,
        purchased_on=purchased_on,
        category=category,
    )
    db.add(item)
    db.flush()
    if quantity is not None:
        item.quantity = quantity
    _tx(db, item, "add", quantity, user_id, "initial", ref_type, ref_id)
    return item


def change(
    db: Session,
    item: PantryItem,
    delta: Decimal,
    kind: str,
    user_id: int | None,
    reason: str | None = None,
    ref_type: str | None = None,
    ref_id: int | None = None,
) -> PantryTransaction:
    if kind not in ("add", "consume", "adjust", "discard"):
        raise AppError("invalid transaction kind", code="invalid_kind")
    if not item.quantity_known:
        if kind == "adjust" and delta is not None:
            # turning an "unknown amount" item into a known one
            item.quantity_known = True
            item.quantity = Decimal(0)
        else:
            raise Conflict("Quantity of this item is unknown — set it first.", code="quantity_unknown")
    new = (item.quantity or Decimal(0)) + delta
    if new < 0:
        raise Conflict(
            "Not enough quantity in stock",
            code="insufficient_stock",
            details={"available": str(item.quantity), "requested": str(-delta)},
        )
    item.quantity = new
    return _tx(db, item, kind, delta, user_id, reason, ref_type, ref_id)


def undo(db: Session, tx: PantryTransaction, user_id: int | None) -> PantryTransaction:
    if tx.reverted_by_id is not None:
        raise Conflict("Transaction already reverted", code="already_reverted")
    if tx.kind == "undo":
        raise Conflict("Cannot undo an undo", code="invalid_undo")
    item = db.get(PantryItem, tx.pantry_item_id)
    if tx.delta is not None:
        new = (item.quantity or Decimal(0)) - tx.delta
        if new < 0:
            raise Conflict("Undo would make stock negative", code="insufficient_stock")
        item.quantity = new
    rev = _tx(db, item, "undo", -tx.delta if tx.delta is not None else None, user_id, f"undo:{tx.id}")
    tx.reverted_by_id = rev.id
    return rev


def consume_for_meal(db: Session, plan_item: MealPlanItem, household_id: int, user_id: int | None) -> dict:
    """Write off the ingredients of a cooked meal from the pantry, earliest expiry first."""
    recipe = db.get(Recipe, plan_item.recipe_id)
    consumed, short = [], []
    dropped = set(plan_item.notes.get("dropped_optional", [])) if plan_item.notes else set()
    for ri in recipe.ingredients:
        if ri.is_optional:
            continue
        ing = db.get(Ingredient, ri.ingredient_id)
        if ing.code in dropped:
            continue
        need = ri.quantity * plan_item.portions_pct / (100 * recipe.servings)
        stock = list(
            db.scalars(
                select(PantryItem).where(
                    PantryItem.household_id == household_id,
                    PantryItem.ingredient_id == ri.ingredient_id,
                    PantryItem.quantity_known.is_(True),
                    PantryItem.quantity > 0,
                    PantryItem.unit == ing.base_unit,
                )
            )
        )
        stock.sort(key=lambda p: (p.expires_on or date.max, p.id))
        for p in stock:
            if need <= 0:
                break
            take = min(need, p.quantity)
            change(db, p, -take, "consume", user_id, "cooked", "meal_plan_item", plan_item.id)
            consumed.append({"pantry_item_id": p.id, "ingredient": ing.code, "quantity": str(take)})
            need -= take
        if need > 0:
            short.append(
                {"ingredient": ing.code, "missing": str(need.quantize(Decimal("0.001"))), "unit": ing.base_unit}
            )
    return {"consumed": consumed, "not_in_pantry": short}


def revert_meal_consumption(db: Session, plan_item: MealPlanItem, user_id: int | None) -> int:
    txs = db.scalars(
        select(PantryTransaction).where(
            PantryTransaction.ref_type == "meal_plan_item",
            PantryTransaction.ref_id == plan_item.id,
            PantryTransaction.kind == "consume",
            PantryTransaction.reverted_by_id.is_(None),
        )
    )
    n = 0
    for t in list(txs):
        undo(db, t, user_id)
        n += 1
    return n


def add_from_shopping_list(
    db: Session, sl: ShoppingList, user_id: int | None, item_ids: list[int] | None = None
) -> list[PantryItem]:
    today = clock.today()
    created = []
    for it in sl.items:
        if it.added_to_pantry or not it.is_checked:
            continue
        if item_ids is not None and it.id not in item_ids:
            continue
        ing = db.get(Ingredient, it.ingredient_id) if it.ingredient_id else None
        qty = (it.package_quantity * it.package_count) if it.package_quantity is not None else None
        expires = today + timedelta(days=ing.shelf_life_days) if ing and ing.shelf_life_days else None
        created.append(
            add_item(
                db,
                sl.household_id,
                name=ing and _ing_name(ing) or it.name,
                unit=it.unit or (ing.base_unit if ing else "pcs"),
                quantity=qty,
                ingredient_id=ing.id if ing else None,
                storage=ing.default_storage if ing else "cupboard",
                expires_on=expires,
                purchased_on=today,
                user_id=user_id,
                ref_type="shopping_list_item",
                ref_id=it.id,
            )
        )
        it.added_to_pantry = True
    db.flush()
    return created


def _ing_name(ing: Ingredient) -> str:
    for a in ing.aliases:
        if a.is_primary and a.lang == "pl":
            return a.name
    return ing.code
