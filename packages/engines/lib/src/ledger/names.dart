/// Two names are the same when these are equal: without case, accents or extra
/// spaces (`LED-008`).
String foldName(String name) {
  final out = StringBuffer();
  for (final rune in name.toLowerCase().runes) {
    if (_isMark(rune)) continue;
    final char = String.fromCharCode(rune);
    out.write(_plain[char] ?? char);
  }
  return '$out'.trim().replaceAll(_spaces, ' ');
}

/// Accents written apart, and the vowel marks and the stroke of Arabic.
bool _isMark(int rune) =>
    (rune >= 0x300 && rune <= 0x36f) ||
    (rune >= 0x64b && rune <= 0x65f) ||
    rune == 0x670 ||
    rune == 0x640;

final _spaces = RegExp(r'\s+');

final Map<String, String> _plain = {
  for (final MapEntry(:key, :value) in _accented.entries)
    for (final accented in value.split('')) accented: key,
};

/// The Latin letters of Europe and Vietnam, and the Arabic letters that carry a
/// hamza or a madda, by the letter Unicode says is under the accent.
const _accented = {
  "'": '’', //
  'a': 'àáâãäåāăąǎǟǡǻȁȃȧḁạảấầẩẫậắằẳẵặ', //
  'ae': 'æ', //
  'b': 'ḃḅḇ', //
  'c': 'çćĉċčḉ', //
  'd': 'ðďđḋḍḏḑḓ', //
  'e': 'èéêëēĕėęěȅȇȩḕḗḙḛḝẹẻẽếềểễệ', //
  'f': 'ḟ', //
  'g': 'ĝğġģǧǵḡ', //
  'h': 'ĥħȟḣḥḧḩḫẖ', //
  'i': 'ìíîïĩīĭįıǐȉȋḭḯỉị', //
  'j': 'ĵǰ', //
  'k': 'ķǩḱḳḵ', //
  'l': 'ĺļľŀłḷḹḻḽ', //
  'm': 'ḿṁṃ', //
  'n': 'ñńņňŋǹṅṇṉṋ', //
  'o': 'òóôõöøōŏőơǒǫǭȍȏȫȭȯȱṍṏṑṓọỏốồổỗộớờởỡợ', //
  'oe': 'œ', //
  'p': 'ṕṗ', //
  'r': 'ŕŗřȑȓṙṛṝṟ', //
  's': 'śŝşšșṡṣṥṧṩ', //
  'ss': 'ß', //
  't': 'ţťŧțṫṭṯṱẗ', //
  'u': 'ùúûüũūŭůűųưǔǖǘǚǜȕȗṳṵṷṹṻụủứừửữự', //
  'v': 'ṽṿ', //
  'w': 'ŵẁẃẅẇẉẘ', //
  'x': 'ẋẍ', //
  'y': 'ýÿŷȳẏẙỳỵỷỹ', //
  'z': 'źżžẑẓẕ', //
  'æ': 'ǣǽ', //
  'ø': 'ǿ', //
  'ſ': 'ẛ', //
  'ʒ': 'ǯ', //
  'ا': 'آأإ', //
  'و': 'ؤ', //
  'ي': 'ئ', //
};
