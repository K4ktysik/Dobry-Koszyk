"""Endpoints used by the offline-first app: public bundle/prices and stateless exact optimisation."""

from sqlalchemy import func, select

from app.core.db import SessionLocal
from app.models import MemberAllergy, User


def profile(**prefs):
    base = {
        "diet_type": "none",
        "meal_types": ["lunch"],
        "plan_days": [0, 1, 2],
        "cook_days": [0, 1, 2],
        "optimization_mode": "cheapest",
        "max_stores": 3,
        "allow_over_budget": False,
    }
    base.update(prefs)
    return {
        "preferences": base,
        "stores": ["biedronka", "lidl", "kaufland"],
        "equipment": ["electric_stove", "oven"],
        "loyalty_programs": [],
        "budget": {"amount_grosze": 20000, "period": "week"},
        "nutrition_goal": None,
        "members": [
            {
                "name": "Ja",
                "portion_pct": 100,
                "allergens": ["milk"],
                "avoid_traces": True,
                "excluded_ingredients": ["onion"],
                "custom_allergens": [],
                "preferences": [],
            }
        ],
    }


def test_public_bundle_and_prices(client):
    c = client.get("/api/v1/catalog/bundle").json()
    p = client.get("/api/v1/catalog/prices").json()
    assert c["format"] == 1 and len(c["recipes"]) >= 100 and len(c["ingredients"]) >= 90
    assert p["format"] == 1 and p["offers"]
    # every price carries its provenance; demo data is always labelled as such
    assert {o["confidence"] for o in p["offers"]} <= {"demo", "manual", "live", "user_observed", "estimated"}
    assert any(o["confidence"] == "demo" for o in p["offers"])
    assert p["store_status"]["biedronka"] in ("demo", "manual") and p["store_status"]["dino"] == "none"
    o = p["offers"][0]
    assert isinstance(o["package_milli"], int) and isinstance(o["price"], int)


def test_stateless_optimize_respects_constraints_and_stores_nothing(client):
    with SessionLocal() as db:
        users_before = db.scalar(select(func.count(User.id)))
        allergies_before = db.scalar(select(func.count(MemberAllergy.id)))
    r = client.post(
        "/api/v1/optimize",
        json={
            "profile": profile(),
            "week_start": "2026-12-07",
            "pantry": [{"ingredient_code": "pasta", "quantity": 500, "unit": "g"}],
        },
    )
    assert r.status_code == 200, r.json()
    a = r.json()["assignment"]
    assert set(a) == {"2026-12-07|lunch", "2026-12-08|lunch", "2026-12-09|lunch"}
    bundle = {x["code"]: x for x in client.get("/api/v1/catalog/bundle").json()["recipes"]}
    ings = {i["id"]: i for i in client.get("/api/v1/catalog/bundle").json()["ingredients"]}
    for code in a.values():
        for iid, _, optional in bundle[code]["ingredients"]:
            if not optional:
                assert "milk" not in ings[iid]["allergens"] and ings[iid]["code"] != "onion"
    with SessionLocal() as db:
        assert db.scalar(select(func.count(User.id))) == users_before
        assert db.scalar(select(func.count(MemberAllergy.id))) == allergies_before


def test_stateless_optimize_explains_low_budget(client):
    prof = profile(meal_types=["breakfast", "lunch", "dinner"], plan_days=[0, 1, 2, 3, 4, 5, 6])
    prof["budget"] = {"amount_grosze": 500, "period": "week"}
    prof["members"][0]["allergens"] = []  # milk allergy alone already leaves no breakfast (explained separately)
    r = client.post("/api/v1/optimize", json={"profile": prof, "week_start": "2026-12-07"})
    assert r.status_code == 422 and r.json()["error"]["code"] == "budget_too_low"
