"""Persist provider output: product upsert, ingredient matching, offer dedup, price history, promotions."""

from __future__ import annotations

from datetime import date

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core import clock
from app.core.text import normalize
from app.models import (
    DataSource,
    ImportJob,
    Ingredient,
    IngredientAlias,
    LoyaltyProgram,
    PriceHistory,
    Product,
    ProductBarcode,
    ProductOffer,
    Promotion,
    Store,
)
from app.providers.base import NormalizedOffer, ProviderUnavailable, StoreDataProvider

AUTO_MATCH_MIN_CONFIDENCE = 80  # products below this need manual moderation before the planner uses them
STATUS_RANK = {"none": 0, "demo": 1, "observed": 2, "manual": 3, "live": 4}
KIND_TO_STORE_STATUS = {
    "demo": "demo",
    "open_data": "observed",
    "crowd": "observed",
    "manual": "manual",
    "provider": "live",
}


def ensure_data_source(db: Session, provider: StoreDataProvider) -> DataSource:
    ds = db.scalar(select(DataSource).where(DataSource.code == provider.code))
    if ds is None:
        ds = DataSource(
            code=provider.code,
            name=provider.name,
            kind=provider.kind,
            is_demo=provider.is_demo,
            license_note=provider.license_note,
        )
        db.add(ds)
        db.flush()
    return ds


def match_ingredient(db: Session, product_name: str, unit: str | None = None) -> tuple[Ingredient | None, int]:
    """Very conservative name matcher. Returns (ingredient, confidence 0..100).

    Only ingredients whose base unit matches the product's unit are considered (canned tomatoes in grams
    must not match fresh tomatoes sold per piece)."""
    norm = normalize(product_name)
    tokens = f" {norm} "
    best: tuple[IngredientAlias | None, int, int] = (None, 0, 0)
    for alias in db.scalars(select(IngredientAlias)):
        if not alias.normalized:
            continue
        if unit and alias.ingredient.base_unit != unit:
            continue
        if alias.normalized == norm:
            return alias.ingredient, 95
        if f" {alias.normalized} " in tokens:
            length = len(alias.normalized)
            conf = 85 if norm.startswith(alias.normalized) else 70
            if (conf, length) > (best[1], best[2]):
                best = (alias, conf, length)
    return (best[0].ingredient, best[1]) if best[0] else (None, 0)


def _upsert_product(
    db: Session, o: NormalizedOffer, ingredient: Ingredient | None, status: str, conf: int | None, unit: str
) -> Product:
    product = None
    if o.ean:
        bc = db.scalar(select(ProductBarcode).where(ProductBarcode.code == o.ean))
        product = bc and db.get(Product, bc.product_id)
    norm = normalize(o.product_name)
    if product is None:
        product = db.scalar(
            select(Product).where(
                Product.normalized_name == norm,
                Product.brand == o.brand,
                Product.package_quantity == o.package_quantity,
            )
        )
    if product is None:
        product = Product(
            name=o.product_name,
            normalized_name=norm,
            brand=o.brand,
            package_quantity=o.package_quantity,
            package_unit=unit,
            category=o.category or (ingredient.category if ingredient else None),
        )
        db.add(product)
        if o.ean:
            product.barcodes.append(ProductBarcode(code=o.ean, format="EAN13" if len(o.ean) == 13 else "EAN8"))
    # Never downgrade a human-confirmed or rejected match by automation.
    if product.match_status not in ("confirmed", "rejected"):
        product.ingredient_id = ingredient.id if ingredient else None
        product.match_status = status
        product.match_confidence = conf
    db.flush()
    return product


