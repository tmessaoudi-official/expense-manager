/// The name of the shop, told by several things that a receipt prints
/// (`ENG-025`, rule 9): a name that looks like none is given by no one.
library;

import 'package:engines/src/ledger/names.dart';
import 'package:engines/src/receipts/receipt_words.dart';

/// What tells a shop from every other, on all of its receipts.
typedef ShopKey = ({ShopKeyKind kind, String digits});

enum ShopKeyKind {
  /// The number of the company and of this shop of it: a SIRET.
  company,
  phone,
}

/// A well known shop that [line] names. Null when it names none, or may speak
/// of something else: where a small shop stands, a card of another one.
///
/// [isHead] is for the first lines, where a shop says its name.
String? bigShopIn(String line, {required bool isHead}) {
  final folded = _folded(line);
  final plain = _spelt(line);
  for (final (name, forms) in _shops) {
    for (final form in forms) {
      if (_says(folded, form, isHead: isHead, plain: plain)) return name;
    }
  }
  return null;
}

/// The well known shop whose web address this is: "leroymerlin".
String? bigShopAt(String site) {
  final folded = _folded(site).replaceAll(' ', '');
  for (final (name, forms) in [..._shops, ..._wordShops]) {
    if (forms.any((form) => form.replaceAll(' ', '') == folded)) return name;
  }
  return null;
}

/// The same for a name that is a word, or the name of a person: nothing else
/// stands in the line.
String? wordShopIn(String line) {
  final folded = _folded(line);
  return _wordShops
      .where((it) => it.$2.contains(folded))
      .map((it) => it.$1)
      .firstOrNull;
}

/// The letters and the figures of [text], each as it is.
/// A sign that a reader gives for an I as for an L is a 1.
String _spelt(String text) =>
    foldName(text.replaceAll(RegExp(r'(?<=[A-Z])[l\]|!](?=[A-Z\s]|$)'), '1'))
        .toUpperCase()
        .replaceAll(RegExp('[^A-Z0-9]+'), ' ')
        .trim();

bool _isSpelt(String plain, String name) => [
  'I',
  'L',
  '1',
].any((letter) => _placeOf(plain.replaceAll('1', letter), name) != null);

/// The short names as they are written, by what [_folded] makes of them.
final Map<String, String> _shortNames = {
  for (final MapEntry(key: name, value: forms) in bigShops.entries)
    for (final form in [name, ...forms])
      if (_folded(form).length < 8) _folded(form): _spelt(form),
};

/// Letters that a reader takes for each other are one here.
String _folded(String text) =>
    foldName(text)
        .toUpperCase()
        .replaceAll(RegExp(r'(?<=[A-Z])[\]|!](?=[A-Z\s]|$)'), 'I')
        .replaceAll(RegExp('(?<=[A-Z])1|1(?=[A-Z])|L'), 'I')
        .replaceAll(RegExp('(?<=[A-Z])0(?=[A-Z])'), 'O')
        .replaceAll(RegExp('[^A-Z0-9]+'), ' ')
        .trim();

final List<(String, List<String>)> _shops = _foldedForms(bigShops);
final List<(String, List<String>)> _wordShops = _foldedForms(shopsThatAreWords);

List<(String, List<String>)> _foldedForms(Map<String, List<String>> some) => [
  for (final MapEntry(key: name, value: forms) in some.entries)
    (
      name,
      [
        for (final form in [name, ...forms]) _folded(form),
      ],
    ),
];

