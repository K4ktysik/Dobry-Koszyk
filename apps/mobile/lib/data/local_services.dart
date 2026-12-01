/// Offline implementations of what used to be backend endpoints. Same JSON shapes as the API.
library;

import 'dart:math' as math;

import '../core/money.dart';
import '../engine/catalog.dart';
import '../engine/filter.dart';
import '../engine/nutrition.dart';
import '../engine/plan_service.dart';
import '../engine/planner.dart';
import '../engine/pricing.dart';
import '../engine/text.dart';
import 'local_store.dart' show Json;

String isoDate(DateTime d) => d.toIso8601String().substring(0, 10);

// ------------------------------------------------------------------------------------------ reference

const dietTypes = [
  'none',
  'vegetarian',
  'vegan',
  'pescetarian',
  'keto',
  'low_carb',
  'high_protein',
  'mediterranean',
  'fasting',
  'home',
  'lactose_free',
  'gluten_free',
  'custom',
];
const strictDietTypes = [
  'vegetarian',
  'vegan',
  'pescetarian',
  'keto',
  'low_carb',
  'fasting',
  'lactose_free',
  'gluten_free',
];

Json referenceJson(Catalog cat, String lang) => {
  'allergens': [
    for (final a in cat.catalogJson['allergens'] as List)
      {'code': a['code'], 'name': pickLang(a['names'] as Map, lang)},
  ],
  'equipment': [
    for (final e in cat.catalogJson['equipment'] as List)
      if (e['kind'] == 'appliance')
        {'code': e['code'], 'name': pickLang(e['names'] as Map, lang), 'icon': e['icon'], 'provides': e['provides']},
  ],
  'recipe_categories': [
    for (final c in cat.catalogJson['recipe_categories'] as List)
      {'code': c['code'], 'name': pickLang(c['names'] as Map, lang)},
  ],
  'diet_types': dietTypes,
  'strict_diet_types': strictDietTypes,
  'currency': 'PLN',
};

List<Json> storesJson(Catalog cat) {
  final counts = <int, int>{};
  final fresh = <int, DateTime>{};
  for (final o in cat.offers) {
    counts[o.storeId] = (counts[o.storeId] ?? 0) + 1;
    if (o.fetchedAt != null && (fresh[o.storeId] == null || o.fetchedAt!.isAfter(fresh[o.storeId]!))) {
      fresh[o.storeId] = o.fetchedAt!;
    }
  }
  return [
    for (final s in cat.stores.values)
      {
        'code': s.code,
        'name': s.name,
        'brand_color': s.brandColor,
        'integration_status': cat.storeStatus(s.code),
        'offers_count': counts[s.id] ?? 0,
        'prices_updated_at': fresh[s.id]?.toIso8601String(),
        'loyalty_programs': [
          for (final p in cat.catalogJson['loyalty_programs'] as List)
            if (p['store_code'] == s.code) {'code': p['code'], 'name': p['name'], 'has_coupons': p['has_coupons']},
        ],
      },
  ];
}

List<Json> searchIngredients(Catalog cat, String q, String lang, {int limit = 30}) {
  final nq = normalizeText(q);
  final out = <Json>[];
  for (final i in cat.ingredients.values) {
    if (nq.isNotEmpty && !i.normalized.any((a) => a.startsWith(nq) || a.contains(' $nq'))) continue;
    out.add({
      'id': i.id,
      'code': i.code,
      'name': i.name(lang),
      'category': i.category,
      'unit': i.unit,
      'synonyms': (i.j['aliases'] as List).cast<String>(),
    });
  }
  out.sort((a, b) => (a['code'] as String).compareTo(b['code'] as String));
  return out.take(limit).toList();
}

// ------------------------------------------------------------------------------------------ recipes

Shopper shopperFor(Catalog cat, Json profile, DateTime today) {
  final progs = (profile['loyalty_programs'] as List).cast<Map>();
  return Shopper(
    dateOnly(today),
    loyalty: {
      for (final p in progs)
        if (cat.loyaltyIds[p['code']] != null) cat.loyaltyIds[p['code']]!,
    },
    coupons: {
      for (final p in progs)
        if (p['activates_coupons'] == true && cat.loyaltyIds[p['code']] != null) cat.loyaltyIds[p['code']]!,
    },
  );
}

