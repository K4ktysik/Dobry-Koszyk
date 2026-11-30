"""Deterministic promotion & package pricing engine.

All money is integer grosze. The engine is pure (no DB) so the optimizer, the shopping list and the
tests share exactly one implementation of "how much do N packages of this offer cost".

Rules (see docs/MEAL_OPTIMIZER.md §Pricing):
* An offer is bought in whole packages. Need 200 g, package 1 kg → you pay for 1 kg.
* At most ONE promotion is applied to an offer line (promotions are never stacked).
* A promotion applies only if: valid on the shopping date (incl. day-of-week), region matches,
  required loyalty program is held, required coupon is activated by the user, min_qty is met.
* max_qty caps the number of units sold at the promotional price; extra units cost the regular price.
* Promotions with a minimum basket value are not applied per-line; see apply_basket_thresholds().
"""

from __future__ import annotations

from dataclasses import dataclass, field
from datetime import date, datetime
from decimal import Decimal

from app.core.money import mul_ratio, percent_off

PROMO_KINDS = {"percent", "fixed_price", "buy_x_get_y", "nth_item_discount", "multi_buy", "bundle_price"}

# Confidence levels that count as "confirmed by a current source" for the price-coverage indicator.
CONFIRMED_CONFIDENCE = {"live", "manual", "user_observed", "my_price"}


@dataclass(frozen=True)
class PromoSpec:
    id: int
    kind: str
    params: dict
    valid_from: date
    valid_to: date
    requires_loyalty_program_id: int | None = None
    requires_coupon_activation: bool = False
    min_qty: int | None = None
    max_qty: int | None = None
    days_of_week: tuple[int, ...] | None = None
    region: str | None = None
    min_basket_grosze: int | None = None
    description: str | None = None
    confidence: str = "demo"


@dataclass(frozen=True)
class OfferSpec:
    id: int
    store_id: int
    product_id: int
    ingredient_id: int | None
    product_name: str
    package_quantity: Decimal
    regular_price_grosze: int
    confidence: str
    fetched_at: datetime | None = None
    valid_from: date | None = None
    valid_to: date | None = None
    region: str | None = None
    promotions: tuple[PromoSpec, ...] = ()


@dataclass(frozen=True)
class ShopperContext:
    shopping_date: date
    loyalty_program_ids: frozenset[int] = frozenset()
    coupon_program_ids: frozenset[int] = frozenset()  # programs in which the user activates coupons
    region: str | None = None


@dataclass(frozen=True)
class PriceQuote:
    units: int
    regular_total: int
    final_total: int
    promotion: PromoSpec | None = None
    reasons_skipped: tuple[str, ...] = field(default_factory=tuple)

    @property
    def savings(self) -> int:
        return self.regular_total - self.final_total


def offer_is_valid(offer: OfferSpec, ctx: ShopperContext) -> bool:
    if offer.valid_from and ctx.shopping_date < offer.valid_from:
        return False
    if offer.valid_to and ctx.shopping_date > offer.valid_to:
        return False
    if offer.region and offer.region != ctx.region:
        return False
    return True


def promo_eligibility(promo: PromoSpec, ctx: ShopperContext) -> str | None:
    """Returns None if eligible, otherwise a machine-readable reason."""
    if promo.kind not in PROMO_KINDS:
        return "unsupported_kind"
    if not (promo.valid_from <= ctx.shopping_date <= promo.valid_to):
        return "expired" if ctx.shopping_date > promo.valid_to else "not_started"
    if promo.days_of_week is not None and ctx.shopping_date.weekday() not in promo.days_of_week:
        return "wrong_day"
    if promo.region and promo.region != ctx.region:
        return "region"
    if promo.requires_loyalty_program_id is not None:
        if promo.requires_loyalty_program_id not in ctx.loyalty_program_ids:
            return "loyalty_required"
        if promo.requires_coupon_activation and promo.requires_loyalty_program_id not in ctx.coupon_program_ids:
            return "coupon_not_activated"
    elif promo.requires_coupon_activation:
        # A coupon without a known program cannot be verified as available to the user.
        return "coupon_not_activated"
    if promo.min_basket_grosze:
        return "basket_threshold"  # evaluated at basket level only
    return None


