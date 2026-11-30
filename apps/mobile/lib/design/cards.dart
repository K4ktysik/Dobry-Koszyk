import 'package:material_ui/material_ui.dart';

import '../core/money.dart';
import '../l10n/generated/app_localizations.dart';
import '../theme/colors.dart';
import '../theme/theme.dart';
import 'badges.dart';

/// Placeholder "photo" for recipes: own illustrations are not shipped yet (no third-party photos).
class RecipeImage extends StatelessWidget {
  const RecipeImage({super.key, required this.code, this.height = 120, this.radius = DkTheme.radius});
  final String code;
  final double height;
  final double radius;

  static const _palette = [
    [Color(0xFFE3EFE6), Color(0xFF43835C)],
    [Color(0xFFFCE9DF), Color(0xFFEF946C)],
    [Color(0xFFF3EEDC), Color(0xFFB8913A)],
    [Color(0xFFE6EEF3), Color(0xFF4F7FA0)],
  ];

  IconData get _icon {
    if (code.contains('zupa') || code.contains('rosol') || code.contains('krupnik') || code.contains('krem')) {
      return Icons.soup_kitchen_outlined;
    }
    if (code.contains('salatka')) return Icons.eco_outlined;
    if (code.contains('owsianka') || code.contains('jaglanka') || code.contains('jogurt')) {
      return Icons.breakfast_dining_outlined;
    }
    if (code.contains('makaron') || code.contains('spaghetti')) return Icons.ramen_dining_outlined;
    if (code.contains('losos') || code.contains('mintaj') || code.contains('tunczyk')) return Icons.set_meal_outlined;
    if (code.contains('kurczak') || code.contains('udka')) return Icons.lunch_dining_outlined;
    return Icons.restaurant_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final c = _palette[code.hashCode.abs() % _palette.length];
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              dark ? c[1].withValues(alpha: 0.35) : c[0],
              dark ? c[1].withValues(alpha: 0.15) : c[0].withValues(alpha: 0.6),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -12,
              bottom: -12,
              child: Icon(_icon, size: height * 0.9, color: c[1].withValues(alpha: 0.18)),
            ),
            Center(
              child: Icon(_icon, size: height * 0.38, color: c[1]),
            ),
          ],
        ),
      ),
    );
  }
}

class RecipeCard extends StatelessWidget {
  const RecipeCard({
    super.key,
    required this.code,
    required this.title,
    required this.mealLabel,
    required this.minutes,
    required this.kcal,
    required this.costPerPortion,
    required this.portions,
    this.cooked = false,
    this.demo = false,
    this.notes,
    this.onTap,
    this.onReplace,
    this.onCooked,
    this.onPortions,
  });
  final String code;
  final String title;
  final String mealLabel;
  final int minutes;
  final int? kcal;
  final int? costPerPortion;
  final num portions;
  final bool cooked;
  final bool demo;
  final String? notes;
  final VoidCallback? onTap;
  final VoidCallback? onReplace;
  final VoidCallback? onCooked;
  final VoidCallback? onPortions;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Semantics(
              button: true,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 92,
                        child: RecipeImage(code: code, height: 92, radius: DkTheme.radiusSmall),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  mealLabel.toUpperCase(),
                                  style: textTheme.labelSmall?.copyWith(
                                    color: scheme.primary,
                                    letterSpacing: 0.8,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (cooked) ...[
                                  const SizedBox(width: 6),
                                  Icon(Icons.check_circle, size: 14, color: scheme.primary),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium?.copyWith(
                                decoration: cooked ? TextDecoration.lineThrough : null,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 10,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                _Meta(icon: Icons.schedule, text: t.minutesShort('$minutes')),
                                if (kcal != null)
                                  _Meta(icon: Icons.local_fire_department_outlined, text: '~$kcal ${t.kcal}'),
                                _Meta(icon: Icons.people_outline, text: t.portionsCount(_fmtPortions(portions, lang))),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    costPerPortion == null
                                        ? t.priceUnknown
                                        : t.perPortion(formatPln(costPerPortion, locale: lang)),
                                    style: textTheme.titleSmall?.copyWith(
                                      color: scheme.primary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (demo) ...[const SizedBox(width: 6), const DemoBadge()],
                              ],
                            ),
                            if (notes != null) ...[
                              const SizedBox(height: 4),
                              Text(notes!, style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                IconButton(tooltip: t.replace, onPressed: onReplace, icon: const Icon(Icons.swap_horiz)),
                IconButton(
                  tooltip: t.markCooked,
                  onPressed: onCooked,
                  icon: Icon(
                    cooked ? Icons.check_circle : Icons.check_circle_outline,
                    color: cooked ? scheme.primary : null,
                  ),
                ),
                IconButton(tooltip: t.changePortions, onPressed: onPortions, icon: const Icon(Icons.tune)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _fmtPortions(num p, String lang) {
    final s = p == p.roundToDouble() ? p.round().toString() : p.toStringAsFixed(1);
    return lang == 'en' ? s : s.replaceAll('.', ',');
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: c),
        const SizedBox(width: 3),
        Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c)),
      ],
    );
  }
}

class BudgetProgress extends StatelessWidget {
  const BudgetProgress({super.key, required this.spent, required this.budget});
  final int spent;
  final int? budget;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ratio = budget == null || budget == 0 ? 0.0 : (spent / budget!).clamp(0.0, 1.0);
    final over = budget != null && spent > budget!;
    return Semantics(
      value: budget == null ? null : '${(ratio * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(
          value: budget == null ? 0 : ratio,
          minHeight: 10,
          backgroundColor: scheme.surfaceContainerHigh,
          color: over ? DkColors.danger : scheme.primary,
        ),
      ),
    );
  }
}

