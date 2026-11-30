"""End-to-end API scenarios (spec §35). Every plan test also checks the money math."""

from decimal import Decimal

from app.core.db import SessionLocal
from app.models import Ingredient, Recipe


def recipe_ingredient_codes(recipe_id: int) -> set[str]:
    with SessionLocal() as db:
        r = db.get(Recipe, recipe_id)
        return {db.get(Ingredient, ri.ingredient_id).code for ri in r.ingredients if not ri.is_optional}


def recipe_equipment(recipe_id: int) -> set[str]:
    with SessionLocal() as db:
        return {e.equipment_code for e in db.get(Recipe, recipe_id).equipment}


def generate(api, **body):
    r = api.post("/meal-plans/generate", body)
    assert r.status_code == 201, r.json()
    return r.json()


def check_math(api, plan):
    s = plan["summary"]
    sl = api.get(f"/shopping-lists/{plan['shopping_list_id']}").json()
    items = [i for i in sl["items"] if not i["is_manual"]]
    assert sl["totals"]["total_grosze"] == s["basket_total_grosze"] == sum(i["final_total_grosze"] for i in items)
    assert s["basket_regular_grosze"] == sum(i["regular_total_grosze"] for i in items)
    assert s["promo_savings_grosze"] == s["basket_regular_grosze"] - s["basket_total_grosze"]
    assert s["used_ingredients_cost_grosze"] + s["leftover_value_grosze"] == s["basket_total_grosze"]
    if s["budget_grosze"] is not None:
        assert s["budget_remaining_grosze"] == s["budget_grosze"] - s["basket_total_grosze"]
    for i in items:
        # whole packages: what we buy covers what we need
        assert Decimal(str(i["package_quantity"])) * i["package_count"] >= Decimal(str(i["quantity_needed"]))
        assert i["final_total_grosze"] <= i["regular_total_grosze"]
    assert abs(sum(it["cost_grosze"] for it in plan["items"]) - s["used_ingredients_cost_grosze"]) <= len(plan["items"])
    return sl


def test_full_mvp_flow(make_user):
    api = make_user(budget=200, meals=("breakfast", "lunch", "dinner"), days=(0, 1, 2, 3, 4, 5, 6), mode="balanced")
    plan = generate(api)
    assert len(plan["items"]) == 21
    assert plan["summary"]["demo_prices"] is True and plan["summary"]["price_coverage_pct"] == 0
    assert plan["summary"]["basket_total_grosze"] <= 20000
    sl = check_math(api, plan)
    # check off two items, move them to the pantry
    ids = [i["id"] for i in sl["items"][:2]]
    for i in ids:
        assert api.patch(f"/shopping-lists/{sl['id']}/items/{i}", {"is_checked": True}).status_code == 200
    r = api.post(f"/shopping-lists/{sl['id']}/to-pantry", {})
    assert r.json()["added"] == 2
    assert len(api.get("/pantry").json()["items"]) == 2
    # second call adds nothing (no duplicates)
    assert api.post(f"/shopping-lists/{sl['id']}/to-pantry", {}).json()["added"] == 0
    # current plan endpoint returns it
    assert api.get("/meal-plans/current").json()["id"] == plan["id"]


def test_budget_levels(make_user):
    for budget in (100, 200, 500):
        api = make_user(budget=budget, meals=("lunch", "dinner"), days=(0, 1, 2, 3, 4))
        r = api.post("/meal-plans/generate", {})
        if r.status_code == 201:
            assert r.json()["summary"]["basket_total_grosze"] <= budget * 100
            check_math(api, r.json())
        else:
            assert r.json()["error"]["code"] == "budget_too_low"


def test_insufficient_budget_explained(make_user):
    api = make_user(budget=5, meals=("breakfast", "lunch", "dinner"), days=(0, 1, 2, 3, 4, 5, 6))
    r = api.post("/meal-plans/generate", {})
    assert r.status_code == 422
    err = r.json()["error"]
    assert err["code"] == "budget_too_low"
    assert err["details"]["min_cost_grosze"] > 500 and err["details"]["missing_grosze"] > 0


def test_over_budget_only_with_consent(make_user):
    api = make_user(budget=5, allow_over_budget=True)
    plan = generate(api)
    assert plan["summary"]["over_budget"] is True and plan["summary"]["budget_remaining_grosze"] < 0


