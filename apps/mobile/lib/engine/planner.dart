/// On-device meal + basket planner (offline). Mirrors backend/app/services/planner.py, but replaces the
/// CP-SAT solver with a deterministic heuristic: greedy start + first-improvement local search over meals,
/// with exact package/promotion costing (pricing.dart) and optimal store-subset choice per evaluation.
/// Hard constraints (allergens, strict diet, equipment, time, budget, repeat cap, store limit) are never
/// violated; the result is re-verified before it is returned.
library;

import 'dart:math' as math;

import 'catalog.dart';
import 'filter.dart';
import 'nutrition.dart';
import 'pricing.dart';
import 'text.dart';

const mealOrder = ['breakfast', 'second_breakfast', 'lunch', 'afternoon_snack', 'dinner', 'snack'];
const mealShare = {
  'breakfast': 25,
  'second_breakfast': 10,
  'lunch': 35,
  'afternoon_snack': 10,
  'dinner': 25,
  'snack': 5,
};
const styleTags = {
  'quick': 'quick',
  'one_pan': 'one_pan',
  'minimal_dishes': 'minimal_dishes',
  'batch_cooking': 'batch',
  'family': 'family',
  'classic': 'classic',
  'more_veg': 'more_veg',
  'more_fiber': 'high_fiber',
  'restaurant': 'restaurant',
  'takeaway': 'takeaway',
  'budget': 'budget',
};
const timeCaps = {'under_15': 15, 'under_30': 30, 'under_60': 60};

class PlanningException implements Exception {
  PlanningException(this.code, this.message, [this.details]);
  final String code;
  final String message;
  final Map<String, dynamic>? details;
  @override
  String toString() => 'PlanningException($code: $message)';
}

/// Objective weights in grosze (same meaning as backend Weights).
class Weights {
  const Weights({
    this.variety = 600,
    this.kcalDev = 1.0,
    this.proteinShort = 5.0,
    this.minute = 3.0,
    this.waste = 0.5,
    this.pantry = 1.2,
    this.expiring = 3.0,
    this.store = 300,
    this.pref = 1.0,
    this.pantryItem = 0,
  });
  final int variety;
  final double kcalDev, proteinShort, minute, waste, pantry, expiring, pref;
  final int store, pantryItem;
}

const modes = <String, (Weights, int?)>{
  'cheapest': (
    Weights(
      variety: 150,
      kcalDev: 0,
      proteinShort: 0,
      minute: 0,
      waste: 0.2,
      pantry: 1,
      expiring: 2,
      store: 100,
      pref: 0.3,
    ),
    null,
  ),
  'balanced': (Weights(kcalDev: 3, proteinShort: 8), null),
  'variety': (Weights(variety: 3000), null),
  'min_time': (Weights(minute: 40), null),
  'pantry': (Weights(waste: 0.8, pantry: 3, expiring: 6, pantryItem: 400), null),
  'single_store': (Weights(), 1),
  'multi_store': (Weights(store: 50), null),
};

class Slot {
  Slot(this.key, this.day, this.mealType, this.portionsPct, this.candidates, this.locked, this.prepDay, this.gap);
  final int key;
  final DateTime day;
  final String mealType;
  final int portionsPct;
  final List<int> candidates;
  final int? locked;
  final DateTime prepDay;
  final int gap;
}

class PantryStock {
  PantryStock(this.milli, this.expiring);
  int milli;
  final bool expiring;
}

DateTime weekMonday(DateTime d) => dateOnly(d).subtract(Duration(days: d.weekday - 1));

/// Mon–Thu: current week; Fri–Sun: next week (same rule as the backend).
DateTime defaultWeekStart(DateTime today) {
  final m = weekMonday(today);
  return today.weekday >= 5 ? m.add(const Duration(days: 7)) : m;
}

int weeklyBudget(int amount, String period, int days) => switch (period) {
  'day' => amount * days,
  'two_weeks' => amount ~/ 2,
  'month' => amount * 7 ~/ 30,
  _ => amount,
};

String _iso(DateTime d) => d.toIso8601String().substring(0, 10);
int _ceilDiv(int a, int b) => (a + b - 1) ~/ b;

