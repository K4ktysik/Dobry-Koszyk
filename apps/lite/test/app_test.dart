import 'dart:convert';
import 'dart:io';

import 'package:dobry_koszyk_lite/app.dart';
import 'package:dobry_koszyk_lite/data/providers.dart';
import 'package:dobry_koszyk_lite/data/store.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(Widget, LocalStore)> app({Map<String, Object> prefs = const {}, String lang = 'en'}) async {
  SharedPreferences.setMockInitialValues({
    'cache:lite:settings': jsonEncode({'lang': lang}),
    ...prefs,
  });
  rootBundle.evict('assets/catalog/products.json');
  final store = await LocalStore.open();
  return (
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        storeProvider.overrideWithValue(store),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 12, 10)),
      ],
      child: const LiteApp(),
    ),
    store,
  );
}

/// Lets real async work (storage, asset loading) finish; tolerates spinners.
Future<void> settle(WidgetTester tester, {int rounds = 8}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

ProviderContainer containerOf(WidgetTester tester) => ProviderScope.containerOf(tester.element(find.byType(LiteApp)));

Future<void> ready(WidgetTester tester) async {
  await settle(tester);
  await tester.runAsync(() => containerOf(tester).read(genericProductsProvider.future));
  await settle(tester);
}

const receipt = '''
CARREFOUR MARKET Warszawa
NIP 9370008168
PARAGON FISKALNY
A_NAPÓJ COCA COLA 1  1szt*7,49= 7,49 A
C_PIELMIENI JANO 45  1szt*13,69= 13,69C
C_SIM FILET Z KURCZ  1,035kg*27,49= 28,45 C
SUMA PLN  49,63
2026-12-01
''';

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1080, 2400);
    view.devicePixelRatio = 2.5;
  });

  testWidgets('receipt → review → purchase in history, products in the pantry with expiry dates', (tester) async {
    final (w, store) = await app();
    await tester.pumpWidget(w);
    await ready(tester);
    await tester.tap(find.text('Receipts'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('scan-receipt')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('receipt-text')), receipt);
    await tester.tap(find.byKey(const Key('receipt-recognize')));
    await settle(tester);
    expect(find.textContaining('add up to the receipt total'), findsOneWidget);
    expect(find.text('Carrefour'), findsWidgets); // store detected
    await tester.tap(find.byKey(const Key('receipt-save')));
    await settle(tester);

    final c = containerOf(tester);
    final p = c.read(purchasesProvider).single;
    expect((p['store'], p['date'], p['total_grosze']), ('carrefour', '2026-12-01', 4963));
    expect((p['lines'] as List).map((l) => l['ref']), ['g:cola', 'g:pelmeni', 'g:chicken_breast']);
    final chicken = (p['lines'] as List).last as Map;
    expect((chicken['per'], chicken['qty_milli']), ('kg', 1035));
    final pantry = c.read(pantryProvider);
    expect(pantry.map((i) => i['name']), containsAll(['Cola', 'Pelmeni']));
    expect(pantry.firstWhere((i) => i['name'] == 'Pelmeni')['location'], 'freezer');
    expect(pantry.firstWhere((i) => i['name'] == 'Pelmeni')['expires_on'], '2027-03-01'); // frozen: +90 days
    expect(c.read(receiptNamesProvider), hasLength(3)); // remembered for the next receipt
    expect(find.text('Carrefour'), findsOneWidget); // in the receipts list
    expect(store.read('purchases'), isNotNull);
  });

  testWidgets('shopping list: estimate from your prices, finish shopping → purchase + pantry', (tester) async {
    final (w, _) = await app(
      prefs: {
        'cache:lite:purchases': jsonEncode({
          'items': [
            {
              'id': 'p1',
              'store': 'lidl',
              'date': '2026-12-01',
              'total_grosze': 698,
              'lines': [
                {
                  'ref': 'g:cola',
                  'name': 'Cola',
                  'qty_milli': 2000,
                  'per': 'pcs',
                  'paid_grosze': 698,
                  'category': 'drinks',
                },
              ],
            },
          ],
        }),
        'cache:lite:list': jsonEncode({
          'items': [
            {'id': 'l1', 'ref': 'g:cola', 'name': 'Cola', 'qty_milli': 3000, 'per': 'pcs', 'checked': false},
            {'id': 'l2', 'ref': 'g:pelmeni', 'name': 'Pelmeni', 'qty_milli': 1000, 'per': 'pcs', 'checked': false},
          ],
        }),
      },
    );
    await tester.pumpWidget(w);
    await ready(tester);
    await tester.tap(find.text('Shopping'));
    await settle(tester);
    expect(find.byKey(const Key('estimate-lidl')), findsOneWidget);
    expect(find.text('≈ 10.47\u00a0zł'), findsOneWidget); // 3 × 3,49
    expect(find.textContaining('(1 of 2 priced)'), findsOneWidget);
    expect(find.textContaining('last 3.49\u00a0zł (Lidl)'), findsOneWidget);

    await tester.tap(find.text('Cola'));
    await tester.tap(find.text('Pelmeni'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('finish-shopping')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('paid-l2')), '12,99');
    await tester.tap(find.byKey(const Key('finish-save')));
    await settle(tester);

    final c = containerOf(tester);
    expect(c.read(listProvider), isEmpty);
    final p = c.read(purchasesProvider).firstWhere((p) => p['id'] != 'p1');
    expect((p['store'], p['source'], p['total_grosze']), ('lidl', 'list', 1299)); // only typed prices are saved
    expect(c.read(pantryProvider).map((i) => i['name']), unorderedEquals(['Cola', 'Pelmeni']));
  });

  testWidgets('minimum stock: using the last item puts the product on the shopping list', (tester) async {
    final (w, _) = await app(
      prefs: {
        'cache:lite:pantry': jsonEncode({
          'items': [
            {
              'id': 'i1',
              'ref': 'g:cola',
              'name': 'Cola',
              'qty_milli': 1000,
              'per': 'pcs',
              'location': 'cupboard',
              'expires_on': '2026-12-13',
            },
          ],
        }),
        'cache:lite:rules': jsonEncode({
          'map': {
            'g:cola': {'min_milli': 1000, 'name': 'Cola', 'per': 'pcs'},
          },
        }),
      },
    );
    await tester.pumpWidget(w);
    await ready(tester);
    expect(find.textContaining('1 days left'), findsOneWidget);
    await tester.tap(find.byKey(const Key('used-i1')));
    await settle(tester);
    final c = containerOf(tester);
    expect(c.read(pantryProvider), isEmpty);
    expect(c.read(eventsProvider).single['kind'], 'used');
    final item = c.read(listProvider).single;
    expect((item['ref'], item['auto'], item['qty_milli']), ('g:cola', true, 1000));
  });

  testWidgets('language: choosing one in settings switches the interface at once', (tester) async {
    final (w, _) = await app(lang: 'pl');
    await tester.pumpWidget(w);
    await ready(tester);
    expect(find.text('Zapasy'), findsWidgets);
    await containerOf(tester).read(settingsProvider.notifier).patch({'lang': 'ru'});
    await settle(tester);
    expect(find.text('Запасы'), findsWidgets);
    expect(find.text('Zapasy'), findsNothing);
    await containerOf(tester).read(settingsProvider.notifier).patch({'lang': 'en'});
    await settle(tester);
    expect(find.text('Pantry'), findsWidgets);
  });

  test('installed over the full app: pantry, prices, products, stores and receipt names are taken over once', () async {
    SharedPreferences.setMockInitialValues({
      'cache:local:pantry': jsonEncode({
        'items': [
          {
            'name': 'Mleko',
            'quantity': 2,
            'unit': 'pcs',
            'storage': 'fridge',
            'expires_on': '2026-12-20',
            'category': 'dairy',
          },
          {'name': 'Mąka', 'quantity': 500, 'unit': 'g', 'storage': 'cupboard'},
        ],
      }),
      'cache:local:my_prices': jsonEncode({
        'items': [
          {
            'product_ref': 'g:cola',
            'product_title': 'Cola',
            'store_code': 'lidl',
            'observed_at': '2026-12-01T10:00:00Z',
            'package_count': 2,
            'total_grosze': 698,
          },
          {
            'product_ref': 'i:2',
            'product_title': 'Mleko',
            'store_code': 'lidl',
            'observed_at': '2026-12-01T11:00:00Z',
            'total_grosze': 349,
          },
          {
            'product_ref': 'g:pelmeni',
            'store_code': 'custom-1',
            'observed_at': '2026-12-02T10:00:00Z',
            'total_grosze': 1369,
          },
        ],
      }),
      'cache:local:my_products': jsonEncode({
        'items': [
          {'id': 'u1', 'name': 'Jogurt', 'unit': 'g', 'category': 'dairy', 'ingredient_id': 5},
        ],
      }),
      'cache:local:custom_stores': jsonEncode({
        'items': [
          {'id': 100001, 'code': 'custom-1', 'name': 'Bazar'},
        ],
      }),
      'cache:local:receipt_names': jsonEncode({
        'map': {'mleko uht': 2},
        'products': {'pielmieni jano': 'g:pelmeni'},
      }),
    });
    final store = await LocalStore.open();
    final generic = ((jsonDecode(File('assets/catalog/products.json').readAsStringSync()) as Map)['items'] as List)
        .cast<Map<String, dynamic>>();
    expect(await store.migrateFromFullApp(generic), isTrue);
    final purchases = store.items('purchases');
    expect(
      purchases.map((p) => (p['store'], p['date'], p['total_grosze'])),
      unorderedEquals([('lidl', '2026-12-01', 1047), ('custom-1', '2026-12-02', 1369)]),
    );
    final lidl = purchases.firstWhere((p) => p['store'] == 'lidl');
    expect((lidl['lines'] as List).map((l) => (l['ref'], l['qty_milli'], l['category'])), [
      ('g:cola', 2000, 'drinks'),
      (null, 1000, 'other'),
    ]);
    expect(store.items('pantry').map((i) => (i['name'], i['qty_milli'], i['per'], i['location'])), [
      ('Mleko', 2000, 'pcs', 'fridge'),
      ('Mąka', 500, 'kg', 'cupboard'),
    ]);
    expect(store.items('my_products').single.containsKey('ingredient_id'), isFalse);
    expect(store.items('custom_stores').single, {'code': 'custom-1', 'name': 'Bazar'});
    expect(store.read('receipt_names'), {
      'map': {'pielmieni jano': 'g:pelmeni'},
    });
    expect(await store.migrateFromFullApp(generic), isFalse); // only once
  });

  test('backup file: export, fresh install, import', () async {
    SharedPreferences.setMockInitialValues({
      'cache:lite:pantry': jsonEncode({
        'items': [
          {'id': 'a', 'name': 'Mleko'},
        ],
      }),
      'cache:lite:cards': jsonEncode({
        'items': [
          {'id': 'c', 'name': 'Lidl Plus', 'code': '123'},
        ],
      }),
    });
    final file = (await LocalStore.open()).exportAll();
    SharedPreferences.setMockInitialValues({});
    final fresh = await LocalStore.open();
    expect(await fresh.importAll(file), 2);
    expect(fresh.items('cards').single['name'], 'Lidl Plus');
    expect(() => fresh.importAll('{"app": "other"}'), throwsFormatException);
  });
}
