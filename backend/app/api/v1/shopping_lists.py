from decimal import Decimal

from fastapi import APIRouter, Depends, Query
from fastapi.responses import PlainTextResponse
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.deps import current_user
from app.api.v1.serializers import shopping_dict
from app.core.db import get_db
from app.core.errors import NotFound
from app.core.money import grosze_to_pln_str
from app.models import MealPlan, ShoppingList, ShoppingListItem, User
from app.services.accounts import household_for
from app.services.pantry import add_from_shopping_list
from app.services.shopping import set_checked

router = APIRouter(prefix="/shopping-lists", tags=["shopping-lists"])


class ManualItemIn(BaseModel):
    client_uuid: str | None = Field(default=None, max_length=64)
    name: str = Field(min_length=1, max_length=255)
    quantity: Decimal | None = Field(default=None, gt=0)
    unit: str | None = Field(default=None, max_length=4)
    category: str | None = None


class ItemPatch(BaseModel):
    is_checked: bool | None = None
    name: str | None = Field(default=None, max_length=255)


class SyncOp(BaseModel):
    op: str = Field(pattern="^(check|uncheck|add|delete)$")
    item_id: int | None = None
    item: ManualItemIn | None = None


class SyncIn(BaseModel):
    ops: list[SyncOp] = Field(max_length=500)


class ToPantryIn(BaseModel):
    item_ids: list[int] | None = None


def _list(db: Session, user: User, list_id: int, min_role="viewer") -> ShoppingList:
    sl = db.get(ShoppingList, list_id)
    if sl is None:
        raise NotFound("Shopping list not found")
    household_for(db, user, sl.household_id, min_role)
    return sl


def _add_manual(sl: ShoppingList, body: ManualItemIn) -> ShoppingListItem:
    if body.client_uuid:  # idempotent create for offline clients
        for i in sl.items:
            if i.client_uuid == body.client_uuid:
                return i
    item = ShoppingListItem(
        client_uuid=body.client_uuid,
        name=body.name,
        quantity_needed=body.quantity,
        unit=body.unit,
        category=body.category or "other",
        is_manual=True,
        package_count=1,
    )
    sl.items.append(item)
    return item


@router.get("/current")
def current(db: Session = Depends(get_db), user: User = Depends(current_user)):
    hh = household_for(db, user)
    plan = db.scalar(
        select(MealPlan)
        .where(MealPlan.household_id == hh.id, MealPlan.status == "active")
        .order_by(MealPlan.week_start.desc(), MealPlan.id.desc())
    )
    sl = plan and db.scalar(select(ShoppingList).where(ShoppingList.meal_plan_id == plan.id))
    if not sl:
        raise NotFound("No shopping list yet", code="no_list")
    return shopping_dict(db, sl)


@router.get("/{list_id}")
def get_list(list_id: int, db: Session = Depends(get_db), user: User = Depends(current_user)):
    return shopping_dict(db, _list(db, user, list_id))


@router.patch("/{list_id}/items/{item_id}")
def patch_item(
    list_id: int, item_id: int, body: ItemPatch, db: Session = Depends(get_db), user: User = Depends(current_user)
):
    sl = _list(db, user, list_id, "editor")
    item = next((i for i in sl.items if i.id == item_id), None)
    if item is None:
        raise NotFound("Item not found")
    if body.is_checked is not None:
        set_checked(item, body.is_checked)
    if body.name and item.is_manual:
        item.name = body.name
    sl.version += 1
    db.commit()
    return shopping_dict(db, sl)


@router.post("/{list_id}/items", status_code=201)
def add_item(list_id: int, body: ManualItemIn, db: Session = Depends(get_db), user: User = Depends(current_user)):
    sl = _list(db, user, list_id, "editor")
    _add_manual(sl, body)
    sl.version += 1
    db.commit()
    return shopping_dict(db, sl)


@router.delete("/{list_id}/items/{item_id}")
def delete_item(list_id: int, item_id: int, db: Session = Depends(get_db), user: User = Depends(current_user)):
    sl = _list(db, user, list_id, "editor")
    item = next((i for i in sl.items if i.id == item_id), None)
    if item is None:
        raise NotFound("Item not found")
    sl.items.remove(item)
    sl.version += 1
    db.commit()
    return shopping_dict(db, sl)


@router.post("/{list_id}/sync")
def sync(list_id: int, body: SyncIn, db: Session = Depends(get_db), user: User = Depends(current_user)):
    """Apply operations queued while offline. Ops are idempotent; unknown items are reported, not fatal."""
    sl = _list(db, user, list_id, "editor")
    results = []
    by_id = {i.id: i for i in sl.items}
    for op in body.ops:
        if op.op in ("check", "uncheck"):
            it = by_id.get(op.item_id)
            if it is None:
                results.append({"op": op.op, "item_id": op.item_id, "status": "not_found"})
                continue
            set_checked(it, op.op == "check")
            results.append({"op": op.op, "item_id": op.item_id, "status": "ok"})
        elif op.op == "add" and op.item:
            it = _add_manual(sl, op.item)
            db.flush()
            results.append({"op": "add", "client_uuid": op.item.client_uuid, "item_id": it.id, "status": "ok"})
        elif op.op == "delete":
            it = by_id.get(op.item_id)
            if it is not None:
                sl.items.remove(it)
            results.append({"op": "delete", "item_id": op.item_id, "status": "ok" if it else "not_found"})
    sl.version += 1
    db.commit()
    return {"results": results, "list": shopping_dict(db, sl)}


@router.post("/{list_id}/to-pantry")
def to_pantry(list_id: int, body: ToPantryIn, db: Session = Depends(get_db), user: User = Depends(current_user)):
    sl = _list(db, user, list_id, "editor")
    created = add_from_shopping_list(db, sl, user.id, body.item_ids)
    db.commit()
    return {"added": len(created), "list": shopping_dict(db, sl)}


@router.get("/{list_id}/export", response_class=PlainTextResponse)
def export(
    list_id: int,
    group: str = Query(default="store", pattern="^(store|category)$"),
    db: Session = Depends(get_db),
    user: User = Depends(current_user),
):
    sl = _list(db, user, list_id)
    data = shopping_dict(db, sl)
    groups: dict[str, list] = {}
    for i in data["items"]:
        key = (i["store"] or {}).get("name", "—") if group == "store" else (i["category"] or "—")
        groups.setdefault(key, []).append(i)
    lines = [sl.name, ""]
    for g, items in groups.items():
        lines.append(f"## {g}")
        for i in items:
            mark = "[x]" if i["is_checked"] else "[ ]"
            qty = f" ×{i['package_count']}" if not i["is_manual"] else ""
            price = f" — {grosze_to_pln_str(i['final_total_grosze'])}" if i["final_total_grosze"] is not None else ""
            lines.append(f"{mark} {i['name']}{qty}{price}")
        lines.append("")
    t = data["totals"]
    lines.append(f"Razem: {grosze_to_pln_str(t['total_grosze'])}")
    if any(i["price_confidence"] == "demo" for i in data["items"]):
        lines.append("Uwaga: ceny demonstracyjne (DEMO), nie są to aktualne ceny sklepów.")
    return "\n".join(lines)