class PlanContext {
  PlanContext(
    this.cat,
    this.profile,
    this.pantryItems,
    this.today,
    this.lang, {
    this.modeOverride,
    this.favorites = const {},
  }) {
    final prefs = profile['preferences'] as Map;
    mode = modeOverride ?? prefs['optimization_mode'] as String;
    if (!modes.containsKey(mode)) throw PlanningException('invalid_mode', 'Unknown optimization mode $mode');
    final members = (profile['members'] as List).cast<Map>();
    portions = members.fold<int>(0, (s, m) => s + (m['portion_pct'] as int));
    if (portions == 0) portions = 100;
    final allergies = <String, bool>{};
    final excluded = <int>{};
    final keywords = <String>{};
    var spicy = false;
    for (final m in members) {
      for (final a in (m['allergens'] as List? ?? []).cast<String>()) {
        allergies[a] = (allergies[a] ?? false) || (m['avoid_traces'] as bool? ?? true);
      }
      for (final c in (m['excluded_ingredients'] as List? ?? []).cast<String>()) {
        final ing = cat.ingredientsByCode[c];
        if (ing != null) excluded.add(ing.id);
      }
      for (final k in (m['custom_allergens'] as List? ?? []).cast<String>()) {
        if (k.trim().isNotEmpty) keywords.add(normalizeText(k));
      }
      for (final p in (m['preferences'] as List? ?? []).cast<String>()) {
        if (p.startsWith('dislike:') && p.length > 8) keywords.add(normalizeText(p.substring(8)));
        if (p == 'no_spicy') spicy = true;
      }
    }
    final owned = (profile['equipment'] as List).cast<String>();
    final caps = {...owned};
    for (final e in owned) {
      caps.addAll(cat.equipmentProvides[e] ?? const []);
    }
    styles = (prefs['cooking_styles'] as List).cast<String>();
    final tc = [
      for (final s in styles)
        if (timeCaps.containsKey(s)) timeCaps[s]!,
      if (prefs['max_total_minutes'] != null) prefs['max_total_minutes'] as int,
    ];
    constraints = Constraints(
      allergens: allergies,
      keywords: keywords.toList()..sort(),
      excluded: excluded,
      avoidSpicy: spicy,
      diet: prefs['diet_type'] as String,
      capabilities: caps,
      maxMinutes: tc.isEmpty ? null : tc.reduce(math.min),
    );
    mealTypes = [
      for (final m in mealOrder)
        if ((prefs['meal_types'] as List).contains(m)) m,
    ];
    planDays = ((prefs['plan_days'] as List).cast<int>().toSet().toList())..sort();
    final cd = ((prefs['cook_days'] as List).cast<int>().toSet().toList())..sort();
    cookDays = cd.isEmpty ? planDays : cd;
    dietPrefs = (prefs['diet_preferences'] as List).cast<String>();
    final selected = (profile['stores'] as List).cast<String>();
    storeIds = [
      for (final c in selected)
        if (cat.storesByCode[c] != null && cat.storeStatus(c) != 'none') cat.storesByCode[c]!.id,
    ];
    storesWithoutData = [
      for (final c in selected)
        if (cat.storesByCode[c] != null && cat.storeStatus(c) == 'none') cat.storesByCode[c]!.name,
    ];
    final progs = (profile['loyalty_programs'] as List).cast<Map>();
    loyalty = {
      for (final p in progs)
        if (cat.loyaltyIds[p['code']] != null) cat.loyaltyIds[p['code']]!,
    };
    coupons = {
      for (final p in progs)
        if (p['activates_coupons'] == true && cat.loyaltyIds[p['code']] != null) cat.loyaltyIds[p['code']]!,
    };
    final budget = profile['budget'] as Map?;
    budgetGrosze = budget == null
        ? null
        : weeklyBudget(budget['amount_grosze'] as int, budget['period'] as String, planDays.length);
    budgetInfo = budget == null ? {} : {...budget, 'plan_budget_grosze': budgetGrosze, 'plan_days': planDays.length};
    enforceBudget = prefs['allow_over_budget'] != true;
    maxStores = modes[mode]!.$2 ?? (prefs['max_stores'] as int);
    weights = modes[mode]!.$1;
    final goal = profile['nutrition_goal'] as Map?;
    final share = math.min(100, mealTypes.fold<int>(0, (s, m) => s + (mealShare[m] ?? 0)));
    if (goal != null && goal['mode'] != 'none') {
      if (goal['kcal'] != null) kcalTarget = (goal['kcal'] as int) * share ~/ 100;
      if (goal['protein_g'] != null) proteinTarget = (goal['protein_g'] as int) * share ~/ 100;
    }
    for (final p in pantryItems) {
      final iid = p['ingredient_id'] as int?;
      final ing = iid == null ? null : cat.ingredients[iid];
      if (ing == null || p['unit'] != ing.unit) continue;
      final exp = p['expires_on'] == null ? null : parseDate(p['expires_on'] as String);
      if (exp != null && exp.isBefore(dateOnly(today))) continue; // expired stock never counts
      if (p['quantity_known'] != true || p['quantity'] == null) {
        unknownQty.add(iid!);
        continue;
      }
      final milli = ((p['quantity'] as num) * 1000).round();
      if (milli <= 0) continue;
      final soon = exp != null && !exp.isAfter(dateOnly(today).add(const Duration(days: 3)));
      final cur = pantry[iid!];
      pantry[iid] = PantryStock((cur?.milli ?? 0) + milli, (cur?.expiring ?? false) || soon);
    }
  }

