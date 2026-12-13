import 'package:flutter/foundation.dart';

import 'telegram/telegram.dart';

/// Build-time configuration. Override with --dart-define, e.g.
/// flutter run --dart-define=API_BASE_URL=https://api.example.com --dart-define=APP_NAME="Dobry Koszyk"
class AppConfig {
  /// Working product name — temporary, change via --dart-define=APP_NAME=...
  static const appName = String.fromEnvironment('APP_NAME', defaultValue: 'Dobry Koszyk');

  static const _apiOverride = String.fromEnvironment('API_BASE_URL');

  /// Android emulator reaches the host machine via 10.0.2.2.
  static String get apiBaseUrl {
    if (_apiOverride.isNotEmpty) return _apiOverride;
    // Telegram Mini App: the web app is served by our server (/app/), so the API is on the same origin.
    if (kIsWeb && telegramWebApp() != null) return Uri.base.origin;
    if (kIsWeb) return 'http://localhost:8000';
    if (defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:8000';
    return 'http://localhost:8000';
  }

  static const supportedLanguages = ['pl', 'en', 'ru'];
}
