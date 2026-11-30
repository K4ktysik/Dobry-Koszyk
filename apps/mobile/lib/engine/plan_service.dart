/// Builds a complete plan (+ shopping list) on the device, in the same JSON shape as the backend API.
library;

import 'dart:math' as math;

import 'catalog.dart';
import 'filter.dart';
import 'nutrition.dart';
import 'planner.dart';
import 'pricing.dart';

String _iso(DateTime d) => d.toIso8601String().substring(0, 10);
int _roundDiv(int a, int b) => b == 0 ? 0 : (2 * a + b) ~/ (2 * b);

class PlanOutput {
  PlanOutput(this.plan, this.shoppingList, this.assignmentCodes);
  final Map<String, dynamic> plan;
  final Map<String, dynamic> shoppingList;
  final Map<String, String> assignmentCodes; // "day|meal" -> recipe code
}

/// Restrict candidates to what can be bought within the `maxStores` best-covering stores.
void _fitStoreLimit(Planner p) {
  final ctx = p.ctx;
  final coverage = <int, Set<int>>{};
  for (final e in p.offers.entries) {
    for (final o in e.value) {
      coverage.putIfAbsent(o.storeId, () => {}).add(e.key);
    }
  }
  final ranked = coverage.keys.toList()
    ..sort(
      (a, b) => coverage[b]!.length.compareTo(coverage[a]!.length) != 0
          ? coverage[b]!.length.compareTo(coverage[a]!.length)
          : a.compareTo(b),
    );
  final allowed = ranked.take(ctx.maxStores).toSet();
  final ok = <int>{
    for (final e in p.eligible.entries)
      if (e.value.required.every(
        (ri) =>
            ctx.pantry.containsKey(ri.ingredientId) ||
            (p.offers[ri.ingredientId] ?? const []).any((o) => allowed.contains(o.storeId)),
      ))
        e.key,
  };
  for (final s in p.slots) {
    s.candidates.retainWhere(ok.contains);
    if (s.candidates.isEmpty && s.locked == null) {
      throw PlanningException('store_limit', 'Not all ingredients are available within the store limit.', {
        'max_stores': ctx.maxStores,
      });
    }
  }
}

