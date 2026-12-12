import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/money.dart';
import '../data/providers.dart';
import '../data/store.dart';
import '../design/states.dart';
import '../engine/catalog.dart';
import '../engine/ledger.dart';
import '../l10n/generated/app_localizations.dart';
import 'common.dart';
import 'pantry_screen.dart' show askQty;

class ListScreen extends ConsumerWidget {
  const ListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final items = ref.watch(listProvider);
    final prices = ref.watch(pricesProvider);
    final stores = ref.watch(storesProvider);
    final estimates = estimateList(items, prices);
    final mix = cheapestMix(items, prices);
    final open = items.where((i) => i['checked'] != true).length;
    final checked = items.where((i) => i['checked'] == true).length;
    final sorted = [...items]..sort((a, b) => (a['checked'] == true ? 1 : 0) - (b['checked'] == true ? 1 : 0));
    return Scaffold(
      appBar: AppBar(title: Text(t.navList)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        key: const Key('list-add'),
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add),
        label: Text(t.add),
      ),
      body: items.isEmpty
          ? EmptyState(title: t.listEmpty, message: t.listEmptyHelp, icon: Icons.shopping_basket_outlined)
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                if (open > 0)
                  Card(
                    margin: const EdgeInsets.all(12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.estimateTitle, style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 4),
                          if (estimates.isEmpty) Text(t.estimateNone),
                          for (final e in estimates.take(4))
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                children: [
                                  Expanded(child: Text(stores[e.store]?.name ?? e.store)),
                                  Text(
                                    '≈ ${fmtPln(context, e.total)}',
                                    key: Key('estimate-${e.store}'),
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    t.pricedOf('${e.priced}', '$open'),
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          if (mix.priced > 0 && estimates.length > 1)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                t.cheapestMix(fmtPln(context, mix.total), '${mix.priced}'),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          Text(t.estimateNote, style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ),
                for (final i in sorted)
                  _ListTile(item: i, prices: prices, stores: stores, bestStore: mix.storeOf[i['id']]),
                if (checked > 0)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: FilledButton.icon(
                      key: const Key('finish-shopping'),
                      icon: const Icon(Icons.done_all),
                      label: Text(t.finishShopping('$checked')),
                      onPressed: () => _finish(context, ref),
                    ),
                  ),
              ],
            ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final p = await pickProduct(context);
    if (p == null || !context.mounted) return;
    final q = await askQty(context, p.title, 1000, 'pcs');
    if (q == null) return;
    await ref.read(listProvider.notifier).add({
      'id': LocalStore.newId(),
      'ref': p.ref,
      'name': p.title,
      'qty_milli': q,
      'per': 'pcs',
      'checked': false,
    });
  }

  Future<void> _finish(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _FinishSheet(),
    );
  }
}

class _ListTile extends ConsumerWidget {
  const _ListTile({required this.item, required this.prices, required this.stores, this.bestStore});
  final J item;
  final Map<String, Map<String, StorePrice>> prices;
  final Map<String, Store> stores;
  final String? bestStore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final checked = item['checked'] == true;
    final known = item['ref'] == null ? null : prices[item['ref']];
    StorePrice? last;
    if (known != null && known.isNotEmpty) {
      last = known.values.reduce((a, b) => a.lastDate.compareTo(b.lastDate) >= 0 ? a : b);
    }
    return Dismissible(
      key: Key('list-${item['id']}'),
      onDismissed: (_) => ref.read(listProvider.notifier).remove(item['id']),
      child: CheckboxListTile(
        value: checked,
        onChanged: (v) => ref.read(listProvider.notifier).update(item['id'], (i) => i..['checked'] = v ?? false),
        title: Text(item['name'] as String, style: TextStyle(decoration: checked ? TextDecoration.lineThrough : null)),
        subtitle: Text(
          [
            fmtQty(context, item['qty_milli'] as int? ?? 1000, item['per'] as String?),
            if (item['auto'] == true) t.fromMinStock,
            if (last != null) t.lastPaid(fmtPln(context, last.last), stores[last.store]?.name ?? last.store),
            if (bestStore != null && bestStore != last?.store && known?[bestStore] != null)
              t.cheapestAt(stores[bestStore]?.name ?? bestStore!, fmtPln(context, known![bestStore]!.last)),
          ].join(' · '),
        ),
      ),
    );
  }
}

class _FinishSheet extends ConsumerStatefulWidget {
  const _FinishSheet();
  @override
  ConsumerState<_FinishSheet> createState() => _FinishSheetState();
}

class _FinishSheetState extends ConsumerState<_FinishSheet> {
  String? store;
  String? storeName;
  final prices = <String, TextEditingController>{};

  @override
  void initState() {
    super.initState();
    final estimates = estimateList([
      for (final i in ref.read(listProvider))
        if (i['checked'] == true) {...i, 'checked': false},
    ], ref.read(pricesProvider));
    store = ref.read(settingsProvider)['last_store'] as String? ?? estimates.firstOrNull?.store;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final checked = ref.watch(listProvider).where((i) => i['checked'] == true).toList();
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t.finishTitle, style: Theme.of(context).textTheme.titleLarge),
          Text(t.finishHelp, style: Theme.of(context).textTheme.bodySmall),
          StoreField(
            value: store,
            newName: storeName,
            onChanged: (c, n) => setState(() {
              store = c;
              storeName = n;
            }),
          ),
          const SizedBox(height: 8),
          for (final i in checked)
            Row(
              children: [
                Expanded(
                  child: Text('${i['name']} · ${fmtQty(context, i['qty_milli'] as int? ?? 1000, i['per'] as String?)}'),
                ),
                SizedBox(
                  width: 110,
                  child: TextField(
                    key: Key('paid-${i['id']}'),
                    controller: prices.putIfAbsent(i['id'] as String, TextEditingController.new),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(hintText: t.priceOptional, suffixText: 'zł'),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('finish-save'),
            onPressed: store == null || (store == StoreField.other && (storeName ?? '').trim().isEmpty)
                ? null
                : () async {
                    final a = ref.read(actionsProvider);
                    final code = await a.storeCodeFor(code: store == StoreField.other ? null : store, name: storeName);
                    await a.finishShopping(
                      storeCode: code,
                      paid: {
                        for (final e in prices.entries)
                          if (parsePlnInput(e.value.text) case final v? when v > 0) e.key: v,
                      },
                    );
                    if (context.mounted) Navigator.pop(context);
                  },
            child: Text(t.finishSave),
          ),
        ],
      ),
    );
  }
}
