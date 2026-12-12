import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../engine/catalog.dart';

/// All data lives on the phone as JSON documents in SharedPreferences (key `cache:lite:<doc>`), each with the time
/// it last changed (used to merge with the Google Drive copy).
class LocalStore {
  LocalStore(this._prefs);
  final SharedPreferences _prefs;

  static Future<LocalStore> open() async => LocalStore(await SharedPreferences.getInstance());

  static String newId() => const Uuid().v4().substring(0, 13);

  J? read(String doc) {
    final raw = _prefs.getString('cache:lite:$doc');
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as J;
    } catch (_) {
      return null;
    }
  }

  List<J> items(String doc) => ((read(doc)?['items'] as List?) ?? const []).cast<J>().toList();
  Future<void> writeItems(String doc, List<J> items) => write(doc, {'items': items});

  Future<void> write(String doc, J value, {DateTime? modifiedAt}) async {
    await _prefs.setString('cache:lite:$doc', jsonEncode(value));
    if (doc != 'meta') await _touch(doc, modifiedAt ?? DateTime.now().toUtc());
  }

  DateTime? modifiedAt(String doc) {
    final v = read('meta')?['mtime']?[doc] as String?;
    return v == null ? null : DateTime.tryParse(v);
  }

  Future<void> _touch(String doc, DateTime at) async {
    final m = Map<String, dynamic>.from(read('meta') ?? {});
    m['mtime'] = {...((m['mtime'] as Map?) ?? {}), doc: at.toIso8601String()};
    await _prefs.setString('cache:lite:meta', jsonEncode(m));
  }

  /// Everything the user created (backup file and Google Drive copy). Not: sync state, per-device settings.
  static const userDocs = [
    'pantry',
    'purchases',
    'events',
    'list',
    'rules',
    'my_products',
    'custom_stores',
    'receipt_names',
    'cards',
    'settings',
  ];

  String exportAll() => const JsonEncoder.withIndent('  ').convert({
    'app': 'dobry_koszyk_lite',
    'format': 1,
    for (final d in userDocs) d: read(d),
    'exported_at': DateTime.now().toIso8601String(),
  });

  /// Restores a backup file (replaces the documents it contains). Throws [FormatException] for other files.
  Future<int> importAll(String text) async {
    final data = jsonDecode(text.trim());
    if (data is! Map || data['app'] != 'dobry_koszyk_lite') throw const FormatException('not a backup');
    var n = 0;
    for (final d in userDocs) {
      if (data[d] is Map) {
        await write(d, Map<String, dynamic>.from(data[d] as Map));
        n++;
      }
    }
    return n;
  }

  // ---------------------------------------------------------------------------- data from the full app

  J? _legacy(String doc) {
    final raw = _prefs.getString('cache:local:$doc');
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as J;
    } catch (_) {
      return null;
    }
  }

  /// First start after installing over the full Dobry Koszyk app (same app id): take over the pantry, the prices
  /// paid, own products, own stores and remembered receipt names. Runs once; the old data is left untouched.
  Future<bool> migrateFromFullApp(List<J> generic) async {
    if (_prefs.getBool('lite:migrated') == true) return false;
    await _prefs.setBool('lite:migrated', true);
    if (read('pantry') != null || read('purchases') != null) return false;
    var any = false;
    final categories = {for (final g in generic) 'g:${g['code']}': g['category'] as String};

    final myProducts = [
      for (final p in ((_legacy('my_products')?['items'] as List?) ?? const []).cast<Map>())
        {...p.cast<String, dynamic>(), 'barcodes': const <String>[]}..remove('ingredient_id'),
    ];
    for (final p in myProducts) {
      categories['u:${p['id']}'] = (p['category'] as String?) ?? 'other';
    }
    if (myProducts.isNotEmpty) {
      await writeItems('my_products', myProducts);
      any = true;
    }

    final stores = [
      for (final s in ((_legacy('custom_stores')?['items'] as List?) ?? const []).cast<Map>())
        {'code': s['code'], 'name': s['name']},
    ];
    if (stores.isNotEmpty) {
      await writeItems('custom_stores', stores);
      any = true;
    }

    final names = ((_legacy('receipt_names')?['products'] as Map?) ?? const {}).cast<String, dynamic>();
    if (names.isNotEmpty) {
      await write('receipt_names', {'map': names});
      any = true;
    }

    // Prices paid → purchases grouped by store and day.
    final groups = <String, J>{};
    for (final o in ((_legacy('my_prices')?['items'] as List?) ?? const []).cast<Map>()) {
      final store = o['store_code'] as String?;
      final day = ((o['observed_at'] as String?) ?? '').split('T').first;
      if (store == null || day.length != 10) continue;
      final ref = (o['product_ref'] as String?);
      final usable = ref != null && (ref.startsWith('g:') || ref.startsWith('u:')) ? ref : null;
      final count = (o['package_count'] as num?)?.toInt() ?? 1;
      final total = (o['total_grosze'] as num?)?.toInt() ?? ((o['price'] as num? ?? 0) * count).toInt();
      if (total <= 0) continue;
      final g = groups.putIfAbsent(
        '$store|$day',
        () => {'id': newId(), 'store': store, 'date': day, 'source': 'import', 'lines': <J>[]},
      );
      (g['lines'] as List).add({
        'ref': usable,
        'name': (o['product_title'] ?? o['product_name'] ?? '?') as String,
        'category': usable == null ? 'other' : (categories[usable] ?? 'other'),
        'qty_milli': count * 1000,
        'per': 'pcs',
        'paid_grosze': total,
        'discounted': o['discounted'] == true,
      });
    }
    if (groups.isNotEmpty) {
      await writeItems('purchases', [
        for (final g in groups.values)
          {
            ...g,
            'total_grosze': (g['lines'] as List).cast<Map>().fold<int>(0, (a, l) => a + (l['paid_grosze'] as int)),
          },
      ]);
      any = true;
    }

    final pantry = [
      for (final i in ((_legacy('pantry')?['items'] as List?) ?? const []).cast<Map>())
        if ((i['quantity'] as num? ?? 1) > 0)
          {
            'id': newId(),
            'ref': null,
            'name': i['name'] ?? '?',
            'category': i['category'] ?? 'other',
            ...switch (i['unit']) {
              'g' => {'qty_milli': (i['quantity'] as num? ?? 1000).round(), 'per': 'kg'},
              'ml' => {'qty_milli': (i['quantity'] as num? ?? 1000).round(), 'per': 'l'},
              _ => {'qty_milli': (((i['quantity'] as num?) ?? 1) * 1000).round(), 'per': 'pcs'},
            },
            'location': i['storage'] ?? 'cupboard',
            'expires_on': i['expires_on'],
            'added_on': ((i['created_at'] as String?) ?? DateTime.now().toIso8601String()).split('T').first,
          },
    ];
    if (pantry.isNotEmpty) {
      await writeItems('pantry', pantry);
      any = true;
    }
    return any;
  }
}