  final Catalog cat;
  final Map profile;
  final List<Map> pantryItems;
  final DateTime today;
  final String lang;
  final String? modeOverride;
  final Set<int> favorites;
  late final String mode;
  late final int portions;
  late final Constraints constraints;
  late final List<String> mealTypes, styles, dietPrefs;
  late final List<int> planDays, cookDays, storeIds;
  late final List<String> storesWithoutData;
  late final Set<int> loyalty, coupons;
  late final int? budgetGrosze;
  late final Map budgetInfo;
  late final bool enforceBudget;
  late final int maxStores;
  late final Weights weights;
  int? kcalTarget, proteinTarget;
  final pantry = <int, PantryStock>{};
  final unknownQty = <int>{};
}

/// Purchase choice for one ingredient.
class Buy {
  Buy(this.offer, this.units, this.cost);
  final Offer offer;
  final int units;
  final int cost;
}

class Evaluation {
  Evaluation(this.objective, this.cost, this.buys, this.pantryUsed, this.needs, this.stores);
  final double objective;
  final int cost;
  final Map<int, List<Buy>> buys; // ingredient -> purchases (one offer in this heuristic)
  final Map<int, int> pantryUsed; // milli
  final Map<int, int> needs; // milli (rounded up per slot)
  final Set<int> stores;
}

class Planner {
  Planner(
    this.ctx,
    this.weekStart, {
    this.locked = const {},
    this.excluded = const {},
    this.portionsOverride = const {},
  });
  final PlanContext ctx;
  final DateTime weekStart;
  final Map<String, int> locked; // "yyyy-mm-dd|meal" -> recipe id
  final Map<String, Set<int>> excluded;
  final Map<String, int> portionsOverride;

  late final Shopper shopper = Shopper(
    weekStart.isAfter(dateOnly(ctx.today)) ? weekStart : dateOnly(ctx.today),
    loyalty: ctx.loyalty,
    coupons: ctx.coupons,
  );
  final eligible = <int, FilterResult>{};
  final results = <FilterResult>[];
  late final Map<int, List<Offer>> offers;
  late final List<Slot> slots;
  late final Map<int, Nutrition> nutrition;
  late final Map<int, double> rewards;
  late int maxRepeats;
  final stages = <Map<String, dynamic>>[];
  final _sw = Stopwatch();

  void _mark(String code, [Map<String, dynamic> info = const {}]) {
    stages.add({'code': code, 'ms': _sw.elapsedMilliseconds, ...info});
    _sw
      ..reset()
      ..start();
  }

