import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config.dart';
import 'data/providers.dart';
import 'design/states.dart';
import 'features/profile/server_dialog.dart';
import 'l10n/generated/app_localizations.dart';
import 'router.dart';
import 'theme/theme.dart';

/// Use these instead of AppLocalizations.localizationsDelegates: the generated list still points at the
/// pre-split Material/Cupertino delegates from flutter_localizations.
const appLocalizationDelegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

/// Device language if supported (pl/en/ru), otherwise Polish — the primary market language.
Locale resolveLocale(Locale? device, Iterable<Locale> supported) {
  for (final l in supported) {
    if (l.languageCode == device?.languageCode) return l;
  }
  return const Locale('pl');
}

class DobryKoszykApp extends ConsumerWidget {
  const DobryKoszykApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final session = ref.watch(sessionProvider);
    final common = (
      title: AppConfig.appName,
      theme: DkTheme.light(),
      darkTheme: DkTheme.dark(),
      themeMode: settings.themeMode,
      locale: settings.locale,
    );
    const delegates = appLocalizationDelegates;
    if (!session.hasValue) {
      // Bootstrapping the (guest) session before the router decides where to go.
      return MaterialApp(
        title: common.title,
        theme: common.theme,
        darkTheme: common.darkTheme,
        themeMode: common.themeMode,
        locale: common.locale,
        localizationsDelegates: delegates,
        supportedLocales: AppLocalizations.supportedLocales,
        debugShowCheckedModeBanner: false,
        localeResolutionCallback: resolveLocale,
        home: Scaffold(
          body: session.hasError
              ? Builder(
                  builder: (context) => Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ErrorState(error: session.error!, onRetry: () => ref.invalidate(sessionProvider)),
                      TextButton.icon(
                        icon: const Icon(Icons.dns_outlined),
                        label: Text('${AppLocalizations.of(context).serverAddress}: ${ref.read(apiProvider).baseUrl}'),
                        onPressed: () => showServerUrlDialog(context, ref),
                      ),
                    ],
                  ),
                )
              : const _Splash(),
        ),
      );
    }
    return MaterialApp.router(
      title: common.title,
      theme: common.theme,
      darkTheme: common.darkTheme,
      themeMode: common.themeMode,
      locale: common.locale,
      localizationsDelegates: delegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      localeResolutionCallback: resolveLocale,
      routerConfig: ref.watch(routerProvider),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(28)),
            child: Icon(Icons.shopping_basket_rounded, size: 52, color: scheme.onPrimary),
          ),
          const SizedBox(height: 20),
          Text(AppConfig.appName, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 24),
          const SizedBox.square(dimension: 28, child: CircularProgressIndicator(strokeWidth: 3)),
        ],
      ),
    );
  }
}
