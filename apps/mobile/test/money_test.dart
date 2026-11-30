import 'package:dobry_koszyk/core/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats grosze as PLN without floating point', () {
    expect(formatPln(0), '0,00 zł');
    expect(formatPln(5), '0,05 zł');
    expect(formatPln(123456), '1 234,56 zł');
    expect(formatPln(-999), '-9,99 zł');
    expect(formatPln(1999, locale: 'en'), '19.99 zł');
    expect(formatPln(null), '—');
  });

  test('formats quantities with friendly units', () {
    expect(formatQuantity(1500, 'g'), '1,5 kg');
    expect(formatQuantity(250, 'g'), '250 g');
    expect(formatQuantity(1000, 'ml', locale: 'en'), '1 l');
    expect(formatQuantity(0.5, 'pcs'), '0,5 szt.');
    expect(formatQuantity(2, 'pcs', locale: 'ru'), '2 шт.');
    expect(formatQuantity(null, 'g'), '?');
  });

  test('parses typed amounts into grosze without floating point', () {
    expect(parsePlnInput('3,49'), 349);
    expect(parsePlnInput('3.5'), 350);
    expect(parsePlnInput('12'), 1200);
    expect(parsePlnInput('1 299,00 zł'), 129900);
    expect(parsePlnInput('0,1'), 10);
    expect(parsePlnInput('abc'), isNull);
    expect(parsePlnInput('3,499'), isNull);
  });
}
