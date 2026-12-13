/// Polish fiscal receipt ("paragon fiskalny") parsing — pure Dart, runs on the device.
///
/// Input is OCR text (on-device ML Kit) or text pasted by the user. Nothing leaves the phone. The parser is
/// deliberately conservative: a line is an item only when it ends with a price (and usually a PTU letter), and
/// the user reviews every line before anything is saved (OCR makes mistakes; we never guess silently).
library;

import 'text.dart';

/// One OCR text line with its bounding box (image pixels).
class OcrBox {
  const OcrBox(this.text, this.left, this.top, this.right, this.bottom);
  final String text;
  final double left, top, right, bottom;
  double get cy => (top + bottom) / 2;
  double get height => bottom - top;
}

/// ML Kit returns names and prices of one receipt row as separate blocks; rebuild physical rows by vertical
/// position (boxes whose vertical centres are within half a line height), left to right.
List<String> rowsFromBoxes(List<OcrBox> boxes) {
  final sorted = [...boxes]..sort((a, b) => a.cy.compareTo(b.cy));
  final rows = <List<OcrBox>>[];
  for (final b in sorted) {
    if (b.text.trim().isEmpty) continue;
    final last = rows.isEmpty ? null : rows.last;
    if (last != null) {
      final cy = last.map((e) => e.cy).reduce((a, c) => a + c) / last.length;
      final h = last.map((e) => e.height).reduce((a, c) => a > c ? a : c);
      if ((b.cy - cy).abs() <= (h > b.height ? h : b.height) * 0.5) {
        last.add(b);
        continue;
      }
    }
    rows.add([b]);
  }
  return [for (final r in rows) (r..sort((a, b) => a.left.compareTo(b.left))).map((e) => e.text.trim()).join('  ')];
}

class ReceiptLine {
  ReceiptLine({
    required this.raw,
    required this.name,
    required this.qtyMilli,
    required this.totalGrosze,
    this.unitPriceGrosze,
    this.discountGrosze = 0,
  });
  final String raw;
  final String name;

  /// Quantity ×1000 (pieces, or kilograms for weighed goods).
  final int qtyMilli;
  final int? unitPriceGrosze;
  final int totalGrosze;
  int discountGrosze; // positive amount taken off this line ("Rabat")

  int get paidGrosze => totalGrosze - discountGrosze;
  bool get discounted => discountGrosze > 0;

  /// Weighed goods: fractional quantity or "luz"/"waga" in the name.
  bool get weighted =>
      qtyMilli % 1000 != 0 || RegExp(r'\b(luz|luzem|waga|wazon\w*|na wage)\b').hasMatch(normalizeText(name));
}

class ParsedReceipt {
  ParsedReceipt({this.storeCode, this.date, this.totalGrosze, required this.lines});
  final String? storeCode;
  final DateTime? date;
  final int? totalGrosze; // "SUMA PLN"
  final List<ReceiptLine> lines;

  int get linesSumGrosze => lines.fold(0, (s, l) => s + l.paidGrosze);

  /// The OCR'd items add up to the printed total (strong signal that nothing was misread or skipped).
  bool get totalMatches => totalGrosze != null && (totalGrosze! - linesSumGrosze).abs() <= 1;
}

// ------------------------------------------------------------------------------------------ money & text

/// "6,98" / "-2.00" / "6, 98" → grosze (integer; never floating point).
int? parseGrosze(String s) {
  final m = RegExp(r'^(-?)\s*(\d{1,6})\s*[,.]\s*(\d{2})$').firstMatch(s.trim());
  if (m == null) return null;
  final v = int.parse(m.group(2)!) * 100 + int.parse(m.group(3)!);
  return m.group(1) == '-' ? -v : v;
}

/// "2" / "0,834" / "1.5" → ×1000.
int? parseMilli(String s) {
  final m = RegExp(r'^(\d{1,4})(?:[,.](\d{1,3}))?$').firstMatch(s.trim());
  if (m == null) return null;
  final frac = (m.group(2) ?? '').padRight(3, '0');
  return int.parse(m.group(1)!) * 1000 + int.parse(frac);
}

const _storeKeys = <String, List<String>>{
  'biedronka': ['biedronka', 'jeronimo martins'],
  'lidl': ['lidl'],
  'kaufland': ['kaufland'],
  'auchan': ['auchan'],
  'carrefour': ['carrefour'],
  'dino': ['dino polska', 'dino'],
  'stokrotka': ['stokrotka'],
  'netto': ['netto'],
  'aldi': ['aldi'],
  'zabka': ['zabka'],
  'intermarche': ['intermarche', 'itm polska'],
  'leclerc': ['leclerc'],
};

