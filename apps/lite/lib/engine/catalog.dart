/// Products and stores known on this phone (no server): the bundled generic product list, the user's own
/// products (brand, variant, package, barcodes) and stores (Polish chains + stores typed by the user).
library;

import 'receipt.dart';
import 'text.dart';

typedef J = Map<String, dynamic>;

String pickLang(Map? m, String lang) {
  if (m == null || m.isEmpty) return '';
  return (m[lang] ?? m['pl'] ?? m['en'] ?? m.values.first) as String;
}

// ------------------------------------------------------------------------------------------ stores

class Store {
  const Store(this.code, this.name, {this.color, this.custom = false});
  final String code;
  final String name;
  final int? color;
  final bool custom;
}

const chains = <Store>[
  Store('biedronka', 'Biedronka', color: 0xFFE30613),
  Store('lidl', 'Lidl', color: 0xFF0050AA),
  Store('kaufland', 'Kaufland', color: 0xFFE10915),
  Store('auchan', 'Auchan', color: 0xFFE2001A),
  Store('carrefour', 'Carrefour', color: 0xFF004E9E),
  Store('dino', 'Dino', color: 0xFFE30613),
  Store('stokrotka', 'Stokrotka', color: 0xFF7AB51D),
  Store('netto', 'Netto', color: 0xFFFFD500),
  Store('aldi', 'Aldi', color: 0xFF00005F),
  Store('zabka', 'Żabka', color: 0xFF006F3C),
  Store('intermarche', 'Intermarché', color: 0xFFE2001A),
  Store('leclerc', 'E.Leclerc', color: 0xFF0066B3),
];

/// A store typed by hand; the code comes from the name, so phones agree after a sync.
J customStore(String name) {
  var h = 7;
  for (final c in normalizeText(name).codeUnits) {
    h = (h * 31 + c) & 0x3fffffff;
  }
  return {'code': 'custom-${h % 900000}', 'name': name.trim()};
}

bool isCustomStore(String? code) => code != null && code.startsWith('custom-');

Map<String, Store> storesByCode(List<J> custom) => {
  for (final s in chains) s.code: s,
  for (final c in custom) c['code'] as String: Store(c['code'] as String, c['name'] as String, custom: true),
};

// ------------------------------------------------------------------------------------------ products

/// Typical shelf life after purchase by category (days) — only a default for the expiry date the user can edit.
const shelfDays = <String, int>{
  'dairy': 7,
  'meat': 3,
  'fish': 2,
  'bakery': 3,
  'fruit': 7,
  'vegetables': 7,
  'frozen': 90,
  'ready_meals': 3,
  'drinks': 180,
  'alcohol': 365,
  'sweets': 180,
  'snacks': 120,
  'cereals': 365,
  'canned': 365,
  'condiments': 180,
  'spices': 365,
};

/// Where a product is usually kept.
String locationFor(Product? p) => p?.storage ?? defaultLocation(p?.category ?? 'other');

/// Where things are usually kept.
String defaultLocation(String category) => switch (category) {
  'dairy' || 'meat' || 'fish' || 'ready_meals' || 'fruit' || 'vegetables' => 'fridge',
  'frozen' => 'freezer',
  _ => 'cupboard',
};

class Product {
  const Product({
    required this.ref,
    required this.title,
    required this.unit,
    required this.category,
    this.brand,
    this.packageMilli,
    this.mine = false,
    this.search = const [],
    this.shelfDays,
    this.storage,
  });
  final String ref; // g:<code> | u:<id>
  final String title;
  final String? brand;
  final String unit; // g | ml | pcs
  final int? packageMilli;
  final String category;
  final bool mine;
  final List<String> search; // normalized names/aliases
  final int? shelfDays; // typical shelf life after purchase (base products)
  final String? storage; // fridge | freezer | cupboard
}

Product genericProduct(J g, String lang) => Product(
  ref: 'g:${g['code']}',
  title: pickLang(g['names'] as Map?, lang),
  unit: g['unit'] as String,
  packageMilli: (g['package'] as int?) == null ? null : (g['package'] as int) * 1000,
  category: g['category'] as String,
  shelfDays: g['shelf_days'] as int?,
  storage: g['storage'] as String?,
  search: [
    for (final n in (g['names'] as Map).values) normalizeText(n as String),
    for (final a in g['aliases'] as List) normalizeText(a as String),
  ],
);

