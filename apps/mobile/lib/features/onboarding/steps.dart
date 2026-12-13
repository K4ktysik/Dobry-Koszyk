import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/labels.dart';
import '../../core/money.dart';
import '../../data/providers.dart';
import '../../design/badges.dart';
import '../../design/inputs.dart';
import '../../design/states.dart';
import '../../engine/products.dart';
import '../shared/online_products.dart';
import '../shared/price_entry.dart';
import '../shared/product_picker.dart';
import 'onboarding_screen.dart';

Widget buildStep(int step, GlobalKey<OnboardingStepState> key, Json profile) => switch (step) {
  0 => LanguageStep(key: key, profile: profile),
  1 => StoresStep(key: key, profile: profile),
  2 => MembersStep(key: key, profile: profile),
  3 => MealsStep(key: key, profile: profile),
  4 => DaysStep(key: key, profile: profile),
  5 => KitchenStep(key: key, profile: profile),
  6 => DietStep(key: key, profile: profile),
  7 => StyleStep(key: key, profile: profile),
  8 => CaloriesStep(key: key, profile: profile),
  9 => AllergyStep(key: key, profile: profile),
  10 => DislikeStep(key: key, profile: profile),
  11 => PantryStep(key: key, profile: profile),
  12 => LoyaltyStep(key: key, profile: profile),
  13 => BudgetStep(key: key, profile: profile),
  _ => GenerateStep(key: key, profile: profile),
};

Widget _scroll(List<Widget> children) =>
    ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 16), children: children);

Json _prefs(Json profile) => profile['preferences'] as Json;

// ---------------------------------------------------------------------------------------- 1. language

class LanguageStep extends ConsumerStatefulWidget {
  const LanguageStep({super.key, required this.profile});
  final Json profile;
  @override
  OnboardingStepState<LanguageStep> createState() => _LanguageStepState();
}

class _LanguageStepState extends OnboardingStepState<LanguageStep> {
  // The selected button must match the language the screen is shown in: the saved choice, else the one the app
  // resolved from the system (the profile's default 'pl' used to be shown while the UI stayed Russian).
  late String lang = ref.read(settingsProvider).locale?.languageCode ?? Localizations.localeOf(context).languageCode;
  late final city = TextEditingController(text: widget.profile['user']['city'] as String? ?? '');
  late final postal = TextEditingController(text: widget.profile['user']['postal_code'] as String? ?? '');

  @override
  Future<bool> save() async {
    final pc = postal.text.trim();
    if (pc.isNotEmpty && !RegExp(r'^\d{2}-\d{3}$').hasMatch(pc)) {
      toast(t.postalLabel);
      return false;
    }
    await ref.read(settingsProvider.notifier).setLocale(lang);
    await session.patchPreferences({
      'language': lang,
      'city': city.text.trim().isEmpty ? null : city.text.trim(),
      'postal_code': pc.isEmpty ? null : pc,
    });
    return true;
  }

  @override
  Widget build(BuildContext context) => _scroll([
    StepHeader(title: t.obLangTitle, description: t.obLangDesc),
    SegmentedButton<String>(
      segments: const [
        ButtonSegment(value: 'pl', label: Text('Polski')),
        ButtonSegment(value: 'en', label: Text('English')),
        ButtonSegment(value: 'ru', label: Text('Русский')),
      ],
      selected: {lang},
      onSelectionChanged: (s) {
        setState(() => lang = s.first);
        ref.read(settingsProvider.notifier).setLocale(lang);
      },
    ),
    const SizedBox(height: 20),
    TextField(
      controller: city,
      decoration: InputDecoration(labelText: t.cityLabel, prefixIcon: const Icon(Icons.location_city)),
    ),
    const SizedBox(height: 12),
    TextField(
      controller: postal,
      keyboardType: TextInputType.datetime,
      decoration: InputDecoration(labelText: t.postalLabel, prefixIcon: const Icon(Icons.markunread_mailbox_outlined)),
    ),
  ]);
}

// ---------------------------------------------------------------------------------------- 2. stores

class StoresStep extends ConsumerStatefulWidget {
  const StoresStep({super.key, required this.profile});
  final Json profile;
  @override
  OnboardingStepState<StoresStep> createState() => _StoresStepState();
}

class _StoresStepState extends OnboardingStepState<StoresStep> {
  late final Set<String> selected = {...(widget.profile['stores'] as List).cast<String>()};

