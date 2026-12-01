import 'dart:convert';
import 'dart:io';

import 'package:dobry_koszyk/engine/products.dart';
import 'package:dobry_koszyk/engine/receipt.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine_planner_test.dart' show cat;

// Text of four real receipts sent by the owner (transcribed from the photos; layout as rows rebuilt from OCR).
const carrefourMarket = '''
CARREFOUR MARKET Warszawa
03-343 Warszawa ul.Rembielińska 7
Tel. (22) 811-17-83
CARREFOUR Polska Sp. z o. o.
NIP 9370008168
nr wydr. 191960/0627
PARAGON FISKALNY
B_KARMA MK SHEBA SO  1szt*34,89= 34,89 B
A_MC ŻWIR SILIKONOW  1szt*15,99= 15,99 A
A_NAPÓJ COCA COLA 1  1szt*7,49= 7,49 A
A_PTASIE MLECZKO 34  1szt*22,89= 22,89 A
C_FASOLA HEINZ 415G  1szt*8,35= 8,35 C
C_LUNCHEON MEAT KRA  1szt*8,55= 8,55 C
B_BIO HERB.DN 25X2,  1szt*13,59= 13,59 B
C_PASZTET PROFI 131  1szt*2,85= 2,85 C
C_SZYNKA DROSED 110  1szt*3,15= 3,15 C
C_SIM FILET Z KURCZ  1,035kg*27,49= 28,45 C
C_JZN ZIEMNIAKI JAD  1szt*6,99= 6,99 C
46,37
Sprzed. opod. PTU A  48,48
Sprzed. opod. PTU B  58,34
Sprzed. opod. PTU C  8,67
Kwota PTU A 23,00%  3,59
SUMA PTU  15,04
SUMA PLN  153,19
OPAKOWANIA ZWROTNE WYDANIA  1 * 0,50 0,50
KAUCJA DRS  0,50
DO ZAPŁATY  153,69
Płatność Gotówka  150,00
000159/0627  18:04
2026-12-01
''';

const carrefourExpress = '''
STAR 18 Sp. z o.o.
02-495 Warszawa ul.Pułaka 1
Carrefour EXPRESS Warszawa
00-581 Warszawa, Marszałkowska 2
NIP 951-245-07-45
2025-04-01  nr wydr.784227/1789
PARAGON FISKALNY
A_NAPÓJ ENERG MONST  1*4,99= 4,99 A
A_NAPÓJ 1,5L COCA C  1*9,99= 9,99 A
Sprzed. opod. PTU A  14,98
Kwota A 23,00%  2,80
Podatek PTU  2,80
SUMA PLN  14,98
Płatność: KARTAPŁATNI  14,98
''';

const kebab = '''
ASTANA Kebab
ABA ASTANA SP. Z O.O.
ul. Marszałkowska 6
00-590 Warszawa
NIP: 9522261738
nr dok.000011174
PARAGON FISKALNY
a. Średnia Tortilla.  1 * 26,00 = 26,00 E
Opakowanie.  1 * 2,00 = 2,00 E
PODSUMA  28,00
Sp.zw.E  28,00
SUMA PTU  0,00
SUMA PLN  28,00
ROZLICZENIE PŁATNOŚCI
ZAPŁACONO GOTÓWKA PLN  28,00
00063/0073 #01/KIEROWNIK 01.04.2025 17:07
''';

const caffeNero = '''
Green Caffe Nero sp z o.o.
Al. Jana Pawła II 29
00-867 Warszawa
Caffe Nero Pl. Unii Lubelskiej
NIP 5262590815  nr:392667
PARAGON FISKALNY
A Kubek SUP  1szt. x0,30 0,30A
A Cappuccino Duze  1szt. x19,90 19,90A
SPRZEDAŻ OPODATKOWANA A  20,20
PTU A 23%  3,78
SUMA PTU  3,78
SUMA PLN  20,20
00048 #001 KIEROWNIK  2025-03-30 10:35
''';

final generic = parseGenericProducts(
  jsonDecode(File('assets/catalog/products.json').readAsStringSync()) as Map<String, dynamic>,
);

String? product(String name) => matchReceiptProduct(cat, generic, const [], name, 'pl')?.product.ref;
String ing(String code) => 'i:${cat.ingredientsByCode[code]!.id}';

void main() {
  final stores = cat.storesByCode.keys.toSet();

  test('Carrefour Market: 11 lines incl. weighed chicken, totals, deposit ignored', () {
    final r = parseReceipt(carrefourMarket, storeCodes: stores);
    expect(r.storeCode, 'carrefour');
    expect(r.date, DateTime.utc(2026, 12, 1));
    expect(r.lines, hasLength(11));
    expect(r.lines.first.name, 'KARMA MK SHEBA SO');
    final chicken = r.lines[9];
    expect(
      (chicken.name, chicken.qtyMilli, chicken.paidGrosze, chicken.weighted),
      ('SIM FILET Z KURCZ', 1035, 2845, true),
    );
    expect(r.totalGrosze, 15319);
    expect(r.totalMatches, isTrue);
    expect(r.lines.map((l) => product(l.name)).toList(), [
      'g:karma_kot',
      'g:zwirek',
      'g:cola',
      'g:cukierki',
      'g:fasolka_konserwowa',
      'g:mielonka',
      'g:herbata_czarna',
      'g:pasztet',
      ing('ham'),
      ing('chicken_breast'),
      ing('potatoes'),
    ]);
  });

  test('Carrefour Express: quantity without "szt"', () {
    final r = parseReceipt(carrefourExpress, storeCodes: stores);
    expect((r.storeCode, r.date, r.totalMatches), ('carrefour', DateTime.utc(2025, 4, 1), true));
    expect(r.lines.map((l) => (l.name, l.paidGrosze, product(l.name))), [
      ('NAPÓJ ENERG MONST', 499, 'g:energetyk'),
      ('NAPÓJ 1,5L COCA', 999, 'g:cola'),
    ]);
  });

  test('kebab: numbered lines, PODSUMA ignored, seller name from the header, takeaway products', () {
    final r = parseReceipt(kebab, storeCodes: stores);
    expect(r.storeCode, isNull);
    expect(detectMerchantName(kebab), 'ASTANA Kebab');
    expect(r.date, DateTime.utc(2025, 4, 1));
    expect(r.lines.map((l) => (l.name, l.paidGrosze, product(l.name))), [
      ('Średnia Tortilla', 2600, 'g:kebab'), // a takeaway kebab, not a pack of tortilla wraps
      ('Opakowanie', 200, 'g:oplata_opakowanie'),
    ]);
    expect(r.totalMatches, isTrue);
  });

  test('Caffe Nero: PTU letter before the name, "1szt. x0,30"', () {
    final r = parseReceipt(caffeNero, storeCodes: stores);
    expect(detectMerchantName(caffeNero), 'Green Caffe Nero');
    expect(r.date, DateTime.utc(2025, 3, 30));
    expect(r.lines.map((l) => (l.name, l.paidGrosze, product(l.name))), [
      ('Kubek SUP', 30, 'g:oplata_opakowanie'),
      ('Cappuccino Duze', 1990, 'g:kawa_wynos'),
    ]);
    expect(r.totalMatches, isTrue);
  });
}
