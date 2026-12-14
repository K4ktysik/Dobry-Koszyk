/// Offline-first data layer. Everything the user enters and every plan lives on the device;
/// the server is optional and only used for (1) downloading fresh approximate prices and
/// (2) an optional exact online optimisation that the device double-checks and may ignore.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../core/api.dart';
import '../core/google_drive.dart';
import '../core/storage.dart';
import '../engine/catalog.dart';
import '../engine/nutrition.dart';
import '../engine/plan_service.dart';
import '../engine/planner.dart';
import '../engine/products.dart';
import '../engine/receipt.dart';
import 'local_services.dart';
import 'local_store.dart';
import 'sync.dart';
import '../core/telegram/server_sync.dart';
import '../core/telegram/telegram.dart';

export 'local_store.dart' show Json;

/// Overridden in main() after SharedPreferences is opened.
final cacheProvider = Provider<LocalCache>((ref) => throw UnimplementedError('cacheProvider not overridden'));
final storeProvider = Provider<LocalStore>((ref) => LocalStore(ref.read(cacheProvider)));

/// Optional online server (price updates, exact online planning). Address editable in the app.
final apiProvider = Provider<ApiClient>((ref) {
  final saved = telegramWebApp() != null ? null : ref.read(cacheProvider).getString('settings:api_url');
  return ApiClient(TokenStorage(), baseUrl: saved == null ? null : normalizeServerUrl(saved));
});

/// Overridable clock (tests).
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

String _lang(Ref ref) => ref.read(settingsProvider).locale?.languageCode ?? 'pl';

