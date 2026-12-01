import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../l10n/generated/app_localizations.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  StatefulNavigationShell get shell => widget.shell;

  @override
  void initState() {
    super.initState();
    // Background jobs when the app opens: send shared prices queued offline, sync with Google Drive if linked.
    Future.microtask(() async {
      if (!mounted) return;
      await ref.read(outboxProvider.notifier).flush();
      if (!mounted) return;
      await ref.read(syncProvider.notifier).syncQuietly();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final destinations = [
      (Icons.restaurant_menu_outlined, Icons.restaurant_menu, t.navMenu),
      (Icons.shopping_basket_outlined, Icons.shopping_basket, t.navShopping),
      (Icons.kitchen_outlined, Icons.kitchen, t.navPantry),
      (Icons.local_offer_outlined, Icons.local_offer, t.navPromotions),
      (Icons.person_outline, Icons.person, t.navProfile),
    ];
    void go(int i) => shell.goBranch(i, initialLocation: i == shell.currentIndex);
    if (wide) {
      // Tablets / large screens: navigation rail.
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: shell.currentIndex,
              onDestinationSelected: go,
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final d in destinations)
                  NavigationRailDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: Text(d.$3)),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: shell),
          ],
        ),
      );
    }
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: go,
        destinations: [
          for (final d in destinations) NavigationDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: d.$3),
        ],
      ),
    );
  }
}