PlanOutput generateLocalPlan(
  PlanContext ctx, {
  required DateTime weekStart,
  int planId = 1,
  int version = 1,
  Map<String, int> locked = const {},
  Map<String, Set<int>> excluded = const {},
  Map<String, int> portions = const {},
  Map<String, String>? hintCodes, // optional plan from the online exact solver
  Map<String, dynamic>? previousList,
  Map<String, Map<String, dynamic>> previousItems = const {},
  Duration searchBudget = const Duration(milliseconds: 1800),
}) {
  final p = Planner(ctx, weekStart, locked: locked, excluded: excluded, portionsOverride: portions)..prepare();
  var start = p.greedy();
  var ev = p.evaluate(start);
  if (ev.objective.isInfinite) {
    _fitStoreLimit(p);
    start = p.greedy();
  }
  var (assignment, best, _) = p.improve(start, budget: searchBudget);
  var solver = 'heuristic';
  if (hintCodes != null) {
    final byCode = {for (final r in ctx.cat.recipes.values) r.code: r.id};
    final hint = <int, int>{};
    for (final s in p.slots) {
      final rid = byCode[hintCodes['${_iso(s.day)}|${s.mealType}']];
      if (rid != null && p.eligible.containsKey(rid) && (s.locked == null || s.locked == rid)) hint[s.key] = rid;
    }
    if (hint.length == p.slots.length) {
      final (ha, he, _) = p.improve(hint, budget: const Duration(milliseconds: 600));
      if (he.objective < best.objective) {
        assignment = ha;
        best = he;
        solver = 'exact_online';
      }
    }
  }
  if (best.objective.isInfinite) {
    throw PlanningException('ingredients_unavailable', 'Required ingredients are unavailable in the selected stores.');
  }
  if (ctx.enforceBudget && ctx.budgetGrosze != null && best.cost > ctx.budgetGrosze!) {
    final (ca, ce, _) = p.improve(assignment, costOnly: true, budget: const Duration(milliseconds: 1200));
    if (ce.cost <= ctx.budgetGrosze!) {
      final (fa, fe, _) = p.improve(ca, budget: const Duration(milliseconds: 800));
      if (fe.cost <= ctx.budgetGrosze!) {
        assignment = fa;
        best = fe;
      } else {
        assignment = ca;
        best = p.evaluate(ca);
      }
    } else {
      throw PlanningException('budget_too_low', 'The budget is too low for the selected meals and constraints.', {
        'budget_grosze': ctx.budgetGrosze,
        'min_cost_grosze': ce.cost,
        'min_cost_proven': false,
        'missing_grosze': ce.cost - ctx.budgetGrosze!,
        'note': 'Allergen and diet restrictions are never relaxed to fit the budget.',
      });
    }
  }
  p.stages.add({'code': 'optimize_menu_and_basket', 'ms': 0, 'solver': solver});
  final sw = Stopwatch()..start();

  // ---------------------------------------------------------------- money (same rules as backend)
  final lines = <(Offer, Quote, int)>[]; // offer, quote, ingredient
  for (final e in best.buys.entries) {
    for (final b in e.value) {
      lines.add((b.offer, quote(b.offer, b.units, p.shopper), e.key));
    }
  }
  lines.sort((a, b) => a.$1.id.compareTo(b.$1.id));
  final adjusted = applyBasketThresholds([for (final l in lines) (l.$1, l.$2)], p.shopper);
  final finalLines = [for (var i = 0; i < lines.length; i++) (lines[i].$1, adjusted[i], lines[i].$3)];

  // exact needs (milli, not rounded per slot) for cost attribution
  final needTotal = <int, double>{};
  final needSlot = <(int, int), double>{};
  for (final s in p.slots) {
    final rid = assignment[s.key]!;
    final r = ctx.cat.recipes[rid]!;
    for (final ri in p.eligible[rid]!.required) {
      final q = ri.qtyMilli * s.portionsPct / (100 * r.servings);
      needTotal[ri.ingredientId] = (needTotal[ri.ingredientId] ?? 0) + q;
      needSlot[(s.key, ri.ingredientId)] = (needSlot[(s.key, ri.ingredientId)] ?? 0) + q;
    }
  }
  final usedCost = <int, int>{};
  for (final (o, q, iid) in finalLines) {
    final purchased = o.packageMilli * q.units;
    final fromPurchase = math.max(0.0, (needTotal[iid] ?? 0) - (best.pantryUsed[iid] ?? 0));
    final ratio = purchased == 0 ? 0.0 : math.min(1.0, fromPurchase / purchased);
    usedCost[iid] = (usedCost[iid] ?? 0) + (q.finalTotal * ratio).round();
  }
  final slotCost = <int, int>{};
  for (final s in p.slots) {
    var total = 0.0;
    needSlot.forEach((k, q) {
      if (k.$1 == s.key && (needTotal[k.$2] ?? 0) > 0 && usedCost.containsKey(k.$2)) {
        total += usedCost[k.$2]! * q / needTotal[k.$2]!;
      }
    });
    slotCost[s.key] = total.round();
  }
  _verify(p, assignment);
  p.stages.add({'code': 'calculate_packages', 'ms': sw.elapsedMilliseconds, 'lines': finalLines.length});
  p.stages.add({'code': 'verify_constraints', 'ms': 0});

  final regular = finalLines.fold<int>(0, (s, l) => s + l.$2.regularTotal);
  final total = finalLines.fold<int>(0, (s, l) => s + l.$2.finalTotal);
  final confirmedValue = finalLines
      .where((l) => confirmedConfidence.contains(l.$1.confidence))
      .fold<int>(0, (s, l) => s + l.$2.finalTotal);
  final promoSavings = finalLines.where((l) => l.$2.promotion != null).fold<int>(0, (s, l) => s + l.$2.savings);
  final promoConfirmed = finalLines
      .where((l) => l.$2.promotion != null && confirmedConfidence.contains(l.$2.promotion!.confidence))
      .fold<int>(0, (s, l) => s + l.$2.savings);
  final usedTotal = usedCost.values.fold<int>(0, (s, v) => s + v);
  // Share of the basket value whose price was confirmed (own price, licensed/manual or observed) in the last 14 days.
  final freshValue = finalLines
      .where(
        (l) =>
            confirmedConfidence.contains(l.$1.confidence) &&
            l.$1.fetchedAt != null &&
            ctx.today.difference(l.$1.fetchedAt!).inDays <= 14,
      )
      .fold<int>(0, (s, l) => s + l.$2.finalTotal);
  final myValue = finalLines.where((l) => l.$1.confidence == 'my_price').fold<int>(0, (s, l) => s + l.$2.finalTotal);
  final portionsSum = p.slots.fold<int>(0, (s, x) => s + x.portionsPct);
  final stores = <int, Map<String, dynamic>>{};
  DateTime? oldest;
  for (final (o, q, _) in finalLines) {
    final st = ctx.cat.stores[o.storeId]!;
    final m = stores.putIfAbsent(
      o.storeId,
      () => {
        'store_id': o.storeId,
        'code': st.code,
        'name': st.name,
        'total_grosze': 0,
        'items': 0,
        'savings_grosze': 0,
      },
    );
    m['total_grosze'] = (m['total_grosze'] as int) + q.finalTotal;
    m['items'] = (m['items'] as int) + 1;
    m['savings_grosze'] = (m['savings_grosze'] as int) + q.savings;
    if (o.fetchedAt != null && (oldest == null || o.fetchedAt!.isBefore(oldest))) oldest = o.fetchedAt;
  }
  final staleAfter = const Duration(hours: 72);
  final stale = finalLines
      .where((l) => l.$1.fetchedAt != null && ctx.today.difference(l.$1.fetchedAt!) > staleAfter)
      .length;
  final daily = <DateTime, List<double>>{};
  for (final s in p.slots) {
    final n = p.nutrition[assignment[s.key]]!;
    final d = daily.putIfAbsent(s.day, () => List.filled(5, 0.0));
    d[0] += n.kcal;
    d[1] += n.protein;
    d[2] += n.fat;
    d[3] += n.carbs;
    d[4] += n.fiber;
  }
  double avg(int i) => daily.isEmpty ? 0 : daily.values.fold<double>(0, (s, d) => s + d[i]) / daily.length;
  double r1(double v) => (v * 10).round() / 10;

  final summary = <String, dynamic>{
    'budget': ctx.budgetInfo,
    'budget_grosze': ctx.budgetGrosze,
    'basket_total_grosze': total,
    'basket_regular_grosze': regular,
    'promo_savings_grosze': promoSavings,
    'promo_savings_confirmed_grosze': promoConfirmed,
    'used_ingredients_cost_grosze': usedTotal,
    'leftover_value_grosze': total - usedTotal,
    'budget_remaining_grosze': ctx.budgetGrosze == null ? null : ctx.budgetGrosze! - total,
    'over_budget': ctx.budgetGrosze != null && total > ctx.budgetGrosze!,
    'portions': portionsSum / 100,
    'cost_per_portion_grosze': portionsSum == 0 ? null : _roundDiv(usedTotal * 100, portionsSum),
    'packages_count': finalLines.fold<int>(0, (s, l) => s + l.$2.units),
    'items_count': finalLines.length,
    'stores': stores.values.toList(),
    'price_coverage_pct': total == 0 ? 0 : (100 * confirmedValue / total).round(),
    'fresh_price_pct': total == 0 ? 0 : (100 * freshValue / total).round(),
    'my_price_pct': total == 0 ? 0 : (100 * myValue / total).round(),
    'demo_prices': finalLines.any((l) => l.$1.confidence == 'demo'),
    'stale_prices_count': stale,
    'prices_as_of': oldest?.toIso8601String(),
    'pantry_used': [
      for (final e in (best.pantryUsed.entries.toList()..sort((a, b) => a.key.compareTo(b.key))))
        {'ingredient_id': e.key, 'quantity': e.value / 1000, 'unit': ctx.cat.ingredients[e.key]!.unit},
    ],
    'pantry_unknown_quantity_ingredients': (ctx.unknownQty.intersection(needTotal.keys.toSet()).toList()..sort()),
    'stores_without_data': ctx.storesWithoutData,
    'shopping_date': _iso(p.shopper.date),
    'mode': ctx.mode,
    'nutrition_daily_avg_per_portion': {
      'kcal': avg(0).roundToDouble(),
      'protein_g': r1(avg(1)),
      'fat_g': r1(avg(2)),
      'carbs_g': r1(avg(3)),
      'fiber_g': r1(avg(4)),
      'approximate': true,
    },
    'daily_kcal_target': ctx.kcalTarget,
    'solver': {'status': solver, 'engine': 'on_device', 'gap_pct': null},
    'computed_offline': true,
  };

  // ---------------------------------------------------------------- plan items
  final items = <Map<String, dynamic>>[];
  final codes = <String, String>{};
  var itemId = planId * 1000;
  for (final s in p.slots) {
    final rid = assignment[s.key]!;
    final r = ctx.cat.recipes[rid]!;
    final fr = p.eligible[rid]!;
    final key = '${_iso(s.day)}|${s.mealType}';
    final prev = previousItems[key];
    final notes = <String, dynamic>{
      if (fr.alternatives.isNotEmpty) 'alternatives': fr.alternatives,
      if (fr.dropped.isNotEmpty) 'dropped_optional': [for (final i in fr.dropped) ctx.cat.ingredients[i]!.code],
      if (fr.warnings.isNotEmpty) 'warnings': fr.warnings,
      if (s.gap > 0) 'prepared_ahead_days': s.gap,
      if (s.gap > 0 && (r.fridgeDays ?? 0) < s.gap) 'freeze': true,
    };
    codes[key] = r.code;
    final portions = s.portionsPct / 100;
    items.add({
      'id': prev?['id'] ?? ++itemId,
      'day': _iso(s.day),
      'meal_type': s.mealType,
      'slot_order': mealOrder.indexOf(s.mealType),
      'recipe_id': rid,
      'recipe_code': r.code,
      'title': r.title(ctx.lang),
      'image_url': null,
      'total_minutes': r.totalMinutes,
      'kcal_per_portion': p.nutrition[rid]!.kcal.round(),
      'portions': portions,
      'portions_pct': s.portionsPct,
      'cost_grosze': slotCost[s.key],
      'cost_per_portion_grosze': slotCost[s.key] == null ? null : _roundDiv(slotCost[s.key]! * 100, s.portionsPct),
      'prep_day': _iso(s.prepDay),
      'cooked': prev != null && prev['recipe_id'] == rid ? prev['cooked'] == true : false,
      'notes': notes,
    });
  }

  // ---------------------------------------------------------------- shopping list (keeps manual + checked)
  final prevItems = ((previousList?['items'] as List?) ?? []).cast<Map<String, dynamic>>();
  final prevByKey = {
    for (final i in prevItems)
      if (i['is_manual'] != true) '${i['ingredient_id']}|${i['offer_id']}': i,
  };
  final listItems = <Map<String, dynamic>>[];
  var nextId = prevItems.fold<int>(0, (m, i) => math.max(m, (i['id'] as int?) ?? 0)) + 1;
  for (final (o, q, iid) in finalLines) {
    final ing = ctx.cat.ingredients[iid]!;
    final st = ctx.cat.stores[o.storeId]!;
    final prev = prevByKey['$iid|${o.id}'];
    final fromPurchase = math.max(0.0, (needTotal[iid] ?? 0) - (best.pantryUsed[iid] ?? 0));
    listItems.add({
      'id': prev?['id'] ?? nextId++,
      'client_uuid': null,
      'name': o.productName,
      'category': ing.category,
      'ingredient_id': iid,
      'offer_id': o.id,
      'store': {'code': st.code, 'name': st.name, 'brand_color': st.brandColor},
      'quantity_needed': (fromPurchase / 1000 * 1000).round() / 1000,
      'unit': ing.unit,
      'package_count': q.units,
      'package_quantity': o.packageMilli / 1000,
      'regular_total_grosze': q.regularTotal,
      'final_total_grosze': q.finalTotal,
      'savings_grosze': q.savings,
      'promo_note': q.promotion?.description,
      'promo_valid_to': q.promotion == null ? null : _iso(q.promotion!.validTo),
      'price_confidence': o.confidence,
      'price_observed_at': o.confidence == 'user_observed' || o.confidence == 'my_price'
          ? o.fetchedAt?.toIso8601String().substring(0, 10)
          : null,
      'note': ctx.unknownQty.contains(iid) ? 'pantry_unknown_quantity' : null,
      'is_manual': false,
      'is_checked': prev?['is_checked'] == true,
      'added_to_pantry': prev?['added_to_pantry'] == true,
    });
  }
  listItems.addAll(prevItems.where((i) => i['is_manual'] == true));
  final list = <String, dynamic>{
    'id': planId,
    'name': 'Zakupy ${_iso(weekStart)}',
    'meal_plan_id': planId,
    'version': ((previousList?['version'] as int?) ?? 0) + 1,
    'items': listItems,
  };
  list['totals'] = shoppingTotals(list);
  p.stages.add({'code': 'build_shopping_list', 'ms': 0});
  summary['stages'] = p.stages;

  final plan = <String, dynamic>{
    'id': planId,
    'week_start': _iso(weekStart),
    'status': 'active',
    'version': version,
    'optimization_mode': ctx.mode,
    'solver_status': solver,
    'summary': summary,
    'items': items,
    'shopping_list_id': planId,
  };
  return PlanOutput(plan, list, codes);
}

