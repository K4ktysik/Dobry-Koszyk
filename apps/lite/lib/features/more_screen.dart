import 'dart:convert';
import 'dart:io' show File;

import 'package:barcode_widget/barcode_widget.dart' as bw;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/money.dart';
import '../core/notifications.dart';
import '../data/providers.dart';
import '../data/store.dart';
import '../engine/catalog.dart';
import '../l10n/generated/app_localizations.dart';
import 'common.dart';
import 'spending_screen.dart' show showPriceHistory;

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    Widget section(String s) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        s,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    );
    void open(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
    return Scaffold(
      appBar: AppBar(title: Text(t.navMore)),
      body: ListView(
        children: [
          ListTile(
            key: const Key('open-cards'),
            leading: const Icon(Icons.credit_card),
            title: Text(t.cardsTitle('${ref.watch(cardsProvider).length}')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => open(const CardsScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.bookmark_outline),
            title: Text(t.myProductsTitle('${ref.watch(myProductsProvider).length}')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => open(const MyProductsScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: Text(t.myStoresTitle('${ref.watch(customStoresProvider).length}')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => open(const MyStoresScreen()),
          ),
          section(t.backupTitle),
          const _GoogleSyncTile(),
          const _BackupTiles(),
          section(t.settingsTitle),
          const _Settings(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------------------------------ cards

class CardsScreen extends ConsumerWidget {
  const CardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final cards = ref.watch(cardsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t.cardsTitle('${cards.length}'))),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        key: const Key('card-add'),
        icon: const Icon(Icons.add),
        label: Text(t.add),
        onPressed: () => _add(context, ref),
      ),
      body: cards.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(t.cardsEmpty, textAlign: TextAlign.center),
              ),
            )
          : ListView(
              children: [
                for (final c in cards)
                  ListTile(
                    leading: const Icon(Icons.credit_card),
                    title: Text(c['name'] as String),
                    subtitle: Text(c['code'] as String),
                    onTap: () => _show(context, ref, c),
                  ),
              ],
            ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final name = TextEditingController();
    final code = TextEditingController();
    var format = 'code128';
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, set) => AlertDialog(
          title: Text(t.cardAdd),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('card-name'),
                controller: name,
                decoration: InputDecoration(labelText: t.cardName),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('card-code'),
                      controller: code,
                      decoration: InputDecoration(labelText: t.cardNumber),
                    ),
                  ),
                  IconButton(
                    tooltip: t.scanBarcode,
                    icon: const Icon(Icons.qr_code_scanner),
                    onPressed: () async {
                      final r = await scanBarcode(context);
                      if (r != null) {
                        set(() {
                          code.text = r.code;
                          format = r.format;
                        });
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: Text(t.cancel)),
            FilledButton(key: const Key('card-save'), onPressed: () => Navigator.pop(d, true), child: Text(t.save)),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty || code.text.trim().isEmpty) return;
    await ref.read(cardsProvider.notifier).add({
      'id': LocalStore.newId(),
      'name': name.text.trim(),
      'code': code.text.trim(),
      'format': format,
    });
  }

  Future<void> _show(BuildContext context, WidgetRef ref, J c) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (s) {
      final t = AppLocalizations.of(s);
      final b = switch (c['format']) {
        'ean13' => bw.Barcode.ean13(),
        'ean8' => bw.Barcode.ean8(),
        'qrCode' => bw.Barcode.qrCode(),
        'upcA' => bw.Barcode.upcA(),
        _ => bw.Barcode.code128(),
      };
      return SafeArea(
        child: Container(
          color: Colors.white,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                c['name'] as String,
                style: const TextStyle(color: Colors.black, fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              bw.BarcodeWidget(
                barcode: b,
                data: c['code'] as String,
                height: c['format'] == 'qrCode' ? 220 : 120,
                width: c['format'] == 'qrCode' ? 220 : double.infinity,
                errorBuilder: (_, _) =>
                    bw.BarcodeWidget(barcode: bw.Barcode.code128(), data: c['code'] as String, height: 120),
              ),
              const SizedBox(height: 16),
              TextButton.icon(
                icon: const Icon(Icons.delete_outline),
                label: Text(t.delete),
                onPressed: () async {
                  await ref.read(cardsProvider.notifier).remove(c['id']);
                  if (s.mounted) Navigator.pop(s);
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

// ------------------------------------------------------------------------------------------ products & stores

class MyProductsScreen extends ConsumerWidget {
  const MyProductsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final mine = ref.watch(myProductsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t.myProductsTitle('${mine.length}'))),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        onPressed: () => openProductEditor(context),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        children: [
          for (final p in mine)
            ListTile(
              title: Text(myProductTitle(p)),
              subtitle: Text(
                [
                  ?p['brand'] as String?,
                  categoryLabel(t, p['category'] as String?),
                  if ((p['barcodes'] as List? ?? const []).isNotEmpty) '▮▯▮ ${(p['barcodes'] as List).length}',
                ].join(' · '),
              ),
              onTap: () => openProductEditor(context, existing: p),
              trailing: PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'prices') await showPriceHistory(context, ref, myProduct(p));
                  if (v == 'delete') await ref.read(myProductsProvider.notifier).remove(p['id']);
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'prices', child: Text(t.priceHistory)),
                  PopupMenuItem(value: 'delete', child: Text(t.delete)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class MyStoresScreen extends ConsumerWidget {
  const MyStoresScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final stores = ref.watch(customStoresProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t.myStoresTitle('${stores.length}'))),
      body: ListView(
        children: [
          Padding(padding: const EdgeInsets.all(16), child: Text(t.myStoresHelp)),
          for (final s in stores)
            ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: Text(s['name'] as String),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => ref.read(customStoresProvider.notifier).remove(s['code']),
              ),
            ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------------------------------ backup & sync

class _BackupTiles extends ConsumerWidget {
  const _BackupTiles();

  Future<void> _restore(BuildContext context, WidgetRef ref, String? text) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (text == null || text.trim().isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t.restoreTitle),
        content: Text(t.restoreBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(
            key: const Key('restore-confirm'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(t.restore),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final n = await ref.read(storeProvider).importAll(text);
      invalidateAll(ref.invalidate);
      messenger.showSnackBar(SnackBar(content: Text(t.restored('$n'))));
    } on FormatException {
      messenger.showSnackBar(SnackBar(content: Text(t.notABackup)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    String export() => ref.read(storeProvider).exportAll();
    return Column(
      children: [
        if (!kIsWeb)
          ListTile(
            leading: const Icon(Icons.ios_share),
            title: Text(t.backupSave),
            subtitle: Text(t.backupHelp),
            onTap: () async {
              final dir = await getTemporaryDirectory();
              final f = File('${dir.path}/dobry-koszyk-lite-${DateTime.now().toIso8601String().substring(0, 10)}.json');
              await f.writeAsString(export());
              await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: 'application/json')]));
            },
          ),
        ListTile(
          leading: const Icon(Icons.copy),
          title: Text(t.backupCopy),
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: export()));
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.copied)));
          },
        ),
        ListTile(
          leading: const Icon(Icons.file_open_outlined),
          title: Text(t.restoreFile),
          onTap: () async {
            final files = await FilePicker.pickFiles(type: FileType.any);
            if (files.isEmpty || !context.mounted) return;
            final text = utf8.decode(await files.first.xFile.readAsBytes(), allowMalformed: true);
            if (context.mounted) await _restore(context, ref, text);
          },
        ),
        ListTile(
          leading: const Icon(Icons.content_paste),
          title: Text(t.restoreClipboard),
          onTap: () async {
            final d = await Clipboard.getData(Clipboard.kTextPlain);
            if (context.mounted) await _restore(context, ref, d?.text);
          },
        ),
      ],
    );
  }
}

class _GoogleSyncTile extends ConsumerStatefulWidget {
  const _GoogleSyncTile();
  @override
  ConsumerState<_GoogleSyncTile> createState() => _GoogleSyncTileState();
}

class _GoogleSyncTileState extends ConsumerState<_GoogleSyncTile> {
  bool busy = false;

  Future<void> _run(Future<void> Function() job) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => busy = true);
    try {
      await job();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(t.syncFailed('$e'))));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final s = ref.watch(syncProvider);
    if (!ref.watch(googleSyncSupportedProvider)) {
      return ListTile(
        leading: const Icon(Icons.cloud_off_outlined),
        title: Text(t.syncTitle),
        subtitle: Text(t.syncUnavailable),
      );
    }
    final spinner = busy
        ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2))
        : null;
    if (s['email'] == null) {
      return ListTile(
        key: const Key('sync-link'),
        leading: const Icon(Icons.cloud_outlined),
        title: Text(t.syncTitle),
        subtitle: Text(t.syncHelp),
        isThreeLine: true,
        trailing: spinner,
        onTap: busy
            ? null
            : () => _run(() async {
                final n = ref.read(syncProvider.notifier);
                final remoteAt = await n.link();
                var restore = false;
                if (remoteAt != null && context.mounted) {
                  restore =
                      await showDialog<bool>(
                        context: context,
                        barrierDismissible: false,
                        builder: (c) => AlertDialog(
                          title: Text(t.syncFound(fmtDate(c, remoteAt.substring(0, 10)))),
                          content: Text(t.syncFoundBody),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.syncMerge)),
                            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.restore)),
                          ],
                        ),
                      ) ??
                      false;
                }
                await n.sync(restore: restore);
              }),
      );
    }
    final last = s['last_sync_at'] as String?;
    return ListTile(
      leading: const Icon(Icons.cloud_done_outlined),
      title: Text(t.syncTitle),
      subtitle: Text(t.syncStatus(s['email'] as String, last == null ? '—' : fmtDate(context, last.substring(0, 10)))),
      trailing:
          spinner ??
          PopupMenuButton<String>(
            onSelected: (v) => _run(() async {
              if (v == 'sync') await ref.read(syncProvider.notifier).sync();
              if (v == 'unlink') await ref.read(syncProvider.notifier).unlink();
            }),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'sync', child: Text(t.syncNow)),
              PopupMenuItem(value: 'unlink', child: Text(t.syncUnlink)),
            ],
          ),
      onTap: busy ? null : () => _run(() => ref.read(syncProvider.notifier).sync()),
    );
  }
}

