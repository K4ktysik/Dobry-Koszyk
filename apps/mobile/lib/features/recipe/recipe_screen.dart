import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/labels.dart';
import '../../core/money.dart';
import '../../data/providers.dart';
import '../../design/badges.dart';
import '../../design/buttons.dart';
import '../../design/cards.dart';
import '../../design/inputs.dart';
import '../../design/states.dart';
import '../../l10n/generated/app_localizations.dart';
import '../shared/exclusions.dart';
import 'cooking_mode_screen.dart';

class RecipeScreen extends ConsumerStatefulWidget {
  const RecipeScreen({super.key, required this.id, this.servings});
  final int id;
  final int? servings;
  @override
  ConsumerState<RecipeScreen> createState() => _RecipeScreenState();
}

class _RecipeScreenState extends ConsumerState<RecipeScreen> {
  int? servings;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final r = ref.watch(recipeProvider((widget.id, servings ?? widget.servings)));
    return Scaffold(
      body: r.when(
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(recipeProvider)),
        data: (rec) {
          final tt = Theme.of(context).textTheme;
          final scheme = Theme.of(context).colorScheme;
          final n = rec['nutrition_per_serving'] as Json;
          final cost = rec['cost'] as Json;
          final ings = (rec['ingredients'] as List).cast<Json>();
          final allergens = (rec['allergens'] as Map).cast<String, String>();
          final refData = ref.watch(referenceProvider).value;
          final allergenNames = {
            for (final a in (refData?['allergens'] as List? ?? []).cast<Json>())
              a['code'] as String: a['name'] as String,
          };
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 220,
                actions: [
                  IconButton(
                    tooltip: t.favorite,
                    icon: Icon(rec['is_favorite'] == true ? Icons.favorite : Icons.favorite_border),
                    onPressed: () => ref.read(favoritesProvider.notifier).toggle(widget.id),
                  ),
                  IconButton(
                    tooltip: t.share,
                    icon: const Icon(Icons.ios_share),
                    onPressed: () {
                      final text = StringBuffer('${rec['title']}\n\n${t.ingredients}:\n');
                      for (final i in ings) {
                        text.writeln(
                          '- ${i['name']} ${formatQuantity(parseNum(i['quantity']), i['unit'] as String, locale: lang)}',
                        );
                      }
                      text.writeln('\n${t.steps}:');
                      for (final s in (rec['steps'] as List).cast<Json>()) {
                        text.writeln('${s['position']}. ${s['text']}');
                      }
                      Clipboard.setData(ClipboardData(text: text.toString()));
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.copiedToClipboard)));
                    },
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: RecipeImage(code: rec['code'] as String, height: 280, radius: 0),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList.list(
                  children: [
                    Text(rec['title'] as String, style: tt.headlineMedium),
                    const SizedBox(height: 8),
                    if (rec['description'] != null)
                      Text(rec['description'] as String, style: tt.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
                    if (rec['eligible'] != true) ...[
                      const SizedBox(height: 12),
                      InfoBanner(text: t.notEligible, warning: true, icon: Icons.block),
                    ],
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 20,
                      runSpacing: 12,
                      children: [
                        StatTile(label: t.prepTime, value: t.minutesShort('${rec['prep_minutes']}')),
                        StatTile(label: t.cookTime, value: t.minutesShort('${rec['cook_minutes']}')),
                        StatTile(
                          label: t.difficulty,
                          value: '●' * (rec['difficulty'] as int) + '○' * (3 - (rec['difficulty'] as int)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(child: Text(t.servings, style: tt.titleMedium)),
                        QuantityStepper(
                          value: rec['servings'] as int,
                          min: 1,
                          max: 20,
                          onChanged: (v) => setState(() => servings = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(t.costPerServing, style: tt.titleMedium)),
                                Text(
                                  formatPln(cost['per_serving_grosze'] as int?, locale: lang),
                                  style: tt.titleLarge?.copyWith(color: scheme.primary, fontWeight: FontWeight.w800),
                                ),
                                if (cost['demo_prices'] == true) ...[const SizedBox(width: 6), const DemoBadge()],
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${t.costIngredients}: ${formatPln(cost['used_ingredients_grosze'] as int, locale: lang)}',
                            ),
                            Text('${t.costPackages}: ${formatPln(cost['packages_grosze'] as int, locale: lang)}'),
                            if ((cost['unknown_prices'] as List).isNotEmpty)
                              Text(
                                '${t.priceUnknown}: ${(cost['unknown_prices'] as List).length}',
                                style: TextStyle(color: scheme.error),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('${t.nutritionPerServing} · ${t.approxNote}', style: tt.titleMedium),
                    const SizedBox(height: 10),
                    NutritionBar(
                      label: t.kcal,
                      value: n['kcal'] as num,
                      unit: t.kcal,
                      max: 900,
                      color: scheme.secondary,
                    ),
                    const SizedBox(height: 8),
                    NutritionBar(label: t.protein, value: n['protein_g'] as num, unit: 'g', max: 60),
                    const SizedBox(height: 8),
                    NutritionBar(label: t.fat, value: n['fat_g'] as num, unit: 'g', max: 60),
                    const SizedBox(height: 8),
                    NutritionBar(label: t.carbs, value: n['carbs_g'] as num, unit: 'g', max: 120),
                    const SizedBox(height: 8),
                    NutritionBar(label: t.fiber, value: n['fiber_g'] as num, unit: 'g', max: 30),
                    const SizedBox(height: 24),
                    Text(t.ingredients, style: tt.titleLarge),
                    const SizedBox(height: 8),
                    for (final i in ings)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        leading: Icon(
                          i['dropped_for_you'] == true ? Icons.remove_circle_outline : Icons.circle,
                          size: i['dropped_for_you'] == true ? 20 : 8,
                        ),
                        title: Text(
                          i['name'] as String,
                          style: TextStyle(
                            decoration: i['dropped_for_you'] == true ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        subtitle: i['optional'] == true
                            ? Text(i['dropped_for_you'] == true ? t.droppedForYou : t.optional)
                            : (i['estimate'] != null
                                  ? Text(
                                      '${i['estimate']['store']} · ${formatPln(i['estimate']['used_cost_grosze'] as int, locale: lang)}',
                                    )
                                  : Text(t.priceUnknown)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              formatQuantity(parseNum(i['quantity']), i['unit'] as String, locale: lang),
                              style: tt.titleSmall,
                            ),
                            IconButton(
                              key: Key('exclude-${i['code']}'),
                              tooltip: t.excludeIngredient,
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.block, size: 18),
                              onPressed: () => excludeAndReplan(context, ref, i['code'] as String, i['name'] as String),
                            ),
                          ],
                        ),
                      ),
                    if (allergens.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(t.allergens, style: tt.titleLarge),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final e in allergens.entries)
                            PromotionBadge(
                              label: e.value == 'may_contain'
                                  ? '${allergenNames[e.key] ?? e.key} (${t.mayContain})'
                                  : allergenNames[e.key] ?? e.key,
                              muted: e.value == 'may_contain',
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      InfoBanner(text: t.checkPackaging, warning: true, icon: Icons.warning_amber_rounded),
                    ],
                    if (rec['is_verified'] == false) ...[
                      const SizedBox(height: 8),
                      InfoBanner(text: t.recipeUnverified, icon: Icons.info_outline),
                    ],
                    const SizedBox(height: 16),
                    Text(t.equipment, style: tt.titleLarge),
                    for (final e in (rec['equipment'] as List).cast<Json>())
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Labels.equipmentIcon(
                            e['using_alternative'] == true ? e['alternative'] as String : e['code'] as String,
                          ),
                        ),
                        title: Text(e['using_alternative'] == true ? '${e['alternative_name']}' : '${e['name']}'),
                        subtitle: e['using_alternative'] == true ? Text(e['alternative_note'] as String? ?? '') : null,
                      ),
                    const SizedBox(height: 16),
                    Text(t.steps, style: tt.titleLarge),
                    for (final s in (rec['steps'] as List).cast<Json>())
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          radius: 14,
                          child: Text('${s['position']}', style: const TextStyle(fontSize: 12)),
                        ),
                        title: Text(s['text'] as String),
                        subtitle: s['timer_seconds'] != null
                            ? Text('⏱ ${t.minutesShort('${(s['timer_seconds'] as int) ~/ 60}')}')
                            : null,
                      ),
                    if (rec['storage_notes'] != null) ...[
                      const SizedBox(height: 16),
                      Text(t.storage, style: tt.titleLarge),
                      const SizedBox(height: 4),
                      Text(rec['storage_notes'] as String),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text(t.rate, style: tt.titleMedium),
                        const Spacer(),
                        for (var i = 1; i <= 5; i++)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              ((rec['rating'] as Json)['mine'] as int? ?? 0) >= i ? Icons.star : Icons.star_border,
                              color: scheme.secondary,
                            ),
                            onPressed: () => ref.read(ratingsProvider.notifier).rate(widget.id, i),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: t.startCooking,
                      icon: Icons.play_arrow_rounded,
                      onPressed: () =>
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => CookingModeScreen(recipe: rec))),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Recipe browser (search, categories, favourites, eligibility for the user).
class RecipesScreen extends ConsumerStatefulWidget {
  const RecipesScreen({super.key, this.favoritesOnly = false});
  final bool favoritesOnly;
  @override
  ConsumerState<RecipesScreen> createState() => _RecipesScreenState();
}

const _recipePageSize = 200;

class _RecipesScreenState extends ConsumerState<RecipesScreen> {
  String q = '';
  bool eligibleOnly = true;
  int offset = 0;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final list = ref.watch(recipeListProvider((q, eligibleOnly, widget.favoritesOnly)));
    final total = list.asData?.value.length ?? 0;
    return Scaffold(
      appBar: AppBar(title: Text(widget.favoritesOnly ? t.favorites : t.recipesTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: DkSearchBar(
              hint: t.search,
              onChanged: (v) => setState(() {
                q = v.trim();
                offset = 0;
              }),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: DkFilterChip(
                label: '${t.obAllergyTitle} / ${t.obDietTitle}',
                selected: eligibleOnly,
                onSelected: (v) => setState(() {
                  eligibleOnly = v;
                  offset = 0;
                }),
              ),
            ),
          ),
          Expanded(
            child: list.when(
              loading: () => const LoadingState(),
              error: (e, _) => ErrorState(error: e),
              data: (matches) {
                final items = matches.skip(offset).take(_recipePageSize).toList();
                if (items.isEmpty) return EmptyState(title: t.search, icon: Icons.search_off);
                return LayoutBuilder(
                  builder: (context, c) {
                    final cols = (c.maxWidth / 280).floor().clamp(1, 4);
                    return GridView.builder(
                      key: ValueKey((q, eligibleOnly, offset)),
                      padding: const EdgeInsets.all(16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: 220,
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        final it = items[i];
                        return Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => context.push('/recipes/${it['id']}'),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                RecipeImage(code: it['code'] as String, height: 120, radius: 0),
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        it['title'] as String,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${t.minutesShort('${it['total_minutes']}')} · ~${it['kcal_per_serving']} ${t.kcal}',
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
          if (offset > 0 || total > _recipePageSize)
            SafeArea(
              top: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    onPressed: offset > 0 ? () => setState(() => offset -= _recipePageSize) : null,
                    child: Text(t.previous),
                  ),
                  TextButton(
                    onPressed: offset + _recipePageSize < total
                        ? () => setState(() => offset += _recipePageSize)
                        : null,
                    child: Text(t.next),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