bool _says(
  String line,
  String form, {
  required bool isHead,
  required String plain,
}) {
  final at = _placeOf(line, form);
  if (at == null) return false;
  final before = line.substring(0, at.start).trim();
  final after = line.substring(at.end).trim();
  if (_elsewhere.hasMatch(' $before ') || _ofAnother.hasMatch(after)) {
    return false;
  }
  final isFirst = before.length <= 1 || _oneSign.hasMatch(before);
  final isLast = after.length <= 1 || _oneSign.hasMatch(after);
  if (isFirst && (isLast || _figures.hasMatch(after))) return true;
  // "AIDI COIFFURE" is not the shop of a name that is nearly this one.
  final short = _shortNames[form];
  if (isFirst && isHead && (short == null || _isSpelt(plain, short))) {
    return true;
  }
  return isFirst && _ownAfter.hasMatch(after) ||
      _ownBefore.hasMatch(before) ||
      _ownAfter.hasMatch(after) && _ownWith.hasMatch(before);
}

/// "GALERIE AUCHAN": where a small shop stands, beside a known one.
bool isBesideAnother(String line) {
  final words = _folded(line);
  return [..._shops, ..._wordShops].any((shop) {
    return shop.$2.any((form) {
      final at = _placeOf(words, form);
      return at != null &&
          _elsewhere.hasMatch(' ${words.substring(0, at.start)} ');
    });
  });
}

/// Where [form] stands in [line], as words of their own. A long name may have
/// one letter or two read as others.
({int start, int end})? _placeOf(String line, String form) {
  final letters = form.replaceAll(' ', '').length;
  final allowed = letters < 8 ? 0 : (letters < 12 ? 1 : 2);
  for (var start = 0; start + form.length <= line.length; start++) {
    if (start > 0 && line[start - 1] != ' ') continue;
    final end = start + form.length;
    if (end < line.length && line[end] != ' ') continue;
    var wrong = 0;
    for (var at = 0; at < form.length && wrong <= allowed; at++) {
      if (line[start + at] != form[at]) {
        // A space is never a letter.
        wrong += form[at] == ' ' || line[start + at] == ' ' ? allowed + 1 : 1;
      }
    }
    if (wrong <= allowed) return (start: start, end: end);
  }
  return null;
}

/// One or two signs at the edge of the paper.
final _oneSign = RegExp(r'^[A-Z0-9]{0,2}$');
final _figures = RegExp(r'^\d+$');

/// "CARREFOUR DES SAVEURS" is a shop of its own.
final _ofAnother = RegExp(r'^(?:DE|DU|DES|D|ET)\b');

const _sayItself = [
  'VOTRE MAGASIN', 'VOTRE HYPERMARCHE', 'VOTRE SUPERMARCHE', 'LE CLUB', //
  'BIENVENUE CHEZ', 'VISITE CHEZ', 'CONFIANCE A', 'A BIENTOT CHEZ',
];
const _sayAnother = [
  'CENTRE', 'CCIAL', 'CC', 'C C', 'GALERIE', 'GALERIES', 'MALL', //
  'PARKING', 'ZONE', 'ZAC', 'FACE', 'PRES', 'CADEAU', 'RELAIS', 'DRIVE', 'NOUS',
];

/// Written with the letters of [_folded]: an L is an I there.
final _ownAfter = RegExp('^(?:${_plain(['PLUS', 'VOUS', 'REMERCIE'])})\\b');
final _ownBefore = RegExp('(?:${_plain(_sayItself)})\$');
final _ownWith = RegExp(
  '(?:^| )(?:${_plain(['AVEC', 'REDUCTION', 'OFFRES'])})\$',
);

/// Where a small shop stands, and what another one sells or takes.
final _elsewhere = RegExp(' (?:${_plain(_sayAnother)}) ');

String _plain(List<String> words) => words.map(_folded).join('|');