  @override
  Future<bool> save() async {
    if (selected.isEmpty) {
      toast(t.obStoresDesc);
      return false;
    }
    await session.putStores(selected.toList());
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final stores = ref.watch(storesProvider);
    return stores.when(
      loading: () => const LoadingState(),
      error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(storesProvider)),
      data: (list) => _scroll([
        StepHeader(title: t.obStoresTitle, description: t.obStoresDesc),
        for (final s in list.cast<Json>()) ...[
          SelectTile(
            label: s['name'] as String,
            subtitle: labels.storeStatus(s['integration_status'] as String),
            color: hexColor(s['brand_color'] as String?),
            selected: selected.contains(s['code']),
            onTap: () => setState(
              () => selected.contains(s['code']) ? selected.remove(s['code']) : selected.add(s['code'] as String),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ]),
    );
  }
}

// ---------------------------------------------------------------------------------------- 3. members

class MembersStep extends ConsumerStatefulWidget {
  const MembersStep({super.key, required this.profile});
  final Json profile;
  @override
  OnboardingStepState<MembersStep> createState() => _MembersStepState();
}

class _MembersStepState extends OnboardingStepState<MembersStep> {
  late final List<Json> members = [
    for (final m in (widget.profile['members'] as List).cast<Json>()) Map<String, dynamic>.from(m),
  ];

  @override
  Future<bool> save() async {
    if (members.isEmpty) return false;
    await session.putMembers(members.map(_memberPayload).toList());
    return true;
  }

  void _add(String group) => setState(
    () => members.add({
      'name': switch (group) {
        'teen' => t.ageTeen,
        'child' => t.ageChild,
        _ => t.ageAdult,
      },
      'age_group': group,
      'portion_pct': group == 'adult' ? 100 : (group == 'teen' ? 100 : 60),
      'allergens': <String>[],
      'excluded_ingredients': <String>[],
      'custom_allergens': <String>[],
      'preferences': <String>[],
      'avoid_traces': true,
    }),
  );

  @override
  Widget build(BuildContext context) {
    final count = {
      for (final g in ['adult', 'teen', 'child']) g: members.where((m) => m['age_group'] == g).length,
    };
    return _scroll([
      StepHeader(title: t.obWhoTitle, description: t.obWhoDesc, note: t.portionHint),
      for (final g in ['adult', 'teen', 'child'])
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(switch (g) {
            'teen' => t.teens,
            'child' => t.children,
            _ => t.adults,
          }, style: Theme.of(context).textTheme.titleMedium),
          trailing: QuantityStepper(
            value: count[g]!,
            min: g == 'adult' ? 1 : 0,
            max: 8,
            onChanged: (v) {
              if (v > count[g]!) {
                _add(g);
              } else {
                final idx = members.lastIndexWhere((m) => m['age_group'] == g);
                if (idx >= 0) setState(() => members.removeAt(idx));
              }
            },
          ),
        ),
      const Divider(height: 32),
      for (var i = 0; i < members.length; i++) ...[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                TextFormField(
                  initialValue: members[i]['name'] as String,
                  decoration: InputDecoration(labelText: t.memberName),
                  onChanged: (v) => members[i]['name'] = v.isEmpty ? '?' : v,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: Text(t.portionSize, style: Theme.of(context).textTheme.titleSmall)),
                    QuantityStepper(
                      value: members[i]['portion_pct'] as int,
                      min: 20,
                      max: 250,
                      step: 10,
                      format: (v) => '$v%',
                      onChanged: (v) => setState(() => members[i]['portion_pct'] = v),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    ]);
  }
}

Json _memberPayload(Json m) => {
  if (m['id'] != null) 'id': m['id'],
  'name': m['name'],
  'age_group': m['age_group'],
  'portion_pct': m['portion_pct'],
  'allergens': m['allergens'] ?? [],
  'avoid_traces': m['avoid_traces'] ?? true,
  'excluded_ingredients': m['excluded_ingredients'] ?? [],
  'custom_allergens': m['custom_allergens'] ?? [],
  'preferences': m['preferences'] ?? [],
};

// ---------------------------------------------------------------------------------------- 4. meals

class MealsStep extends ConsumerStatefulWidget {
  const MealsStep({super.key, required this.profile});
  final Json profile;
  @override
  OnboardingStepState<MealsStep> createState() => _MealsStepState();
}

class _MealsStepState extends OnboardingStepState<MealsStep> {
  static const all = ['breakfast', 'second_breakfast', 'lunch', 'afternoon_snack', 'dinner', 'snack'];
  late final Set<String> selected = {...(_prefs(widget.profile)['meal_types'] as List).cast<String>()};

  @override
  Future<bool> save() async {
    if (selected.isEmpty) return false;
    await session.patchPreferences({'meal_types': all.where(selected.contains).toList()});
    return true;
  }

  @override
  Widget build(BuildContext context) => _scroll([
    StepHeader(title: t.obMealsTitle, description: t.obMealsDesc),
    for (final m in all) ...[
      SelectTile(
        label: labels.meal(m),
        icon: Labels.mealIcon(m),
        selected: selected.contains(m),
        onTap: () => setState(() => selected.contains(m) ? selected.remove(m) : selected.add(m)),
      ),
      const SizedBox(height: 8),
    ],
  ]);
}

// ---------------------------------------------------------------------------------------- 5. days

class DaysStep extends ConsumerStatefulWidget {
  const DaysStep({super.key, required this.profile});
  final Json profile;
  @override
  OnboardingStepState<DaysStep> createState() => _DaysStepState();
}

class _DaysStepState extends OnboardingStepState<DaysStep> {
  late Set<int> eat = {...(_prefs(widget.profile)['plan_days'] as List).cast<int>()};
  late Set<int> cook = {...(_prefs(widget.profile)['cook_days'] as List).cast<int>()};

  @override
  Future<bool> save() async {
    if (eat.isEmpty) return false;
    final c = cook.isEmpty ? eat : cook;
    await session.patchPreferences({'plan_days': (eat.toList()..sort()), 'cook_days': (c.toList()..sort())});
    return true;
  }

  @override
  Widget build(BuildContext context) => _scroll([
    StepHeader(title: t.obDaysTitle, description: t.obDaysDesc),
    Text(t.eatDaysLabel, style: Theme.of(context).textTheme.titleMedium),
    const SizedBox(height: 10),
    DaySelector(labels: labels.days(), selected: eat, onChanged: (s) => setState(() => eat = s)),
    const SizedBox(height: 28),
    Text(t.cookDaysLabel, style: Theme.of(context).textTheme.titleMedium),
    const SizedBox(height: 10),
    DaySelector(labels: labels.days(), selected: cook, onChanged: (s) => setState(() => cook = s)),
  ]);
}

// ---------------------------------------------------------------------------------------- 6. kitchen

class KitchenStep extends ConsumerStatefulWidget {
  const KitchenStep({super.key, required this.profile});
  final Json profile;
  @override
  OnboardingStepState<KitchenStep> createState() => _KitchenStepState();
}

class _KitchenStepState extends OnboardingStepState<KitchenStep> {
  late final Set<String> selected = {...(widget.profile['equipment'] as List).cast<String>()};

  @override
  Future<bool> save() async {
    await session.putEquipment(selected.toList());
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final ref0 = ref.watch(referenceProvider);
    return ref0.when(
      loading: () => const LoadingState(),
      error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(referenceProvider)),
      data: (r) => _scroll([
        StepHeader(title: t.obKitchenTitle, description: t.obKitchenDesc),
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth > 560 ? 3 : 2;
            final items = (r['equipment'] as List).cast<Json>();
            return GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.25,
              children: [
                for (final e in items)
                  _ApplianceTile(
                    label: e['name'] as String,
                    icon: Labels.equipmentIcon(e['code'] as String),
                    selected: selected.contains(e['code']),
                    onTap: () => setState(
                      () =>
                          selected.contains(e['code']) ? selected.remove(e['code']) : selected.add(e['code'] as String),
                    ),
                  ),
              ],
            );
          },
        ),
      ]),
    );
  }
}