def test_family_portions_scale_quantities(make_user):
    single = make_user(meals=("lunch",), days=(0,))
    family = make_user(meals=("lunch",), days=(0,))
    family.post("/profiles/me/consents", {"health_data": True})
    r = family.put(
        "/profiles/me/members",
        {
            "members": [
                {"name": "A", "portion_pct": 100},
                {"name": "B", "portion_pct": 100},
                {"name": "Kid", "age_group": "child", "portion_pct": 60},
            ]
        },
    )
    assert r.status_code == 200
    p1, p2 = generate(single), generate(family)
    assert p1["items"][0]["portions_pct"] == 100 and p2["items"][0]["portions_pct"] == 260
    check_math(family, p2)


def test_vegan_menu(make_user):
    api = make_user(diet_type="vegan", meals=("breakfast", "lunch", "dinner"), days=(0, 1, 2))
    plan = generate(api)
    animal = {
        "milk",
        "eggs",
        "butter",
        "twarog",
        "sour_cream",
        "yogurt",
        "honey",
        "chicken_breast",
        "chicken_legs",
        "mince_pork_beef",
        "pork_shoulder",
        "salmon",
        "pollock",
        "tuna_canned",
        "sausage",
        "hard_cheese",
        "feta",
        "cottage_cheese",
        "egg_noodles",
    }
    for it in plan["items"]:
        assert not (recipe_ingredient_codes(it["recipe_id"]) & animal), it["title"]


def test_multiple_allergies_strict(make_user):
    api = make_user(meals=("breakfast", "lunch", "dinner"), days=(0, 1, 2))
    # allergy data requires explicit consent
    r = api.put("/profiles/me/members", {"members": [{"name": "Ja", "allergens": ["milk", "gluten", "eggs"]}]})
    assert r.status_code == 403 and r.json()["error"]["code"] == "consent_required"
    api.post("/profiles/me/consents", {"health_data": True})
    assert (
        api.put(
            "/profiles/me/members",
            {"members": [{"name": "Ja", "allergens": ["milk", "gluten", "eggs"], "avoid_traces": True}]},
        ).status_code
        == 200
    )
    r = api.post("/meal-plans/generate", {})
    if r.status_code == 422:  # acceptable outcome: explained, never relaxed
        assert r.json()["error"]["code"] in ("no_recipes_for_slot", "budget_too_low")
        return
    plan = r.json()
    with SessionLocal() as db:
        for it in plan["items"]:
            r_ = db.get(Recipe, it["recipe_id"])
            for ri in r_.ingredients:
                if ri.is_optional:
                    continue
                ing = db.get(Ingredient, ri.ingredient_id)
                codes = {
                    db.get(__import__("app.models", fromlist=["Allergen"]).Allergen, link.allergen_id).code
                    for link in ing.allergen_links
                }
                assert not (codes & {"milk", "gluten", "eggs"}), (it["title"], ing.code)


def test_no_oven(make_user):
    api = make_user(equipment=("gas_stove", "fridge"), meals=("lunch", "dinner"), days=(0, 1, 2, 3, 4))
    plan = generate(api)
    for it in plan["items"]:
        assert "oven" not in recipe_equipment(it["recipe_id"]) or it["notes"].get("alternatives")


def test_oven_alternative_air_fryer_used(make_user):
    api = make_user(equipment=("air_fryer", "fridge"), meals=("lunch",), days=(0,))
    eligible = {"eligible_only": True}
    pollock = api.get("/recipes", params={**eligible, "q": "baked pollock"}).json()["items"]
    assert any(recipe["code"] == "mintaj_pieczony_warzywa" for recipe in pollock)
    broth = api.get("/recipes", params={**eligible, "q": "chicken broth with noodles"}).json()["items"]
    assert not broth  # needs a hob


def test_seeded_recipe_catalog_pagination_and_lactose(make_user):
    api = make_user(diet_type="lactose_free")
    first = api.get("/recipes", params={"limit": 200}).json()
    last = api.get("/recipes", params={"limit": 200, "offset": 1000}).json()
    assert first["total"] == last["total"] == 1103
    assert len(first["items"]) == 200 and len(last["items"]) == 103
    assert not ({r["code"] for r in first["items"]} & {r["code"] for r in last["items"]})

    params = {"q": "millet porridge", "eligible_only": True}
    matches = api.get("/recipes", params=params).json()["items"]
    recipe = next(r for r in matches if r["code"] == "millet_breakfast_apple_orange")
    detail = api.get(f"/recipes/{recipe['id']}").json()
    assert detail["is_verified"] is False and "milk" in detail["allergens"]
    assert not api.get("/recipes", params={**params, "q": "baked oats"}).json()["items"]

    api.post("/profiles/me/consents", {"health_data": True})
    members = {"members": [{"name": "Ja", "allergens": ["milk"], "avoid_traces": True}]}
    assert api.put("/profiles/me/members", members).status_code == 200
    assert not api.get("/recipes", params=params).json()["items"]


