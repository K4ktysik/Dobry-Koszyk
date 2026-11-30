import 'catalog.dart';

class Nutrition {
  const Nutrition(this.kcal, this.protein, this.fat, this.carbs, this.fiber, this.complete);
  final double kcal, protein, fat, carbs, fiber;
  final bool complete;
  Nutrition scaled(double f) => Nutrition(kcal * f, protein * f, fat * f, carbs * f, fiber * f, complete);
  Map<String, dynamic> toJson() => {
    'kcal': (kcal * 10).round() / 10,
    'protein_g': (protein * 10).round() / 10,
    'fat_g': (fat * 10).round() / 10,
    'carbs_g': (carbs * 10).round() / 10,
    'fiber_g': (fiber * 10).round() / 10,
    'complete': complete,
    'approximate': true,
  };
}

/// Approximate nutrition per serving computed from ingredient quantities (non-optional only).
Nutrition nutritionPerServing(Recipe r, Catalog cat, {Set<int> skip = const {}}) {
  double k = 0, p = 0, f = 0, c = 0, fi = 0;
  var complete = true;
  for (final ri in r.ingredients) {
    if (ri.optional || skip.contains(ri.ingredientId)) continue;
    final ing = cat.ingredients[ri.ingredientId]!;
    double? grams;
    if (ing.unit == 'g') {
      grams = ri.qtyMilli / 1000;
    } else if (ing.gPerUnitMilli != null) {
      grams = ri.qtyMilli / 1000 * ing.gPerUnitMilli! / 1000;
    }
    if (grams == null || ing.nut('kcal') == null) {
      complete = false;
      continue;
    }
    final m = grams / 100;
    k += ing.nut('kcal')! * m;
    p += (ing.nut('protein') ?? 0) * m;
    f += (ing.nut('fat') ?? 0) * m;
    c += (ing.nut('carbs') ?? 0) * m;
    fi += (ing.nut('fiber') ?? 0) * m;
  }
  final s = r.servings.toDouble();
  return Nutrition(k / s, p / s, f / s, c / s, fi / s, complete);
}

const _activity = {'sedentary': 1.2, 'light': 1.375, 'moderate': 1.55, 'active': 1.725};
const _goalAdj = {'maintain': 0, 'lose': -400, 'gain': 300};

/// Mifflin–St Jeor estimate for ADULTS ONLY — same formula as the backend; approximate, not medical advice.
Map<String, dynamic> estimateAdultEnergy(
  String sex,
  int age,
  double weightKg,
  double heightCm,
  String activity,
  String goal,
) {
  if (age < 18) throw ArgumentError('Automatic energy estimation is only offered for adults (18+).');
  final base = 10 * weightKg + 6.25 * heightCm - 5 * age + (sex == 'male' ? 5 : -161);
  final tdee = base * _activity[activity]!;
  final kcal = tdee.floor() + _goalAdj[goal]!;
  final protein = (weightKg * (goal == 'gain' ? 1.6 : 1.2)).floor();
  final fat = (kcal * 0.30 / 9).floor();
  final carbs = ((kcal - protein * 4 - fat * 9) / 4).floor().clamp(0, 100000);
  return {
    'kcal': kcal,
    'protein_g': protein,
    'fat_g': fat,
    'carbs_g': carbs,
    'fiber_g': 25,
    'formula': 'Mifflin-St Jeor × activity factor',
    'bmr': base.floor(),
    'tdee': tdee.floor(),
    'goal_adjustment_kcal': _goalAdj[goal],
  };
}
