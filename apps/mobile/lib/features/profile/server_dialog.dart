import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../l10n/generated/app_localizations.dart';

/// Lets the user point the app at another backend (e.g. a laptop on the same Wi-Fi during testing).
Future<void> showServerUrlDialog(BuildContext context, WidgetRef ref) async {
  final t = AppLocalizations.of(context);
  final ctrl = TextEditingController(text: ref.read(apiProvider).baseUrl);
  final url = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(t.serverAddress),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(hintText: t.serverAddressHint),
          ),
          const SizedBox(height: 8),
          Text(t.serverAddressHelp, style: Theme.of(c).textTheme.bodySmall),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(t.cancel)),
        FilledButton(onPressed: () => Navigator.pop(c, ctrl.text), child: Text(t.save)),
      ],
    ),
  );
  if (url != null && url.trim().isNotEmpty) {
    await ref.read(settingsProvider.notifier).setServerUrl(url);
  }
}