String? detectStore(String text, {Set<String>? known}) {
  final norm = ' ${normalizeText(text)} ';
  for (final e in _storeKeys.entries) {
    if (known != null && !known.contains(e.key)) continue;
    if (e.value.any((k) => norm.contains(' $k ') || norm.contains(' $k.') || norm.contains('$k '))) return e.key;
  }
  return null;
}

DateTime? detectDate(String text) {
  final iso = RegExp(r'\b(20\d{2})[-./](\d{2})[-./](\d{2})\b').firstMatch(text);
  final pl = RegExp(r'\b(\d{2})[-./](\d{2})[-./](20\d{2})\b').firstMatch(text);
  DateTime? mk(int y, int m, int d) => (m >= 1 && m <= 12 && d >= 1 && d <= 31) ? DateTime.utc(y, m, d) : null;
  if (iso != null) return mk(int.parse(iso[1]!), int.parse(iso[2]!), int.parse(iso[3]!));
  if (pl != null) return mk(int.parse(pl[3]!), int.parse(pl[2]!), int.parse(pl[1]!));
  return null;
}

// ------------------------------------------------------------------------------------------ parser

const _price = r'(-?\d{1,6}\s?[,.]\s?\d{2})';
final _ptu = r'(?:\s*[A-G]\b|\s*[A-G]$)?';
// "<name>  [C]  2 x3,49  6,98C", "<name> 0,834 * 5,99 = 5,00 C", "<name> 1szt*3,49 3,49A"
final _itemQty = RegExp(
  '^(.*?)\\s*(?:\\b[A-G]\\s+)?(\\d{1,4}(?:[,.]\\d{1,3})?)\\s*(?:szt\\.?|kg|op\\.?)?\\s*[x×*X]\\s*$_price\\s*=?\\s*$_price$_ptu\\s*\$',
  caseSensitive: false,
);
// "<name>  3,49 A" (single item, PTU letter required to avoid catching other amounts)
final _itemSingle = RegExp('^(.*?\\D)\\s+$_price\\s*[A-G]\\s*\$');
final _discount = RegExp('$_price$_ptu\\s*\$');
final _discountWords = RegExp(
  r'\b(rabat\w*|opust\w*|upust\w*|obnizk\w*|promocj\w*|znizk\w*|kupon\w*|lidl plus|taniej)\b',
);
final _stopWords = RegExp(
  r'^(sprzedaz opodatk|sprzed\.? ?opod|sprzed\.|suma|podsuma|ptu|razem|do zaplaty|kwota|zaplacono|karta|gotowka|reszta|'
  r'podatek|sp\.? ?zw|rozliczenie|platnosc|wplacono)',
);
final _skipWords = RegExp(r'\b(nip|paragon fiskalny|nr wydr|kasjer|kasa|niefiskalny|kaucja|opakowanie zwrotne)\b');

// Weaker fallback when the line total is unreadable: "<name> 1szt*15,99= 4: A" (unit unit "szt/kg/op" required).
final _itemQtyLoose = RegExp(
  '^(.*?)\\s*(\\d{1,4}(?:[,.]\\d{1,3})?)\\s*(?:szt|kg|op)\\.?\\s*[x×*]\\s*$_price(?!\\d)',
  caseSensitive: false,
);

/// Typical OCR slips on receipts (ML Kit and Tesseract): "1szt" read as "iszt"/"lszt"/"|szt"/"fszt"/"Iszts",
/// "*" read as "+", "zł" glued to a price ("13,59z"), PTU letter with diacritics ("7,49Ą") and stray
/// punctuation at the end of the line.
String _fixOcr(String line) => line
    .replaceAllMapped(RegExp(r'(^|\s|\d)[iIl|!fFtT]\s*(szt|SZT)(?:s(?=\s|$))?'), (m) {
      final pre = m[1]!;
      return '${pre.isEmpty || pre.trim().isEmpty ? pre : '$pre '}1${m[2]}';
    })
    .replaceAllMapped(RegExp(r'(szt|kg)\.?\s*\+', caseSensitive: false), (m) => '${m[1]}*')
    .replaceAllMapped(RegExp(r'(\d[,.]\d{2})\s?z[łl]?(?=\s|$)'), (m) => m[1]!)
    .replaceAllMapped(RegExp(r'(\d[,.]\d{2}\s?)([ĄąĘęĆć])(?=\s|$)'), (m) {
      const plain = {'Ą': 'A', 'ą': 'A', 'Ę': 'E', 'ę': 'E', 'Ć': 'C', 'ć': 'C'};
      return '${m[1]}${plain[m[2]]}';
    })
    .replaceFirst(RegExp(r'[\s,;:_\-|]+$'), '');