// ------------------------------------------------------------------ settings (locale, theme, server)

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

  Future<void> setTheme(ThemeMode mode) async {
    await ref.read(cacheProvider).setString('settings:theme', mode.name);
    state = AppSettings(locale: state.locale, themeMode: mode);
  }

  Future<void> setServerUrl(String url) async {
    final normalized = normalizeServerUrl(url);
    await ref.read(cacheProvider).setString('settings:api_url', normalized);
    ref.read(apiProvider).setBaseUrl(normalized);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

// ------------------------------------------------------------------ catalog (bundled + downloaded)

class CatalogNotifier extends AsyncNotifier<Catalog> {
  @override
  Future<Catalog> build() async {
    final cache = ref.read(cacheProvider);
    final catalog =
        cache.readJson('catalog:catalog') ??
        jsonDecode(await rootBundle.loadString('assets/catalog/catalog.json')) as Json;
    final prices =
        cache.readJson('catalog:prices') ??
        jsonDecode(await rootBundle.loadString('assets/catalog/prices.json')) as Json;
    return Catalog(catalog, prices);
  }

  /// Download the latest catalog + approximate prices from the server (online, optional).
  /// Returns the new price snapshot date. Throws ApiException on network/server errors.
  Future<String?> updateFromServer() async {
    final api = ref.read(apiProvider);
    final prices = await api.get<Json>('/catalog/prices');
    final catalog = await api.get<Json>('/catalog/bundle');
    if (prices['format'] != 1 || catalog['format'] != 1 || prices['offers'] is! List || catalog['recipes'] is! List) {
      throw ApiException('bad_bundle', 'Unsupported data format from server');
    }
    final cache = ref.read(cacheProvider);
    await cache.writeJson('catalog:catalog', catalog);
    await cache.writeJson('catalog:prices', prices);
    ref.invalidateSelf();
    await future;
    unawaited(ref.read(outboxProvider.notifier).flush()); // online now: send queued shared prices too
    return prices['as_of'] as String?;
  }
}

final catalogProvider = AsyncNotifierProvider<CatalogNotifier, Catalog>(CatalogNotifier.new);

// ------------------------------------------------------------------ profile (local, no account)

class SessionNotifier extends AsyncNotifier<Json> {
  LocalStore get _store => ref.read(storeProvider);

  @override
  Future<Json> build() async {
    final p = _store.read('profile') ?? LocalStore.defaultProfile(_lang(ref));
    // upgrade older documents
    (p['preferences'] as Map).putIfAbsent('exact_online', () => false);
    return p;
  }

  Future<Json> _apply(void Function(Json p) change) async {
    final p = Map<String, dynamic>.from(state.value ?? await future);
    change(p);
    await _store.write('profile', p);
    state = AsyncData(p);
    return p;
  }

  Future<Json> patchPreferences(Json body) => _apply((p) {
    final prefs = Map<String, dynamic>.from(p['preferences'] as Map);
    final user = Map<String, dynamic>.from(p['user'] as Map);
    body.forEach(
      (k, v) => ['display_name', 'language', 'city', 'postal_code'].contains(k) ? user[k] = v : prefs[k] = v,
    );
    p['preferences'] = prefs;
    p['user'] = user;
  });

  Future<Json> putStores(List<String> codes) => _apply((p) => p['stores'] = codes.toSet().toList()..sort());
  Future<Json> putEquipment(List<String> codes) => _apply((p) => p['equipment'] = codes.toSet().toList()..sort());

  Future<Json> putMembers(List<Json> members) => _apply((p) {
    var next = (p['members'] as List).fold<int>(0, (m, x) => (x['id'] as int) > m ? x['id'] as int : m) + 1;
    p['members'] = [
      for (final m in members)
        {
          'id': m['id'] ?? next++,
          'name': m['name'],
          'age_group': m['age_group'] ?? 'adult',
          'portion_pct': m['portion_pct'] ?? 100,
          'user_id': null,
          'allergens': (m['allergens'] as List? ?? []).toSet().toList(),
          'avoid_traces': m['avoid_traces'] ?? true,
          'excluded_ingredients': (m['excluded_ingredients'] as List? ?? []).toSet().toList(),
          'custom_allergens': m['custom_allergens'] ?? [],
          'preferences': m['preferences'] ?? [],
        },
    ];
  });

  /// Exclude (or allow again) an ingredient for the whole household, e.g. from a recipe or the profile.
  Future<Json> setExcluded(String code, bool excluded) => _apply((p) {
    p['members'] = [
      for (final m in (p['members'] as List).cast<Map>())
        {
          ...m,
          'excluded_ingredients': excluded
              ? {...(m['excluded_ingredients'] as List? ?? const []), code}.toList()
              : [
                  for (final c in (m['excluded_ingredients'] as List? ?? const []))
                    if (c != code) c,
                ],
        },
    ];
  });

  Future<Json> putLoyalty(List<Json> programs) => _apply((p) => p['loyalty_programs'] = programs);

  Future<Json> putBudget(String amountPln, String period) => _apply((p) {
    final grosze = (double.parse(amountPln.replaceAll(',', '.')) * 100).round();
    p['budget'] = {'amount_grosze': grosze, 'period': period};
  });

  Future<Json> putNutrition(Json body) => _apply((p) {
    p['nutrition_goal'] = body['mode'] == 'none' ? {'mode': 'none'} : body;
  });

  /// Health-data consent (kept even though data stays on the device; withdrawing deletes allergy data).
  Future<Json> consents({bool? health, bool? ai}) => _apply((p) {
    final u = Map<String, dynamic>.from(p['user'] as Map);
    if (health != null) {
      u['consent_health_data'] = health;
      if (!health) {
        p['members'] = [
          for (final m in (p['members'] as List).cast<Map>())
            {...m, 'allergens': <String>[], 'custom_allergens': <String>[]},
        ];
      }
    }
    if (ai != null) u['consent_ai_processing'] = ai;
    p['user'] = u;
  });

  /// "Delete account" = wipe all local data.
  Future<void> deleteAccount() async {
    await ref.read(cacheProvider).clearAll();
    ref.invalidateSelf();
    ref.invalidate(planProvider);
    ref.invalidate(shoppingProvider);
    ref.invalidate(pantryProvider);
    ref.invalidate(catalogProvider);
  }

  String exportData() => _store.exportAll();
}

final sessionProvider = AsyncNotifierProvider<SessionNotifier, Json>(SessionNotifier.new);

final referenceProvider = FutureProvider<Json>((ref) async {
  ref.watch(settingsProvider);
  final cat = await ref.watch(catalogProvider.future);
  return referenceJson(cat, _lang(ref));
});

final storesProvider = FutureProvider<List<dynamic>>(
  (ref) async => storesJson(await ref.watch(userCatalogProvider.future)),
);

// ------------------------------------------------------------------ meal plan (computed on device)

/// Runs in a background isolate (compute) so the UI stays responsive.
Json _planJob(Json a) {
  try {
    final cat = Catalog(a['catalog'] as Json, a['prices'] as Json);
    final ctx = PlanContext(
      cat,
      a['profile'] as Json,
      (a['pantry'] as List).cast<Map>(),
      DateTime.parse(a['today'] as String),
      a['lang'] as String,
      modeOverride: a['mode'] as String?,
      favorites: (a['favorites'] as List).cast<int>().toSet(),
    );
    final out = generateLocalPlan(
      ctx,
      weekStart: DateTime.parse(a['week_start'] as String),
      planId: a['plan_id'] as int,
      version: a['version'] as int,
      locked: (a['locked'] as Map).cast<String, int>(),
      excluded: {
        for (final e in (a['excluded'] as Map).entries) e.key as String: (e.value as List).cast<int>().toSet(),
      },
      portions: (a['portions'] as Map).cast<String, int>(),
      hintCodes: (a['hint'] as Map?)?.cast<String, String>(),
      previousList: a['previous_list'] as Json?,
      previousItems: {
        for (final e in ((a['previous_items'] as Map?) ?? {}).entries)
          e.key as String: (e.value as Map).cast<String, dynamic>(),
      },
    );
    return {'plan': out.plan, 'list': out.shoppingList};
  } on PlanningException catch (e) {
    return {
      'error': {'code': e.code, 'message': e.message, 'details': e.details},
    };
  }
}

class PlanNotifier extends AsyncNotifier<Json?> {
  LocalStore get _store => ref.read(storeProvider);

  @override
  Future<Json?> build() async => _store.read('plan');

  Future<Json> _run({
    DateTime? weekStart,
    String? mode,
    Map<String, int> locked = const {},
    Map<String, List<int>> excluded = const {},
    Map<String, int> portions = const {},
    bool newPlan = true,
  }) async {
    final cat = await effectiveCatalog(ref);
    final profile = await ref.read(sessionProvider.future);
    final now = ref.read(clockProvider)();
    final old = state.value;
    final ws = weekStart ?? (newPlan ? defaultWeekStart(now) : DateTime.parse(old!['week_start'] as String));
    final pantry = ((_store.read('pantry') ?? PantryOps.empty())['items'] as List).cast<Map>();
    Map<String, String>? hint;
    if ((profile['preferences'] as Map)['exact_online'] == true) {
      hint = await _exactOnline(profile, pantry, ws, mode, locked);
    }
    final args = <String, dynamic>{
      'catalog': cat.catalogJson,
      'prices': cat.pricesJson,
      'profile': profile,
      'pantry': pantry,
      'today': now.toIso8601String(),
      'lang': _lang(ref),
      'mode': mode,
      'favorites': _favorites().toList(),
      'week_start': isoDate(ws),
      'plan_id': newPlan ? _store.nextId('plan') : old!['id'],
      'version': newPlan ? 1 : (old!['version'] as int) + 1,
      'locked': locked,
      'excluded': excluded,
      'portions': portions,
      'hint': hint,
      'previous_list': newPlan ? null : _store.read('shopping'),
      'previous_items': newPlan
          ? null
          : {for (final i in (old!['items'] as List).cast<Map>()) '${i['day']}|${i['meal_type']}': i},
    };
    final res = kIsWeb ? _planJob(args) : await compute(_planJob, args);
    if (res['error'] != null) {
      final e = res['error'] as Map;
      throw ApiException(e['code'] as String, e['message'] as String, status: 422, details: e['details']);
    }
    final plan = res['plan'] as Json;
    if (hint != null) (plan['summary'] as Map)['online_check'] = 'used';
    if (newPlan && old != null) _archive(old);
    await _store.write('plan', plan);
    await _store.write('shopping', res['list'] as Json);
    state = AsyncData(plan);
    ref.invalidate(shoppingProvider);
    return plan;
  }

  Future<Map<String, String>?> _exactOnline(
    Json profile,
    List<Map> pantry,
    DateTime ws,
    String? mode,
    Map<String, int> locked,
  ) async {
    try {
      final cat = await ref.read(catalogProvider.future);
      // Exchange stable codes, never local ids (another server's database ids may differ).
      final pantryByCode = [
        for (final p in pantry)
          if (p['ingredient_id'] != null && cat.ingredients[p['ingredient_id']] != null)
            {
              'ingredient_code': cat.ingredients[p['ingredient_id']]!.code,
              'quantity': p['quantity'],
              'unit': p['unit'],
              'expires_on': p['expires_on'],
            },
      ];
      final res = await ref.read(apiProvider).post<Json>('/optimize', {
        // the server does not know the user's own stores; the on-device plan still uses them
        'profile': {
          ...profile,
          'stores': [
            for (final c in (profile['stores'] as List).cast<String>())
              if (!isCustomStore(c)) c,
          ],
        },
        'pantry': pantryByCode,
        'week_start': isoDate(ws),
        'mode': mode,
        'locked': {for (final e in locked.entries) e.key: cat.recipes[e.value]?.code},
      });
      return (res['assignment'] as Map).cast<String, String>();
    } catch (_) {
      return null; // offline or server error: the on-device plan is used
    }
  }

  void _archive(Json old) {
    final h = _store.read('plan_history') ?? {'plans': <Json>[]};
    final list = (h['plans'] as List).cast<Json>()..insert(0, {...old, 'status': 'archived'});
    h['plans'] = list.take(12).toList();
    _store.write('plan_history', h);
  }

  Set<int> _favorites() => ((_store.read('favorites')?['ids'] as List?) ?? []).cast<int>().toSet();

  Future<Json> generate({String? mode}) => _run(mode: mode);

  String _key(Map i) => '${i['day']}|${i['meal_type']}';

  Future<Json> replace(int itemId, {int? recipeId}) {
    final plan = state.value!;
    final locked = <String, int>{};
    final excluded = <String, List<int>>{};
    final portions = <String, int>{};
    for (final i in (plan['items'] as List).cast<Map>()) {
      portions[_key(i)] = i['portions_pct'] as int;
      if (i['id'] == itemId) {
        recipeId != null ? locked[_key(i)] = recipeId : excluded[_key(i)] = [i['recipe_id'] as int];
      } else {
        locked[_key(i)] = i['recipe_id'] as int;
      }
    }
    return _run(
      mode: plan['optimization_mode'] as String?,
      locked: locked,
      excluded: excluded,
      portions: portions,
      newPlan: false,
    );
  }

  /// Meals of the current plan whose recipe needs an ingredient the household excluded (cooked meals stay).
  Future<List<int>> itemsWithExcluded() async {
    final plan = state.value;
    if (plan == null) return const [];
    final cat = await ref.read(catalogProvider.future);
    final excluded = excludedIngredientIds(cat, await ref.read(sessionProvider.future));
    return [
      for (final i in (plan['items'] as List).cast<Map>())
        if (i['cooked'] != true &&
            (cat.recipes[i['recipe_id']]?.ingredients.any((ri) => !ri.optional && excluded.contains(ri.ingredientId)) ??
                false))
          i['id'] as int,
    ];
  }

  /// Re-plans only the meals that need an excluded ingredient; everything else stays. Returns how many changed.
  Future<int> applyExclusions() async {
    final plan = state.value;
    final affected = (await itemsWithExcluded()).toSet();
    if (plan == null || affected.isEmpty) {
      // Optional ingredients may still be dropped: refresh the list/costs of the same meals.
      if (plan != null) await setPortions(-1, 100);
      return 0;
    }
    final locked = <String, int>{};
    final excluded = <String, List<int>>{};
    final portions = <String, int>{};
    for (final i in (plan['items'] as List).cast<Map>()) {
      portions[_key(i)] = i['portions_pct'] as int;
      affected.contains(i['id'])
          ? excluded[_key(i)] = [i['recipe_id'] as int]
          : locked[_key(i)] = i['recipe_id'] as int;
    }
    await _run(
      mode: plan['optimization_mode'] as String?,
      locked: locked,
      excluded: excluded,
      portions: portions,
      newPlan: false,
    );
    return affected.length;
  }

  Future<Json> setPortions(int itemId, int portionsPct) {
    final plan = state.value!;
    final locked = <String, int>{};
    final portions = <String, int>{};
    for (final i in (plan['items'] as List).cast<Map>()) {
      locked[_key(i)] = i['recipe_id'] as int;
      portions[_key(i)] = i['id'] == itemId ? portionsPct : i['portions_pct'] as int;
    }
    return _run(mode: plan['optimization_mode'] as String?, locked: locked, portions: portions, newPlan: false);
  }

  Future<Json> setCooked(int itemId, bool cooked) async {
    final plan = Map<String, dynamic>.from(state.value!);
    final cat = await ref.read(catalogProvider.future);
    final ops = PantryOps(_store.read('pantry') ?? PantryOps.empty(), ref.read(clockProvider)());
    final item = (plan['items'] as List).cast<Json>().firstWhere((i) => i['id'] == itemId);
    Json result = {'consumed': [], 'not_in_pantry': [], 'reverted': 0};
    if (cooked && item['cooked'] != true) {
      item['cooked'] = true;
      result = {...ops.consumeForMeal(cat, item), 'reverted': 0};
    } else if (!cooked && item['cooked'] == true) {
      item['cooked'] = false;
      result['reverted'] = ops.revertMeal(itemId);
    }
    await _store.write('pantry', ops.data);
    await _store.write('plan', plan);
    state = AsyncData(plan);
    ref.invalidate(pantryProvider);
    return result;
  }

  Future<List<dynamic>> alternatives(int itemId) async {
    final cat = await effectiveCatalog(ref);
    final profile = await ref.read(sessionProvider.future);
    final item = (state.value!['items'] as List).cast<Json>().firstWhere((i) => i['id'] == itemId);
    return alternativesFor(cat, profile, item, _lang(ref), ref.read(clockProvider)());
  }

  List<Json> history() => [
    if (state.value != null) state.value!,
    ...((_store.read('plan_history')?['plans'] as List?) ?? []).cast<Json>(),
  ];

  Future<Json> compare() async {
    final cat = await effectiveCatalog(ref);
    final profile = await ref.read(sessionProvider.future);
    final pantry = ((_store.read('pantry') ?? PantryOps.empty())['items'] as List).cast<Map>();
    return compareStores(cat, profile, state.value!, pantry, ref.read(clockProvider)());
  }
}

final planProvider = AsyncNotifierProvider<PlanNotifier, Json?>(PlanNotifier.new);

// ------------------------------------------------------------------ shopping list (local)

class ShoppingNotifier extends AsyncNotifier<Json?> {
  LocalStore get _store => ref.read(storeProvider);

  int get pendingOps => 0; // everything is local

  @override
  Future<Json?> build() async => _store.read('shopping');

  Future<void> _save(Json list) async {
    list['totals'] = shoppingTotals(list);
    list['version'] = ((list['version'] as int?) ?? 0) + 1;
    await _store.write('shopping', list);
    state = AsyncData(list);
  }

  Future<void> toggle(int itemId, bool checked) async {
    final l = Map<String, dynamic>.from(state.value!);
    l['items'] = [
      for (final i in (l['items'] as List).cast<Json>()) i['id'] == itemId ? {...i, 'is_checked': checked} : i,
    ];
    await _save(l);
  }

  Future<void> addManual(String name) async {
    final l = Map<String, dynamic>.from(state.value!);
    final items = (l['items'] as List).cast<Json>();
    final id = items.fold<int>(0, (m, i) => (i['id'] as int) > m ? i['id'] as int : m) + 1;
    l['items'] = [
      ...items,
      {
        'id': id,
        'client_uuid': const Uuid().v4(),
        'name': name,
        'is_manual': true,
        'is_checked': false,
        'category': 'other',
        'package_count': 1,
        'final_total_grosze': null,
        'added_to_pantry': false,
      },
    ];
    await _save(l);
  }

  Future<void> remove(int itemId) async {
    final l = Map<String, dynamic>.from(state.value!);
    l['items'] = [
      for (final i in (l['items'] as List).cast<Json>())
        if (i['id'] != itemId) i,
    ];
    await _save(l);
  }

  Future<int> moveCheckedToPantry() async {
    final cat = await ref.read(catalogProvider.future);
    final l = Map<String, dynamic>.from(state.value!);
    l['items'] = [for (final i in (l['items'] as List).cast<Json>()) Map<String, dynamic>.from(i)];
    final ops = PantryOps(_store.read('pantry') ?? PantryOps.empty(), ref.read(clockProvider)());
    final n = ops.addFromShoppingList(cat, l, _lang(ref));
    await _store.write('pantry', ops.data);
    await _save(l);
    ref.invalidate(pantryProvider);
    return n;
  }

  Future<String> exportText() async => shoppingExportText(state.value!, _lang(ref));
}

final shoppingProvider = AsyncNotifierProvider<ShoppingNotifier, Json?>(ShoppingNotifier.new);

// ------------------------------------------------------------------ pantry (local transactions)

class PantryNotifier extends AsyncNotifier<Json> {
  LocalStore get _store => ref.read(storeProvider);
  PantryOps _ops() => PantryOps(_store.read('pantry') ?? PantryOps.empty(), ref.read(clockProvider)());

  @override
  Future<Json> build() async => _ops().view();

  Future<void> _commit(PantryOps ops) async {
    await _store.write('pantry', ops.data);
    state = AsyncData(ops.view());
  }

  static const _factor = {
    'kg': ('g', 1000),
    'l': ('ml', 1000),
    'g': ('g', 1),
    'ml': ('ml', 1),
    'pcs': ('pcs', 1),
    'szt': ('pcs', 1),
  };

  /// body: {ingredient_code?, name?, quantity?, unit, expires_on?, storage?}
  Future<void> add(Json body) async {
    final cat = await ref.read(catalogProvider.future);
    final ing = body['ingredient_code'] == null ? null : cat.ingredientsByCode[body['ingredient_code']];
    final (unit, f) = _factor[(body['unit'] as String? ?? 'g').toLowerCase()] ?? ('pcs', 1);
    if (ing != null && ing.unit != unit) throw ApiException('unit_mismatch', 'Unit must be ${ing.unit}');
    final ops = _ops();
    final q = body['quantity'] as num?;
    ops.add(
      name: (body['name'] as String?) ?? ing?.name(_lang(ref)) ?? '?',
      unit: unit,
      quantity: q == null ? null : q * f,
      ingredientId: ing?.id,
      category: ing?.category,
      storage: (body['storage'] as String?) ?? ing?.storage ?? 'cupboard',
      expiresOn: body['expires_on'] as String?,
      purchasedOn: body['purchased_on'] as String?,
    );
    await _commit(ops);
  }

  Future<int> transaction(int itemId, String kind, num quantity) async {
    final ops = _ops();
    final item = ops.items.firstWhere((i) => i['id'] == itemId);
    num delta = kind == 'add' ? quantity : -quantity;
    if (kind == 'adjust') delta = item['quantity_known'] == true ? quantity - (item['quantity'] as num) : quantity;
    try {
      final t = ops.change(itemId, delta, kind);
      await _commit(ops);
      return t['id'] as int;
    } on StateError catch (e) {
      throw ApiException(e.message, e.message, status: 409);
    }
  }

  Future<void> undo(int txId) async {
    final ops = _ops()..undo(txId);
    await _commit(ops);
  }
}

final pantryProvider = AsyncNotifierProvider<PantryNotifier, Json>(PantryNotifier.new);

// ------------------------------------------------------------------ catalog views

final promotionsProvider = FutureProvider<Json>((ref) async {
  ref.watch(settingsProvider);
  final cat = await ref.watch(catalogProvider.future);
  final profile = await ref.watch(sessionProvider.future);
  return promotionsJson(cat, profile, _lang(ref), ref.read(clockProvider)());
});

class FavoritesNotifier extends Notifier<Set<int>> {
  @override
  Set<int> build() => ((ref.read(storeProvider).read('favorites')?['ids'] as List?) ?? []).cast<int>().toSet();

  Future<void> toggle(int id) async {
    final s = {...state};
    s.contains(id) ? s.remove(id) : s.add(id);
    await ref.read(storeProvider).write('favorites', {'ids': s.toList()});
    state = s;
  }
}

final favoritesProvider = NotifierProvider<FavoritesNotifier, Set<int>>(FavoritesNotifier.new);

class RatingsNotifier extends Notifier<Map<String, dynamic>> {
  @override
  Map<String, dynamic> build() => ref.read(storeProvider).read('ratings') ?? {};

  Future<void> rate(int id, int stars) async {
    final s = {...state, '$id': stars};
    await ref.read(storeProvider).write('ratings', s);
    state = s;
  }
}

final ratingsProvider = NotifierProvider<RatingsNotifier, Map<String, dynamic>>(RatingsNotifier.new);

final recipeProvider = FutureProvider.family<Json, (int, int?)>((ref, args) async {
  ref.watch(settingsProvider);
  final cat = await ref.watch(userCatalogProvider.future);
  final profile = await ref.watch(sessionProvider.future);
  return recipeDetail(
    cat,
    profile,
    args.$1,
    args.$2,
    _lang(ref),
    ref.read(clockProvider)(),
    favorites: ref.watch(favoritesProvider),
    ratings: ref.watch(ratingsProvider),
  );
});

final recipeListProvider = FutureProvider.family<List<Json>, (String, bool, bool)>((ref, a) async {
  ref.watch(settingsProvider);
  final cat = await ref.watch(catalogProvider.future);
  final profile = await ref.watch(sessionProvider.future);
  return recipeList(
    cat,
    profile,
    _lang(ref),
    ref.read(clockProvider)(),
    q: a.$1,
    eligibleOnly: a.$2,
    favoritesOnly: a.$3,
    favorites: ref.watch(favoritesProvider),
  );
});

final ingredientSearchProvider = FutureProvider.family<List<dynamic>, String>((ref, q) async {
  final cat = await ref.watch(catalogProvider.future);
  return searchIngredients(cat, q, _lang(ref));
});

Map<String, dynamic> estimateEnergy(Json body) => estimateAdultEnergy(
  body['sex'] as String,
  body['age'] as int,
  double.parse('${body['weight_kg']}'),
  double.parse('${body['height_cm']}'),
  body['activity'] as String,
  body['goal'] as String,
);

// ------------------------------------------------------------------ my paid prices (most reliable source)

class MyPricesNotifier extends Notifier<List<Json>> {
  @override
  List<Json> build() => ((ref.read(storeProvider).read('my_prices')?['items'] as List?) ?? []).cast<Json>();

  Future<void> _save(List<Json> items, {String? clearedAt}) async {
    final store = ref.read(storeProvider);
    final cleared = clearedAt ?? store.read('my_prices')?['cleared_at'];
    await store.write('my_prices', {'items': items, 'cleared_at': ?cleared});
    state = items;
  }

  /// Record what the user actually paid for `packageCount` packages of a shopping-list item.
  Future<void> addFromListItem(
    Json item, {
    required int totalGrosze,
    required String storeCode,
    required bool discounted,
  }) async {
    final cat = await ref.read(catalogProvider.future);
    final store = cat.storesByCode[storeCode];
    final count = (item['package_count'] as int?) ?? 1;
    if (store == null || item['ingredient_id'] == null || item['package_quantity'] == null || totalGrosze <= 0) {
      throw ApiException('invalid_price', 'Missing product data for this item');
    }
    final id = ref.read(storeProvider).nextId('my_price');
    final obs = <String, dynamic>{
      'id': id,
      'ingredient_id': item['ingredient_id'],
      'store_id': store.id,
      'store_code': storeCode,
      'product_name': item['name'],
      'unit': item['unit'],
      'package_milli': ((item['package_quantity'] as num) * 1000).round(),
      'price': (totalGrosze / count).round(),
      'package_count': count,
      'total_grosze': totalGrosze,
      'discounted': discounted,
      'observed_at': ref.read(clockProvider)().toIso8601String(),
    };
    await _save([...state, obs]);
    await ref.read(outboxProvider.notifier).enqueueMyPrices([obs], source: 'list');
    // Mark the list item with what was paid (the plan itself is re-optimised on the next generation/replace).
    final list = ref.read(shoppingProvider).value;
    if (list != null) {
      final l = Map<String, dynamic>.from(list);
      l['items'] = [
        for (final i in (l['items'] as List).cast<Json>())
          i['id'] == item['id'] ? {...i, 'paid_grosze': totalGrosze, 'paid_store': storeCode} : i,
      ];
      await ref.read(storeProvider).write('shopping', l);
      ref.invalidate(shoppingProvider);
    }
    ref.invalidate(recipeProvider);
  }

  /// Prices read from a receipt (already reviewed by the user). `observedAt` is the receipt date, so old receipts
  /// expire sooner. Confirmed receipt names are remembered for the next receipt.
  ///
  /// A shop or place that is not a known chain ([storeName]) becomes an own store; it joins "my stores" (planner)
  /// unless the receipt is only eating out (coffee, kebab…).
  Future<int> addFromReceipt(
    List<ReceiptPriceInput> items, {
    String? storeCode,
    String? storeName,
    required DateTime observedAt,
  }) async {
    final cat = withUserData(await ref.read(catalogProvider.future), state, ref.read(customStoresProvider));
    var store = storeCode == null ? null : cat.storesByCode[storeCode];
    if (store == null && (storeName ?? '').trim().isNotEmpty) {
      final custom = await ref.read(customStoresProvider.notifier).add(storeName!);
      store = Store(custom);
      if (items.any((i) => i.product.category != 'eating_out')) {
        final profile = await ref.read(sessionProvider.future);
        final mine = ((profile['stores'] as List?) ?? const []).cast<String>();
        if (!mine.contains(store.code)) await ref.read(sessionProvider.notifier).putStores([...mine, store.code]);
      }
    }
    if (store == null) throw ApiException('invalid_price', 'Unknown store');
    storeCode = store.code;
    final local = ref.read(storeProvider);
    final added = <Json>[];
    final learned = Map<String, int>.from(ref.read(receiptNamesProvider));
    final learnedProducts = Map<String, String>.from(ref.read(receiptProductNamesProvider));
    for (final it in items) {
      final ing = it.product.ingredientId == null ? null : cat.ingredients[it.product.ingredientId];
      if (it.priceGrosze <= 0 || it.packageMilli <= 0 || it.packageCount <= 0) continue;
      added.add({
        'id': local.nextId('my_price'),
        'ingredient_id': ing?.id, // null: a product outside the recipes (kept for price history/sharing)
        'product_ref': it.product.ref,
        'product_title': it.product.title,
        'store_id': store.id,
        'store_code': storeCode,
        if (isCustomStore(storeCode)) 'store_name': store.name,
        'product_name': it.receiptName,
        'unit': ing?.unit ?? it.product.unit,
        'package_milli': it.packageMilli,
        'price': it.priceGrosze,
        'package_count': it.packageCount,
        'total_grosze': it.priceGrosze * it.packageCount,
        'discounted': it.discounted,
        'observed_at': observedAt.toIso8601String(),
        'source': 'receipt',
      });
      final key = receiptKey(it.receiptName);
      if (key.isEmpty) continue;
      if (it.product.kind == 'ingredient') {
        learned[key] = ing!.id;
        learnedProducts.remove(key);
      } else {
        learnedProducts[key] = it.product.ref;
        learned.remove(key);
      }
    }
    if (added.isEmpty) return 0;
    await _save([...state, ...added]);
    await ref.read(receiptNamesProvider.notifier).replace(learned);
    await ref.read(receiptProductNamesProvider.notifier).replace(learnedProducts);
    await ref.read(outboxProvider.notifier).enqueueMyPrices(added, source: 'receipt');
    ref.invalidate(recipeProvider);
    return added.length;
  }

  /// A price entered while adding a product (pantry). A store typed by hand (or picked on the map) becomes one of
  /// the user's own stores: it is added to "my stores" and the planner uses it like any chain.
  Future<void> addManual({
    required ProductHit product,
    required int packageMilli,
    required int priceGrosze,
    String? storeCode,
    String? storeName,
    String? storeOsmId,
    int? regularPriceGrosze,
    bool discounted = false,
    bool loyaltyCard = false,
  }) async {
    // (not effectiveCatalog: this notifier must not read itself)
    final cat = withUserData(await ref.read(catalogProvider.future), state, ref.read(customStoresProvider));
    final ing = product.ingredientId == null ? null : cat.ingredients[product.ingredientId];
    var store = storeCode == null ? null : cat.storesByCode[storeCode];
    if (priceGrosze <= 0 || packageMilli <= 0 || (store == null && (storeName ?? '').trim().isEmpty)) {
      throw ApiException('invalid_price', 'Missing price data');
    }
    Json? custom;
    if (store == null) {
      custom = await ref.read(customStoresProvider.notifier).add(storeName!, osmId: storeOsmId);
    } else if (isCustomStore(store.code)) {
      custom = ref.read(customStoresProvider).firstWhere((c) => c['code'] == store.code);
    }
    if (custom != null) {
      final profile = await ref.read(sessionProvider.future);
      final mine = ((profile['stores'] as List?) ?? const []).cast<String>();
      if (!mine.contains(custom['code'])) {
        await ref.read(sessionProvider.notifier).putStores([...mine, custom['code'] as String]);
      }
    }
    final obs = <String, dynamic>{
      'id': ref.read(storeProvider).nextId('my_price'),
      'ingredient_id': ing?.id,
      'product_ref': product.ref,
      'product_title': product.title,
      'store_id': custom?['id'] ?? store!.id,
      'store_code': custom?['code'] ?? store!.code,
      'store_name': custom?['name'],
      'store_osm_id': custom?['osm_id'] ?? storeOsmId,
      'product_name': product.title,
      'unit': ing?.unit ?? product.unit,
      'package_milli': packageMilli,
      'price': priceGrosze,
      'regular_price': regularPriceGrosze,
      'package_count': 1,
      'total_grosze': priceGrosze,
      'discounted': discounted,
      'loyalty_card': loyaltyCard,
      'observed_at': ref.read(clockProvider)().toIso8601String(),
      'source': 'pantry',
    };
    await _save([...state, obs]);
    ref.invalidate(recipeProvider);
    await ref.read(outboxProvider.notifier).enqueueMyPrices([obs], source: 'pantry');
  }

  /// Clearing is remembered (date), so a Google Drive sync does not bring the deleted prices back.
  Future<void> clear() => _save([], clearedAt: ref.read(clockProvider)().toUtc().toIso8601String());
}

// ------------------------------------------------------------------ sharing prices with the server (consent)

/// {consent: bool, asked: bool, device_id: random install id}. Nothing is sent without consent.
class SharingNotifier extends Notifier<Json> {
  @override
  Json build() {
    final s = Map<String, dynamic>.from(ref.read(storeProvider).read('sharing') ?? {});
    s.putIfAbsent('consent', () => false);
    s.putIfAbsent('asked', () => false);
    s.putIfAbsent('device_id', () => const Uuid().v4());
    return s;
  }

  bool get consent => state['consent'] == true;
  String get deviceId => state['device_id'] as String;

  Future<void> _save(Json s) async {
    await ref.read(storeProvider).write('sharing', s);
    state = s;
  }

  Future<void> setConsent(bool v) async {
    await _save({...state, 'consent': v, 'asked': true});
    if (v) {
      await ref.read(outboxProvider.notifier).flush();
    } else {
      await ref.read(outboxProvider.notifier).clear();
    }
  }
}

final sharingProvider = NotifierProvider<SharingNotifier, Json>(SharingNotifier.new);

/// Prices waiting to be sent (kept across restarts; sent when the server is reachable).
class OutboxNotifier extends Notifier<List<Json>> {
  @override
  List<Json> build() => ((ref.read(storeProvider).read('observation_outbox')?['items'] as List?) ?? []).cast<Json>();

  Future<void> _save(List<Json> items) async {
    await ref.read(storeProvider).write('observation_outbox', {'items': items});
    state = items;
  }

  Future<void> clear() => _save([]);

  Future<void> enqueueMyPrices(List<Json> prices, {required String source}) async {
    if (!ref.read(sharingProvider.notifier).consent || prices.isEmpty) return;
    final cat = await ref.read(catalogProvider.future);
    final items = <Json>[
      for (final p in prices)
        if (cat.ingredients[p['ingredient_id']] != null || (p['product_ref'] as String?) != null)
          {
            if (cat.ingredients[p['ingredient_id']] case final ing?) 'ingredient_code': ing.code,
            if ((p['product_ref'] as String?)?.startsWith('g:') == true)
              'generic_code': (p['product_ref'] as String).substring(2),
            if (p['product_title'] != null) 'product_name': p['product_title'],
            // Own stores are unknown to the server: they travel by name (reviewed there, never auto-published).
            if (p['store_code'] != null && !isCustomStore(p['store_code'] as String)) 'store_code': p['store_code'],
            if (p['store_name'] != null) 'store_name': p['store_name'],
            if (p['store_osm_id'] != null) 'store_osm_id': p['store_osm_id'],
            'package_milli': p['package_milli'],
            'price_grosze': p['price'],
            if (p['regular_price'] != null) 'regular_price_grosze': p['regular_price'],
            'discounted': p['discounted'] == true,
            'loyalty_card': p['loyalty_card'] == true,
            'observed_at': p['observed_at'],
            'source': source,
          },
    ];
    await _save([...state, ...items]);
    unawaited(flush());
  }

  /// Sends queued prices. Returns how many were sent; offline/server errors keep them queued.
  Future<int> flush() async {
    if (state.isEmpty || !ref.read(sharingProvider.notifier).consent) return 0;
    final batch = state.take(100).toList();
    try {
      await ref.read(apiProvider).post<Json>('/observations', {
        'device_id': ref.read(sharingProvider.notifier).deviceId,
        'items': batch,
      });
    } catch (_) {
      return 0; // no internet / server down: try again later
    }
    await _save(state.skip(batch.length).toList());
    return batch.length + (state.isEmpty ? 0 : await flush());
  }
}

final outboxProvider = NotifierProvider<OutboxNotifier, List<Json>>(OutboxNotifier.new);

/// One reviewed receipt line to be stored as the user's own price.
class ReceiptPriceInput {
  const ReceiptPriceInput({
    required this.receiptName,
    required this.product,
    required this.packageMilli,
    required this.packageCount,
    required this.priceGrosze,
    required this.discounted,
  });
  final String receiptName;
  final ProductHit product; // ingredient, generic or own product
  final int packageMilli;
  final int packageCount;
  final int priceGrosze;
  final bool discounted;
}

/// Receipt names the user has confirmed → ingredient id (kept on the device only).
class ReceiptNamesNotifier extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() =>
      ((ref.read(storeProvider).read('receipt_names')?['map'] as Map?) ?? {}).cast<String, int>();

  Future<void> replace(Map<String, int> map) async {
    final doc = ref.read(storeProvider).read('receipt_names') ?? {};
    await ref.read(storeProvider).write('receipt_names', {...doc, 'map': map});
    state = map;
  }
}

