import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../design/states.dart';
import '../../l10n/generated/app_localizations.dart';

/// Telegram Mini App: Premium Family (Telegram Stars), the family itself, tips, bot reminders and deal alerts.
/// Receipt scanning is free and is not sold here.
class PremiumScreen extends ConsumerStatefulWidget {
  const PremiumScreen({super.key});

  @override
  ConsumerState<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends ConsumerState<PremiumScreen> {
  bool busy = false;

  Future<void> _run(Future<void> Function() action) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => busy = true);
    try {
      await action();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(t.syncFailed('$e'))));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _buy(String product) => _run(() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final server = ref.read(tgServerProvider);
    final tg = ref.read(telegramProvider);
    if (server == null || tg == null) return;
    final status = await tg.openInvoice(await server.invoiceLink(product));
    messenger.showSnackBar(SnackBar(content: Text(status == 'paid' ? t.paymentDone : t.paymentNotDone)));
    if (status == 'paid' && product == 'premium') {
      // Telegram confirms the payment to the bot a moment later.
      await Future<void>.delayed(const Duration(seconds: 2));
      ref
        ..invalidate(tgMeProvider)
        ..invalidate(tgFamilyProvider);
    }
  });

  /// A family change: refresh the status and pull the shared list/pantry (or go back to the own copy).
  Future<void> _family(Future<Object?> Function() call) => _run(() async {
    await call();
    ref
      ..invalidate(tgMeProvider)
      ..invalidate(tgFamilyProvider);
    await ref.read(syncProvider.notifier).syncQuietly();
  });

  Future<void> _invite(Json fam) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final link = (fam['invite_link'] as String?) ?? 'fam_${fam['invite_code']}';
    final tg = ref.read(telegramProvider);
    if (tg != null && link.startsWith('https://')) {
      final q = Uri(queryParameters: {'url': link, 'text': t.familyInviteText}).query;
      tg.openTelegramLink('https://t.me/share/url?$q');
      return;
    }
    await Clipboard.setData(ClipboardData(text: link));
    messenger.showSnackBar(SnackBar(content: Text(t.familyLinkCopied)));
  }

  Future<bool> _confirm(String text) async {
    final t = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            content: Text(text),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
              FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.familyEnd)),
            ],
          ),
        ) ==
        true;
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
        data: (m) => m == null ? const SizedBox.shrink() : _body(t, m),
      ),
    );
  }

  Widget _body(AppLocalizations t, Json m) {
    final lang = Localizations.localeOf(context).languageCode;
    final small = Theme.of(context).textTheme.bodySmall;
    final until = DateTime.tryParse(m['premium_until'] as String? ?? '');
    final own = m['premium_own'] == true;
    final isPremium = m['premium'] == true;
    final offers = (m['offers'] as Map).cast<String, dynamic>();
    final tips = [
      for (final e in offers.entries)
        if (e.key.startsWith('tip')) (e.key, (e.value as Map)['stars']),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: Icon(isPremium ? Icons.star : Icons.star_border, color: Colors.amber.shade700),
            title: Text(
              own && until != null
                  ? t.premiumActive(DateFormat.yMd(lang).format(until.toLocal()))
                  : isPremium
                  ? t.premiumViaFamily
                  : t.premiumNone,
            ),
            subtitle: Text(t.receiptsAreFree),
          ),
        ),
        const SizedBox(height: 12),
        Text(t.premiumBenefits),
        if (!isPremium || own) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('buy-premium'),
            onPressed: busy ? null : () => _buy('premium'),
            icon: const Icon(Icons.star),
            label: Text(t.premiumBuy('${(offers['premium'] as Map)['stars']}')),
          ),
        ],
        const Divider(height: 32),
        _familySection(t, m),
        const Divider(height: 32),
        ListTile(
          key: const Key('open-spending'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.bar_chart),
          title: Text(t.spendingTitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/spending'),
        ),
        const Divider(height: 32),
        Text(t.tipsTitle, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(t.tipsHelp, style: small),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final (code, stars) in tips)
              OutlinedButton(key: Key('tip-$code'), onPressed: busy ? null : () => _buy(code), child: Text('$stars ⭐')),
          ],
        ),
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
            child: Text(t.botStartHint, style: small),
          ),
      ],
    );
  }

  Widget _familySection(AppLocalizations t, Json m) {
    final server = ref.read(tgServerProvider);
    final family = ref.watch(tgFamilyProvider);
    final small = Theme.of(context).textTheme.bodySmall;
    final fam = family.value;
    final children = <Widget>[
      Text(t.familyTitle, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 4),
      Text(t.familyHelp('${fam?['max_members'] ?? 6}'), style: small),
      const SizedBox(height: 8),
    ];
    if (family.isLoading) {
      children.add(const LinearProgressIndicator());
    } else if (fam == null) {
      if (m['premium_own'] == true) {
        children.add(
          FilledButton.tonalIcon(
            key: const Key('family-create'),
            onPressed: busy || server == null ? null : () => _family(server.createFamily),
            icon: const Icon(Icons.group_add),
            label: Text(t.familyCreate),
          ),
        );
      } else {
        children.add(Text(t.familyJoinHint, style: small));
      }
    } else {
      final owner = fam['owner'] == true;
      final me = m['id'];
      if (fam['active'] != true) children.add(Text(t.familyInactive, style: TextStyle(color: Colors.orange.shade800)));
      if (!owner) children.add(Text(t.familyMemberOf('${fam['owner_name'] ?? ''}')));
      for (final mem in (fam['members'] as List).cast<Map>()) {
        children.add(
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(mem['owner'] == true ? Icons.star : Icons.person_outline),
            title: Text('${mem['name']}'),
            subtitle: mem['owner'] == true ? Text(t.familyOwner) : null,
            trailing: owner && mem['owner'] != true
                ? IconButton(
                    tooltip: t.familyRemove,
                    icon: const Icon(Icons.person_remove_outlined),
                    onPressed: busy || server == null
                        ? null
                        : () => _family(() => server.removeFromFamily(mem['id'] as int)),
                  )
                : null,
          ),
        );
      }
      if (owner) {
        children.add(
          FilledButton.tonalIcon(
            key: const Key('family-invite'),
            onPressed: busy ? null : () => _invite(fam),
            icon: const Icon(Icons.share),
            label: Text(t.familyInvite),
          ),
        );
      }
      children.add(
        TextButton(
          key: const Key('family-leave'),
          onPressed: busy || server == null
              ? null
              : () async {
                  if (owner && !await _confirm(t.familyEndConfirm)) return;
                  await _family(() => server.removeFromFamily(me as int));
                },
          child: Text(owner ? t.familyEnd : t.familyLeave),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }
}