String myProductTitle(J p) => [p['name'], p['variant']].where((s) => (s as String?)?.isNotEmpty == true).join(' ');

Product myProduct(J p) => Product(
  ref: 'u:${p['id']}',
  title: myProductTitle(p),
  brand: (p['brand'] as String?)?.isNotEmpty == true ? p['brand'] as String : null,
  unit: (p['unit'] as String?) ?? 'pcs',
  packageMilli: p['package_milli'] as int?,
  category: (p['category'] as String?) ?? 'other',
  mine: true,
  search: [
    normalizeText(myProductTitle(p)),
    normalizeText([p['brand'], p['name'], p['variant']].whereType<String>().join(' ')),
    for (final a in (p['aliases'] as List? ?? const [])) normalizeText(a as String),
  ],
);

/// All products on the phone: own products first, then the generic list.
class Catalog {
  Catalog(List<J> generic, List<J> mine, this.lang)
    : products = [for (final p in mine) myProduct(p), for (final g in generic) genericProduct(g, lang)],
      _mine = mine {
    byRef = {for (final p in products) p.ref: p};
  }
  final String lang;
  final List<Product> products;
  final List<J> _mine;
  late final Map<String, Product> byRef;

  Product? byBarcode(String code) {
    for (final p in _mine) {
      if ((p['barcodes'] as List? ?? const []).contains(code)) return byRef['u:${p['id']}'];
    }
    return null;
  }

  /// Every query word must start a word of the name; exact names and own products first.
  List<Product> search(String query, {int limit = 60}) {
    final q = _words(query);
    final scored = <(int, Product)>[];
    for (final p in products) {
      var best = 0;
      for (final t in p.search) {
        final s = _score(q, t);
        if (s > best) best = s;
      }
      if (best > 0) scored.add((best * 4 + (p.mine ? 40 : 0), p));
    }
    scored.sort((a, b) => b.$1 != a.$1 ? b.$1 - a.$1 : a.$2.title.compareTo(b.$2.title));
    return [for (final e in scored.take(limit)) e.$2];
  }

  /// Best product for a receipt line ("PARÓWKI BERLINKI" → frankfurters); remembered choices win.
  ({Product product, bool confident})? matchReceipt(String name, {Map<String, String> learned = const {}}) {
    final known = learned[receiptKey(name)];
    if (known != null && byRef[known] != null) return (product: byRef[known]!, confident: true);
    Product? best;
    var bestScore = 0;
    var leads = false;
    for (final p in products) {
      for (final a in p.search) {
        final s = aliasScore(name, a) + (p.mine ? 1 : 0);
        if (s > bestScore) {
          best = p;
          bestScore = s;
          leads = aliasLeads(name, a);
        }
      }
    }
    return best == null ? null : (product: best, confident: leads);
  }
}

List<String> _words(String s) =>
    normalizeText(s).split(RegExp(r'[^\p{L}\p{N}%]+', unicode: true)).where((w) => w.isNotEmpty).toList();

int _score(List<String> q, String text) {
  if (q.isEmpty) return 1;
  final words = _words(text);
  var score = 0;
  for (final w in q) {
    final hit = words.indexWhere((t) => t.startsWith(w));
    if (hit < 0) return 0;
    score += 10 - (hit < 9 ? hit : 9);
  }
  if (words.length == q.length && words.join(' ') == q.join(' ')) score += 50;
  if (words.take(q.length).join(' ') == q.join(' ')) score += 20;
  return score - words.length;
}

J newMyProduct({
  required String id,
  required String name,
  String? brand,
  String? variant,
  required String unit,
  int? packageMilli,
  String category = 'other',
  List<String> barcodes = const [],
  List<String> aliases = const [],
}) => {
  'id': id,
  'name': name.trim(),
  'brand': brand?.trim().isEmpty == true ? null : brand?.trim(),
  'variant': variant?.trim().isEmpty == true ? null : variant?.trim(),
  'unit': unit,
  'package_milli': packageMilli,
  'category': category,
  'barcodes': barcodes,
  'aliases': {
    for (final a in aliases)
      if (a.trim().isNotEmpty) a.trim(),
  }.toList(),
};
