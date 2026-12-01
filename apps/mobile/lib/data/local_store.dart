import 'dart:convert';

import '../core/storage.dart';

typedef Json = Map<String, dynamic>;

/// All user data lives on the device (no account). Stored as JSON documents in LocalCache.
class LocalStore {
  LocalStore(this.cache);
  final LocalCache cache;

  Json? read(String key) => cache.readJson('local:$key');

  /// Writes a document and records when it changed (used to merge with the Google Drive copy).
  Future<void> write(String key, Json value, {DateTime? modifiedAt}) async {
    await cache.writeJson('local:$key', value);
    if (key != _meta) await _touch(key, modifiedAt ?? DateTime.now().toUtc());
  }

  Future<void> remove(String key) async {
    await cache.remove('local:$key');
    await _touch(key, DateTime.now().toUtc());
  }

  static const _meta = 'meta';

  /// Last local change of each document (UTC); null if never changed on this device.
  DateTime? modifiedAt(String key) {
    final v = read(_meta)?['mtime']?[key] as String?;
    return v == null ? null : DateTime.tryParse(v);
  }

  Future<void> _touch(String key, DateTime at) async {
    final m = Map<String, dynamic>.from(read(_meta) ?? {});
    final mt = Map<String, dynamic>.from((m['mtime'] as Map?) ?? {});
    mt[key] = at.toIso8601String();
    m['mtime'] = mt;
    await cache.writeJson('local:$_meta', m);
  }

  int nextId(String counter) {
    final c = read('counters') ?? {};
    final n = ((c[counter] as int?) ?? 0) + 1;
    c[counter] = n;
    write('counters', c);
    return n;
  }

  static Json defaultProfile(String lang) => {
    'user': {
      'id': 0,
      'email': null,
      'is_guest': true,
      'is_admin': false,
      'display_name': null,
      'language': lang,
      'city': null,
      'postal_code': null,
      'consent_health_data': false,
      'consent_ai_processing': false,
      'local': true,
    },
    'household': {'id': 0, 'name': 'Dom', 'invite_code': null},
    'preferences': {
      'onboarding_step': 0,
      'onboarding_completed': false,
      'diet_type': 'none',
      'diet_preferences': <String>[],
      'cooking_styles': <String>[],
      'meal_types': ['breakfast', 'lunch', 'dinner'],
      'plan_days': [0, 1, 2, 3, 4, 5, 6],
      'cook_days': [0, 1, 2, 3, 4, 5, 6],
      'max_total_minutes': null,
      'optimization_mode': 'balanced',
      'max_stores': 2,
      'allow_over_budget': false,
      'notifications': <String, dynamic>{},
      'quiet_hours': {'from': '22:00', 'to': '07:00'},
      'exact_online': false,
    },
    'members': [
      {
        'id': 1,
        'name': 'Ja',
        'age_group': 'adult',
        'portion_pct': 100,
        'user_id': 0,
        'allergens': <String>[],
        'avoid_traces': true,
        'excluded_ingredients': <String>[],
        'custom_allergens': <String>[],
        'preferences': <String>[],
      },
    ],
    'equipment': <String>[],
    'stores': <String>[],
    'loyalty_programs': <Map>[],
    'budget': null,
    'nutrition_goal': null,
  };

  /// Full local data export (RODO: the data never leaves the device unless the user exports it).
  String exportAll() {
    final out = <String, dynamic>{};
    for (final k in [
      'profile',
      'plan',
      'shopping',
      'pantry',
      'favorites',
      'ratings',
      'plan_history',
      'my_prices',
      'receipt_names',
    ]) {
      out[k] = read(k);
    }
    out['exported_at'] = DateTime.now().toIso8601String();
    return const JsonEncoder.withIndent('  ').convert(out);
  }
}