class _ApplianceTile extends StatelessWidget {
  const _ApplianceTile({required this.label, required this.icon, required this.selected, required this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? s.primaryContainer : s.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? s.primary : s.outline, width: selected ? 2 : 1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 34, color: selected ? s.primary : s.onSurfaceVariant),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------- 7. diet

class DietStep extends ConsumerStatefulWidget {
  const DietStep({super.key, required this.profile});
  final Json profile;
  @override
  OnboardingStepState<DietStep> createState() => _DietStepState();
}

class _DietStepState extends OnboardingStepState<DietStep> {
  late String diet = _prefs(widget.profile)['diet_type'] as String;
  late final Set<String> prefs = {...(_prefs(widget.profile)['diet_preferences'] as List).cast<String>()};

  @override
  Future<bool> save() async {
    await session.patchPreferences({'diet_type': diet, 'diet_preferences': prefs.toList()});
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final ref0 = ref.watch(referenceProvider);
    return ref0.when(
      loading: () => const LoadingState(),
      error: (e, _) => ErrorState(error: e),
      data: (r) {
        final strict = (r['strict_diet_types'] as List).cast<String>().toSet();
        return _scroll([
          StepHeader(title: t.obDietTitle, description: t.obDietDesc),
          RadioGroup<String>(
            groupValue: diet,
            onChanged: (v) => setState(() => diet = v ?? 'none'),
            child: Column(
              children: [
                for (final d in (r['diet_types'] as List).cast<String>())
                  RadioListTile<String>(
                    value: d,
                    contentPadding: EdgeInsets.zero,
                    title: Row(
                      children: [
                        Flexible(child: Text(labels.diet(d))),
                        if (strict.contains(d)) ...[
                          const SizedBox(width: 8),
                          PromotionBadge(label: t.strictLabel, muted: true),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 32),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in ['high_protein', 'low_carb', 'more_veg'])
                DkFilterChip(
                  label: p == 'more_veg' ? t.styleMoreVeg : labels.diet(p),
                  selected: prefs.contains(p),
                  onSelected: (v) => setState(() => v ? prefs.add(p) : prefs.remove(p)),
                ),
            ],
          ),
        ]);
      },
    );
  }
}

// ---------------------------------------------------------------------------------------- 8. style

class StyleStep extends ConsumerStatefulWidget {
  const StyleStep({super.key, required this.profile});
  final Json profile;
  @override
  OnboardingStepState<StyleStep> createState() => _StyleStepState();
}

class _StyleStepState extends OnboardingStepState<StyleStep> {
  static const all = [
    'quick',
    'under_15',
    'under_30',
    'under_60',
    'one_pan',
    'minimal_dishes',
    'batch_cooking',
    'family',
    'classic',
    'more_veg',
    'more_fiber',
    'restaurant',
    'takeaway',
    'budget',
  ];
  late final Set<String> selected = {...(_prefs(widget.profile)['cooking_styles'] as List).cast<String>()};

  @override
  Future<bool> save() async {
    await session.patchPreferences({'cooking_styles': all.where(selected.contains).toList()});
    return true;
  }

  @override
  Widget build(BuildContext context) => _scroll([
    StepHeader(title: t.obStyleTitle, description: t.obStyleDesc),
    Wrap(
      spacing: 8,
      runSpacing: 10,
      children: [
        for (final s in all)
          DkFilterChip(
            label: labels.style(s),
            selected: selected.contains(s),
            onSelected: (v) => setState(() => v ? selected.add(s) : selected.remove(s)),
          ),
      ],
    ),
  ]);
}

// ---------------------------------------------------------------------------------------- 9. calories

class CaloriesStep extends ConsumerStatefulWidget {
  const CaloriesStep({super.key, required this.profile});
  final Json profile;
  @override
  OnboardingStepState<CaloriesStep> createState() => _CaloriesStepState();
}

class _CaloriesStepState extends OnboardingStepState<CaloriesStep> {
  late final Json? goal = widget.profile['nutrition_goal'] as Json?;
  late String mode = (goal?['mode'] as String?) ?? 'none';
  late String target = (goal?['goal'] as String?) ?? 'maintain';
  late final fields = {
    for (final k in ['kcal', 'protein_g', 'fat_g', 'carbs_g', 'fiber_g'])
      k: TextEditingController(text: goal?[k]?.toString() ?? ''),
  };
  String sex = 'female';
  String activity = 'light';
  final age = TextEditingController(text: '30');
  final weight = TextEditingController(text: '70');
  final height = TextEditingController(text: '170');
  String? formula;

  @override
  Future<bool> save() async {
    int? v(String k) => int.tryParse(fields[k]!.text.trim());
    if (mode != 'none' && v('kcal') == null) {
      toast(t.kcal);
      return false;
    }
    await session.putNutrition({
      'mode': mode,
      'goal': mode == 'none' ? null : target,
      for (final k in fields.keys) k: mode == 'none' ? null : v(k),
    });
    return true;
  }

  Future<void> _estimate() async {
    try {
      final r = estimateEnergy({
        'sex': sex,
        'age': int.tryParse(age.text) ?? 30,
        'weight_kg': weight.text.replaceAll(',', '.'),
        'height_cm': height.text.replaceAll(',', '.'),
        'activity': activity,
        'goal': target,
      });
      setState(() {
        for (final k in fields.keys) {
          fields[k]!.text = '${r[k]}';
        }
        formula = '${r['formula']} · BMR ${r['bmr']} · TDEE ${r['tdee']} ${t.kcal}';
      });
    } catch (e) {
      toast(t.errorGeneric);
    }
  }

  @override
  Widget build(BuildContext context) => _scroll([
    StepHeader(title: t.obCaloriesTitle, description: t.obCaloriesDesc),
    SegmentedButton<String>(
      segments: [
        ButtonSegment(value: 'none', label: Text(t.calNone)),
        ButtonSegment(value: 'manual', label: Text(t.calManual)),
        ButtonSegment(value: 'estimated', label: Text(t.calEstimate)),
      ],
      selected: {mode},
      onSelectionChanged: (s) => setState(() => mode = s.first),
    ),
    if (mode != 'none') ...[
      const SizedBox(height: 16),
      SegmentedButton<String>(
        segments: [
          ButtonSegment(value: 'maintain', label: Text(t.goalMaintain)),
          ButtonSegment(value: 'gain', label: Text(t.goalGain)),
          ButtonSegment(value: 'lose', label: Text(t.goalLose)),
        ],
        selected: {target},
        onSelectionChanged: (s) => setState(() => target = s.first),
      ),
    ],
    if (mode == 'estimated') ...[
      const SizedBox(height: 16),
      InfoBanner(text: t.estimateDisclaimer),
      const SizedBox(height: 12),
      SegmentedButton<String>(
        segments: [
          ButtonSegment(value: 'female', label: Text(t.sexFemale)),
          ButtonSegment(value: 'male', label: Text(t.sexMale)),
        ],
        selected: {sex},
        onSelectionChanged: (s) => setState(() => sex = s.first),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: age,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: t.ageLabel),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: weight,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: t.weightKg),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: height,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: t.heightCm),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        initialValue: activity,
        decoration: InputDecoration(labelText: t.activityLabel),
        items: [
          DropdownMenuItem(value: 'sedentary', child: Text(t.activitySedentary)),
          DropdownMenuItem(value: 'light', child: Text(t.activityLight)),
          DropdownMenuItem(value: 'moderate', child: Text(t.activityModerate)),
          DropdownMenuItem(value: 'active', child: Text(t.activityActive)),
        ],
        onChanged: (v) => setState(() => activity = v ?? 'light'),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(onPressed: _estimate, icon: const Icon(Icons.calculate_outlined), label: Text(t.calculate)),
      if (formula != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(formula!, style: Theme.of(context).textTheme.bodySmall),
        ),
    ],
    if (mode != 'none') ...[
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final e in {
            'kcal': t.kcal,
            'protein_g': t.protein,
            'fat_g': t.fat,
            'carbs_g': t.carbs,
            'fiber_g': t.fiber,
          }.entries)
            SizedBox(
              width: 150,
              child: TextField(
                controller: fields[e.key],
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: e.key == 'kcal' ? e.value : '${e.value} (g)'),
              ),
            ),
        ],
      ),
    ],
  ]);
}

