import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/money.dart';
import '../data/providers.dart';
import '../engine/catalog.dart';
import '../engine/ledger.dart';
import '../l10n/generated/app_localizations.dart';
import 'common.dart';

class SpendingScreen extends ConsumerStatefulWidget {
  const SpendingScreen({super.key});
  @override
  ConsumerState<SpendingScreen> createState() => _SpendingScreenState();
}

class _SpendingScreenState extends ConsumerState<SpendingScreen> {
  String? month;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final purchases = ref.watch(purchasesProvider);
    final events = ref.watch(eventsProvider);
    final stores = ref.watch(storesProvider);
    final settings = ref.watch(settingsProvider);
    final now = ref.watch(clockProvider)();
    final months = monthsWithData(purchases, now);
    final m = month ?? months.first;
    final s = spendingFor(m, purchases, events);
    final budget = settings['budget_grosze'] as int?;
    Widget bars(Map<String, int> data, String Function(String) label) {
      final entries = data.entries.toList()..sort((a, b) => b.value - a.value);
      final max = entries.isEmpty ? 1 : entries.first.value;
      return Column(
        children: [
          for (final e in entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(width: 120, child: Text(label(e.key), overflow: TextOverflow.ellipsis)),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: max == 0 ? 0 : e.value / max,
                      minHeight: 10,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(width: 90, child: Text(fmtPln(context, e.value), textAlign: TextAlign.end)),
                ],
              ),
            ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(t.navSpending),
        actions: [
          IconButton(
            key: const Key('price-history'),
            tooltip: t.priceHistory,
            icon: const Icon(Icons.query_stats),
            onPressed: () async {
              final p = await pickProduct(context);
              if (p != null && context.mounted) await showPriceHistory(context, ref, p);
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButton<String>(
            value: m,
            isExpanded: true,
            items: [for (final x in months) DropdownMenuItem(value: x, child: Text(x))],
            onChanged: (v) => setState(() => month = v),
          ),
          const SizedBox(height: 8),
          Text(
            fmtPln(context, s.total),
            key: const Key('month-total'),
            style: Theme.of(context).textTheme.displaySmall,
          ),
          Text(t.receiptsCount('${s.count}')),
          if (budget != null && budget > 0) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: (s.total / budget).clamp(0, 1).toDouble(),
              minHeight: 12,
              borderRadius: BorderRadius.circular(6),
              color: s.total > budget ? Theme.of(context).colorScheme.error : null,
            ),
            const SizedBox(height: 4),
            Text(
              s.total > budget
                  ? t.budgetOver(fmtPln(context, s.total - budget))
                  : t.budgetLeft(fmtPln(context, budget - s.total), fmtPln(context, budget)),
            ),
          ],
          if (s.wasted > 0) ...[
            const SizedBox(height: 12),
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: ListTile(
                leading: const Icon(Icons.delete_outline),
                title: Text(t.wasted(fmtPln(context, s.wasted))),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(t.byStore, style: Theme.of(context).textTheme.titleMedium),
          bars(s.byStore, (c) => stores[c]?.name ?? c),
          const SizedBox(height: 16),
          Text(t.byCategory, style: Theme.of(context).textTheme.titleMedium),
          bars(s.byCategory, (c) => categoryLabel(t, c)),
        ],
      ),
    );
  }
}

/// Last, lowest and average price you paid for a product, per store.
Future<void> showPriceHistory(BuildContext context, WidgetRef ref, Product p) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (c) {
    final t = AppLocalizations.of(c);
    final stats = priceStats(ref.read(purchasesProvider), p.ref).values.toList()..sort((a, b) => a.last - b.last);
    final stores = ref.read(storesProvider);
    String unit(StorePrice s) => s.per == 'kg' ? '/kg' : '';
    return SizedBox(
      height: MediaQuery.sizeOf(c).height * 0.6,
      child: ListView(
        children: [
          ListTile(
            title: Text(p.title, style: Theme.of(c).textTheme.titleLarge),
            subtitle: Text(t.priceHistory),
          ),
          if (stats.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text(t.noPricesYet)),
          for (final s in stats)
            ListTile(
              title: Text(stores[s.store]?.name ?? s.store),
              subtitle: Text(t.priceStats(fmtPln(c, s.min), fmtPln(c, s.avg), '${s.count}', fmtDate(c, s.lastDate))),
              trailing: Text(
                '${formatPln(s.last, locale: langOf(c))}${unit(s)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  },
);