/// [line] without what the edge of the paper, or a form of company, adds to it.
String cleanShop(String line) => line
    .replaceFirst(_till, '')
    .replaceFirst(_edgeFirst, '')
    .replaceFirst(_edgeLast, '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// "BELMARCHE - Caisse 02".
final _till = RegExp(r'\s+(?:-\s*)?CAISSE\W*\d*$', caseSensitive: false);

final _edgeFirst = RegExp(r'^[^\p{L}\p{N}]+', unicode: true);

/// "LE JARDIN /", "LE JARDIN Î", "LE JARDIN 4": a sign that stands apart.
final _edgeLast = RegExp(
  r"(?:\s+(?:[^\p{L}\p{N}]+|(?![A-Z])[\p{L}\p{N}](?!\S))|[^\p{L}\p{N}).!'’]+)+$",
  unicode: true,
);

/// "SARL LE JARDIN", "LE JARDIN S.A.R.L.": the name without the form.
String withoutForm(String line) => cleanShop(
  line.replaceAll(_form, ' ').replaceAll(RegExp(r'\s+'), ' ').trim(),
);
final _form = RegExp(
  r'(?<![^\s])(?:SASU?|S\.A\.S\.?U?\.?|SARL|S\.A\.R\.L\.?|EURL|E\.U\.R\.L\.?|'
  r'SNC|S\.N\.C\.?|SUARL|S\.U\.A\.R\.L\.?|STE|S\.A\.)(?!\S)',
  caseSensitive: false,
);

/// Whether [name] could stand over a door. Bits of words that a reader made of
/// a drawing do not.
bool looksLikeName(String name) {
  final words = [
    for (final word in name.split(' '))
      if (word.isNotEmpty) word,
  ];
  final letters = _letters.allMatches(name).length;
  if (words.isEmpty || letters < 3) return false;
  if (_neverInName.hasMatch(name)) return false;
  final capitals = foldName(name).toUpperCase();
  if (_noShop.hasMatch(capitals)) return false;
  final parts = [
    for (final word in words)
      for (final part in word.split(_between))
        if (part.isNotEmpty) part,
  ];
  // "VE: Oissapinte", "se ’A Les Bois".
  if (words.length > 1 && _noFirst.hasMatch(words.first)) return false;
  var short = 0;
  for (final part in parts) {
    final plain = foldName(part).toUpperCase();
    if (!_letters.hasMatch(part)) continue;
    // "Oi5sa", "fFotal": figures and capitals inside a word.
    if (_figureInside.hasMatch(plain) || _mixed.hasMatch(part)) return false;
    if (plain.length > 2 && !_vowel.hasMatch(plain)) {
      if (plain.length > 5 || words.length > 2) return false;
    }
    if (_threeAlike.hasMatch(plain)) return false;
    if (plain.length < 3 && !_smallWords.contains(plain)) short++;
  }
  return short == 0 || short * 2 < parts.length;
}

final _noFirst = RegExp(r':$|^\p{Ll}{1,3}$', unicode: true);
final _letters = RegExp(r'\p{L}', unicode: true);
final _between = RegExp("['’.&+/-]");
final _vowel = RegExp('[AEIOUYŒÆ]');
final _mixed = RegExp(
  r'\p{Ll}\p{Lu}|^\p{Lu}{2,}\p{Ll}|^\p{Ll}\p{Lu}',
  unicode: true,
);
final _figureInside = RegExp('[A-Z][0-9]+[A-Z]');
final _threeAlike = RegExp(r'([A-Z])\1\1');
final _neverInName = RegExp(r'[\\|<>{}\[\]()~$=_£«»;"”“#]');

/// A country, the title of a paper, the head of a table.
final _noShop = RegExp(
  r'^(?:REPUBLIQUE )?(?:FRANCE|FRANCAISE|TUNISIE|TUNISIENNE)$|'
  r'\b(?:INVOICE|RECEIPT|RECU|FACTURE|FACTURETTE|TICKET|SIMPLIFIE[DE]?|'
  'DUPLICATA|COPIE|QTE|DESIGNATION|LIBELLE|MONTANT|ARTICLES?|PRIX|BIENVENUE|'
  r'BONJOUR|MERCI|POMPE|TEL|TELEPHONE|FAX|SIRET|SIREN|RCS|NAF|APE|CAPITAL)\b',
);
final Set<String> _smallWords =
    'LE LA DE DU AU ET EN UN D L A O ST IL MA MY GO CO BY OF IN ON ZE SA E '
            'H M C X S N U Z OR BO DO IT UP AL EL DR J II NY BD TV PC CE NO'
        .split(' ')
        .toSet();

/// Two lines name the same shop: a word of four letters or more is in both, one
/// letter of which may be misread, and it is no word that many shops have.
bool isSameShop(String one, String other) {
  final (mine, theirs) = (_ownWords(one), _ownWords(other));
  return mine.any((word) => theirs.any((it) => _isNear(word, it)));
}

List<String> _ownWords(String name) => [
  for (final word in foldName(name).toUpperCase().split(RegExp('[^A-Z]+')))
    if (word.length >= 4 && !commonShopWords.contains(word)) word,
];

bool _isNear(String one, String other) {
  if (one.length != other.length) return false;
  var wrong = 0;
  for (var at = 0; at < one.length; at++) {
    if (one[at] != other[at]) wrong++;
  }
  return wrong <= (one.length >= 5 ? 1 : 0);
}

/// What tells the shop from every other: the number of its company, or its
/// telephone. The first one is the surest.
List<ShopKey> shopKeysOf(List<String> lines) {
  final keys = <ShopKey>{};
  for (final line in lines) {
    final words = foldName(line).toUpperCase();
    if (!words.contains('SIREN') && !_ofBuyer.hasMatch(words)) {
      for (final match in _siret.allMatches(words)) {
        final digits = match[0]!.replaceAll(_notDigit, '');
        if (_isSiret(digits)) keys.add((kind: .company, digits: digits));
      }
    }
  }
  for (final line in lines) {
    final words = foldName(line).toUpperCase();
    if (!_phoneWord.hasMatch(words) || _otherPhone.hasMatch(words)) continue;
    for (final match in _phone.allMatches(words)) {
      final digits = match[0]!.replaceAll(_notDigit, '');
      final own = digits.startsWith('33') && digits.length == 11
          ? '0${digits.substring(2)}'
          : digits.startsWith('216') && digits.length == 11
          ? digits.substring(3)
          : digits;
      if (_isPhone(own)) keys.add((kind: .phone, digits: own));
    }
  }
  return keys.toList();
}

final _notDigit = RegExp('[^0-9]');
final _siret = RegExp(r'(?<!\d)\d{3}[ .]?\d{3}[ .]?\d{3}[ .]?\d{5}(?!\d)');
final _phoneWord = RegExp(r'\bT[EÉ]L|\bPHONE|\bTLF|\bAPPEL');

final _ofBuyer = RegExp(r'\bCLIENTE?S?\b');

/// Of who bought, and of the service of the whole chain.
final _otherPhone = RegExp(r'\b(?:CLIENTE?S?|FAX|SERVICE|CONSO\w*)\b');
final _phone = RegExp(
  r'(?<!\d)(?:\+?(?:33|216)[ .]?)?\d{1,2}(?:[ .-]?\d{2,3}){2,4}(?!\d)',
);

/// Of a shop, and of no service that a whole chain shares.
bool _isPhone(String digits) =>
    RegExp(r'^0[1-5679]\d{8}$').hasMatch(digits) &&
        !RegExp('^09(?:69|70)').hasMatch(digits) ||
    RegExp(r'^[2-579]\d{7}$').hasMatch(digits);

/// Its last figure is made of the others, so that one that was read badly is
/// not taken for the number of another company.
bool _isSiret(String digits) {
  var sum = 0;
  for (var at = 0; at < digits.length; at++) {
    final figure = int.parse(digits[at]) * (at.isEven ? 2 : 1);
    sum += figure > 9 ? figure - 9 : figure;
  }
  return sum % 10 == 0 && !RegExp(r'^0+$').hasMatch(digits);
}
