/// The names of the things bought, as a reader of photos gives them, put right
/// where a letter cannot be what was printed (`ENG-025`, rule 16). Whatever
/// could be a name stays as it was read: the user corrects it.
library;

/// [read] without the signs that no name holds there.
///
/// A sign between two letters is the letter that it looks like; an open bracket
/// at the very start, never closed, is a C; a figure zero between two letters
/// of a word without any other figure is an O.
String repairedName(String read) {
  var name = read.replaceAll('_', ' ').replaceAll(_spaces, ' ').trim();
  if (!name.contains(')')) {
    name = name
        .replaceAllMapped(_bracketInCapitals, (it) => '${it[1]}I')
        .replaceFirstMapped(_bracketFirst, (it) => 'C${it[1]}');
  }
  if (!name.contains('[')) {
    name = name
        .replaceAll('l]', 'l')
        .replaceAllMapped(_hookInSmall, (it) => '${it[1]}l');
  }
  name = name
      .replaceAllMapped(_barInCapitals, (it) => '${it[1]}I')
      .replaceAllMapped(_barInSmall, (it) => '${it[1]}l')
      .replaceAllMapped(_word, (it) => _wordRight(it[0]!));
  final bare = name
      .replaceFirst(_signsFirst, '')
      .replaceFirst(_signsLast, '')
      .replaceFirst(_sp95e10, 'SP95-E10');
  return bare.isEmpty ? read.trim() : bare;
}

/// The name of a fuel: "SF98", "SP9B" and "spBSE10" are no other ones.
String repairedFuel(String read) =>
    repairedName(read).replaceFirst(_sp98, 'SP98').replaceFirst(_sp95, 'SP95');

/// [names] without the numbers of the articles, when a column of them stands
/// before the names: then what stands there in another line is a number too,
/// read badly. "1664 BLONDE" keeps its own among names without one.
List<String> withoutCodes(List<String> names) {
  final before = [for (final name in names) ?_before.firstMatch(name)?[1]];
  // A word, a mark ("CRF") or a count ("6 OEUFS", "1,5L EAU") may be first in
  // many names, the mark again and again: a longer number or a sign is first
  // in few.
  final worn = before
      .where((it) => !_isWord(it) && !_few.hasMatch(it))
      .where(
        (it) =>
            _number.hasMatch(it) ||
            before.where((other) => _first(other) == _first(it)).length == 1,
      )
      .length;
  if (worn < _fewest ||
      worn * 3 < names.length ||
      before.length * 2 < names.length) {
    return names;
  }
  return [for (final name in names) name.replaceFirst(_before, '')];
}

const _fewest = 4;

/// "T-SHIRT" of "T-SHIRT XL": what follows a mark changes, and it does not.
String _first(String before) => before.split(_spaces).first;

bool _isWord(String bit) =>
    _dashed.hasMatch(_first(bit)) ||
    !_noWord.hasMatch(bit) && _vowel.hasMatch(bit) && !_mixed.hasMatch(bit);

String _wordRight(String word) {
  var right = word;
  final figures = _figure.allMatches(word).length;
  if (figures == 1) {
    right = right.replaceFirstMapped(_zeroInside, (it) => '${it[1]}O');
  }
  if (right.contains('Î') && !_withHat.hasMatch(right)) {
    right = right.replaceAll('Î', 'I');
  }
  return right;
}

final _spaces = RegExp(r'\s+');
final _word = RegExp(r'[\p{L}\p{N}]+', unicode: true);
final _figure = RegExp(r'\d');

/// Between two words, as in "RIZ(BIO", it is a bracket that was cut.
final _bracketInCapitals = RegExp(
  r'(?<!\p{Lu}{2}(?=\p{Lu}[(\[][\p{Lu}\p{N}]{2}))(\p{Lu})[(\[](?=\p{Lu})',
  unicode: true,
);

