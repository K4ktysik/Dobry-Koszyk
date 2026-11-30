"""Catalog bundle for the offline-first mobile app.

`catalog` = reference data + ingredients + recipes (rarely changes, shipped inside the app).
`prices`  = active offers + promotions snapshot (refreshed online when the user asks).
Quantities are integer milli-units (base unit × 1000) so the app can do exact integer math; money is grosze.
"""

from datetime import UTC, datetime
from decimal import Decimal

from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

from app.models import (
    Allergen,
    Ingredient,
    KitchenEquipment,
    LoyaltyProgram,
    Product,
    ProductOffer,
    Recipe,
    RecipeCategory,
    RecipeCategoryLink,
    Store,
)
from app.services.imports import AUTO_MATCH_MIN_CONFIDENCE

FORMAT_VERSION = 1


def milli(d: Decimal | None) -> int | None:
    return None if d is None else int((Decimal(d) * 1000).to_integral_value())


def _num(d: Decimal | None) -> float | None:  # nutrition per 100 g: display/approximation only
    return None if d is None else float(d)


def build_catalog(db: Session) -> dict:
    allergen_codes = {a.id: a.code for a in db.scalars(select(Allergen))}
    stores = {s.id: s for s in db.scalars(select(Store).order_by(Store.priority))}
    cats = {c.id: c.code for c in db.scalars(select(RecipeCategory))}
    links: dict[int, list[str]] = {}
    for link in db.scalars(select(RecipeCategoryLink)):
        links.setdefault(link.recipe_id, []).append(cats[link.category_id])
    ingredients = []
    for i in db.scalars(
        select(Ingredient)
        .options(selectinload(Ingredient.aliases), selectinload(Ingredient.allergen_links))
        .order_by(Ingredient.id)
    ):
        names = {a.lang: a.name for a in i.aliases if a.is_primary}
        ingredients.append(
            {
                "id": i.id,
                "code": i.code,
                "category": i.category,
                "unit": i.base_unit,
                "g_per_unit_milli": milli(i.grams_per_unit),
                "kcal": _num(i.kcal_100g),
                "protein": _num(i.protein_100g),
                "fat": _num(i.fat_100g),
                "carbs": _num(i.carbs_100g),
                "fiber": _num(i.fiber_100g),
                "nutrition_verified": i.nutrition_verified,
                "flags": [
                    f
                    for f in (
                        "contains_meat",
                        "contains_fish",
                        "contains_seafood",
                        "contains_dairy",
                        "contains_lactose",
                        "contains_egg",
                        "contains_honey",
                        "is_spicy",
                    )
                    if getattr(i, f)
                ],
                "allergen_info_complete": i.allergen_info_complete,
                "allergens": {allergen_codes[link.allergen_id]: link.level for link in i.allergen_links},
                "names": names,
                "aliases": sorted({a.name for a in i.aliases}),
                "normalized": sorted({a.normalized for a in i.aliases}),
                "shelf_life_days": i.shelf_life_days,
                "storage": i.default_storage,
            }
        )
    recipes = []
    q = (
        select(Recipe)
        .where(Recipe.is_published.is_(True))
        .options(
            selectinload(Recipe.translations),
            selectinload(Recipe.ingredients),
            selectinload(Recipe.steps),
            selectinload(Recipe.equipment),
        )
        .order_by(Recipe.id)
    )
    for r in db.scalars(q):
        tr = {t.lang: t for t in r.translations}
        recipes.append(
            {
                "id": r.id,
                "code": r.code,
                "servings": r.servings,
                "difficulty": r.difficulty,
                "prep": r.prep_minutes,
                "cook": r.cook_minutes,
                "meal_types": r.meal_types,
                "cuisine": r.cuisine,
                "tags": r.tags,
                "fridge_days": r.fridge_days,
                "freezable": r.freezable,
                "categories": sorted(links.get(r.id, [])),
                "source": r.source,
                "verified": r.is_verified,
                "title": {k: v.title for k, v in tr.items()},
                "description": {k: v.description for k, v in tr.items()},
                "storage": {k: v.storage_notes for k, v in tr.items()},
                "ingredients": [[ri.ingredient_id, milli(ri.quantity), ri.is_optional] for ri in r.ingredients],
                "steps": [{"text": s.text, "timer": s.timer_seconds} for s in r.steps],
                "equipment": [
                    {"code": e.equipment_code, "alternative": e.alternative_code, "note": e.alternative_note}
                    for e in r.equipment
                ],
            }
        )
    return {
        "format": FORMAT_VERSION,
        "generated_at": datetime.now(UTC).isoformat(),
        "allergens": [{"code": a.code, "names": a.names} for a in db.scalars(select(Allergen).order_by(Allergen.id))],
        "equipment": [
            {"code": e.code, "kind": e.kind, "names": e.names, "provides": e.provides, "icon": e.icon}
            for e in db.scalars(select(KitchenEquipment))
        ],
        "recipe_categories": [{"code": c.code, "names": c.names} for c in db.scalars(select(RecipeCategory))],
        "stores": [
            {"id": s.id, "code": s.code, "name": s.name, "brand_color": s.brand_color, "website": s.website}
            for s in stores.values()
            if s.is_active
        ],
        "loyalty_programs": [
            {
                "id": p.id,
                "code": p.code,
                "store_code": stores[p.store_id].code,
                "name": p.name,
                "has_coupons": p.has_coupons,
            }
            for p in db.scalars(select(LoyaltyProgram))
        ],
        "ingredients": ingredients,
        "recipes": recipes,
    }


