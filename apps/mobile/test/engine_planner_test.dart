import 'dart:convert';
import 'dart:io';

import 'package:dobry_koszyk/data/local_services.dart';
import 'package:dobry_koszyk/engine/catalog.dart';
import 'package:dobry_koszyk/engine/plan_service.dart';
import 'package:dobry_koszyk/engine/planner.dart';
import 'package:flutter_test/flutter_test.dart';

final cat = Catalog(
  jsonDecode(File('assets/catalog/catalog.json').readAsStringSync()) as Map<String, dynamic>,
  jsonDecode(File('assets/catalog/prices.json').readAsStringSync()) as Map<String, dynamic>,
);

/// Fixed "today" inside the demo promotion window of the bundled snapshot.
final today = DateTime.parse(cat.pricesJson['as_of'] as String).toUtc();

Map<String, dynamic> profile({
  List<String> meals = const ['lunch'],
  List<int> days = const [0, 1, 2],
  String mode = 'cheapest',
  String diet = 'none',
  List<String> stores = const ['biedronka', 'lidl', 'kaufland'],
  List<String> equipment = const ['electric_stove', 'oven', 'fridge'],
  int? budget,
  bool allowOver = false,
  List<Map<String, dynamic>>? members,
  int maxStores = 3,
}) => {
  'preferences': {
    'diet_type': diet,
    'diet_preferences': <String>[],
    'cooking_styles': <String>[],
    'meal_types': meals,
    'plan_days': days,
    'cook_days': days,
    'max_total_minutes': null,
    'optimization_mode': mode,
    'max_stores': maxStores,
    'allow_over_budget': allowOver,
  },
  'members':
      members ??
      [
        {
          'name': 'Ja',
          'age_group': 'adult',
          'portion_pct': 100,
          'allergens': <String>[],
          'avoid_traces': true,
          'excluded_ingredients': <String>[],
          'custom_allergens': <String>[],
          'preferences': <String>[],
        },
      ],
  'equipment': equipment,
  'stores': stores,
  'loyalty_programs': <Map>[],
  'budget': budget == null ? null : {'amount_grosze': budget, 'period': 'week'},
  'nutrition_goal': null,
};

PlanOutput run(Map<String, dynamic> prof, {List<Map> pantry = const [], String? mode}) {
  final ctx = PlanContext(cat, prof, pantry, today, 'pl', modeOverride: mode);
  return generateLocalPlan(ctx, weekStart: defaultWeekStart(today));
}

Set<String> codesOf(PlanOutput out, int itemIdx) {
  final rid = (out.plan['items'] as List)[itemIdx]['recipe_id'] as int;
  return {
    for (final ri in cat.recipes[rid]!.ingredients)
      if (!ri.optional) cat.ingredients[ri.ingredientId]!.code,
  };
}

void checkMath(PlanOutput out) {
  final s = out.plan['summary'] as Map;
  final items = (out.shoppingList['items'] as List).cast<Map>().where((i) => i['is_manual'] != true).toList();
  expect(s['basket_total_grosze'], items.fold<int>(0, (a, i) => a + (i['final_total_grosze'] as int)));
  expect(s['basket_regular_grosze'], items.fold<int>(0, (a, i) => a + (i['regular_total_grosze'] as int)));
  expect(s['promo_savings_grosze'], (s['basket_regular_grosze'] as int) - (s['basket_total_grosze'] as int));
  expect((s['used_ingredients_cost_grosze'] as int) + (s['leftover_value_grosze'] as int), s['basket_total_grosze']);
  for (final i in items) {
    expect(
      (i['package_quantity'] as num) * (i['package_count'] as int) + 1e-9,
      greaterThanOrEqualTo(i['quantity_needed'] as num),
    );
  }
  if (s['budget_grosze'] != null) {
    expect(s['budget_remaining_grosze'], (s['budget_grosze'] as int) - (s['basket_total_grosze'] as int));
  }
}

