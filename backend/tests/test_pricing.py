"""Pricing engine — deterministic, fixed-date tests for package and promotion math."""

from datetime import date
from decimal import Decimal

from app.core.money import grosze_to_pln_str, mul_ratio, percent_off, pln_to_grosze
from app.services.pricing import (
    OfferSpec,
    PromoSpec,
    ShopperContext,
    apply_basket_thresholds,
    cost_table,
    quote,
    unit_price_per_base,
)

D = date(2026, 12, 7)  # Monday
CTX = ShopperContext(shopping_date=D)
LIDL_PLUS = 7


def promo(kind, params, **kw):
    base = dict(id=1, kind=kind, params=params, valid_from=date(2026, 12, 1), valid_to=date(2026, 12, 13))
    base.update(kw)
    return PromoSpec(**base)


def offer(price=1000, promos=(), qty="1000", **kw):
    base = dict(
        id=1,
        store_id=1,
        product_id=1,
        ingredient_id=1,
        product_name="x",
        package_quantity=Decimal(qty),
        regular_price_grosze=price,
        confidence="demo",
        promotions=tuple(promos),
    )
    base.update(kw)
    return OfferSpec(**base)


def test_money_helpers():
    assert pln_to_grosze("12.345") == 1235
    assert pln_to_grosze("0.10") == 10
    assert grosze_to_pln_str(123456) == "1234,56 zł"
    assert grosze_to_pln_str(-5) == "-0,05 zł"
    assert mul_ratio(999, 1, 3) == 333
    assert mul_ratio(1000, 1, 3) == 333
    assert mul_ratio(1001, 1, 2) == 501  # half-up
    assert percent_off(999, 2500) == 749  # 999 - 249.75→250


def test_regular_price_whole_packages():
    q = quote(offer(price=499), 3, CTX)
    assert (q.regular_total, q.final_total, q.savings, q.promotion) == (1497, 1497, 0, None)


def test_percent_discount():
    q = quote(offer(price=1000, promos=[promo("percent", {"percent_bp": 3000})]), 2, CTX)
    assert q.final_total == 1400 and q.savings == 600


def test_fixed_price_never_above_regular():
    q = quote(offer(price=500, promos=[promo("fixed_price", {"price_grosze": 700})]), 1, CTX)
    assert q.final_total == 500 and q.promotion is None


def test_one_plus_one():
    o = offer(price=800, promos=[promo("buy_x_get_y", {"buy": 1, "free": 1})])
    assert [quote(o, n, CTX).final_total for n in range(6)] == [0, 800, 800, 1600, 1600, 2400]


def test_two_plus_one():
    o = offer(price=300, promos=[promo("buy_x_get_y", {"buy": 2, "free": 1})])
    assert [quote(o, n, CTX).final_total for n in range(7)] == [0, 300, 600, 600, 900, 1200, 1200]


def test_three_plus_one():
    o = offer(price=100, promos=[promo("buy_x_get_y", {"buy": 3, "free": 1})])
    assert quote(o, 4, CTX).final_total == 300
    assert quote(o, 8, CTX).final_total == 600


def test_second_item_half_price():
    o = offer(price=1000, promos=[promo("nth_item_discount", {"n": 2, "percent_bp": 5000})])
    assert [quote(o, n, CTX).final_total for n in range(5)] == [0, 1000, 1500, 2500, 3000]


def test_multi_buy_threshold():
    o = offer(price=500, promos=[promo("multi_buy", {"min_units": 3, "unit_price_grosze": 400})])
    assert quote(o, 2, CTX).final_total == 1000
    assert quote(o, 3, CTX).final_total == 1200


def test_bundle_price():
    o = offer(price=400, promos=[promo("bundle_price", {"qty": 3, "price_grosze": 999})])
    assert quote(o, 3, CTX).final_total == 999
    assert quote(o, 4, CTX).final_total == 1399


def test_max_quantity_limit():
    o = offer(price=1000, promos=[promo("fixed_price", {"price_grosze": 600}, max_qty=2)])
    assert quote(o, 5, CTX).final_total == 2 * 600 + 3 * 1000


def test_min_quantity():
    o = offer(price=1000, promos=[promo("percent", {"percent_bp": 2000}, min_qty=2)])
    assert quote(o, 1, CTX).final_total == 1000
    assert quote(o, 2, CTX).final_total == 1600


