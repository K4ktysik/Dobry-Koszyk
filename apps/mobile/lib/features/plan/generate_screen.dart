import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api.dart';
import '../../core/labels.dart';
import '../../core/money.dart';
import '../../data/providers.dart';
import '../../design/badges.dart';
import '../../design/buttons.dart';
import '../../l10n/generated/app_localizations.dart';

/// Runs plan generation. While the request runs we only say that the calculation is in progress (we do
/// not fake per-stage progress); afterwards we list the stages the server actually executed, with timings.
class GenerateScreen extends ConsumerStatefulWidget {
  const GenerateScreen({super.key, this.mode});
  final String? mode;

  @override
  ConsumerState<GenerateScreen> createState() => _GenerateScreenState();
}

class _GenerateScreenState extends ConsumerState<GenerateScreen> {
  Json? plan;
  ApiException? error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    setState(() {
      plan = null;
      error = null;
    });
    try {
      final p = await ref.read(planProvider.notifier).generate(mode: widget.mode);
      if (mounted) setState(() => plan = p);
    } catch (e) {
      if (mounted) setState(() => error = ApiException.from(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final labels = Labels.of(context);
    final tt = Theme.of(context).textTheme;
    final lang = Localizations.localeOf(context).languageCode;
    final stages = ((plan?['summary'] as Json?)?['stages'] as List?)?.cast<Json>() ?? [];
    return Scaffold(
      appBar: AppBar(title: Text(t.generatingTitle), automaticallyImplyLeading: false),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (plan == null && error == null) ...[
              const SizedBox(height: 40),
              const Center(child: SizedBox.square(dimension: 64, child: CircularProgressIndicator(strokeWidth: 5))),
              const SizedBox(height: 24),
              Text(t.generatingInProgress, textAlign: TextAlign.center, style: tt.titleMedium),
              const SizedBox(height: 24),
              for (final code in const [
                'fetch_offers',
                'check_pantry',
                'filter_recipes',
                'optimize_menu_and_basket',
                'calculate_packages',
                'verify_constraints',
                'build_shopping_list',
              ])
                ListTile(
                  leading: const Icon(Icons.radio_button_unchecked),
                  title: Text(labels.stage(code)),
                  dense: true,
                ),
            ],
            if (plan != null) ...[
              Text(t.generationDone, style: tt.titleLarge),
              const SizedBox(height: 12),
              for (final s in stages)
                ListTile(
                  leading: Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary),
                  title: Text(labels.stage(s['code'] as String)),
                  trailing: Text('${s['ms']} ms', style: tt.bodySmall),
                  dense: true,
                ),
              const SizedBox(height: 16),
              if (plan!['summary']['demo_prices'] == true) InfoBanner(text: t.demoPricesBanner, warning: true),
              const SizedBox(height: 16),
              PrimaryButton(label: t.seePlan, onPressed: () => context.go('/plan')),
            ],
            if (error != null) ...[
              const SizedBox(height: 24),
              Icon(Icons.info_outline, size: 56, color: Theme.of(context).colorScheme.secondary),
              const SizedBox(height: 16),
              Text(explainPlanError(t, error!, lang), textAlign: TextAlign.center, style: tt.titleMedium),
              const SizedBox(height: 8),
              if (error!.code == 'budget_too_low')
                Text(t.allergenNeverRelaxed, textAlign: TextAlign.center, style: tt.bodySmall),
              const SizedBox(height: 24),
              PrimaryButton(label: t.editSettings, onPressed: () => context.push('/settings/planning')),
              const SizedBox(height: 12),
              SecondaryButton(label: t.retry, onPressed: _run),
              const SizedBox(height: 12),
              TextButton(onPressed: () => context.go('/plan'), child: Text(t.close)),
            ],
          ],
        ),
      ),
    );
  }
}

String explainPlanError(AppLocalizations t, ApiException e, String lang) => switch (e.code) {
  'budget_too_low' => t.errBudgetTooLow(formatPln((e.details as Map?)?['min_cost_grosze'] as int?, locale: lang)),
  'no_recipes_for_slot' => t.errNoRecipes,
  'no_price_data' => t.errNoPriceData,
  'store_limit' => t.errStoreLimit,
  'network' => t.errorNetwork,
  _ => e.message.isEmpty ? t.errorGeneric : e.message,
};
