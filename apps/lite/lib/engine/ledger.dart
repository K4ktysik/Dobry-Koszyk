/// Purchases, prices you paid, pantry, shopping list and spending — pure functions over local documents.
///
/// No estimates from outside: every price shown comes from a receipt or a price the user typed. A list item whose
/// product was never bought in a store is reported as "no price" for that store, never guessed.
library;

import 'catalog.dart';

String isoDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Unit price of a purchase line: per piece/package, or per kg for goods sold by weight.
int unitPrice(Map line) => ((line['paid_grosze'] as int) * 1000 / (line['qty_milli'] as int)).round();

class StorePrice {
  StorePrice(this.store);
  final String store;
  int last = 0;
  String lastDate = '';
  int min = 1 << 30;
  int _sum = 0;
  int count = 0;
  String per = 'pcs';
  bool lastDiscounted = false;
  int get avg => count == 0 ? 0 : (_sum / count).round();
}

/// Prices paid for one product, per store (newest last price, minimum, average).
Map<String, StorePrice> priceStats(List<J> purchases, String ref) {
  final out = <String, StorePrice>{};
  final sorted = [...purchases]..sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));
  for (final p in sorted) {
    for (final l in (p['lines'] as List).cast<Map>()) {
      if (l['ref'] != ref || (l['paid_grosze'] as int? ?? 0) <= 0 || (l['qty_milli'] as int? ?? 0) <= 0) continue;
      final s = out.putIfAbsent(p['store'] as String, () => StorePrice(p['store'] as String));
      final u = unitPrice(l);
      s
        ..last = u
        ..lastDate = p['date'] as String
        ..lastDiscounted = l['discounted'] == true
        ..per = (l['per'] as String?) ?? 'pcs'
        ..min = u < s.min ? u : s.min
        .._sum += u
        ..count += 1;
    }
  }
  return out;
}

/// All known last prices: ref → store → price (one pass over the purchases).
Map<String, Map<String, StorePrice>> allPrices(List<J> purchases) {
  final refs = <String>{
    for (final p in purchases)
      for (final l in (p['lines'] as List).cast<Map>())
        if (l['ref'] != null) l['ref'] as String,
  };
  return {for (final r in refs) r: priceStats(purchases, r)};
}

class StoreEstimate {
  StoreEstimate(this.store);
  final String store;
  int total = 0;
  int priced = 0;
  final List<String> missing = []; // list item ids without a price in this store
}

/// How much the shopping list costs in each store, from the last price you paid there.
/// Stores are sorted: most items priced first, then cheapest.
List<StoreEstimate> estimateList(List<J> items, Map<String, Map<String, StorePrice>> prices) {
  final stores = <String>{for (final m in prices.values) ...m.keys};
  final open = items.where((i) => i['checked'] != true).toList();
  final out = <StoreEstimate>[];
  for (final s in stores) {
    final e = StoreEstimate(s);
    for (final i in open) {
      final p = i['ref'] == null ? null : prices[i['ref']]?[s];
      if (p == null) {
        e.missing.add(i['id'] as String);
        continue;
      }
      e.total += (p.last * (i['qty_milli'] as int? ?? 1000) / 1000).round();
      e.priced++;
    }
    if (e.priced > 0) out.add(e);
  }
  out.sort((a, b) => a.priced != b.priced ? b.priced - a.priced : a.total - b.total);
  return out;
}

/// Each item in the store where you paid least last time.
({int total, int priced, Map<String, String> storeOf}) cheapestMix(
  List<J> items,
  Map<String, Map<String, StorePrice>> prices,
) {
  var total = 0, priced = 0;
  final storeOf = <String, String>{};
  for (final i in items.where((i) => i['checked'] != true)) {
    final per = i['ref'] == null ? null : prices[i['ref']];
    if (per == null || per.isEmpty) continue;
    final best = per.values.reduce((a, b) => a.last <= b.last ? a : b);
    total += (best.last * (i['qty_milli'] as int? ?? 1000) / 1000).round();
    priced++;
    storeOf[i['id'] as String] = best.store;
  }
  return (total: total, priced: priced, storeOf: storeOf);
}

