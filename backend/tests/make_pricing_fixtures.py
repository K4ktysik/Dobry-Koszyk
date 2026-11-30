"""Generate data/fixtures/pricing_cases.json from the Python pricing engine (the reference implementation).
The Dart engine (apps/mobile/test/engine_parity_test.dart) must reproduce every expected value exactly.
Run: .venv/bin/python -m tests.make_pricing_fixtures"""

import json
import random
from datetime import date, timedelta
from decimal import Decimal
from pathlib import Path

from app.services.pricing import OfferSpec, PromoSpec, ShopperContext, apply_basket_thresholds, quote

OUT = Path(__file__).resolve().parents[2] / "data" / "fixtures" / "pricing_cases.json"
KINDS = {
    "percent": lambda r: {"percent_bp": r.choice([1000, 2500, 3000, 3333, 5000])},
    "fixed_price": lambda r: {"price_grosze": r.randint(99, 1999)},
    "buy_x_get_y": lambda r: {"buy": r.choice([1, 2, 3]), "free": 1},
    "nth_item_discount": lambda r: {"n": r.choice([2, 3]), "percent_bp": r.choice([3000, 5000, 7000])},
    "multi_buy": lambda r: r.choice(
        [{"min_units": 2, "unit_price_grosze": r.randint(99, 1500)}, {"min_units": 3, "percent_bp": 2000}]
    ),
    "bundle_price": lambda r: {"qty": r.choice([2, 3]), "price_grosze": r.randint(300, 2500)},
}


def promo_json(p: PromoSpec) -> dict:
    return {
        "id": p.id,
        "kind": p.kind,
        "params": p.params,
        "valid_from": p.valid_from.isoformat(),
        "valid_to": p.valid_to.isoformat(),
        "loyalty_program_id": p.requires_loyalty_program_id,
        "coupon": p.requires_coupon_activation,
        "min_qty": p.min_qty,
        "max_qty": p.max_qty,
        "days": list(p.days_of_week) if p.days_of_week is not None else None,
        "region": p.region,
        "min_basket": p.min_basket_grosze,
    }


def main() -> None:
    r = random.Random(20261207)
    base = date(2026, 12, 7)
    cases = []
    for n in range(400):
        promos = []
        for k in range(r.choice([0, 1, 1, 2])):
            kind = r.choice(list(KINDS))
            start = base + timedelta(days=r.choice([-10, -3, 0, 2]))
            promos.append(
                PromoSpec(
                    id=n * 10 + k,
                    kind=kind,
                    params=KINDS[kind](r),
                    valid_from=start,
                    valid_to=start + timedelta(days=r.choice([2, 6, 13])),
                    requires_loyalty_program_id=r.choice([None, None, 7]),
                    requires_coupon_activation=r.random() < 0.2,
                    min_qty=r.choice([None, None, 2]),
                    max_qty=r.choice([None, None, 1, 3]),
                    days_of_week=r.choice([None, None, (3, 4, 5)]),
                    region=r.choice([None, None, None, "mazowieckie"]),
                    min_basket_grosze=r.choice([None, None, None, 5000]),
                )
            )
        price = r.randint(49, 4999)
        offer = OfferSpec(
            id=n,
            store_id=1,
            product_id=n,
            ingredient_id=1,
            product_name="x",
            package_quantity=Decimal(r.choice([1, 250, 500, 1000])),
            regular_price_grosze=price,
            confidence="demo",
            promotions=tuple(promos),
        )
        ctx = ShopperContext(
            base + timedelta(days=r.choice([0, 1, 3, 4])),
            loyalty_program_ids=frozenset([7]) if r.random() < 0.5 else frozenset(),
            coupon_program_ids=frozenset([7]) if r.random() < 0.3 else frozenset(),
            region=r.choice([None, "mazowieckie"]),
        )
        units = r.randint(0, 8)
        q = quote(offer, units, ctx)
        extra = r.choice([0, 1000, 6000])  # other items in the same store basket
        filler = OfferSpec(
            id=10_000 + n,
            store_id=1,
            product_id=0,
            ingredient_id=2,
            product_name="f",
            package_quantity=Decimal(1),
            regular_price_grosze=max(1, extra),
            confidence="demo",
        )
        lines = [(offer, q)] + ([(filler, quote(filler, 1, ctx))] if extra else [])
        after = apply_basket_thresholds(lines, ctx)[0][1]
        cases.append(
            {
                "offer": {"price": price, "promotions": [promo_json(p) for p in promos]},
                "ctx": {
                    "date": ctx.shopping_date.isoformat(),
                    "loyalty": sorted(ctx.loyalty_program_ids),
                    "coupons": sorted(ctx.coupon_program_ids),
                    "region": ctx.region,
                },
                "units": units,
                "basket_extra": extra if extra else 0,
                "expect": {
                    "regular": q.regular_total,
                    "final": q.final_total,
                    "promo_id": q.promotion.id if q.promotion else None,
                    "after_threshold": after.final_total,
                },
            }
        )
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(cases, indent=0))
    print(len(cases), "cases ->", OUT)


if __name__ == "__main__":
    main()
