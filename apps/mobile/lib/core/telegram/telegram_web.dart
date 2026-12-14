import 'dart:async';
import 'dart:js_interop';

import 'telegram.dart';

@JS('Telegram.WebApp')
external _WebApp? get _webApp;

extension type _WebApp(JSObject _) implements JSObject {
  external String get initData;
  external _InitUnsafe? get initDataUnsafe;
  external String? get colorScheme;
  external void ready();
  external void expand();
  external void openInvoice(String url, JSFunction callback);
  external void openTelegramLink(String url);
}

extension type _InitUnsafe(JSObject _) implements JSObject {
  external _User? get user;
}

extension type _User(JSObject _) implements JSObject {
  @JS('language_code')
  external String? get languageCode;
  @JS('first_name')
  external String? get firstName;
}

class _Impl implements TelegramWebApp {
  _Impl(this._app);
  final _WebApp _app;
  @override
  String get initData => _app.initData;
  @override
  String? get languageCode => _app.initDataUnsafe?.user?.languageCode;
  @override
  String? get firstName => _app.initDataUnsafe?.user?.firstName;
  @override
  bool get isDark => _app.colorScheme == 'dark';
  @override
  Future<String> openInvoice(String url) {
    final done = Completer<String>();
    _app.openInvoice(
      url,
      ((JSString status) {
        if (!done.isCompleted) done.complete(status.toDart);
      }).toJS,
    );
    return done.future;
  }

  @override
  void openTelegramLink(String url) => _app.openTelegramLink(url);

  @override
  void ready() {
    _app.ready();
    _app.expand();
  }
}

TelegramWebApp? _cached;
bool _looked = false;

/// The Telegram WebApp object, or null outside Telegram (the script is loaded but `initData` is empty).
TelegramWebApp? telegramWebApp() {
  if (!_looked) {
    _looked = true;
    try {
      final app = _webApp;
      if (app != null && app.initData.isNotEmpty) _cached = _Impl(app);
    } catch (_) {
      _cached = null;
    }
  }
  return _cached;
}
