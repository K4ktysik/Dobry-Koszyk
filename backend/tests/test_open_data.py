"""Open Prices import + Open Food Facts enrichment + snapshot (network-free, real-data fixture)."""

import json
from datetime import date
from decimal import Decimal
from pathlib import Path

import httpx
from sqlalchemy import select

from app.core.db import SessionLocal
from app.models import Ingredient, Product, ProductBarcode, ProductOffer
from app.providers.open_prices import OpenPricesProvider
from app.services.imports import run_provider_import
from app.services.off_enrichment import enrich_products, parse_off_product
from app.services.planner import prefer_real_prices
from app.services.pricing import OfferSpec
from app.services.snapshot import reference_unit_prices, write_snapshot

FIXTURE = json.loads((Path(__file__).parent / "fixtures" / "open_prices_sample.json").read_text(encoding="utf-8"))


def provider(db, max_age_days=400):
    units = {
        i.code: (i.base_unit, i.grams_per_unit if i.base_unit == "pcs" else None)
        for i in db.scalars(select(Ingredient))
    }
    return OpenPricesProvider(
        units, max_age_days=max_age_days, fetch_page=lambda page: FIXTURE, reference_unit_prices=reference_unit_prices()
    )


def test_mapping_rules_are_honest():
    with SessionLocal() as db:
        p = provider(db)
        offers = p.fetch_offers(date(2026, 12, 7))
    assert offers, "real observations should map to our ingredients"
    assert p.stats["unknown_store"] >= 2  # e.g. Lewiatan: not one of our chains → skipped, never guessed
    assert p.stats.get("not_pln", 0) >= 1
    for o in offers:
        assert o.observed_at is not None and o.regular_price_grosze > 0 and o.package_quantity > 0
        assert o.ingredient_code and o.store_code
    discounted = [i for i in FIXTURE["items"] if i["price_is_discounted"]]
    ids = {o.external_id for o in offers}
    for i in discounted:  # past promotions never become current prices
        mapped = f"open_prices:{i['id']}" in ids
        assert not mapped or i["price_without_discount"] is not None


def test_import_marks_prices_as_observed_and_dated():
    with SessionLocal() as db:
        job = run_provider_import(db, provider(db), today=date(2026, 12, 7))
        db.commit()
        assert job.status in ("ok", "partial") and job.stats["imported"] > 0
        offers = list(db.scalars(select(ProductOffer).where(ProductOffer.confidence == "user_observed")))
        assert offers and all(o.fetched_at.date() <= date(2026, 12, 7) for o in offers)
        assert {o.fetched_at.date() for o in offers} != {date(2026, 12, 7)}  # observation date kept, not "now"


def test_real_price_beats_demo_for_same_store():
    demo = OfferSpec(1, 1, 1, 1, "demo", Decimal(1000), 100, "demo")
    real = OfferSpec(2, 1, 2, 1, "real", Decimal(1000), 900, "user_observed")
    other_store_demo = OfferSpec(3, 2, 3, 1, "demo2", Decimal(1000), 100, "demo")
    out = prefer_real_prices({1: [demo, real, other_store_demo]})
    assert [o.id for o in out[1]] == [2, 3]


def test_off_parse_and_enrichment():
    body = {
        "status": 1,
        "product": {
            "allergens_tags": ["en:milk"],
            "traces_tags": ["en:nuts", "en:milk"],
            "nutriments": {"energy-kcal_100g": 61, "proteins_100g": 4.3, "fat_100g": 2},
            "ingredients_text_pl": "mleko, kultury bakterii",
        },
    }
    d = parse_off_product(body)
    assert d["allergens"] == {"milk": "contains", "nuts": "may_contain"}
    assert d["nutrition"]["kcal"] == 61 and d["ingredients_text"].startswith("mleko")
    assert parse_off_product({"status": 0}) is None

    def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(200, json=body)

    with SessionLocal() as db:
        run_provider_import(db, provider(db), today=date(2026, 12, 7))
        db.flush()
        with httpx.Client(transport=httpx.MockTransport(handler)) as client:
            stats = enrich_products(db, limit=5, client=client)
        assert stats["found"] >= 1
        p = db.scalar(select(Product).join(ProductBarcode).where(Product.nutrition.isnot(None)))
        assert p.allergens == {"milk": "contains", "nuts": "may_contain"} and p.off_synced_at is not None
        db.rollback()


def test_snapshot_files(tmp_path):
    with SessionLocal() as db:
        run_provider_import(db, provider(db), today=date(2026, 12, 7))
        db.commit()
        out = write_snapshot(db, tmp_path)
    manifest = json.loads((out / "manifest.json").read_text())
    prices = json.loads((out / "prices.json").read_text())
    assert manifest["offers_by_confidence"].get("user_observed", 0) > 0
    assert manifest["ingredients_with_real_prices"] > 0
    assert any("ODbL" in s["license"] for s in manifest["sources"])
    assert any(o["confidence"] == "user_observed" for o in prices["offers"])


def test_processed_variants_and_implausible_prices_are_rejected():
    base = {
        "id": 1,
        "date": "2026-11-27",
        "currency": "PLN",
        "price_is_discounted": False,
        "location": {"osm_brand": "Lidl"},
        "product_code": "5900000000001",
    }
    breaded = {
        **base,
        "price": 17.99,
        "product": {
            "product_name": "Złocisty kurczak w chrupiącej panierce",
            "product_quantity": 450,
            "product_quantity_unit": "g",
            "categories_tags": ["en:chickens", "en:chicken-breasts"],
        },
    }
    chili_paste = {
        **base,
        "price": 4.25,
        "product": {
            "product_name": "Purée de piment",
            "product_quantity": 100,
            "product_quantity_unit": "g",
            "categories_tags": ["en:sauces", "en:chili-peppers"],
        },
    }
    absurd_oil = {
        **base,
        "price": 99.0,
        "product": {
            "product_name": "Olej rzepakowy",
            "product_quantity": 1000,
            "product_quantity_unit": "ml",
            "categories_tags": ["en:rapeseed-oils"],
        },
    }
    good_oil = {**absurd_oil, "price": 7.49}
    with SessionLocal() as db:
        p = provider(db)
    assert p.to_offer(breaded) is None and p.to_offer(chili_paste) is None
    assert p.stats["excluded_variant"] == 2
    assert p.to_offer(absurd_oil) is None and p.stats["implausible_price"] == 1
    o = p.to_offer(good_oil)
    assert o is not None and o.ingredient_code == "oil" and o.regular_price_grosze == 749 and o.package_quantity == 1000


def test_source_ranking_per_store():
    def o(i, store, conf):
        return OfferSpec(i, store, i, 1, f"p{i}", Decimal(1000), 500, conf)

    out = prefer_real_prices(
        {
            1: [
                o(1, 1, "demo"),
                o(2, 1, "user_observed"),
                o(3, 1, "manual"),
                o(4, 2, "demo"),
                o(5, 2, "user_observed"),
                o(6, 3, "demo"),
            ]
        }
    )
    assert [x.id for x in out[1]] == [3, 5, 6]  # store1: manual beats crowd+demo; store2: crowd beats demo