Map<int, List<Offer>> offersForProfile(Catalog cat, Json profile, Shopper s) {
  final ids = {
    for (final c in (profile['stores'] as List).cast<String>())
      if (cat.storesByCode[c] != null) cat.storesByCode[c]!.id,
  };
  final out = <int, List<Offer>>{};
  for (final o in cat.offers) {
    final ing = cat.ingredients[o.ingredientId];
    if (ing == null || !ids.contains(o.storeId) || o.unit != ing.unit || !offerIsValid(o, s)) continue;
    out.putIfAbsent(o.ingredientId, () => []).add(o);
  }
  return preferRealPrices(out);
}

/// Cheapest single-offer purchase for `needMilli` (packages, package cost, cost of the used share).
Json? estimateIngredient(List<Offer> offers, int needMilli, Shopper s, Catalog cat) {
  Json? best;
  for (final o in offers) {
    final n = math.max(1, (needMilli + o.packageMilli - 1) ~/ o.packageMilli);
    final q = quote(o, n, s);
    final used = (q.finalTotal * needMilli / (o.packageMilli * n)).round();
    if (best == null ||
        q.finalTotal < (best['package_cost_grosze'] as int) ||
        (q.finalTotal == best['package_cost_grosze'] && used < (best['used_cost_grosze'] as int))) {
      best = {
        'offer_id': o.id,
        'store_id': o.storeId,
        'store': cat.stores[o.storeId]?.name,
        'product': o.productName,
        'packages': n,
        'package_quantity': o.packageMilli / 1000,
        'package_cost_grosze': q.finalTotal,
        'used_cost_grosze': used,
        'promotion': q.promotion?.description,
        'confidence': o.confidence,
      };
    }
  }
  return best;
}

Constraints constraintsFor(Catalog cat, Json profile, DateTime today) =>
    PlanContext(cat, profile, const [], today, 'pl').constraints;

List<String> _stepIngredients(String text, List<(String, List<String>)> ings) {
  final words = normalizeText(text).split(' ');
  return [
    for (final (code, aliases) in ings)
      if (aliases.any((a) {
        final stem0 = a.split(' ').first;
        final stem = stem0.substring(0, math.min(stem0.length, math.max(4, stem0.length - 2)));
        return words.any((w) => w.startsWith(stem));
      }))
        code,
  ];
}