/// Receipt names the user mapped to a generic or own product → product ref (g:… / u:…).
class ReceiptProductNamesNotifier extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() =>
      ((ref.read(storeProvider).read('receipt_names')?['products'] as Map?) ?? {}).cast<String, String>();

  Future<void> replace(Map<String, String> map) async {
    final doc = ref.read(storeProvider).read('receipt_names') ?? {};
    await ref.read(storeProvider).write('receipt_names', {...doc, 'products': map});
    state = map;
  }
}

final receiptProductNamesProvider = NotifierProvider<ReceiptProductNamesNotifier, Map<String, String>>(
  ReceiptProductNamesNotifier.new,
);

// ------------------------------------------------------------------ products (generic list + my products)

/// Bundled generic grocery products (pelmeni, cola, parówki…), PL/EN/RU.
final genericProductsProvider = FutureProvider<List<GenericProduct>>((ref) async {
  try {
    return parseGenericProducts(
      jsonDecode(await rootBundle.loadString('assets/catalog/products.json', cache: false)) as Json,
    );
  } catch (_) {
    return const [];
  }
});

/// The user's own products: brand, variant (fat %…), package, optional link to a recipe ingredient. Synced.
class MyProductsNotifier extends Notifier<List<Json>> {
  @override
  List<Json> build() => ((ref.read(storeProvider).read('my_products')?['items'] as List?) ?? []).cast<Json>();

