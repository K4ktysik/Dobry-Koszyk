import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/api.dart';
import '../../core/labels.dart';
import '../../core/money.dart';
import '../../data/providers.dart';
import '../../design/badges.dart';
import '../../design/buttons.dart';
import '../../design/cards.dart';
import '../../design/states.dart';
import '../../l10n/generated/app_localizations.dart';
import 'generate_screen.dart';

class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key});
  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  String? selectedDay; // ISO date or null = all days

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final plan = ref.watch(planProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(t.navMenu),
        actions: [
          IconButton(
            tooltip: t.recipesTitle,
            icon: const Icon(Icons.menu_book_outlined),
            onPressed: () => context.push('/recipes'),
          ),
          IconButton(
            tooltip: t.planHistory,
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: () => _history(context),
          ),
          IconButton(
            tooltip: t.regenerate,
            icon: const Icon(Icons.refresh),
            onPressed: () => context.push('/generate'),
          ),
        ],
      ),
      body: plan.when(
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(planProvider)),
        data: (p) => p == null
            ? EmptyState(
                icon: Icons.restaurant_menu,
                title: t.noPlanTitle,
                message: t.noPlanDesc,
                action: PrimaryButton(
                  label: t.generatePlan,
                  icon: Icons.auto_awesome,
                  expand: false,
                  onPressed: () => context.push('/generate'),
                ),
              )
            : RefreshIndicator(
                onRefresh: () => ref.refresh(planProvider.future),
                child: PlanView(
                  plan: p,
                  selectedDay: selectedDay,
                  onSelectDay: (d) => setState(() => selectedDay = d),
                  editable: true,
                ),
              ),
      ),
    );
  }

  Future<void> _history(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final list = ref.read(planProvider.notifier).history();
    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      builder: (c) => ListView(
        shrinkWrap: true,
        children: [
          ListTile(title: Text(t.planHistory, style: Theme.of(c).textTheme.titleLarge)),
          for (final p in list)
            ListTile(
              leading: Icon(p['status'] == 'active' ? Icons.event_available : Icons.history),
              title: Text(t.weekOf(DateFormat.yMMMd(lang).format(DateTime.parse(p['week_start'] as String)))),
              trailing: Text(formatPln((p['summary'] as Map?)?['basket_total_grosze'] as int?, locale: lang)),
              onTap: () {
                Navigator.pop(c);
                context.push('/plans/${p['id']}');
              },
            ),
        ],
      ),
    );
  }
}

/// Read-only view of a past/other plan.
class PlanByIdScreen extends ConsumerWidget {
  const PlanByIdScreen({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final f = ref.watch(_planById(id));
    return Scaffold(
      appBar: AppBar(title: Text(t.planHistory)),
      body: f.when(
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(error: e),
        data: (p) => PlanView(plan: p, editable: false),
      ),
    );
  }
}

final _planById = FutureProvider.family<Json, int>((ref, id) async {
  await ref.watch(planProvider.future);
  return ref.read(planProvider.notifier).history().firstWhere((p) => p['id'] == id);
});

class PlanView extends ConsumerWidget {
  const PlanView({super.key, required this.plan, this.selectedDay, this.onSelectDay, required this.editable});
  final Json plan;
  final String? selectedDay;
  final ValueChanged<String?>? onSelectDay;
  final bool editable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final labels = Labels.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final s = plan['summary'] as Json;
    final items = (plan['items'] as List).cast<Json>();
    final days = items.map((i) => i['day'] as String).toSet().toList()..sort();
    final demo = s['demo_prices'] == true;
    final shown = selectedDay == null ? items : items.where((i) => i['day'] == selectedDay).toList();
    final dayFmt = DateFormat.EEEE(lang);
    final dateFmt = DateFormat.MMMd(lang);
    final wide = MediaQuery.sizeOf(context).width >= 700;