  void prepare() {
    _sw.start();
    if (ctx.mealTypes.isEmpty || ctx.planDays.isEmpty) {
      throw PlanningException('nothing_to_plan', 'Choose at least one meal type and one day.');
    }
    if (ctx.storeIds.isEmpty) {
      throw PlanningException('no_price_data', 'None of the selected stores has price data yet.', {
        'stores_without_data': ctx.storesWithoutData,
      });
    }
    final byIng = <int, List<Offer>>{};
    for (final o in ctx.cat.offers) {
      final ing = ctx.cat.ingredients[o.ingredientId];
      if (ing == null || !ctx.storeIds.contains(o.storeId) || o.unit != ing.unit || !offerIsValid(o, shopper)) continue;
      byIng.putIfAbsent(o.ingredientId, () => []).add(o);
    }
    offers = preferRealPrices(byIng);
    _mark('load_offers', {'offers': byIng.values.fold<int>(0, (s, l) => s + l.length)});
    _mark('check_pantry', {'items': ctx.pantry.length + ctx.unknownQty.length});
    for (final r in ctx.cat.recipes.values) {
      final fr = filterRecipe(r, ctx.cat, ctx.constraints);
      results.add(fr);
      if (!fr.eligible) continue;
      final missing = [
        for (final ri in fr.required)
          if (!offers.containsKey(ri.ingredientId) && !ctx.pantry.containsKey(ri.ingredientId))
            ctx.cat.ingredients[ri.ingredientId]!.code,
      ];
      if (missing.isNotEmpty) {
        fr.reasons.add('no_price:${missing.join(',')}');
        continue;
      }
      eligible[r.id] = fr;
    }
    nutrition = {for (final id in eligible.keys) id: nutritionPerServing(ctx.cat.recipes[id]!, ctx.cat)};
    _buildSlots();
    final empty = slots.where((s) => s.candidates.isEmpty && s.locked == null).toList();
    if (empty.isNotEmpty) {
      final counts = <String, int>{};
      for (final fr in results) {
        for (final reason in fr.reasons) {
          final parts = reason.split(':');
          final k = ['allergen', 'diet', 'equipment'].contains(parts[0]) ? '${parts[0]}:${parts[1]}' : parts[0];
          counts[k] = (counts[k] ?? 0) + 1;
        }
      }
      throw PlanningException('no_recipes_for_slot', 'No recipe satisfies your constraints for some meals.', {
        'slots': [
          for (final s in empty.take(10)) {'day': _iso(s.day), 'meal_type': s.mealType},
        ],
        'exclusion_reasons': counts,
      });
    }
    _rewards();
    _maxRepeats();
    _mark('filter_recipes', {'eligible': eligible.length, 'total': results.length});
  }

  void _buildSlots() {
    final out = <Slot>[];
    var key = 0;
    for (final wd in ctx.planDays) {
      final day = weekStart.add(Duration(days: wd));
      var gap = 0;
      if (!ctx.cookDays.contains(wd)) {
        for (var g = 1; g < 7; g++) {
          if (ctx.cookDays.contains((wd - g) % 7)) {
            gap = g;
            break;
          }
        }
      }
      for (final meal in ctx.mealTypes) {
        final k = '${_iso(day)}|$meal';
        final cands = <int>[];
        for (final e in eligible.entries) {
          final r = e.value.recipe;
          if (!r.mealTypes.contains(meal) || (excluded[k]?.contains(e.key) ?? false)) continue;
          if (gap > 0 && !((r.fridgeDays ?? 0) >= gap || r.freezable)) continue;
          cands.add(e.key);
        }
        cands.sort();
        out.add(
          Slot(
            key++,
            day,
            meal,
            portionsOverride[k] ?? ctx.portions,
            cands,
            locked[k],
            day.subtract(Duration(days: gap)),
            gap,
          ),
        );
      }
    }
    slots = out;
  }

  void _rewards() {
    final wanted = {
      for (final s in ctx.styles)
        if (styleTags.containsKey(s)) styleTags[s]!,
    };
    rewards = {};
    for (final id in eligible.keys) {
      final r = ctx.cat.recipes[id]!;
      var score = 150.0 * r.tags.where(wanted.contains).length;
      if (ctx.favorites.contains(id)) score += 250;
      final n = nutrition[id]!;
      if (ctx.dietPrefs.contains('high_protein') && n.protein >= 25) score += 300;
      if (ctx.dietPrefs.contains('low_carb') && n.carbs <= 35) score += 200;
      if (ctx.dietPrefs.contains('more_veg') && r.tags.contains('more_veg')) score += 200;
      rewards[id] = score;
    }
  }

  void _maxRepeats() {
    var cap = (ctx.styles.contains('batch_cooking') || ctx.cookDays.length < ctx.planDays.length) ? 3 : 2;
    final byMeal = <String, (int, Set<int>)>{};
    for (final s in slots) {
      final cur = byMeal[s.mealType] ?? (0, <int>{});
      byMeal[s.mealType] = (cur.$1 + 1, {...cur.$2, ...s.candidates});
    }
    for (final v in byMeal.values) {
      if (v.$2.isNotEmpty) cap = math.max(cap, _ceilDiv(v.$1, v.$2.length));
    }
    maxRepeats = cap;
  }