Json recipeDetail(
  Catalog cat,
  Json profile,
  int id,
  int? servings,
  String lang,
  DateTime today, {
  Set<int> favorites = const {},
  Map<String, dynamic> ratings = const {},
}) {
  final r = cat.recipes[id]!;
  final c = constraintsFor(cat, profile, today);
  final fr = filterRecipe(r, cat, c);
  final sv = servings ?? r.servings;
  final shopper = shopperFor(cat, profile, today);
  final offers = offersForProfile(cat, profile, shopper);
  final eqNames = {
    for (final e in cat.catalogJson['equipment'] as List) e['code'] as String: pickLang(e['names'] as Map, lang),
  };
  var usedTotal = 0, packageTotal = 0;
  final unknown = <String>[];
  final allergens = <String, String>{};
  final ingredients = <Json>[];
  for (final ri in r.ingredients) {
    final ing = cat.ingredients[ri.ingredientId]!;
    final qty = ri.qtyMilli * sv ~/ r.servings;
    Json? est;
    if (!ri.optional) {
      est = estimateIngredient(offers[ing.id] ?? const [], qty, shopper, cat);
      if (est != null) {
        usedTotal += est['used_cost_grosze'] as int;
        packageTotal += est['package_cost_grosze'] as int;
      } else {
        unknown.add(ing.code);
      }
    }
    ing.allergens.forEach((code, level) {
      if (allergens[code] != 'contains') allergens[code] = level;
    });
    ingredients.add({
      'ingredient_id': ing.id,
      'code': ing.code,
      'name': ing.name(lang),
      'quantity': qty / 1000,
      'unit': ing.unit,
      'optional': ri.optional,
      'dropped_for_you': fr.dropped.contains(ing.id),
      'category': ing.category,
      'allergens': ing.allergens,
      'estimate': est,
      'substitutions': <Json>[],
    });
  }
  final n = nutritionPerServing(r, cat);
  final stepIngs = [
    for (final ri in r.ingredients)
      (cat.ingredients[ri.ingredientId]!.code, cat.ingredients[ri.ingredientId]!.normalized),
  ];
  final rating = ratings['$id'] as int?;
  return {
    'id': r.id,
    'code': r.code,
    'title': r.title(lang),
    'description': r.description(lang),
    'storage_notes': r.storageNotes(lang),
    'image_url': null,
    'difficulty': r.difficulty,
    'prep_minutes': r.prep,
    'cook_minutes': r.cook,
    'base_servings': r.servings,
    'servings': sv,
    'meal_types': r.mealTypes,
    'tags': r.tags,
    'categories': r.categories,
    'fridge_days': r.fridgeDays,
    'freezable': r.freezable,
    'source': r.j['source'],
    'is_verified': r.j['verified'],
    'nutrition_per_serving': n.toJson(),
    'nutrition_total': n.scaled(sv.toDouble()).toJson(),
    'cost': {
      'used_ingredients_grosze': usedTotal,
      'packages_grosze': packageTotal,
      'per_serving_grosze': (usedTotal / sv).round(),
      'unknown_prices': unknown,
      'demo_prices': ingredients.any((i) => i['estimate'] != null && i['estimate']['confidence'] == 'demo'),
    },
    'equipment': [
      for (final e in r.equipment)
        {
          'code': e.code,
          'name': eqNames[e.code],
          'alternative': e.alternative,
          'alternative_name': e.alternative == null ? null : eqNames[e.alternative],
          'alternative_note': e.note == null ? null : pickLang(e.note, lang),
          'using_alternative': fr.alternatives.containsKey(e.code),
        },
    ],
    'allergens': allergens,
    'allergen_disclaimer': 'check_packaging',
    'ingredients': ingredients,
    'steps': [
      for (final (i, s) in r.steps.indexed)
        {
          'position': i + 1,
          'text': pickLang(s['text'] as Map, lang),
          'timer_seconds': s['timer'],
          'ingredient_codes': _stepIngredients(pickLang(s['text'] as Map, 'pl'), stepIngs),
        },
    ],
    'eligible': fr.eligible,
    'ineligible_reasons': fr.reasons,
    'warnings': fr.warnings,
    'is_favorite': favorites.contains(id),
    'rating': {'average': rating?.toDouble(), 'count': rating == null ? 0 : 1, 'mine': rating},
  };
}

List<Json> recipeList(
  Catalog cat,
  Json profile,
  String lang,
  DateTime today, {
  String q = '',
  bool eligibleOnly = false,
  bool favoritesOnly = false,
  Set<int> favorites = const {},
}) {
  final c = constraintsFor(cat, profile, today);
  final nq = normalizeText(q);
  final out = <Json>[];
  for (final r in cat.recipes.values) {
    if (favoritesOnly && !favorites.contains(r.id)) continue;
    if (nq.isNotEmpty && !['pl', 'en', 'ru'].any((l) => normalizeText(r.title(l)).contains(nq))) continue;
    final fr = filterRecipe(r, cat, c);
    if (eligibleOnly && !fr.eligible) continue;
    out.add({
      'id': r.id,
      'code': r.code,
      'title': r.title(lang),
      'image_url': null,
      'meal_types': r.mealTypes,
      'total_minutes': r.totalMinutes,
      'difficulty': r.difficulty,
      'servings': r.servings,
      'tags': r.tags,
      'kcal_per_serving': nutritionPerServing(r, cat).kcal.round(),
      'is_favorite': favorites.contains(r.id),
      'eligible': fr.eligible,
      'ineligible_reasons': fr.reasons,
    });
  }
  out.sort((a, b) => (a['title'] as String).compareTo(b['title'] as String));
  return out;
}