    final summary = _SummaryCard(plan: plan, demo: demo);
    final dayChips = SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          if (onSelectDay != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(t.weekOf(dateFmt.format(DateTime.parse(plan['week_start'] as String)))),
                selected: selectedDay == null,
                onSelected: (_) => onSelectDay!(null),
              ),
            ),
          if (onSelectDay != null)
            for (final d in days)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('${labels.days()[DateTime.parse(d).weekday - 1]} ${DateTime.parse(d).day}'),
                  selected: selectedDay == d,
                  onSelected: (_) => onSelectDay!(d),
                ),
              ),
        ],
      ),
    );

    final list = <Widget>[];
    String? currentDay;
    for (final it in shown) {
      if (it['day'] != currentDay) {
        currentDay = it['day'] as String;
        final dt = DateTime.parse(currentDay);
        list.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
            child: Text(
              '${toBeginningOfSentenceCase(dayFmt.format(dt))}, ${dateFmt.format(dt)}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        );
      }
      final notes = it['notes'] as Json? ?? {};
      final noteText = [
        if (notes['prepared_ahead_days'] != null) t.preparedAhead('${notes['prepared_ahead_days']}'),
        if (notes['freeze'] == true) t.freezeNote,
        if (notes['alternatives'] is Map && (notes['alternatives'] as Map).isNotEmpty)
          t.usingAlternative((notes['alternatives'] as Map).values.join(', ')),
      ].join(' · ');
      list.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: RecipeCard(
            code: it['recipe_code'] as String,
            title: it['title'] as String,
            mealLabel: labels.meal(it['meal_type'] as String),
            minutes: it['total_minutes'] as int,
            kcal: it['kcal_per_portion'] as int?,
            costPerPortion: it['cost_per_portion_grosze'] as int?,
            portions: parseNum(it['portions']) ?? 1,
            cooked: it['cooked'] == true,
            demo: demo,
            notes: noteText.isEmpty ? null : noteText,
            onTap: () => context.push('/recipes/${it['recipe_id']}?servings=${(parseNum(it['portions']) ?? 1).ceil()}'),
            onReplace: editable ? () => _replace(context, ref, it) : null,
            onCooked: editable ? () => _cooked(context, ref, it) : null,
            onPortions: editable ? () => _portions(context, ref, it) : null,
          ),
        ),
      );
    }

    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 360,
            child: ListView(padding: const EdgeInsets.all(16), children: [summary]),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [dayChips, ...list]),
          ),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [summary, const SizedBox(height: 12), dayChips, ...list],
    );
  }

  Future<void> _replace(BuildContext context, WidgetRef ref, Json item) async {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final notifier = ref.read(planProvider.notifier);
    final alts = await _guard(context, () => notifier.alternatives(item['id'] as int));
    if (alts == null || !context.mounted) return;
    final choice = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (c, scroll) => ListView(
          controller: scroll,
          children: [
            ListTile(title: Text(t.alternativesTitle, style: Theme.of(c).textTheme.titleLarge)),
            ListTile(
              leading: const Icon(Icons.auto_awesome),
              title: Text(t.autoPick, style: const TextStyle(fontWeight: FontWeight.w700)),
              onTap: () => Navigator.pop(c, 0),
            ),
            const Divider(),
            for (final a in alts.cast<Json>())
              ListTile(
                title: Text(a['title'] as String),
                subtitle: Text(t.minutesShort('${a['total_minutes']}')),
                trailing: Text('~${formatPln(a['estimated_cost_grosze'] as int, locale: lang)}'),
                onTap: () => Navigator.pop(c, a['recipe_id'] as int),
              ),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    await _guard(context, () => notifier.replace(item['id'] as int, recipeId: choice == 0 ? null : choice));
  }

  Future<void> _cooked(BuildContext context, WidgetRef ref, Json item) async {
    final t = AppLocalizations.of(context);
    final r = await _guard(
      context,
      () => ref.read(planProvider.notifier).setCooked(item['id'] as int, item['cooked'] != true),
    );
    if (r != null && context.mounted && item['cooked'] != true) {
      final missing = (r['not_in_pantry'] as List?)?.length ?? 0;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${t.markCooked} ✓${missing > 0 ? ' · ${t.pantryTitle}: −$missing' : ''}')),
      );
    }
  }

  Future<void> _portions(BuildContext context, WidgetRef ref, Json item) async {
    final t = AppLocalizations.of(context);
    var pct = item['portions_pct'] as int;
    final result = await showDialog<int>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(t.changePortions),
          content: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: pct > 50 ? () => set(() => pct -= 50) : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text((pct / 100).toStringAsFixed(pct % 100 == 0 ? 0 : 1), style: Theme.of(c).textTheme.headlineMedium),
              IconButton(
                onPressed: pct < 2000 ? () => set(() => pct += 50) : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(t.cancel)),
            FilledButton(onPressed: () => Navigator.pop(c, pct), child: Text(t.save)),
          ],
        ),
      ),
    );
    if (result != null && result != item['portions_pct'] && context.mounted) {
      await _guard(context, () => ref.read(planProvider.notifier).setPortions(item['id'] as int, result));
    }
  }
}

