/// Two names are the same when these are equal: without case, accents or extra
/// spaces (`LED-008`).
String foldName(String name) {
  final out = StringBuffer();
  for (final rune in name.toLowerCase().runes) {
    if (rune >= 0x300 && rune <= 0x36f) continue;
    final char = String.fromCharCode(rune);
    out.write(_plain[char] ?? char);
  }
  return '$out'.trim().replaceAll(_spaces, ' ');
}

final _spaces = RegExp(r'\s+');

final Map<String, String> _plain = {
  for (final MapEntry(:key, :value) in const {
    'a': 'àáâãäå', 'ae': 'æ', 'c': 'ç', 'e': 'èéêë', 'i': 'ìíîï', //
    'n': 'ñ', 'o': 'òóôõö', 'oe': 'œ', 'ss': 'ß', 'u': 'ùúûü', 'y': 'ýÿ',
    "'": '’',
  }.entries)
    for (final accented in value.split('')) accented: key,
};