void _verify(Planner p, Map<int, int> assignment) {
  for (final s in p.slots) {
    final fr = filterRecipe(p.ctx.cat.recipes[assignment[s.key]]!, p.ctx.cat, p.ctx.constraints);
    if (!fr.eligible) {
      throw PlanningException('internal_check', 'Internal check failed: a meal violates your constraints.', {
        'reasons': fr.reasons,
      });
    }
  }
}

Map<String, dynamic> shoppingTotals(Map<String, dynamic> list) {
  final items = (list['items'] as List).cast<Map>();
  final priced = items.where((i) => i['final_total_grosze'] != null).toList();
  return {
    'total_grosze': priced.fold<int>(0, (s, i) => s + (i['final_total_grosze'] as int)),
    'regular_grosze': priced.fold<int>(0, (s, i) => s + ((i['regular_total_grosze'] as int?) ?? 0)),
    'savings_grosze': priced.fold<int>(0, (s, i) => s + ((i['savings_grosze'] as int?) ?? 0)),
    'remaining_grosze': priced
        .where((i) => i['is_checked'] != true)
        .fold<int>(0, (s, i) => s + (i['final_total_grosze'] as int)),
    'checked_count': items.where((i) => i['is_checked'] == true).length,
    'count': items.length,
    'unpriced_count': items.length - priced.length,
  };
}

/// Nutrition of a recipe (exposed for recipe screens).
Nutrition recipeNutrition(Catalog cat, int recipeId) => nutritionPerServing(cat.recipes[recipeId]!, cat);