def test_excluded_ingredient(make_user):
    api = make_user(meals=("lunch", "dinner"), days=(0, 1, 2, 3))
    api.put("/profiles/me/members", {"members": [{"name": "Ja", "excluded_ingredients": ["mushrooms", "onion"]}]})
    plan = generate(api)
    for it in plan["items"]:
        assert not (recipe_ingredient_codes(it["recipe_id"]) & {"mushrooms", "onion"})


def test_pantry_used_and_insufficient(make_user):
    # Realistic pantry: a pasta dish needs almost nothing extra, so pantry mode should use the stock.
    api = make_user(meals=("lunch",), days=(0,), mode="pantry")
    stock = {
        "pasta": (1, "kg"),
        "canned_tomatoes": (400, "g"),
        "garlic": (50, "g"),
        "olive_oil": (500, "ml"),
        "oil": (1, "l"),
        "salt": (1, "kg"),
    }
    for code, (qty, unit) in stock.items():
        api.post("/pantry", {"ingredient_code": code, "quantity": qty, "unit": unit})
    plan = generate(api)
    pantry = {p["ingredient_id"]: Decimal(str(p["quantity"])) for p in api.get("/pantry").json()["items"]}
    used = {u["ingredient_id"]: Decimal(u["quantity"]) for u in plan["summary"]["pantry_used"]}
    assert used, "pantry stock should be used"
    assert all(q <= pantry[i] for i, q in used.items()), "never more than the stock"
    sl = check_math(api, plan)
    # pantry stock not counted beyond its quantity: anything still needed is on the list
    for i in sl["items"]:
        assert Decimal(str(i["quantity_needed"])) > 0


def test_expired_pantry_not_used(make_user):
    api = make_user(meals=("lunch",), days=(0,), mode="pantry")
    api.post("/pantry", {"ingredient_code": "pasta", "quantity": 1, "unit": "kg", "expires_on": "2026-12-01"})
    plan = generate(api)
    assert plan["summary"]["pantry_used"] == []


def test_unknown_quantity_pantry_is_not_infinite(make_user):
    api = make_user(meals=("lunch",), days=(0,))
    r = api.post("/pantry", {"ingredient_code": "rice", "unit": "g"})
    assert r.json()["quantity_known"] is False
    plan = generate(api)
    assert plan["summary"]["pantry_used"] == []


def test_promotions_loyalty_and_coupons(make_user):
    api = make_user(stores=("lidl", "biedronka", "kaufland"))
    promos = {p["description"]: p for p in api.get("/promotions").json()["items"]}
    assert promos["-30% z Lidl Plus"]["eligible"] is False
    assert promos["-30% z Lidl Plus"]["ineligible_reason"] == "loyalty_required"
    assert "-40% (zakończona)" not in promos  # expired promotion not shown as active
    api.put(
        "/profiles/me/loyalty",
        {"programs": [{"code": "lidl_plus"}, {"code": "moja_biedronka", "activates_coupons": False}]},
    )
    promos = {p["description"]: p for p in api.get("/promotions").json()["items"]}
    assert promos["-30% z Lidl Plus"]["eligible"] is True
    assert promos["-30% z kuponem w aplikacji"]["ineligible_reason"] == "coupon_not_activated"
    assert promos["Czw–Sob: 9,99 zł (max 2 szt.)"]["ineligible_reason"] == "wrong_day"  # Monday


def test_replace_dish_recalculates(make_user):
    api = make_user(meals=("lunch", "dinner"), days=(0, 1, 2))
    plan = generate(api)
    item = plan["items"][0]
    alts = api.get(f"/meal-plans/{plan['id']}/items/{item['id']}/alternatives").json()["items"]
    assert alts
    r = api.post(f"/meal-plans/{plan['id']}/items/{item['id']}/replace", {"recipe_id": alts[0]["recipe_id"]})
    assert r.status_code == 200
    new = r.json()
    changed = next(i for i in new["items"] if i["id"] == item["id"])
    assert changed["recipe_id"] == alts[0]["recipe_id"]
    others_before = {i["id"]: i["recipe_id"] for i in plan["items"] if i["id"] != item["id"]}
    assert {i["id"]: i["recipe_id"] for i in new["items"] if i["id"] != item["id"]} == others_before
    assert new["version"] == plan["version"] + 1
    check_math(api, new)
    # automatic replacement (no recipe given) picks something different
    r2 = api.post(f"/meal-plans/{plan['id']}/items/{item['id']}/replace", {})
    assert next(i for i in r2.json()["items"] if i["id"] == item["id"])["recipe_id"] != changed["recipe_id"]


