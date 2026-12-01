"""Crowd prices: prices users paid, shared with explicit consent, aggregated into offers for everyone.

Privacy: no account, no location, no free text besides an optional store name. Devices are identified only by a
salted hash of a random install id, so shared prices cannot be linked to a person. Users can only add prices;
nothing is deleted or changed through the public API (moderation is admin-only).

Honesty rules:
* Implausible prices (outside 0.33×–3× of the reference unit price) go to moderation, never straight to users.
* A (store, ingredient) price is published only when at least `crowd_min_devices` independent devices reported it
  within `crowd_window_days`; the published price is the median unit price, dated with the newest observation.
* A discounted price is never published as the regular price; it is used only when the user also gave the regular
  price. Crowd-observed discounts are not published as promotions (their validity is unknown).
"""

from __future__ import annotations

import hashlib
import statistics
from collections import Counter, defaultdict
from dataclasses import dataclass
from datetime import date, datetime, timedelta
from decimal import Decimal

from sqlalchemy import func, select
from sqlalchemy.orm import Session, selectinload

from app.core import clock
from app.core.config import get_settings
from app.models import ImportJob, Ingredient, PriceObservation, Store
from app.providers.base import NormalizedOffer, ProviderStatus, StoreDataProvider
from app.services.imports import run_provider_import
from app.services.snapshot import reference_unit_prices

PLAUSIBLE = (Decimal("0.33"), Decimal("3"))
SOURCES = {"receipt", "pantry", "list", "manual"}
MAX_AGE_DAYS = 120  # older observations are not accepted at all


def device_hash(device_id: str) -> str:
    return hashlib.sha256(f"{get_settings().jwt_secret}:observations:{device_id}".encode()).hexdigest()


@dataclass
class ObservationIn:
    package_milli: int
    price_grosze: int
    observed_at: datetime
    source: str = "manual"
    store_code: str | None = None
    store_name: str | None = None
    store_osm_id: str | None = None
    regular_price_grosze: int | None = None
    discounted: bool = False
    loyalty_card: bool = False
    ingredient_code: str | None = None  # recipe ingredient (aggregated for the planner)
    generic_code: str | None = None  # product from data/seeds/generic_products.json
    product_name: str | None = None  # product named by the user (brand, variant…)


def generic_codes() -> set[str]:
    import json
    from pathlib import Path

    f = Path(__file__).resolve().parents[3] / "data" / "seeds" / "generic_products.json"
    try:
        return {i["code"] for i in json.loads(f.read_text(encoding="utf-8"))["items"]}
    except (OSError, ValueError, KeyError):
        return set()


def record_observations(db: Session, device_id: str, items: list[ObservationIn]) -> dict:
    """Validate and store observations. Returns per-item results (`accepted`, `review`, `rejected` + reason)."""
    s = get_settings()
    now = clock.now()
    dh = device_hash(device_id)
    ingredients = {i.code: i for i in db.scalars(select(Ingredient))}
    stores = {st.code: st for st in db.scalars(select(Store))}
    ref = reference_unit_prices()
    known_generic = generic_codes()
    today_count = db.scalar(
        select(func.count())
        .select_from(PriceObservation)
        .where(PriceObservation.device_hash == dh, PriceObservation.received_at >= now - timedelta(days=1))
    )
    results = []
    for it in items:
        ing = ingredients.get(it.ingredient_code) if it.ingredient_code else None
        generic = it.generic_code if it.generic_code in known_generic else None
        name = " ".join((it.product_name or "").split())[:160] or None
        store = stores.get(it.store_code) if it.store_code else None
        reason = None
        if it.ingredient_code and ing is None:
            reason = "unknown_ingredient"
        elif it.generic_code and generic is None:
            reason = "unknown_product"
        elif ing is None and generic is None and name is None:
            reason = "no_product"
        elif it.store_code and store is None:
            reason = "unknown_store"
        elif store is None and not (it.store_name or "").strip():
            reason = "no_store"
        elif it.price_grosze <= 0 or it.package_milli <= 0:
            reason = "invalid_value"
        elif it.observed_at > now + timedelta(hours=12) or it.observed_at < now - timedelta(days=MAX_AGE_DAYS):
            reason = "bad_date"
        elif today_count >= s.crowd_max_per_device_per_day:
            reason = "daily_limit"
        if reason:
            results.append({"status": "rejected", "reason": reason})
            continue
        status, status_reason = "accepted", None
        if store is None:
            status, status_reason = "review", "unknown_chain"  # kept for moderation/insight, not aggregated
        r = ref.get(ing.code) if ing else None
        unit = Decimal(_effective_price(it.price_grosze, it.regular_price_grosze, it.discounted) or it.price_grosze)
        unit = unit * 1000 / it.package_milli
        if r and not (r * PLAUSIBLE[0] <= unit <= r * PLAUSIBLE[1]):
            status, status_reason = "review", "implausible"
        obs = PriceObservation(
            device_hash=dh,
            ingredient_id=ing.id if ing else None,
            generic_code=generic,
            product_name=name,
            store_id=store.id if store else None,
            store_name=(it.store_name or "").strip()[:120] or None,
            store_osm_id=(it.store_osm_id or None),
            package_milli=it.package_milli,
            price_grosze=it.price_grosze,
            regular_price_grosze=it.regular_price_grosze,
            discounted=it.discounted,
            loyalty_card=it.loyalty_card,
            source=it.source if it.source in SOURCES else "manual",
            observed_at=it.observed_at,
            received_at=now,
            status=status,
            status_reason=status_reason,
        )
        db.add(obs)
        today_count += 1
        results.append({"status": status, "reason": status_reason})
    db.flush()
    return {
        "results": results,
        "accepted": sum(r["status"] == "accepted" for r in results),
        "review": sum(r["status"] == "review" for r in results),
        "rejected": sum(r["status"] == "rejected" for r in results),
    }