  Future<Json> add(Json product) async {
    final items = [...state.where((p) => p['id'] != product['id']), product];
    await ref.read(storeProvider).write('my_products', {'items': items});
    state = items;
    return product;
  }
}

final myProductsProvider = NotifierProvider<MyProductsNotifier, List<Json>>(MyProductsNotifier.new);

final productSearchProvider = FutureProvider.family<List<ProductHit>, String>((ref, q) async {
  ref.watch(settingsProvider);
  final cat = await ref.watch(catalogProvider.future);
  final generic = await ref.watch(genericProductsProvider.future);
  return searchProducts(cat, generic, ref.watch(myProductsProvider), q, _lang(ref));
});

final receiptNamesProvider = NotifierProvider<ReceiptNamesNotifier, Map<String, int>>(ReceiptNamesNotifier.new);

final myPricesProvider = NotifierProvider<MyPricesNotifier, List<Json>>(MyPricesNotifier.new);

/// Catalog used for any calculation: bundled/downloaded snapshot + the user's own paid prices.
Future<Catalog> effectiveCatalog(Ref ref) async =>
    withUserData(await ref.read(catalogProvider.future), ref.read(myPricesProvider), ref.read(customStoresProvider));

/// Same as [effectiveCatalog], reactive (rebuilds when prices or own stores change).
final userCatalogProvider = FutureProvider<Catalog>(
  (ref) async => withUserData(
    await ref.watch(catalogProvider.future),
    ref.watch(myPricesProvider),
    ref.watch(customStoresProvider),
  ),
);

