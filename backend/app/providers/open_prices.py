"""Open Prices (https://prices.openfoodfacts.org) — crowd-sourced price observations, open data (ODbL).

What we take: recent observations from shops in Poland, mapped to our base ingredients through a curated
Open Food Facts category table (data/seeds/open_data_map.json) and to our store chains by OSM brand/name.

Rules (honesty):
* Every offer carries the observation date as `observed_at`; the app shows how old a price is.
* A discounted observation is NOT a current promotion: we use `price_without_discount` as the regular price,
  or skip the observation if the undiscounted price is unknown.
* Loose produce priced per kg becomes a 1 kg "package" (or one piece via the ingredient's average weight).
* Attribution is required: "© Open Food Facts contributors, Open Prices — ODbL".
"""

from __future__ import annotations

import json
import time
import unicodedata
from collections.abc import Callable, Iterator
from datetime import UTC, date, datetime, timedelta
from decimal import Decimal
from pathlib import Path

import httpx

from app.core.config import get_settings
from app.providers.base import NormalizedOffer, ProviderStatus, ProviderUnavailable, StoreDataProvider

API = "https://prices.openfoodfacts.org/api/v1/prices"
MAP_FILE = Path(__file__).resolve().parents[3] / "data" / "seeds" / "open_data_map.json"
ATTRIBUTION = "© Open Food Facts contributors — Open Prices (prices.openfoodfacts.org), ODbL 1.0"
_UNITS = {"g": ("g", 1), "kg": ("g", 1000), "ml": ("ml", 1), "l": ("ml", 1000), "cl": ("ml", 10)}


def _norm(s: str | None) -> str:
    s = (s or "").lower().replace("ł", "l")
    return "".join(c for c in unicodedata.normalize("NFKD", s) if not unicodedata.combining(c))


