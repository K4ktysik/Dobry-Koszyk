import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/money.dart';
import '../data/providers.dart';
import '../design/states.dart';
import '../engine/catalog.dart';
import '../engine/ledger.dart';
import '../l10n/generated/app_localizations.dart';
import 'common.dart';

class PantryScreen extends ConsumerStatefulWidget {
  const PantryScreen({super.key});
  @override
  ConsumerState<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends ConsumerState<PantryScreen> {
  String filter = 'all'; // all | soon | fridge | freezer | cupboard

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    final all = ref.watch(pantryProvider);
    final items =
        all.where((i) {
          final d = daysLeft(i, now);
          return switch (filter) {
            'soon' => d != null && d <= 3,
            'all' => true,
            _ => (i['location'] ?? 'cupboard') == filter,
          };
        }).toList()..sort((a, b) {
          final da = daysLeft(a, now) ?? 99999, db = daysLeft(b, now) ?? 99999;
          return da != db ? da - db : (a['name'] as String).compareTo(b['name'] as String);
        });
    final soon = all.where((i) => (daysLeft(i, now) ?? 99) <= 3).length;
    return Scaffold(
      appBar: AppBar(title: Text(t.navPantry)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        key: const Key('pantry-add'),
        onPressed: () => showAddToPantry(context, ref),
        icon: const Icon(Icons.add),
        label: Text(t.add),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (final f in ['all', 'soon', 'fridge', 'freezer', 'cupboard'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(switch (f) {
                        'all' => '${t.filterAll} (${all.length})',
                        'soon' => '${t.filterSoon} ($soon)',
                        _ => locationLabel(t, f),
                      }),
                      selected: filter == f,
                      onSelected: (_) => setState(() => filter = f),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? EmptyState(title: t.pantryEmpty, message: t.pantryEmptyHelp, icon: Icons.kitchen_outlined)
                : ListView(
                    padding: const EdgeInsets.only(bottom: 96),
                    children: [for (final i in items) _PantryTile(item: i, now: now)],
                  ),
          ),
        ],
      ),
    );
  }
}

class _PantryTile extends ConsumerWidget {
  const _PantryTile({required this.item, required this.now});
  final J item;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final d = daysLeft(item, now);
    final rule = item['ref'] == null ? null : ref.watch(rulesProvider)[item['ref']] as Map?;
    final (color, label) = switch (d) {
      null => (scheme.onSurfaceVariant, null),
      < 0 => (scheme.error, t.expired),
      0 => (scheme.error, t.expiresToday),
      <= 2 => (Colors.orange.shade800, t.expiresInDays('$d')),
      _ => (scheme.onSurfaceVariant, t.expiresOn(fmtDate(context, item['expires_on'] as String))),
    };
    return ListTile(
      key: Key('pantry-${item['id']}'),
      leading: Icon(locationIcon(item['location'] as String?)),
      title: Text(item['name'] as String),
      subtitle: Text(
        [
          fmtQty(context, item['qty_milli'] as int? ?? 1000, item['per'] as String?),
          ?label,
          if (rule != null) t.minStockShort(fmtQty(context, rule['min_milli'] as int, rule['per'] as String?)),
        ].join(' · '),
        style: TextStyle(color: color),
      ),
      trailing: IconButton(
        key: Key('used-${item['id']}'),
        tooltip: t.usedAll,
        icon: const Icon(Icons.check_circle_outline),
        onPressed: () => ref
            .read(actionsProvider)
            .consume(item['id'] as String, item['qty_milli'] as int? ?? 1000, discarded: false),
      ),
      onTap: () => _actions(context, ref),
    );
  }

  Future<void> _actions(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final a = ref.read(actionsProvider);
    final id = item['id'] as String;
    final qty = item['qty_milli'] as int? ?? 1000;
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(item['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: Text(t.usedAll),
              onTap: () => Navigator.pop(c, 'used'),
            ),
            ListTile(
              leading: const Icon(Icons.exposure_neg_1),
              title: Text(t.usedPart),
              onTap: () => Navigator.pop(c, 'used_part'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(t.thrownAway),
              onTap: () => Navigator.pop(c, 'discard'),
            ),
            ListTile(
              leading: const Icon(Icons.event),
              title: Text(t.changeExpiry),
              onTap: () => Navigator.pop(c, 'expiry'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(t.changeQty),
              onTap: () => Navigator.pop(c, 'qty'),
            ),
            if (item['ref'] != null)
              ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text(t.minStock),
                onTap: () => Navigator.pop(c, 'min'),
              ),
            ListTile(
              leading: const Icon(Icons.close),
              title: Text(t.removeNoLog),
              onTap: () => Navigator.pop(c, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted || choice == null) return;
    switch (choice) {
      case 'used':
        await a.consume(id, qty, discarded: false);
      case 'discard':
        final part = await askQty(context, t.thrownAway, qty, item['per'] as String?);
        if (part != null) await a.consume(id, part, discarded: true);
      case 'used_part':
        final part = await askQty(context, t.usedPart, qty ~/ 2 > 0 ? qty ~/ 2 : qty, item['per'] as String?);
        if (part != null) await a.consume(id, part, discarded: false);
      case 'qty':
        final v = await askQty(context, t.changeQty, qty, item['per'] as String?);
        if (v != null) {
          await ref.read(pantryProvider.notifier).update(id, (i) => i..['qty_milli'] = v);
          await a.afterPantryChange();
        }
      case 'expiry':
        final now = ref.read(clockProvider)();
        final d = await showDatePicker(
          context: context,
          firstDate: now.subtract(const Duration(days: 365)),
          lastDate: now.add(const Duration(days: 3650)),
          initialDate: DateTime.tryParse((item['expires_on'] as String?) ?? '') ?? now,
        );
        if (d != null) {
          await ref.read(pantryProvider.notifier).update(id, (i) => i..['expires_on'] = isoDay(d));
          await a.afterPantryChange();
        }
      case 'min':
        final cat = ref.read(catalogProvider);
        final p = cat?.byRef[item['ref']];
        if (p == null) return;
        final rule = ref.read(rulesProvider)[p.ref] as Map?;
        if (!context.mounted) return;
        final v = await askQty(
          context,
          t.minStockHelp(p.title),
          rule?['min_milli'] as int? ?? 1000,
          item['per'] as String?,
          allowZero: true,
        );
        if (v != null) await a.setRule(p, v == 0 ? null : v, (item['per'] as String?) ?? 'pcs');
      case 'remove':
        await ref.read(pantryProvider.notifier).remove(id);
        await a.afterPantryChange();
    }
  }
}

/// Quantity dialog (in the item's unit). Returns ×1000.
Future<int?> askQty(BuildContext context, String title, int initial, String? per, {bool allowZero = false}) async {
  final t = AppLocalizations.of(context);
  final c = TextEditingController(text: qtyText(initial));
  final r = await showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(title),
      content: TextField(
        key: const Key('qty-input'),
        controller: c,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          suffixText: switch (per) {
            'kg' => 'kg',
            'l' => 'l',
            _ => t.pcsShort,
          },
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: Text(t.cancel)),
        FilledButton(key: const Key('qty-ok'), onPressed: () => Navigator.pop(d, c.text), child: Text(t.ok)),
      ],
    ),
  );
  final v = r == null ? null : parseQty(r);
  return v == null || (v <= 0 && !(allowZero && v == 0)) ? null : v;
}