void main() {
  test('full week, 3 meals, finishes quickly with variety and correct math', () {
    final sw = Stopwatch()..start();
    final out = run(
      profile(meals: ['breakfast', 'lunch', 'dinner'], days: [0, 1, 2, 3, 4, 5, 6], mode: 'balanced', budget: 20000),
    );
    sw.stop();
    final items = out.plan['items'] as List;
    expect(items, hasLength(21));
    final counts = <int, int>{};
    for (final i in items) {
      counts[i['recipe_id'] as int] = (counts[i['recipe_id'] as int] ?? 0) + 1;
    }
    expect(counts.values.every((c) => c <= 2), isTrue, reason: 'repeat cap');
    expect(out.plan['summary']['basket_total_grosze'], lessThanOrEqualTo(20000));
    expect(out.plan['summary']['demo_prices'], isTrue);
    expect(sw.elapsed.inSeconds, lessThan(8));
    checkMath(out);
  });

  test('vegan plan contains no animal products', () {
    final out = run(profile(diet: 'vegan', meals: ['breakfast', 'lunch', 'dinner']));
    for (var i = 0; i < (out.plan['items'] as List).length; i++) {
      for (final code in codesOf(out, i)) {
        final f = cat.ingredientsByCode[code]!.flags;
        expect(
          f.intersection({'contains_meat', 'contains_fish', 'contains_dairy', 'contains_egg', 'contains_honey'}),
          isEmpty,
          reason: code,
        );
      }
    }
  });

  test('multiple allergies are strictly excluded (incl. traces)', () {
    final allergic = [
      {
        'name': 'A',
        'age_group': 'adult',
        'portion_pct': 100,
        'allergens': ['milk', 'gluten', 'eggs'],
        'avoid_traces': true,
        'excluded_ingredients': <String>[],
        'custom_allergens': <String>[],
        'preferences': <String>[],
      },
    ];
    final out = run(profile(meals: ['breakfast', 'lunch', 'dinner'], members: allergic));
    expect(out.plan['items'], hasLength(9));
    for (var i = 0; i < (out.plan['items'] as List).length; i++) {
      for (final code in codesOf(out, i)) {
        expect(
          cat.ingredientsByCode[code]!.allergens.keys.toSet().intersection({'milk', 'gluten', 'eggs'}),
          isEmpty,
          reason: code,
        );
      }
    }
  });

  test('no oven: oven recipes only with a verified alternative', () {
    final out = run(profile(equipment: ['gas_stove', 'fridge'], meals: ['lunch', 'dinner'], days: [0, 1, 2, 3, 4]));
    for (final i in (out.plan['items'] as List).cast<Map>()) {
      final eq = cat.recipes[i['recipe_id']]!.equipment.map((e) => e.code);
      expect(!eq.contains('oven') || (i['notes'] as Map).containsKey('alternatives'), isTrue);
    }
  });

  test('budget too low is explained, never relaxed', () {
    expect(
      () => run(profile(meals: ['breakfast', 'lunch', 'dinner'], days: [0, 1, 2, 3, 4, 5, 6], budget: 500)),
      throwsA(
        isA<PlanningException>()
            .having((e) => e.code, 'code', 'budget_too_low')
            .having((e) => e.details!['min_cost_grosze'] as int, 'min', greaterThan(500)),
      ),
    );
  });

  test('over budget only with explicit consent', () {
    final out = run(profile(budget: 500, allowOver: true));
    expect(out.plan['summary']['over_budget'], isTrue);
  });

  test('pantry stock used, expired stock ignored, unknown quantity not infinite', () {
    Map pantryItem(String code, num qty, {String? expires, bool known = true}) => {
      'ingredient_id': cat.ingredientsByCode[code]!.id,
      'unit': cat.ingredientsByCode[code]!.unit,
      'quantity': known ? qty : null,
      'quantity_known': known,
      'expires_on': expires,
    };
    final realistic = [
      pantryItem('pasta', 1000),
      pantryItem('canned_tomatoes', 400),
      pantryItem('garlic', 50),
      pantryItem('olive_oil', 500),
      pantryItem('oil', 1000),
      pantryItem('salt', 1000),
    ];
    final used = run(
      profile(days: [0]),
      pantry: realistic,
      mode: 'pantry',
    );
    expect(used.plan['summary']['pantry_used'], isNotEmpty);
    final expired = run(
      profile(days: [0]),
      pantry: [pantryItem('pasta', 1000, expires: '2020-01-01')],
      mode: 'pantry',
    );
    expect(expired.plan['summary']['pantry_used'], isEmpty);
    final unknown = run(profile(days: [0]), pantry: [pantryItem('rice', 0, known: false)]);
    expect(unknown.plan['summary']['pantry_used'], isEmpty);
  });

  test('single store mode buys in one store; store without data is reported', () {
    final out = run(profile(meals: ['lunch', 'dinner']), mode: 'single_store');
    expect((out.plan['summary']['stores'] as List), hasLength(1));
    expect(
      () => run(profile(stores: ['netto'])),
      throwsA(isA<PlanningException>().having((e) => e.code, 'code', 'no_price_data')),
    );
  });

  test('family portions scale the basket', () {
    Map<String, dynamic> m(String n, int pct) => {
      'name': n,
      'age_group': 'adult',
      'portion_pct': pct,
      'allergens': <String>[],
      'avoid_traces': true,
      'excluded_ingredients': <String>[],
      'custom_allergens': <String>[],
      'preferences': <String>[],
    };
    final out = run(profile(members: [m('A', 100), m('B', 100), m('Kid', 60)]));
    expect((out.plan['items'] as List).first['portions_pct'], 260);
    checkMath(out);
  });

  group('own stores typed by hand', () {
    final bazar = customStore('Bazar na Kole');

    test('stable id from the name; the planner shops there with own prices and the lowest known prices', () {
      expect(customStore('  bazar na kole ')['id'], bazar['id']); // same store on every phone
      expect(isCustomStore(bazar['code'] as String), isTrue);
      final butter = cat.ingredientsByCode['butter']!;
      final own = {
        'id': 1,
        'ingredient_id': butter.id,
        'store_id': bazar['id'],
        'store_code': bazar['code'],
        'product_name': 'Masło od pani Basi',
        'unit': 'g',
        'package_milli': 200000,
        'price': 450,
        'discounted': false,
        'observed_at': today.toIso8601String(),
      };
      final c = withUserData(cat, [own], [bazar]);
      final storeId = bazar['id'] as int;
      expect(c.storesByCode[bazar['code']]?.name, 'Bazar na Kole');
      expect(c.storeStatus(bazar['code'] as String), 'manual');
      final atBazar = (c.pricesJson['offers'] as List).cast<Map>().where((o) => o['store_id'] == storeId).toList();
      // every ingredient with any known price is available there
      expect(atBazar.map((o) => o['ingredient_id']).toSet().length, greaterThanOrEqualTo(100));
      // the estimate is the cheapest unit price across all stores and sources
      final milk = cat.ingredientsByCode['milk']!;
      double unit(Map o) => (o['price'] as num) / (o['package_milli'] as num);
      final cheapestMilk = (cat.pricesJson['offers'] as List)
          .cast<Map>()
          .where((o) => o['ingredient_id'] == milk.id)
          .map(unit)
          .reduce((a, b) => a < b ? a : b);
      final est = atBazar.firstWhere((o) => o['ingredient_id'] == milk.id);
      expect((est['confidence'], unit(est)), ('estimated', cheapestMilk));

      final out = generateLocalPlan(
        PlanContext(c, profile(stores: [bazar['code'] as String], maxStores: 1), const [], today, 'pl'),
        weekStart: defaultWeekStart(today),
      );
      final items = (out.shoppingList['items'] as List).cast<Map>();
      expect(items, isNotEmpty);
      expect(items.every((i) => (i['store'] as Map)['code'] == bazar['code']), isTrue);
      final b = items.where((i) => i['ingredient_id'] == butter.id);
      if (b.isNotEmpty) expect(b.first['price_confidence'], 'my_price'); // own price beats the estimate
    });
  });

  group('my paid prices', () {
    Map<String, dynamic> obsFor(Map item, {required DateTime seen, bool promo = false, int price = 1}) => {
      'id': 1,
      'ingredient_id': item['ingredient_id'],
      'store_id': cat.storesByCode[(item['store'] as Map)['code']]!.id,
      'product_name': 'MOJA CENA',
      'unit': item['unit'],
      'package_milli': ((item['package_quantity'] as num) * 1000).round(),
      'price': price,
      'discounted': promo,
      'observed_at': seen.toIso8601String(),
    };

    PlanOutput runWith(Catalog c) =>
        generateLocalPlan(PlanContext(c, profile(), const [], today, 'pl'), weekStart: defaultWeekStart(today));

    test('own price beats every other source in that store and is used in the basket', () {
      final first = (run(profile()).shoppingList['items'] as List).cast<Map>().first;
      final out = runWith(withMyPrices(cat, [obsFor(first, seen: today)]));
      final items = (out.shoppingList['items'] as List).cast<Map>().where(
        (i) => i['ingredient_id'] == first['ingredient_id'],
      );
      expect(items, isNotEmpty);
      expect(items.every((i) => i['price_confidence'] == 'my_price'), isTrue);
      expect(items.first['final_total_grosze'], items.first['package_count']);
      expect(out.plan['summary']['my_price_pct'], greaterThanOrEqualTo(0));
      checkMath(out);
    });

    test('promotional own price expires after 7 days, regular after 120 days', () {
      final first = (run(profile()).shoppingList['items'] as List).cast<Map>().first;
      Iterable<Map> mine(Catalog c) =>
          (runWith(c).shoppingList['items'] as List).cast<Map>().where((i) => i['price_confidence'] == 'my_price');
      expect(
        mine(withMyPrices(cat, [obsFor(first, seen: today.subtract(const Duration(days: 3)), promo: true)])),
        isNotEmpty,
      );
      expect(
        mine(withMyPrices(cat, [obsFor(first, seen: today.subtract(const Duration(days: 10)), promo: true)])),
        isEmpty,
      );
      expect(mine(withMyPrices(cat, [obsFor(first, seen: today.subtract(const Duration(days: 100)))])), isNotEmpty);
      expect(mine(withMyPrices(cat, [obsFor(first, seen: today.subtract(const Duration(days: 130)))])), isEmpty);
    });
  });
}
