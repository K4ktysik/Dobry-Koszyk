import 'dart:convert';

import 'package:dobry_koszyk/app.dart';
import 'package:dobry_koszyk/core/storage.dart';
import 'package:dobry_koszyk/data/local_store.dart';
import 'package:dobry_koszyk/data/providers.dart';
import 'package:dobry_koszyk/design/badges.dart';
import 'package:dobry_koszyk/design/cards.dart';
import 'package:dobry_koszyk/features/recipe/recipe_screen.dart';
import 'package:dobry_koszyk/l10n/generated/app_localizations.dart';
import 'package:dobry_koszyk/router.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show CustomScrollView, Scrollable, Size;
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// No network anywhere in these tests: the app must work fully offline.
Future<ProviderScope> scope({Map<String, Object> local = const {}, String lang = 'pl'}) async {
  SharedPreferences.setMockInitialValues({
    'settings:lang': lang,
    for (final e in local.entries) 'cache:local:${e.key}': jsonEncode(e.value),
  });
  final cache = await LocalCache.open();
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [
      cacheProvider.overrideWithValue(cache),
      apiProvider.overrideWithValue(fakeApi(FakeAdapter({}))), // any network call would 404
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

void main() {
  testWidgets('first launch starts onboarding offline, no account needed', (tester) async {
    await tester.pumpWidget(await scope());
    await tester.pumpAndSettle();
    expect(find.text('Krok 1 z 15'), findsOneWidget);
    expect(find.text('Język i lokalizacja'), findsOneWidget);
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
    for (var i = 0; i < 60 && find.text('Zobacz menu').evaluate().isEmpty; i++) {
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

  test('all three locales load', () async {
    for (final l in AppLocalizations.supportedLocales) {
      final t = await AppLocalizations.delegate.load(l);
      expect(t.navMenu, isNotEmpty);
      expect(t.obStepOf('1', '15'), contains('15'));
    }
  });
}
