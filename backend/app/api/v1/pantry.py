from datetime import date
from decimal import Decimal
from typing import Literal

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.deps import current_user
from app.core import clock
from app.core.db import get_db
from app.core.errors import NotFound
from app.core.units import to_base
from app.models import Ingredient, PantryItem, PantryTransaction, User
from app.services.accounts import household_for
from app.services.pantry import add_item, change, undo

router = APIRouter(prefix="/pantry", tags=["pantry"])
Storage = Literal["fridge", "freezer", "cupboard"]


class PantryIn(BaseModel):
    ingredient_code: str | None = None
    name: str | None = Field(default=None, max_length=255)
    quantity: Decimal | None = Field(default=None, ge=0)
    unit: str = "g"
    storage: Storage | None = None
    expires_on: date | None = None
    purchased_on: date | None = None


class PantryPatch(BaseModel):
    name: str | None = Field(default=None, max_length=255)
    storage: Storage | None = None
    expires_on: date | None = None


class TxIn(BaseModel):
    kind: Literal["add", "consume", "adjust", "discard"]
    quantity: Decimal = Field(gt=0)
    unit: str | None = None
    reason: str | None = Field(default=None, max_length=64)


def item_dict(p: PantryItem, today: date) -> dict:
    days_left = (p.expires_on - today).days if p.expires_on else None
    return {
        "id": p.id,
        "ingredient_id": p.ingredient_id,
        "name": p.name,
        "category": p.category,
        "unit": p.unit,
        "quantity": p.quantity,
        "quantity_known": p.quantity_known,
        "storage": p.storage,
        "expires_on": p.expires_on,
        "purchased_on": p.purchased_on,
        "days_left": days_left,
        "expired": days_left is not None and days_left < 0,
        "expiring_soon": days_left is not None and 0 <= days_left <= 3,
    }


def _item(db: Session, user: User, item_id: int, min_role="viewer") -> PantryItem:
    p = db.get(PantryItem, item_id)
    if p is None:
        raise NotFound("Pantry item not found")
    household_for(db, user, p.household_id, min_role)
    return p


@router.get("")
def list_items(include_empty: bool = False, db: Session = Depends(get_db), user: User = Depends(current_user)):
    hh = household_for(db, user)
    today = clock.today()
    rows = db.scalars(
        select(PantryItem)
        .where(PantryItem.household_id == hh.id)
        .order_by(PantryItem.expires_on.nulls_last(), PantryItem.id)
    )
    items = [item_dict(p, today) for p in rows if include_empty or not p.quantity_known or (p.quantity or 0) > 0]
    return {
        "items": items,
        "expiring_soon": sum(i["expiring_soon"] for i in items),
        "expired": sum(i["expired"] for i in items),
    }


@router.post("", status_code=201)
def create(body: PantryIn, db: Session = Depends(get_db), user: User = Depends(current_user)):
    hh = household_for(db, user, min_role="editor")
    ing = None
    if body.ingredient_code:
        ing = db.scalar(select(Ingredient).where(Ingredient.code == body.ingredient_code))
        if ing is None:
            raise NotFound("Unknown ingredient")
    unit, qty = body.unit, body.quantity
    if qty is not None:
        base, qty = to_base(qty, body.unit)
        unit = base.value
    elif body.unit in ("kg", "l"):
        unit = "g" if body.unit == "kg" else "ml"
    from app.services.catalog import alias_name

    name = body.name or (alias_name(ing.aliases, user.language) if ing else None)
    if not name:
        from app.core.errors import AppError

        raise AppError("Name or ingredient_code required", code="name_required")
    p = add_item(
        db,
        hh.id,
        name=name,
        unit=unit,
        quantity=qty,
        ingredient_id=ing.id if ing else None,
        storage=body.storage or (ing.default_storage if ing else "cupboard"),
        expires_on=body.expires_on,
        purchased_on=body.purchased_on,
        user_id=user.id,
    )
    db.commit()
    return item_dict(p, clock.today())


@router.patch("/{item_id}")
def patch(item_id: int, body: PantryPatch, db: Session = Depends(get_db), user: User = Depends(current_user)):
    p = _item(db, user, item_id, "editor")
    for k, v in body.model_dump(exclude_unset=True).items():
        setattr(p, k, v)
    db.commit()
    return item_dict(p, clock.today())


@router.post("/{item_id}/transactions", status_code=201)
def transaction(item_id: int, body: TxIn, db: Session = Depends(get_db), user: User = Depends(current_user)):
    p = _item(db, user, item_id, "editor")
    qty = body.quantity
    if body.unit and body.unit != p.unit:
        base, qty = to_base(qty, body.unit)
        if base.value != p.unit:
            from app.core.errors import AppError

            raise AppError("Unit incompatible with item", code="unit_mismatch")
    delta = qty if body.kind == "add" else -qty
    if body.kind == "adjust":
        delta = qty - (p.quantity or Decimal(0)) if p.quantity_known else qty  # adjust == set to value
    tx = change(db, p, delta, body.kind, user.id, body.reason)
    db.commit()
    return {"transaction_id": tx.id, "item": item_dict(p, clock.today())}


@router.get("/{item_id}/transactions")
def history(item_id: int, db: Session = Depends(get_db), user: User = Depends(current_user)):
    p = _item(db, user, item_id)
    return [
        {
            "id": t.id,
            "kind": t.kind,
            "delta": t.delta,
            "reason": t.reason,
            "ref_type": t.ref_type,
            "ref_id": t.ref_id,
            "reverted": t.reverted_by_id is not None,
            "created_at": t.created_at,
        }
        for t in db.scalars(
            select(PantryTransaction).where(PantryTransaction.pantry_item_id == p.id).order_by(PantryTransaction.id)
        )
    ]


@router.post("/transactions/{tx_id}/undo")
def undo_tx(tx_id: int, db: Session = Depends(get_db), user: User = Depends(current_user)):
    tx = db.get(PantryTransaction, tx_id)
    if tx is None:
        raise NotFound("Transaction not found")
    p = _item(db, user, tx.pantry_item_id, "editor")
    undo(db, tx, user.id)
    db.commit()
    return item_dict(p, clock.today())
