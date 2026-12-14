/// Telegram Mini App bridge. Inside Telegram (web build opened from the bot) [TelegramWebApp.instance] is set;
/// everywhere else (Android/iOS app, plain browser, tests) it is null.
library;

export 'telegram_stub.dart' if (dart.library.js_interop) 'telegram_web.dart';

/// What the app needs from Telegram.
abstract class TelegramWebApp {
  /// Signed launch data; sent to our server as `Authorization: tma <initData>`.
  String get initData;
  String? get languageCode;
  String? get firstName;
  bool get isDark;

  /// Tells Telegram the app is ready (hides its loading placeholder) and opens it full height.
  void ready();

  /// Opens a Telegram Stars invoice link; completes with paid | cancelled | failed | pending.
  Future<String> openInvoice(String url);

  /// Opens a t.me link inside Telegram (e.g. the share sheet `https://t.me/share/url?url=…`).
  void openTelegramLink(String url);
}

/// pl / ru / en from a Telegram `language_code` (Ukrainian and Belarusian users get Russian, others English).
String? telegramLanguage(String? code) {
  final c = (code ?? '').toLowerCase();
  if (c.isEmpty) return null;
  if (c.startsWith('pl')) return 'pl';
  if (c.startsWith('ru') || c.startsWith('uk') || c.startsWith('be') || c.startsWith('kk')) return 'ru';
  return 'en';
}
