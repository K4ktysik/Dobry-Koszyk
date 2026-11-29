import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

class DkSearchBar extends StatelessWidget {
  const DkSearchBar({super.key, required this.hint, required this.onChanged, this.controller});
  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: hint),
  );
}

class DkFilterChip extends StatelessWidget {
  const DkFilterChip({super.key, required this.label, required this.selected, required this.onSelected, this.icon});
  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(label),
    selected: selected,
    onSelected: onSelected,
    avatar: icon == null ? null : Icon(icon, size: 18),
    showCheckmark: icon == null,
  );
}

/// Large tappable tile used on onboarding grids (stores, equipment, meals…).
class SelectTile extends StatelessWidget {
  const SelectTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.subtitle,
    this.color,
  });
  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: selected ? scheme.primaryContainer : scheme.surface,
          borderRadius: BorderRadius.circular(DkTheme.radiusSmall),
          border: Border.all(color: selected ? scheme.primary : scheme.outline, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(DkTheme.radiusSmall),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                if (icon != null || color != null)
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color ?? (selected ? scheme.surface : scheme.surfaceContainerLow),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: icon == null ? null : Icon(icon, color: color != null ? Colors.white : scheme.primary),
                  ),
                if (icon != null || color != null) const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
                Icon(
                  selected ? Icons.check_circle : Icons.circle_outlined,
                  color: selected ? scheme.primary : scheme.outline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 20,
    this.step = 1,
    this.format,
  });
  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;
  final int step;
  final String Function(int)? format;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(DkTheme.radiusSmall),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: '−',
            onPressed: value - step >= min ? () => onChanged(value - step) : null,
            icon: const Icon(Icons.remove),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 40),
            child: Text(
              format?.call(value) ?? '$value',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          IconButton(
            tooltip: '+',
            onPressed: value + step <= max ? () => onChanged(value + step) : null,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}

/// Mon..Sun toggles. Values are weekday indexes 0..6.
class DaySelector extends StatelessWidget {
  const DaySelector({super.key, required this.labels, required this.selected, required this.onChanged});
  final List<String> labels;
  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < 7; i++)
          Semantics(
            selected: selected.contains(i),
            button: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                final s = {...selected};
                s.contains(i) ? s.remove(i) : s.add(i);
                onChanged(s);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 46,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected.contains(i) ? scheme.primary : scheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: selected.contains(i) ? scheme.primary : scheme.outline),
                ),
                child: Text(
                  labels[i],
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected.contains(i) ? scheme.onPrimary : scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
