import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/api.dart';
import '../core/storage.dart';

typedef Json = Map<String, dynamic>;

/// Overridden in main() after SharedPreferences is opened.
final cacheProvider = Provider<LocalCache>((ref) => throw UnimplementedError('cacheProvider not overridden'));

/// The server address can be changed at runtime (Profile → Server, or from the connection error screen);
/// it is stored locally and overrides the build-time default.
final apiProvider = Provider<ApiClient>((ref) {
  final saved = ref.read(cacheProvider).getString('settings:api_url');
  return ApiClient(TokenStorage(), baseUrl: saved == null ? null : normalizeServerUrl(saved));
});

// ------------------------------------------------------------------ settings (locale, theme)

class AppSettings {
  const AppSettings({this.locale, this.themeMode = ThemeMode.system});
  final Locale? locale;
  final ThemeMode themeMode;
}

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final cache = ref.read(cacheProvider);
    final lang = cache.getString('settings:lang');
    final theme = cache.getString('settings:theme');
    return AppSettings(
      locale: lang == null ? null : Locale(lang),
      themeMode: ThemeMode.values.firstWhere((m) => m.name == theme, orElse: () => ThemeMode.system),
    );
  }

  Future<void> setLocale(String lang) async {
    await ref.read(cacheProvider).setString('settings:lang', lang);
    ref.read(apiProvider).language = lang;
    state = AppSettings(locale: Locale(lang), themeMode: state.themeMode);
  }

  /// Changing the server means a different account database: the old token is dropped.
  Future<void> setServerUrl(String url) async {
    final normalized = normalizeServerUrl(url);
    final api = ref.read(apiProvider);
    if (normalized == api.baseUrl) return;
    await ref.read(cacheProvider).setString('settings:api_url', normalized);
    api.setBaseUrl(normalized);
    await api.clearToken();
    ref.invalidate(sessionProvider);
  }

  Future<void> setTheme(ThemeMode mode) async {
    await ref.read(cacheProvider).setString('settings:theme', mode.name);
    state = AppSettings(locale: state.locale, themeMode: mode);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

// ------------------------------------------------------------------ session / profile

class SessionNotifier extends AsyncNotifier<Json> {
  ApiClient get _api => ref.read(apiProvider);

  @override
  Future<Json> build() async {
    final cache = ref.read(cacheProvider);
    final lang = ref.read(settingsProvider).locale?.languageCode ?? 'pl';
    _api.language = lang;
    if (!await _api.hasToken()) {
      final r = await _api.post<Json>('/auth/guest', {'language': lang});
      await _api.setToken(r['access_token'] as String);
    }
    try {
      final profile = await _api.get<Json>('/profiles/me');
      await cache.writeJson('profile', profile);
      return profile;
    } on ApiException catch (e) {
      if (e.status == 401) {
        // token revoked / account deleted → start a fresh guest session
        await _api.clearToken();
        final r = await _api.post<Json>('/auth/guest', {'language': lang});
        await _api.setToken(r['access_token'] as String);
        return await _api.get<Json>('/profiles/me');
      }
      final cached = cache.readJson('profile');
      if (e.isNetwork && cached != null) return cached;
      rethrow;
    }
  }

  Future<Json> _apply(Future<Json> Function() call) async {
    final profile = await call();
    await ref.read(cacheProvider).writeJson('profile', profile);
    state = AsyncData(profile);
    return profile;
  }

  Future<Json> patchPreferences(Json body) => _apply(() => _api.patch<Json>('/profiles/me/preferences', body));
  Future<Json> putStores(List<String> codes) => _apply(() => _api.put<Json>('/profiles/me/stores', {'codes': codes}));
  Future<Json> putEquipment(List<String> codes) =>
      _apply(() => _api.put<Json>('/profiles/me/equipment', {'codes': codes}));
  Future<Json> putMembers(List<Json> members) =>
      _apply(() => _api.put<Json>('/profiles/me/members', {'members': members}));
  Future<Json> putLoyalty(List<Json> programs) =>
      _apply(() => _api.put<Json>('/profiles/me/loyalty', {'programs': programs}));
  Future<Json> putBudget(String amountPln, String period) =>
      _apply(() => _api.put<Json>('/profiles/me/budget', {'amount_pln': amountPln, 'period': period}));
  Future<Json> putNutrition(Json body) => _apply(() => _api.put<Json>('/profiles/me/nutrition', body));
  Future<Json> consents({bool? health, bool? ai}) =>
      _apply(() => _api.post<Json>('/profiles/me/consents', {'health_data': ?health, 'ai_processing': ?ai}));

  Future<void> deleteAccount() async {
    await _api.delete<dynamic>('/profiles/me');
    await _api.clearToken();
    await ref.read(cacheProvider).clearAll();
    ref.invalidateSelf();
  }
}

final sessionProvider = AsyncNotifierProvider<SessionNotifier, Json>(SessionNotifier.new);

final referenceProvider = FutureProvider<Json>((ref) async {
  ref.watch(settingsProvider);
  await ref.watch(sessionProvider.future);
  return ref.read(apiProvider).get<Json>('/reference');
});

final storesProvider = FutureProvider<List<dynamic>>((ref) async {
  await ref.watch(sessionProvider.future);
  return ref.read(apiProvider).get<List<dynamic>>('/stores');
});

// ------------------------------------------------------------------ meal plan

class PlanNotifier extends AsyncNotifier<Json?> {
  ApiClient get _api => ref.read(apiProvider);

  @override
  Future<Json?> build() async {
    ref.watch(settingsProvider);
    await ref.watch(sessionProvider.future);
    final cache = ref.read(cacheProvider);
    try {
      final plan = await _api.get<Json>('/meal-plans/current');
      await cache.writeJson('plan', plan);
      return plan;
    } on ApiException catch (e) {
      if (e.isNotFound) return null;
      if (e.isNetwork) return cache.readJson('plan');
      rethrow;
    }
  }

  Future<Json> _set(Json plan) async {
    await ref.read(cacheProvider).writeJson('plan', plan);
    state = AsyncData(plan);
    ref.invalidate(shoppingProvider);
    return plan;
  }

  /// Throws ApiException (e.g. budget_too_low) so the caller can explain the failure.
  Future<Json> generate({String? mode}) async {
    final plan = await _api.post<Json>('/meal-plans/generate', {'mode': ?mode}, {'Idempotency-Key': const Uuid().v4()});
    return _set(plan);
  }

  Future<Json> replace(int itemId, {int? recipeId}) async {
    final plan = state.value!;
    return _set(await _api.post<Json>('/meal-plans/${plan['id']}/items/$itemId/replace', {'recipe_id': ?recipeId}));
  }

  Future<Json> setPortions(int itemId, int portionsPct) async {
    final plan = state.value!;
    return _set(await _api.patch<Json>('/meal-plans/${plan['id']}/items/$itemId', {'portions_pct': portionsPct}));
  }

  Future<Json> setCooked(int itemId, bool cooked) async {
    final plan = state.value!;
    final r = await _api.post<Json>('/meal-plans/${plan['id']}/items/$itemId/cooked', {'cooked': cooked});
    ref.invalidate(pantryProvider);
    await _set(r['plan'] as Json);
    return r['pantry'] as Json;
  }

  Future<List<dynamic>> alternatives(int itemId) async {
    final plan = state.value!;
    final r = await _api.get<Json>('/meal-plans/${plan['id']}/items/$itemId/alternatives');
    return r['items'] as List<dynamic>;
  }
}

final planProvider = AsyncNotifierProvider<PlanNotifier, Json?>(PlanNotifier.new);

// ------------------------------------------------------------------ shopping list (offline-first)

class ShoppingNotifier extends AsyncNotifier<Json?> {
  ApiClient get _api => ref.read(apiProvider);
  LocalCache get _cache => ref.read(cacheProvider);
  static const _key = 'shopping';

  int get pendingOps => _cache.outbox(_key).length;

  @override
  Future<Json?> build() async {
    await ref.watch(sessionProvider.future);
    try {
      await _flush();
      final list = await _api.get<Json>('/shopping-lists/current');
      await _cache.writeJson(_key, list);
      return list;
    } on ApiException catch (e) {
      if (e.isNotFound) return null;
      if (e.isNetwork) return _cache.readJson(_key);
      rethrow;
    }
  }

  Future<void> _flush() async {
    final ops = _cache.outbox(_key);
    if (ops.isEmpty) return;
    final listId = ops.first['list_id'];
    final r = await _api.post<Json>('/shopping-lists/$listId/sync', {
      'ops': [for (final o in ops) Map<String, dynamic>.from(o)..remove('list_id')],
    });
    await _cache.setOutbox(_key, []);
    await _cache.writeJson(_key, r['list'] as Json);
  }

  /// Applies locally first, then tries the server; on network failure the op stays queued.
  Future<void> _op(Json op, Json Function(Json list) localApply) async {
    final list = state.value;
    if (list == null) return;
    final updated = localApply(Map<String, dynamic>.from(list));
    state = AsyncData(updated);
    await _cache.writeJson(_key, updated);
    final queue = [
      ..._cache.outbox(_key),
      {...op, 'list_id': list['id']},
    ];
    await _cache.setOutbox(_key, queue);
    try {
      await _flush();
      final fresh = _cache.readJson(_key);
      if (fresh != null) state = AsyncData(fresh);
    } on ApiException catch (e) {
      if (!e.isNetwork) {
        await _cache.setOutbox(_key, []);
        rethrow;
      }
    }
  }

  Future<void> toggle(int itemId, bool checked) => _op({'op': checked ? 'check' : 'uncheck', 'item_id': itemId}, (l) {
    l['items'] = [
      for (final i in (l['items'] as List).cast<Json>()) i['id'] == itemId ? {...i, 'is_checked': checked} : i,
    ];
    return l;
  });

  Future<void> addManual(String name) {
    final uuid = const Uuid().v4();
    return _op(
      {
        'op': 'add',
        'item': {'client_uuid': uuid, 'name': name},
      },
      (l) {
        l['items'] = [
          ...(l['items'] as List),
          {
            'id': -DateTime.now().millisecondsSinceEpoch,
            'client_uuid': uuid,
            'name': name,
            'is_manual': true,
            'is_checked': false,
            'category': 'other',
            'package_count': 1,
          },
        ];
        return l;
      },
    );
  }

  Future<void> remove(int itemId) => _op({'op': 'delete', 'item_id': itemId}, (l) {
    l['items'] = [
      for (final i in (l['items'] as List).cast<Json>())
        if (i['id'] != itemId) i,
    ];
    return l;
  });

  Future<int> moveCheckedToPantry() async {
    final list = state.value!;
    await _flush();
    final r = await _api.post<Json>('/shopping-lists/${list['id']}/to-pantry', {});
    state = AsyncData(r['list'] as Json);
    await _cache.writeJson(_key, r['list'] as Json);
    ref.invalidate(pantryProvider);
    return r['added'] as int;
  }

  Future<String> exportText() async {
    final list = state.value!;
    final r = await _api.dio.get<String>('/shopping-lists/${list['id']}/export');
    return r.data ?? '';
  }
}

final shoppingProvider = AsyncNotifierProvider<ShoppingNotifier, Json?>(ShoppingNotifier.new);

// ------------------------------------------------------------------ pantry

class PantryNotifier extends AsyncNotifier<Json> {
  ApiClient get _api => ref.read(apiProvider);

  @override
  Future<Json> build() async {
    await ref.watch(sessionProvider.future);
    try {
      final r = await _api.get<Json>('/pantry');
      await ref.read(cacheProvider).writeJson('pantry', r);
      return r;
    } on ApiException catch (e) {
      final cached = ref.read(cacheProvider).readJson('pantry');
      if (e.isNetwork && cached != null) return cached;
      rethrow;
    }
  }

  Future<void> add(Json body) async {
    await _api.post<Json>('/pantry', body);
    ref.invalidateSelf();
    await future;
  }

  /// Returns the transaction id so the UI can offer "undo".
  Future<int> transaction(int itemId, String kind, num quantity) async {
    final r = await _api.post<Json>('/pantry/$itemId/transactions', {'kind': kind, 'quantity': quantity});
    ref.invalidateSelf();
    await future;
    return r['transaction_id'] as int;
  }

  Future<void> undo(int txId) async {
    await _api.post<Json>('/pantry/transactions/$txId/undo');
    ref.invalidateSelf();
    await future;
  }
}

final pantryProvider = AsyncNotifierProvider<PantryNotifier, Json>(PantryNotifier.new);

final promotionsProvider = FutureProvider<Json>((ref) async {
  ref.watch(settingsProvider);
  await ref.watch(sessionProvider.future);
  return ref.read(apiProvider).get<Json>('/promotions');
});

final recipeProvider = FutureProvider.family<Json, (int, int?)>((ref, args) async {
  ref.watch(settingsProvider);
  final (id, servings) = args;
  return ref.read(apiProvider).get<Json>('/recipes/$id', query: {'servings': ?servings});
});

final ingredientSearchProvider = FutureProvider.family<List<dynamic>, String>((ref, q) async {
  final r = await ref.read(apiProvider).get<Json>('/ingredients', query: {'q': q, 'limit': 30});
  return r['items'] as List<dynamic>;
});