  int needMilli(int recipeId, RecipeIngredient ri, int portionsPct) =>
      _ceilDiv(ri.qtyMilli * portionsPct, 100 * ctx.cat.recipes[recipeId]!.servings);

  /// Cheapest units of one offer covering `need` milli (checks a few counts above the minimum for promos).
  Buy bestBuy(Offer o, int need) {
    final n0 = math.max(1, _ceilDiv(need, o.packageMilli));
    Buy? best;
    for (var n = n0; n <= n0 + 2; n++) {
      final c = quote(o, n, shopper).finalTotal;
      if (best == null || c < best.cost) best = Buy(o, n, c);
    }
    return best!;
  }

  Evaluation evaluate(Map<int, int> assignment, {bool costOnly = false, bool ignoreBudget = false}) {
    final w = ctx.weights;
    final needs = <int, int>{};
    for (final s in slots) {
      final rid = assignment[s.key]!;
      for (final ri in eligible[rid]!.required) {
        needs[ri.ingredientId] = (needs[ri.ingredientId] ?? 0) + needMilli(rid, ri, s.portionsPct);
      }
    }
    final pantryUsed = <int, int>{};
    final remaining = <int, int>{};
    for (final e in needs.entries) {
      final stock = ctx.pantry[e.key]?.milli ?? 0;
      final used = math.min(stock, e.value);
      if (used > 0) pantryUsed[e.key] = used;
      if (e.value - used > 0) remaining[e.key] = e.value - used;
    }
    // per ingredient, per store: best purchase
    final perStore = <int, Map<int, Buy>>{};
    for (final e in remaining.entries) {
      final m = <int, Buy>{};
      for (final o in offers[e.key] ?? const <Offer>[]) {
        final b = bestBuy(o, e.value);
        final cur = m[o.storeId];
        if (cur == null ||
            b.cost < cur.cost ||
            (b.cost == cur.cost && b.units * o.packageMilli < cur.units * cur.offer.packageMilli)) {
          m[o.storeId] = b;
        }
      }
      perStore[e.key] = m;
    }
    // choose the store subset (≤ maxStores) minimising cost + store penalty
    final storeList = ctx.storeIds;
    double bestScore = double.infinity;
    Set<int> bestSet = {};
    Map<int, Buy> bestBuys = {};
    int bestCost = 0;
    for (var mask = 1; mask < (1 << storeList.length); mask++) {
      final set = {
        for (var i = 0; i < storeList.length; i++)
          if (mask & (1 << i) != 0) storeList[i],
      };
      if (set.length > ctx.maxStores) continue;
      var cost = 0;
      final buys = <int, Buy>{};
      var ok = true;
      for (final e in perStore.entries) {
        Buy? b;
        for (final sid in set) {
          final c = e.value[sid];
          if (c != null && (b == null || c.cost < b.cost)) b = c;
        }
        if (b == null) {
          ok = false;
          break;
        }
        buys[e.key] = b;
        cost += b.cost;
      }
      if (!ok) continue;
      final used = {for (final b in buys.values) b.offer.storeId};
      final score = cost + (costOnly ? 0 : w.store * used.length).toDouble();
      if (score < bestScore) {
        bestScore = score;
        bestSet = used;
        bestBuys = buys;
        bestCost = cost;
      }
    }
    if (bestScore == double.infinity) {
      return Evaluation(double.infinity, 1 << 40, {}, pantryUsed, needs, {});
    }
    var obj = bestCost.toDouble();
    if (!costOnly) {
      for (final e in bestBuys.entries) {
        final b = e.value;
        final leftover = b.units * b.offer.packageMilli - remaining[e.key]!;
        obj += w.waste * leftover * b.offer.price / b.offer.packageMilli;
      }
      for (final e in pantryUsed.entries) {
        final unit = _cheapestUnit(e.key);
        final stock = ctx.pantry[e.key]!;
        obj -= (stock.expiring ? w.expiring : w.pantry) * e.value * (unit ?? 0.001);
        if (w.pantryItem > 0) obj -= w.pantryItem * (stock.expiring ? 2 : 1);
      }
      final counts = <int, int>{};
      final dayRecipe = <String, int>{};
      final daily = <DateTime, List<double>>{};
      for (final s in slots) {
        final rid = assignment[s.key]!;
        counts[rid] = (counts[rid] ?? 0) + 1;
        final k = '${_iso(s.day)}|$rid';
        dayRecipe[k] = (dayRecipe[k] ?? 0) + 1;
        obj += w.minute * ctx.cat.recipes[rid]!.totalMinutes - w.pref * (rewards[rid] ?? 0);
        final n = nutrition[rid]!;
        final d = daily.putIfAbsent(s.day, () => [0, 0]);
        d[0] += n.kcal;
        d[1] += n.protein;
      }
      for (final c in counts.values) {
        if (c > 1) obj += w.variety * (c - 1) + 3 * w.variety * math.max(0, c - 2);
      }
      for (final c in dayRecipe.values) {
        if (c > 1) obj += 2000.0 * (c - 1);
      }
      if (ctx.kcalTarget != null && w.kcalDev > 0) {
        for (final d in daily.values) {
          obj += w.kcalDev * (d[0] - ctx.kcalTarget!).abs();
          if (ctx.proteinTarget != null) obj += w.proteinShort * math.max(0, ctx.proteinTarget! - d[1]);
        }
      }
    }
    if (!ignoreBudget && ctx.enforceBudget && ctx.budgetGrosze != null && bestCost > ctx.budgetGrosze!) {
      obj += 1e7 + (bestCost - ctx.budgetGrosze!) * 100.0;
    }
    return Evaluation(
      obj,
      bestCost,
      {
        for (final e in bestBuys.entries) e.key: [e.value],
      },
      pantryUsed,
      needs,
      bestSet,
    );
  }