// ------------------------------------------------------------------------------------------ settings

class _Settings extends ConsumerWidget {
  const _Settings();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final budget = s['budget_grosze'] as int?;
    Future<void> resched() =>
        rescheduleExpiryReminders(ref.read(pantryProvider), ref.read(settingsProvider), DateTime.now());
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.language),
          title: Text(t.language),
          trailing: DropdownButton<String?>(
            value: s['lang'] as String?,
            items: [
              DropdownMenuItem(value: null, child: Text(t.languageSystem)),
              const DropdownMenuItem(value: 'pl', child: Text('Polski')),
              const DropdownMenuItem(value: 'ru', child: Text('Русский')),
              const DropdownMenuItem(value: 'en', child: Text('English')),
            ],
            onChanged: (v) => n.patch({'lang': v}),
          ),
        ),
        ListTile(
          key: const Key('budget'),
          leading: const Icon(Icons.savings_outlined),
          title: Text(t.monthlyBudget),
          subtitle: Text(budget == null ? t.notSet : formatPln(budget, locale: langOf(context))),
          onTap: () async {
            final c = TextEditingController(text: budget == null ? '' : '${budget ~/ 100}');
            final v = await showDialog<String>(
              context: context,
              builder: (d) => AlertDialog(
                title: Text(t.monthlyBudget),
                content: TextField(
                  key: const Key('budget-input'),
                  controller: c,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(suffixText: 'zł'),
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(d), child: Text(t.cancel)),
                  FilledButton(
                    key: const Key('budget-ok'),
                    onPressed: () => Navigator.pop(d, c.text),
                    child: Text(t.ok),
                  ),
                ],
              ),
            );
            if (v != null) await n.patch({'budget_grosze': parsePlnInput(v)});
          },
        ),
        SwitchListTile(
          secondary: const Icon(Icons.notifications_outlined),
          title: Text(t.reminders),
          subtitle: Text(t.remindersHelp('${(s['notify_days'] as int?) ?? 2}')),
          value: s['notify_enabled'] != false,
          onChanged: (v) async {
            if (v) await requestNotificationPermission();
            await n.patch({'notify_enabled': v});
            await resched();
          },
        ),
        ListTile(
          leading: const SizedBox(width: 24),
          title: Text(t.remindDaysBefore),
          trailing: DropdownButton<int>(
            value: (s['notify_days'] as int?) ?? 2,
            items: [
              for (final d in [0, 1, 2, 3, 5, 7]) DropdownMenuItem(value: d, child: Text('$d')),
            ],
            onChanged: (v) async {
              await n.patch({'notify_days': v});
              await resched();
            },
          ),
        ),
      ],
    );
  }
}