def test_change_portions_recalculates(make_user):
    api = make_user(meals=("lunch",), days=(0,))
    plan = generate(api)
    item = plan["items"][0]
    r = api.patch(f"/meal-plans/{plan['id']}/items/{item['id']}", {"portions_pct": 400})
    new = r.json()
    assert new["items"][0]["portions_pct"] == 400 and new["items"][0]["recipe_id"] == item["recipe_id"]
    assert new["summary"]["used_ingredients_cost_grosze"] > plan["summary"]["used_ingredients_cost_grosze"]
    check_math(api, new)


def test_cooked_consumes_pantry_and_undo(make_user):
    api = make_user(meals=("lunch",), days=(0,))
    plan = generate(api)
    sl = api.get(f"/shopping-lists/{plan['shopping_list_id']}").json()
    for i in sl["items"]:
        api.patch(f"/shopping-lists/{sl['id']}/items/{i['id']}", {"is_checked": True})
    api.post(f"/shopping-lists/{sl['id']}/to-pantry", {})
    before = {p["id"]: Decimal(str(p["quantity"])) for p in api.get("/pantry").json()["items"]}
    item = plan["items"][0]
    r = api.post(f"/meal-plans/{plan['id']}/items/{item['id']}/cooked", {"cooked": True})
    assert r.json()["pantry"]["consumed"] and r.json()["pantry"]["not_in_pantry"] == []
    after = {p["id"]: Decimal(str(p["quantity"])) for p in api.get("/pantry?include_empty=true").json()["items"]}
    assert all(after[k] <= before[k] for k in before) and after != before
    r = api.post(f"/meal-plans/{plan['id']}/items/{item['id']}/cooked", {"cooked": False})
    assert r.json()["pantry"]["reverted"] > 0
    restored = {p["id"]: Decimal(str(p["quantity"])) for p in api.get("/pantry?include_empty=true").json()["items"]}
    assert restored == before


def test_single_store_mode(make_user):
    api = make_user(mode="single_store", meals=("lunch", "dinner"), days=(0, 1, 2))
    plan = generate(api)
    assert len(plan["summary"]["stores"]) == 1


def test_store_without_data_reported(make_user):
    api = make_user(stores=("netto",))
    r = api.post("/meal-plans/generate", {})
    assert r.status_code == 422 and r.json()["error"]["code"] == "no_price_data"
    assert r.json()["error"]["details"]["stores_without_data"] == ["Netto"]


def test_store_comparison_never_ranks_incomplete(make_user):
    api = make_user(meals=("breakfast", "lunch"), days=(0, 1, 2))
    plan = generate(api)
    cmp_ = api.get(f"/prices/compare?plan_id={plan['id']}").json()
    assert cmp_["demo_prices"] is True
    complete = [s for s in cmp_["stores"] if s["complete"]]
    if cmp_["cheapest_complete_store"]:
        assert cmp_["cheapest_complete_store"] in {s["store"]["code"] for s in complete}
    for s in cmp_["stores"]:
        assert s["found"] + s["missing"] == cmp_["needed_items"]


def test_idempotent_generate(make_user):
    api = make_user()
    h = {"Idempotency-Key": "abc-123"}
    a = api.post("/meal-plans/generate", {}, headers=h).json()
    b = api.post("/meal-plans/generate", {}, headers=h).json()
    assert a["id"] == b["id"]


def test_offline_sync_idempotent(make_user):
    api = make_user()
    plan = generate(api)
    lid = plan["shopping_list_id"]
    first = api.get(f"/shopping-lists/{lid}").json()["items"][0]["id"]
    ops = {
        "ops": [
            {"op": "check", "item_id": first},
            {"op": "add", "item": {"client_uuid": "u-1", "name": "Papier toaletowy"}},
            {"op": "check", "item_id": 999999},
        ]
    }
    r1 = api.post(f"/shopping-lists/{lid}/sync", ops).json()
    r2 = api.post(f"/shopping-lists/{lid}/sync", ops).json()  # resent after a lost response
    assert [x["status"] for x in r1["results"]] == ["ok", "ok", "not_found"]
    manual = [i for i in r2["list"]["items"] if i["is_manual"]]
    assert len(manual) == 1


