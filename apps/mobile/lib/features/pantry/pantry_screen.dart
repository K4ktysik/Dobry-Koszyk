import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/labels.dart';
import '../../core/money.dart';
import '../../data/providers.dart';
import '../../design/states.dart';
import '../../l10n/generated/app_localizations.dart';
import '../onboarding/steps.dart' show showAddPantrySheet;

class PantryScreen extends ConsumerWidget {
  const PantryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final labels = Labels.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final pantry = ref.watch(pantryProvider);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(t.pantryTitle),
          bottom: TabBar(
            tabs: [
              Tab(text: t.storageFridge),
              Tab(text: t.storageFreezer),
              Tab(text: t.storageCupboard),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => showAddPantrySheet(context, ref),
          icon: const Icon(Icons.add),
          label: Text(t.addProduct),
        ),
        body: pantry.when(
          loading: () => const LoadingState(),
          error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(pantryProvider)),
          data: (p) {
            final items = (p['items'] as List).cast<Json>();
            return TabBarView(
              children: [
                for (final storage in ['fridge', 'freezer', 'cupboard'])
                  Builder(
                    builder: (context) {
                      final mine = items.where((i) => i['storage'] == storage).toList();
                      if (mine.isEmpty) {
                        return EmptyState(
                          icon: Icons.kitchen_outlined,
                          title: labels.storage(storage),
                          message: t.emptyPantry,
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                        itemCount: mine.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, idx) => _PantryTile(item: mine[idx], lang: lang),
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PantryTile extends ConsumerWidget {
  const _PantryTile({required this.item, required this.lang});
  final Json item;
  final String lang;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final expired = item['expired'] == true;
    final soon = item['expiring_soon'] == true;
    final days = item['days_left'] as int?;
    final qty = item['quantity_known'] == true
        ? formatQuantity(parseNum(item['quantity']), item['unit'] as String?, locale: lang)
        : t.quantityUnknown;
    return Card(
      child: ListTile(
        title: Text(item['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(
          [
            qty,
            if (item['expires_on'] != null)
              '${t.expiresOn}: ${DateFormat.yMd(lang).format(DateTime.parse(item['expires_on'] as String))}',
          ].join(' · '),
        ),
        leading: CircleAvatar(
          backgroundColor: expired
              ? scheme.errorContainer
              : (soon ? scheme.secondaryContainer : scheme.primaryContainer),
          child: Icon(
            expired ? Icons.warning_amber : (soon ? Icons.schedule : Icons.inventory_2_outlined),
            color: expired ? scheme.error : (soon ? scheme.onSecondaryContainer : scheme.primary),
          ),
        ),
        trailing: Text(
          expired ? t.expired : (days == null ? '' : t.expiresIn('$days')),
          style: TextStyle(
            color: expired ? scheme.error : (soon ? scheme.secondary : scheme.onSurfaceVariant),
            fontWeight: FontWeight.w700,
          ),
        ),
        onTap: () => _actions(context, ref),
      ),
    );
  }

  Future<void> _actions(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(item['name'] as String, style: Theme.of(c).textTheme.titleLarge)),
            if (item['quantity_known'] == true) ...[
              ListTile(
                leading: const Icon(Icons.remove_circle_outline),
                title: Text(t.consume),
                onTap: () => Navigator.pop(c, 'consume'),
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: Text(t.discard),
                onTap: () => Navigator.pop(c, 'discard'),
              ),
            ],
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(t.setQuantity),
              onTap: () => Navigator.pop(c, 'adjust'),
            ),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) return;
    final current = parseNum(item['quantity']) ?? 0;
    num? qty;
    if (action == 'discard') {
      qty = current;
    } else {
      final ctrl = TextEditingController(text: action == 'adjust' ? '$current' : '');
      qty = await showDialog<num>(
        context: context,
        builder: (d) => AlertDialog(
          title: Text(action == 'consume' ? t.consume : t.setQuantity),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: t.quantity, suffixText: item['unit'] as String),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d), child: Text(t.cancel)),
            FilledButton(
              onPressed: () => Navigator.pop(d, num.tryParse(ctrl.text.replaceAll(',', '.'))),
              child: Text(t.save),
            ),
          ],
        ),
      );
    }
    if (qty == null || qty <= 0 || !context.mounted) return;
    try {
      final txId = await ref.read(pantryProvider.notifier).transaction(item['id'] as int, action, qty);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${item['name']} ✓'),
            action: SnackBarAction(label: t.undo, onPressed: () => ref.read(pantryProvider.notifier).undo(txId)),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.errorGeneric)));
    }
  }
}
