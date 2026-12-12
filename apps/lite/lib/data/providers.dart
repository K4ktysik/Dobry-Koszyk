/// State of the app: local documents (riverpod notifiers) + the actions that touch several of them.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../core/google_drive.dart';
import '../core/notifications.dart';
import '../engine/catalog.dart';
import '../engine/ledger.dart';
import '../engine/receipt.dart';
import 'store.dart';
import 'sync.dart';

final storeProvider = Provider<LocalStore>((ref) => throw UnimplementedError('override in main'));
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// A list document ({items: [...], deleted: [...]}) on the phone.
class ItemsNotifier extends Notifier<List<J>> {
  ItemsNotifier(this.doc, {this.key = 'id'});
  final String doc;
  final String key;

  LocalStore get _store => ref.read(storeProvider);

  @override
  List<J> build() => _store.items(doc);

  Future<void> save(List<J> items, {Iterable<Object?> deleted = const []}) async {
    final old = _store.read(doc) ?? {};
    final tomb = {...(old['deleted'] as List? ?? const []), ...deleted};
    await _store.write(doc, {'items': items, if (tomb.isNotEmpty) 'deleted': tomb.toList()});
    state = items;
  }

  Future<J> add(J item) async {
    await save([...state, item]);
    return item;
  }

  Future<void> addAll(List<J> items) => save([...state, ...items]);

  Future<void> update(Object? id, J Function(J) change) =>
      save([for (final i in state) i[key] == id ? change(Map<String, dynamic>.from(i)) : i]);

  Future<void> remove(Object? id) => save(
    [
      for (final i in state)
        if (i[key] != id) i,
    ],
    deleted: [id],
  );

  Future<void> removeWhere(bool Function(J) test) {
    final gone = [
      for (final i in state)
        if (test(i)) i[key],
    ];
    return save([
      for (final i in state)
        if (!test(i)) i,
    ], deleted: gone);
  }
}

/// A map document ({map: {...}}).
class MapNotifier extends Notifier<Map<String, dynamic>> {
  MapNotifier(this.doc);
  final String doc;
  @override
  Map<String, dynamic> build() => ((ref.read(storeProvider).read(doc)?['map'] as Map?) ?? {}).cast<String, dynamic>();

  Future<void> put(String k, Object? v) async {
    final m = {...state};
    v == null ? m.remove(k) : m[k] = v;
    await ref.read(storeProvider).write(doc, {'map': m});
    state = m;
  }
}

/// A plain document (settings).
class DocNotifier extends Notifier<J> {
  DocNotifier(this.doc);
  final String doc;
  @override
  J build() => Map<String, dynamic>.from(ref.read(storeProvider).read(doc) ?? {});

  Future<void> patch(J values) async {
    final d = {...state, ...values};
    await ref.read(storeProvider).write(doc, d);
    state = d;
  }
}

final pantryProvider = NotifierProvider<ItemsNotifier, List<J>>(() => ItemsNotifier('pantry'));
final purchasesProvider = NotifierProvider<ItemsNotifier, List<J>>(() => ItemsNotifier('purchases'));
final eventsProvider = NotifierProvider<ItemsNotifier, List<J>>(() => ItemsNotifier('events'));
final listProvider = NotifierProvider<ItemsNotifier, List<J>>(() => ItemsNotifier('list'));
final cardsProvider = NotifierProvider<ItemsNotifier, List<J>>(() => ItemsNotifier('cards'));
final myProductsProvider = NotifierProvider<ItemsNotifier, List<J>>(() => ItemsNotifier('my_products'));
final customStoresProvider = NotifierProvider<ItemsNotifier, List<J>>(
  () => ItemsNotifier('custom_stores', key: 'code'),
);
final rulesProvider = NotifierProvider<MapNotifier, Map<String, dynamic>>(() => MapNotifier('rules'));
final receiptNamesProvider = NotifierProvider<MapNotifier, Map<String, dynamic>>(() => MapNotifier('receipt_names'));
final settingsProvider = NotifierProvider<DocNotifier, J>(() => DocNotifier('settings'));

/// Language: chosen in settings, else the device language if supported, else Polish.
final langProvider = Provider<String?>((ref) => ref.watch(settingsProvider)['lang'] as String?);

final genericProductsProvider = FutureProvider<List<J>>((ref) async {
  final doc = jsonDecode(await rootBundle.loadString('assets/catalog/products.json', cache: false)) as J;
  return (doc['items'] as List).cast<J>();
});

/// UI language actually in use (set by the app once the locale is resolved).
class UiLang extends Notifier<String> {
  @override
  String build() => 'pl';
  void set(String lang) {
    if (state != lang) state = lang;
  }
}

final uiLangProvider = NotifierProvider<UiLang, String>(UiLang.new);

final catalogProvider = Provider<Catalog?>((ref) {
  final generic = ref.watch(genericProductsProvider).value;
  if (generic == null) return null;
  return Catalog(generic, ref.watch(myProductsProvider), ref.watch(uiLangProvider));
});

final storesProvider = Provider<Map<String, Store>>((ref) => storesByCode(ref.watch(customStoresProvider)));

