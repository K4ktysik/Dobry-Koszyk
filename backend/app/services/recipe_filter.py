"""Hard-constraint recipe filtering with explanations.

Allergens are an absolute constraint: an ingredient with unknown allergen information is treated as
unsafe for anyone with an allergy. Optional ingredients that violate a constraint are dropped from the
recipe (and listed), non-optional ones exclude the recipe.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from decimal import Decimal

from app.services.domain import IngredientData, RecipeData
from app.services.nutrition import recipe_nutrition_per_serving

STRICT_DIETS = {
    "none": (),
    "home": (),
    "custom": (),
    "high_protein": (),
    "mediterranean": (),
    "vegetarian": ("contains_meat", "contains_fish", "contains_seafood"),
    "vegan": ("contains_meat", "contains_fish", "contains_seafood", "contains_dairy", "contains_egg", "contains_honey"),
    "pescetarian": ("contains_meat",),
    "fasting": ("contains_meat",),
    "lactose_free": ("contains_lactose",),
    "gluten_free": (),  # handled through the gluten allergen (incl. traces)
    "keto": (),
    "low_carb": (),
}
CARB_LIMIT_PER_SERVING = {"keto": Decimal(15), "low_carb": Decimal(35)}


@dataclass(frozen=True)
class Constraints:
    allergens: dict[str, bool] = field(default_factory=dict)  # allergen code -> avoid traces too
    custom_allergen_keywords: tuple[str, ...] = ()  # normalized
    excluded_ingredient_ids: frozenset[int] = frozenset()
    avoid_spicy: bool = False
    diet_type: str = "none"
    capabilities: frozenset[str] = frozenset()  # owned appliances + provided capabilities
    max_total_minutes: int | None = None


@dataclass
class FilterResult:
    recipe: RecipeData
    eligible: bool
    reasons: list[str] = field(default_factory=list)
    dropped_optional: list[int] = field(default_factory=list)
    warnings: list[str] = field(default_factory=list)  # e.g. "may contain traces" when user allows traces
    used_alternatives: dict[str, str] = field(default_factory=dict)  # required -> alternative appliance

    @property
    def effective_ingredients(self):
        return tuple(ri for ri in self.recipe.ingredients if ri.ingredient_id not in self.dropped_optional)


def ingredient_violations(ing: IngredientData, c: Constraints) -> list[str]:
    v: list[str] = []
    if ing.id in c.excluded_ingredient_ids:
        v.append(f"excluded:{ing.code}")
    for flag in STRICT_DIETS.get(c.diet_type, ()):
        if getattr(ing, flag):
            v.append(f"diet:{c.diet_type}:{ing.code}")
    if c.diet_type == "gluten_free" and "gluten" in ing.allergens:
        v.append(f"diet:gluten_free:{ing.code}")
    if c.allergens:
        if not ing.allergen_info_complete:
            v.append(f"allergen_unknown:{ing.code}")
        for code, avoid_traces in c.allergens.items():
            level = ing.allergens.get(code)
            if level == "contains" or (level == "may_contain" and avoid_traces):
                v.append(f"allergen:{code}:{ing.code}")
    for kw in c.custom_allergen_keywords:
        if any(kw in alias for alias in ing.aliases):
            v.append(f"custom_allergen:{kw}:{ing.code}")
    if c.avoid_spicy and ing.is_spicy:
        v.append(f"spicy:{ing.code}")
    return v


def filter_recipe(recipe: RecipeData, ingredients: dict[int, IngredientData], c: Constraints) -> FilterResult:
    res = FilterResult(recipe, True)
    for ri in recipe.ingredients:
        ing = ingredients[ri.ingredient_id]
        v = ingredient_violations(ing, c)
        if v:
            if ri.optional:
                res.dropped_optional.append(ri.ingredient_id)
            else:
                res.reasons.extend(v)
        elif c.allergens:
            for code, avoid_traces in c.allergens.items():
                if ing.allergens.get(code) == "may_contain" and not avoid_traces:
                    res.warnings.append(f"may_contain:{code}:{ing.code}")
    for need in recipe.equipment:
        if need.code in c.capabilities:
            continue
        if need.alternative and need.alternative in c.capabilities:
            res.used_alternatives[need.code] = need.alternative
        else:
            res.reasons.append(f"equipment:{need.code}")
    if c.max_total_minutes is not None and recipe.total_minutes > c.max_total_minutes:
        res.reasons.append(f"time:{recipe.total_minutes}>{c.max_total_minutes}")
    if c.diet_type in CARB_LIMIT_PER_SERVING:
        n = recipe_nutrition_per_serving(recipe, ingredients)
        if n.carbs > CARB_LIMIT_PER_SERVING[c.diet_type]:
            res.reasons.append(f"diet:{c.diet_type}:carbs")
    res.eligible = not res.reasons
    return res
