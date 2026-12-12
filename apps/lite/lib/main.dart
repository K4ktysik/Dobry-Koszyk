import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/notifications.dart';
import 'data/providers.dart';
import 'data/store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await LocalStore.open();
  // Installed over the full Dobry Koszyk app (same app id): take over its pantry, prices and products once.
  try {
    final generic = ((jsonDecode(await rootBundle.loadString('assets/catalog/products.json')) as Map)['items'] as List)
        .cast<Map<String, dynamic>>();
    await store.migrateFromFullApp(generic);
  } catch (e) {
    debugPrint('migration skipped: $e');
  }
  await initNotifications();
  runApp(
    ProviderScope(retry: (_, _) => null, overrides: [storeProvider.overrideWithValue(store)], child: const LiteApp()),
  );
}