final pricesProvider = Provider<Map<String, Map<String, StorePrice>>>((ref) => allPrices(ref.watch(purchasesProvider)));

// ------------------------------------------------------------------------------------------ actions

/// One line of a purchase being saved (from a receipt or from the shopping list).
class PurchaseLine {
  PurchaseLine({
    required this.name,
    required this.qtyMilli,
    required this.per,
    required this.paidGrosze,
    this.product,
    this.receiptName,
    this.discounted = false,
    this.toPantry = false,
    this.expiresOn,
    this.location,
  });
  final String name;
  final Product? product;
  final String? receiptName;
  final int qtyMilli;
  final String per; // pcs | kg
  final int paidGrosze; // 0 = price not known (still added to the pantry)
  final bool discounted;
  final bool toPantry;
  final String? expiresOn;
  final String? location;
}

class Actions {
  Actions(this.ref);
  final Ref ref;

  DateTime get _now => ref.read(clockProvider)();

  Future<String> storeCodeFor({String? code, String? name}) async {
    if (code != null) return code;
    final s = customStore(name!);
    if (!ref.read(customStoresProvider).any((c) => c['code'] == s['code'])) {
      await ref.read(customStoresProvider.notifier).add(s);
    }
    return s['code'] as String;
  }

  /// Saves a purchase (lines with a price) and adds the chosen lines to the pantry. Remembers receipt names.
  Future<J?> savePurchase({
    String? storeCode,
    String? storeName,
    required DateTime date,
    required List<PurchaseLine> lines,
    String source = 'receipt',
  }) async {
    final store = await storeCodeFor(code: storeCode, name: storeName);
    final priced = lines.where((l) => l.paidGrosze > 0).toList();
    J? purchase;
    if (priced.isNotEmpty) {
      purchase = {
        'id': LocalStore.newId(),
        'store': store,
        'date': isoDay(date),
        'source': source,
        'total_grosze': priced.fold<int>(0, (a, l) => a + l.paidGrosze),
        'lines': [
          for (final l in priced)
            {
              'ref': l.product?.ref,
              'name': l.product?.title ?? l.name,
              'receipt_name': l.receiptName,
              'category': l.product?.category ?? 'other',
              'qty_milli': l.qtyMilli,
              'per': l.per,
              'paid_grosze': l.paidGrosze,
              'discounted': l.discounted,
            },
        ],
      };
      await ref.read(purchasesProvider.notifier).add(purchase);
    }
    for (final l in lines) {
      if (l.receiptName != null && l.product != null) {
        final k = receiptKey(l.receiptName!);
        if (k.isNotEmpty) await ref.read(receiptNamesProvider.notifier).put(k, l.product!.ref);
      }
    }
    final toPantry = [
      for (final l in lines.where((l) => l.toPantry))
        {
          'id': LocalStore.newId(),
          'ref': l.product?.ref,
          'name': l.product?.title ?? l.name,
          'category': l.product?.category ?? 'other',
          'qty_milli': l.qtyMilli,
          'per': l.per,
          'location': l.location ?? locationFor(l.product),
          'expires_on': l.expiresOn,
          'added_on': isoDay(date),
        },
    ];
    if (toPantry.isNotEmpty) await ref.read(pantryProvider.notifier).addAll(toPantry);
    await ref.read(settingsProvider.notifier).patch({'last_store': store});
    await afterPantryChange();
    return purchase;
  }

  Future<void> addToPantry({
    Product? product,
    required String name,
    required int qtyMilli,
    required String per,
    String? location,
    String? expiresOn,
  }) async {
    await ref.read(pantryProvider.notifier).add({
      'id': LocalStore.newId(),
      'ref': product?.ref,
      'name': product?.title ?? name,
      'category': product?.category ?? 'other',
      'qty_milli': qtyMilli,
      'per': per,
      'location': location ?? locationFor(product),
      'expires_on': expiresOn,
      'added_on': isoDay(_now),
    });
    await afterPantryChange();
  }

  /// Used up or thrown away (all or part). Thrown-away food is valued at the last price you paid.
  Future<void> consume(String id, int qtyMilli, {required bool discarded}) async {
    final item = ref.read(pantryProvider).firstWhere((i) => i['id'] == id);
    final left = (item['qty_milli'] as int) - qtyMilli;
    await ref.read(eventsProvider.notifier).add({
      'id': LocalStore.newId(),
      'kind': discarded ? 'discarded' : 'used',
      'ref': item['ref'],
      'name': item['name'],
      'qty_milli': qtyMilli,
      'per': item['per'],
      'value_grosze': discarded ? valueOf(item['ref'] as String?, qtyMilli, ref.read(pricesProvider)) : null,
      'date': isoDay(_now),
    });
    if (left <= 0) {
      await ref.read(pantryProvider.notifier).remove(id);
    } else {
      await ref.read(pantryProvider.notifier).update(id, (i) => i..['qty_milli'] = left);
    }
    await afterPantryChange();
  }

