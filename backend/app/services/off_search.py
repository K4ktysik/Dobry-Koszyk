"""Brand search for the app's product editor: Open Food Facts full-text search restricted to Poland.

OFF asks API users to keep search at ~10 requests/minute, so the server: caches answers for a day per query,
allows at most `off_search_per_minute` upstream calls server-wide, and limits each client (see the endpoint).
Data: © Open Food Facts contributors, ODbL. Only product facts are returned (no prices).
"""

from __future__ import annotations

import time
from collections.abc import Callable
from decimal import Decimal, InvalidOperation

import httpx

from app.core.config import get_settings
from app.core.text import normalize

URL = "https://world.openfoodfacts.org/cgi/search.pl"
FIELDS = ",".join(
    [
        "code",
        "product_name",
        "product_name_pl",
        "brands",
        "quantity",
        "product_quantity",
        "product_quantity_unit",
        "nutriments",
        "categories_tags",
    ]
)
_CACHE: dict[str, tuple[float, list[dict]]] = {}
_TTL_S = 24 * 3600
_MAX_CACHE = 5000

CATEGORY_MAP = [  # first match wins (OFF category tag → our product category)
    ("en:frozen", "frozen"),
    ("en:dairies", "dairy"),
    ("en:cheeses", "dairy"),
    ("en:milks", "dairy"),
    ("en:eggs", "dairy"),
    ("en:meats", "meat"),
    ("en:sausages", "meat"),
    ("en:fishes", "fish"),
    ("en:seafood", "fish"),
    ("en:breads", "bakery"),
    ("en:alcoholic-beverages", "alcohol"),
    ("en:beverages", "drinks"),
    ("en:chocolates", "sweets"),
    ("en:confectioneries", "sweets"),
    ("en:biscuits-and-cakes", "sweets"),
    ("en:sweet-snacks", "sweets"),
    ("en:salty-snacks", "snacks"),
    ("en:snacks", "snacks"),
    ("en:cereals-and-potatoes", "cereals"),
    ("en:pastas", "cereals"),
    ("en:canned-foods", "canned"),
    ("en:condiments", "condiments"),
    ("en:sauces", "condiments"),
    ("en:spreads", "condiments"),
    ("en:spices", "spices"),
    ("en:fruits", "fruit"),
    ("en:vegetables", "vegetables"),
    ("en:meals", "ready_meals"),
    ("en:baby-foods", "baby"),
]
FAT_VARIANT_CATEGORIES = {"dairy"}  # milk 3.2%, cream 30%…: the fat content is what people choose by


def _package(p: dict) -> tuple[str | None, int | None]:
    unit = (p.get("product_quantity_unit") or "").lower()
    try:
        qty = Decimal(str(p.get("product_quantity")))
    except (InvalidOperation, ValueError):
        return None, None
    if qty <= 0:
        return None, None
    if unit in ("g", ""):
        return "g", int(qty * 1000)
    if unit == "kg":
        return "g", int(qty * 1000 * 1000)
    if unit == "ml":
        return "ml", int(qty * 1000)
    if unit == "l":
        return "ml", int(qty * 1000 * 1000)
    return None, None


def to_result(p: dict) -> dict | None:
    name = (p.get("product_name_pl") or p.get("product_name") or "").strip()
    if not name:
        return None
    tags = p.get("categories_tags") or []
    category = next((c for prefix, c in CATEGORY_MAP if any(t.startswith(prefix) for t in tags)), "other")
    unit, milli = _package(p)
    fat = (p.get("nutriments") or {}).get("fat_100g")
    variant = None
    if category in FAT_VARIANT_CATEGORIES and isinstance(fat, (int, float)) and 0 < fat < 100:
        variant = f"{fat:g}%".replace(".", ",")
    return {
        "code": p.get("code"),
        "name": name[:120],
        "brand": ((p.get("brands") or "").split(",")[0].strip() or None),
        "variant": variant,
        "unit": unit or "g",
        "package_milli": milli,
        "category": category,
    }


def _fetch(q: str) -> dict:
    s = get_settings()
    r = httpx.get(
        URL,
        params={
            "search_terms": q,
            "search_simple": 1,
            "json": 1,
            "page_size": 20,
            "tagtype_0": "countries",
            "tag_contains_0": "contains",
            "tag_0": "poland",
            "fields": FIELDS,
        },
        headers={"User-Agent": s.open_food_facts_user_agent},
        timeout=15,
    )
    r.raise_for_status()
    return r.json()


def search_products(
    q: str, upstream_allowed: Callable[[], bool], fetch: Callable[[str], dict] | None = None
) -> list[dict]:
    """Cached search. `upstream_allowed()` is asked only on a cache miss (server-wide OFF budget)."""
    key = normalize(q)[:80]
    hit = _CACHE.get(key)
    if hit and time.monotonic() - hit[0] < _TTL_S:
        return hit[1]
    if not upstream_allowed():
        raise RuntimeError("off_budget")
    data = (fetch or _fetch)(key)
    out = [r for r in (to_result(p) for p in data.get("products", [])) if r]
    if len(_CACHE) >= _MAX_CACHE:
        _CACHE.clear()
    _CACHE[key] = (time.monotonic(), out)
    return out
