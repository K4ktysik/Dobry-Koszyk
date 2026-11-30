"""Small, hand-checkable optimizer instances (deterministic: 1 worker, fixed date)."""

from datetime import date
from decimal import Decimal

from app.optimizer.model import MODES, OptimizerInput, PantryStock, Slot, solve
from app.services.domain import IngredientData, RecipeIngredientData
from app.services.pricing import OfferSpec, PromoSpec, ShopperContext

D = date(2026, 12, 7)
CTX = ShopperContext(D)


def ing(i, code, unit="g"):
    return IngredientData(
        i,
        code,
        code,
        "x",
        unit,
        Decimal(1),
        Decimal(100),
        Decimal(10),
        Decimal(1),
        Decimal(10),
        Decimal(1),
        allergen_info_complete=True,
    )


ING = {1: ing(1, "rice"), 2: ing(2, "pasta"), 3: ing(3, "eggs", "pcs")}


def offer(oid, ingredient, store, price, qty, promos=()):
    return OfferSpec(oid, store, oid, ingredient, f"p{oid}", Decimal(qty), price, "demo", promotions=tuple(promos))


def base_input(**kw):
    # recipe 10: 200 g rice (2 servings); recipe 20: 250 g pasta (2 servings); recipe 30: 4 eggs (2 servings)
    inp = OptimizerInput(
        slots=[Slot(0, D, "lunch", 200, (10, 20, 30))],
        recipe_ingredients={
            10: (RecipeIngredientData(1, Decimal(200)),),
            20: (RecipeIngredientData(2, Decimal(250)),),
            30: (RecipeIngredientData(3, Decimal(4)),),
        },
        recipe_servings={10: 2, 20: 2, 30: 2},
        recipe_minutes={10: 20, 20: 15, 30: 10},
        ingredients=ING,
        offers={1: [offer(101, 1, 1, 599, 1000)], 2: [offer(201, 2, 1, 399, 500)], 3: [offer(301, 3, 1, 1199, 10)]},
        pantry={},
        ctx=CTX,
        weights=MODES["cheapest"][0],
        workers=1,
        time_limit_s=5,
    )
    for k, v in kw.items():
        setattr(inp, k, v)
    return inp


def test_cheapest_whole_package_cost():
    r = solve(base_input())
    assert r.status == "optimal"
    # pasta: 1 package 3,99 < rice 1 kg 5,99 < eggs 11,99 — whole packages, not used amounts
    assert r.assignment == {0: 20} and r.units == {201: 1} and r.model_cost == 399


def test_pantry_stock_used_first():
    r = solve(base_input(pantry={1: PantryStock(1, Decimal(500))}))
    assert r.assignment == {0: 10} and r.units == {} and r.model_cost == 0
    assert r.pantry_used == {1: Decimal(200)}


def test_insufficient_pantry_buys_remainder():
    inp = base_input(pantry={1: PantryStock(1, Decimal(150))})
    inp.slots = [Slot(0, D, "lunch", 200, (10,))]
    r = solve(inp)
    assert r.pantry_used == {1: Decimal(150)} and r.units == {101: 1}


def test_budget_infeasible():
    r = solve(base_input(budget_grosze=300))
    assert r.status == "infeasible"


def test_budget_respected_and_over_budget_opt_in():
    r = solve(base_input(budget_grosze=300, enforce_budget=False))
    assert r.status == "optimal" and r.model_cost == 399


def test_promotion_one_plus_one_drives_quantity():
    # need 600 g pasta → 2 packages; with 1+1 the second is free.
    promo = PromoSpec(1, "buy_x_get_y", {"buy": 1, "free": 1}, date(2026, 12, 1), date(2026, 12, 13))
    inp = base_input(offers={2: [offer(201, 2, 1, 399, 500, [promo])], 1: [], 3: []})
    inp.slots = [Slot(0, D, "lunch", 480, (20,))]  # 250*4.8/2 = 600 g
    r = solve(inp)
    assert r.units == {201: 2} and r.model_cost == 399


def test_store_limit_single_store():
    # rice cheaper at store 2, pasta only at store 1; two slots need both → with max 1 store must pick store 1
    inp = base_input(
        offers={1: [offer(101, 1, 1, 899, 1000), offer(102, 1, 2, 499, 1000)], 2: [offer(201, 2, 1, 399, 500)], 3: []},
        max_stores=1,
    )
    inp.slots = [Slot(0, D, "lunch", 200, (10,)), Slot(1, D, "dinner", 200, (20,))]
    r = solve(inp)
    assert r.status == "optimal" and set(r.units) == {101, 201}


def test_variety_penalty_avoids_repeats():
    inp = base_input(weights=MODES["variety"][0])
    inp.slots = [Slot(i, date(2026, 12, 7 + i), "lunch", 200, (10, 20)) for i in range(2)]
    r = solve(inp)
    assert sorted(r.assignment.values()) == [10, 20]


def test_locked_slot_respected():
    inp = base_input()
    inp.slots = [Slot(0, D, "lunch", 200, (10, 20, 30), locked_recipe_id=30)]
    assert solve(inp).assignment == {0: 30}


def test_no_offer_and_no_pantry_excludes_recipe():
    inp = base_input(offers={1: [], 2: [offer(201, 2, 1, 399, 500)], 3: []})
    inp.slots = [Slot(0, D, "lunch", 200, (10, 20))]
    assert solve(inp).assignment == {0: 20}


def test_greedy_heuristic_is_complete_and_feasible():
    from app.optimizer.model import greedy_solution

    inp = base_input(max_repeats=1)
    inp.slots = [Slot(i, date(2026, 12, 7 + i), "lunch", 200, (10, 20, 30)) for i in range(3)]
    g = greedy_solution(inp)
    assert g is not None and g.status == "heuristic"
    assert sorted(g.assignment.values()) == [10, 20, 30]  # repeat cap respected
    # packages cover the needs: rice 200 g, pasta 250 g, eggs 4 pcs
    assert g.units == {101: 1, 201: 1, 301: 1} and g.model_cost == 599 + 399 + 1199


def test_greedy_used_as_hint_does_not_change_optimum():
    from app.optimizer.model import greedy_solution

    inp = base_input()
    assert solve(inp, hint=greedy_solution(inp)).model_cost == solve(inp).model_cost == 399


def test_pantry_mode_item_bonus_prefers_using_stock():
    # Rice in the pantry covers recipe 10 fully; pasta (recipe 20) is cheaper to buy than rice would be.
    inp = base_input(pantry={1: PantryStock(1, Decimal(100))}, weights=MODES["cheapest"][0])
    inp.slots = [Slot(0, D, "lunch", 100, (10, 20))]  # rice 100 g needed → fully from pantry
    assert solve(inp).assignment == {0: 10}
    # Only part of the need in stock: cheapest mode buys pasta, pantry mode uses the rice and tops up.
    inp.pantry = {1: PantryStock(1, Decimal(60))}
    assert solve(inp).assignment == {0: 20}
    inp.weights = MODES["pantry"][0]
    r = solve(inp)
    assert r.assignment == {0: 10} and r.pantry_used == {1: Decimal(60)}
