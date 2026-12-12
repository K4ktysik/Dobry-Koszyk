import 'dart:convert';
import 'dart:io' show File;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/providers.dart';
import '../../l10n/generated/app_localizations.dart';

/// Backup without any account: a JSON file the user keeps wherever they like (Google Drive, Files, a chat…),
/// restored after reinstalling. Complements Android's automatic backup and the optional Google Drive sync.
class BackupSection extends ConsumerWidget {
  const BackupSection({super.key});

  Future<void> _restore(BuildContext context, WidgetRef ref, String? text) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (text == null || text.trim().isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.restore),
        title: Text(t.backupRestoreTitle),
        content: Text(t.backupRestoreBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(
            key: const Key('backup-restore-confirm'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(t.backupRestoreFile.split(' ').first),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final n = await ref.read(storeProvider).importAll(text);
      reloadUserData(ref);
      messenger.showSnackBar(SnackBar(content: Text(t.backupRestored('$n'))));
    } on FormatException {
      messenger.showSnackBar(SnackBar(content: Text(t.backupInvalid)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    String export() => ref.read(storeProvider).exportAll();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: const Icon(Icons.save_alt),
          title: Text(t.backupTitle),
          subtitle: Text(t.backupHelp),
          isThreeLine: true,
        ),
        if (!kIsWeb)
          ListTile(
            key: const Key('backup-save'),
            leading: const Icon(Icons.ios_share),
            title: Text(t.backupSave),
            onTap: () async {
              final day = DateTime.now().toIso8601String().substring(0, 10);
              final dir = await getTemporaryDirectory();
              final f = File('${dir.path}/dobry-koszyk-$day.json');
              await f.writeAsString(export());
              await SharePlus.instance.share(
                ShareParams(
                  files: [XFile(f.path, mimeType: 'application/json')],
                  subject: f.uri.pathSegments.last,
                ),
              );
            },
          ),
        ListTile(
          key: const Key('backup-copy'),
          leading: const Icon(Icons.copy),
          title: Text(t.backupCopy),
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: export()));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.copiedToClipboard)));
            }
          },
        ),
        ListTile(
          key: const Key('backup-restore-file'),
          leading: const Icon(Icons.file_open_outlined),
          title: Text(t.backupRestoreFile),
          onTap: () async {
            final files = await FilePicker.pickFiles(type: FileType.any);
            if (files.isEmpty || !context.mounted) return;
            final text = utf8.decode(await files.first.xFile.readAsBytes(), allowMalformed: true);
            if (context.mounted) await _restore(context, ref, text);
          },
        ),
        ListTile(
          key: const Key('backup-restore-clipboard'),
          leading: const Icon(Icons.content_paste),
          title: Text(t.backupRestoreClipboard),
          onTap: () async {
            final data = await Clipboard.getData(Clipboard.kTextPlain);
            if (context.mounted) await _restore(context, ref, data?.text);
          },
        ),
      ],
    );
  }
}