def _effective_price(price: int, regular: int | None, discounted: bool) -> int | None:
    """Regular price represented by an observation (None: a discounted price without the regular price)."""
    if not discounted:
        return price
    return regular if regular and regular >= price else None


def aggregate_offers(db: Session, now: datetime | None = None) -> list[NormalizedOffer]:
    s = get_settings()
    now = now or clock.now()
    since = now - timedelta(days=s.crowd_window_days)
    rows = db.scalars(
        select(PriceObservation).where(
            PriceObservation.status == "accepted",
            PriceObservation.store_id.isnot(None),
            PriceObservation.ingredient_id.isnot(None),  # products outside the recipes are kept, not offered
            PriceObservation.observed_at >= since,
        )
    )
    groups: dict[tuple[int, int], list[PriceObservation]] = defaultdict(list)
    for o in rows:
        if _effective_price(o.price_grosze, o.regular_price_grosze, o.discounted) is not None:
            groups[(o.store_id, o.ingredient_id)].append(o)
    if not groups:
        return []
    stores = {st.id: st.code for st in db.scalars(select(Store))}
    ingredients = {i.id: i for i in db.scalars(select(Ingredient).options(selectinload(Ingredient.aliases)))}
    out = []
    for (store_id, ing_id), obs in sorted(groups.items()):
        if len({o.device_hash for o in obs}) < s.crowd_min_devices:
            continue
        ing = ingredients[ing_id]
        package = Counter(o.package_milli for o in obs).most_common(1)[0][0]
        unit_prices = [
            Decimal(_effective_price(o.price_grosze, o.regular_price_grosze, o.discounted)) * 1000 / o.package_milli
            for o in obs
        ]
        price = int((Decimal(statistics.median(unit_prices)) * package / 1000).quantize(Decimal(1)))
        if price <= 0:
            continue
        name = next((a.name for a in ing.aliases if a.lang == "pl" and a.is_primary), None) or next(
            (a.name for a in ing.aliases if a.lang == "pl"), ing.code
        )
        out.append(
            NormalizedOffer(
                store_code=stores[store_id],
                product_name=f"{name} (ceny użytkowników)",
                package_quantity=Decimal(package) / 1000,
                package_unit=ing.base_unit,
                regular_price_grosze=price,
                ingredient_code=ing.code,
                external_id=f"crowd:{ing.code}:{stores[store_id]}:{package}",
                observed_at=max(o.observed_at for o in obs),
            )
        )
    return out


class CrowdProvider(StoreDataProvider):
    code = "crowd"
    name = "Ceny od użytkowników (za zgodą)"
    kind = "crowd"
    confidence = "user_observed"
    license_note = "Prices shared by app users with explicit consent; anonymous."

    def __init__(self, offers: list[NormalizedOffer]):
        self._offers = offers

    def status(self) -> ProviderStatus:
        return ProviderStatus(
            code=self.code,
            name=self.name,
            available=True,
            kind=self.kind,
            is_demo=False,
            supports=["regular_prices"],
        )

    def fetch_offers(self, today: date) -> list[NormalizedOffer]:
        return self._offers


def run_crowd_aggregation(db: Session) -> ImportJob:
    """Publish aggregated crowd prices (offers that lost support are deactivated by the import pipeline)."""
    return run_provider_import(db, CrowdProvider(aggregate_offers(db)))