/// Carrefour (and some other printers) put the PTU group before the name: "C_PIELMIENI JANO 45".
/// Others print it as a lone letter ("A Kubek SUP") or number lines ("a. Średnia Tortilla.").
String _cleanName(String name) => name
    .trim()
    .replaceFirst(RegExp(r'^[A-Ga-g](?:_|\.\s+|\s+)(?=\S{2})'), '')
    .replaceFirst(RegExp(r'\s+1?\s*szt\b.*$', caseSensitive: false), '')
    .replaceFirst(RegExp(r'[.\s,_\-]+$'), '')
    .trim();

ParsedReceipt parseReceipt(String text, {Set<String>? storeCodes}) {
  final rawLines = text
      .split(RegExp(r'\r?\n'))
      .map((l) => l.replaceAll('\t', ' ').replaceAll(RegExp(r' {2,}'), '  ').trim())
      .where((l) => l.isNotEmpty)
      .toList();
  final lines = <ReceiptLine>[];
  int? total;
  var started = false; // items come after "PARAGON FISKALNY" (if present)
  var ended = false;
  final hasHeader = rawLines.any((l) => normalizeText(l).contains('paragon fiskalny'));
  String? pendingName; // Lidl-style: name on one row, "2 * 3,29 6,58 C" on the next
  for (final raw in rawLines) {
    final line = _fixOcr(raw);
    final norm = normalizeText(line);
    if (norm.contains('paragon fiskalny')) {
      started = true;
      continue;
    }
    if (hasHeader && !started) continue;
    if (_stopWords.hasMatch(norm)) {
      if (RegExp(r'^suma\b(?! ptu)').hasMatch(norm) || norm.startsWith('do zaplaty') || norm.startsWith('razem')) {
        final m = RegExp('$_price\\s*(?:pln|zl)?\\s*\$', caseSensitive: false).firstMatch(line);
        total ??= m == null ? null : parseGrosze(m[1]!);
      }
      if (lines.isNotEmpty) ended = true;
      continue;
    }
    if (ended || _skipWords.hasMatch(norm)) continue;

    if (_discountWords.hasMatch(norm) && lines.isNotEmpty) {
      final m = _discount.firstMatch(line);
      final v = m == null ? null : parseGrosze(m[1]!);
      if (v != null && v != 0) {
        lines.last.discountGrosze += v.abs();
        continue;
      }
    }
    var m = _itemQty.firstMatch(line);
    if (m != null) {
      final qty = parseMilli(m[2]!);
      final unit = parseGrosze(m[3]!);
      final tot = parseGrosze(m[4]!);
      var name = m[1]!.trim();
      if (name.isEmpty && pendingName != null) name = pendingName;
      if (qty != null && qty > 0 && tot != null && tot > 0 && name.isNotEmpty) {
        lines.add(
          ReceiptLine(raw: raw, name: _cleanName(name), qtyMilli: qty, unitPriceGrosze: unit, totalGrosze: tot),
        );
        pendingName = null;
        continue;
      }
    }
    m = _itemSingle.firstMatch(line);
    if (m != null) {
      final tot = parseGrosze(m[2]!);
      if (tot != null && tot > 0) {
        lines.add(
          ReceiptLine(raw: raw, name: _cleanName(m[1]!), qtyMilli: 1000, unitPriceGrosze: tot, totalGrosze: tot),
        );
        pendingName = null;
        continue;
      }
    }
    m = _itemQtyLoose.firstMatch(line);
    if (m != null) {
      final qty = parseMilli(m[2]!);
      final unit = parseGrosze(m[3]!);
      var name = m[1]!.trim();
      if (name.isEmpty && pendingName != null) name = pendingName;
      if (qty != null && qty > 0 && unit != null && unit > 0 && name.isNotEmpty) {
        final tot = (qty * unit / 1000).round();
        lines.add(
          ReceiptLine(raw: raw, name: _cleanName(name), qtyMilli: qty, unitPriceGrosze: unit, totalGrosze: tot),
        );
        pendingName = null;
        continue;
      }
    }
    // A text-only row may be the name of the next row's item.
    pendingName = RegExp(r'\d+[,.]\d{2}').hasMatch(line) ? null : line;
  }
  return ParsedReceipt(
    storeCode: detectStore(rawLines.take(8).join('\n'), known: storeCodes) ?? detectStore(text, known: storeCodes),
    date: detectDate(text),
    totalGrosze: total,
    lines: lines,
  );
}

