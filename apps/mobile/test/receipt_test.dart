import 'package:dobry_koszyk/engine/receipt.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine_planner_test.dart' show cat;

// Synthetic receipts in the printed layout of Polish fiscal printers (not real purchases).
const biedronka = '''
JERONIMO MARTINS POLSKA S.A.
UL. ŻNIWNA 5, 62-025 KOSTRZYN
Biedronka "Codziennie niskie ceny" 3256
NIP 779-10-11-327
2026-11-28                     nr wydr. 123456
PARAGON FISKALNY
Mleko UHT 3,2% 1L        C     2 x3,49     6,98C
Banany luz               C 0,834 x5,99     5,00C
Masło Ekstra 200g        C     1 x7,99     7,99C
  Rabat                                   -2,00C
Jaja z wolnego wybiegu M 10szt C 1 x12,99 12,99C
Pomid.kroj. 400g         C     3 x2,49     7,47C
Torba papierowa          A     1 x0,99     0,99A
SPRZEDAŻ OPODATKOWANA A                    0,99
SPRZEDAŻ OPODATKOWANA C                   38,43
PTU A 23,00%                               0,19
PTU C 5,00%                                1,59
SUMA PTU                                   1,78
SUMA PLN                                  39,42
''';

// Lidl prints the name and the quantity line separately; OCR may also turn commas into dots.
const lidl = '''
Lidl sp. z o.o. sp. k.
ul. Poznańska 48, Jankowice
NIP 781-18-97-358
PARAGON FISKALNY
Pilos Mleko 2% 1l
2 * 3.29 6.58 C
Ziemniaki luz 1,245 * 2,99 3,72 C
Rabat Lidl Plus -0,50 C
Kasza gryczana 400g 4,49 C
SUMA PLN 14,29
28.11.2026 18:42
''';

// Carrefour layout from a user's photo: PTU group as a name prefix ("C_"), OCR read "1szt" as "iszt".
const carrefour = '''
CARREFOUR POLSKA SP. Z O.O.
NIP 937-00-08-168
29.03.2025
PARAGON FISKALNY
C_PIELMIENI JANO 45      1szt*13,69=  13,69C
C_PARÓWKI BERLINKI       1szt*11,88=  11,88C
A_NAPÓJ 1,5L COCA C  iszt*8,79=  8,79A
SUMA PLN  34,36
''';