def promo_total(regular: int, promo: PromoSpec, units: int) -> int:
    """Total price for `units` units with `promo` applied (eligibility assumed checked)."""
    if units <= 0:
        return 0
    if promo.min_qty and units < promo.min_qty:
        return regular * units
    capped = units if promo.max_qty is None else min(units, promo.max_qty)
    rest = units - capped
    p = promo.params
    k = promo.kind
    if k == "percent":
        promo_part = percent_off(regular, int(p["percent_bp"])) * capped
    elif k == "fixed_price":
        promo_part = min(int(p["price_grosze"]), regular) * capped
    elif k == "buy_x_get_y":
        buy, free = int(p["buy"]), int(p["free"])
        groups = capped // (buy + free)
        promo_part = regular * (capped - groups * free)
    elif k == "nth_item_discount":
        n, bp = int(p["n"]), int(p["percent_bp"])
        discounted = capped // n
        promo_part = regular * (capped - discounted) + percent_off(regular, bp) * discounted
    elif k == "multi_buy":
        min_units = int(p["min_units"])
        if capped < min_units:
            promo_part = regular * capped
        elif "unit_price_grosze" in p:
            promo_part = min(int(p["unit_price_grosze"]), regular) * capped
        else:
            promo_part = percent_off(regular, int(p["percent_bp"])) * capped
    elif k == "bundle_price":
        qty, price = int(p["qty"]), int(p["price_grosze"])
        groups = capped // qty
        promo_part = min(price, regular * qty) * groups + regular * (capped - groups * qty)
    else:  # pragma: no cover - guarded by promo_eligibility
        raise ValueError(f"unknown promotion kind {k}")
    return promo_part + regular * rest


def quote(offer: OfferSpec, units: int, ctx: ShopperContext) -> PriceQuote:
    """Best single-promotion price for buying `units` packages of `offer`."""
    regular_total = offer.regular_price_grosze * units
    best_total, best_promo = regular_total, None
    skipped: list[str] = []
    for promo in offer.promotions:
        reason = promo_eligibility(promo, ctx)
        if reason:
            skipped.append(f"{promo.id}:{reason}")
            continue
        total = promo_total(offer.regular_price_grosze, promo, units)
        if total < best_total:
            best_total, best_promo = total, promo
    return PriceQuote(units, regular_total, best_total, best_promo, tuple(skipped))


def cost_table(offer: OfferSpec, max_units: int, ctx: ShopperContext) -> list[int]:
    """cost_table[n] = cheapest total for n packages; used by the CP-SAT Element constraint."""
    return [quote(offer, n, ctx).final_total for n in range(max_units + 1)]


def unit_price_per_base(offer: OfferSpec, per: int = 1000) -> int:
    """Regular price per `per` base units (e.g. per kg / per litre), rounded half-up."""
    q = offer.package_quantity
    return mul_ratio(offer.regular_price_grosze, int(per * 1000), int(q * 1000)) if q > 0 else 0


def apply_basket_thresholds(
    lines: list[tuple[OfferSpec, PriceQuote]], ctx: ShopperContext
) -> list[tuple[OfferSpec, PriceQuote]]:
    """Second pass: apply promotions with a minimum basket value if the store basket reaches it.

    Threshold is checked against the store's basket total *before* the threshold promotions
    themselves are applied (conservative interpretation; real store rules may differ).
    """
    totals: dict[int, int] = {}
    for offer, q in lines:
        totals[offer.store_id] = totals.get(offer.store_id, 0) + q.final_total
    out = []
    for offer, q in lines:
        best = q
        for promo in offer.promotions:
            if not promo.min_basket_grosze:
                continue
            relaxed = PromoSpec(**{**promo.__dict__, "min_basket_grosze": None})
            if promo_eligibility(relaxed, ctx) is not None:
                continue
            if totals[offer.store_id] < promo.min_basket_grosze:
                continue
            total = promo_total(offer.regular_price_grosze, relaxed, q.units)
            if total < best.final_total:
                best = PriceQuote(q.units, q.regular_total, total, promo, q.reasons_skipped)
        out.append((offer, best))
    return out
