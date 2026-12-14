import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../data/providers.dart';
import '../../design/badges.dart';
import '../../design/states.dart';
import '../../engine/spending.dart';
import '../../l10n/generated/app_localizations.dart';

/// Spending report from saved receipts: per month, shops and products. In Telegram it is part of Premium Family
/// (receipts are recorded for everyone, so the report also shows earlier months once Premium starts).
class SpendingScreen extends ConsumerStatefulWidget {
  const SpendingScreen({super.key});

  @override
  ConsumerState<SpendingScreen> createState() => _SpendingScreenState();
}

class _SpendingScreenState extends ConsumerState<SpendingScreen> {
  int monthIndex = 0;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final inTelegram = ref.watch(telegramProvider) != null;
    final me = inTelegram ? ref.watch(tgMeProvider) : null;
    final Widget body;
    if (me != null && me.isLoading) {
      body = const LoadingState();
    } else if (me != null && me.value?['premium'] != true) {
      body = ListView(
        padding: const EdgeInsets.all(16),
        children: [
          InfoBanner(text: t.spendingPremium, icon: Icons.star_border),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('spending-premium'),
            onPressed: () => context.pushReplacement('/premium'),
            icon: const Icon(Icons.star),
            label: Text(t.premiumTitle),
          ),
        ],
      );
    } else {
      body = _report(t);
    }
    return Scaffold(
      appBar: AppBar(title: Text(t.spendingTitle)),
      body: body,
    );
  }

  Widget _report(AppLocalizations t) {
    final lang = Localizations.localeOf(context).languageCode;
    final cat = ref.watch(userCatalogProvider).value;
    final months = spendingByMonth(
      ref.watch(purchasesProvider),
      storeLabel: (code) => cat?.storesByCode[code]?.name ?? code,
    );
    if (months.isEmpty) {
      return EmptyState(title: t.spendingTitle, message: t.spendingEmpty, icon: Icons.receipt_long_outlined);
    }
    final i = monthIndex.clamp(0, months.length - 1);
    final m = months[i];
    final monthName = DateFormat.yMMMM(lang).format(DateTime.parse('${m.month}-01'));
    String money(int g) => formatPln(g, locale: lang);
    final title = Theme.of(context).textTheme.titleMedium;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            IconButton(
              key: const Key('month-prev'),
              icon: const Icon(Icons.chevron_left),
              onPressed: i < months.length - 1 ? () => setState(() => monthIndex = i + 1) : null,
            ),
            Expanded(
              child: Column(
                children: [
                  Text(monthName, style: title),
                  Text(
                    t.spendingSummary(money(m.totalGrosze), '${m.receipts}'),
                    key: const Key('month-total'),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ],
              ),
            ),
            IconButton(
              key: const Key('month-next'),
              icon: const Icon(Icons.chevron_right),
              onPressed: i > 0 ? () => setState(() => monthIndex = i - 1) : null,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(t.spendingStores, style: title),
        for (final s in m.stores) _bar(s.label, s.grosze, m.totalGrosze, money),
        const SizedBox(height: 16),
        Text(t.spendingProducts, style: title),
        for (final p in m.products.take(10)) _bar(p.label, p.grosze, m.totalGrosze, money),
        const SizedBox(height: 16),
        Text(t.spendingReceipts, style: title),
        for (final p in m.purchases)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.receipt_long_outlined),
            title: Text(
              (p['store_name'] as String?) ??
                  cat?.storesByCode[p['store_code']]?.name ??
                  (p['store_code'] as String?) ??
                  '?',
            ),
            subtitle: Text(DateFormat.yMd(lang).format(DateTime.parse(p['date'] as String))),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(money((p['total_grosze'] as num).toInt())),
                IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _delete(t, p['id'] as String)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _bar(String label, int grosze, int total, String Function(int) money) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
            Text(money(grosze), style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 2),
        LinearProgressIndicator(value: total <= 0 ? 0 : grosze / total, minHeight: 6),
      ],
    ),
  );

  Future<void> _delete(AppLocalizations t, String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(t.spendingDeleteConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.delete)),
        ],
      ),
    );
    if (ok == true) await ref.read(purchasesProvider.notifier).delete(id);
  }
}
