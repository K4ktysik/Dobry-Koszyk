"""In-memory, DB-independent views of catalog data used by the filter and the optimizer."""

from __future__ import annotations

from dataclasses import dataclass, field
from decimal import Decimal


@dataclass(frozen=True)
class IngredientData:
    id: int
    code: str
    name: str
    category: str
    base_unit: str
    grams_per_unit: Decimal | None
    kcal_100g: Decimal | None
    protein_100g: Decimal | None
    fat_100g: Decimal | None
    carbs_100g: Decimal | None
    fiber_100g: Decimal | None
    contains_meat: bool = False
    contains_fish: bool = False
    contains_seafood: bool = False
    contains_dairy: bool = False
    contains_lactose: bool = False
    contains_egg: bool = False
    contains_honey: bool = False
    is_spicy: bool = False
    allergen_info_complete: bool = False
    allergens: dict[str, str] = field(default_factory=dict)  # code -> contains | may_contain
    aliases: tuple[str, ...] = ()  # normalized names in all languages
    shelf_life_days: int | None = None
    default_storage: str = "cupboard"


@dataclass(frozen=True)
class RecipeIngredientData:
    ingredient_id: int
    quantity: Decimal  # for recipe.servings, in base unit
    optional: bool = False


@dataclass(frozen=True)
class EquipmentNeed:
    code: str
    alternative: str | None = None


@dataclass(frozen=True)
class RecipeData:
    id: int
    code: str
    title: str
    servings: int
    prep_minutes: int
    cook_minutes: int
    meal_types: tuple[str, ...]
    tags: tuple[str, ...]
    ingredients: tuple[RecipeIngredientData, ...]
    equipment: tuple[EquipmentNeed, ...] = ()
    fridge_days: int | None = None
    freezable: bool = False
    categories: tuple[str, ...] = ()

    @property
    def total_minutes(self) -> int:
        return self.prep_minutes + self.cook_minutes


@dataclass(frozen=True)
class Nutrition:
    kcal: Decimal
    protein: Decimal
    fat: Decimal
    carbs: Decimal
    fiber: Decimal
    complete: bool  # False if any ingredient lacks nutrition data

    def scaled(self, factor: Decimal) -> Nutrition:
        return Nutrition(
            self.kcal * factor,
            self.protein * factor,
            self.fat * factor,
            self.carbs * factor,
            self.fiber * factor,
            self.complete,
        )

    def as_dict(self, ndigits: int = 1) -> dict:
        r = lambda d: float(round(d, ndigits))  # noqa: E731 - display only, never used for money
        return {
            "kcal": r(self.kcal),
            "protein_g": r(self.protein),
            "fat_g": r(self.fat),
            "carbs_g": r(self.carbs),
            "fiber_g": r(self.fiber),
            "complete": self.complete,
            "approximate": True,
        }