// ---------------------------------------------------------------------------------------- 10. allergies

class AllergyStep extends ConsumerStatefulWidget {
  const AllergyStep({super.key, required this.profile});
  final Json profile;
  @override
  OnboardingStepState<AllergyStep> createState() => _AllergyStepState();
}

class _AllergyStepState extends OnboardingStepState<AllergyStep> {
  late final List<Json> members = [
    for (final m in (widget.profile['members'] as List).cast<Json>()) Map<String, dynamic>.from(m),
  ];
  int current = 0;
  final custom = TextEditingController();

  Json get m => members[current];
  Set<String> get allergens => {...(m['allergens'] as List).cast<String>()};

  @override
  Future<bool> save() async {
    final any = members.any((x) => (x['allergens'] as List).isNotEmpty || (x['custom_allergens'] as List).isNotEmpty);
    final consent = widget.profile['user']['consent_health_data'] == true;
    if (any && !consent) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(t.consentHealthTitle),
          content: Text(t.consentHealthBody),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.consentAgree)),
          ],
        ),
      );
      if (ok != true) return false;
      await session.consents(health: true);
    }
    await session.putMembers(members.map(_memberPayload).toList());
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final ref0 = ref.watch(referenceProvider);
    return ref0.when(
      loading: () => const LoadingState(),
      error: (e, _) => ErrorState(error: e),
      data: (r) => _scroll([
        StepHeader(title: t.obAllergyTitle, description: t.obAllergyDesc, note: t.checkPackaging),
        if (members.length > 1) ...[
          Wrap(
            spacing: 8,
            children: [
              for (var i = 0; i < members.length; i++)
                ChoiceChip(
                  label: Text(members[i]['name'] as String),
                  selected: current == i,
                  onSelected: (_) => setState(() => current = i),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final a in (r['allergens'] as List).cast<Json>())
              DkFilterChip(
                label: a['name'] as String,
                selected: allergens.contains(a['code']),
                onSelected: (v) => setState(() {
                  final s = allergens;
                  v ? s.add(a['code'] as String) : s.remove(a['code']);
                  m['allergens'] = s.toList();
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(t.avoidTraces),
          value: m['avoid_traces'] as bool? ?? true,
          onChanged: (v) => setState(() => m['avoid_traces'] = v),
        ),
        TextField(
          controller: custom,
          decoration: InputDecoration(
            labelText: t.customAllergen,
            suffixIcon: IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => setState(() {
                if (custom.text.trim().isEmpty) return;
                m['custom_allergens'] = [...(m['custom_allergens'] as List), custom.text.trim()];
                custom.clear();
              }),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final c in (m['custom_allergens'] as List).cast<String>())
              InputChip(
                label: Text(c),
                onDeleted: () =>
                    setState(() => m['custom_allergens'] = [...(m['custom_allergens'] as List)]..remove(c)),
              ),
          ],
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------------------- 11. dislikes

class DislikeStep extends ConsumerStatefulWidget {
  const DislikeStep({super.key, required this.profile});
  final Json profile;
  @override
  OnboardingStepState<DislikeStep> createState() => _DislikeStepState();
}

class _DislikeStepState extends OnboardingStepState<DislikeStep> {
  static const suggestions = [
    'mushrooms',
    'onion',
    'garlic',
    'tomato',
    'broccoli',
    'pork_shoulder',
    'mince_pork_beef',
    'chicken_breast',
    'pollock',
    'salmon',
    'tuna_canned',
    'avocado',
    'olives',
    'zucchini',
    'feta',
  ];
  late final List<Json> members = [
    for (final m in (widget.profile['members'] as List).cast<Json>()) Map<String, dynamic>.from(m),
  ];
  late final Set<String> excluded = {...(members.first['excluded_ingredients'] as List).cast<String>()};
  late final Set<String> prefs = {...(members.first['preferences'] as List).cast<String>()};
  final Map<String, String> names = {};
  String query = '';
  final custom = TextEditingController();

  @override
  Future<bool> save() async {
    members.first['excluded_ingredients'] = excluded.toList();
    members.first['preferences'] = prefs.toList();
    await session.putMembers(members.map(_memberPayload).toList());
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(ingredientSearchProvider(query));
    return _scroll([
      StepHeader(title: t.obDislikeTitle, description: t.obDislikeDesc),
      DkSearchBar(hint: t.productSearch, onChanged: (v) => setState(() => query = v.trim())),
      const SizedBox(height: 12),
      results.when(
        loading: () => const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator()),
        error: (e, _) => const SizedBox(),
        data: (items) {
          final list = items.cast<Json>();
          for (final i in list) {
            names[i['code'] as String] = i['name'] as String;
          }
          final shown = query.isEmpty ? list.where((i) => suggestions.contains(i['code'])).toList() : list;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final i in shown)
                DkFilterChip(
                  label: i['name'] as String,
                  selected: excluded.contains(i['code']),
                  onSelected: (v) => setState(() => v ? excluded.add(i['code'] as String) : excluded.remove(i['code'])),
                ),
              DkFilterChip(
                label: t.noSpicy,
                selected: prefs.contains('no_spicy'),
                onSelected: (v) => setState(() => v ? prefs.add('no_spicy') : prefs.remove('no_spicy')),
              ),
            ],
          );
        },
      ),
      const SizedBox(height: 16),
      TextField(
        controller: custom,
        decoration: InputDecoration(
          labelText: t.addProduct,
          suffixIcon: IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => setState(() {
              if (custom.text.trim().isEmpty) return;
              prefs.add('dislike:${custom.text.trim()}');
              custom.clear();
            }),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final c in excluded)
            InputChip(label: Text(names[c] ?? c), onDeleted: () => setState(() => excluded.remove(c))),
          for (final p in prefs.where((p) => p.startsWith('dislike:')))
            InputChip(label: Text(p.substring(8)), onDeleted: () => setState(() => prefs.remove(p))),
        ],
      ),
    ]);
  }
}

// ---------------------------------------------------------------------------------------- 12. pantry

class PantryStep extends ConsumerStatefulWidget {
  const PantryStep({super.key, required this.profile});
  final Json profile;
  @override
  OnboardingStepState<PantryStep> createState() => _PantryStepState();
}

class _PantryStepState extends OnboardingStepState<PantryStep> {
  @override
  Future<bool> save() async => true; // items are saved as they are added

  @override
  Widget build(BuildContext context) {
    final pantry = ref.watch(pantryProvider);
    final lang = Localizations.localeOf(context).languageCode;
    return _scroll([
      StepHeader(title: t.obPantryTitle, description: t.obPantryDesc),
      OutlinedButton.icon(
        onPressed: () => showAddPantrySheet(context, ref),
        icon: const Icon(Icons.add),
        label: Text(t.addProduct),
      ),
      const SizedBox(height: 12),
      pantry.when(
        loading: () => const LinearProgressIndicator(),
        error: (e, _) => ErrorState(error: e),
        data: (p) => Column(
          children: [
            for (final i in (p['items'] as List).cast<Json>())
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text(i['name'] as String),
                subtitle: Text(
                  i['quantity_known'] == true
                      ? formatQuantity(parseNum(i['quantity']), i['unit'] as String?, locale: lang)
                      : t.quantityUnknown,
                ),
              ),
          ],
        ),
      ),
    ]);
  }
}

/// Bottom sheet to add a pantry item (also used by the Pantry tab).
Future<void> showAddPantrySheet(BuildContext context, WidgetRef ref) =>
    showModalBottomSheet(context: context, isScrollControlled: true, builder: (_) => const _AddPantrySheet());

class _AddPantrySheet extends ConsumerStatefulWidget {
  const _AddPantrySheet();
  @override
  ConsumerState<_AddPantrySheet> createState() => _AddPantrySheetState();
}

class _AddPantrySheetState extends ConsumerState<_AddPantrySheet> {
  String query = '';
  ProductHit? picked;
  final qty = TextEditingController();
  String unit = 'g';
  bool unknown = false;
  DateTime? expires;
  bool saving = false;
  bool withPrice = false;
  final price = PriceEntryValue();

  @override
  Widget build(BuildContext context) {
    final t = Labels.of(context).t;
    final results = ref.watch(productSearchProvider(query));
    void choose(ProductHit h) => setState(() {
      picked = h;
      unit = h.unit;
      if (h.packageMilli != null && qty.text.isEmpty) {
        final v = h.packageMilli! / 1000;
        qty.text = (v == v.roundToDouble() ? v.round().toString() : '$v').replaceAll('.', ',');
      }
    });
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t.addProduct, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          if (picked == null) ...[
            DkSearchBar(hint: t.productSearch, onChanged: (v) => setState(() => query = v.trim())),
            SizedBox(
              height: 300,
              child: ListView(
                children: [
                  ListTile(
                    key: const Key('product-create'),
                    leading: const Icon(Icons.add_circle_outline),
                    title: Text(query.isEmpty ? t.productCreateEmpty : t.productCreate(query)),
                    onTap: () async {
                      final h = await openProductEditor(context, name: query, aliases: [query]);
                      if (h != null) choose(h);
                    },
                  ),
                  OnlineProductsTile(
                    query: query,
                    onPicked: (p) async {
                      final h = await openProductEditor(
                        context,
                        name: p['name'] as String? ?? query,
                        brand: p['brand'] as String?,
                        variant: p['variant'] as String?,
                        unit: p['unit'] as String?,
                        packageMilli: p['package_milli'] as int?,
                        category: p['category'] as String?,
                        aliases: [query],
                      );
                      if (h != null) choose(h);
                    },
                  ),
                  ...switch (results) {
                    AsyncData(:final value) => [
                      for (final h in value)
                        ListTile(
                          leading: Icon(productIcon(h.kind)),
                          title: Text(h.title),
                          subtitle: Text(productSubtitle(context, h)),
                          onTap: () => choose(h),
                        ),
                    ],
                    AsyncError(:final error) => [ErrorState(error: error)],
                    _ => const [Center(child: CircularProgressIndicator())],
                  },
                ],
              ),
            ),
          ] else ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(productIcon(picked!.kind)),
              title: Text(picked!.title, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(productSubtitle(context, picked!)),
              trailing: IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => picked = null)),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: unknown,
              title: Text(t.quantityUnknown),
              onChanged: (v) => setState(() => unknown = v ?? false),
            ),
            if (!unknown)
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: qty,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: t.quantity),
                    ),
                  ),
                  const SizedBox(width: 12),
                  DropdownButton<String>(
                    value: unit,
                    items: [
                      for (final u in switch (picked!.unit) {
                        'g' => ['g', 'kg'],
                        'ml' => ['ml', 'l'],
                        _ => ['pcs'],
                      })
                        DropdownMenuItem(value: u, child: Text(u)),
                    ],
                    onChanged: (v) => setState(() => unit = v ?? unit),
                  ),
                ],
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.event_outlined),
              label: Text(
                expires == null ? t.expiresOn : '${t.expiresOn}: ${expires!.toIso8601String().substring(0, 10)}',
              ),
              onPressed: () async {
                final now = DateTime.now();
                final d = await showDatePicker(
                  context: context,
                  firstDate: now.subtract(const Duration(days: 30)),
                  lastDate: now.add(const Duration(days: 1500)),
                  initialDate: now.add(const Duration(days: 7)),
                );
                if (d != null) setState(() => expires = d);
              },
            ),
            CheckboxListTile(
              key: const Key('add-price-toggle'),
              contentPadding: EdgeInsets.zero,
              value: withPrice,
              title: Text(t.addPriceToggle),
              onChanged: (v) => setState(() => withPrice = v ?? false),
            ),
            if (withPrice) ...[
              if (unknown)
                Text(t.priceNeedsQuantity, style: TextStyle(color: Theme.of(context).colorScheme.error))
              else
                PriceEntryFields(value: price, onChanged: () => setState(() {})),
            ],
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('pantry-save'),
              onPressed: saving || (withPrice && (unknown || !price.valid))
                  ? null
                  : () async {
                      final q = num.tryParse(qty.text.replaceAll(',', '.'));
                      if (!unknown && (q == null || q <= 0)) return;
                      if (withPrice) await ensureSharingAsked(context, ref);
                      setState(() => saving = true);
                      try {
                        final ingCode = picked!.ingredientId == null
                            ? null
                            : ref.read(catalogProvider).value?.ingredients[picked!.ingredientId]?.code;
                        await ref.read(pantryProvider.notifier).add({
                          'ingredient_code': ?ingCode,
                          if (ingCode == null || picked!.kind != 'ingredient') 'name': picked!.title,
                          'product_ref': picked!.ref,
                          'quantity': unknown ? null : q,
                          'unit': unit,
                          if (expires != null) 'expires_on': expires!.toIso8601String().substring(0, 10),
                        });
                        if (withPrice && q != null) {
                          final factor = switch (unit) {
                            'kg' || 'l' => 1000,
                            _ => 1,
                          };
                          await ref
                              .read(myPricesProvider.notifier)
                              .addManual(
                                product: picked!,
                                packageMilli: (q * factor * 1000).round(),
                                priceGrosze: price.priceGrosze!,
                                storeCode: price.storeCode,
                                storeName: price.storeName,
                                storeOsmId: price.storeOsmId,
                                regularPriceGrosze: price.regularPriceGrosze,
                                discounted: price.discounted,
                                loyaltyCard: price.loyaltyCard,
                              );
                        }
                        if (context.mounted) Navigator.pop(context);
                      } finally {
                        if (mounted) setState(() => saving = false);
                      }
                    },
              child: Text(t.save),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------- 13. loyalty

