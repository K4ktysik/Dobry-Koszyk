import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'data/providers.dart';
import 'features/list_screen.dart';
import 'features/more_screen.dart';
import 'features/pantry_screen.dart';
import 'features/receipts_screen.dart';
import 'features/spending_screen.dart';
import 'l10n/generated/app_localizations.dart';
import 'theme/theme.dart';

const appLocalizationDelegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

Locale resolveLocale(Locale? device, Iterable<Locale> supported) {
  for (final l in supported) {
    if (l.languageCode == device?.languageCode) return l;
  }
  return const Locale('pl');
}

class LiteApp extends ConsumerWidget {
  const LiteApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(langProvider);
    return MaterialApp(
      title: 'Dobry Koszyk',
      theme: DkTheme.light(),
      darkTheme: DkTheme.dark(),
      locale: lang == null ? null : Locale(lang),
      localizationsDelegates: appLocalizationDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeResolutionCallback: resolveLocale,
      debugShowCheckedModeBanner: false,
      home: const HomeShell(),
    );
  }
}

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int tab = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      if (!mounted) return;
      await ref.read(actionsProvider).afterPantryChange(); // min-stock list items, expiry reminders
      if (!mounted) return;
      await ref.read(syncProvider.notifier).syncQuietly();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(uiLangProvider.notifier).set(lang);
    });
    const pages = [PantryScreen(), ListScreen(), ReceiptsScreen(), SpendingScreen(), MoreScreen()];
    return Scaffold(
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.kitchen_outlined),
            selectedIcon: const Icon(Icons.kitchen),
            label: t.navPantry,
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: ref.watch(listProvider).any((i) => i['checked'] != true),
              label: Text('${ref.watch(listProvider).where((i) => i['checked'] != true).length}'),
              child: const Icon(Icons.shopping_basket_outlined),
            ),
            selectedIcon: const Icon(Icons.shopping_basket),
            label: t.navList,
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long),
            label: t.navReceipts,
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart_outlined),
            selectedIcon: const Icon(Icons.bar_chart),
            label: t.navSpending,
          ),
          NavigationDestination(icon: const Icon(Icons.more_horiz), label: t.navMore),
        ],
      ),
    );
  }
}
