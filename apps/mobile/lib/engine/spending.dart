/// Purchase history from saved receipts and the spending report (months, shops, products). Pure Dart.
///
/// A purchase is stored in the `purchases` document: {id, date: YYYY-MM-DD, store_code?, store_name?,
/// total_grosze, lines: [{name, paid_grosze}], deleted?}. Money is integer grosze.
library;

import 'receipt.dart';

/// What the user paid for a receipt: its printed total when it matches the lines, otherwise the sum of the lines.
Map<String, dynamic> purchaseFromReceipt(
  ParsedReceipt r, {
  required String id,
  required DateTime date,
  String? storeCode,
  String? storeName,
}) {
  final lines = [
    for (final l in r.lines)
      if (l.paidGrosze > 0) {'name': l.name, 'paid_grosze': l.paidGrosze},
  ];
  final sum = lines.fold<int>(0, (a, l) => a + (l['paid_grosze'] as int));
  return {
    'id': id,
    'date': _isoDate(date),
    'store_code': ?storeCode,
    if (storeName != null && storeName.trim().isNotEmpty) 'store_name': storeName.trim(),
    'total_grosze': r.totalMatches && r.totalGrosze != null ? r.totalGrosze! : sum,
    'lines': lines,
  };
}

String _isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Merge rule for sync: union by id; a deletion on either device wins.
Map<String, dynamic> mergePurchases(Map a, Map b) {
  final byId = <Object?, Map>{};
  for (final p in [...(a['items'] as List? ?? []), ...(b['items'] as List? ?? [])].cast<Map>()) {
    final old = byId[p['id']];
    if (old == null || (p['deleted'] == true && old['deleted'] != true)) byId[p['id']] = p;
  }
  final items = byId.values.toList()..sort((x, y) => '${y['date']}'.compareTo('${x['date']}'));
  return {'items': items};
}

class Share {
  const Share(this.key, this.label, this.grosze, this.count);
  final String key;
  final String label;
  final int grosze;
  final int count; // receipts (shops) or times bought (products)
}

class MonthSpending {
  const MonthSpending({
    required this.month,
    required this.totalGrosze,
    required this.receipts,
    required this.stores,
    required this.products,
    required this.purchases,
  });
  final String month; // YYYY-MM
  final int totalGrosze;
  final int receipts;
  final List<Share> stores; // most money first
  final List<Share> products; // most money first
  final List<Map<String, dynamic>> purchases; // newest first
}

/// Months with purchases, newest first. [storeLabel] names a store code (catalog name); otherwise the typed name.
List<MonthSpending> spendingByMonth(List<Map<String, dynamic>> purchases, {String Function(String code)? storeLabel}) {
  final months = <String, List<Map<String, dynamic>>>{};
  for (final p in purchases) {
    if (p['deleted'] == true) continue;
    final date = (p['date'] as String?) ?? '';
    if (date.length < 7) continue;
    months.putIfAbsent(date.substring(0, 7), () => []).add(p);
  }
  final out = <MonthSpending>[];
  for (final e in months.entries) {
    final stores = <String, (String, int, int)>{};
    final products = <String, (String, int, int)>{};
    var total = 0;
    for (final p in e.value) {
      final paid = (p['total_grosze'] as num?)?.toInt() ?? 0;
      total += paid;
      final code = p['store_code'] as String?;
      final name = (p['store_name'] as String?) ?? (code == null ? '?' : (storeLabel?.call(code) ?? code));
      final key = code ?? 'n:${name.toLowerCase()}';
      final s = stores[key];
      stores[key] = (name, (s?.$2 ?? 0) + paid, (s?.$3 ?? 0) + 1);
      for (final l in (p['lines'] as List? ?? []).cast<Map>()) {
        final n = '${l['name']}'.trim();
        final k = n.toLowerCase();
        final x = products[k];
        products[k] = (x?.$1 ?? n, (x?.$2 ?? 0) + ((l['paid_grosze'] as num?)?.toInt() ?? 0), (x?.$3 ?? 0) + 1);
      }
    }
    List<Share> sorted(Map<String, (String, int, int)> m) =>
        [for (final x in m.entries) Share(x.key, x.value.$1, x.value.$2, x.value.$3)]
          ..sort((a, b) => b.grosze.compareTo(a.grosze));
    out.add(
      MonthSpending(
        month: e.key,
        totalGrosze: total,
        receipts: e.value.length,
        stores: sorted(stores),
        products: sorted(products),
        purchases: [...e.value]..sort((a, b) => '${b['date']}'.compareTo('${a['date']}')),
      ),
    );
  }
  out.sort((a, b) => b.month.compareTo(a.month));
  return out;
}