// ------------------------------------------------------------------------------------------ promotions

Json promotionsJson(Catalog cat, Json profile, String lang, DateTime today) {
  final s = shopperFor(cat, profile, today);
  final ids = {
    for (final c in (profile['stores'] as List).cast<String>())
      if (cat.storesByCode[c] != null) cat.storesByCode[c]!.id,
  };
  final progNames = {for (final p in cat.catalogJson['loyalty_programs'] as List) p['id'] as int: p['name'] as String};
  final out = <Json>[];
  for (final o in cat.offers) {
    if (!ids.contains(o.storeId) || !offerIsValid(o, s)) continue;
    for (final p in o.promotions) {
      final d = s.date;
      if (d.isBefore(p.validFrom) || d.isAfter(p.validTo)) continue;
      final reason = promoEligibility(p, s);
      final ing = cat.ingredients[o.ingredientId];
      out.add({
        'id': p.id,
        'kind': p.kind,
        'params': p.params,
        'description': p.description,
        'valid_from': isoDate(p.validFrom),
        'valid_to': isoDate(p.validTo),
        'days_of_week': p.days,
        'max_qty': p.maxQty,
        'min_qty': p.minQty,
        'loyalty_program': progNames[p.loyaltyProgramId],
        'requires_coupon_activation': p.coupon,
        'eligible': reason == null,
        'ineligible_reason': reason,
        'confidence': p.confidence,
        'product': {
          'name': o.productName,
          'package_quantity': o.packageMilli / 1000,
          'unit': o.unit,
          'ingredient': ing?.name(lang),
        },
        'store': {'code': cat.stores[o.storeId]!.code, 'name': cat.stores[o.storeId]!.name},
        'regular_price_grosze': o.price,
        'fetched_at': o.fetchedAt?.toIso8601String(),
      });
    }
  }
  out.sort((a, b) => (a['valid_to'] as String).compareTo(b['valid_to'] as String));
  return {'items': out, 'as_of': isoDate(today)};
}

// ------------------------------------------------------------------------------------------ store comparison