Future<T?> _guard<T>(BuildContext context, Future<T> Function() fn) async {
  try {
    return await fn();
  } catch (e) {
    if (context.mounted) {
      final t = AppLocalizations.of(context);
      final lang = Localizations.localeOf(context).languageCode;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(explainPlanError(t, ApiException.from(e), lang))));
    }
    return null;
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.plan, required this.demo});
  final Json plan;
  final bool demo;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final s = plan['summary'] as Json;
    final scheme = Theme.of(context).colorScheme;
    final budget = s['budget_grosze'] as int?;
    final total = s['basket_total_grosze'] as int;
    final left = s['budget_remaining_grosze'] as int?;
    final asOf = s['prices_as_of'] == null ? null : DateTime.parse(s['prices_as_of'] as String).toLocal();
    final weekStart = DateTime.parse(plan['week_start'] as String);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.weekOf(DateFormat.yMMMMd(lang).format(weekStart)),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: scheme.primary),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: StatTile(
                    label: t.basketCost,
                    value: formatPln(total, locale: lang),
                    emphasis: true,
                  ),
                ),
                if (budget != null)
                  Expanded(
                    child: StatTile(
                      label: t.budgetLabel,
                      value: formatPln(budget, locale: lang),
                    ),
                  ),
                if (left != null)
                  Expanded(
                    child: StatTile(
                      label: left < 0 ? t.overBudget : t.budgetLeft,
                      value: formatPln(left.abs(), locale: lang),
                      color: left < 0 ? scheme.error : scheme.primary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            BudgetProgress(spent: total, budget: budget),
            const SizedBox(height: 14),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                StatTile(
                  label: t.promoSavings,
                  value: formatPln(s['promo_savings_grosze'] as int, locale: lang),
                ),
                StatTile(
                  label: t.usedCost,
                  value: formatPln(s['used_ingredients_cost_grosze'] as int, locale: lang),
                ),
                StatTile(
                  label: t.leftoverValue,
                  value: formatPln(s['leftover_value_grosze'] as int, locale: lang),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (demo) const DemoBadge(),
                Text(
                  '${t.priceCoverage('${s['price_coverage_pct']}')} · ${t.freshPrices('${s['fresh_price_pct'] ?? 0}')}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (asOf != null)
                  Text(
                    '· ${t.pricesAsOf(DateFormat.yMd(lang).add_Hm().format(asOf))}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
            if (demo) ...[
              const SizedBox(height: 10),
              InfoBanner(text: t.demoPricesBanner, warning: true, icon: Icons.science_outlined),
            ],
            const _ExcludedBanner(),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  (s['solver'] as Map?)?['status'] == 'exact_online' ? Icons.cloud_done_outlined : Icons.phone_android,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    (s['solver'] as Map?)?['status'] == 'exact_online' ? t.computedExact : t.computedOffline,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              icon: Icons.shopping_basket_outlined,
              label: '${t.goToShopping} · ${t.itemsToBuy('${s['items_count']}')}',
              onPressed: () => context.go('/shopping'),
            ),
          ],
        ),
      ),
    );
  }
}

/// "The menu has meals with excluded products — replace them": after exclusions changed in the settings.
class _ExcludedBanner extends ConsumerStatefulWidget {
  const _ExcludedBanner();
  @override
  ConsumerState<_ExcludedBanner> createState() => _ExcludedBannerState();
}

class _ExcludedBannerState extends ConsumerState<_ExcludedBanner> {
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final n = ref.watch(excludedMealsProvider).value?.length ?? 0;
    if (n == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Card(
        color: Theme.of(context).colorScheme.errorContainer,
        child: ListTile(
          leading: const Icon(Icons.block),
          title: Text(t.planHasExcluded('$n')),
          trailing: busy
              ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2))
              : TextButton(
                  key: const Key('replace-excluded'),
                  onPressed: () async {
                    setState(() => busy = true);
                    try {
                      await ref.read(planProvider.notifier).applyExclusions();
                    } finally {
                      if (mounted) setState(() => busy = false);
                    }
                  },
                  child: Text(t.planReplaceExcluded),
                ),
        ),
      ),
    );
  }
}
