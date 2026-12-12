import 'dart:convert';
import 'dart:io';

import 'package:dobry_koszyk_lite/data/sync.dart';
import 'package:dobry_koszyk_lite/engine/catalog.dart';
import 'package:dobry_koszyk_lite/engine/ledger.dart';
import 'package:dobry_koszyk_lite/engine/receipt.dart';
import 'package:flutter_test/flutter_test.dart';

final generic = ((jsonDecode(File('assets/catalog/products.json').readAsStringSync()) as Map)['items'] as List)
    .cast<Map<String, dynamic>>();

J purchase(String id, String store, String date, List<J> lines) => {
  'id': id,
  'store': store,
  'date': date,
  'total_grosze': lines.fold<int>(0, (a, l) => a + (l['paid_grosze'] as int)),
  'lines': lines,
};
J line(String ref, int paid, {int qty = 1000, String per = 'pcs', String category = 'dairy'}) => {
  'ref': ref,
  'name': ref,
  'qty_milli': qty,
  'per': per,
  'paid_grosze': paid,
  'category': category,
};

void main() {
  final cat = Catalog(generic, [
    newMyProduct(
      id: 'm1',
      name: 'Mleko',
      brand: 'Łaciate',
      variant: '3,2%',
      unit: 'ml',
      packageMilli: 1000000,
      category: 'dairy',
      barcodes: ['5900820000011'],
    ),
  ], 'pl');

  test('search: own products first, any language, barcode lookup', () {
    expect(cat.search('łaciate').first.ref, 'u:m1');
    expect(cat.search('пельмени').first.ref, 'g:pelmeni');
    expect(cat.search('сосиски').first.ref, 'g:parowki');
    expect(cat.byBarcode('5900820000011')?.ref, 'u:m1');
    expect(cat.byBarcode('000'), isNull);
  });

  test('receipt lines match products; remembered names win', () {
    final r = parseReceipt(
      'PARAGON FISKALNY\nC_PIELMIENI JANO 45  1szt*13,69= 13,69C\nA_NAPÓJ 1,5L COCA C  1szt*8,79= 8,79A\nSUMA PLN 22,48',
    );
    expect(r.lines.map((l) => cat.matchReceipt(l.name)?.product.ref), ['g:pelmeni', 'g:cola']);
    expect(
      cat.matchReceipt('PIELMIENI JANO 45', learned: {receiptKey('PIELMIENI JANO 45'): 'u:m1'})?.product.ref,
      'u:m1',
    );
    expect(r.totalMatches, isTrue);
  });

  final purchases = [
    purchase('a', 'lidl', '2026-12-01', [line('u:m1', 698, qty: 2000), line('g:chleb_zytni', 499, category: 'bakery')]),
    purchase('b', 'biedronka', '2026-12-05', [
      line('u:m1', 329),
      line('g:banany_kg', 500, qty: 834, per: 'kg', category: 'fruit'),
    ]),
    purchase('c', 'lidl', '2026-12-10', [line('u:m1', 359)]),
  ];
  final prices = allPrices(purchases);

  test('price history per store: last, min, average; weighed goods per kg', () {
    final m = prices['u:m1']!;
    expect(
      (m['lidl']!.last, m['lidl']!.min, m['lidl']!.avg, m['lidl']!.count, m['lidl']!.lastDate),
      (359, 349, 354, 2, '2026-12-10'),
    );
    expect(m['biedronka']!.last, 329);
    final b = prices['g:banany_kg']!['biedronka']!;
    expect((b.per, b.last), ('kg', 600)); // 5,00 zł for 0,834 kg
  });

  test('shopping list: what it costs in each store from your own prices, nothing guessed', () {
    final items = [
      {'id': '1', 'ref': 'u:m1', 'name': 'Mleko', 'qty_milli': 2000, 'checked': false},
      {'id': '2', 'ref': 'g:chleb_zytni', 'name': 'Chleb', 'qty_milli': 1000, 'checked': false},
      {'id': '3', 'ref': null, 'name': 'Coś', 'qty_milli': 1000, 'checked': false},
      {'id': '4', 'ref': 'u:m1', 'name': 'done', 'qty_milli': 1000, 'checked': true},
    ];
    final est = estimateList(items, prices);
    expect(est.map((e) => (e.store, e.total, e.priced)), [('lidl', 718 + 499, 2), ('biedronka', 658, 1)]);
    expect(est.first.missing, ['3']);
    final mix = cheapestMix(items, prices);
    expect((mix.total, mix.priced, mix.storeOf['1'], mix.storeOf['2']), (658 + 499, 2, 'biedronka', 'lidl'));
  });

  test('pantry: minimum stock, expiry days, default expiry by category', () {
    final pantry = [
      {'id': 'x', 'ref': 'u:m1', 'qty_milli': 1000, 'expires_on': '2026-12-12'},
      {'id': 'y', 'ref': 'g:chleb_zytni', 'qty_milli': 1000},
    ];
    final needs = stockNeeds(pantry, {
      'u:m1': {'min_milli': 2000, 'name': 'Mleko', 'per': 'pcs'},
      'g:chleb_zytni': {'min_milli': 1000, 'name': 'Chleb', 'per': 'pcs'},
    });
    expect(needs.map((n) => (n.ref, n.missing)), [('u:m1', 1000)]);
    final today = DateTime(2026, 12, 10);
    expect(daysLeft(pantry.first, today), 2);
    expect(daysLeft(pantry.last, today), isNull);
    expect(defaultExpiry('dairy', today), '2026-12-17');
    expect(defaultExpiry('household', today), isNull);
    expect(valueOf('u:m1', 500, prices), 180); // half a pack at the last price paid (3,59)
  });

  test('spending: month total, by store and category, food thrown away', () {
    final s = spendingFor('2026-12', purchases, [
      {'kind': 'discarded', 'date': '2026-12-11', 'value_grosze': 180},
      {'kind': 'used', 'date': '2026-12-11', 'value_grosze': 999},
    ]);
    expect((s.total, s.count, s.byStore['lidl'], s.byCategory['bakery'], s.wasted), (2385, 3, 1556, 499, 180));
    expect(monthsWithData(purchases, DateTime(2027, 1, 2)), ['2027-01', '2026-12']);
  });

  group('sync merge', () {
    J e(String mtime, J data) => {'mtime': mtime, 'data': data};
    J snap(Map<String, J> k) => {'format': 1, 'keys': k};
    final now = DateTime.utc(2026, 12, 12);

    test('purchases are united by id, deletions win; pantry: the newer side wins', () {
      final r = mergeSnapshots(
        snap({
          'purchases': e('2026-12-12T10:00:00Z', {
            'items': [
              {'id': 'a'},
              {'id': 'b'},
            ],
            'deleted': ['c'],
          }),
          'pantry': e('2026-12-12T10:00:00Z', {'items': 'phone'}),
        }),
        snap({
          'purchases': e('2026-12-11T10:00:00Z', {
            'items': [
              {'id': 'b'},
              {'id': 'c'},
              {'id': 'd'},
            ],
          }),
          'pantry': e('2026-12-11T10:00:00Z', {'items': 'tablet'}),
        }),
        now,
      );
      final keys = r.snapshot['keys'] as Map;
      expect((keys['purchases']['data']['items'] as List).map((x) => x['id']), ['a', 'b', 'd']);
      expect(keys['pantry']['data'], {'items': 'phone'});
    });

    test('restore takes the Drive copy', () {
      final r = mergeSnapshots(
        snap({
          'list': e('2026-12-12T10:00:00Z', {'items': 'new phone'}),
        }),
        snap({
          'list': e('2026-12-01T10:00:00Z', {'items': 'real'}),
        }),
        now,
        restore: true,
      );
      expect(r.changedLocally['list'], {'items': 'real'});
    });
  });
}