def build_prices(db: Session) -> dict:
    stores = {s.id: s for s in db.scalars(select(Store))}
    q = (
        select(ProductOffer)
        .join(Product, Product.id == ProductOffer.product_id)
        .options(selectinload(ProductOffer.promotions), selectinload(ProductOffer.product))
        .where(
            ProductOffer.is_active.is_(True),
            Product.ingredient_id.isnot(None),
            (Product.match_status == "confirmed")
            | ((Product.match_status == "auto") & (Product.match_confidence >= AUTO_MATCH_MIN_CONFIDENCE)),
        )
        .order_by(ProductOffer.id)
    )
    offers = []
    newest = None
    for o in db.scalars(q):
        newest = o.fetched_at if newest is None or o.fetched_at > newest else newest
        offers.append(
            {
                "id": o.id,
                "store_id": o.store_id,
                "ingredient_id": o.product.ingredient_id,
                "product_name": o.product.name,
                "brand": o.product.brand,
                "unit": o.product.package_unit,
                "package_milli": milli(o.product.package_quantity),
                "price": o.regular_price_grosze,
                "confidence": o.confidence,
                "fetched_at": o.fetched_at.isoformat(),
                "valid_from": o.valid_from.isoformat() if o.valid_from else None,
                "valid_to": o.valid_to.isoformat() if o.valid_to else None,
                "region": o.region,
                "promotions": [
                    {
                        "id": p.id,
                        "kind": p.kind,
                        "params": p.params,
                        "valid_from": p.valid_from.isoformat(),
                        "valid_to": p.valid_to.isoformat(),
                        "loyalty_program_id": p.requires_loyalty_program_id,
                        "coupon": p.requires_coupon_activation,
                        "min_qty": p.min_qty,
                        "max_qty": p.max_qty,
                        "days": p.days_of_week,
                        "region": p.region,
                        "min_basket": p.min_basket_grosze,
                        "description": p.description,
                        "confidence": p.confidence,
                    }
                    for p in o.promotions
                ],
            }
        )
    status = {s.code: s.integration_status for s in stores.values()}
    return {
        "format": FORMAT_VERSION,
        "as_of": newest.isoformat() if newest else None,
        "store_status": status,
        "offers": offers,
    }


if __name__ == "__main__":  # python -m app.services.bundle <out_dir>
    import json
    import sys
    from pathlib import Path

    from app.core.db import SessionLocal

    out = Path(sys.argv[1] if len(sys.argv) > 1 else ".")
    out.mkdir(parents=True, exist_ok=True)
    with SessionLocal() as db:
        (out / "catalog.json").write_text(json.dumps(build_catalog(db), ensure_ascii=False, separators=(",", ":")))
        (out / "prices.json").write_text(json.dumps(build_prices(db), ensure_ascii=False, separators=(",", ":")))
    print("bundle written to", out)