class LoyaltyStep extends ConsumerStatefulWidget {
  const LoyaltyStep({super.key, required this.profile});
  final Json profile;
  @override
  OnboardingStepState<LoyaltyStep> createState() => _LoyaltyStepState();
}

class _LoyaltyStepState extends OnboardingStepState<LoyaltyStep> {
  late final Map<String, bool> programs = {
    for (final p in (widget.profile['loyalty_programs'] as List).cast<Json>())
      p['code'] as String: p['activates_coupons'] as bool,
  };

  @override
  Future<bool> save() async {
    await session.putLoyalty([
      for (final e in programs.entries) {'code': e.key, 'activates_coupons': e.value},
    ]);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final stores = ref.watch(storesProvider);
    final mine = (ref.watch(sessionProvider).value?['stores'] as List? ?? []).cast<String>().toSet();
    return stores.when(
      loading: () => const LoadingState(),
      error: (e, _) => ErrorState(error: e),
      data: (list) => _scroll([
        StepHeader(title: t.obLoyaltyTitle, description: t.obLoyaltyDesc),
        for (final s in list.cast<Json>().where((s) => mine.contains(s['code'])))
          for (final p in (s['loyalty_programs'] as List).cast<Json>()) ...[
            SelectTile(
              label: p['name'] as String,
              subtitle: s['name'] as String,
              color: hexColor(s['brand_color'] as String?),
              selected: programs.containsKey(p['code']),
              onTap: () => setState(
                () => programs.containsKey(p['code'])
                    ? programs.remove(p['code'])
                    : programs[p['code'] as String] = false,
              ),
            ),
            if (programs.containsKey(p['code']) && p['has_coupons'] == true)
              SwitchListTile(
                title: Text(t.activatesCoupons),
                value: programs[p['code']]!,
                onChanged: (v) => setState(() => programs[p['code'] as String] = v),
              ),
            const SizedBox(height: 8),
          ],
      ]),
    );
  }
}

