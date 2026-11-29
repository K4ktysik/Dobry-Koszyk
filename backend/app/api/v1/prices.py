"""Store comparison of the plan's basket. A store is never called "cheapest" if its basket is incomplete."""

from datetime import timedelta
from decimal import Decimal
from itertools import combinations

from fastapi import APIRouter, Depends, Query, Request
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.deps import current_user, lang_of
from app.core import clock
from app.core.config import get_settings
from app.core.db import get_db
from app.core.errors import NotFound
from app.models import MealPlan, PriceHistory, Product, Store, User
from app.services.accounts import household_for
from app.services.estimates import estimate_ingredient
from app.services.planner import build_context

router = APIRouter(prefix="/prices", tags=["prices"])


def plan_needs(plan: MealPlan, ctx) -> dict[int, Decimal]:
    needs: dict[int, Decimal] = {}
    for it in plan.items:
        r = ctx.recipes.get(it.recipe_id)
        if not r:
            continue
        dropped = set((it.notes or {}).get("dropped_optional", []))
        for ri in r.ingredients:
            if ri.optional or ctx.ingredients[ri.ingredient_id].code in dropped:
                continue
            needs[ri.ingredient_id] = needs.get(ri.ingredient_id, Decimal(0)) + ri.quantity * it.portions_pct / (
                100 * r.servings
            )
    for iid, stock in ctx.pantry.items():
        if iid in needs:
            needs[iid] = max(Decimal(0), needs[iid] - stock.available)
    return {k: v for k, v in needs.items() if v > 0}


@router.get("/compare")
def compare(
    request: Request,
    plan_id: int,
    travel_cost_pln_per_store: Decimal = Query(default=Decimal(0), ge=0, le=100),
    db: Session = Depends(get_db),
    user: User = Depends(current_user),
):
    plan = db.get(MealPlan, plan_id)
    if plan is None:
        raise NotFound("Plan not found")
    hh = household_for(db, user, plan.household_id)
    ctx = build_context(db, user, hh, plan.week_start, plan.optimization_mode, lang_of(request, user))
    needs = plan_needs(plan, ctx)
    stores = {s.id: s for s in db.scalars(select(Store).where(Store.id.in_(ctx.store_ids)))} if ctx.store_ids else {}
    stale_after = timedelta(hours=get_settings().price_stale_after_hours)
    travel = int(travel_cost_pln_per_store * 100)
    per_store: dict[int, dict] = {}
    best: dict[int, dict[int, dict]] = {}
    for sid, s in stores.items():
        total = regular = promos = 0
        missing, oldest = [], None
        for iid, need in needs.items():
            offers = [o for o in ctx.offers.get(iid, []) if o.store_id == sid]
            est = estimate_ingredient(offers, need, ctx.shopper)
            if est is None:
                missing.append(ctx.ingredients[iid].name)
                continue
            best.setdefault(sid, {})[iid] = est
            total += est["package_cost_grosze"]
            o = next(o for o in offers if o.id == est["offer_id"])
            regular += o.regular_price_grosze * est["packages"]
            promos += 1 if est["promotion"] else 0
            if o.fetched_at and (oldest is None or o.fetched_at < oldest):
                oldest = o.fetched_at
        per_store[sid] = {
            "store": {"code": s.code, "name": s.name, "integration_status": s.integration_status},
            "total_grosze": total,
            "found": len(needs) - len(missing),
            "missing": len(missing),
            "missing_items": missing[:20],
            "promotions": promos,
            "savings_grosze": regular - total,
            "prices_as_of": oldest,
            "stale": bool(oldest and clock.now() - oldest > stale_after),
            "complete": not missing,
            "total_with_travel_grosze": total + travel,
        }
    complete = [v for v in per_store.values() if v["complete"]]
    cheapest = min(complete, key=lambda v: v["total_with_travel_grosze"]) if complete else None
    splits = []
    for a, b in combinations(per_store, 2):
        total, missing = 0, 0
        for iid in needs:
            opts = [x for x in (best.get(a, {}).get(iid), best.get(b, {}).get(iid)) if x]
            if not opts:
                missing += 1
                continue
            total += min(x["package_cost_grosze"] for x in opts)
        splits.append(
            {
                "stores": [stores[a].code, stores[b].code],
                "total_grosze": total,
                "total_with_travel_grosze": total + 2 * travel,
                "missing": missing,
                "complete": missing == 0,
            }
        )
    splits.sort(key=lambda x: (not x["complete"], x["total_with_travel_grosze"]))
    return {
        "needed_items": len(needs),
        "stores": sorted(per_store.values(), key=lambda v: (not v["complete"], v["total_grosze"])),
        "cheapest_complete_store": cheapest["store"]["code"] if cheapest else None,
        "best_two_store_split": splits[0] if splits else None,
        "travel_cost_grosze_per_store": travel,
        "demo_prices": any(o.confidence == "demo" for lst in ctx.offers.values() for o in lst),
        "note": "Comparison uses whole packages per store; incomplete baskets are never ranked as cheapest.",
    }


@router.get("/history")
def history(product_id: int, db: Session = Depends(get_db), user: User = Depends(current_user)):
    if db.get(Product, product_id) is None:
        raise NotFound("Product not found")
    rows = db.scalars(
        select(PriceHistory).where(PriceHistory.product_id == product_id).order_by(PriceHistory.observed_at)
    )
    return [
        {
            "store_id": r.store_id,
            "price_grosze": r.price_grosze,
            "promo_price_grosze": r.promo_price_grosze,
            "observed_at": r.observed_at,
            "source": r.source,
        }
        for r in rows
    ]