def run_provider_import(db: Session, provider: StoreDataProvider, today: date | None = None) -> ImportJob:
    today = today or clock.today()
    now = clock.now()
    ds = ensure_data_source(db, provider)
    job = ImportJob(data_source_id=ds.id, started_at=now, status="running", stats={}, errors=[])
    db.add(job)
    db.flush()

    st = provider.status()
    if not st.available:
        job.status, job.finished_at = "failed", clock.now()
        job.errors = [{"error": st.reason}]
        ds.status, ds.last_error = "disabled", st.reason
        db.flush()
        return job
    try:
        offers = provider.fetch_offers(today)
    except ProviderUnavailable as e:
        job.status, job.finished_at, job.errors = "failed", clock.now(), [{"error": str(e)}]
        ds.status, ds.last_error = "error", str(e)
        db.flush()
        return job
    except Exception as e:  # noqa: BLE001 - provider failures must be recorded, not crash the scheduler
        job.status, job.finished_at, job.errors = "failed", clock.now(), [{"error": f"{type(e).__name__}: {e}"}]
        ds.status, ds.last_error = "error", str(e)
        db.flush()
        return job

    stores = {s.code: s for s in db.scalars(select(Store))}
    programs = {p.code: p for p in db.scalars(select(LoyaltyProgram))}
    ingredients = {i.code: i for i in db.scalars(select(Ingredient))}
    seen_offer_ids: set[int] = set()
    stats = {"received": len(offers), "imported": 0, "unmatched": 0, "price_changes": 0, "promotions": 0, "errors": 0}
    errors: list[dict] = []
    touched_stores: set[int] = set()

    for idx, o in enumerate(offers):
        store = stores.get(o.store_code)
        if store is None:
            errors.append({"row": idx, "error": f"unknown store '{o.store_code}'"})
            continue
        if o.ingredient_code:
            ingredient = ingredients.get(o.ingredient_code)
            if ingredient is None:
                errors.append({"row": idx, "error": f"unknown ingredient '{o.ingredient_code}'"})
                continue
            status, conf = "confirmed", 100
        else:
            ingredient, conf = match_ingredient(db, o.product_name, o.package_unit or None)
            status = "auto" if ingredient else "unmatched"
        unit = o.package_unit or (ingredient.base_unit if ingredient else "")
        if ingredient and unit != ingredient.base_unit:
            errors.append(
                {
                    "row": idx,
                    "error": f"unit '{unit}' does not match ingredient base unit "
                    f"'{ingredient.base_unit}'; product stored unmatched",
                }
            )
            ingredient, status, conf = None, "unmatched", None
        if not unit:
            errors.append({"row": idx, "error": "package unit unknown"})
            continue
        if status == "unmatched":
            stats["unmatched"] += 1
        product = _upsert_product(db, o, ingredient, status, conf, unit)

        offer = db.scalar(
            select(ProductOffer).where(
                ProductOffer.data_source_id == ds.id,
                ProductOffer.store_id == store.id,
                ProductOffer.product_id == product.id,
                ProductOffer.region.is_(o.region) if o.region is None else ProductOffer.region == o.region,
            )
        )
        changed = offer is None or offer.regular_price_grosze != o.regular_price_grosze
        if offer is None:
            offer = ProductOffer(
                product_id=product.id,
                store_id=store.id,
                data_source_id=ds.id,
                region=o.region,
                regular_price_grosze=o.regular_price_grosze,
                fetched_at=o.observed_at or now,
                confidence=provider.confidence,
            )
            db.add(offer)
        offer.regular_price_grosze = o.regular_price_grosze
        offer.external_id = o.external_id
        offer.valid_from, offer.valid_to = o.valid_from, o.valid_to
        offer.source_url = o.source_url
        offer.fetched_at = o.observed_at or now
        offer.confidence = provider.confidence
        offer.is_active = True
        db.flush()
        seen_offer_ids.add(offer.id)
        touched_stores.add(store.id)

        # Replace this source's promotions for the offer with the freshly fetched ones.
        offer.promotions.clear()
        db.flush()
        best_promo_price = None
        for p in o.promotions:
            prog = programs.get(p.loyalty_program_code) if p.loyalty_program_code else None
            if p.loyalty_program_code and prog is None:
                errors.append({"row": idx, "error": f"unknown loyalty program '{p.loyalty_program_code}'"})
                continue
            offer.promotions.append(
                Promotion(
                    kind=p.kind,
                    params=p.params,
                    valid_from=p.valid_from,
                    valid_to=p.valid_to,
                    requires_loyalty_program_id=prog.id if prog else None,
                    requires_coupon_activation=p.requires_coupon_activation,
                    min_qty=p.min_qty,
                    max_qty=p.max_qty,
                    days_of_week=p.days_of_week,
                    region=p.region,
                    min_basket_grosze=p.min_basket_grosze,
                    description=p.description,
                    source_url=p.source_url,
                    confidence=provider.confidence,
                )
            )
            stats["promotions"] += 1
            if p.kind == "fixed_price" and p.valid_from <= today <= p.valid_to:
                best_promo_price = p.params["price_grosze"]
        if changed or best_promo_price is not None:
            db.add(
                PriceHistory(
                    product_id=product.id,
                    store_id=store.id,
                    price_grosze=o.regular_price_grosze,
                    promo_price_grosze=best_promo_price,
                    observed_at=o.observed_at or now,
                    source="manual" if provider.kind == "manual" else "offer",
                    data_source_id=ds.id,
                )
            )
            stats["price_changes"] += int(changed)
        stats["imported"] += 1

    # Full-refresh providers: offers from this source not present in this run are no longer current.
    if provider.kind != "manual":
        for stale in db.scalars(
            select(ProductOffer).where(ProductOffer.data_source_id == ds.id, ProductOffer.is_active.is_(True))
        ):
            if stale.id not in seen_offer_ids:
                stale.is_active = False

    new_status = KIND_TO_STORE_STATUS.get(provider.kind, "none")
    for store in stores.values():
        if store.id in touched_stores and STATUS_RANK[new_status] > STATUS_RANK[store.integration_status]:
            store.integration_status = new_status

    stats["errors"] = len(errors)
    job.stats, job.errors = stats, errors[:500]
    job.status = "ok" if not errors else ("partial" if stats["imported"] else "failed")
    job.finished_at = clock.now()
    ds.status = "ok" if job.status != "failed" else "error"
    if job.status != "failed":
        ds.last_success_at = job.finished_at
        ds.last_error = None
    db.flush()
    return job