/// Add a product to the pantry, optionally with the price paid (saved as a purchase in that store).
Future<void> showAddToPantry(BuildContext context, WidgetRef ref) async {
  final p = await pickProduct(context);
  if (p == null || !context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _AddSheet(product: p),
  );
}

class _AddSheet extends ConsumerStatefulWidget {
  const _AddSheet({required this.product});
  final Product product;
  @override
  ConsumerState<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends ConsumerState<_AddSheet> {
  late Product p = widget.product;
  final qty = TextEditingController(text: '1');
  late String per = p.unit == 'pcs' ? 'pcs' : (p.unit == 'ml' ? 'l' : 'pcs');
  late String location = locationFor(p);
  late String? expires = expiryFor(p, ref.read(clockProvider)());
  bool withPrice = false;
  final price = TextEditingController();
  String? store;
  String? storeName;

  @override
  void initState() {
    super.initState();
    store = ref.read(settingsProvider)['last_store'] as String?;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(p.title, style: Theme.of(context).textTheme.titleLarge),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('add-qty'),
                  controller: qty,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: t.quantity),
                ),
              ),
              const SizedBox(width: 12),
              DropdownButton<String>(
                value: per,
                items: [
                  DropdownMenuItem(value: 'pcs', child: Text(t.pcsShort)),
                  const DropdownMenuItem(value: 'kg', child: Text('kg')),
                  const DropdownMenuItem(value: 'l', child: Text('l')),
                ],
                onChanged: (v) => setState(() => per = v ?? per),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: [
              for (final l in ['fridge', 'freezer', 'cupboard'])
                ButtonSegment(value: l, icon: Icon(locationIcon(l)), label: Text(locationLabel(t, l))),
            ],
            selected: {location},
            onSelectionChanged: (s) => setState(() => location = s.first),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(expires == null ? t.noExpiry : t.expiresOn(fmtDate(context, expires!))),
            trailing: expires == null
                ? null
                : IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => expires = null)),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                firstDate: now.subtract(const Duration(days: 30)),
                lastDate: now.add(const Duration(days: 3650)),
                initialDate: DateTime.tryParse(expires ?? '') ?? now.add(const Duration(days: 7)),
              );
              if (d != null) setState(() => expires = isoDay(d));
            },
          ),
          CheckboxListTile(
            key: const Key('add-with-price'),
            contentPadding: EdgeInsets.zero,
            value: withPrice,
            title: Text(t.addPrice),
            onChanged: (v) => setState(() => withPrice = v ?? false),
          ),
          if (withPrice) ...[
            TextField(
              key: const Key('add-price'),
              controller: price,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: t.pricePaid, suffixText: 'zł'),
            ),
            StoreField(
              value: store,
              newName: storeName,
              onChanged: (c, n) => setState(() {
                store = c;
                storeName = n;
              }),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('add-save'),
            onPressed: () async {
              final q = parseQty(qty.text);
              if (q == null || q <= 0) return;
              final paid = withPrice ? parsePlnInput(price.text) : null;
              final a = ref.read(actionsProvider);
              if (paid != null &&
                  paid > 0 &&
                  store != null &&
                  (store != StoreField.other || (storeName ?? '').trim().isNotEmpty)) {
                await a.savePurchase(
                  storeCode: store == StoreField.other ? null : store,
                  storeName: store == StoreField.other ? storeName : null,
                  date: now,
                  source: 'manual',
                  lines: [
                    PurchaseLine(
                      name: p.title,
                      product: p,
                      qtyMilli: q,
                      per: per,
                      paidGrosze: paid,
                      toPantry: true,
                      expiresOn: expires,
                      location: location,
                    ),
                  ],
                );
              } else {
                await a.addToPantry(
                  product: p,
                  name: p.title,
                  qtyMilli: q,
                  per: per,
                  location: location,
                  expiresOn: expires,
                );
              }
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(t.save),
          ),
        ],
      ),
    );
  }
}
