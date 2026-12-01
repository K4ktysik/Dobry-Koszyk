import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../design/badges.dart';
import '../../design/buttons.dart';
import '../../design/inputs.dart';
import '../../l10n/generated/app_localizations.dart';
import '../shared/exclusions.dart';

/// Products the household does not want. Excluding replaces the affected meals at once; "rebuild" plans the whole
/// menu again so newly allowed or cheaper ingredients can come in.
class ExcludedScreen extends ConsumerStatefulWidget {
  const ExcludedScreen({super.key});
  @override
  ConsumerState<ExcludedScreen> createState() => _ExcludedScreenState();
}

class _ExcludedScreenState extends ConsumerState<ExcludedScreen> {
  String q = '';
  final ctrl = TextEditingController();
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final profile = ref.watch(sessionProvider).value;
    final cat = ref.watch(catalogProvider).value;
    final codes = <String>{
      for (final m in ((profile?['members'] as List?) ?? const []).cast<Map>())
        ...(m['excluded_ingredients'] as List? ?? const []).cast<String>(),
    };
    final results = q.isEmpty ? null : ref.watch(ingredientSearchProvider(q));
    final hasPlan = ref.watch(planProvider).value != null;
    return Scaffold(
      appBar: AppBar(title: Text(t.excludedTitle('${codes.length}'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          InfoBanner(text: t.excludedHelp, icon: Icons.block),
          const SizedBox(height: 12),
          if (codes.isEmpty) Text(t.excludedNone),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final c in codes)
                InputChip(
                  key: Key('excluded-$c'),
                  label: Text(cat?.ingredientsByCode[c]?.name(lang) ?? c),
                  onDeleted: () => ref.read(sessionProvider.notifier).setExcluded(c, false),
                ),
            ],
          ),
          const SizedBox(height: 16),
          DkSearchBar(hint: t.excludedAddHint, controller: ctrl, onChanged: (v) => setState(() => q = v.trim())),
          if (results != null)
            ...switch (results) {
              AsyncData(:final value) => [
                for (final i in value.cast<Json>().where((i) => !codes.contains(i['code'])).take(20))
                  ListTile(
                    leading: const Icon(Icons.block),
                    title: Text(i['name'] as String),
                    onTap: () async {
                      ctrl.clear();
                      setState(() => q = '');
                      await excludeAndReplan(context, ref, i['code'] as String, i['name'] as String, confirm: false);
                    },
                  ),
              ],
              _ => const <Widget>[],
            },
          const SizedBox(height: 24),
          if (hasPlan)
            PrimaryButton(
              label: t.menuRebuild,
              icon: Icons.auto_awesome,
              loading: busy,
              onPressed: busy
                  ? null
                  : () async {
                      final messenger = ScaffoldMessenger.of(context);
                      setState(() => busy = true);
                      try {
                        final plan = ref.read(planProvider).value;
                        await ref.read(planProvider.notifier).generate(mode: plan?['optimization_mode'] as String?);
                        messenger.showSnackBar(SnackBar(content: Text(t.menuUpdated)));
                      } catch (e) {
                        messenger.showSnackBar(SnackBar(content: Text('$e')));
                      } finally {
                        if (mounted) setState(() => busy = false);
                      }
                    },
            ),
        ],
      ),
    );
  }
}
