import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/money.dart';
import '../../data/providers.dart';
import '../../l10n/generated/app_localizations.dart';

/// One step per screen, large text, timers, ingredients for the current step, screen kept awake.
class CookingModeScreen extends StatefulWidget {
  const CookingModeScreen({super.key, required this.recipe});
  final Json recipe;
  @override
  State<CookingModeScreen> createState() => _CookingModeScreenState();
}

class _CookingModeScreenState extends State<CookingModeScreen> {
  int index = 0;
  Timer? timer;
  int? remaining;

  List<Json> get steps => (widget.recipe['steps'] as List).cast<Json>();

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
  }

  @override
  void dispose() {
    timer?.cancel();
    WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  void _startTimer(int seconds) {
    timer?.cancel();
    setState(() => remaining = seconds);
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => remaining = (remaining ?? 1) - 1);
      if ((remaining ?? 0) <= 0) {
        t.cancel();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).timerDone)));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final step = steps[index];
    final codes = (step['ingredient_codes'] as List).cast<String>().toSet();
    final ings = (widget.recipe['ingredients'] as List).cast<Json>().where((i) => codes.contains(i['code'])).toList();
    final tt = Theme.of(context).textTheme;
    final timerSeconds = step['timer_seconds'] as int?;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.recipe['title'] as String),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Row(
                children: [
                  const Icon(Icons.light_mode_outlined, size: 18),
                  const SizedBox(width: 4),
                  Text(t.keepScreenOn),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LinearProgressIndicator(
                value: (index + 1) / steps.length,
                minHeight: 6,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 16),
              Text(t.stepOf('${index + 1}', '${steps.length}'), style: tt.titleMedium),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step['text'] as String,
                        style: tt.headlineSmall?.copyWith(height: 1.35, fontWeight: FontWeight.w600),
                      ),
                      if (ings.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        Text(t.forThisStep, style: tt.titleMedium),
                        const SizedBox(height: 8),
                        for (final i in ings)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text(
                              '• ${i['name']} — ${formatQuantity(parseNum(i['quantity']), i['unit'] as String, locale: lang)}',
                              style: tt.titleMedium,
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              if (timerSeconds != null)
                Center(
                  child: remaining != null && remaining! > 0
                      ? Text(
                          '${remaining! ~/ 60}:${(remaining! % 60).toString().padLeft(2, '0')}',
                          style: tt.displaySmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                        )
                      : FilledButton.tonalIcon(
                          onPressed: () => _startTimer(timerSeconds),
                          icon: const Icon(Icons.timer_outlined),
                          label: Text(t.startTimer('${timerSeconds ~/ 60}')),
                        ),
                ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 56)),
                      onPressed: index > 0
                          ? () => setState(() {
                              index--;
                              remaining = null;
                              timer?.cancel();
                            })
                          : null,
                      child: Text(t.previous),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
                      onPressed: () {
                        if (index < steps.length - 1) {
                          setState(() {
                            index++;
                            remaining = null;
                            timer?.cancel();
                          });
                        } else {
                          Navigator.pop(context);
                        }
                      },
                      child: Text(index < steps.length - 1 ? t.next : t.finish),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
