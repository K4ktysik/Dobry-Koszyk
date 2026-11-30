"""Reference data, stores, ingredients, promotions, barcode lookup."""

from datetime import timedelta

from fastapi import APIRouter, Depends, Query, Request
from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session, selectinload

from app.api.deps import current_user, lang_of
from app.core import clock
from app.core.config import get_settings
from app.core.db import get_db
from app.core.errors import AppError, NotFound
from app.core.text import normalize
from app.models import (
    Allergen,
    DataSource,
    Ingredient,
    IngredientAlias,
    KitchenEquipment,
    LoyaltyProgram,
    Product,
    ProductBarcode,
    ProductOffer,
    Promotion,
    RecipeCategory,
    Store,
    User,
    UserLoyaltyProgram,
    UserStore,
)
from app.providers import open_food_facts
from app.services.catalog import alias_name
from app.services.pricing import PromoSpec, ShopperContext, promo_eligibility

router = APIRouter(tags=["catalog"])

DIET_TYPES = [
    "none",
    "vegetarian",
    "vegan",
    "pescetarian",
    "keto",
    "low_carb",
    "high_protein",
    "mediterranean",
    "fasting",
    "home",
    "lactose_free",
    "gluten_free",
    "custom",
]
STRICT = ["vegetarian", "vegan", "pescetarian", "keto", "low_carb", "fasting", "lactose_free", "gluten_free"]
STYLES = [
    "quick",
    "under_15",
    "under_30",
    "under_60",
    "one_pan",
    "minimal_dishes",
    "batch_cooking",
    "family",
    "classic",
    "more_veg",
    "more_fiber",
    "restaurant",
    "takeaway",
    "budget",
]
MEAL_TYPES = ["breakfast", "second_breakfast", "lunch", "afternoon_snack", "dinner", "snack"]
MODES = ["cheapest", "balanced", "variety", "min_time", "pantry", "single_store", "multi_store"]
CATEGORIES = [
    "meat",
    "fish",
    "vegetables",
    "fruit",
    "dairy",
    "dairy_alt",
    "grains",
    "canned",
    "frozen",
    "spices",
    "sauces",
    "bakery",
    "oils",
    "sweets",
    "spreads",
    "nuts",
    "protein_plant",
    "drinks",
]


@router.get("/reference")
def reference(request: Request, db: Session = Depends(get_db)):
    lang = lang_of(request)
    return {
        "allergens": [
            {"code": a.code, "name": a.names.get(lang, a.names["pl"])}
            for a in db.scalars(select(Allergen).order_by(Allergen.id))
        ],
        "equipment": [
            {"code": e.code, "name": e.names.get(lang, e.names["pl"]), "icon": e.icon, "provides": e.provides}
            for e in db.scalars(select(KitchenEquipment).where(KitchenEquipment.kind == "appliance"))
        ],
        "recipe_categories": [
            {"code": c.code, "name": c.names.get(lang, c.names["pl"])} for c in db.scalars(select(RecipeCategory))
        ],
        "diet_types": DIET_TYPES,
        "strict_diet_types": STRICT,
        "cooking_styles": STYLES,
        "meal_types": MEAL_TYPES,
        "optimization_modes": MODES,
        "ingredient_categories": CATEGORIES,
        "units": ["g", "kg", "ml", "l", "pcs"],
        "currency": "PLN",
    }


@router.get("/stores")
def stores(db: Session = Depends(get_db)):
    progs: dict[int, list] = {}
    for lp in db.scalars(select(LoyaltyProgram)):
        progs.setdefault(lp.store_id, []).append({"code": lp.code, "name": lp.name, "has_coupons": lp.has_coupons})
    freshness = dict(
        db.execute(
            select(ProductOffer.store_id, func.max(ProductOffer.fetched_at))
            .where(ProductOffer.is_active.is_(True))
            .group_by(ProductOffer.store_id)
        ).all()
    )
    counts = dict(
        db.execute(
            select(ProductOffer.store_id, func.count())
            .where(ProductOffer.is_active.is_(True))
            .group_by(ProductOffer.store_id)
        ).all()
    )
    return [
        {
            "code": s.code,
            "name": s.name,
            "brand_color": s.brand_color,
            "website": s.website,
            "integration_status": s.integration_status,
            "offers_count": counts.get(s.id, 0),
            "prices_updated_at": freshness[s.id].isoformat() if s.id in freshness else None,
            "loyalty_programs": progs.get(s.id, []),
        }
        for s in db.scalars(select(Store).where(Store.is_active.is_(True)).order_by(Store.priority))
    ]