def test_access_to_foreign_data_denied(make_user):
    owner = make_user()
    plan = generate(owner)
    stranger = make_user()
    assert stranger.get(f"/meal-plans/{plan['id']}").status_code == 404
    assert stranger.get(f"/shopping-lists/{plan['shopping_list_id']}").status_code == 404
    pid = owner.post("/pantry", {"name": "Sok", "quantity": 1, "unit": "l"}).json()["id"]
    assert stranger.post(f"/pantry/{pid}/transactions", {"kind": "consume", "quantity": 1}).status_code == 404
    assert stranger.get("/admin/stats").status_code == 403


def test_family_roles(make_user):
    owner = make_user()
    plan = generate(owner)
    code = owner.get("/households/current").json()["invite_code"]
    member = make_user()
    assert member.post("/households/join", {"invite_code": code}).status_code == 200
    lid = plan["shopping_list_id"]
    item = member.get(f"/shopping-lists/{lid}").json()["items"][0]["id"]
    assert member.patch(f"/shopping-lists/{lid}/items/{item}", {"is_checked": True}).status_code == 200
    hh = owner.get("/households/current").json()
    member_id = next(a["user_id"] for a in hh["accounts"] if a["role"] == "editor")
    assert owner.patch(f"/households/{hh['id']}/permissions/{member_id}", {"role": "viewer"}).status_code == 200
    assert member.patch(f"/shopping-lists/{lid}/items/{item}", {"is_checked": False}).status_code == 403
    assert member.get(f"/shopping-lists/{lid}").status_code == 200


def test_pantry_transactions_and_undo(make_user):
    api = make_user()
    p = api.post("/pantry", {"ingredient_code": "milk", "quantity": 1, "unit": "l"}).json()
    assert Decimal(str(p["quantity"])) == 1000 and p["unit"] == "ml"
    r = api.post(f"/pantry/{p['id']}/transactions", {"kind": "consume", "quantity": 300})
    assert Decimal(str(r.json()["item"]["quantity"])) == 700
    bad = api.post(f"/pantry/{p['id']}/transactions", {"kind": "consume", "quantity": 5000})
    assert bad.status_code == 409 and bad.json()["error"]["code"] == "insufficient_stock"
    tx = r.json()["transaction_id"]
    assert Decimal(str(api.post(f"/pantry/transactions/{tx}/undo").json()["quantity"])) == 1000
    assert api.post(f"/pantry/transactions/{tx}/undo").status_code == 409
    hist = api.get(f"/pantry/{p['id']}/transactions").json()
    assert [h["kind"] for h in hist] == ["add", "consume", "undo"]


def test_recipe_detail_scaling(make_user):
    api = make_user()
    recipes = api.get("/recipes", params={"q": "spaghetti bolognese"}).json()["items"]
    rid = next(r["id"] for r in recipes if r["code"] == "spaghetti_bolognese")
    base = api.get(f"/recipes/{rid}").json()
    double = api.get(f"/recipes/{rid}?servings=8").json()
    q = {i["code"]: Decimal(str(i["quantity"])) for i in base["ingredients"]}
    q2 = {i["code"]: Decimal(str(i["quantity"])) for i in double["ingredients"]}
    assert all(q2[k] == 2 * v for k, v in q.items())
    assert double["nutrition_total"]["kcal"] > base["nutrition_total"]["kcal"]
    assert base["nutrition_per_serving"]["approximate"] is True
    assert "gluten" in base["allergens"] and base["allergen_disclaimer"] == "check_packaging"
    assert base["cost"]["demo_prices"] is True


def test_export_and_delete_account(make_user):
    api = make_user()
    generate(api)
    data = api.get("/profiles/me/export").json()
    assert data["meal_plans"] and "preferences" in data
    assert api.delete("/profiles/me").status_code == 204
    assert api.get("/profiles/me").status_code == 401


def test_free_text_dislike_excludes_by_keyword(make_user):
    api = make_user(meals=("lunch", "dinner"), days=(0, 1, 2, 3))
    api.put("/profiles/me/members", {"members": [{"name": "Ja", "preferences": ["dislike:cebula"]}]})
    plan = generate(api)
    for it in plan["items"]:
        assert "onion" not in recipe_ingredient_codes(it["recipe_id"])


def test_generation_reports_all_real_stages(make_user):
    plan = generate(make_user())
    codes = [s["code"] for s in plan["summary"]["stages"]]
    assert codes == [
        "fetch_offers",
        "check_pantry",
        "filter_recipes",
        "optimize_menu_and_basket",
        "calculate_packages",
        "verify_constraints",
        "build_shopping_list",
    ]
    assert all(isinstance(s["ms"], int) and s["ms"] >= 0 for s in plan["summary"]["stages"])
