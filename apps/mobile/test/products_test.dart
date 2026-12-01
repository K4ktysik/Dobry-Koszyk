import 'dart:convert';
import 'dart:io';

import 'package:dobry_koszyk/engine/products.dart';
import 'package:dobry_koszyk/engine/receipt.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine_planner_test.dart' show cat;
import 'receipt_test.dart' show carrefour;

final generic = parseGenericProducts(
  jsonDecode(File('assets/catalog/products.json').readAsStringSync()) as Map<String, dynamic>,
);

void main() {
  final laciate = newUserProduct(
    id: 'abc123',
    name: 'Mleko',
    brand: 'Łaciate',
    variant: '3,2%',
    unit: 'ml',
    packageMilli: 1000000,
    category: 'dairy',
    ingredientId: cat.ingredientsByCode['milk']!.id,
    aliases: ['MLEKO LACIATE 3,2%'],
  );

  test('the generic list is big and links variants to recipe ingredients', () {
    expect(generic.length, greaterThanOrEqualTo(180));
    for (final g in generic.where((g) => g.ingredientCode != null)) {
      expect(cat.ingredientsByCode[g.ingredientCode], isNotNull, reason: g.code);
    }
  });

  group('search in any language (from the users\' screenshots)', () {
    String first(String q, {List<J> mine = const []}) => searchProducts(cat, generic, mine, q, 'ru').first.ref;
    test('pelmeni, sausages, cola', () {
      expect(first('пельмени'), 'g:pelmeni');
      expect(first('сосиски'), 'g:parowki');
      expect(first('кока кола'), 'g:cola');
      expect(first('parówki'), 'g:parowki');
    });
    test('exact ingredient names come first; own products by brand', () {
      expect(first('masło'), 'i:${cat.ingredientsByCode['butter']!.id}');
      expect(first('łaciate', mine: [laciate]), 'u:abc123');
      final h = searchProducts(cat, generic, [laciate], 'mleko', 'pl');
      expect(h.first.ref, 'u:abc123'); // own products first
      expect(h.first.ingredientId, cat.ingredientsByCode['milk']!.id); // feeds the planner
    });
  });

  group('receipt lines → products', () {
    final lines = parseReceipt(carrefour).lines;
    ProductMatch? m(String name, {List<J> mine = const [], Map<String, String> learned = const {}}) =>
        matchReceiptProduct(cat, generic, mine, name, 'pl', learnedProducts: learned);

    test('Carrefour receipt from the screenshots', () {
      expect(lines.map((l) => m(l.name)?.product.ref), ['g:pelmeni', 'g:parowki', 'g:cola']);
      final cola = m(lines[2].name)!.product;
      final p = linePrice(cat, lines[2], cola.asIngredient(cat), defaultPackageMilli: cola.packageMilli)!;
      expect((p.packageMilli, p.priceGrosze), (1500 * 1000, 879)); // 1,5 L from the name
      final pel = m(lines[0].name)!.product;
      final pp = linePrice(cat, lines[0], pel.asIngredient(cat), defaultPackageMilli: pel.packageMilli)!;
      expect((pp.packageMilli, pp.priceGrosze, pp.guessed), (450 * 1000, 1369, true)); // size not printed
    });

    test('own product names and remembered choices win', () {
      expect(m('MLEKO LACIATE 3,2% 1L', mine: [laciate])?.product.ref, 'u:abc123');
      final learned = {receiptKey('PIELMIENI JANO 45'): 'u:abc123'};
      final r = m('PIELMIENI JANO 45', mine: [laciate], learned: learned)!;
      expect((r.product.ref, r.learned, r.confident), ('u:abc123', true, true));
    });

    test('recipe ingredients keep priority on ties (milk 2% stays milk)', () {
      expect(m('Mleko UHT 3,2% 1L')?.product.ref, 'i:${cat.ingredientsByCode['milk']!.id}');
    });
  });
}