/// Stores the user typed by hand; synced with Google Drive (stable ids from the name).
class CustomStoresNotifier extends Notifier<List<Json>> {
  @override
  List<Json> build() => ((ref.read(storeProvider).read('custom_stores')?['items'] as List?) ?? []).cast<Json>();

  Future<Json> add(String name, {String? osmId}) async {
    final s = customStore(name, osmId: osmId);
    final existing = state.where((c) => c['id'] == s['id']).firstOrNull;
    if (existing != null) return existing;
    final items = [...state, s];
    await ref.read(storeProvider).write('custom_stores', {'items': items});
    state = items;
    return s;
  }
}

final customStoresProvider = NotifierProvider<CustomStoresNotifier, List<Json>>(CustomStoresNotifier.new);

/// Purchase history from saved receipts (spending report). Deleted ones stay as tombstones for sync.
class PurchasesNotifier extends Notifier<List<Json>> {
  @override
  List<Json> build() => ((ref.read(storeProvider).read('purchases')?['items'] as List?) ?? []).cast<Json>();

  Future<void> _write(List<Json> items) async {
    await ref.read(storeProvider).write('purchases', {'items': items});
    state = items;
  }

  Future<void> add(Json purchase) => _write([purchase, ...state.where((p) => p['id'] != purchase['id'])]);