def ingredient_dict(i: Ingredient, lang: str, allergen_codes: dict[int, str]) -> dict:
    return {
        "id": i.id,
        "code": i.code,
        "name": alias_name(i.aliases, lang),
        "category": i.category,
        "unit": i.base_unit,
        "synonyms": sorted({a.name for a in i.aliases}),
        "nutrition_100g": {
            "kcal": i.kcal_100g,
            "protein_g": i.protein_100g,
            "fat_g": i.fat_100g,
            "carbs_g": i.carbs_100g,
            "fiber_g": i.fiber_100g,
            "verified": i.nutrition_verified,
            "source": i.nutrition_source,
        },
        "allergens": {allergen_codes[link.allergen_id]: link.level for link in i.allergen_links},
        "allergen_info_complete": i.allergen_info_complete,
        "default_storage": i.default_storage,
        "shelf_life_days": i.shelf_life_days,
        "diet_flags": {
            k: getattr(i, k)
            for k in (
                "contains_meat",
                "contains_fish",
                "contains_seafood",
                "contains_dairy",
                "contains_lactose",
                "contains_egg",
                "contains_honey",
            )
        },
    }


@router.get("/ingredients")
def ingredients(
    request: Request,
    q: str | None = Query(default=None, max_length=80),
    category: str | None = None,
    limit: int = Query(default=50, le=200),
    offset: int = Query(default=0, ge=0),
    db: Session = Depends(get_db),
):
    lang = lang_of(request)
    stmt = select(Ingredient).options(selectinload(Ingredient.aliases), selectinload(Ingredient.allergen_links))
    if q:
        nq = normalize(q)
        stmt = stmt.where(
            Ingredient.id.in_(
                select(IngredientAlias.ingredient_id).where(
                    or_(IngredientAlias.normalized.like(f"{nq}%"), IngredientAlias.normalized.like(f"% {nq}%"))
                )
            )
        )
    if category:
        stmt = stmt.where(Ingredient.category == category)
    total = db.scalar(select(func.count()).select_from(stmt.subquery()))
    rows = db.scalars(stmt.order_by(Ingredient.code).limit(limit).offset(offset)).all()
    codes = {a.id: a.code for a in db.scalars(select(Allergen))}
    return {"items": [ingredient_dict(i, lang, codes) for i in rows], "total": total, "limit": limit, "offset": offset}


@router.get("/ingredients/{code}")
def ingredient(code: str, request: Request, db: Session = Depends(get_db)):
    i = db.scalar(select(Ingredient).where(Ingredient.code == code))
    if i is None:
        raise NotFound("Ingredient not found")
    return ingredient_dict(i, lang_of(request), {a.id: a.code for a in db.scalars(select(Allergen))})


