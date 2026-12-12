/// Google Drive sync rules (pure Dart, unit-tested).
///
/// * Collections where each entry stands alone — purchases, events, loyalty cards, own products, own stores — are
///   united by id; deletions travel as tombstones (`deleted` ids), so a deleted receipt does not come back.
/// * Maps (remembered receipt names, minimum stock rules) are united; the side changed last wins on conflicts.
/// * Pantry, shopping list and settings: the side changed last wins.
library;

import '../engine/catalog.dart' show J;
import 'store.dart';

const syncFormat = 1;
const _unionById = {'purchases', 'events', 'cards', 'my_products'};
const _unionByCode = {'custom_stores'};
const _maps = {'receipt_names', 'rules'};

J buildSnapshot(LocalStore store, DateTime now) => {
  'format': syncFormat,
  'updated_at': now.toUtc().toIso8601String(),
  'keys': {
    for (final d in LocalStore.userDocs)
      if (store.read(d) case final data?) d: {'mtime': store.modifiedAt(d)?.toIso8601String(), 'data': data},
  },
};

class MergeResult {
  MergeResult(this.snapshot, this.changedLocally);
  final J snapshot;
  final Map<String, J> changedLocally;
}

DateTime _t(Map? e) => DateTime.tryParse((e?['mtime'] as String?) ?? '') ?? DateTime.utc(1970);

MergeResult mergeSnapshots(J local, J? remote, DateTime now, {bool restore = false}) {
  final l = ((local['keys'] as Map?) ?? {}).cast<String, dynamic>();
  final r = ((remote?['keys'] as Map?) ?? {}).cast<String, dynamic>();
  final out = <String, dynamic>{};
  final changed = <String, J>{};
  for (final k in {...l.keys, ...r.keys}) {
    final le = (l[k] as Map?)?.cast<String, dynamic>();
    final re = (r[k] as Map?)?.cast<String, dynamic>();
    Map<String, dynamic>? entry;
    if (restore) {
      entry = re ?? le;
    } else if (le == null || re == null) {
      entry = le ?? re;
    } else {
      final localNewer = _t(le).isAfter(_t(re));
      final newer = localNewer ? le : re;
      final a = (le['data'] as Map).cast<String, dynamic>(), b = (re['data'] as Map).cast<String, dynamic>();
      final data = _unionById.contains(k)
          ? _union(a, b, 'id')
          : _unionByCode.contains(k)
          ? _union(a, b, 'code')
          : _maps.contains(k)
          ? {
              'map': localNewer
                  ? {...?(b['map'] as Map?), ...?(a['map'] as Map?)}
                  : {...?(a['map'] as Map?), ...?(b['map'] as Map?)},
            }
          : (newer['data'] as Map).cast<String, dynamic>();
      entry = {'mtime': newer['mtime'], 'data': data};
    }
    if (entry == null) continue;
    out[k] = entry;
    if (!_same(entry['data'], le?['data'])) changed[k] = (entry['data'] as Map).cast<String, dynamic>();
  }
  return MergeResult({'format': syncFormat, 'updated_at': now.toUtc().toIso8601String(), 'keys': out}, changed);
}

J _union(J a, J b, String key) {
  final deleted = {...(a['deleted'] as List? ?? const []), ...(b['deleted'] as List? ?? const [])};
  final byKey = <Object?, Map>{};
  for (final x in [...(a['items'] as List? ?? const []), ...(b['items'] as List? ?? const [])].cast<Map>()) {
    if (!deleted.contains(x[key])) byKey.putIfAbsent(x[key], () => x);
  }
  return {'items': byKey.values.toList(), if (deleted.isNotEmpty) 'deleted': deleted.toList()};
}

bool _same(Object? a, Object? b) {
  if (a is Map && b is Map) return a.length == b.length && a.keys.every((k) => b.containsKey(k) && _same(a[k], b[k]));
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_same(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}
