"""Load catalog rows into immutable domain objects (cached per request)."""

from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

from app.models import Allergen, Ingredient, Recipe, RecipeCategory, RecipeCategoryLink
from app.services.domain import EquipmentNeed, IngredientData, RecipeData, RecipeIngredientData


def _pick(translations, lang: str, attr: str = "title"):
    by = {t.lang: t for t in translations}
    t = by.get(lang) or by.get("pl") or (translations[0] if translations else None)
    return getattr(t, attr) if t else None


def alias_name(aliases, lang: str) -> str:
    prim = [a for a in aliases if a.is_primary]
    for a in prim:
        if a.lang == lang:
            return a.name
    for a in prim:
        if a.lang == "pl":
            return a.name
    return aliases[0].name if aliases else "?"


def load_ingredients(db: Session, lang: str = "pl") -> dict[int, IngredientData]:
    allergen_codes = {a.id: a.code for a in db.scalars(select(Allergen))}
    out = {}
    for i in db.scalars(
        select(Ingredient).options(selectinload(Ingredient.aliases), selectinload(Ingredient.allergen_links))
    ):
        out[i.id] = IngredientData(
            id=i.id,
            code=i.code,
            name=alias_name(i.aliases, lang),
            category=i.category,
            base_unit=i.base_unit,
            grams_per_unit=i.grams_per_unit,
            kcal_100g=i.kcal_100g,
            protein_100g=i.protein_100g,
            fat_100g=i.fat_100g,
            carbs_100g=i.carbs_100g,
            fiber_100g=i.fiber_100g,
            contains_meat=i.contains_meat,
            contains_fish=i.contains_fish,
            contains_seafood=i.contains_seafood,
            contains_dairy=i.contains_dairy,
            contains_lactose=i.contains_lactose,
            contains_egg=i.contains_egg,
            contains_honey=i.contains_honey,
            is_spicy=i.is_spicy,
            allergen_info_complete=i.allergen_info_complete,
            allergens={allergen_codes[link.allergen_id]: link.level for link in i.allergen_links},
            aliases=tuple(a.normalized for a in i.aliases),
            shelf_life_days=i.shelf_life_days,
            default_storage=i.default_storage,
        )
    return out


def recipe_to_data(r: Recipe, lang: str, categories: tuple[str, ...] = ()) -> RecipeData:
    return RecipeData(
        id=r.id,
        code=r.code,
        title=_pick(r.translations, lang) or r.code,
        servings=r.servings,
        prep_minutes=r.prep_minutes,
        cook_minutes=r.cook_minutes,
        meal_types=tuple(r.meal_types),
        tags=tuple(r.tags or ()),
        ingredients=tuple(RecipeIngredientData(ri.ingredient_id, ri.quantity, ri.is_optional) for ri in r.ingredients),
        equipment=tuple(EquipmentNeed(e.equipment_code, e.alternative_code) for e in r.equipment),
        fridge_days=r.fridge_days,
        freezable=r.freezable,
        categories=categories,
    )


def load_recipes(db: Session, lang: str = "pl", only_published: bool = True) -> dict[int, RecipeData]:
    cats = {c.id: c.code for c in db.scalars(select(RecipeCategory))}
    links: dict[int, list[str]] = {}
    for link in db.scalars(select(RecipeCategoryLink)):
        links.setdefault(link.recipe_id, []).append(cats[link.category_id])
    q = select(Recipe).options(
        selectinload(Recipe.translations), selectinload(Recipe.ingredients), selectinload(Recipe.equipment)
    )
    if only_published:
        q = q.where(Recipe.is_published.is_(True))
    return {r.id: recipe_to_data(r, lang, tuple(links.get(r.id, ()))) for r in db.scalars(q)}
