import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../l10n/generated/app_localizations.dart';

/// Exclude an ingredient for the household and immediately re-plan the meals that need it (other meals stay).
/// Shows how many meals were replaced, with an action to allow the product again.
Future<bool> excludeAndReplan(
  BuildContext context,
  WidgetRef ref,
  String code,
  String name, {
  bool confirm = true,
}) async {
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  if (confirm) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.block),
        title: Text(t.excludeConfirmTitle(name)),
        content: Text(t.excludeConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(
            key: const Key('exclude-confirm'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(t.excludeIngredient),
          ),
        ],
      ),
    );
    if (ok != true) return false;
  }
  await ref.read(sessionProvider.notifier).setExcluded(code, true);
  var replaced = 0;
  try {
    if (ref.read(planProvider).value != null) replaced = await ref.read(planProvider.notifier).applyExclusions();
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('$e')));
    return true;
  }
  messenger.showSnackBar(
    SnackBar(
      content: Text(t.excludeDone(name, '$replaced')),
      action: SnackBarAction(
        label: t.excludeUndo,
        onPressed: () => ref.read(sessionProvider.notifier).setExcluded(code, false),
      ),
    ),
  );
  return true;
}
