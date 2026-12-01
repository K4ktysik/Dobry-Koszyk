import 'dart:convert';

import 'package:dobry_koszyk/core/storage.dart';
import 'package:dobry_koszyk/data/local_store.dart';
import 'package:dobry_koszyk/data/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('excluding a product after onboarding replaces only the meals that need it', () async {
    final p = LocalStore.defaultProfile('pl');
    (p['preferences'] as Map)
      ..['onboarding_completed'] = true
      ..['meal_types'] = ['lunch', 'dinner']
      ..['plan_days'] = [0, 1, 2, 3]
      ..['cook_days'] = [0, 1, 2, 3];
    p['stores'] = ['biedronka', 'lidl', 'kaufland'];
    p['equipment'] = ['electric_stove', 'oven', 'fridge'];
    p['members'] = [
      ...(p['members'] as List),
      {...(p['members'] as List).first as Map, 'id': 2, 'name': 'Ola'},
    ];
    SharedPreferences.setMockInitialValues({'cache:local:profile': jsonEncode(p)});
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [cacheProvider.overrideWithValue(await LocalCache.open())],
    );
    addTearDown(c.dispose);
    final cat = await c.read(catalogProvider.future);
    await c.read(sessionProvider.future);
    final plan = await c.read(planProvider.notifier).generate();
    final items = (plan['items'] as List).cast<Map>();

    // Pick a required ingredient of the first meal, then exclude it.
    final first = cat.recipes[items.first['recipe_id']]!;
    final target = cat.ingredients[first.ingredients.firstWhere((ri) => !ri.optional).ingredientId]!;
    bool needs(Map i) =>
        cat.recipes[i['recipe_id']]!.ingredients.any((ri) => !ri.optional && ri.ingredientId == target.id);
    final affected = items.where(needs).map((i) => i['id']).toSet();
    final keep = {for (final i in items.where((i) => !needs(i))) '${i['day']}|${i['meal_type']}': i['recipe_id']};

    await c.read(sessionProvider.notifier).setExcluded(target.code, true);
    final members = ((await c.read(sessionProvider.future))['members'] as List).cast<Map>();
    expect(members.every((m) => (m['excluded_ingredients'] as List).contains(target.code)), isTrue); // whole household
    expect(await c.read(planProvider.notifier).itemsWithExcluded(), unorderedEquals(affected));

    final replaced = await c.read(planProvider.notifier).applyExclusions();
    expect(replaced, affected.length);
    final after = (c.read(planProvider).value!['items'] as List).cast<Map>();
    expect(after.where(needs), isEmpty); // nothing with the excluded product any more
    for (final i in after) {
      final k = '${i['day']}|${i['meal_type']}';
      if (keep.containsKey(k)) expect(i['recipe_id'], keep[k], reason: 'unaffected meals stay');
    }
    expect(await c.read(planProvider.notifier).itemsWithExcluded(), isEmpty);
    final list = c.read(shoppingProvider).value ?? await c.read(shoppingProvider.future);
    expect((list!['items'] as List).cast<Map>().where((i) => i['ingredient_id'] == target.id), isEmpty);

    // Allowing it again is possible; nothing to replace then.
    await c.read(sessionProvider.notifier).setExcluded(target.code, false);
    expect(await c.read(planProvider.notifier).itemsWithExcluded(), isEmpty);
  });
}
