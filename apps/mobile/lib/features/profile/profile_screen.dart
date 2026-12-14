import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api.dart';
import '../../core/config.dart';
import '../../core/labels.dart';
import '../../core/money.dart';
import '../../data/providers.dart';
import '../../design/badges.dart';
import '../../design/states.dart';
import '../../l10n/generated/app_localizations.dart';
import 'backup_section.dart';
import 'sync_section.dart';
import 'server_dialog.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool updating = false;

  Future<void> _updatePrices() async {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    setState(() => updating = true);
    try {
      final asOf = await ref.read(catalogProvider.notifier).updateFromServer();
      if (!mounted) return;
      final when = asOf == null ? '—' : DateFormat.yMd(lang).add_Hm().format(DateTime.parse(asOf).toLocal());
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.pricesUpdated(when))));
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.isNetwork ? t.errorNetwork : e.message)));
      }
    } finally {
      if (mounted) setState(() => updating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final labels = Labels.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final session = ref.watch(sessionProvider);
    final settings = ref.watch(settingsProvider);
    final catalog = ref.watch(catalogProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(t.profileTitle)),
      body: session.when(
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(sessionProvider)),
        data: (p) {
          final user = p['user'] as Json;
          final prefs = p['preferences'] as Json;
          final budget = p['budget'] as Json?;
          final asOf = catalog?.pricesAsOf;
          Widget section(String title) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Theme.of(context).colorScheme.primary),
            ),
          );
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: InfoBanner(text: t.localDataNote, icon: Icons.phone_android),
              ),
              section(t.editSettings),
              ListTile(
                leading: const Icon(Icons.tune),
                title: Text(t.editSettings),
                subtitle: Text(
                  '${labels.mode(prefs['optimization_mode'] as String)} · ${labels.diet(prefs['diet_type'] as String)}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/settings/planning'),
              ),
              ListTile(
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: Text(t.budgetLabel),
                subtitle: Text(
                  budget == null
                      ? '—'
                      : '${formatPln(budget['amount_grosze'] as int, locale: lang)} / ${labels.period(budget['period'] as String)}',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.storefront_outlined),
                title: Text(t.stores),
                subtitle: Text((p['stores'] as List).join(', ')),
              ),
              ListTile(
                leading: const Icon(Icons.people_outline),
                title: Text(t.householdMembers),
                subtitle: Text(
                  (p['members'] as List).cast<Json>().map((m) => '${m['name']} (${m['portion_pct']}%)').join(', '),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.favorite_border),
                title: Text(t.favorites),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/recipes?favorites=1'),
              ),
              section(t.onlineSection),
              ListTile(
                leading: updating
                    ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : const Icon(Icons.cloud_download_outlined),
                title: Text(t.updatePrices),
                subtitle: Text(
                  [
                    if (asOf != null)
                      t.pricesSnapshot(DateFormat.yMd(lang).add_Hm().format(DateTime.parse(asOf).toLocal())),
                    t.updatePricesHelp,
                  ].join('\n'),
                ),
                isThreeLine: true,
                onTap: updating ? null : _updatePrices,
              ),
              SwitchListTile(
                secondary: const Icon(Icons.cloud_sync_outlined),
                title: Text(t.exactOnline),
                subtitle: Text(t.exactOnlineHelp),
                isThreeLine: true,
                value: prefs['exact_online'] == true,
                onChanged: (v) => ref.read(sessionProvider.notifier).patchPreferences({'exact_online': v}),
              ),
              ListTile(
                leading: const Icon(Icons.dns_outlined),
                title: Text(t.serverAddress),
                subtitle: Text(ref.read(apiProvider).baseUrl),
                onTap: () => showServerUrlDialog(context, ref),
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: Text(t.myPricesTitle('${ref.watch(myPricesProvider).length}')),
                subtitle: Text(t.myPricesHelp),
                isThreeLine: true,
                trailing: ref.watch(myPricesProvider).isEmpty
                    ? null
                    : TextButton(
                        onPressed: () => ref.read(myPricesProvider.notifier).clear(),
                        child: Text(t.clearMyPrices),
                      ),
              ),
              SwitchListTile(
                key: const Key('share-prices'),
                secondary: const Icon(Icons.groups_outlined),
                title: Text(t.shareTitle),
                subtitle: Text(
                  [
                    t.shareHelp,
                    if (ref.watch(outboxProvider).isNotEmpty) t.sharePending('${ref.watch(outboxProvider).length}'),
                  ].join('\n'),
                ),
                isThreeLine: true,
                value: ref.watch(sharingProvider)['consent'] == true,
                onChanged: (v) => ref.read(sharingProvider.notifier).setConsent(v),
              ),
              ListTile(
                leading: const Icon(Icons.document_scanner_outlined),
                title: Text(t.receiptScan),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/receipt'),
              ),
              ListTile(
                key: const Key('open-excluded'),
                leading: const Icon(Icons.block),
                title: Text(
                  t.excludedTitle(
                    '${{for (final m in ((ref.watch(sessionProvider).value?['members'] as List?) ?? const []).cast<Map>()) ...(m['excluded_ingredients'] as List? ?? const [])}.length}',
                  ),
                ),
                subtitle: Text(t.excludedHelp),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/excluded'),
              ),
              if (ref.watch(telegramProvider) != null)
                ListTile(
                  key: const Key('open-premium'),
                  leading: Icon(Icons.star, color: Colors.amber.shade700),
                  title: Text(t.premiumTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/premium'),
                ),
              ListTile(
                key: const Key('open-spending'),
                leading: const Icon(Icons.bar_chart),
                title: Text(t.spendingTitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/spending'),
              ),
              const GoogleSyncSection(),
              section(t.dataSources),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(t.openDataAttribution, style: Theme.of(context).textTheme.bodySmall),
              ),
              Consumer(
                builder: (context, ref, _) {
                  final stores = ref.watch(storesProvider).value ?? [];
                  return Column(
                    children: [
                      for (final s in stores.cast<Json>().where((s) => (p['stores'] as List).contains(s['code'])))
                        ListTile(
                          dense: true,
                          leading: Icon(
                            s['integration_status'] == 'none' ? Icons.cloud_off_outlined : Icons.cloud_done_outlined,
                          ),
                          title: Text(s['name'] as String),
                          subtitle: Text(labels.storeStatus(s['integration_status'] as String)),
                          trailing: s['integration_status'] == 'demo' ? const DemoBadge() : null,
                        ),
                    ],
                  );
                },
              ),
              section(t.language),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'pl', label: Text('PL')),
                    ButtonSegment(value: 'en', label: Text('EN')),
                    ButtonSegment(value: 'ru', label: Text('RU')),
                  ],
                  selected: {lang},
                  onSelectionChanged: (s) async {
                    await ref.read(settingsProvider.notifier).setLocale(s.first);
                    await ref.read(sessionProvider.notifier).patchPreferences({'language': s.first});
                  },
                ),
              ),
              section(t.theme),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SegmentedButton<ThemeMode>(
                  segments: [
                    ButtonSegment(value: ThemeMode.system, label: Text(t.themeSystem)),
                    ButtonSegment(value: ThemeMode.light, label: Text(t.themeLight)),
                    ButtonSegment(value: ThemeMode.dark, label: Text(t.themeDark)),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (s) => ref.read(settingsProvider.notifier).setTheme(s.first),
                ),
              ),
              section(t.notifications),
              for (final n in {
                'expiry': t.notifExpiry,
                'deals': t.notifDeals,
                'plan': t.notifPlan,
                'shopping': t.notifShopping,
              }.entries)
                SwitchListTile(
                  title: Text(n.value),
                  value: ((prefs['notifications'] as Map?) ?? {})[n.key] == true,
                  onChanged: (v) => ref.read(sessionProvider.notifier).patchPreferences({
                    'notifications': {...((prefs['notifications'] as Map?) ?? {}), n.key: v},
                  }),
                ),
              ListTile(
                leading: const Icon(Icons.bedtime_outlined),
                title: Text(
                  t.quietHours(
                    (prefs['quiet_hours'] as Map)['from'] as String,
                    (prefs['quiet_hours'] as Map)['to'] as String,
                  ),
                ),
              ),
              section('RODO / GDPR'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: InfoBanner(text: t.privacyNote, icon: Icons.shield_outlined),
              ),
              const BackupSection(),
              if (user['consent_health_data'] == true)
                ListTile(
                  leading: const Icon(Icons.healing_outlined),
                  title: Text(t.withdrawConsent),
                  onTap: () => ref.read(sessionProvider.notifier).consents(health: false),
                ),
              ListTile(
                leading: Icon(Icons.delete_forever_outlined, color: Theme.of(context).colorScheme.error),
                title: Text(t.deleteLocalData, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                onTap: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: Text(t.deleteLocalData),
                      content: Text(t.deleteConfirm),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error),
                          onPressed: () => Navigator.pop(c, true),
                          child: Text(t.delete),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await ref.read(sessionProvider.notifier).deleteAccount();
                    if (context.mounted) context.go('/onboarding');
                  }
                },
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  '${AppConfig.appName} 0.3.0',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