def test_expired_promotion_ignored():
    o = offer(price=1000, promos=[promo("percent", {"percent_bp": 5000}, valid_to=date(2026, 12, 6))])
    q = quote(o, 1, CTX)
    assert q.final_total == 1000 and "1:expired" in q.reasons_skipped


def test_not_started_promotion_ignored():
    o = offer(price=1000, promos=[promo("percent", {"percent_bp": 5000}, valid_from=date(2026, 12, 8))])
    assert quote(o, 1, CTX).final_total == 1000


def test_loyalty_card_required():
    o = offer(price=1000, promos=[promo("percent", {"percent_bp": 4000}, requires_loyalty_program_id=LIDL_PLUS)])
    assert quote(o, 1, CTX).final_total == 1000
    with_card = ShopperContext(D, loyalty_program_ids=frozenset({LIDL_PLUS}))
    assert quote(o, 1, with_card).final_total == 600


def test_coupon_requires_activation():
    p = promo("percent", {"percent_bp": 4000}, requires_loyalty_program_id=LIDL_PLUS, requires_coupon_activation=True)
    o = offer(price=1000, promos=[p])
    card_only = ShopperContext(D, loyalty_program_ids=frozenset({LIDL_PLUS}))
    q = quote(o, 1, card_only)
    assert q.final_total == 1000 and "1:coupon_not_activated" in q.reasons_skipped
    activated = ShopperContext(D, loyalty_program_ids=frozenset({LIDL_PLUS}), coupon_program_ids=frozenset({LIDL_PLUS}))
    assert quote(o, 1, activated).final_total == 600


def test_day_of_week_and_region():
    o = offer(price=1000, promos=[promo("percent", {"percent_bp": 5000}, days_of_week=(4, 5))])
    assert quote(o, 1, CTX).final_total == 1000  # Monday
    friday = ShopperContext(date(2026, 12, 11))
    assert quote(o, 1, friday).final_total == 500
    r = offer(price=1000, promos=[promo("percent", {"percent_bp": 5000}, region="mazowieckie")])
    assert quote(r, 1, CTX).final_total == 1000  # unknown user region → not applied
    assert quote(r, 1, ShopperContext(D, region="mazowieckie")).final_total == 500


def test_promotions_not_stacked_best_one_wins():
    o = offer(
        price=1000,
        promos=[
            promo("percent", {"percent_bp": 2000}, id=1),
            promo("buy_x_get_y", {"buy": 1, "free": 1}, id=2),
        ],
    )
    q = quote(o, 2, CTX)
    assert q.final_total == 1000 and q.promotion.id == 2  # 1+1 beats -20% (1600)
    q1 = quote(o, 1, CTX)
    assert q1.final_total == 800 and q1.promotion.id == 1


def test_cost_table_monotone_inputs():
    o = offer(price=800, promos=[promo("buy_x_get_y", {"buy": 1, "free": 1})])
    assert cost_table(o, 4, CTX) == [0, 800, 800, 1600, 1600]


def test_unit_price():
    assert unit_price_per_base(offer(price=399, qty="500")) == 798  # 7,98 zł/kg
    assert unit_price_per_base(offer(price=1, qty="3")) == 333


def test_basket_threshold_promotion():
    thr = promo("percent", {"percent_bp": 5000}, min_basket_grosze=5000)
    a = offer(id=1, price=1000, promos=[thr])
    b = offer(id=2, price=3000)
    lines = [(a, quote(a, 1, CTX)), (b, quote(b, 1, CTX))]
    assert lines[0][1].final_total == 1000  # not applied per line
    out = apply_basket_thresholds(lines, CTX)
    assert out[0][1].final_total == 1000  # basket 40 zł < 50 zł
    lines2 = [(a, quote(a, 1, CTX)), (b, quote(b, 2, CTX))]
    out2 = apply_basket_thresholds(lines2, CTX)
    assert out2[0][1].final_total == 500  # basket 70 zł ≥ 50 zł


def test_offer_validity_window():
    from app.services.pricing import offer_is_valid

    assert not offer_is_valid(offer(valid_to=date(2026, 12, 6)), CTX)
    assert offer_is_valid(offer(valid_from=date(2026, 12, 1), valid_to=date(2026, 12, 7)), CTX)
    assert not offer_is_valid(offer(region="pomorskie"), CTX)
