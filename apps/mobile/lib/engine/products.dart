/// Products: what people buy (brands, fat %, sizes), on top of the recipe ingredients.
///
/// Three kinds, one search:
/// * recipe ingredients (`i:<id>`) — used by the planner;
/// * generic grocery products (`g:<code>`, bundled list, PL/EN/RU + receipt abbreviations) — e.g. pelmeni, cola;
/// * the user's own products (`u:<id>`) — name, brand, variant (3,2%, light…), package, optional ingredient link.
/// A generic or own product linked to an ingredient (milk 3,2% → milk) feeds the planner with its prices.
library;

import 'catalog.dart';
import 'text.dart';

typedef J = Map<String, dynamic>;

class GenericProduct {
  GenericProduct(this.j)
    : code = j['code'] as String,
      unit = j['unit'] as String,
      packageMilli = (j['package'] as int) * 1000,
      ingredientCode = j['ingredient'] as String?,
      _search = [
        for (final n in (j['names'] as Map).values) normalizeText(n as String),
        for (final a in j['aliases'] as List) normalizeText(a as String),
      ];
  final J j;
  final String code;
  final String unit;
  final int packageMilli;
  final String? ingredientCode;
  final List<String> _search;
  String get category => j['category'] as String;
  String name(String lang) => pickLang(j['names'] as Map?, lang);
}

List<GenericProduct> parseGenericProducts(J doc) => [
  for (final i in (doc['items'] as List? ?? const [])) GenericProduct((i as Map).cast<String, dynamic>()),
];

/// One search result / chosen product.
class ProductHit {
  const ProductHit({
    required this.ref,
    required this.kind,
    required this.title,
    required this.unit,
    this.subtitle,
    this.packageMilli,
    this.ingredientId,
    this.category,
  });
  final String ref; // i:<id> | g:<code> | u:<id>
  final String kind; // ingredient | generic | mine
  final String title;
  final String? subtitle;
  final String unit; // g | ml | pcs
  final int? packageMilli; // typical package (base unit ×1000)
  final int? ingredientId; // recipe ingredient this product counts as (planner)
  final String? category;

  /// For price calculations: the linked ingredient, or a stand-in with the product's unit.
  Ingredient asIngredient(Catalog cat) =>
      (ingredientId == null ? null : cat.ingredients[ingredientId]) ??
      Ingredient({
        'id': -1,
        'code': ref,
        'unit': unit,
        'flags': const <String>[],
        'allergens': const <String, String>{},
        'normalized': const <String>[],
        'names': {'pl': title, 'en': title, 'ru': title},
        'category': category ?? 'other',
        'allergen_info_complete': false,
        'storage': 'cupboard',
      });
}

String userProductTitle(J p) => [p['name'], p['variant']].where((s) => (s as String?)?.isNotEmpty == true).join(' ');

ProductHit hitForIngredient(Ingredient i, String lang) => ProductHit(
  ref: 'i:${i.id}',
  kind: 'ingredient',
  title: i.name(lang),
  unit: i.unit,
  ingredientId: i.id,
  category: i.category,
);

ProductHit hitForGeneric(GenericProduct g, Catalog cat, String lang) => ProductHit(
  ref: 'g:${g.code}',
  kind: 'generic',
  title: g.name(lang),
  unit: g.unit,
  packageMilli: g.packageMilli,
  ingredientId: g.ingredientCode == null ? null : cat.ingredientsByCode[g.ingredientCode]?.id,
  category: g.category,
);

ProductHit hitForMine(J p) => ProductHit(
  ref: 'u:${p['id']}',
  kind: 'mine',
  title: userProductTitle(p),
  subtitle: (p['brand'] as String?)?.isNotEmpty == true ? p['brand'] as String : null,
  unit: p['unit'] as String,
  packageMilli: p['package_milli'] as int?,
  ingredientId: p['ingredient_id'] as int?,
  category: p['category'] as String?,
);

/// Resolves a stored reference (from a price, a pantry item or a remembered receipt name).
ProductHit? resolveProduct(String ref, Catalog cat, List<GenericProduct> generic, List<J> mine, String lang) {
  final id = ref.substring(2);
  return switch (ref.substring(0, 2)) {
    'i:' => cat.ingredients[int.tryParse(id)] == null ? null : hitForIngredient(cat.ingredients[int.parse(id)]!, lang),
    'g:' => generic.where((g) => g.code == id).map((g) => hitForGeneric(g, cat, lang)).firstOrNull,
    'u:' => mine.where((p) => '${p['id']}' == id).map(hitForMine).firstOrNull,
    _ => null,
  };
}

List<String> _words(String s) =>
    normalizeText(s).split(RegExp(r'[^\p{L}\p{N}%]+', unicode: true)).where((w) => w.isNotEmpty).toList();

/// 0 = no match; higher = better. Every query word must start a word of the candidate text; an exact name
/// (or a name starting with the whole query) ranks first.
int _score(List<String> q, String text) {
  if (q.isEmpty) return 1;
  final words = _words(text);
  var score = 0;
  for (final w in q) {
    final hit = words.indexWhere((t) => t.startsWith(w));
    if (hit < 0) return 0;
    score += 10 - (hit < 9 ? hit : 9);
  }
  if (words.length == q.length && words.join(' ') == q.join(' ')) score += 50; // exact
  if (words.take(q.length).join(' ') == q.join(' ')) score += 20; // starts with the query
  return score - words.length; // shorter names are more specific
}

int _best(List<String> q, Iterable<String> texts) => texts.map((t) => _score(q, t)).fold(0, (a, b) => a > b ? a : b);

/// One search over the user's products, the generic list and the recipe ingredients (in all languages).
/// Ties: my products, then recipe ingredients, then the generic catalog.
List<ProductHit> searchProducts(
  Catalog cat,
  List<GenericProduct> generic,
  List<J> mine,
  String query,
  String lang, {
  int limit = 60,
}) {
  final q = _words(query);
  final scored = <(int, ProductHit)>[];
  for (final p in mine) {
    final s = _best(q, [
      userProductTitle(p),
      [p['brand'], p['name'], p['variant']].whereType<String>().join(' '),
      ...(p['aliases'] as List? ?? const []).cast<String>(),
    ]);
    if (s > 0) scored.add((s * 4 + 40, hitForMine(p))); // what the user created comes first
  }
  for (final i in cat.ingredients.values) {
    final s = _best(q, [...i.normalized, i.name(lang)]);
    if (s > 0) scored.add((s * 4 + 2, hitForIngredient(i, lang)));
  }
  for (final g in generic) {
    final s = _best(q, g._search);
    if (s > 0) scored.add((s * 4 + 1, hitForGeneric(g, cat, lang)));
  }
  scored.sort((a, b) => b.$1 != a.$1 ? b.$1 - a.$1 : a.$2.title.compareTo(b.$2.title));
  return [for (final e in scored.take(limit)) e.$2];
}

/// A user product created in the editor. `id` is random so phones never collide (synced by id).
J newUserProduct({
  required String id,
  required String name,
  String? brand,
  String? variant,
  required String unit,
  int? packageMilli,
  String? category,
  int? ingredientId,
  List<String> aliases = const [],
}) => {
  'id': id,
  'name': name.trim(),
  'brand': brand?.trim().isEmpty == true ? null : brand?.trim(),
  'variant': variant?.trim().isEmpty == true ? null : variant?.trim(),
  'unit': unit,
  'package_milli': packageMilli,
  'category': category ?? 'other',
  'ingredient_id': ingredientId,
  'aliases': {
    for (final a in aliases)
      if (a.trim().isNotEmpty) a.trim(),
  }.toList(),
};