Json compareStores(Catalog cat, Json profile, Json plan, List<Map> pantry, DateTime today) {
  final s = shopperFor(cat, profile, today);
  final offers = offersForProfile(cat, profile, s);
  final needs = <int, int>{};
  for (final it in (plan['items'] as List).cast<Map>()) {
    final r = cat.recipes[it['recipe_id']];
    if (r == null) continue;
    final dropped = ((it['notes'] as Map?)?['dropped_optional'] as List? ?? []).cast<String>().toSet();
    for (final ri in r.ingredients) {
      final ing = cat.ingredients[ri.ingredientId]!;
      if (ri.optional || dropped.contains(ing.code)) continue;
      needs[ing.id] = (needs[ing.id] ?? 0) + (ri.qtyMilli * (it['portions_pct'] as int) / (100 * r.servings)).ceil();
    }
  }
  for (final p in pantry) {
    final iid = p['ingredient_id'] as int?;
    if (iid != null && needs.containsKey(iid) && p['quantity_known'] == true && p['quantity'] != null) {
      needs[iid] = math.max(0, needs[iid]! - ((p['quantity'] as num) * 1000).round());
    }
  }
  needs.removeWhere((k, v) => v <= 0);
  final storeIds = {
    for (final l in offers.values)
      for (final o in l) o.storeId,
  };
  final best = <int, Map<int, Json>>{};
  final perStore = <Json>[];
  for (final sid in storeIds) {
    var total = 0, regular = 0, promos = 0;
    final missing = <String>[];
    for (final e in needs.entries) {
      final est = estimateIngredient(
        [
          for (final o in offers[e.key] ?? const <Offer>[])
            if (o.storeId == sid) o,
        ],
        e.value,
        s,
        cat,
      );
      if (est == null) {
        missing.add(cat.ingredients[e.key]!.name('pl'));
        continue;
      }
      best.putIfAbsent(sid, () => {})[e.key] = est;
      total += est['package_cost_grosze'] as int;
      final o = cat.offers.firstWhere((x) => x.id == est['offer_id']);
      regular += o.price * (est['packages'] as int);
      if (est['promotion'] != null) promos++;
    }
    perStore.add({
      'store': {
        'code': cat.stores[sid]!.code,
        'name': cat.stores[sid]!.name,
        'integration_status': cat.storeStatus(cat.stores[sid]!.code),
      },
      'total_grosze': total,
      'found': needs.length - missing.length,
      'missing': missing.length,
      'missing_items': missing.take(20).toList(),
      'promotions': promos,
      'savings_grosze': regular - total,
      'complete': missing.isEmpty,
    });
  }
  perStore.sort(
    (a, b) => a['complete'] != b['complete']
        ? (a['complete'] == true ? -1 : 1)
        : (a['total_grosze'] as int).compareTo(b['total_grosze'] as int),
  );
  final complete = perStore.where((x) => x['complete'] == true).toList();
  Json? split;
  final ids = storeIds.toList();
  for (var i = 0; i < ids.length; i++) {
    for (var j = i + 1; j < ids.length; j++) {
      var total = 0, missing = 0;
      for (final iid in needs.keys) {
        final opts = [best[ids[i]]?[iid], best[ids[j]]?[iid]].whereType<Json>().toList();
        if (opts.isEmpty) {
          missing++;
          continue;
        }
        total += opts.map((x) => x['package_cost_grosze'] as int).reduce(math.min);
      }
      final cand = {
        'stores': [cat.stores[ids[i]]!.code, cat.stores[ids[j]]!.code],
        'total_grosze': total,
        'missing': missing,
        'complete': missing == 0,
      };
      if (split == null ||
          (cand['complete'] == true && split['complete'] != true) ||
          (cand['complete'] == split['complete'] && total < (split['total_grosze'] as int))) {
        split = cand;
      }
    }
  }
  return {
    'needed_items': needs.length,
    'stores': perStore,
    'cheapest_complete_store': complete.isEmpty ? null : (complete.first['store'] as Map)['code'],
    'best_two_store_split': split,
    'demo_prices': cat.offers.any((o) => o.confidence == 'demo'),
  };
}

// ------------------------------------------------------------------------------------------ alternatives

List<Json> alternativesFor(Catalog cat, Json profile, Json item, String lang, DateTime today) {
  final c = constraintsFor(cat, profile, today);
  final s = shopperFor(cat, profile, today);
  final offers = offersForProfile(cat, profile, s);
  final out = <Json>[];
  for (final r in cat.recipes.values) {
    if (!r.mealTypes.contains(item['meal_type']) || r.id == item['recipe_id']) continue;
    final fr = filterRecipe(r, cat, c);
    if (!fr.eligible) continue;
    var cost = 0;
    var ok = true;
    for (final ri in fr.required) {
      final need = (ri.qtyMilli * (item['portions_pct'] as int) / (100 * r.servings)).ceil();
      final est = estimateIngredient(offers[ri.ingredientId] ?? const [], need, s, cat);
      if (est == null) {
        ok = false;
        break;
      }
      cost += est['used_cost_grosze'] as int;
    }
    if (ok) {
      out.add({
        'recipe_id': r.id,
        'title': r.title(lang),
        'total_minutes': r.totalMinutes,
        'estimated_cost_grosze': cost,
        'tags': r.tags,
      });
    }
  }
  out.sort((a, b) => (a['estimated_cost_grosze'] as int).compareTo(b['estimated_cost_grosze'] as int));
  return out.take(30).toList();
}

// ------------------------------------------------------------------------------------------ pantry (transactions)

class PantryOps {
  PantryOps(this.data, this.now);
  final Json data; // {'items': [...], 'transactions': [...], 'next_item': n, 'next_tx': n}
  final DateTime now;

  List<Json> get items => (data['items'] as List).cast<Json>();
  List<Json> get txs => (data['transactions'] as List).cast<Json>();

  static Json empty() => {'items': <Json>[], 'transactions': <Json>[], 'next_item': 1, 'next_tx': 1};

  int _id(String k) {
    final n = data[k] as int;
    data[k] = n + 1;
    return n;
  }