void main() {
  test('money and quantities are parsed as integers', () {
    expect(parseGrosze('6,98'), 698);
    expect(parseGrosze('-2.00'), -200);
    expect(parseGrosze('12, 99'), 1299);
    expect(parseGrosze('abc'), isNull);
    expect(parseMilli('0,834'), 834);
    expect(parseMilli('2'), 2000);
  });

  test('Biedronka layout: store, date, items, weighed goods, discount and total check', () {
    final r = parseReceipt(biedronka, storeCodes: cat.storesByCode.keys.toSet());
    expect(r.storeCode, 'biedronka');
    expect(r.date, DateTime.utc(2026, 11, 28));
    expect(r.totalGrosze, 3942);
    expect(r.lines.map((l) => l.name), [
      'Mleko UHT 3,2% 1L',
      'Banany luz',
      'Masło Ekstra 200g',
      'Jaja z wolnego wybiegu M 10szt',
      'Pomid.kroj. 400g',
      'Torba papierowa',
    ]);
    final milk = r.lines[0];
    expect((milk.qtyMilli, milk.unitPriceGrosze, milk.totalGrosze), (2000, 349, 698));
    expect(r.lines[1].weighted, isTrue);
    expect(r.lines[2].discountGrosze, 200);
    expect(r.lines[2].paidGrosze, 599);
    expect(r.totalMatches, isTrue);
  });

  test('Lidl layout: name on its own row, dots instead of commas, single-price rows', () {
    final r = parseReceipt(lidl, storeCodes: cat.storesByCode.keys.toSet());
    expect(r.storeCode, 'lidl');
    expect(r.date, DateTime.utc(2026, 11, 28));
    expect(r.lines.map((l) => (l.name, l.qtyMilli, l.paidGrosze)), [
      ('Pilos Mleko 2% 1l', 2000, 658),
      ('Ziemniaki luz', 1245, 322),
      ('Kasza gryczana 400g', 1000, 449),
    ]);
    expect(r.totalMatches, isTrue);
  });

  test('OCR boxes are rebuilt into receipt rows', () {
    final rows = rowsFromBoxes(const [
      OcrBox('6,98C', 400, 101, 460, 119),
      OcrBox('Mleko UHT 3,2% 1L', 10, 100, 200, 120),
      OcrBox('2 x3,49', 250, 102, 330, 118),
      OcrBox('Banany luz', 10, 130, 120, 150),
      OcrBox('5,00C', 400, 131, 460, 149),
    ]);
    expect(rows, ['Mleko UHT 3,2% 1L  2 x3,49  6,98C', 'Banany luz  5,00C']);
  });

  group('matching receipt names to ingredients', () {
    String? code(String name) => matchReceiptName(cat, name)?.ingredient.code;

    test('abbreviated names', () {
      expect(code('Mleko UHT 3,2% 1L'), 'milk');
      expect(code('Pilos Mleko 2% 1l'), 'milk');
      expect(code('Banany luz'), 'banana');
      expect(code('Masło Ekstra 200g'), 'butter');
      expect(code('Jaja z wolnego wybiegu M 10szt'), 'eggs');
      expect(code('Pomid.kroj. 400g'), 'canned_tomatoes');
      expect(code('Ziemniaki luz'), 'potatoes');
      expect(code('Kasza gryczana 400g'), 'buckwheat');
      expect(code('Mleko bez laktozy 1L'), 'milk_lactose_free');
      expect(code('Masło orzechowe 350g'), 'peanut_butter');
    });

    test('non-food and unknown lines are not matched', () {
      expect(code('Torba papierowa'), isNull);
      expect(code('Baterie AA 4szt'), isNull);
    });

    test('a confirmed mapping is remembered', () {
      final butter = cat.ingredientsByCode['butter']!;
      final m = matchReceiptName(cat, 'MASL.EXTRA 82%', learned: {receiptKey('MASL.EXTRA 82%'): butter.id});
      expect(m?.ingredient.code, 'butter');
      expect(m?.learned, isTrue);
    });
  });

  group('receipt line → package price', () {
    final r = parseReceipt(biedronka);
    LinePrice? price(int i, String code) => linePrice(cat, r.lines[i], cat.ingredientsByCode[code]!);

    test('package size from the name, price per package after discount', () {
      final milk = price(0, 'milk')!;
      expect((milk.packageMilli, milk.packageCount, milk.priceGrosze, milk.guessed), (1000 * 1000, 2, 349, false));
      final butter = price(2, 'butter')!;
      expect((butter.packageMilli, butter.priceGrosze), (200 * 1000, 599));
      final eggs = price(3, 'eggs')!;
      expect((eggs.packageMilli, eggs.priceGrosze), (10 * 1000, 1299));
    });

    test('weighed goods sold per piece use the average piece weight', () {
      final bananas = price(1, 'banana')!; // 5,00 zł for 0,834 kg → 5,995 zł/kg; banana ≈ 120 g
      expect(bananas.packageMilli, 1000);
      expect(bananas.priceGrosze, 72);
      expect(bananas.guessed, isTrue);
    });

    test('weighed goods sold by weight become a 1 kg price', () {
      final l = parseReceipt(lidl).lines[1];
      final p = linePrice(cat, l, cat.ingredientsByCode['potatoes']!)!;
      expect((p.packageMilli, p.priceGrosze), (1000 * 1000, 259)); // (3,72 − 0,50) / 1,245 kg
    });
  });

  test('Carrefour layout: PTU prefix removed, OCR "iszt" read as 1 piece', () {
    final r = parseReceipt(carrefour, storeCodes: cat.storesByCode.keys.toSet());
    expect(r.storeCode, 'carrefour');
    expect(r.date, DateTime.utc(2025, 3, 29));
    expect(r.lines.map((l) => (l.name, l.qtyMilli, l.paidGrosze)), [
      ('PIELMIENI JANO 45', 1000, 1369),
      ('PARÓWKI BERLINKI', 1000, 1188),
      ('NAPÓJ 1,5L COCA', 1000, 879), // the lone 'C' is read as a PTU letter
    ]);
    expect(r.totalMatches, isTrue);
  });

  test('Tesseract slips: "fszt", "+" as multiplier, glued "zł", unreadable total, trailing junk', () {
    final r = parseReceipt('''
PARAGON FISKALNY
C_FASOLA HEINZ 4156 fszt*8,35= 8,35 d
B.BIO HERB.DN_25X2, -_ 1szt+13,59z 13,59 B ,
AAC ŻWIR SILIKONOW 1szt*15,99= 4: A
C_LUNCHEON HEAT KRA ć. fsztx6,55= 6,55
6_NAPÓJ COCA COLA 1 Iszts 1 AE 7,49Ą
SUMA PLN 51,97
''');
    expect(r.lines.map((l) => (l.name, l.qtyMilli, l.paidGrosze)), [
      ('FASOLA HEINZ 4156', 1000, 835),
      ('B.BIO HERB.DN_25X2', 1000, 1359),
      ('AAC ŻWIR SILIKONOW', 1000, 1599),
      ('LUNCHEON HEAT KRA ć', 1000, 655),
      ('6_NAPÓJ COCA COLA 1', 1000, 749),
    ]);
    expect(r.totalMatches, isTrue);
  });
}
