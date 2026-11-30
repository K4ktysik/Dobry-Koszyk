import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api.dart';
import '../../core/config.dart';
import '../../core/labels.dart';
import '../../core/money.dart';
import '../../data/providers.dart';
import '../../design/badges.dart';
import '../../design/states.dart';
import '../../l10n/generated/app_localizations.dart';
import 'server_dialog.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final labels = Labels.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final session = ref.watch(sessionProvider);
    final settings = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t.profileTitle)),
      body: session.when(
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(sessionProvider)),
        data: (p) {
          final user = p['user'] as Json;
          final prefs = p['preferences'] as Json;
          final budget = p['budget'] as Json?;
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
              ListTile(
                leading: CircleAvatar(
                  radius: 26,
                  child: Text((user['display_name'] as String? ?? AppConfig.appName).characters.first),
                ),
                title: Text(
                  user['display_name'] as String? ?? (user['is_guest'] == true ? t.guestMode : user['email'] as String),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                subtitle: Text(user['email'] as String? ?? t.guestMode),
              ),
              if (user['is_guest'] == true)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: OutlinedButton.icon(
                    onPressed: () => _upgrade(context, ref),
                    icon: const Icon(Icons.person_add_alt),
                    label: Text(t.upgradeAccount),
                  ),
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
              section(t.family),
              ListTile(
                leading: const Icon(Icons.group_add_outlined),
                title: Text(
                  p['household']['invite_code'] != null
                      ? t.inviteCode(p['household']['invite_code'] as String)
                      : t.family,
                ),
                trailing: TextButton(onPressed: () => _join(context, ref), child: Text(t.joinHousehold)),
                onTap: p['household']['invite_code'] == null
                    ? null
                    : () => Clipboard.setData(ClipboardData(text: p['household']['invite_code'] as String)),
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
              ListTile(
                leading: const Icon(Icons.dns_outlined),
                title: Text(t.serverAddress),
                subtitle: Text(ref.read(apiProvider).baseUrl),
                onTap: () => showServerUrlDialog(context, ref),
              ),
              section(t.dataSources),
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
              section('RODO / GDPR'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: InfoBanner(text: t.privacyNote, icon: Icons.shield_outlined),
              ),
              ListTile(
                leading: const Icon(Icons.download_outlined),
                title: Text(t.exportData),
                onTap: () async {
                  final data = await ref.read(apiProvider).get<Json>('/profiles/me/export');
                  await Clipboard.setData(ClipboardData(text: const JsonEncoder.withIndent('  ').convert(data)));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.copiedToClipboard)));
                  }
                },
              ),
              if (user['consent_health_data'] == true)
                ListTile(
                  leading: const Icon(Icons.healing_outlined),
                  title: Text(t.withdrawConsent),
                  onTap: () => ref.read(sessionProvider.notifier).consents(health: false),
                ),
              ListTile(
                leading: Icon(Icons.delete_forever_outlined, color: Theme.of(context).colorScheme.error),
                title: Text(t.deleteAccount, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                onTap: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: Text(t.deleteAccount),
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
                  '${AppConfig.appName} 0.1.0',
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

  Future<void> _upgrade(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final email = TextEditingController();
    final pass = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t.upgradeAccount),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: t.email),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: pass,
              obscureText: true,
              decoration: InputDecoration(labelText: t.password),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.save)),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final r = await ref.read(apiProvider).post<Json>('/auth/upgrade', {
        'email': email.text.trim(),
        'password': pass.text,
      });
      await ref.read(apiProvider).setToken(r['access_token'] as String);
      ref.invalidate(sessionProvider);
    } on ApiException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _join(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final code = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t.joinHousehold),
        content: TextField(controller: code, textCapitalization: TextCapitalization.characters),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.save)),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(apiProvider).post<Json>('/households/join', {'invite_code': code.text.trim()});
      ref.invalidate(sessionProvider);
      ref.invalidate(planProvider);
      ref.invalidate(shoppingProvider);
      ref.invalidate(pantryProvider);
    } on ApiException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