class OpenPricesProvider(StoreDataProvider):
    code = "open_prices"
    name = "Open Prices (Open Food Facts, crowd-sourced)"
    kind = "open_data"
    confidence = "user_observed"
    license_note = ATTRIBUTION

    def __init__(
        self,
        ingredient_units: dict[str, tuple[str, Decimal | None]],
        *,
        max_age_days: int = 180,
        country: str = "PL",
        fetch_page: Callable[[int], dict] | None = None,
        mapping: dict | None = None,
        reference_unit_prices: dict[str, Decimal] | None = None,
        plausible: tuple[float, float] = (0.33, 3.0),
    ):
        """ingredient_units: ingredient code -> (base unit, grams per piece for 'pcs' ingredients).
        reference_unit_prices: ingredient code -> reference grosze per base unit; observations whose unit price is
        outside `plausible` × reference are rejected (safety net against wrong category matches)."""
        self.reference = reference_unit_prices or {}
        self.plausible = plausible
        self.units = ingredient_units
        self.max_age_days = max_age_days
        self.country = country
        self._fetch_page = fetch_page or self._http_page
        m = mapping or json.loads(MAP_FILE.read_text(encoding="utf-8"))
        self.tag_to_ing: dict[str, str] = {}
        for ing, tags in m["categories"].items():
            for t in tags:
                self.tag_to_ing.setdefault(t, ing)
        self.stores = m["stores"]
        self.exclude = {k: v for k, v in (m.get("exclude") or {}).items() if not k.startswith("_")}
        self.stats: dict[str, int] = {}

    def status(self) -> ProviderStatus:
        return ProviderStatus(self.code, self.name, True, self.kind, False, ["prices"])

    # -- network ---------------------------------------------------------------------------------------
    def _http_page(self, page: int) -> dict:
        s = get_settings()
        params = {"location__osm_address_country_code": self.country, "order_by": "-date", "size": 100, "page": page}
        try:
            r = httpx.get(API, params=params, timeout=60, headers={"User-Agent": s.open_food_facts_user_agent})
            r.raise_for_status()
            return r.json()
        except httpx.HTTPError as e:
            raise ProviderUnavailable(f"Open Prices request failed: {e}") from e

    def _observations(self, today: date) -> Iterator[dict]:
        cutoff = today - timedelta(days=self.max_age_days)
        page = 1
        while True:
            d = self._fetch_page(page)
            for item in d.get("items", []):
                if not item.get("date"):
                    continue
                if date.fromisoformat(item["date"]) < cutoff:
                    return  # ordered by date desc
                yield item
            if page >= d.get("pages", 1):
                return
            page += 1
            if self._fetch_page == self._http_page:
                time.sleep(1.0)  # be polite to a community-run service

    # -- mapping ---------------------------------------------------------------------------------------
    def _store(self, item: dict) -> str | None:
        loc = item.get("location") or {}
        n = _norm(loc.get("osm_brand") or loc.get("osm_name"))
        for code, patterns in self.stores.items():
            if any(p in n for p in patterns):
                return code
        return None

    def _ingredient(self, item: dict) -> str | None:
        if item.get("category_tag"):
            return self.tag_to_ing.get(item["category_tag"])
        tags = (item.get("product") or {}).get("categories_tags") or []
        for t in reversed(tags):  # most specific first
            if t in self.tag_to_ing:
                return self.tag_to_ing[t]
        return None

    def to_offer(self, item: dict) -> NormalizedOffer | None:
        def skip(reason: str) -> None:
            self.stats[reason] = self.stats.get(reason, 0) + 1

        if item.get("currency") != "PLN":
            return skip("not_pln")
        store = self._store(item)
        if store is None:
            return skip("unknown_store")
        ing = self._ingredient(item)
        if ing is None or ing not in self.units:
            return skip("unmapped_category")
        ex = self.exclude.get(ing)
        if ex:
            pname = _norm((item.get("product") or {}).get("product_name") or item.get("product_name"))
            ptags = set((item.get("product") or {}).get("categories_tags") or [])
            if any(_norm(n) in pname for n in ex.get("names", [])) or ptags & set(ex.get("categories", [])):
                return skip("excluded_variant")
        unit, g_per_piece = self.units[ing]
        price = item.get("price")
        if item.get("price_is_discounted"):
            price = item.get("price_without_discount")  # past promotions are never treated as current
            if price is None:
                return skip("discount_without_regular_price")
        if price is None or Decimal(str(price)) <= 0:
            return skip("no_price")
        grosze = int((Decimal(str(price)) * 100).to_integral_value())
        product = item.get("product") or {}
        if item.get("category_tag"):  # loose produce
            per = item.get("price_per")
            if per == "KILOGRAM" and unit == "g":
                qty, name = Decimal(1000), f"{item.get('product_name') or ing} (luzem, 1 kg)"
            elif per == "KILOGRAM" and unit == "pcs" and g_per_piece:
                grosze = int((Decimal(grosze) * g_per_piece / 1000).to_integral_value())
                qty, name = Decimal(1), f"{item.get('product_name') or ing} (luzem, szt. ≈{g_per_piece:.0f} g)"
            elif per == "UNIT" and unit == "pcs":
                qty, name = Decimal(1), f"{item.get('product_name') or ing} (szt.)"
            else:
                return skip("unit_mismatch")
        else:
            pq, pu = product.get("product_quantity"), (product.get("product_quantity_unit") or "").lower()
            if not pq or pu not in _UNITS or unit == "pcs":
                return skip("unknown_package_size")
            base, factor = _UNITS[pu]
            if base != unit:
                return skip("unit_mismatch")
            qty = Decimal(str(pq)) * factor
            name = product.get("product_name") or item.get("product_name") or ing
        if grosze <= 0 or qty <= 0:
            return skip("no_price")
        ref = self.reference.get(ing)
        if ref:
            ratio = float(Decimal(grosze) / qty / ref)
            if not (self.plausible[0] <= ratio <= self.plausible[1]):
                return skip("implausible_price")
        observed = datetime.combine(date.fromisoformat(item["date"]), datetime.min.time(), tzinfo=UTC)
        code = item.get("product_code")
        return NormalizedOffer(
            store_code=store,
            product_name=str(name)[:250],
            brand=(product.get("brands") or "")[:120] or None,
            ean=code if code and code.isdigit() and len(code) in (8, 12, 13, 14) else None,
            package_quantity=qty,
            package_unit=unit,
            regular_price_grosze=grosze,
            ingredient_code=ing,
            external_id=f"open_prices:{item.get('id')}",
            source_url=f"https://prices.openfoodfacts.org/prices/{item.get('id')}",
            observed_at=observed,
        )

    def fetch_offers(self, today: date) -> list[NormalizedOffer]:
        self.stats = {}
        latest: dict[tuple, NormalizedOffer] = {}
        for item in self._observations(today):
            self.stats["observations"] = self.stats.get("observations", 0) + 1
            o = self.to_offer(item)
            if o is None:
                continue
            key = (o.store_code, o.ean or f"{o.ingredient_code}|{o.product_name}|{o.package_quantity}")
            cur = latest.get(key)
            if cur is None or o.observed_at > cur.observed_at:  # keep the newest observation per product+store
                latest[key] = o
        self.stats["offers"] = len(latest)
        return list(latest.values())