  final _unitCache = <int, double?>{};
  double? _cheapestUnit(int iid) => _unitCache.putIfAbsent(iid, () {
    double? best;
    for (final o in offers[iid] ?? const <Offer>[]) {
      final u = o.price / o.packageMilli;
      best = best == null ? u : math.min(best, u);
    }
    return best;
  });

  bool _allowed(Map<int, int> a, Slot s, int rid) {
    if (s.locked != null) return rid == s.locked;
    var count = 0;
    for (final o in slots) {
      if (o.key == s.key) continue;
      final r = a[o.key];
      if (r == rid) {
        count++;
        if (o.day == s.day) return false;
      }
    }
    return count < maxRepeats;
  }

  Map<int, int> greedy() {
    final a = <int, int>{};
    for (final s in slots) {
      if (s.locked != null) {
        a[s.key] = s.locked!;
        continue;
      }
      int? best;
      double bestCost = double.infinity;
      for (final rid in s.candidates) {
        if (!_allowed(a, s, rid)) continue;
        var cost = 0.0;
        for (final ri in eligible[rid]!.required) {
          final u = _cheapestUnit(ri.ingredientId);
          final stock = ctx.pantry[ri.ingredientId]?.milli ?? 0;
          final need = math.max(0, needMilli(rid, ri, s.portionsPct) - stock);
          if (need > 0) cost += need * (u ?? 1e6);
        }
        if (cost < bestCost) {
          bestCost = cost;
          best = rid;
        }
      }
      a[s.key] = best ?? s.candidates.first;
    }
    return a;
  }

  /// First-improvement local search, deterministic. Stops at a local optimum or the time budget.
  (Map<int, int>, Evaluation, int) improve(
    Map<int, int> start, {
    bool costOnly = false,
    Duration budget = const Duration(milliseconds: 1800),
  }) {
    final sw = Stopwatch()..start();
    var a = Map<int, int>.from(start);
    var cur = evaluate(a, costOnly: costOnly, ignoreBudget: costOnly);
    var passes = 0;
    var improved = true;
    while (improved && sw.elapsed < budget) {
      improved = false;
      passes++;
      for (final s in slots) {
        if (s.locked != null) continue;
        for (final rid in s.candidates) {
          if (rid == a[s.key] || !_allowed(a, s, rid)) continue;
          final old = a[s.key]!;
          a[s.key] = rid;
          final e = evaluate(a, costOnly: costOnly, ignoreBudget: costOnly);
          if (e.objective + 1e-6 < cur.objective) {
            cur = e;
            improved = true;
          } else {
            a[s.key] = old;
          }
          if (sw.elapsed >= budget) break;
        }
        if (sw.elapsed >= budget) break;
      }
    }
    return (a, cur, passes);
  }
}
