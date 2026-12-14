import 'dart:convert';

import 'package:dobry_koszyk/app.dart';
import 'package:dobry_koszyk/core/storage.dart';
import 'package:dobry_koszyk/data/local_store.dart';
import 'package:dobry_koszyk/data/providers.dart';
import 'package:dobry_koszyk/design/badges.dart';
import 'package:dobry_koszyk/design/cards.dart';
import 'package:dobry_koszyk/engine/receipt.dart' show parseReceipt;
import 'package:dobry_koszyk/features/recipe/recipe_screen.dart';
import 'package:dobry_koszyk/l10n/generated/app_localizations.dart';
import 'package:dobry_koszyk/router.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show CustomScrollView, Icons, Key, Locale, Scrollable, SegmentedButton, Size, TextField;
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// No network anywhere in these tests: the app must work fully offline.
Future<ProviderScope> scope({
  Map<String, Object> local = const {},
  String? lang = 'pl',
  Map<String, Handler> routes = const {},
}) async {
  SharedPreferences.setMockInitialValues({
    'settings:lang': ?lang,
    for (final e in local.entries) 'cache:local:${e.key}': jsonEncode(e.value),
  });
  final cache = await LocalCache.open();
  // An asset load started by a previous test's fake-async zone could stay pending in the shared cache forever.
  for (final a in ['catalog.json', 'prices.json', 'products.json']) {
    rootBundle.evict('assets/catalog/$a');
  }
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [
      cacheProvider.overrideWithValue(cache),
      apiProvider.overrideWithValue(fakeApi(FakeAdapter(Map.of(routes)))), // anything else would 404
    ],
    child: const DobryKoszykApp(),
  );
}

Map<String, dynamic> readyProfile() {
  final p = LocalStore.defaultProfile('pl');
  (p['preferences'] as Map)
    ..['onboarding_completed'] = true
    ..['meal_types'] = ['lunch']
    ..['plan_days'] = [0, 1, 2]
    ..['cook_days'] = [0, 1, 2];
  p['stores'] = ['biedronka', 'lidl', 'kaufland'];
  p['equipment'] = ['electric_stove', 'oven', 'fridge'];
  p['budget'] = {'amount_grosze': 20000, 'period': 'week'};
  return p;
}