  Json _tx(Json item, String kind, num? delta, {String? reason, String? refType, int? refId}) {
    final t = {
      'id': _id('next_tx'),
      'pantry_item_id': item['id'],
      'kind': kind,
      'delta': delta,
      'reason': reason,
      'ref_type': refType,
      'ref_id': refId,
      'reverted_by_id': null,
      'created_at': now.toIso8601String(),
    };
    txs.add(t);
    return t;
  }

  Json add({
    required String name,
    required String unit,
    num? quantity,
    int? ingredientId,
    String? category,
    String storage = 'cupboard',
    String? expiresOn,
    String? purchasedOn,
    String? refType,
    int? refId,
  }) {
    if (quantity != null && quantity < 0) throw ArgumentError('negative quantity');
    final item = {
      'id': _id('next_item'),
      'ingredient_id': ingredientId,
      'name': name,
      'category': category,
      'unit': unit,
      'quantity': quantity,
      'quantity_known': quantity != null,
      'storage': storage,
      'expires_on': expiresOn,
      'purchased_on': purchasedOn,
    };
    items.add(item);
    _tx(item, 'add', quantity, reason: 'initial', refType: refType, refId: refId);
    return item;
  }

  Json change(int itemId, num delta, String kind, {String? reason, String? refType, int? refId}) {
    final item = items.firstWhere((i) => i['id'] == itemId);
    if (item['quantity_known'] != true) {
      if (kind == 'adjust') {
        item['quantity_known'] = true;
        item['quantity'] = 0;
      } else {
        throw StateError('quantity_unknown');
      }
    }
    final next = (item['quantity'] as num) + delta;
    if (next < -1e-9) throw StateError('insufficient_stock');
    item['quantity'] = _round3(next);
    return _tx(item, kind, delta, reason: reason, refType: refType, refId: refId);
  }

  void undo(int txId) {
    final t = txs.firstWhere((x) => x['id'] == txId);
    if (t['reverted_by_id'] != null || t['kind'] == 'undo') throw StateError('already_reverted');
    final item = items.firstWhere((i) => i['id'] == t['pantry_item_id']);
    if (t['delta'] != null) {
      final next = (item['quantity'] as num? ?? 0) - (t['delta'] as num);
      if (next < -1e-9) throw StateError('insufficient_stock');
      item['quantity'] = _round3(next);
    }
    final rev = _tx(item, 'undo', t['delta'] == null ? null : -(t['delta'] as num), reason: 'undo:${t['id']}');
    t['reverted_by_id'] = rev['id'];
  }

  /// Write off a cooked meal's ingredients, earliest expiry first. Returns consumed + missing.
  Json consumeForMeal(Catalog cat, Json planItem) {
    final r = cat.recipes[planItem['recipe_id']]!;
    final dropped = ((planItem['notes'] as Map?)?['dropped_optional'] as List? ?? []).cast<String>().toSet();
    final consumed = <Json>[], short = <Json>[];
    for (final ri in r.ingredients) {
      final ing = cat.ingredients[ri.ingredientId]!;
      if (ri.optional || dropped.contains(ing.code)) continue;
      var need = ri.qtyMilli * (planItem['portions_pct'] as int) / (100 * r.servings) / 1000;
      final stock =
          items
              .where(
                (p) =>
                    p['ingredient_id'] == ing.id &&
                    p['quantity_known'] == true &&
                    (p['quantity'] as num) > 0 &&
                    p['unit'] == ing.unit,
              )
              .toList()
            ..sort((a, b) => (a['expires_on'] as String? ?? '9999').compareTo(b['expires_on'] as String? ?? '9999'));
      for (final p in stock) {
        if (need <= 1e-9) break;
        final take = math.min(need, (p['quantity'] as num).toDouble());
        change(
          p['id'] as int,
          -_round3(take),
          'consume',
          reason: 'cooked',
          refType: 'meal_plan_item',
          refId: planItem['id'] as int,
        );
        consumed.add({'pantry_item_id': p['id'], 'ingredient': ing.code, 'quantity': _round3(take)});
        need -= take;
      }
      if (need > 1e-6) short.add({'ingredient': ing.code, 'missing': _round3(need), 'unit': ing.unit});
    }
    return {'consumed': consumed, 'not_in_pantry': short};
  }

