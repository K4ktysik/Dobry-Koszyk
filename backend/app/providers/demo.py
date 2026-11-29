"""DemoProvider — clearly labelled ILLUSTRATIVE data for development, tests and demos.

Prices come from data/seeds/demo_products.csv and are NOT current store prices. Every offer produced
here has confidence="demo" and the data source is flagged is_demo=True; the app shows a DEMO badge.
Promotions are generated relative to the current week so the demo stays usable over time.
"""

import csv
from datetime import date, timedelta
from decimal import Decimal
from pathlib import Path

from app.core.money import pln_to_grosze
from app.providers.base import NormalizedOffer, NormalizedPromotion, ProviderStatus, StoreDataProvider

DEMO_STORES = ("biedronka", "lidl", "kaufland")


def _week(today: date) -> tuple[date, date]:
    start = today - timedelta(days=today.weekday())
    return start, start + timedelta(days=6)


def demo_promotions(today: date) -> dict[tuple[str, str], list[NormalizedPromotion]]:
    mon, this_sun = _week(today)
    sun = this_sun + timedelta(days=7)  # demo leaflets cover this and next week (planning ahead)
    last_mon, last_sun = mon - timedelta(days=7), mon - timedelta(days=1)
    P = NormalizedPromotion
    return {
        ("biedronka", "pasta"): [P("buy_x_get_y", {"buy": 1, "free": 1}, mon, sun, description="1+1 gratis")],
        ("biedronka", "butter"): [
            P(
                "percent",
                {"percent_bp": 3000},
                mon,
                sun,
                loyalty_program_code="moja_biedronka",
                requires_coupon_activation=True,
                max_qty=2,
                description="-30% z kuponem w aplikacji",
            )
        ],
        ("biedronka", "eggs"): [
            P(
                "multi_buy",
                {"min_units": 2, "unit_price_grosze": 999},
                mon,
                sun,
                description="Przy zakupie 2 opakowań: 9,99 zł/szt.",
            )
        ],
        ("biedronka", "oil"): [
            P("bundle_price", {"qty": 2, "price_grosze": 1499}, mon, sun, description="2 za 14,99 zł")
        ],
        ("lidl", "chicken_breast"): [
            P(
                "percent",
                {"percent_bp": 3000},
                mon,
                sun,
                loyalty_program_code="lidl_plus",
                description="-30% z Lidl Plus",
            )
        ],
        ("lidl", "yogurt"): [
            P("nth_item_discount", {"n": 2, "percent_bp": 5000}, mon, sun, description="2. sztuka -50%")
        ],
        ("lidl", "mince_pork_beef"): [
            P(
                "fixed_price",
                {"price_grosze": 999},
                mon,
                sun,
                max_qty=2,
                days_of_week=[3, 4, 5],
                description="Czw–Sob: 9,99 zł (max 2 szt.)",
            )
        ],
        ("kaufland", "canned_tomatoes"): [
            P("buy_x_get_y", {"buy": 2, "free": 1}, mon, sun, max_qty=6, description="2+1 gratis")
        ],
        ("kaufland", "potatoes"): [P("fixed_price", {"price_grosze": 449}, mon, sun, description="Cena tygodnia")],
        ("kaufland", "rice"): [P("percent", {"percent_bp": 4000}, last_mon, last_sun, description="-40% (zakończona)")],
        ("kaufland", "chicken_legs"): [
            P(
                "percent",
                {"percent_bp": 2500},
                mon,
                sun,
                loyalty_program_code="kaufland_card",
                description="-25% z Kaufland Card",
            )
        ],
    }


class DemoProvider(StoreDataProvider):
    code = "demo"
    name = "Demo dataset (illustrative prices)"
    kind = "demo"
    is_demo = True
    confidence = "demo"
    license_note = "Own illustrative dataset. Not real prices. Do not present as current store prices."

    def __init__(self, seed_dir: Path):
        self.seed_dir = seed_dir

    def status(self) -> ProviderStatus:
        return ProviderStatus(self.code, self.name, True, self.kind, True, ["catalog", "prices", "promotions"])

    def fetch_offers(self, today: date) -> list[NormalizedOffer]:
        promos = demo_promotions(today)
        out: list[NormalizedOffer] = []
        with (self.seed_dir / "demo_products.csv").open(encoding="utf-8") as f:
            rows = csv.DictReader(line for line in f if not line.startswith("#"))
            for row in rows:
                for store in DEMO_STORES:
                    price = row.get(store, "").strip()
                    if not price:
                        continue  # product not carried by this store in the demo dataset
                    out.append(
                        NormalizedOffer(
                            store_code=store,
                            product_name=row["name"],
                            brand="DEMO",
                            package_quantity=Decimal(row["package_qty"]),
                            package_unit="",  # taken from the ingredient's base unit on import
                            regular_price_grosze=pln_to_grosze(price),
                            ingredient_code=row["ingredient"],
                            external_id=f"demo:{store}:{row['ingredient']}",
                            promotions=promos.get((store, row["ingredient"]), []),
                        )
                    )
        return out