  /// Puts products that fell below their minimum on the shopping list (once), reschedules expiry reminders.
  Future<int> afterPantryChange() async {
    final needs = stockNeeds(ref.read(pantryProvider), ref.read(rulesProvider));
    final list = ref.read(listProvider);
    final open = {
      for (final i in list)
        if (i['checked'] != true && i['ref'] != null) i['ref'],
    };
    final add = [
      for (final n in needs)
        if (!open.contains(n.ref))
          {
            'id': LocalStore.newId(),
            'ref': n.ref,
            'name': n.name,
            'qty_milli': n.missing,
            'per': n.per,
            'checked': false,
            'auto': true,
          },
    ];
    if (add.isNotEmpty) await ref.read(listProvider.notifier).addAll(add);
    await rescheduleExpiryReminders(ref.read(pantryProvider), ref.read(settingsProvider), _now);
    return add.length;
  }

  /// Finish shopping: checked items become a purchase (those with a price typed) and go to the pantry.
  Future<void> finishShopping({required String storeCode, required Map<String, int> paid}) async {
    final cat = ref.read(catalogProvider);
    final checked = ref.read(listProvider).where((i) => i['checked'] == true).toList();
    if (checked.isEmpty) return;
    await savePurchase(
      storeCode: storeCode,
      date: _now,
      source: 'list',
      lines: [
        for (final i in checked)
          PurchaseLine(
            name: i['name'] as String,
            product: i['ref'] == null ? null : cat?.byRef[i['ref']],
            qtyMilli: i['qty_milli'] as int? ?? 1000,
            per: (i['per'] as String?) ?? 'pcs',
            paidGrosze: paid[i['id']] ?? 0,
            toPantry: true,
            expiresOn: expiryFor(cat?.byRef[i['ref']], _now),
          ),
      ],
    );
    await ref.read(listProvider.notifier).removeWhere((i) => i['checked'] == true);
  }

  Future<void> setRule(Product p, int? minMilli, String per) => ref
      .read(rulesProvider.notifier)
      .put(p.ref, minMilli == null ? null : {'min_milli': minMilli, 'name': p.title, 'per': per})
      .then((_) => afterPantryChange());
}

final actionsProvider = Provider<Actions>((ref) => Actions(ref));

// ------------------------------------------------------------------------------------------ Google Drive

final accountProvider = Provider<AccountApi>((ref) => GoogleAccount.instance);
final cloudStoreProvider = Provider<CloudStore>((ref) => DriveAppData(() => GoogleAccount.instance.accessToken()));
final googleSyncSupportedProvider = Provider<bool>((ref) => GoogleAccount.supported);

/// Per-device link state {email, last_sync_at, last_error} (not synced).
class SyncNotifier extends Notifier<J> {
  bool _running = false;
  @override
  J build() => Map<String, dynamic>.from(ref.read(storeProvider).read('google_sync') ?? {});
  bool get linked => state['email'] != null;

  Future<void> _save(J s) async {
    await ref.read(storeProvider).write('google_sync', s);
    state = s;
  }

  Future<String?> link() async {
    final email = await ref.read(accountProvider).signIn();
    await _save({'email': email});
    final remote = await ref.read(cloudStoreProvider).download();
    return remote?['updated_at'] as String?;
  }

  Future<List<String>> sync({bool restore = false}) async {
    if (!linked || _running) return const [];
    _running = true;
    try {
      final store = ref.read(storeProvider);
      final now = ref.read(clockProvider)().toUtc();
      final cloud = ref.read(cloudStoreProvider);
      final remote = await cloud.download();
      final res = mergeSnapshots(buildSnapshot(store, now), remote, now, restore: restore);
      final keys = (res.snapshot['keys'] as Map).cast<String, dynamic>();
      for (final e in res.changedLocally.entries) {
        final mtime = DateTime.tryParse(((keys[e.key] as Map?)?['mtime'] as String?) ?? '') ?? now;
        await store.write(e.key, e.value, modifiedAt: mtime);
      }
      await cloud.upload(res.snapshot);
      await _save({...state, 'last_sync_at': now.toIso8601String(), 'last_error': null});
      if (res.changedLocally.isNotEmpty) invalidateAll(ref.invalidate);
      return res.changedLocally.keys.toList();
    } catch (e) {
      await _save({...state, 'last_error': '$e'});
      rethrow;
    } finally {
      _running = false;
    }
  }

  Future<void> syncQuietly() async {
    if (!linked || !ref.read(googleSyncSupportedProvider)) return;
    try {
      if (await ref.read(accountProvider).restore() == null) return;
      await sync();
    } catch (_) {}
  }

  Future<void> unlink() async {
    try {
      await ref.read(accountProvider).signOut();
    } finally {
      await _save({});
    }
  }
}

final syncProvider = NotifierProvider<SyncNotifier, J>(SyncNotifier.new);

/// After restoring a backup or a sync: every document is read again.
void invalidateAll(void Function(ProviderOrFamily) invalidate) {
  for (final p in <ProviderOrFamily>[
    pantryProvider,
    purchasesProvider,
    eventsProvider,
    listProvider,
    cardsProvider,
    myProductsProvider,
    customStoresProvider,
    rulesProvider,
    receiptNamesProvider,
    settingsProvider,
  ]) {
    invalidate(p);
  }
}