  int revertMeal(int planItemId) {
    var n = 0;
    for (final t in [...txs]) {
      if (t['ref_type'] == 'meal_plan_item' &&
          t['ref_id'] == planItemId &&
          t['kind'] == 'consume' &&
          t['reverted_by_id'] == null) {
        undo(t['id'] as int);
        n++;
      }
    }
    return n;
  }

  int addFromShoppingList(Catalog cat, Json list, String lang) {
    var n = 0;
    for (final it in (list['items'] as List).cast<Json>()) {
      if (it['added_to_pantry'] == true || it['is_checked'] != true) continue;
      final ing = it['ingredient_id'] == null ? null : cat.ingredients[it['ingredient_id']];
      final qty = it['package_quantity'] == null
          ? null
          : (it['package_quantity'] as num) * (it['package_count'] as int);
      final expires = ing?.shelfLifeDays == null ? null : isoDate(now.add(Duration(days: ing!.shelfLifeDays!)));
      add(
        name: ing?.name(lang) ?? it['name'] as String,
        unit: it['unit'] as String? ?? ing?.unit ?? 'pcs',
        quantity: qty,
        ingredientId: ing?.id,
        category: ing?.category ?? it['category'] as String?,
        storage: ing?.storage ?? 'cupboard',
        expiresOn: expires,
        purchasedOn: isoDate(now),
        refType: 'shopping_list_item',
        refId: it['id'] as int,
      );
      it['added_to_pantry'] = true;
      n++;
    }
    return n;
  }

  Json view({bool includeEmpty = false}) {
    final today = dateOnly(now);
    final out = <Json>[];
    for (final p in items) {
      if (!includeEmpty && p['quantity_known'] == true && ((p['quantity'] as num?) ?? 0) <= 0) continue;
      final exp = p['expires_on'] == null ? null : parseDate(p['expires_on'] as String);
      final days = exp?.difference(today).inDays;
      out.add({
        ...p,
        'days_left': days,
        'expired': days != null && days < 0,
        'expiring_soon': days != null && days >= 0 && days <= 3,
      });
    }
    out.sort((a, b) => (a['expires_on'] as String? ?? '9999').compareTo(b['expires_on'] as String? ?? '9999'));
    return {
      'items': out,
      'expiring_soon': out.where((i) => i['expiring_soon'] == true).length,
      'expired': out.where((i) => i['expired'] == true).length,
    };
  }

  static num _round3(num v) => (v * 1000).round() / 1000;
}

String shoppingExportText(Json list, String locale) {
  final groups = <String, List<Json>>{};
  for (final i in (list['items'] as List).cast<Json>()) {
    groups.putIfAbsent((i['store'] as Map?)?['name'] as String? ?? '—', () => []).add(i);
  }
  final b = StringBuffer('${list['name']}\n\n');
  groups.forEach((g, items) {
    b.writeln('## $g');
    for (final i in items) {
      final price = i['final_total_grosze'] == null
          ? ''
          : ' — ${formatPln(i['final_total_grosze'] as int, locale: locale)}';
      b.writeln(
        '${i['is_checked'] == true ? '[x]' : '[ ]'} ${i['name']}${i['is_manual'] == true ? '' : ' ×${i['package_count']}'}$price',
      );
    }
    b.writeln();
  });
  b.writeln('Razem: ${formatPln((shoppingTotals(list))['total_grosze'] as int, locale: locale)}');
  if ((list['items'] as List).any((i) => i['price_confidence'] == 'demo')) {
    b.writeln('Uwaga: ceny demonstracyjne (DEMO), nie są to aktualne ceny sklepów.');
  }
  return b.toString();
}

// ------------------------------------------------------------------------------------------ my prices

/// Validity of the user's own paid prices: regular prices for 120 days, promotional prices for 7 days
/// (after that, shared data is used again).
const myPriceValidDays = 120;
const myPromoPriceValidDays = 7;

