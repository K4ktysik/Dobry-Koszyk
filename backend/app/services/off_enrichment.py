"""Open Food Facts enrichment of products with a barcode: allergens, traces, nutrition per 100 g, ingredients.

OFF data is crowd-sourced: an allergen missing from a product page does NOT mean the product is safe;
the planner keeps using the curated ingredient-level allergen data, and the app always says "check the packaging".
"""

from __future__ import annotations

import time
from datetime import timedelta

import httpx
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from app.core import clock
from app.core.config import get_settings
from app.models import Product, ProductBarcode
from app.providers.open_food_facts import OFF_TO_ALLERGEN

OFF_PRODUCT = "https://world.openfoodfacts.org/api/v2/product/{code}.json"
FIELDS = "code,product_name,allergens_tags,traces_tags,nutriments,ingredients_text_pl,ingredients_text,quantity"
NUTRIENTS = {
    "kcal": "energy-kcal_100g",
    "protein_g": "proteins_100g",
    "fat_g": "fat_100g",
    "carbs_g": "carbohydrates_100g",
    "fiber_g": "fiber_100g",
    "salt_g": "salt_100g",
}


def parse_off_product(body: dict) -> dict | None:
    if body.get("status") != 1:
        return None
    p = body["product"]
    allergens = {OFF_TO_ALLERGEN[t]: "contains" for t in p.get("allergens_tags", []) if t in OFF_TO_ALLERGEN}
    for t in p.get("traces_tags", []):
        if t in OFF_TO_ALLERGEN and OFF_TO_ALLERGEN[t] not in allergens:
            allergens[OFF_TO_ALLERGEN[t]] = "may_contain"
    n = p.get("nutriments") or {}
    nutrition = {k: n[v] for k, v in NUTRIENTS.items() if isinstance(n.get(v), int | float)}
    return {
        "allergens": allergens,
        "nutrition": nutrition or None,
        "ingredients_text": (p.get("ingredients_text_pl") or p.get("ingredients_text") or None),
    }


def enrich_products(
    db: Session, *, limit: int = 300, resync_days: int = 30, client: httpx.Client | None = None, pause_s: float = 0.7
) -> dict:
    """Fetch OFF data for up to `limit` products with a barcode not synced in the last `resync_days` days.
    Polite: one request every `pause_s` seconds; on HTTP 429 we wait (Retry-After) and retry once, then leave the
    product for the next daily run."""
    s = get_settings()
    now = clock.now()
    q = (
        select(Product, ProductBarcode.code)
        .join(ProductBarcode, ProductBarcode.product_id == Product.id)
        .where(or_(Product.off_synced_at.is_(None), Product.off_synced_at < now - timedelta(days=resync_days)))
        .order_by(Product.id)
        .limit(limit)
    )
    own = client is None
    client = client or httpx.Client(timeout=20, headers={"User-Agent": s.open_food_facts_user_agent})
    stats = {"checked": 0, "found": 0, "not_found": 0, "errors": 0}
    try:
        for product, code in db.execute(q).all():
            stats["checked"] += 1
            try:
                r = client.get(OFF_PRODUCT.format(code=code), params={"fields": FIELDS})
                if r.status_code == 429 and own:
                    time.sleep(min(60.0, float(r.headers.get("retry-after") or 20)))
                    r = client.get(OFF_PRODUCT.format(code=code), params={"fields": FIELDS})
            except (httpx.HTTPError, ValueError):
                stats["errors"] += 1
                continue
            if r.status_code == 404:
                data = None
            elif r.status_code != 200:  # rate limit / server error: retry on a later run, do not mark as synced
                stats["errors"] += 1
                stats[f"http_{r.status_code}"] = stats.get(f"http_{r.status_code}", 0) + 1
                continue
            else:
                try:
                    data = parse_off_product(r.json())
                except ValueError:
                    stats["errors"] += 1
                    continue
            product.off_synced_at = now
            if data is None:
                stats["not_found"] += 1
            else:
                stats["found"] += 1
                if data["nutrition"] or data["allergens"] or data["ingredients_text"]:
                    stats["with_data"] = stats.get("with_data", 0) + 1
                product.allergens = data["allergens"] or None
                product.nutrition = data["nutrition"]
                product.ingredients_text = data["ingredients_text"]
            if own and pause_s:
                time.sleep(pause_s)
    finally:
        if own:
            client.close()
    db.flush()
    return stats
