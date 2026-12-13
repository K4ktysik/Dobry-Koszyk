import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../l10n/generated/app_localizations.dart';

/// Profile section: back up / sync the user's data in their own Google Drive (app-data folder).
class GoogleSyncSection extends ConsumerStatefulWidget {
  const GoogleSyncSection({super.key});

  @override
  ConsumerState<GoogleSyncSection> createState() => _GoogleSyncSectionState();
}

class _GoogleSyncSectionState extends ConsumerState<GoogleSyncSection> {
  bool busy = false;

  String _date(String? iso) {
    if (iso == null) return AppLocalizations.of(context).syncNever;
    final lang = Localizations.localeOf(context).languageCode;
    return DateFormat.yMd(lang).add_Hm().format(DateTime.parse(iso).toLocal());
  }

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

  Future<void> _link() async {
    final t = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.cloud_outlined),
        title: Text(t.syncConsentTitle),
        content: Text(t.syncHelp),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.syncSignIn)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _run(() async {
      final notifier = ref.read(syncProvider.notifier);
      final remoteAt = await notifier.link();
      var restore = false;
      if (remoteAt != null && mounted) {
        restore =
            await showDialog<bool>(
              context: context,
              barrierDismissible: false,
              builder: (c) => AlertDialog(
                title: Text(t.syncFoundTitle(_date(remoteAt))),
                content: Text(t.syncFoundBody),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.syncMerge)),
                  FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.syncRestore)),
                ],
              ),
            ) ??
            false;
      }
      await notifier.sync(restore: restore);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.syncDone)));
    });
  }

  /// Mini App: always synced with our server; the user can delete the server copy (RODO).
  Widget _telegram(BuildContext context, Json state) {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          leading: const Icon(Icons.cloud_done_outlined),
          title: Text(t.tgSyncTitle),
          subtitle: Text(
            '${t.tgSyncHelp}\n${t.syncStatus(state['email'] as String? ?? 'Telegram', _date(state['last_sync_at'] as String?))}',
          ),
          isThreeLine: true,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            children: [
              FilledButton.tonalIcon(
                key: const Key('sync-now'),
                onPressed: busy
                    ? null
                    : () => _run(() async {
                        final n = ref.read(syncProvider.notifier);
                        if (!n.linked) await n.link();
                        await n.sync();
                        messenger.showSnackBar(SnackBar(content: Text(t.syncDone)));
                      }),
                icon: const Icon(Icons.sync),
                label: Text(t.syncNow),
              ),
              TextButton(
                key: const Key('tg-delete'),
                onPressed: busy ? null : _deleteServerData,
                child: Text(t.tgDelete),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: SelectableText(
            '${t.privacyPolicy}: ${ref.read(apiProvider).baseUrl}/privacy',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }

  Future<void> _deleteServerData() async {
    final t = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t.tgDelete),
        content: Text(t.tgDeleteConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(
            key: const Key('tg-delete-confirm'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(t.tgDelete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    await _run(() async {
      await ref.read(syncProvider.notifier).deleteServerCopy();
      messenger.showSnackBar(SnackBar(content: Text(t.tgDeleted)));
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = ref.watch(syncProvider);
    final supported = ref.watch(googleSyncSupportedProvider);
    final linked = state['email'] != null;
    if (ref.watch(telegramProvider) != null) return _telegram(context, state);
    if (!supported) {
      return ListTile(
        leading: const Icon(Icons.cloud_off_outlined),
        title: Text(t.syncTitle),
        subtitle: Text(t.syncUnsupported),
      );
    }
    if (!linked) {
      return ListTile(
        key: const Key('sync-link'),
        leading: const Icon(Icons.cloud_outlined),
        title: Text(t.syncTitle),
        subtitle: Text(t.syncHelp),
        isThreeLine: true,
        trailing: busy ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2)) : null,
        onTap: busy ? null : _link,
      );
    }
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.cloud_done_outlined),
          title: Text(t.syncTitle),
          subtitle: Text(t.syncStatus(state['email'] as String, _date(state['last_sync_at'] as String?))),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            children: [
              FilledButton.tonalIcon(
                key: const Key('sync-now'),
                onPressed: busy
                    ? null
                    : () {
                        final messenger = ScaffoldMessenger.of(context);
                        _run(() async {
                          await ref.read(syncProvider.notifier).sync();
                          messenger.showSnackBar(SnackBar(content: Text(t.syncDone)));
                        });
                      },
                icon: busy
                    ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.sync),
                label: Text(t.syncNow),
              ),
              TextButton(
                onPressed: busy ? null : () => _run(() => ref.read(syncProvider.notifier).unlink()),
                child: Text(t.syncUnlink),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
