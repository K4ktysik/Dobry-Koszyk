"""Idempotent loader for reference catalog seeds in data/seeds/ (stores, allergens, ingredients, recipes).

Run: python -m app.seeds.loader  (also called by scripts/bootstrap and docker entrypoint)
"""

import csv
import json
from decimal import Decimal
from pathlib import Path

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.text import normalize
from app.models import (
    Allergen,
    Ingredient,
    IngredientAlias,
    IngredientAllergen,
    KitchenEquipment,
    LoyaltyProgram,
    Recipe,
    RecipeCategory,
    RecipeCategoryLink,
    RecipeEquipment,
    RecipeIngredient,
    RecipeStep,
    RecipeTranslation,
    Store,
)

SEED_DIR = Path(__file__).resolve().parents[3] / "data" / "seeds"
FLAG_MAP = {
    "m": "contains_meat",
    "f": "contains_fish",
    "s": "contains_seafood",
    "d": "contains_dairy",
    "l": "contains_lactose",
    "e": "contains_egg",
    "h": "contains_honey",
    "x": "is_spicy",
}
LANGS = ("pl", "en", "ru")


def _upsert(db: Session, model, key: str, value, **fields):
    obj = db.scalar(select(model).where(getattr(model, key) == value))
    if obj is None:
        obj = model(**{key: value}, **fields)
        db.add(obj)
    else:
        for k, v in fields.items():
            setattr(obj, k, v)
    return obj


def load_reference(db: Session, seed_dir: Path = SEED_DIR) -> None:
    ref = json.loads((seed_dir / "reference.json").read_text(encoding="utf-8"))
    for s in ref["stores"]:
        _upsert(
            db,
            Store,
            "code",
            s["code"],
            name=s["name"],
            website=s.get("website"),
            brand_color=s.get("brand_color"),
            priority=s.get("priority", 100),
        )
    db.flush()
    stores = {s.code: s for s in db.scalars(select(Store))}
    for lp in ref["loyalty_programs"]:
        _upsert(
            db,
            LoyaltyProgram,
            "code",
            lp["code"],
            name=lp["name"],
            store_id=stores[lp["store"]].id,
            has_coupons=lp.get("has_coupons", True),
        )
    for e in ref["equipment"]:
        _upsert(
            db,
            KitchenEquipment,
            "code",
            e["code"],
            kind=e.get("kind", "appliance"),
            names=e["names"],
            provides=e.get("provides", []),
            icon=e.get("icon"),
        )
    for a in ref["allergens"]:
        _upsert(db, Allergen, "code", a["code"], names=a["names"], is_eu14=True)
    for c in ref["recipe_categories"]:
        _upsert(db, RecipeCategory, "code", c["code"], names=c["names"])
    db.flush()


def _dec(v: str) -> Decimal | None:
    return Decimal(v) if v not in ("", None) else None


def load_ingredients(db: Session, seed_dir: Path = SEED_DIR) -> None:
    allergens = {a.code: a for a in db.scalars(select(Allergen))}
    with (seed_dir / "ingredients.csv").open(encoding="utf-8") as f:
        for row in csv.DictReader(f):
            flags = {v: (k in row["flags"]) for k, v in FLAG_MAP.items()}
            ing = _upsert(
                db,
                Ingredient,
                "code",
                row["code"],
                category=row["category"],
                base_unit=row["unit"],
                grams_per_unit=_dec(row["g_per_unit"]) or (Decimal(1) if row["unit"] == "g" else None),
                kcal_100g=_dec(row["kcal"]),
                protein_100g=_dec(row["protein"]),
                fat_100g=_dec(row["fat"]),
                carbs_100g=_dec(row["carbs"]),
                fiber_100g=_dec(row["fiber"]),
                nutrition_source="Approximate reference values (generic food tables); not lab-verified",
                nutrition_verified=False,
                allergen_info_complete=True,
                default_storage=row["storage"],
                shelf_life_days=int(row["shelf_days"]) if row["shelf_days"] else None,
                **flags,
            )
            db.flush()
            # aliases
            wanted = {(lang, row[lang], True) for lang in LANGS}
            for a in filter(None, (row.get("aliases") or "").split(";")):
                lang, name = a.split(":", 1)
                wanted.add((lang, name, False))
            existing = {(a.lang, a.name) for a in ing.aliases}
            for lang, name, primary in wanted:
                if (lang, name) not in existing:
                    ing.aliases.append(
                        IngredientAlias(lang=lang, name=name, normalized=normalize(name), is_primary=primary)
                    )
            # allergens
            ing.allergen_links.clear()
            db.flush()
            for a in filter(None, row["allergens"].split(";")):
                level = "may_contain" if a.startswith("~") else "contains"
                ing.allergen_links.append(IngredientAllergen(allergen_id=allergens[a.lstrip("~")].id, level=level))
    db.flush()


