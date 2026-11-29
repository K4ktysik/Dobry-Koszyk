"""Nutrition computed from ingredient quantities (never stored per recipe, so it can't drift).

Values are approximate: ingredient data are generic reference values (see Ingredient.nutrition_source).
"""

from decimal import Decimal

from app.services.domain import IngredientData, Nutrition, RecipeData

ZERO = Decimal(0)


def ingredient_grams(ing: IngredientData, quantity: Decimal) -> Decimal | None:
    if ing.base_unit == "g":
        return quantity
    if ing.grams_per_unit is None:
        return None
    return quantity * ing.grams_per_unit


def recipe_nutrition_per_serving(
    recipe: RecipeData, ingredients: dict[int, IngredientData], include_optional: bool = False
) -> Nutrition:
    total = {"kcal": ZERO, "protein": ZERO, "fat": ZERO, "carbs": ZERO, "fiber": ZERO}
    complete = True
    for ri in recipe.ingredients:
        if ri.optional and not include_optional:
            continue
        ing = ingredients[ri.ingredient_id]
        grams = ingredient_grams(ing, ri.quantity)
        if grams is None or ing.kcal_100g is None:
            complete = False
            continue
        f = grams / 100
        total["kcal"] += (ing.kcal_100g or ZERO) * f
        total["protein"] += (ing.protein_100g or ZERO) * f
        total["fat"] += (ing.fat_100g or ZERO) * f
        total["carbs"] += (ing.carbs_100g or ZERO) * f
        total["fiber"] += (ing.fiber_100g or ZERO) * f
    s = Decimal(recipe.servings)
    return Nutrition(
        total["kcal"] / s, total["protein"] / s, total["fat"] / s, total["carbs"] / s, total["fiber"] / s, complete
    )


ACTIVITY = {
    "sedentary": Decimal("1.2"),
    "light": Decimal("1.375"),
    "moderate": Decimal("1.55"),
    "active": Decimal("1.725"),
}
GOAL_ADJ = {"maintain": 0, "lose": -400, "gain": 300}


def estimate_adult_energy(
    sex: str, age: int, weight_kg: Decimal, height_cm: Decimal, activity: str, goal: str = "maintain"
) -> dict:
    """Mifflin–St Jeor estimate for ADULTS ONLY (18+). Transparent, approximate, not medical advice."""
    if age < 18:
        raise ValueError("Automatic energy estimation is only offered for adults (18+).")
    base = Decimal(10) * weight_kg + Decimal("6.25") * height_cm - Decimal(5) * age + (5 if sex == "male" else -161)
    tdee = base * ACTIVITY[activity]
    kcal = int(tdee) + GOAL_ADJ[goal]
    protein = int(weight_kg * (Decimal("1.6") if goal == "gain" else Decimal("1.2")))
    fat = int(kcal * Decimal("0.30") / 9)
    carbs = max(0, int((kcal - protein * 4 - fat * 9) / 4))
    return {
        "kcal": kcal,
        "protein_g": protein,
        "fat_g": fat,
        "carbs_g": carbs,
        "fiber_g": 25,
        "formula": "Mifflin-St Jeor × activity factor",
        "bmr": int(base),
        "tdee": int(tdee),
        "goal_adjustment_kcal": GOAL_ADJ[goal],
        "disclaimer": "Approximate estimate, not medical advice. Consult a dietitian for medical diets.",
    }