/// What may follow a C: "(BIO" is a bracket.
final _bracketFirst = RegExp(
  r'^\(([HhLlRrAaOoUuEeIiŒœ])(?=\p{L}{2})',
  unicode: true,
);
final _hookInSmall = RegExp(r'(\p{Ll})\](?![\p{Lu}\p{N}])', unicode: true);
final _barInCapitals = RegExp(r'(\p{Lu})\|(?=\p{Lu})', unicode: true);
final _barInSmall = RegExp(r'(\p{Ll})\|(?=\p{Ll})', unicode: true);
final _zeroInside = RegExp(r'(\p{Lu})0(?=\p{Lu})', unicode: true);

/// French has an I with a hat after another vowel, at the start of an island,
/// and in a few words.
final _withHat = RegExp(
  '[AOU]Î|^ÎL|^(?:DÎN|GÎT|ABÎM|CÎM|DÎM|NÎM|ÉPÎT|EPÎT|FRAÎ|TRAÎ|RÔTÎ)',
);
final _signsFirst = RegExp(
  r'^[\s\\|<>~=*;:,.«»"”“‘’°\]})/-]+(?=[\p{L}\p{N}(])',
  unicode: true,
);

/// "90°" keeps its own.
final _signsLast = RegExp(r'(?:[\s\\|<>~=*;:«»"”“‘\[{(/-]|(?<!\d)°)+$');

/// What stands before a name: a number, or one or two bits that are no word.
/// "7 UP" keeps its figure, and "hocolat dessert" its word.
final _before = RegExp(
  r'^((?:(?!\p{Lu}\p{Ll}{2}|\S*\p{Ll}{5}|(?:le|la|les)\s|\p{Ll}+\s+(?!\p{Lu}|\P{L}))\S{1,8}\s+)'
  r'{1,2}?)(?=[\p{L}\p{N}]*\p{L}{3}|\()',
  unicode: true,
);

/// The number of an article. One of three or four figures after a longer bit is
/// a count: "LOT 100 SACS".
final _number = RegExp(r'^(?:\S{1,2}\s+)?#?\d{3,}\s|\s#?\d{5,}\s');

/// "T-SHIRT", "4-PACK" and "2-EN-1": words with a dash, not "AB-1234".
final _dashed = RegExp(
  r'^(?!\S*\d{3})(?=\S*(?<!\p{L})(?=\p{L}{3})(?=\p{L}*[AEIOUYÀ-Ý])|\d-EN-\d)'
  r'[\p{L}\p{N}]+(?:-[\p{L}\p{N}]+)+$',
  unicode: true,
  caseSensitive: false,
);
final _few = RegExp(
  r'^(?:\d{1,2}|[x×]\s?\d{1,3}|\d{1,3}\s?[x×]|\d{1,3}(?:[.,]\d{1,2})?\s?%'
  r'|\d{1,2}\s?[x×]\s?\d{1,4}'
  r'|(?:\d{1,2}\s?[x×]\s?)?\d{1,4}(?:[.,]\d{1,3})?\s?(?:k?gr?|[mc]?l))\s+$',
  caseSensitive: false,
);
final _noWord = RegExp(r'[^\p{L}\s.]', unicode: true);
final _vowel = RegExp('[AEIOUYaeiouyÀ-ÿ]');
final _mixed = RegExp(r'\p{Ll}\p{Lu}|\p{Lu}{2}\p{Ll}', unicode: true);
final _sp95e10 = RegExp(
  r'^(?!SP95[\s-]?E10$)(?:\S{1,3}\s)?S[PF]{1,2}[9BGQ]?[5S]?[\s-]?E1[0O]$',
  caseSensitive: false,
);
final _sp98 = RegExp(
  r'^(?:\S{1,3}\s)?S[PF]{1,2}\s?O?[9GQO]O?[8B]8?\b',
  caseSensitive: false,
);
final _sp95 = RegExp(
  r'^(?:\S{1,3}\s)?S[PF]{1,2}\s?[9GQ][5S]\b',
  caseSensitive: false,
);