// ---------------------------------------------------------------------------------------- 14. budget

class BudgetStep extends ConsumerStatefulWidget {
  const BudgetStep({super.key, required this.profile});
  final Json profile;
  @override
  OnboardingStepState<BudgetStep> createState() => _BudgetStepState();
}

class _BudgetStepState extends OnboardingStepState<BudgetStep> {
  late final Json? budget = widget.profile['budget'] as Json?;
  late final amount = TextEditingController(
    text: budget == null ? '200' : ((budget!['amount_grosze'] as int) / 100).toStringAsFixed(0),
  );
  late String period = (budget?['period'] as String?) ?? 'week';
  late bool allowOver = _prefs(widget.profile)['allow_over_budget'] as bool;
  late String mode = _prefs(widget.profile)['optimization_mode'] as String;
  late int maxStores = _prefs(widget.profile)['max_stores'] as int;

  @override
  Future<bool> save() async {
    final a = amount.text.trim().replaceAll(',', '.');
    if (num.tryParse(a) == null || num.parse(a) <= 0) {
      toast(t.budgetAmount);
      return false;
    }
    await session.putBudget(a, period);
    await session.patchPreferences({
      'allow_over_budget': allowOver,
      'optimization_mode': mode,
      'max_stores': maxStores,
    });
    return true;
  }

