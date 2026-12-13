import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../design/states.dart';
import '../../l10n/generated/app_localizations.dart';

/// Telegram Mini App: Premium (Telegram Stars), receipt scans left, bot reminders and deal alerts.
class PremiumScreen extends ConsumerStatefulWidget {
  const PremiumScreen({super.key});

  @override
  ConsumerState<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends ConsumerState<PremiumScreen> {
  bool busy = false;

  Future<void> _buy(String product) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final server = ref.read(tgServerProvider);
    final tg = ref.read(telegramProvider);
    if (server == null || tg == null) return;
    setState(() => busy = true);
    try {
      final status = await tg.openInvoice(await server.invoiceLink(product));
      messenger.showSnackBar(SnackBar(content: Text(status == 'paid' ? t.paymentDone : t.paymentNotDone)));
      if (status == 'paid') {
        // Telegram confirms the payment to the bot a moment later.
        await Future<void>.delayed(const Duration(seconds: 2));
        ref.invalidate(tgMeProvider);
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(t.syncFailed('$e'))));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _set({bool? reminders, bool? priceAlerts}) async {
    final server = ref.read(tgServerProvider);
    if (server == null) return;
    await server.settings(reminders: reminders, priceAlerts: priceAlerts);
    ref.invalidate(tgMeProvider);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final me = ref.watch(tgMeProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t.premiumTitle)),
      body: me.when(
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(tgMeProvider)),
        data: (m) {
          if (m == null) return const SizedBox.shrink();
          final lang = Localizations.localeOf(context).languageCode;
          final until = DateTime.tryParse(m['premium_until'] as String? ?? '');
          final isPremium = m['premium'] == true;
          final left = m['receipts_left'] as int?;
          final offers = (m['offers'] as Map).cast<String, dynamic>();
          final premium = (offers['premium'] as Map).cast<String, dynamic>();
          final pack = (offers['receipts'] as Map).cast<String, dynamic>();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: Icon(isPremium ? Icons.star : Icons.star_border, color: Colors.amber.shade700),
                  title: Text(
                    isPremium && until != null
                        ? t.premiumActive(DateFormat.yMd(lang).format(until.toLocal()))
                        : t.premiumNone,
                  ),
                  subtitle: Text(left == null ? t.receiptsUnlimited : t.receiptsLeft('$left')),
                ),
              ),
              const SizedBox(height: 12),
              Text(t.premiumBenefits),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('buy-premium'),
                onPressed: busy ? null : () => _buy('premium'),
                icon: const Icon(Icons.star),
                label: Text(t.premiumBuy('${premium['stars']}')),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('buy-pack'),
                onPressed: busy ? null : () => _buy('receipts'),
                icon: const Icon(Icons.receipt_long),
                label: Text(t.packBuy('${pack['receipts']}', '${pack['stars']}')),
              ),
              const SizedBox(height: 4),
              Text(t.receiptsFree('${m['free_receipts_per_month']}'), style: Theme.of(context).textTheme.bodySmall),
              const Divider(height: 32),
              SwitchListTile(
                key: const Key('tg-reminders'),
                contentPadding: EdgeInsets.zero,
                title: Text(t.remindersSwitch),
                value: m['reminders'] == true,
                onChanged: (v) => _set(reminders: v),
              ),
              SwitchListTile(
                key: const Key('tg-price-alerts'),
                contentPadding: EdgeInsets.zero,
                title: Text(t.priceAlertsSwitch),
                value: m['price_alerts'] == true,
                onChanged: isPremium ? (v) => _set(priceAlerts: v) : null,
              ),
              if (m['bot_can_message'] != true)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(t.botStartHint, style: Theme.of(context).textTheme.bodySmall),
                ),
            ],
          );
        },
      ),
    );
  }
}
