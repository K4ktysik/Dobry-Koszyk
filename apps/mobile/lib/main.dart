import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/ocr/ocr.dart';
import 'core/storage.dart';
import 'core/telegram/telegram.dart';
import 'data/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // E2E builds (flutter build web --dart-define=E2E=true) expose the semantics tree to browser automation.
  if (kIsWeb && const bool.fromEnvironment('E2E')) SemanticsBinding.instance.ensureSemantics();
  final cache = await LocalCache.open();
  final tg = telegramWebApp();
  if (tg != null) {
    tg.ready(); // Telegram Mini App: hide Telegram's placeholder, open full height
    // First start in Telegram: use the Telegram app's language (the user can change it in onboarding/profile).
    final lang = telegramLanguage(tg.languageCode);
    if (cache.getString('settings:lang') == null && lang != null) await cache.setString('settings:lang', lang);
  }
  final container = ProviderContainer(
    // Riverpod 3 retries failing providers by default; we surface errors and let the user retry instead.
    retry: (_, _) => null,
    overrides: [cacheProvider.overrideWithValue(cache)],
  );
  if (tg != null) {
    // No ML Kit in a browser: receipt photos are read by our server.
    remoteOcr = (image) => container.read(tgServerProvider)!.ocr(image);
    // Restore the server copy before the app decides about onboarding (new phone, or Telegram wiped its storage).
    await container.read(syncProvider.notifier).syncQuietly().timeout(const Duration(seconds: 10), onTimeout: () {});
  }
  runApp(UncontrolledProviderScope(container: container, child: const DobryKoszykApp()));
}
