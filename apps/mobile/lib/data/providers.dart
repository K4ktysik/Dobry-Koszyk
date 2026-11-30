/// Offline-first data layer. Everything the user enters and every plan lives on the device;
/// the server is optional and only used for (1) downloading fresh approximate prices and
/// (2) an optional exact online optimisation that the device double-checks and may ignore.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../core/api.dart';
import '../core/storage.dart';
import '../engine/catalog.dart';
import '../engine/nutrition.dart';
import '../engine/plan_service.dart';
import '../engine/planner.dart';
import '../engine/receipt.dart';
import 'local_services.dart';
import 'local_store.dart';

export 'local_store.dart' show Json;

/// Overridden in main() after SharedPreferences is opened.
final cacheProvider = Provider<LocalCache>((ref) => throw UnimplementedError('cacheProvider not overridden'));
final storeProvider = Provider<LocalStore>((ref) => LocalStore(ref.read(cacheProvider)));

/// Optional online server (price updates, exact online planning). Address editable in the app.
final apiProvider = Provider<ApiClient>((ref) {
  final saved = ref.read(cacheProvider).getString('settings:api_url');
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
  (ref) async => storesJson(await ref.watch(catalogProvider.future)),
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
        'profile': profile,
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
  final cat = withMyPrices(await ref.watch(catalogProvider.future), ref.watch(myPricesProvider));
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

  Future<void> _save(List<Json> items) async {
    await ref.read(storeProvider).write('my_prices', {'items': items});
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
  Future<int> addFromReceipt(
    List<ReceiptPriceInput> items, {
    required String storeCode,
    required DateTime observedAt,
  }) async {
    final cat = await ref.read(catalogProvider.future);
    final store = cat.storesByCode[storeCode];
    if (store == null) throw ApiException('invalid_price', 'Unknown store');
    final local = ref.read(storeProvider);
    final added = <Json>[];
    final learned = Map<String, int>.from(ref.read(receiptNamesProvider));
    for (final it in items) {
      final ing = cat.ingredients[it.ingredientId];
      if (ing == null || it.priceGrosze <= 0 || it.packageMilli <= 0 || it.packageCount <= 0) continue;
      added.add({
        'id': local.nextId('my_price'),
        'ingredient_id': ing.id,
        'store_id': store.id,
        'store_code': storeCode,
        'product_name': it.receiptName,
        'unit': ing.unit,
        'package_milli': it.packageMilli,
        'price': it.priceGrosze,
        'package_count': it.packageCount,
        'total_grosze': it.priceGrosze * it.packageCount,
        'discounted': it.discounted,
        'observed_at': observedAt.toIso8601String(),
        'source': 'receipt',
      });
      final key = receiptKey(it.receiptName);
      if (key.isNotEmpty) learned[key] = ing.id;
    }
    if (added.isEmpty) return 0;
    await _save([...state, ...added]);
    await ref.read(receiptNamesProvider.notifier).replace(learned);
    ref.invalidate(recipeProvider);
    return added.length;
  }

  Future<void> clear() => _save([]);
}

/// One reviewed receipt line to be stored as the user's own price.
class ReceiptPriceInput {
  const ReceiptPriceInput({
    required this.receiptName,
    required this.ingredientId,
    required this.packageMilli,
    required this.packageCount,
    required this.priceGrosze,
    required this.discounted,
  });
  final String receiptName;
  final int ingredientId;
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
    await ref.read(storeProvider).write('receipt_names', {'map': map});
    state = map;
  }
}

final receiptNamesProvider = NotifierProvider<ReceiptNamesNotifier, Map<String, int>>(ReceiptNamesNotifier.new);

final myPricesProvider = NotifierProvider<MyPricesNotifier, List<Json>>(MyPricesNotifier.new);

/// Catalog used for any calculation: bundled/downloaded snapshot + the user's own paid prices.
Future<Catalog> effectiveCatalog(Ref ref) async =>
    withMyPrices(await ref.read(catalogProvider.future), ref.read(myPricesProvider));
