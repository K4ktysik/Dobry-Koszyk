"""Open Food Facts barcode lookup (https://world.openfoodfacts.org).

Open data (ODbL for the database, product images under CC BY-SA). Read API needs no key but requires a
descriptive User-Agent and has rate limits (see docs/DATA_SOURCES_RESEARCH.md). Provides product
name, brand, quantity and allergens — never prices.
"""

import httpx

from app.core.config import get_settings

OFF_URL = "https://world.openfoodfacts.org/api/v2/product/{code}.json"
FIELDS = (
    "code,product_name,product_name_pl,brands,quantity,allergens_tags,traces_tags,categories_tags,image_front_small_url"
)
OFF_TO_ALLERGEN = {
    "en:milk": "milk",
    "en:eggs": "eggs",
    "en:fish": "fish",
    "en:crustaceans": "crustaceans",
    "en:molluscs": "molluscs",
    "en:peanuts": "peanuts",
    "en:nuts": "nuts",
    "en:soybeans": "soy",
    "en:gluten": "gluten",
    "en:sesame-seeds": "sesame",
    "en:mustard": "mustard",
    "en:celery": "celery",
    "en:lupin": "lupin",
    "en:sulphur-dioxide-and-sulphites": "sulphites",
}


def lookup(code: str, client: httpx.Client | None = None) -> dict | None:
    s = get_settings()
    if not s.open_food_facts_enabled:
        return None
    own = client is None
    client = client or httpx.Client(timeout=8.0, headers={"User-Agent": s.open_food_facts_user_agent})
    try:
        r = client.get(OFF_URL.format(code=code), params={"fields": FIELDS})
        if r.status_code == 404:
            return None
        r.raise_for_status()
        body = r.json()
    finally:
        if own:
            client.close()
    if body.get("status") != 1:
        return None
    p = body["product"]
    allergens = {OFF_TO_ALLERGEN[t]: "contains" for t in p.get("allergens_tags", []) if t in OFF_TO_ALLERGEN}
    for t in p.get("traces_tags", []):
        if t in OFF_TO_ALLERGEN and OFF_TO_ALLERGEN[t] not in allergens:
            allergens[OFF_TO_ALLERGEN[t]] = "may_contain"
    return {
        "code": p.get("code", code),
        "name": p.get("product_name_pl") or p.get("product_name"),
        "brand": p.get("brands"),
        "quantity": p.get("quantity"),
        "allergens": allergens,
        # OFF data is crowd-sourced: absence of allergen tags does NOT mean the product is allergen-free.
        "allergens_reliable": False,
        "image_url": p.get("image_front_small_url"),
        "source": "open_food_facts",
        "license": "ODbL (database), CC BY-SA (images)",
    }
