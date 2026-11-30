import 'package:dobry_koszyk/app.dart';
import 'package:dobry_koszyk/design/cards.dart';
import 'package:dobry_koszyk/design/inputs.dart';
import 'package:dobry_koszyk/l10n/generated/app_localizations.dart';
import 'package:dobry_koszyk/theme/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget wrap(Widget child, {Brightness b = Brightness.light, double textScale = 1}) => MaterialApp(
  theme: b == Brightness.light ? DkTheme.light() : DkTheme.dark(),
  localizationsDelegates: appLocalizationDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('pl'),
  home: MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
    child: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

void main() {
  testWidgets('DaySelector toggles days', (tester) async {
    var selected = <int>{0};
    await tester.pumpWidget(
      wrap(
        StatefulBuilder(
          builder: (c, set) => DaySelector(
            labels: const ['Pn', 'Wt', 'Śr', 'Cz', 'Pt', 'So', 'Nd'],
            selected: selected,
            onChanged: (s) => set(() => selected = s),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Śr'));
    await tester.pump();
    expect(selected, {0, 2});
    await tester.tap(find.text('Pn'));
    await tester.pump();
    expect(selected, {2});
  });

  testWidgets('QuantityStepper respects bounds', (tester) async {
    var v = 1;
    await tester.pumpWidget(
      wrap(
        StatefulBuilder(
          builder: (c, set) => QuantityStepper(value: v, min: 1, max: 2, onChanged: (n) => set(() => v = n)),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();
    expect(v, 1);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(v, 2);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(v, 2);
  });

  for (final b in Brightness.values) {
    testWidgets('RecipeCard renders in $b theme with large text without overflow', (tester) async {
      var replaced = false;
      await tester.pumpWidget(
        wrap(
          RecipeCard(
            code: 'rosol_z_makaronem',
            title: 'Rosół z makaronem i bardzo długą nazwą, która się zawija',
            mealLabel: 'Obiad',
            minutes: 135,
            kcal: 420,
            costPerPortion: 389,
            portions: 2.5,
            demo: true,
            onReplace: () => replaced = true,
          ),
          b: b,
          textScale: 1.6,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.textContaining('3,89'), findsOneWidget);
      await tester.tap(find.byTooltip('Zamień'));
      expect(replaced, isTrue);
    });
  }

  testWidgets('BudgetProgress shows over-budget state', (tester) async {
    await tester.pumpWidget(wrap(const BudgetProgress(spent: 120, budget: 100)));
    final bar = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(bar.value, 1.0);
  });
}
