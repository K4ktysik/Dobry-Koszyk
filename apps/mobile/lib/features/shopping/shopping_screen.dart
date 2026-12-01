import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../data/providers.dart';
import '../../design/badges.dart';
import '../../design/buttons.dart';
import '../../design/cards.dart';
import '../../design/states.dart';
import '../../l10n/generated/app_localizations.dart';
import '../shared/price_entry.dart' show ensureSharingAsked;

class ShoppingScreen extends ConsumerStatefulWidget {
  const ShoppingScreen({super.key});
  @override
  ConsumerState<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends ConsumerState<ShoppingScreen> {
  bool byStore = true;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final list = ref.watch(shoppingProvider);
    final notifier = ref.read(shoppingProvider.notifier);
    return Scaffold(
      appBar: AppBar(
        title: Text(t.shoppingTitle),
        actions: [
          IconButton(
            key: const Key('scan-receipt'),
            tooltip: t.receiptScan,
            icon: const Icon(Icons.receipt_long),
            onPressed: () => context.push('/receipt'),
          ),
          IconButton(
            tooltip: t.compareStores,
            icon: const Icon(Icons.compare_arrows),
            onPressed: () => _compare(context),
          ),
          IconButton(
            tooltip: t.exportList,
            icon: const Icon(Icons.ios_share),
            onPressed: () async {
              final text = await notifier.exportText();
              await Clipboard.setData(ClipboardData(text: text));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.copiedToClipboard)));
              }
            },
          ),
        ],
      ),
      floatingActionButton: list.value == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _addManual(context),
              icon: const Icon(Icons.add),
              label: Text(t.addItem),
            ),
      body: list.when(
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(shoppingProvider)),
        data: (l) {
          if (l == null) {
            return EmptyState(
              icon: Icons.shopping_basket_outlined,
              title: t.emptyShopping,
              action: PrimaryButton(label: t.generatePlan, expand: false, onPressed: () => context.push('/generate')),
            );
          }
          final items = (l['items'] as List).cast<Json>();
          final totals = l['totals'] as Json?;
          final demo = items.any((i) => i['price_confidence'] == 'demo');
          final groups = <String, List<Json>>{};
          for (final i in items) {
            final key = byStore
                ? ((i['store'] as Json?)?['name'] as String? ?? '—')
                : (i['category'] as String? ?? '—');
            groups.putIfAbsent(key, () => []).add(i);
          }
          final pending = notifier.pendingOps;
          final checked = items
              .where((i) => i['is_checked'] == true && i['added_to_pantry'] != true && (i['id'] as int) > 0)
              .length;
          return RefreshIndicator(
            onRefresh: () => ref.refresh(shoppingProvider.future),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: StatTile(
                                  label: t.total,
                                  value: formatPln(totals?['total_grosze'] as int?, locale: lang),
                                  emphasis: true,
                                ),
                              ),
                              Expanded(
                                child: StatTile(
                                  label: t.remaining,
                                  value: formatPln(totals?['remaining_grosze'] as int?, locale: lang),
                                ),
                              ),
                              Expanded(
                                child: StatTile(
                                  label: t.savings,
                                  value: formatPln(totals?['savings_grosze'] as int?, locale: lang),
                                ),
                              ),
                            ],
                          ),
                          if (demo) ...[
                            const SizedBox(height: 10),
                            InfoBanner(text: t.demoPricesBanner, warning: true, icon: Icons.science_outlined),
                          ],
                          if (pending > 0) ...[
                            const SizedBox(height: 10),
                            InfoBanner(text: t.syncPending('$pending'), icon: Icons.cloud_upload_outlined),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(value: true, label: Text(t.byStore)),
                      ButtonSegment(value: false, label: Text(t.byCategory)),
                    ],
                    selected: {byStore},
                    onSelectionChanged: (s) => setState(() => byStore = s.first),
                  ),
                ),
                if (checked > 0)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: SecondaryButton(
                      icon: Icons.kitchen_outlined,
                      label: '${t.toPantry} ($checked)',
                      onPressed: () async {
                        final n = await notifier.moveCheckedToPantry();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.addedToPantry('$n'))));
                        }
                      },
                    ),
                  ),
                for (final g in groups.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
                    child: Text(g.key, style: Theme.of(context).textTheme.titleMedium),
                  ),
                  Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        for (final i in g.value) ...[
                          ShoppingListItemTile(
                            title: i['name'] as String,
                            subtitle: i['is_manual'] == true
                                ? null
                                : '${t.packagesShort('${i['package_count']}', formatQuantity(parseNum(i['package_quantity']), i['unit'] as String?, locale: lang))}'
                                      ' · ${t.needed(formatQuantity(parseNum(i['quantity_needed']), i['unit'] as String?, locale: lang))}',
                            checked: i['is_checked'] == true,
                            onChanged: (v) => notifier.toggle(i['id'] as int, v),
                            price: i['final_total_grosze'] == null
                                ? null
                                : formatPln(i['final_total_grosze'] as int, locale: lang),
                            regularPrice: (i['savings_grosze'] as int? ?? 0) > 0
                                ? formatPln(i['regular_total_grosze'] as int, locale: lang)
                                : null,
                            promo: i['promo_note'] == null
                                ? null
                                : '${i['promo_note']}${i['promo_valid_to'] != null ? ' · ${t.promoUntil(DateFormat.Md(lang).format(DateTime.parse(i['promo_valid_to'] as String)))}' : ''}',
                            demo: i['price_confidence'] == 'demo',
                            note: i['note'] == 'pantry_unknown_quantity'
                                ? t.pantryUnknownNote
                                : (i['price_observed_at'] == null
                                      ? null
                                      : (i['price_confidence'] == 'my_price' ? t.myPriceTag : t.observedOn)(
                                          DateFormat.yMd(lang).format(DateTime.parse(i['price_observed_at'] as String)),
                                        )),
                            onDelete: () => notifier.remove(i['id'] as int),
                            priceHint: i['paid_grosze'] == null
                                ? null
                                : t.paidLabel(formatPln(i['paid_grosze'] as int, locale: lang)),
                            onPriceTap: i['is_manual'] == true || i['ingredient_id'] == null
                                ? null
                                : () => _enterPrice(context, i),
                          ),
                          if (i != g.value.last) const Divider(indent: 16, endIndent: 16),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _enterPrice(BuildContext context, Json item) async {
    final t = AppLocalizations.of(context);
    final count = (item['package_count'] as int?) ?? 1;
    final expected = (item['final_total_grosze'] as int?) ?? 0;
    final ctrl = TextEditingController(text: (expected / 100).toStringAsFixed(2).replaceAll('.', ','));
    final profile = ref.read(sessionProvider).value;
    final stores = ((profile?['stores'] as List?) ?? []).cast<String>();
    var store = (item['store'] as Map?)?['code'] as String? ?? (stores.isEmpty ? null : stores.first);
    var promo = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(t.enterPaidPrice),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item['name'] as String, style: Theme.of(c).textTheme.titleSmall),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: t.paidForPackages('$count'), suffixText: 'zł'),
              ),
              const SizedBox(height: 8),
              if (stores.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: stores.contains(store) ? store : stores.first,
                  decoration: InputDecoration(labelText: t.storeLabel),
                  items: [
                    for (final s in stores)
                      DropdownMenuItem(
                        value: s,
                        child: Text(ref.read(catalogProvider).value?.storesByCode[s]?.name ?? s),
                      ),
                  ],
                  onChanged: (v) => set(() => store = v),
                ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: promo,
                title: Text(t.paidOnPromo),
                subtitle: Text(t.paidPromoHelp),
                onChanged: (v) => set(() => promo = v ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.save)),
          ],
        ),
      ),
    );
    if (ok != true || store == null) return;
    if (!context.mounted) return;
    await ensureSharingAsked(context, ref);
    if (!context.mounted) return;
    final value = parsePlnInput(ctrl.text);
    if (value == null || value <= 0) return;
    await ref
        .read(myPricesProvider.notifier)
        .addFromListItem(item, totalGrosze: value, storeCode: store!, discounted: promo);
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.myPriceSaved)));
  }

  Future<void> _addManual(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final c = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(t.addItem),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: InputDecoration(labelText: t.itemName),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: Text(t.cancel)),
          FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: Text(t.add)),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) await ref.read(shoppingProvider.notifier).addManual(name);
  }

  Future<void> _compare(BuildContext context) async {
    final plan = ref.read(planProvider).value;
    if (plan == null) return;
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final data = await ref.read(planProvider.notifier).compare();
    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        builder: (c, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.all(16),
          children: [
            Text(t.compareStores, style: Theme.of(c).textTheme.titleLarge),
            if (data['demo_prices'] == true) ...[
              const SizedBox(height: 8),
              InfoBanner(text: t.demoPricesBanner, warning: true),
            ],
            const SizedBox(height: 12),
            for (final s in (data['stores'] as List).cast<Json>())
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: StoreCard(
                  name: s['store']['name'] as String,
                  color: Theme.of(c).colorScheme.primary,
                  subtitle: s['complete'] == true
                      ? (data['cheapest_complete_store'] == s['store']['code'] ? t.cheapestComplete : null)
                      : '${t.incompleteBasket} · ${t.missingItems('${s['missing']}')}',
                  trailing: Text(
                    formatPln(s['total_grosze'] as int, locale: lang),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            if (data['best_two_store_split'] != null) ...[
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.call_split),
                title: Text(t.splitTwoStores),
                subtitle: Text((data['best_two_store_split']['stores'] as List).join(' + ')),
                trailing: Text(formatPln(data['best_two_store_split']['total_grosze'] as int, locale: lang)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
