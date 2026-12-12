/// Port of backend app/core/text.py::normalize — casefold + strip Polish/Russian diacritics.
const _map = {
  'ą': 'a',
  'ć': 'c',
  'ę': 'e',
  'ł': 'l',
  'ń': 'n',
  'ó': 'o',
  'ś': 's',
  'ź': 'z',
  'ż': 'z',
  'ё': 'е',
  'й': 'и',
  'ä': 'a',
  'ö': 'o',
  'ü': 'u',
  'é': 'e',
  'è': 'e',
  'á': 'a',
  'í': 'i',
  'ß': 'ss',
};

String normalizeText(String input) {
  final lower = input.toLowerCase();
  final buf = StringBuffer();
  for (final ch in lower.split('')) {
    final m = _map[ch] ?? ch;
    buf.write(RegExp(r'[\p{L}\p{N}\s%.,]', unicode: true).hasMatch(m) ? m : ' ');
  }
  return buf.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}