def load_recipes(db: Session, seed_dir: Path = SEED_DIR) -> None:
    data = []
    for path in sorted(seed_dir.glob("recipes*.json")):  # recipes.json, recipes_extra.json, ...
        data.extend(json.loads(path.read_text(encoding="utf-8")))
    ingredients = {i.code: i for i in db.scalars(select(Ingredient))}
    cats = {c.code: c for c in db.scalars(select(RecipeCategory))}
    for r in data:
        rec = db.scalar(select(Recipe).where(Recipe.code == r["code"]))
        if rec is None:
            rec = Recipe(code=r["code"])
            db.add(rec)
        rec.servings = r["servings"]
        rec.difficulty = r["difficulty"]
        rec.prep_minutes = r["prep"]
        rec.cook_minutes = r["cook"]
        rec.meal_types = r["meal_types"]
        rec.cuisine = r.get("cuisine")
        rec.tags = r.get("tags", [])
        rec.fridge_days = r.get("fridge_days")
        rec.freezable = r.get("freezable", False)
        rec.source = "own"
        rec.is_verified = True  # own content reviewed by the team; nutrition is computed (approximate)
        rec.image_url = f"/static/recipes/{r['code']}.jpg"
        rec.translations.clear()
        rec.ingredients.clear()
        rec.steps.clear()
        rec.equipment.clear()
        db.flush()
        for lang in LANGS:
            rec.translations.append(
                RecipeTranslation(
                    lang=lang, title=r["title"][lang], description=r["desc"][lang], storage_notes=r["storage"][lang]
                )
            )
        for pos, ing in enumerate(r["ingredients"]):
            rec.ingredients.append(
                RecipeIngredient(
                    ingredient_id=ingredients[ing[0]].id,
                    position=pos,
                    quantity=Decimal(str(ing[1])),
                    is_optional=len(ing) > 2 and bool(ing[2]),
                )
            )
        for pos, st in enumerate(r["steps"]):
            rec.steps.append(
                RecipeStep(
                    position=pos,
                    text=dict(zip(LANGS, st[:3], strict=True)),
                    timer_seconds=st[3] if len(st) > 3 else None,
                )
            )
        alts = r.get("alternatives", {})
        for eq in r.get("equipment", []):
            alt = alts.get(eq)
            rec.equipment.append(
                RecipeEquipment(
                    equipment_code=eq,
                    alternative_code=alt[0] if alt else None,
                    alternative_note=alt[1] if alt else None,
                )
            )
        db.flush()
        existing_links = {
            link.category_id
            for link in db.scalars(select(RecipeCategoryLink).where(RecipeCategoryLink.recipe_id == rec.id))
        }
        for c in r.get("categories", []):
            if cats[c].id not in existing_links:
                db.add(RecipeCategoryLink(recipe_id=rec.id, category_id=cats[c].id))
    db.flush()


def load_all(db: Session, seed_dir: Path = SEED_DIR, demo: bool = True) -> None:
    load_reference(db, seed_dir)
    load_ingredients(db, seed_dir)
    load_recipes(db, seed_dir)
    if demo:
        from app.providers.demo import DemoProvider
        from app.services.imports import run_provider_import

        run_provider_import(db, DemoProvider(seed_dir))
    db.commit()


if __name__ == "__main__":
    from app.core.config import get_settings
    from app.core.db import SessionLocal

    with SessionLocal() as session:
        load_all(session, demo=get_settings().seed_demo_data)
    print("Seed data loaded.")
