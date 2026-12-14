/// Google Drive sync: snapshot of the local documents + merge rules. Pure Dart (no network), unit-tested.
///
/// Rules per document:
/// * `my_prices`: union of both devices (duplicates collapsed), minus prices older than a "clear" on either side;
///   ids are renumbered (they are only device-local).
/// * `receipt_names`: union; on conflict the more recently changed side wins.
/// * `counters`: maximum of each counter (ids created after a restore never collide).
/// * `custom_stores`: union (ids are derived from the store name, so the same store has the same id everywhere).
/// * `purchases`: union by id; a deletion on either side wins.
/// * everything else (profile, plan, shopping list, pantry, favourites, ratings, history): the side changed last wins.
/// Per-device documents (sharing consent + install id, outbox, sync state, caches) are never synced.
library;

import '../engine/spending.dart';
import 'local_store.dart';

const syncFormat = 1;
const syncedKeys = [
  'profile',
  'plan',
  'shopping',
  'pantry',
  'favorites',
  'ratings',
  'plan_history',
  'my_prices',
  'receipt_names',
  'custom_stores',
  'my_products',
  'counters',
  'purchases',
];

/// {format, updated_at, keys: {key: {mtime, data}}}
Json buildSnapshot(LocalStore store, DateTime now) => {
  'format': syncFormat,
  'updated_at': now.toUtc().toIso8601String(),
  'keys': {
    for (final k in syncedKeys)
      if (store.read(k) case final data?) k: {'mtime': store.modifiedAt(k)?.toIso8601String(), 'data': data},
  },
};

class MergeResult {
  MergeResult(this.snapshot, this.changedLocally);
  final Json snapshot; // to upload
  final Map<String, Json> changedLocally; // documents to write on this device
}

DateTime _t(Json? e) => DateTime.tryParse((e?['mtime'] as String?) ?? '') ?? DateTime.utc(1970);

/// [restore]: take the Drive copy as is (first link on a new phone) instead of merging.
MergeResult mergeSnapshots(Json local, Json? remote, DateTime now, {bool restore = false}) {
  final l = ((local['keys'] as Map?) ?? {}).cast<String, dynamic>();
  final r = ((remote?['keys'] as Map?) ?? {}).cast<String, dynamic>();
  final out = <String, dynamic>{};
  final changed = <String, Json>{};
  for (final k in {...l.keys, ...r.keys}) {
    final le = (l[k] as Map?)?.cast<String, dynamic>();
    final re = (r[k] as Map?)?.cast<String, dynamic>();
    Json? entry;
    if (restore) {
      entry = re ?? le;
    } else if (le == null || re == null) {
      entry = le ?? re;
    } else {
      final newer = _t(le).isAfter(_t(re)) ? le : re;
      final data = switch (k) {
        'my_prices' => _mergeMyPrices(le['data'] as Map, re['data'] as Map),
        'receipt_names' => _mergeMaps(le['data'] as Map, re['data'] as Map, localWins: identical(newer, le)),
        'counters' => _maxCounters(le['data'] as Map, re['data'] as Map),
        'custom_stores' || 'my_products' => _unionById(le['data'] as Map, re['data'] as Map),
        'purchases' => mergePurchases(le['data'] as Map, re['data'] as Map),
        _ => newer['data'] as Json,
      };
      entry = {'mtime': newer['mtime'], 'data': data};
    }
    if (entry == null) continue;
    out[k] = entry;
    if (!_sameJson(entry['data'], le?['data'])) changed[k] = (entry['data'] as Map).cast<String, dynamic>();
  }
  // Ids of my prices are renumbered 1..n: the id counter must never hand out one of them again.
  final prices = ((out['my_prices'] as Map?)?['data']?['items'] as List?)?.length ?? 0;
  final counters = Map<String, dynamic>.from(((out['counters'] as Map?)?['data'] as Map?) ?? {});
  if (((counters['my_price'] as num?) ?? 0) < prices) {
    counters['my_price'] = prices;
    out['counters'] = {'mtime': now.toUtc().toIso8601String(), 'data': counters};
    changed['counters'] = counters;
  }
  return MergeResult({'format': syncFormat, 'updated_at': now.toUtc().toIso8601String(), 'keys': out}, changed);
}

Json _mergeMyPrices(Map a, Map b) {
  DateTime cleared(Map m) => DateTime.tryParse((m['cleared_at'] as String?) ?? '') ?? DateTime.utc(1970);
  final clearedAt = cleared(a).isAfter(cleared(b)) ? cleared(a) : cleared(b);
  final seen = <String>{};
  final items = <Json>[];
  for (final p in [...(a['items'] as List? ?? []), ...(b['items'] as List? ?? [])].cast<Map>()) {
    final key = [
      p['ingredient_id'],
      p['store_id'],
      p['store_name'],
      p['observed_at'],
      p['price'],
      p['package_milli'],
    ].join('|');
    final at = DateTime.tryParse((p['observed_at'] as String?) ?? '');
    if (at != null && !at.isAfter(clearedAt)) continue;
    if (seen.add(key)) items.add(Map<String, dynamic>.from(p));
  }
  items.sort((x, y) => (x['observed_at'] as String).compareTo(y['observed_at'] as String));
  for (var i = 0; i < items.length; i++) {
    items[i]['id'] = i + 1;
  }
  return {'items': items, if (clearedAt.year > 1970) 'cleared_at': clearedAt.toIso8601String()};
}

Json _mergeMaps(Map a, Map b, {required bool localWins}) {
  Map union(String k) {
    final am = (a[k] as Map? ?? {}), bm = (b[k] as Map? ?? {});
    return localWins ? {...bm, ...am} : {...am, ...bm};
  }

  final products = union('products');
  return {'map': union('map'), if (products.isNotEmpty) 'products': products};
}

Json _unionById(Map a, Map b) {
  final byId = <Object?, Map>{};
  for (final s in [...(a['items'] as List? ?? []), ...(b['items'] as List? ?? [])].cast<Map>()) {
    byId.putIfAbsent(s['id'], () => s);
  }
  return {'items': byId.values.toList()};
}

Json _maxCounters(Map a, Map b) => {
  for (final k in {...a.keys, ...b.keys})
    k as String: [(a[k] as num?) ?? 0, (b[k] as num?) ?? 0].reduce((x, y) => x > y ? x : y),
};

bool _sameJson(Object? a, Object? b) {
  if (a is Map && b is Map) {
    return a.length == b.length && a.keys.every((k) => b.containsKey(k) && _sameJson(a[k], b[k]));
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_sameJson(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}