// ------------------------------------------------------------------------------------------ pantry

/// Total quantity at home per product.
Map<String, int> stockByRef(List<J> pantry) {
  final out = <String, int>{};
  for (final i in pantry) {
    final r = i['ref'] as String?;
    if (r != null) out[r] = (out[r] ?? 0) + (i['qty_milli'] as int? ?? 0);
  }
  return out;
}

/// Products below their minimum at home (rule: ref → {min_milli, name, per}).
List<({String ref, String name, int missing, String per})> stockNeeds(List<J> pantry, Map<String, dynamic> rules) {
  final stock = stockByRef(pantry);
  return [
    for (final e in rules.entries)
      if ((stock[e.key] ?? 0) < ((e.value as Map)['min_milli'] as int))
        (
          ref: e.key,
          name: (e.value as Map)['name'] as String,
          missing: ((e.value as Map)['min_milli'] as int) - (stock[e.key] ?? 0),
          per: ((e.value as Map)['per'] as String?) ?? 'pcs',
        ),
  ];
}

/// Days until expiry (negative: expired), null without a date.
int? daysLeft(J item, DateTime today) {
  final e = DateTime.tryParse((item['expires_on'] as String?) ?? '');
  if (e == null) return null;
  return DateTime.utc(e.year, e.month, e.day).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
}

/// Default expiry for a product bought today (by category), editable by the user.
String? defaultExpiry(String category, DateTime today) {
  final d = shelfDays[category];
  return d == null ? null : isoDay(today.add(Duration(days: d)));
}

/// Default expiry for a product: its own typical shelf life, else by category.
String? expiryFor(Product? p, DateTime today) {
  final d = p?.shelfDays;
  if (d != null && d > 0) return isoDay(today.add(Duration(days: d)));
  return p == null ? null : defaultExpiry(p.category, today);
}

/// Value of an amount of a product at the last price you paid (any store) — for "thrown away" statistics.
int? valueOf(String? ref, int qtyMilli, Map<String, Map<String, StorePrice>> prices) {
  final per = ref == null ? null : prices[ref];
  if (per == null || per.isEmpty) return null;
  final last = per.values.reduce((a, b) => a.lastDate.compareTo(b.lastDate) >= 0 ? a : b);
  return (last.last * qtyMilli / 1000).round();
}

// ------------------------------------------------------------------------------------------ spending

class Spending {
  int total = 0;
  int count = 0;
  final Map<String, int> byStore = {};
  final Map<String, int> byCategory = {};
  int wasted = 0;
}

/// Spending in a month ("2026-12"): purchases by store and category, and the value of food thrown away.
Spending spendingFor(String month, List<J> purchases, List<J> events) {
  final s = Spending();
  for (final p in purchases.where((p) => (p['date'] as String).startsWith(month))) {
    final total =
        (p['total_grosze'] as int?) ??
        (p['lines'] as List).cast<Map>().fold<int>(0, (a, l) => a + (l['paid_grosze'] as int? ?? 0));
    s.total += total;
    s.count++;
    s.byStore[p['store'] as String] = (s.byStore[p['store']] ?? 0) + total;
    for (final l in (p['lines'] as List).cast<Map>()) {
      final c = (l['category'] as String?) ?? 'other';
      s.byCategory[c] = (s.byCategory[c] ?? 0) + (l['paid_grosze'] as int? ?? 0);
    }
  }
  for (final e in events.where((e) => e['kind'] == 'discarded' && (e['date'] as String).startsWith(month))) {
    s.wasted += e['value_grosze'] as int? ?? 0;
  }
  return s;
}

/// Months with any data, newest first ("2026-12").
List<String> monthsWithData(List<J> purchases, DateTime today) {
  final m = {for (final p in purchases) (p['date'] as String).substring(0, 7), isoDay(today).substring(0, 7)};
  return m.toList()..sort((a, b) => b.compareTo(a));
}
