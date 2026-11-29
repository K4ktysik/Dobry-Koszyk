"""Stand-alone cost estimate for one recipe (outside of a plan), using the user's stores."""

import math
from decimal import ROUND_HALF_UP, Decimal

from app.services.pricing import OfferSpec, ShopperContext, quote


def estimate_ingredient(offers: list[OfferSpec], need: Decimal, ctx: ShopperContext) -> dict | None:
    """Cheapest way to buy `need` (base units) from one offer: packages, package cost, used-share cost."""
    best = None
    for o in offers:
        n = max(1, math.ceil(need / o.package_quantity))
        q = quote(o, n, ctx)
        used = (Decimal(q.final_total) * need / (o.package_quantity * n)).quantize(Decimal(1), ROUND_HALF_UP)
        cand = {
            "offer_id": o.id,
            "store_id": o.store_id,
            "product": o.product_name,
            "packages": n,
            "package_quantity": o.package_quantity,
            "package_cost_grosze": q.final_total,
            "used_cost_grosze": int(used),
            "promotion": q.promotion.description if q.promotion else None,
            "confidence": o.confidence,
        }
        if best is None or (cand["package_cost_grosze"], cand["used_cost_grosze"]) < (
            best["package_cost_grosze"],
            best["used_cost_grosze"],
        ):
            best = cand
    return best