  @override
  Widget build(BuildContext context) => _scroll([
    StepHeader(title: t.obBudgetTitle, description: t.obBudgetDesc),
    TextField(
      controller: amount,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: Theme.of(context).textTheme.headlineSmall,
      decoration: InputDecoration(labelText: t.budgetAmount, suffixText: 'zł'),
    ),
    const SizedBox(height: 12),
    SegmentedButton<String>(
      segments: [
        for (final p in ['day', 'week', 'two_weeks', 'month']) ButtonSegment(value: p, label: Text(labels.period(p))),
      ],
      selected: {period},
      onSelectionChanged: (s) => setState(() => period = s.first),
    ),
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(t.allowOverBudget),
      value: allowOver,
      onChanged: (v) => setState(() => allowOver = v),
    ),
    const Divider(height: 24),
    DropdownButtonFormField<String>(
      initialValue: mode,
      isExpanded: true,
      decoration: InputDecoration(labelText: t.modeLabel),
      items: [
        for (final m in ['cheapest', 'balanced', 'variety', 'min_time', 'pantry', 'single_store', 'multi_store'])
          DropdownMenuItem(value: m, child: Text(labels.mode(m))),
      ],
      onChanged: (v) => setState(() => mode = v ?? mode),
    ),
    const SizedBox(height: 12),
    Row(
      children: [
        Expanded(child: Text(t.maxStores, style: Theme.of(context).textTheme.titleSmall)),
        QuantityStepper(value: maxStores, min: 1, max: 5, onChanged: (v) => setState(() => maxStores = v)),
      ],
    ),
  ]);
}

