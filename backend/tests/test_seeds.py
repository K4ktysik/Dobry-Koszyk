"""Seed data integrity: references, translations, demo price coverage (runs without the DB)."""

import csv
import json

from app.seeds.loader import SEED_DIR

LANGS = ("pl", "en", "ru")


def _recipes():
    data = []
    for p in sorted(SEED_DIR.glob("recipes*.json")):
        data.extend(json.loads(p.read_text(encoding="utf-8")))
    return data


def test_recipes_reference_known_data():
    ingredients = {r["code"]: r for r in csv.DictReader((SEED_DIR / "ingredients.csv").open(encoding="utf-8"))}
    ref = json.loads((SEED_DIR / "reference.json").read_text(encoding="utf-8"))
    equipment = {e["code"] for e in ref["equipment"]}
    categories = {c["code"] for c in ref["recipe_categories"]}
    meal_types = {"breakfast", "second_breakfast", "lunch", "afternoon_snack", "dinner", "snack"}
    recipes = _recipes()
    codes = [r["code"] for r in recipes]
    assert len(codes) == len(set(codes)), "duplicate recipe codes"
    assert len(recipes) >= 100
    for r in recipes:
        for lang in LANGS:
            assert r["title"][lang] and r["desc"][lang] and r["storage"][lang], (r["code"], lang)
        assert r["meal_types"] and set(r["meal_types"]) <= meal_types, r["code"]
        assert set(r.get("categories", [])) <= categories, r["code"]
        assert set(r.get("equipment", [])) <= equipment, r["code"]
        for alt in r.get("alternatives", {}).values():
            assert alt[0] in equipment and all(alt[1][lang] for lang in LANGS), r["code"]
        for ing in r["ingredients"]:
            assert ing[0] in ingredients, (r["code"], ing[0])
            assert float(ing[1]) > 0, (r["code"], ing[0])
        for step in r["steps"]:
            assert len(step) in (3, 4) and all(step[:3]), r["code"]


def test_every_ingredient_has_demo_price_and_translations():
    ingredients = list(csv.DictReader((SEED_DIR / "ingredients.csv").open(encoding="utf-8")))
    with (SEED_DIR / "demo_products.csv").open(encoding="utf-8") as f:
        demo = {r["ingredient"]: r for r in csv.DictReader(line for line in f if not line.startswith("#"))}
    # Every ingredient (incl. those introduced by unverified drafts) has a labelled demo price, so every recipe can be
    # planned offline; real observed prices override demo ones where available.
    assert demo.keys() == {i["code"] for i in ingredients}
    for i in ingredients:
        assert all(i[lang] for lang in LANGS), i["code"]
    for row in demo.values():
        assert float(row["package_qty"]) > 0
        assert any(row[s].strip() for s in ("biedronka", "lidl", "kaufland")), i["code"]


def test_mobile_bundle_matches_seeds():
    """apps/mobile/assets/catalog must be regenerated (scripts/build_bundle.sh) whenever seeds change."""
    bundle_dir = SEED_DIR.parents[1] / "apps" / "mobile" / "assets" / "catalog"
    catalog = json.loads((bundle_dir / "catalog.json").read_text(encoding="utf-8"))
    prices = json.loads((bundle_dir / "prices.json").read_text(encoding="utf-8"))
    assert {r["code"] for r in catalog["recipes"]} == {r["code"] for r in _recipes()}
    seed_ings = {r["code"] for r in csv.DictReader((SEED_DIR / "ingredients.csv").open(encoding="utf-8"))}
    assert {i["code"] for i in catalog["ingredients"]} == seed_ings
    # built from a clean DB: only demo prices and real crowd observations (never manual/test imports)
    assert prices["offers"] and {o["confidence"] for o in prices["offers"]} <= {"demo", "user_observed"}
