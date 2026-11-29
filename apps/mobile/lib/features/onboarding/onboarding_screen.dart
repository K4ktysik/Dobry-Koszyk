import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api.dart';
import '../../core/labels.dart';
import '../../data/providers.dart';
import '../../design/badges.dart';
import '../../design/buttons.dart';
import '../../design/states.dart';
import '../../l10n/generated/app_localizations.dart';
import 'steps.dart';

const onboardingSteps = 15;

/// Sequential questionnaire. Every step is saved to the server on "Continue", and the current step index is
/// persisted, so the user can leave and come back.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.editMode = false});
  final bool editMode; // opened from profile → no "generate" at the end, just save & close

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int? _step;
  bool _saving = false;
  final _stepKey = GlobalKey<OnboardingStepState>();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider);
    return session.when(
      loading: () => const Scaffold(body: LoadingState()),
      error: (e, _) => Scaffold(
        body: ErrorState(error: e, onRetry: () => ref.invalidate(sessionProvider)),
      ),
      data: (profile) {
        final saved = (profile['preferences']['onboarding_step'] as int?) ?? 0;
        final step = _step ??= widget.editMode ? 0 : saved.clamp(0, onboardingSteps - 1);
        final last = step == onboardingSteps - 1;
        return Scaffold(
          appBar: AppBar(
            leading: step > 0
                ? IconButton(
                    tooltip: t.back,
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => setState(() => _step = step - 1),
                  )
                : (widget.editMode ? const CloseButton() : null),
            title: Text(t.obStepOf('${step + 1}', '$onboardingSteps'), style: Theme.of(context).textTheme.labelLarge),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: (step + 1) / onboardingSteps, minHeight: 6),
                ),
              ),
            ),
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: KeyedSubtree(key: ValueKey(step), child: buildStep(step, _stepKey, profile)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: PrimaryButton(
                    label: last ? (widget.editMode ? t.save : t.generatePlan) : t.continueLabel,
                    icon: last && !widget.editMode ? Icons.auto_awesome : null,
                    loading: _saving,
                    onPressed: () => _next(step),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _next(int step) async {
    setState(() => _saving = true);
    final t = AppLocalizations.of(context);
    try {
      final ok = await (_stepKey.currentState?.save() ?? Future.value(true));
      if (!ok) return;
      final session = ref.read(sessionProvider.notifier);
      if (step == onboardingSteps - 1) {
        await session.patchPreferences({'onboarding_completed': true, 'onboarding_step': step});
        if (!mounted) return;
        if (widget.editMode) {
          context.pop();
        } else {
          context.go('/generate');
        }
        return;
      }
      if (!widget.editMode) await session.patchPreferences({'onboarding_step': step + 1});
      setState(() => _step = step + 1);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.isNetwork ? t.errorNetwork : e.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

/// Shared header for steps: title + description.
class StepHeader extends StatelessWidget {
  const StepHeader({super.key, required this.title, required this.description, this.note});
  final String title;
  final String description;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: tt.headlineMedium),
          const SizedBox(height: 8),
          Text(description, style: tt.bodyLarge?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          if (note != null) ...[const SizedBox(height: 12), InfoBanner(text: note!)],
        ],
      ),
    );
  }
}

/// Helper for step implementations.
abstract class OnboardingStepState<T extends ConsumerStatefulWidget> extends ConsumerState<T> {
  Future<bool> save();

  SessionNotifier get session => ref.read(sessionProvider.notifier);
  Labels get labels => Labels.of(context);
  AppLocalizations get t => AppLocalizations.of(context);

  void toast(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}