  Future<void> delete(String id) => _write([
    for (final p in state) p['id'] == id ? {'id': id, 'date': p['date'], 'deleted': true} : p,
  ]);
}

final purchasesProvider = NotifierProvider<PurchasesNotifier, List<Json>>(PurchasesNotifier.new);

// ------------------------------------------------------------------ Google Drive sync (optional, user-initiated)

/// Telegram Mini App launch data (null outside Telegram). Overridden in tests.
final telegramProvider = Provider<TelegramWebApp?>((ref) => telegramWebApp());

/// Our server's Telegram endpoints (null outside Telegram).
final tgServerProvider = Provider<TelegramServer?>((ref) {
  final tg = ref.watch(telegramProvider);
  return tg == null ? null : TelegramServer(ref.read(apiProvider).dio, tg.initData);
});

/// Telegram account on our server: Premium, receipts left, bot message settings, prices in Stars.
final tgMeProvider = FutureProvider<Json?>((ref) async => ref.watch(tgServerProvider)?.me());

/// Premium family (Telegram): null outside Telegram or when the user is in no family.
final tgFamilyProvider = FutureProvider<Json?>((ref) async => ref.watch(tgServerProvider)?.family());

final accountProvider = Provider<AccountApi>((ref) {
  final tg = ref.watch(telegramProvider);
  return tg != null ? TelegramAccountApi(tg) : GoogleAccount.instance;
});
final cloudStoreProvider = Provider<CloudStore>((ref) {
  final tg = ref.watch(telegramProvider);
  if (tg != null) return ServerSnapshotStore(ref.read(apiProvider).dio, tg.initData);
  return DriveAppData(() => GoogleAccount.instance.accessToken());
});