/// Like pumpAndSettle, but lets real async work (storage, providers) finish and tolerates spinners.
Future<void> settle(WidgetTester tester, {int rounds = 8}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('first launch starts onboarding offline, no account needed', (tester) async {
    await tester.pumpWidget(await scope());
    await tester.pumpAndSettle();
    expect(find.text('Krok 1 z 15'), findsOneWidget);
    expect(find.text('Język i lokalizacja'), findsOneWidget);
  });

  testWidgets('first launch on a Russian phone: the language step shows Russian selected, not Polish', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('ru')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(await scope(lang: null));
    await tester.pumpAndSettle();
    expect(find.text('Шаг 1 из 15'), findsOneWidget);
    expect(tester.widget<SegmentedButton<String>>(find.byType(SegmentedButton<String>)).selected, {'ru'});
    await tester.tap(find.text('Polski'));
    await tester.pumpAndSettle();
    expect(find.text('Krok 1 z 15'), findsOneWidget); // switches at once
  });

  testWidgets('onboarding resumes at the saved step', (tester) async {
    final p = LocalStore.defaultProfile('pl');
    (p['preferences'] as Map)['onboarding_step'] = 3;
    await tester.pumpWidget(await scope(local: {'profile': p}));
    await tester.pumpAndSettle();
    expect(find.text('Krok 4 z 15'), findsOneWidget);
    expect(find.text('Które posiłki planujemy?'), findsOneWidget);
  });

  testWidgets('menu screen shows a saved plan with budget and demo badge', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await scope(local: {'profile': readyProfile(), 'plan': planFixture()}));
    await tester.pumpAndSettle();
    expect(find.byType(RecipeCard), findsOneWidget);
    expect(find.text('Spaghetti bolognese'), findsOneWidget);
    expect(find.byType(DemoBadge), findsWidgets);
    expect(find.textContaining('92,79'), findsWidgets);
    expect(find.textContaining('107,21'), findsWidgets);
  });

  testWidgets('no plan yet → offer to build one (English)', (tester) async {
    await tester.pumpWidget(await scope(local: {'profile': readyProfile()}, lang: 'en'));
    await tester.pumpAndSettle();
    expect(find.text('No menu yet'), findsOneWidget);
    expect(find.text('Build my menu'), findsOneWidget);
  });

  testWidgets('generates a plan on the device without any server', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await scope(local: {'profile': readyProfile()}));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ułóż menu'));
    // The plan is computed in a background isolate in real time: poll until it is done.
    for (var i = 0; i < 240 && find.text('Zobacz menu').evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 250)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Zobacz menu'), findsOneWidget);
    await tester.tap(find.text('Zobacz menu'));
    await tester.pumpAndSettle();
    expect(find.byType(RecipeCard), findsWidgets);
    expect(find.text('Obliczono na telefonie'), findsOneWidget);
  });

  testWidgets('pages through the bundled recipes without a server', (tester) async {
    await tester.pumpWidget(await scope(local: {'profile': readyProfile()}, lang: 'en'));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(DobryKoszykApp)));
    final catalog = await tester.runAsync(() {
      rootBundle.evict('assets/catalog/catalog.json');
      rootBundle.evict('assets/catalog/prices.json');
      return container.read(catalogProvider.future);
    });
    expect(catalog?.recipes.length, 1103);
    container.read(routerProvider).go('/recipes');
    await tester.pump();
    for (var i = 0; i < 20 && find.text('Next').evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Next'), findsOneWidget);
    final before = find.byType(RecipeImage).evaluate().first.widget as RecipeImage;
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    final after = find.byType(RecipeImage).evaluate().first.widget as RecipeImage;
    expect(after.code, isNot(before.code));
    await tester.tap(find.text('Previous'));
    await tester.pumpAndSettle();
    final restored = find.byType(RecipeImage).evaluate().first.widget as RecipeImage;
    expect(restored.code, before.code);
  });

  testWidgets('recipes not yet reviewed by the editors are labelled as such', (tester) async {
    await tester.pumpWidget(await scope(local: {'profile': readyProfile()}, lang: 'en'));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(DobryKoszykApp)));
    final catalog = await tester.runAsync(() => container.read(catalogProvider.future));
    final recipes = (catalog!.catalogJson['recipes'] as List).cast<Map>();
    final draft = recipes.firstWhere((r) => r['verified'] == false)['id'];
    final own = recipes.firstWhere((r) => r['verified'] == true)['id'];
    Finder screen(Object id) => find.byWidgetPredicate((w) => w is RecipeScreen && w.id == id);
    Future<void> open(Object id) async {
      container.read(routerProvider).go('/recipes/$id');
      final loaded = find.descendant(of: screen(id), matching: find.byType(CustomScrollView));
      for (var i = 0; i < 60 && loaded.evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(loaded, findsOneWidget);
    }

    await open(draft);
    await tester.scrollUntilVisible(
      find.textContaining('not yet reviewed'),
      200,
      scrollable: find.descendant(of: find.byType(RecipeScreen), matching: find.byType(Scrollable)).first,
    );
    expect(find.textContaining('not yet reviewed'), findsOneWidget);
    await open(own);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.descendant(of: screen(own), matching: find.text('Equipment')),
      200,
      scrollable: find.descendant(of: screen(own), matching: find.byType(Scrollable)).first,
    );
    expect(find.descendant(of: screen(own), matching: find.textContaining('not yet reviewed')), findsNothing);
  });

  testWidgets('receipt text → reviewed lines → saved as own prices, names remembered', (tester) async {
    await tester.pumpWidget(await scope(local: {'profile': readyProfile()}, lang: 'en'));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(DobryKoszykApp)));
    await tester.runAsync(() => container.read(catalogProvider.future));
    await tester.runAsync(() => container.read(userCatalogProvider.future));
    await tester.runAsync(() => container.read(genericProductsProvider.future));
    container.read(routerProvider).push('/receipt');
    await settle(tester);
    expect(find.textContaining('Android and iOS'), findsOneWidget); // no camera OCR in tests/web → paste
    await tester.enterText(find.byKey(const Key('receipt-text')), receiptSample);
    await tester.ensureVisible(find.text('Recognise'));
    await tester.tap(find.text('Recognise'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.textContaining('add up to the receipt total'), findsOneWidget);
    expect(find.text('Milk 2%'), findsOneWidget);
    // The paper bag is in the product catalog now (household), not an unknown line.
    await tester.scrollUntilVisible(find.text('Shopping bag'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('Shopping bag'), findsOneWidget);
    await tester.tap(find.byKey(const Key('receipt-save')));
    await tester.pumpAndSettle();
    expect(find.text('Help others with prices?'), findsOneWidget); // asked once, before the first shared price
    await tester.tap(find.text('Share'));
    for (var i = 0; i < 40 && container.read(outboxProvider).length < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    final saved = container.read(myPricesProvider);
    expect(saved, hasLength(5));
    expect(saved.where((p) => p['ingredient_id'] != null), hasLength(4)); // the bag is not a recipe ingredient
    expect(saved.firstWhere((p) => p['product_name'] == 'Torba papierowa')['product_ref'], 'g:torba');
    expect(saved.every((p) => p['source'] == 'receipt' && p['store_code'] == 'biedronka'), isTrue);
    final milk = saved.firstWhere((p) => p['product_name'] == 'Mleko UHT 3,2% 1L');
    expect((milk['price'], milk['package_milli'], milk['observed_at']), (349, 1000000, '2026-11-28T12:00:00.000Z'));
    final butter = saved.firstWhere((p) => p['product_name'] == 'Masło Ekstra 200g');
    expect((butter['price'], butter['discounted']), (599, true));
    // remembered: ingredients by id, catalog/own products by reference (eggs "z wolnego wybiegu" → generic eggs M10)
    expect(container.read(receiptNamesProvider).length + container.read(receiptProductNamesProvider).length, 5);
    // Consent given → queued for the server (the fake server is unreachable, so they stay queued for later).
    final queued = container.read(outboxProvider);
    expect(queued, hasLength(5));
    expect(queued.firstWhere((q) => q['generic_code'] == 'torba').containsKey('ingredient_code'), isFalse);
    expect(queued.first.keys, isNot(contains('device_id'))); // the install id travels once per batch, not per item
    expect(queued.map((q) => q['ingredient_code']), containsAll(['milk', 'banana', 'butter', 'eggs']));
    expect(queued.firstWhere((q) => q['ingredient_code'] == 'butter')['discounted'], isTrue);

    // The whole receipt is also recorded as a purchase → spending report (free outside Telegram).
    final purchase = container.read(purchasesProvider).single;
    expect((purchase['date'], purchase['store_code']), ('2026-11-28', 'biedronka'));
    expect(purchase['total_grosze'], parseReceipt(receiptSample).totalGrosze);
    container.read(routerProvider).push('/spending');
    await settle(tester);
    expect(find.text('Spending'), findsWidgets);
    expect(find.byKey(const Key('month-total')), findsOneWidget);
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('Biedronka'), findsWidgets);
  });

  testWidgets('adding a product with its price: store, discount, loyalty card; no sharing without consent', (
    tester,
  ) async {
    await tester.pumpWidget(await scope(local: {'profile': readyProfile()}, lang: 'en'));
    await settle(tester);
    final container = ProviderScope.containerOf(tester.element(find.byType(DobryKoszykApp)));
    await tester.runAsync(() => container.read(catalogProvider.future));
    await tester.runAsync(() => container.read(genericProductsProvider.future));
    container.read(routerProvider).go('/pantry');
    await settle(tester);
    await tester.tap(find.byIcon(Icons.add).first);
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'masło');
    await settle(tester);
    await tester.tap(find.text('Butter').first);
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Amount'), '200');
    await tester.tap(find.byKey(const Key('add-price-toggle')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('price-amount')), '5,99');
    await tester.tap(find.text('Store').last);
    await settle(tester);
    await tester.tap(find.text('Lidl').last);
    await settle(tester);
    await tester.ensureVisible(find.text('Discounted price'));
    await tester.tap(find.text('Discounted price'));
    await settle(tester);
    await tester.ensureVisible(find.widgetWithText(TextField, 'Regular price, if you know it (PLN)'));
    await tester.enterText(find.widgetWithText(TextField, 'Regular price, if you know it (PLN)'), '7,99');
    await tester.ensureVisible(find.text('With a loyalty card'));
    await tester.tap(find.text('With a loyalty card'));
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('pantry-save')));
    await tester.tap(find.byKey(const Key('pantry-save')));
    await settle(tester);
    await tester.tap(find.text('Not now'));
    for (var i = 0; i < 40 && container.read(myPricesProvider).isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    final p = container.read(myPricesProvider).single;
    expect(
      (p['store_code'], p['package_milli'], p['price'], p['regular_price'], p['discounted'], p['loyalty_card']),
      ('lidl', 200000, 599, 799, true, true),
    );
    expect(container.read(outboxProvider), isEmpty); // no consent → nothing queued for the server
    expect(container.read(sharingProvider)['asked'], isTrue);
  });

  testWidgets('create an own product (brand, variant, package) while adding to the pantry', (tester) async {
    await tester.pumpWidget(await scope(local: {'profile': readyProfile()}, lang: 'en'));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(DobryKoszykApp)));
    await tester.runAsync(() => container.read(catalogProvider.future));
    await tester.runAsync(() => container.read(genericProductsProvider.future));
    container.read(routerProvider).go('/pantry');
    await settle(tester);
    await tester.tap(find.byIcon(Icons.add).first);
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'Pielmieni syberyjskie');
    await settle(tester);
    await tester.tap(find.byKey(const Key('product-create')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('product-brand')), 'Jano');
    await tester.enterText(find.byKey(const Key('product-variant')), 'z wołowiną');
    await tester.enterText(find.byKey(const Key('product-qty')), '450');
    await tester.ensureVisible(find.byKey(const Key('product-save')));
    await tester.tap(find.byKey(const Key('product-save')));
    await settle(tester);
    final p = container.read(myProductsProvider).single;
    expect(
      (p['name'], p['brand'], p['variant'], p['unit'], p['package_milli']),
      ('Pielmieni syberyjskie', 'Jano', 'z wołowiną', 'g', 450000),
    );
    expect(p['aliases'], contains('Pielmieni syberyjskie'));
    // the new product is now chosen in the sheet, with its package as the amount
    expect(find.text('Pielmieni syberyjskie z wołowiną'), findsOneWidget);
    expect(find.widgetWithText(TextField, '450'), findsOneWidget);
  });

  testWidgets('online brand search pre-fills the product editor (brand, fat %, size, ingredient link)', (tester) async {
    await tester.pumpWidget(
      await scope(
        local: {'profile': readyProfile()},
        lang: 'en',
        routes: {
          'GET /products/search': (o) => {
            'items': [
              {
                'code': '5900820000011',
                'name': 'Mleko UHT',
                'brand': 'Łaciate',
                'variant': '3,2%',
                'unit': 'ml',
                'package_milli': 1000000,
                'category': 'dairy',
              },
            ],
            'attribution': '© Open Food Facts contributors (ODbL)',
          },
        },
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(DobryKoszykApp)));
    await tester.runAsync(() => container.read(catalogProvider.future));
    await tester.runAsync(() => container.read(genericProductsProvider.future));
    container.read(routerProvider).go('/pantry');
    await settle(tester);
    await tester.tap(find.byIcon(Icons.add).first);
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'łaciate');
    await settle(tester);
    await tester.tap(find.byKey(const Key('product-online')));
    await settle(tester);
    await tester.tap(find.text('Mleko UHT 3,2%'));
    await settle(tester);
    expect(find.widgetWithText(TextField, 'Łaciate'), findsOneWidget);
    expect(find.textContaining('Milk 2%'), findsWidgets); // suggested recipe ingredient
    await tester.ensureVisible(find.byKey(const Key('product-save')));
    await tester.tap(find.byKey(const Key('product-save')));
    await settle(tester);
    final p = container.read(myProductsProvider).single;
    expect(
      (p['name'], p['brand'], p['variant'], p['unit'], p['package_milli'], p['category']),
      ('Mleko UHT', 'Łaciate', '3,2%', 'ml', 1000000, 'dairy'),
    );
    expect(
      p['ingredient_id'],
      (await tester.runAsync(() => container.read(catalogProvider.future)))!.ingredientsByCode['milk']!.id,
    );
  });

  testWidgets('receipt from a place that is not a chain: name from the header, not added to planner stores', (
    tester,
  ) async {
    await tester.pumpWidget(await scope(local: {'profile': readyProfile()}, lang: 'en'));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(DobryKoszykApp)));
    await tester.runAsync(() => container.read(catalogProvider.future));
    await tester.runAsync(() => container.read(userCatalogProvider.future));
    await tester.runAsync(() => container.read(genericProductsProvider.future));
    container.read(routerProvider).push('/receipt');
    await settle(tester);
    await tester.enterText(find.byKey(const Key('receipt-text')), kebabReceipt);
    await tester.ensureVisible(find.text('Recognise'));
    await tester.tap(find.text('Recognise'));
    await settle(tester);
    expect(find.widgetWithText(TextField, 'ASTANA Kebab'), findsOneWidget);
    await tester.tap(find.byKey(const Key('receipt-save')));
    await settle(tester);
    await tester.tap(find.text('Not now'));
    for (var i = 0; i < 40 && container.read(myPricesProvider).isEmpty; i++) {
      await settle(tester, rounds: 1);
    }
    final store = container.read(customStoresProvider).single;
    expect(store['name'], 'ASTANA Kebab');
    expect(container.read(myPricesProvider).map((p) => (p['product_ref'], p['price'], p['store_code'])), [
      ('g:kebab', 2600, store['code']),
      ('g:oplata_opakowanie', 200, store['code']),
    ]);
    // eating out only: the kebab place does not become a planner store
    expect(
      (await tester.runAsync(() => container.read(sessionProvider.future)))!['stores'],
      isNot(contains(store['code'])),
    );
  });

  testWidgets('excluded products screen: add from search, remove with the chip', (tester) async {
    await tester.pumpWidget(await scope(local: {'profile': readyProfile()}, lang: 'en'));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(DobryKoszykApp)));
    await tester.runAsync(() => container.read(catalogProvider.future));
    container.read(routerProvider).push('/excluded');
    await settle(tester);
    expect(find.text('Excluded products (0)'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'masło');
    await settle(tester);
    await tester.tap(find.text('Butter').first);
    await settle(tester);
    expect(find.byKey(const Key('excluded-butter')), findsOneWidget);
    expect(find.text('Excluded products (1)'), findsOneWidget);
    final members = ((await tester.runAsync(() => container.read(sessionProvider.future)))!['members'] as List);
    expect(members.every((m) => (m['excluded_ingredients'] as List).contains('butter')), isTrue);
    (tester.widget(find.byKey(const Key('excluded-butter'))) as dynamic).onDeleted();
    await settle(tester);
    expect(find.byKey(const Key('excluded-butter')), findsNothing);
  });

  test('all three locales load', () async {
    for (final l in AppLocalizations.supportedLocales) {
      final t = await AppLocalizations.delegate.load(l);
      expect(t.navMenu, isNotEmpty);
      expect(t.obStepOf('1', '15'), contains('15'));
    }
  });
}

// Synthetic receipt in the Biedronka print layout (not a real purchase).
const receiptSample = '''
JERONIMO MARTINS POLSKA S.A.
Biedronka 3256
NIP 779-10-11-327
2026-11-28  nr wydr. 123456
PARAGON FISKALNY
Mleko UHT 3,2% 1L        C     2 x3,49     6,98C
Banany luz               C 0,834 x5,99     5,00C
Masło Ekstra 200g        C     1 x7,99     7,99C
  Rabat                                   -2,00C
Jaja z wolnego wybiegu M 10szt C 1 x12,99 12,99C
Torba papierowa          A     1 x0,99     0,99A
SUMA PLN                                  31,95
''';

const kebabReceipt = '''
ASTANA Kebab
ABA ASTANA SP. Z O.O.
ul. Marszałkowska 6
NIP: 9522261738
PARAGON FISKALNY
a. Średnia Tortilla.  1 * 26,00 = 26,00 E
Opakowanie.  1 * 2,00 = 2,00 E
PODSUMA  28,00
SUMA PLN  28,00
01.04.2025 17:07
''';
