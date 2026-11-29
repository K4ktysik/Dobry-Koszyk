import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/storage.dart';
import 'data/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // E2E builds (flutter build web --dart-define=E2E=true) expose the semantics tree to browser automation.
  if (kIsWeb && const bool.fromEnvironment('E2E')) SemanticsBinding.instance.ensureSemantics();
  final cache = await LocalCache.open();
  runApp(
    ProviderScope(
      // Riverpod 3 retries failing providers by default; we surface errors and let the user retry instead.
      retry: (_, _) => null,
      overrides: [cacheProvider.overrideWithValue(cache)],
      child: const DobryKoszykApp(),
    ),
  );
}
