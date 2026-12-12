/// Money is integer grosze everywhere. Formatting never goes through floating point.
String formatPln(int? grosze, {String locale = 'pl'}) {
  if (grosze == null) return '—';
  final negative = grosze < 0;
  final g = grosze.abs();
  final zl = (g ~/ 100).toString();
  final buf = StringBuffer();
  for (var i = 0; i < zl.length; i++) {
    if (i > 0 && (zl.length - i) % 3 == 0) buf.write(' ');
    buf.write(zl[i]);
  }
  final sep = locale == 'en' ? '.' : ',';
  final cents = (g % 100).toString().padLeft(2, '0');
  return '${negative ? '-' : ''}$buf$sep$cents zł';
}

/// Quantity in a base unit (g, ml, pcs) to a friendly string: 1500 g → 1,5 kg.
String formatQuantity(num? qty, String? unit, {String locale = 'pl'}) {
  if (qty == null) return '?';
  String fmt(num v) {
    final s = v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(v < 10 ? 2 : 1);
    final trimmed = s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
    return locale == 'en' ? trimmed : trimmed.replaceAll('.', ',');
  }

  switch (unit) {
    case 'g':
      return qty >= 1000 ? '${fmt(qty / 1000)} kg' : '${fmt(qty)} g';
    case 'ml':
      return qty >= 1000 ? '${fmt(qty / 1000)} l' : '${fmt(qty)} ml';
    case 'pcs':
      return '${fmt(qty)} ${locale == 'en'
          ? 'pcs'
          : locale == 'ru'
          ? 'шт.'
          : 'szt.'}';
    default:
      return fmt(qty);
  }
}

num? parseNum(dynamic v) {
  if (v == null) return null;
  if (v is num) return v;
  return num.tryParse(v.toString());
}

/// User-typed amount ("3,49", "3.5", "12", "1 299,00") → grosze, without floating point. Null when invalid.
int? parsePlnInput(String input) {
  final s = input.replaceAll(RegExp(r'[\s zł]|zl|PLN', caseSensitive: false), '');
  final m = RegExp(r'^(\d{1,7})(?:[,.](\d{1,2}))?$').firstMatch(s);
  if (m == null) return null;
  return int.parse(m[1]!) * 100 + int.parse((m[2] ?? '').padRight(2, '0'));
}