@router.get("/promotions")
def promotions(
    request: Request, store: str | None = None, db: Session = Depends(get_db), user: User = Depends(current_user)
):
    """Promotions currently valid in the user's stores, with eligibility (card / coupon) for this user."""
    today = clock.today()
    lang = lang_of(request, user)
    store_ids = [us.store_id for us in db.scalars(select(UserStore).where(UserStore.user_id == user.id))]
    if store:
        s = db.scalar(select(Store).where(Store.code == store))
        store_ids = [s.id] if s else []
    progs = list(db.scalars(select(UserLoyaltyProgram).where(UserLoyaltyProgram.user_id == user.id)))
    ctx = ShopperContext(
        today,
        frozenset(p.loyalty_program_id for p in progs),
        frozenset(p.loyalty_program_id for p in progs if p.activates_coupons),
    )
    stores_by_id = {s.id: s for s in db.scalars(select(Store))}
    program_names = {p.id: p.name for p in db.scalars(select(LoyaltyProgram))}
    rows = db.execute(
        select(Promotion, ProductOffer, Product)
        .join(ProductOffer, Promotion.offer_id == ProductOffer.id)
        .join(Product, Product.id == ProductOffer.product_id)
        .where(
            ProductOffer.is_active.is_(True),
            ProductOffer.store_id.in_(store_ids),
            Promotion.valid_from <= today,
            Promotion.valid_to >= today,
        )
        .order_by(Promotion.valid_to, Promotion.id)
    ).all()
    ings = {i.id: i for i in db.scalars(select(Ingredient).options(selectinload(Ingredient.aliases)))}
    out = []
    for promo, offer, product in rows:
        spec = PromoSpec(
            promo.id,
            promo.kind,
            promo.params,
            promo.valid_from,
            promo.valid_to,
            promo.requires_loyalty_program_id,
            promo.requires_coupon_activation,
            promo.min_qty,
            promo.max_qty,
            tuple(promo.days_of_week) if promo.days_of_week else None,
            promo.region,
            promo.min_basket_grosze,
        )
        reason = promo_eligibility(spec, ctx)
        out.append(
            {
                "id": promo.id,
                "kind": promo.kind,
                "params": promo.params,
                "description": promo.description,
                "valid_from": promo.valid_from,
                "valid_to": promo.valid_to,
                "days_of_week": promo.days_of_week,
                "max_qty": promo.max_qty,
                "min_qty": promo.min_qty,
                "loyalty_program": program_names.get(promo.requires_loyalty_program_id),
                "requires_coupon_activation": promo.requires_coupon_activation,
                "eligible": reason is None,
                "ineligible_reason": reason,
                "confidence": promo.confidence,
                "product": {
                    "name": product.name,
                    "brand": product.brand,
                    "package_quantity": product.package_quantity,
                    "unit": product.package_unit,
                    "ingredient": alias_name(ings[product.ingredient_id].aliases, lang)
                    if product.ingredient_id
                    else None,
                },
                "store": {"code": stores_by_id[offer.store_id].code, "name": stores_by_id[offer.store_id].name},
                "regular_price_grosze": offer.regular_price_grosze,
                "fetched_at": offer.fetched_at,
            }
        )
    return {"items": out, "as_of": today}


@router.get("/barcode/{code}")
def barcode(code: str, db: Session = Depends(get_db), user: User = Depends(current_user)):
    """Local catalog first, then Open Food Facts. A barcode never implies a current price."""
    if not code.isdigit() or len(code) not in (8, 12, 13, 14):
        raise AppError("Unsupported barcode format (EAN-8, UPC-A, EAN-13, GTIN-14)", code="invalid_barcode")
    bc = db.scalar(select(ProductBarcode).where(ProductBarcode.code == code))
    if bc:
        p = db.get(Product, bc.product_id)
        ing = db.get(Ingredient, p.ingredient_id) if p.ingredient_id else None
        return {
            "found": True,
            "source": "local",
            "product": {
                "name": p.name,
                "brand": p.brand,
                "package_quantity": p.package_quantity,
                "unit": p.package_unit,
                "ingredient_code": ing.code if ing else None,
                "allergens": p.allergens,
            },
            "price": None,
            "price_note": "barcode_is_not_a_price_source",
        }
    try:
        off = open_food_facts.lookup(code)
    except Exception as e:  # noqa: BLE001 - external source failure is reported, not hidden
        return {
            "found": False,
            "source": "open_food_facts",
            "error": f"lookup_failed: {type(e).__name__}",
            "manual_entry": True,
        }
    if not off:
        return {"found": False, "manual_entry": True}
    return {
        "found": True,
        "source": "open_food_facts",
        "product": off,
        "price": None,
        "price_note": "barcode_is_not_a_price_source",
    }


@router.get("/catalog/bundle")
def catalog_bundle(db: Session = Depends(get_db)):
    """Public, anonymous: reference data + ingredients + recipes for the offline app."""
    from app.services.bundle import build_catalog

    return build_catalog(db)


@router.get("/catalog/prices")
def catalog_prices(db: Session = Depends(get_db)):
    """Public, anonymous: current offers/promotions snapshot (prices are approximate; demo data is flagged)."""
    from app.services.bundle import build_prices

    return build_prices(db)


@router.get("/data-freshness")
def data_freshness(db: Session = Depends(get_db)):
    s = get_settings()
    now = clock.now()
    out = []
    for ds in db.scalars(select(DataSource)):
        stale = ds.last_success_at is None or now - ds.last_success_at > timedelta(hours=s.price_stale_after_hours)
        out.append(
            {
                "code": ds.code,
                "name": ds.name,
                "kind": ds.kind,
                "is_demo": ds.is_demo,
                "status": ds.status,
                "last_success_at": ds.last_success_at,
                "stale": stale,
                "last_error": ds.last_error,
            }
        )
    return out
