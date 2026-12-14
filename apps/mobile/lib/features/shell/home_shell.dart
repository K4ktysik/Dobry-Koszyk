import 'dart:async';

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

class _HomeShellState extends ConsumerState<HomeShell> with WidgetsBindingObserver {
  StatefulNavigationShell get shell => widget.shell;
  Timer? _autoSync;
  static bool _openedReceipt = false;

  /// Telegram Mini App: the WebView's storage can be wiped by Telegram, so changes go to the server soon after
  /// they are made (every 30 s when something changed) and when the app is hidden or closed. In a Premium family
  /// the app also pulls every 30 s, so everyone sees the shared list and pantry change.
  void _pushChanges() {
    final sync = ref.read(syncProvider.notifier);
    final inFamily = ref.read(tgMeProvider).value?['in_family'] == true;
    if (sync.linked && (sync.dirty || inFamily)) sync.syncQuietly();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) _pushChanges();
  }

  @override
  void dispose() {
    _autoSync?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Background jobs when the app opens: send shared prices queued offline, sync with Google Drive if linked.
    Future.microtask(() async {
      if (!mounted) return;
      await ref.read(outboxProvider.notifier).flush();
      if (!mounted) return;
      await ref.read(syncProvider.notifier).syncQuietly();
      if (!mounted || ref.read(telegramProvider) == null) return;
      unawaited(ref.read(tgMeProvider.future).catchError((_) => null)); // "in a family?" known before the first tick
      // Opened from the bot's "Check the receipt" button: .../app/?receipt=<id>
      final receipt = int.tryParse(Uri.base.queryParameters['receipt'] ?? '');
      if (receipt != null && !_openedReceipt) {
        _openedReceipt = true;
        context.push('/receipt?tg=$receipt');
      }
      WidgetsBinding.instance.addObserver(this);
      _autoSync = Timer.periodic(const Duration(seconds: 30), (_) => _pushChanges());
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
