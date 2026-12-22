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

/// Accents written apart, the vowel marks and the stroke of Arabic, and the
/// marks of direction, which nobody sees.
bool _isMark(int rune) =>
    (rune >= 0x200b && rune <= 0x200f) ||
    (rune >= 0x202a && rune <= 0x202e) ||
    (rune >= 0x2066 && rune <= 0x2069) ||
    rune == 0xfeff ||
    (rune >= 0x300 && rune <= 0x36f) ||
    (rune >= 0x64b && rune <= 0x65f) ||
    rune == 0x670 ||
    rune == 0x640;

final _spaces = RegExp(r'\s+');

final Map<String, String> _plain = {
  for (final MapEntry(:key, :value) in _accented.entries)
    for (final accented in value.split('')) accented: key,
};

/// The Latin letters of Europe and Vietnam, the Greek and Cyrillic letters with
/// an accent, and the Arabic letters that carry a hamza, a madda or a wasla, by
/// the letter Unicode says is under the accent.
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
  'α': 'ά', //
  'ε': 'έ', //
  'η': 'ή', //
  'ι': 'ίϊΐ', //
  'ο': 'ό', //
  'σ': 'ς', //
  'υ': 'ύϋΰ', //
  'ω': 'ώ', //
  'г': 'ѓ', //
  'е': 'ёѐ', //
  'и': 'йѝ', //
  'к': 'ќ', //
  'у': 'ў', //
  'і': 'ї', //
  'ا': 'آأإٱ', //
  'و': 'ؤ', //
  'ي': 'ئ', //
};