/// Whether this build can sync: Android/iOS with a Google OAuth client id, or the Telegram Mini App (our server).
final googleSyncSupportedProvider = Provider<bool>(
  (ref) => ref.watch(telegramProvider) != null || GoogleAccount.supported,
);

/// Per-device link state: {email, last_sync_at, last_error}. Not synced itself.
class SyncNotifier extends Notifier<Json> {
  bool _running = false;

  @override
  Json build() => Map<String, dynamic>.from(ref.read(storeProvider).read('google_sync') ?? {});

  bool get linked => state['email'] != null;

  Future<void> _save(Json s) async {
    await ref.read(storeProvider).write('google_sync', s);
    state = s;
  }

  /// Signs in and returns when the Drive copy was last updated (null: no copy yet), so the UI can ask
  /// whether to restore it or merge it with this phone's data.
  Future<String?> link() async {
    final email = await ref.read(accountProvider).signIn();
    await _save({'email': email});
    final remote = await ref.read(cloudStoreProvider).download();
    return remote?['updated_at'] as String?;
  }

  /// Merge with (or [restore] from) the Drive copy, then upload the merged copy. Returns the changed documents.
  Future<List<String>> sync({bool restore = false}) async {
    if (!linked || _running) return const [];
    _running = true;
    try {
      final store = ref.read(storeProvider);
      final now = ref.read(clockProvider)().toUtc();
      final cloud = ref.read(cloudStoreProvider);
      final remote = await cloud.download();
      if (remote != null && (remote['format'] as num? ?? 0) > syncFormat) {
        throw ApiException('sync_format', 'Update the app to sync with this Google Drive copy');
      }
      final res = mergeSnapshots(buildSnapshot(store, now), remote, now, restore: restore);
      final keys = (res.snapshot['keys'] as Map).cast<String, dynamic>();
      for (final e in res.changedLocally.entries) {
        final mtime = DateTime.tryParse(((keys[e.key] as Map?)?['mtime'] as String?) ?? '') ?? now;
        await store.write(e.key, e.value, modifiedAt: mtime);
      }
      await cloud.upload(res.snapshot);
      await _save({...state, 'last_sync_at': now.toIso8601String(), 'last_error': null});
      if (res.changedLocally.isNotEmpty) {
        ref
          ..invalidate(sessionProvider)
          ..invalidate(planProvider)
          ..invalidate(shoppingProvider)
          ..invalidate(pantryProvider)
          ..invalidate(favoritesProvider)
          ..invalidate(ratingsProvider)
          ..invalidate(myPricesProvider)
          ..invalidate(customStoresProvider)
          ..invalidate(purchasesProvider)
          ..invalidate(receiptNamesProvider);
      }
      return res.changedLocally.keys.toList();
    } catch (e) {
      await _save({...state, 'last_error': '$e'});
      rethrow;
    } finally {
      _running = false;
    }
  }

