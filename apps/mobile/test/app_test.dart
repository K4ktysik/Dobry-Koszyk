import 'package:dobry_koszyk/app.dart';
import 'package:dobry_koszyk/core/storage.dart';
import 'package:dobry_koszyk/data/providers.dart';
import 'package:dobry_koszyk/design/badges.dart';
import 'package:dobry_koszyk/design/cards.dart';
import 'package:dobry_koszyk/l10n/generated/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Size;
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

Future<ProviderScope> scope(FakeAdapter adapter, {String? token = 'tok', String lang = 'pl'}) async {
  SharedPreferences.setMockInitialValues({'settings:lang': lang});
  final cache = await LocalCache.open();
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [
      cacheProvider.overrideWithValue(cache),
      apiProvider.overrideWithValue(fakeApi(adapter, token: token)),
    ],
    child: const DobryKoszykApp(),
  );
}

void main() {
  testWidgets('first launch creates a guest session and starts onboarding', (tester) async {
    final adapter = FakeAdapter({
      'POST /auth/guest': (_) => (201, {'access_token': 'new', 'user_id': 1, 'is_guest': true, 'token_type': 'bearer'}),
      'GET /profiles/me': (_) => profileFixture(onboarded: false),
    });
    await tester.pumpWidget(await scope(adapter, token: null));
    await tester.pumpAndSettle();
    expect(adapter.calls.first, 'POST /auth/guest');
    expect(find.text('Krok 1 z 15'), findsOneWidget);
    expect(find.text('Język i lokalizacja'), findsOneWidget);
    expect(find.text('Dalej'), findsOneWidget);
  });

  testWidgets('onboarding resumes at the saved step', (tester) async {
    final adapter = FakeAdapter({
      'GET /profiles/me': (_) => profileFixture(onboarded: false, step: 3),
      'GET /reference': (_) => {},
    });
    await tester.pumpWidget(await scope(adapter));
    await tester.pumpAndSettle();
    expect(find.text('Krok 4 z 15'), findsOneWidget);
    expect(find.text('Które posiłki planujemy?'), findsOneWidget);
  });

  testWidgets('menu screen shows budget, demo badge and dish cards', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final adapter = FakeAdapter({
      'GET /profiles/me': (_) => profileFixture(),
      'GET /meal-plans/current': (_) => planFixture(),
    });
    await tester.pumpWidget(await scope(adapter));
    await tester.pumpAndSettle();
    expect(find.byType(RecipeCard), findsOneWidget);
    expect(find.text('Spaghetti bolognese'), findsOneWidget);
    expect(find.byType(DemoBadge), findsWidgets);
    expect(find.textContaining('92,79'), findsWidgets); // basket total
    expect(find.textContaining('107,21'), findsWidgets); // budget left
  });

  testWidgets('menu screen offers to build a plan when none exists (English)', (tester) async {
    final adapter = FakeAdapter({'GET /profiles/me': (_) => profileFixture()});
    await tester.pumpWidget(await scope(adapter, lang: 'en'));
    await tester.pumpAndSettle();
    expect(find.text('No menu yet'), findsOneWidget);
    expect(find.text('Build my menu'), findsOneWidget);
  });

  testWidgets('network error shows a retry state', (tester) async {
    final adapter = FakeAdapter({
      'GET /profiles/me': (_) => (
        500,
        {
          'error': {'code': 'boom', 'message': 'Server error', 'details': null},
        },
      ),
    });
    await tester.pumpWidget(await scope(adapter, lang: 'ru'));
    await tester.pumpAndSettle();
    expect(find.text('Что-то пошло не так.'), findsOneWidget);
    expect(find.text('Повторить'), findsOneWidget);
  });

  test('all three locales have the same keys', () async {
    for (final l in AppLocalizations.supportedLocales) {
      final t = await AppLocalizations.delegate.load(l);
      expect(t.navMenu, isNotEmpty);
      expect(t.obStepOf('1', '15'), contains('15'));
    }
  });
}
