import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Access token in secure storage (Keychain / Keystore; encrypted storage on web).
class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage]) : _s = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _s;
  static const _key = 'dk_access_token';

  Future<String?> read() => _s.read(key: _key);
  Future<void> write(String token) => _s.write(key: _key, value: token);
  Future<void> clear() => _s.delete(key: _key);
}

/// Small JSON cache + offline outbox on top of SharedPreferences. Holds only non-sensitive data
/// needed offline (current plan, shopping list, pantry, UI settings).
class LocalCache {
  LocalCache(this._prefs);
  final SharedPreferences _prefs;

  static Future<LocalCache> open() async => LocalCache(await SharedPreferences.getInstance());

  Map<String, dynamic>? readJson(String key) {
    final raw = _prefs.getString('cache:$key');
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> writeJson(String key, Map<String, dynamic> value) => _prefs.setString('cache:$key', jsonEncode(value));

  Future<void> remove(String key) => _prefs.remove('cache:$key');

  List<Map<String, dynamic>> outbox(String key) {
    final raw = _prefs.getString('outbox:$key');
    if (raw == null) return [];
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> setOutbox(String key, List<Map<String, dynamic>> ops) =>
      _prefs.setString('outbox:$key', jsonEncode(ops));

  String? getString(String key) => _prefs.getString(key);
  Future<void> setString(String key, String value) => _prefs.setString(key, value);

  Future<void> clearAll() => _prefs.clear();
}