class NutritionBar extends StatelessWidget {
  const NutritionBar({super.key, required this.label, required this.value, required this.unit, this.max, this.color});
  final String label;
  final num value;
  final String unit;
  final num? max;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)),
            Text('~${value.round()} $unit', style: Theme.of(context).textTheme.titleSmall),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: max == null || max == 0 ? 0 : (value / max!).clamp(0, 1).toDouble(),
            minHeight: 6,
            backgroundColor: scheme.surfaceContainerHigh,
            color: color ?? scheme.primary,
          ),
        ),
      ],
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.emphasis = false, this.color});
  final String label;
  final String value;
  final bool emphasis;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: t.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 2),
        Text(
          value,
          style: (emphasis ? t.titleLarge : t.titleMedium)?.copyWith(fontWeight: FontWeight.w800, color: color),
        ),
      ],
    );
  }
}

class StoreCard extends StatelessWidget {
  const StoreCard({super.key, required this.name, required this.color, this.subtitle, this.trailing, this.onTap});
  final String name;
  final Color color;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: color,
        child: Text(
          name.characters.first,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
      ),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: trailing,
    ),
  );
}

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.title, this.subtitle, this.trailing, this.leading, this.onTap});
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? leading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      onTap: onTap,
      leading: leading,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: trailing,
    ),
  );
}

class ShoppingListItemTile extends StatelessWidget {
  const ShoppingListItemTile({
    super.key,
    required this.title,
    required this.checked,
    required this.onChanged,
    this.subtitle,
    this.price,
    this.regularPrice,
    this.promo,
    this.demo = false,
    this.note,
    this.onDelete,
    this.onPriceTap,
    this.priceHint,
  });
  final VoidCallback? onPriceTap;
  final String? priceHint;
  final String title;
  final String? subtitle;
  final bool checked;
  final ValueChanged<bool> onChanged;
  final String? price;
  final String? regularPrice;
  final String? promo;
  final bool demo;
  final String? note;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => onChanged(!checked),
      onLongPress: onDelete,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(value: checked, onChanged: (v) => onChanged(v ?? false)),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: tt.titleSmall?.copyWith(
                      decoration: checked ? TextDecoration.lineThrough : null,
                      color: checked ? scheme.onSurfaceVariant : null,
                    ),
                  ),
                  if (subtitle != null) Text(subtitle!, style: tt.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  if (promo != null) ...[const SizedBox(height: 4), PromotionBadge(label: promo!)],
                  if (note != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      note!,
                      style: tt.bodySmall?.copyWith(color: scheme.secondary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ],
              ),
            ),
            InkWell(
              onTap: onPriceTap,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (price != null) Text(price!, style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    if (regularPrice != null)
                      Text(
                        regularPrice!,
                        style: tt.bodySmall?.copyWith(
                          decoration: TextDecoration.lineThrough,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    if (demo) ...[const SizedBox(height: 4), const DemoBadge()],
                    if (onPriceTap != null) Icon(Icons.edit_outlined, size: 16, color: scheme.onSurfaceVariant),
                    if (priceHint != null) Text(priceHint!, style: tt.labelSmall?.copyWith(color: scheme.primary)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
