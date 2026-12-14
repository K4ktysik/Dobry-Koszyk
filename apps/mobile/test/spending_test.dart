import 'package:dobry_koszyk/data/sync.dart';
import 'package:dobry_koszyk/engine/receipt.dart';
import 'package:dobry_koszyk/engine/spending.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const text = '''
PARAGON FISKALNY
Mleko 3,2% 1L  1 x3,49  3,49C
Chleb  1 x5,00  5,00C
SUMA PLN 8,49
''';

  test('a saved receipt becomes a purchase: printed total when it matches, else the sum of lines', () {
    final p = purchaseFromReceipt(parseReceipt(text), id: 'p1', date: DateTime(2026, 12, 3), storeCode: 'lidl');
    expect(
      (p['date'], p['store_code'], p['total_grosze'], (p['lines'] as List).length),
      ('2026-12-03', 'lidl', 849, 2),
    );
    final off = purchaseFromReceipt(
      parseReceipt(text.replaceFirst('8,49', '9,99')),
      id: 'p2',
      date: DateTime(2026, 12, 3),
      storeName: ' Bazar ',
    );
    expect((off['total_grosze'], off['store_name'], off.containsKey('store_code')), (849, 'Bazar', false));
  });

  test('spending per month: shops and products by money, deleted receipts ignored', () {
    final purchases = [
      {
        'id': 'a',
        'date': '2026-12-01',
        'store_code': 'lidl',
        'total_grosze': 1000,
        'lines': [
          {'name': 'Mleko', 'paid_grosze': 400},
          {'name': 'Chleb', 'paid_grosze': 600},
        ],
      },
      {
        'id': 'b',
        'date': '2026-12-05',
        'store_name': 'Bazar',
        'total_grosze': 300,
        'lines': [
          {'name': 'mleko', 'paid_grosze': 300},
        ],
      },
      {'id': 'c', 'date': '2026-12-06', 'deleted': true},
      {'id': 'd', 'date': '2026-11-20', 'store_code': 'lidl', 'total_grosze': 200, 'lines': []},
    ];
    final months = spendingByMonth(purchases, storeLabel: (c) => c.toUpperCase());
    expect(months.map((m) => (m.month, m.totalGrosze, m.receipts)), [('2026-12', 1300, 2), ('2026-11', 200, 1)]);
    final dec = months.first;
    expect(dec.stores.map((s) => (s.label, s.grosze)), [('LIDL', 1000), ('Bazar', 300)]);
    expect(dec.products.map((p) => (p.label, p.grosze, p.count)), [('Mleko', 700, 2), ('Chleb', 600, 1)]);
    expect(dec.purchases.map((p) => p['id']), ['b', 'a']);
  });

  test('sync: purchases from two devices are united, a deletion wins', () {
    Map<String, dynamic> snap(List<Map<String, dynamic>> items, String mtime) => {
      'keys': {
        'purchases': {
          'mtime': mtime,
          'data': {'items': items},
        },
      },
    };
    final phone = snap([
      {'id': 'a', 'date': '2026-12-01', 'total_grosze': 100},
      {'id': 'b', 'date': '2026-12-02', 'deleted': true},
    ], '2026-12-02T10:00:00Z');
    final tablet = snap([
      {'id': 'b', 'date': '2026-12-02', 'total_grosze': 200},
      {'id': 'c', 'date': '2026-12-03', 'total_grosze': 300},
    ], '2026-12-03T10:00:00Z');
    final out = mergeSnapshots(phone, tablet, DateTime.utc(2026, 12, 4));
    final items = ((out.snapshot['keys'] as Map)['purchases']['data']['items'] as List).cast<Map>();
    expect(items.map((p) => (p['id'], p['deleted'] == true)), [('c', false), ('b', true), ('a', false)]);
  });
}
