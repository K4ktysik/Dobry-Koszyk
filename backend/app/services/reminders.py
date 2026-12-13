"""What the bot tells users on its own: food that expires soon (everyone who allows reminders) and promotions on
products from the shopping list (Premium). Read from the app's synced document; nothing is sent twice."""

from dataclasses import dataclass
from datetime import date

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.catalog import Product, ProductOffer, Promotion, Store


@dataclass(frozen=True)
class Expiring:
    name: str
    expires_on: date
    days_left: int


@dataclass(frozen=True)
class PromoAlert:
    promotion_id: int
    item: str
    product: str
    store: str
    price_grosze: int | None
    regular_grosze: int
    valid_to: date
    demo: bool


def _doc(snapshot: dict | None, key: str) -> dict:
    entry = ((snapshot or {}).get("keys") or {}).get(key) or {}
    data = entry.get("data")
    return data if isinstance(data, dict) else {}


def expiring_items(snapshot: dict | None, today: date, days: int) -> list[Expiring]:
    """Pantry items (not used up) that expire within `days` days or have expired in the last 2 days."""
    out = []
    for it in _doc(snapshot, "pantry").get("items") or []:
        if not isinstance(it, dict) or not it.get("expires_on"):
            continue
        if it.get("quantity_known") and (it.get("quantity") or 0) <= 0:
            continue
        try:
            exp = date.fromisoformat(str(it["expires_on"])[:10])
        except ValueError:
            continue
        left = (exp - today).days
        if -2 <= left <= days:
            out.append(Expiring(str(it.get("name") or "?")[:80], exp, left))
    return sorted(out, key=lambda e: (e.expires_on, e.name))


def shopping_ingredients(snapshot: dict | None) -> dict[int, str]:
    """Ingredient id -> name as shown in the user's list (unchecked items only)."""
    out: dict[int, str] = {}
    for it in _doc(snapshot, "shopping").get("items") or []:
        if isinstance(it, dict) and not it.get("is_checked") and isinstance(it.get("ingredient_id"), int):
            out.setdefault(it["ingredient_id"], str(it.get("name") or "")[:80])
    return out


def _promo_price(regular: int, kind: str, params: dict) -> int | None:
    try:
        if kind == "percent":
            return regular - regular * int(params["percent_bp"]) // 10000
        if kind == "fixed_price":
            return min(int(params["price_grosze"]), regular)
    except (KeyError, TypeError, ValueError):
        return None
    return None  # multi-buy etc.: described in words


def promotions_for(
    db: Session, items: dict[int, str], today: date, include_demo: bool, already: set[int] | None = None
) -> list[PromoAlert]:
    if not items:
        return []
    rows = db.execute(
        select(Promotion, ProductOffer, Product, Store)
        .join(ProductOffer, Promotion.offer_id == ProductOffer.id)
        .join(Product, ProductOffer.product_id == Product.id)
        .join(Store, ProductOffer.store_id == Store.id)
        .where(
            Product.ingredient_id.in_(items.keys()),
            ProductOffer.is_active.is_(True),
            Promotion.valid_from <= today,
            Promotion.valid_to >= today,
        )
    ).all()
    out = []
    for promo, offer, product, store in rows:
        demo = promo.confidence == "demo" or offer.confidence == "demo"
        if (demo and not include_demo) or (already and promo.id in already):
            continue
        out.append(
            PromoAlert(
                promotion_id=promo.id,
                item=items[product.ingredient_id],
                product=product.name,
                store=store.name,
                price_grosze=_promo_price(offer.regular_price_grosze, promo.kind, promo.params or {}),
                regular_grosze=offer.regular_price_grosze,
                valid_to=promo.valid_to,
                demo=demo,
            )
        )
    out.sort(key=lambda a: (a.item, a.price_grosze or a.regular_grosze))
    return out