/// A paid price entered by the user becomes an offer with the highest source rank ('my_price').
Json myPriceOffer(Json obs) {
  final seen = DateTime.parse(obs['observed_at'] as String);
  final days = obs['discounted'] == true ? myPromoPriceValidDays : myPriceValidDays;
  return {
    'id': -(obs['id'] as int),
    'store_id': obs['store_id'],
    'ingredient_id': obs['ingredient_id'],
    'product_name': obs['product_name'],
    'brand': null,
    'unit': obs['unit'],
    'package_milli': obs['package_milli'],
    'price': obs['price'],
    'confidence': 'my_price',
    'fetched_at': seen.toIso8601String(),
    'valid_from': null,
    'valid_to': isoDate(seen.add(Duration(days: days))),
    'region': null,
    'promotions': <Json>[],
  };
}

/// Catalog with the user's paid prices merged into the price snapshot.
Catalog withMyPrices(Catalog cat, List<Json> myPrices) => withUserData(cat, myPrices, const []);

// ------------------------------------------------------------------------------------------ own stores

/// Stores the user typed by hand (a market stall, a local shop…). The id/code are derived from the name, so two
/// phones agree after a Google Drive sync. Ids start at 100000 — far from catalog store ids.
const customStoreIdBase = 100000;

bool isCustomStore(String? code) => code != null && code.startsWith('custom-');

Json customStore(String name, {String? osmId}) {
  var h = 7;
  for (final c in normalizeText(name).codeUnits) {
    h = (h * 31 + c) & 0x3fffffff;
  }
  final n = h % 900000;
  return {
    'id': customStoreIdBase + n,
    'code': 'custom-$n',
    'name': name.trim(),
    'brand_color': null,
    'website': null,
    'custom': true,
    'osm_id': osmId,
  };
}

/// Catalog used for every calculation: price snapshot + the user's own prices + the user's own stores.
///
/// An own store has the prices the user paid there; for every other ingredient it gets the **lowest known price**
/// from any source (own prices or the app's data), marked `estimated` so it ranks below real prices and the plan
/// shows it as an estimate.
Catalog withUserData(Catalog cat, List<Json> myPrices, List<Json> customStores) {
  if (myPrices.isEmpty && customStores.isEmpty) return cat;
  final known = {for (final s in cat.catalogJson['stores'] as List) (s as Map)['id']};
  final stores = [
    for (final s in customStores)
      if (!known.contains(s['id'])) s,
  ];
  final offers = [
    ...(cat.pricesJson['offers'] as List).cast<Map>(),
    ...myPrices.where((p) => p['store_id'] != null && p['ingredient_id'] != null).map(myPriceOffer),
  ];
  final cheapest = <int, Map>{};
  for (final o in offers) {
    final iid = o['ingredient_id'] as int;
    final unit = (o['price'] as num) / (o['package_milli'] as num);
    final best = cheapest[iid];
    if (best == null || unit < (best['price'] as num) / (best['package_milli'] as num)) cheapest[iid] = o;
  }
  var nextId = -3000000;
  final estimated = <Json>[
    for (final s in stores)
      for (final o in cheapest.values)
        {
          'id': nextId--,
          'store_id': s['id'],
          'ingredient_id': o['ingredient_id'],
          'product_name': o['product_name'],
          'brand': null,
          'unit': o['unit'],
          'package_milli': o['package_milli'],
          'price': o['price'],
          'confidence': 'estimated',
          'fetched_at': o['fetched_at'],
          'valid_from': null,
          'valid_to': null,
          'region': null,
          'promotions': <Json>[],
        },
  ];
  return Catalog(
    stores.isEmpty
        ? cat.catalogJson
        : {
            ...cat.catalogJson,
            'stores': [...cat.catalogJson['stores'] as List, ...stores],
          },
    {
      ...cat.pricesJson,
      'offers': [...offers, ...estimated],
      'store_status': {
        ...((cat.pricesJson['store_status'] as Map?) ?? {}),
        for (final s in stores) s['code']: 'manual',
      },
    },
  );
}