  /// Background sync at app start (silent; never shows a sign-in screen). In Telegram the account is always
  /// linked: the first start merges this device's data with the server copy.
  Future<void> syncQuietly() async {
    if (!linked && ref.read(telegramProvider) != null && state['off'] != true) {
      try {
        await link();
      } catch (_) {
        return;
      }
    }
    if (!linked || !ref.read(googleSyncSupportedProvider)) return;
    try {
      if (await ref.read(accountProvider).restore() == null) return;
      await sync();
    } catch (_) {
      // offline or token expired: the next start / manual sync will retry
    }
  }

  /// Something changed on this device since the last successful sync.
  bool get dirty {
    final last = DateTime.tryParse(state['last_sync_at'] as String? ?? '');
    if (last == null) return true;
    final store = ref.read(storeProvider);
    return syncedKeys.any((k) => store.modifiedAt(k)?.isAfter(last) ?? false);
  }

  /// Telegram: deletes the server copy and stops the automatic sync until the app is opened again
  /// (local data on this device stays).
  Future<void> deleteServerCopy() async {
    final cloud = ref.read(cloudStoreProvider);
    if (cloud is ServerSnapshotStore) await cloud.deleteAll();
    await _save({'off': true}); // not re-uploaded on the next start; "Sync now" turns it back on
  }

  /// Stops syncing on this phone (the Drive copy stays; the user can delete it in Google Drive settings).
  Future<void> unlink() async {
    try {
      await ref.read(accountProvider).signOut();
    } finally {
      await _save({});
    }
  }
}

final syncProvider = NotifierProvider<SyncNotifier, Json>(SyncNotifier.new);

/// Ingredient ids excluded by any household member.
Set<int> excludedIngredientIds(Catalog cat, Json profile) => {
  for (final m in (profile['members'] as List).cast<Map>())
    for (final c in (m['excluded_ingredients'] as List? ?? const []).cast<String>())
      if (cat.ingredientsByCode[c] case final ing?) ing.id,
};

/// Meals of the current plan that need an excluded product (e.g. excluded later in the settings).
final excludedMealsProvider = FutureProvider<List<int>>((ref) async {
  ref.watch(planProvider);
  ref.watch(sessionProvider);
  return ref.read(planProvider.notifier).itemsWithExcluded();
});

/// After restoring or syncing user data: every provider reads the local documents again.
void reloadUserData(WidgetRef ref) {
  ref
    ..invalidate(sessionProvider)
    ..invalidate(planProvider)
    ..invalidate(shoppingProvider)
    ..invalidate(pantryProvider)
    ..invalidate(favoritesProvider)
    ..invalidate(ratingsProvider)
    ..invalidate(myPricesProvider)
    ..invalidate(customStoresProvider)
    ..invalidate(myProductsProvider)
    ..invalidate(receiptNamesProvider)
    ..invalidate(receiptProductNamesProvider);
}
