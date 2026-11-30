/// Port of backend recipe_filter.py: hard constraints with reasons.
library;

import 'catalog.dart';
import 'nutrition.dart';

const strictDiets = <String, List<String>>{
  'vegetarian': ['contains_meat', 'contains_fish', 'contains_seafood'],
  'vegan': ['contains_meat', 'contains_fish', 'contains_seafood', 'contains_dairy', 'contains_egg', 'contains_honey'],
  'pescetarian': ['contains_meat'],
  'fasting': ['contains_meat'],
  'lactose_free': ['contains_lactose'],
};
const carbLimitPerServing = {'keto': 15.0, 'low_carb': 35.0};

class Constraints {
  const Constraints({
    this.allergens = const {},
    this.keywords = const [],
    this.excluded = const {},
    this.avoidSpicy = false,
    this.diet = 'none',
    this.capabilities = const {},
    this.maxMinutes,
  });
  final Map<String, bool> allergens; // code -> avoid traces
  final List<String> keywords; // normalized custom allergens + free-text dislikes
  final Set<int> excluded;
  final bool avoidSpicy;
  final String diet;
  final Set<String> capabilities;
  final int? maxMinutes;
}

class FilterResult {
  FilterResult(this.recipe);
  final Recipe recipe;
  final reasons = <String>[];
  final dropped = <int>{};
  final warnings = <String>[];
  final alternatives = <String, String>{};
  bool get eligible => reasons.isEmpty;
  Iterable<RecipeIngredient> get required =>
      recipe.ingredients.where((ri) => !ri.optional && !dropped.contains(ri.ingredientId));
}

List<String> ingredientViolations(Ingredient ing, Constraints c) {
  final v = <String>[];
  if (c.excluded.contains(ing.id)) v.add('excluded:${ing.code}');
  for (final f in strictDiets[c.diet] ?? const <String>[]) {
    if (ing.flags.contains(f)) v.add('diet:${c.diet}:${ing.code}');
  }
  if (c.diet == 'gluten_free' && ing.allergens.containsKey('gluten')) v.add('diet:gluten_free:${ing.code}');
  if (c.allergens.isNotEmpty) {
    if (!ing.allergenInfoComplete) v.add('allergen_unknown:${ing.code}');
    c.allergens.forEach((code, avoidTraces) {
      final level = ing.allergens[code];
      if (level == 'contains' || (level == 'may_contain' && avoidTraces)) v.add('allergen:$code:${ing.code}');
    });
  }
  for (final kw in c.keywords) {
    if (ing.normalized.any((a) => a.contains(kw))) v.add('custom_allergen:$kw:${ing.code}');
  }
  if (c.avoidSpicy && ing.flags.contains('is_spicy')) v.add('spicy:${ing.code}');
  return v;
}

FilterResult filterRecipe(Recipe r, Catalog cat, Constraints c) {
  final res = FilterResult(r);
  for (final ri in r.ingredients) {
    final ing = cat.ingredients[ri.ingredientId]!;
    final v = ingredientViolations(ing, c);
    if (v.isNotEmpty) {
      ri.optional ? res.dropped.add(ri.ingredientId) : res.reasons.addAll(v);
    } else {
      c.allergens.forEach((code, avoid) {
        if (ing.allergens[code] == 'may_contain' && !avoid) res.warnings.add('may_contain:$code:${ing.code}');
      });
    }
  }
  for (final e in r.equipment) {
    if (c.capabilities.contains(e.code)) continue;
    if (e.alternative != null && c.capabilities.contains(e.alternative)) {
      res.alternatives[e.code] = e.alternative!;
    } else {
      res.reasons.add('equipment:${e.code}');
    }
  }
  if (c.maxMinutes != null && r.totalMinutes > c.maxMinutes!) res.reasons.add('time:${r.totalMinutes}>${c.maxMinutes}');
  final limit = carbLimitPerServing[c.diet];
  if (limit != null && nutritionPerServing(r, cat).carbs > limit) res.reasons.add('diet:${c.diet}:carbs');
  return res;
}