// ---------------------------------------------------------------------------------------- 15. generate

class GenerateStep extends ConsumerStatefulWidget {
  const GenerateStep({super.key, required this.profile});
  final Json profile;
  @override
  OnboardingStepState<GenerateStep> createState() => _GenerateStepState();
}

class _GenerateStepState extends OnboardingStepState<GenerateStep> {
  @override
  Future<bool> save() async => true;

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(sessionProvider).value ?? widget.profile;
    final prefs = _prefs(p);
    final budget = p['budget'] as Json?;
    final lang = Localizations.localeOf(context).languageCode;
    Widget row(IconData i, String a, String b) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(i),
      title: Text(a),
      subtitle: Text(b, maxLines: 3, overflow: TextOverflow.ellipsis),
    );
    return _scroll([
      StepHeader(title: t.obGenerateTitle, description: t.obGenerateDesc),
      row(Icons.storefront_outlined, t.stores, (p['stores'] as List).join(', ')),
      row(Icons.people_outline, t.householdMembers, '${(p['members'] as List).length}'),
      row(
        Icons.restaurant_menu,
        t.obMealsTitle,
        (prefs['meal_types'] as List).map((m) => labels.meal(m as String)).join(', '),
      ),
      row(Icons.eco_outlined, t.obDietTitle, labels.diet(prefs['diet_type'] as String)),
      if (budget != null)
        row(
          Icons.account_balance_wallet_outlined,
          t.budgetLabel,
          '${formatPln(budget['amount_grosze'] as int, locale: lang)} / ${labels.period(budget['period'] as String)}',
        ),
      row(Icons.tune, t.modeLabel, labels.mode(prefs['optimization_mode'] as String)),
    ]);
  }
}
