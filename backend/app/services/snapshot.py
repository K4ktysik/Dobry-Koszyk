"""Daily open-data sync and dated snapshot files.

    python -m app.cli daily-sync [out_dir]

1. Open Prices → observed prices (data source `open_prices`, confidence `user_observed`, dated).
2. Open Food Facts → allergens / nutrition / ingredients for products with a barcode.
3. Write data/snapshots/YYYY-MM-DD/{prices.json, products.json, manifest.json}. The same data is served to the app
   by GET /api/v1/catalog/prices ("Update prices").
"""

from __future__ import annotations

import csv
import json
from decimal import Decimal
from pathlib import Path

from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

from app.core import clock
from app.models import Ingredient, Product, ProductOffer
from app.providers.open_prices import ATTRIBUTION, OpenPricesProvider
from app.seeds.loader import SEED_DIR
from app.services.bundle import build_prices
from app.services.imports import run_provider_import
from app.services.off_enrichment import enrich_products

DEFAULT_OUT = Path(__file__).resolve().parents[3] / "data" / "snapshots"


def reference_unit_prices() -> dict[str, Decimal]:
    """Reference grosze per base unit per ingredient (median of the demo catalogue rows) — used only as a
    plausibility check for crowd observations, never as a price."""
    ref: dict[str, Decimal] = {}
    with (SEED_DIR / "demo_products.csv").open(encoding="utf-8") as f:
        for row in csv.DictReader(line for line in f if not line.startswith("#")):
            vals = sorted(Decimal(row[s]) for s in ("biedronka", "lidl", "kaufland") if row[s].strip())
            if vals:
                ref[row["ingredient"]] = vals[len(vals) // 2] * 100 / Decimal(row["package_qty"])
    return ref


def open_prices_provider(db: Session, max_age_days: int = 180) -> OpenPricesProvider:
    units = {
        i.code: (i.base_unit, i.grams_per_unit if i.base_unit == "pcs" else None)
        for i in db.scalars(select(Ingredient))
    }
    return OpenPricesProvider(units, max_age_days=max_age_days, reference_unit_prices=reference_unit_prices())


def write_snapshot(db: Session, out_root: Path = DEFAULT_OUT, extra: dict | None = None) -> Path:
    day = clock.today().isoformat()
    out = out_root / day
    out.mkdir(parents=True, exist_ok=True)
    prices = build_prices(db)
    products = []
    for p in db.scalars(
        select(Product)
        .options(selectinload(Product.barcodes))
        .where(Product.nutrition.isnot(None) | Product.allergens.isnot(None) | Product.ingredients_text.isnot(None))
    ):
        products.append(
            {
                "name": p.name,
                "brand": p.brand,
                "barcodes": [b.code for b in p.barcodes],
                "package_quantity": str(p.package_quantity),
                "unit": p.package_unit,
                "allergens": p.allergens,
                "nutrition_100g": p.nutrition,
                "ingredients_text": p.ingredients_text,
                "source": "open_food_facts",
                "allergens_reliable": False,
            }
        )
    by_conf: dict[str, int] = {}
    ing_with_real = set()
    for o in db.scalars(
        select(ProductOffer).options(selectinload(ProductOffer.product)).where(ProductOffer.is_active.is_(True))
    ):
        by_conf[o.confidence] = by_conf.get(o.confidence, 0) + 1
        if o.confidence != "demo" and o.product.ingredient_id:
            ing_with_real.add(o.product.ingredient_id)
    manifest = {
        "date": day,
        "generated_at": clock.now().isoformat(),
        "offers_by_confidence": by_conf,
        "ingredients_with_real_prices": len(ing_with_real),
        "ingredients_total": len(db.scalars(select(Ingredient.id)).all()),
        "products_enriched": len(products),
        "sources": [
            {"code": "open_prices", "license": "ODbL 1.0", "attribution": ATTRIBUTION},
            {
                "code": "open_food_facts",
                "license": "ODbL 1.0 (database), CC BY-SA (images, not used)",
                "attribution": "© Open Food Facts contributors (openfoodfacts.org)",
            },
            {"code": "demo", "license": "own illustrative data — NOT real prices"},
        ],
        **(extra or {}),
    }
    (out / "prices.json").write_text(json.dumps(prices, ensure_ascii=False, indent=1))
    (out / "products.json").write_text(json.dumps(products, ensure_ascii=False, indent=1))
    (out / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=1))
    return out


def daily_sync(db: Session, out_root: Path = DEFAULT_OUT, *, off_limit: int = 300) -> dict:
    provider = open_prices_provider(db)
    job = run_provider_import(db, provider)
    db.commit()
    off = enrich_products(db, limit=off_limit)
    db.commit()
    path = write_snapshot(
        db,
        out_root,
        {
            "open_prices_job": {"status": job.status, "stats": job.stats, "skipped": provider.stats},
            "off_enrichment": off,
        },
    )
    return {"open_prices": job.status, "stats": job.stats, "skipped": provider.stats, "off": off, "snapshot": str(path)}