// ------------------------------------------------------------------------------------------ matching

const _noise = {
  'luz',
  'luzem',
  'waga',
  'szt',
  'op',
  'opak',
  'kg',
  'ml',
  'pet',
  'bio',
  'eko',
  'extra',
  'duzy',
  'mala',
  'maly',
  'duza',
  'promo',
  'pakiet',
  'the',
  'and',
  'with',
  'for',
};

List<String> _tokens(String s) =>
    normalizeText(s)
        .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
        .where((t) => t.length >= 3 && !RegExp(r'\d').hasMatch(t) && !_noise.contains(t))
        .toList();

bool _tokMatch(String r, String a) {
  if (a.startsWith(r) || (a.length >= 4 && r.startsWith(a))) return true;
  var i = 0;
  while (i < r.length && i < a.length && r[i] == a[i]) {
    i++;
  }
  return i >= 5;
}

/// Package size printed in the product name ("1L", "500 g", "10szt") → (base unit, quantity ×1000).
(String, int)? parseSize(String name) {
  final m = RegExp(r'(\d+(?:[,.]\d+)?)\s*(kg|g|ml|l|szt|pcs)\b', caseSensitive: false).firstMatch(name);
  if (m == null) return null;
  final q = parseMilli(m[1]!.length > 8 ? '0' : m[1]!);
  if (q == null || q == 0) return null;
  return switch (m[2]!.toLowerCase()) {
    'kg' => ('g', q * 1000),
    'g' => ('g', q),
    'l' => ('ml', q * 1000),
    'ml' => ('ml', q),
    _ => ('pcs', q),
  };
}

/// Key under which a user's confirmed mapping is remembered (same receipt text → same ingredient next time).
String receiptKey(String name) => _tokens(name).join(' ');

/// Score of an alias against the receipt words: every alias word must be found. Counts the letters that actually
/// match (an abbreviation "HERB" matches "herbata" and "herbatniki" equally) minus a small penalty for the
/// letters the receipt did not show, so the closest word wins; +50 when the receipt starts with the alias.
int _aliasScore(List<String> rt, String alias) {
  final at = _tokens(alias);
  if (at.isEmpty) return 0;
  var score = 0;
  for (final a in at) {
    var best = -1;
    for (final r in rt) {
      if (!_tokMatch(r, a)) continue;
      final common = r.length < a.length ? r.length : a.length;
      final s = common * 10 - (a.length - r.length).abs();
      if (s > best) best = s;
    }
    if (best < 0) return 0;
    score += best;
  }
  return score + (_tokMatch(rt.first, at.first) ? 50 : 0);
}

/// Search text suggested for a receipt name: its significant words ("C_PARÓWKI BERLINKI 250G" → "parowki berlinki").
String receiptSearchText(String name) => _tokens(name).take(3).join(' ');

/// Seller name from the receipt header, for shops that are not a known chain ("ABA ASTANA SP. Z O.O." →
/// "ABA ASTANA"). The first lines with letters that are not an address, tax id or document number.
String? detectMerchantName(String text) {
  final lines = text.split(RegExp(r'\r?\n')).map((l) => l.trim()).where((l) => l.isNotEmpty).take(8);
  for (final l in lines) {
    final n = normalizeText(l);
    if (n.contains('paragon')) break;
    if (RegExp(r'\b(nip|bdo|tel|ul|al|pl|nr)\b|\d{2}-\d{3}|^\d').hasMatch(n)) continue;
    if (!RegExp(r'\p{L}{3}', unicode: true).hasMatch(l)) continue;
    final name = l
        .replaceAll(
          RegExp(r'\b(sp\.?\s*z\s*o\.?\s*o\.?|sp\.?\s*k\.?|s\.?\s*a\.?|sp\.?\s*j\.?)\s*$', caseSensitive: false),
          '',
        )
        .replaceAll(RegExp(r'[#*]+'), '')
        .trim();
    if (name.length >= 3) return name;
  }
  return null;
}

/// Public alias score (see [_aliasScore]) for product matching outside this file.
int aliasScore(String receiptName, String alias) {
  final rt = _tokens(receiptName);
  return rt.isEmpty ? 0 : _aliasScore(rt, alias);
}

/// The first receipt word starts the alias (a confident match, pre-selected for saving).
bool aliasLeads(String receiptName, String alias) {
  final rt = _tokens(receiptName), at = _tokens(alias);
  return rt.isNotEmpty && at.isNotEmpty && _tokMatch(rt.first, at.first);
}
