import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/currency_table.dart';

/// What a word beside a number says about it.
enum WordKind {
  /// Names the currency: "DT", "euros", "CHF".
  currency,

  /// Counts its small unit: "millimes", "cts".
  minorUnit,

  /// Joins the two parts of an amount: "3 euros et 50 centimes".
  joiner,

  /// Changes the size of the number: "mille", "k". Such an amount is not read
  /// at all.
  scale,

  /// Adds a part of one: "et demi". Not read either, but "1 demi 4 €" is a
  /// beer.
  fraction,
}

/// A word of [currencyWordAt], ending before [end].
final class CurrencyWord {
  const new(
    this.end,
    this.kind, {
    this.currency,
    this.isCertain = true,
    this.leads = true,
    this.follows = true,
    this.isPrefix = false,
    this.isShared = false,
    this.minorPlaces = 0,
  });

  final int end;
  final WordKind kind;

  /// Null for a word shared by several currencies, none of them in use:
  /// "dirhams" in an account in euros.
  final Currency? currency;

  /// False when the word may mean something else: the amount is then ambiguous.
  final bool isCertain;

  /// Whether it counts before its number, and after it.
  final bool leads;
  final bool follows;

  /// Often written before its number, as "EUR 45" or "$45".
  final bool isPrefix;

  /// The word of several currencies, which the next word may tell apart:
  /// "dinars algérien".
  final bool isShared;

  /// Decimals of the currency whose small unit this is.
  final int minorPlaces;
}

/// Letters compared without case or accents. The hamza stays: it is all that
/// tells the Jordanian dinar from the Emirati dirham. The text keeps its
/// length, so a position in one is a position in the other.
String foldForWords(String text) {
  final out = StringBuffer();
  for (final unit in text.codeUnits) {
    final char = String.fromCharCode(unit).toLowerCase();
    out.write(_plain[char] ?? (char.length == 1 ? char : ' '));
  }
  return out.toString();
}

const _plain = {
  'à': 'a', 'â': 'a', 'ä': 'a', 'ç': 'c', 'é': 'e', 'è': 'e', 'ê': 'e', //
  'ë': 'e', 'î': 'i', 'ï': 'i', 'ô': 'o', 'ö': 'o', 'ù': 'u', 'û': 'u',
  'ü': 'u', 'ى': 'ي',
};

bool _isMark(int unit) =>
    unit == 0x640 ||
    unit == 0x670 ||
    (unit >= 0x64b && unit <= 0x652) ||
    (unit >= 0x300 && unit <= 0x36f);

final _letter = RegExp(r'[\p{L}\p{M}]', unicode: true);
final _space = RegExp(r'\s');
final _code = RegExp('[a-z]{3}');
final _shopSign = RegExp("\\s*&|['\u2019]");

/// Codes that need no second thought in the two countries of the app.
const _knownCodes = {'EUR', 'TND', 'USD', 'GBP', 'CHF'};

/// Codes that are also words of a receipt or a brand: "MUR", "PEN", "SAR LE".
const _alsoWords = {
  'ALL', 'AMD', 'ANG', 'ARS', 'BAM', 'BIF', 'BOB', 'BSD', 'CHE', 'COP', //
  'COU', 'CUP', 'ERN', 'GEL', 'GIP', 'ILS', 'INR', 'KES', 'LAK', 'MAD',
  'MOP', 'MUR', 'NIO', 'NOK', 'PEN', 'PHP', 'RON', 'SAR', 'SOS', 'TOP',
  'TRY', 'VES',
};

const _dollars = {
  'USD', 'CAD', 'AUD', 'NZD', 'HKD', 'SGD', 'TWD', 'JMD', 'TTD', 'BBD', //
  'BSD', 'BZD', 'BMD', 'BND', 'FJD', 'GYD', 'KYD', 'LRD', 'NAD', 'SBD',
  'SRD', 'XCD',
};

/// Words of several currencies: the one used when none of them is in use, or
/// null when there is no usual one, and all that share the word.
const Map<String, (String?, Set<String>)> _shared = {
  'dinar': (
    'TND',
    {'TND', 'DZD', 'LYD', 'KWD', 'BHD', 'IQD', 'JOD', 'RSD', 'MKD'},
  ),
  'dollar': ('USD', _dollars),
  r'$': ('USD', {..._dollars, 'MXN', 'ARS', 'CLP', 'COP', 'UYU', 'CUP', 'DOP'}),
  'pound': ('GBP', _pounds),
  'livre': (null, _pounds),
  'yen': ('JPY', {'JPY', 'CNY'}),
  'franc': (
    null,
    {'CHF', 'XOF', 'XAF', 'XPF', 'BIF', 'CDF', 'DJF', 'GNF', 'KMF', 'RWF'},
  ),
  'cfa': ('XOF', {'XOF', 'XAF'}),
  'dirham': (null, {'MAD', 'AED'}),
  'riyal': (null, {'SAR', 'QAR', 'OMR', 'YER', 'IRR'}),
};
const _pounds = {'GBP', 'EGP', 'LBP', 'SYP', 'SDG', 'SSP', 'GIP', 'FKP', 'SHP'};

typedef _Entry = ({
  String word,
  WordKind kind,
  String meaning,
  bool isCertain,
  bool isPrefix,
});

final Map<String, List<_Entry>> _lexicon = _buildLexicon();

Map<String, List<_Entry>> _buildLexicon() {
  final entries = <String, _Entry>{};
  void add(
    String words,
    String meaning, {
    WordKind kind = WordKind.currency,
    bool isCertain = true,
    bool isPrefix = false,
  }) {
    for (final word in words.split('|')) {
      final folded = String.fromCharCodes(
        foldForWords(word.replaceAll(RegExp('[\u200e\u200f]'), '')).codeUnits
            .where((unit) => !_isMark(unit)),
      ).replaceAll(_space, ' ');
      entries.putIfAbsent(
        folded,
        () => (
          word: folded,
          kind: kind,
          meaning: meaning,
          isCertain: isCertain,
          isPrefix: isPrefix,
        ),
      );
    }
  }

  add('dt|d.t|d.t.|د.ت|د.ت.|دت|د ت', 'TND');
  add('td|dnt|dns|din', 'TND', isCertain: false);
  add('da', 'DZD', isCertain: false);
  add('dh|dhs', 'MAD', isCertain: false);
  add('f cfa|fcfa|cfa', 'cfa', isCertain: false);
  add('euro|euros|يورو|يوروهات|اورو|أورو', 'EUR');
  add('€', 'EUR');
  add(r'us$|$us', 'USD', isPrefix: true);
  add(r'c$', 'CAD', isPrefix: true);
  add('dinar|dinars|دينار|دنانير|دينارا|الدينار|دينارين', 'dinar');
  add('dollar|dollars|دولار|دولارا|دولارات', 'dollar');
  add(r'$', r'$', isPrefix: true);
  add('£', 'pound', isPrefix: true);
  add('pound|pounds', 'pound', isCertain: false);
  add('livre|livres', 'livre', isCertain: false);
  add('¥', 'yen', isPrefix: true);
  add('yen|yens', 'JPY');
  add('₺', 'TRY');
  add('₽', 'RUB');
  add('₴', 'UAH');
  add('₹', 'INR', isPrefix: true);
  add('₩', 'KRW', isPrefix: true);
  add('₪', 'ILS', isPrefix: true);
  add('zł', 'PLN');
  add('kč', 'CZK');
  add('franc|francs|frank|فرنك', 'franc');
  add('dirham|dirhams|درهم|دراهم', 'dirham');
  add('riyal|riyals|rial|rials|ريال', 'riyal');

  const minor = WordKind.minorUnit;
  add('millime|millimes|مليم|مليمات|ملاليم|مليما', 'TND', kind: minor);
  add('centime|centimes|cents|سنتيم|سنتيمات', 'cent', kind: minor);
  add(
    'mill|mlm|millim|millims|milim|milime|milimes',
    'TND',
    kind: minor,
    isCertain: false,
  );
  add('cts|ct|cent|c', 'cent', kind: minor, isCertain: false);

  add('et|and|w|و', '', kind: WordKind.joiner);
  add(
    'mil|mille|milles|million|millions|milliard|milliards|billion|billions|'
        'thousand|alef|alaf|الف|ألف|الاف|آلاف|مائة|مئة|مليون|ملايين|مليار|k|m',
    '',
    kind: WordKind.scale,
  );
  add(
    'demi|demie|half|a half|quart|نصف|ربع',
    '',
    kind: WordKind.fraction,
    isCertain: false,
  );
  add('ونصف|وربع', '', kind: WordKind.fraction);

  // Whatever the app prints itself can be read back.
  final printed = <String, Set<String>>{};
  void show(String text, String code) {
    if (text != code) (printed[text] ??= {}).add(code);
  }

  for (final locale in localeTable.values) {
    locale.symbols.forEach((code, symbol) => show(symbol, code));
  }
  for (final currency in Currency.accountable) {
    show(currency.defaultSymbol, currency.code);
    for (final name in [
      currency.nameEn,
      currency.nameFr,
      currency.nameAr,
      currency.oneEn,
      currency.manyEn,
      currency.oneFr,
      currency.manyFr,
    ]) {
      show(name, currency.code);
    }
  }
  printed.forEach((text, codes) {
    if (codes.length != 1) return;
    add(text, codes.single, isPrefix: !_letter.hasMatch(text[0]));
    // "د.ج." is typed without its last point too.
    final bare = text.replaceFirst(RegExp('[.][\u200e\u200f]?\$'), '');
    if (bare != text && bare.contains('.')) add(bare, codes.single);
  });

  final byLetter = <String, List<_Entry>>{};
  for (final entry in entries.values) {
    (byLetter[entry.word[0]] ??= []).add(entry);
  }
  for (final list in byLetter.values) {
    list.sort((a, b) => b.word.length.compareTo(a.word.length));
  }
  return byLetter;
}

/// The word about money that starts at [at], or null. [folded] is
/// [foldForWords] of [text], and [held] the currencies of the capture template
/// and of the account, in that order.
CurrencyWord? currencyWordAt(
  String text,
  String folded,
  int at,
  List<Currency> held,
) {
  final afterDigit = at > 0 && _isDigit(folded, at - 1);
  for (final entry in _lexicon[folded[at]] ?? const <_Entry>[]) {
    final end = _match(entry.word, folded, at);
    if (end == null || !_stands(folded, end, entry, afterDigit)) continue;
    // "2 M€" is millions, "500 m" is a distance.
    if (entry.word == 'm' && text[at] != 'M') continue;
    switch (entry.kind) {
      case WordKind.joiner || WordKind.scale || WordKind.fraction:
        return CurrencyWord(end, entry.kind, isCertain: entry.isCertain);
      case WordKind.minorUnit:
        final isMillime = entry.meaning != 'cent';
        return CurrencyWord(
          end,
          entry.kind,
          currency: isMillime ? Currency.of(entry.meaning) : _cents(held),
          isCertain: entry.isCertain,
          leads: false,
          minorPlaces: isMillime ? 3 : 2,
        );
      case WordKind.currency:
        final currency = _meaning(entry.meaning, held);
        final isHeld = held.any((one) => one.code == currency?.code);
        return CurrencyWord(
          end,
          entry.kind,
          currency: currency,
          isCertain: entry.isCertain || (isHeld && entry.meaning != 'livre'),
          leads: entry.isCertain || (isHeld && entry.meaning != 'livre'),
          isPrefix: entry.isPrefix,
          isShared: _shared.containsKey(entry.meaning),
        );
    }
  }
  return _codeAt(text, folded, at, held);
}

CurrencyWord? _codeAt(String text, String folded, int at, List<Currency> held) {
  if (_code.matchAsPrefix(folded, at) == null || _isLetter(folded, at + 3)) {
    return null;
  }
  final typed = text.substring(at, at + 3);
  final currency = Currency.tryOf(typed.toUpperCase());
  if (currency == null || !currency.isAccountable) return null;
  final inCapitals = typed == currency.code;
  final isHeld = held.any((one) => one.code == currency.code);
  final isKnown = _knownCodes.contains(currency.code);
  final isAlsoWord = _alsoWords.contains(currency.code);
  final isCertain = isKnown || (isHeld && inCapitals);
  // "MAD5" is a reference, "5MAD" and "EUR5" are amounts.
  if (!isCertain && _isDigit(folded, at + 3)) return null;
  return CurrencyWord(
    at + 3,
    WordKind.currency,
    currency: currency,
    isCertain: isCertain,
    leads: isCertain || (inCapitals && !isAlsoWord),
    follows: isCertain || inCapitals || !isAlsoWord,
    isPrefix: true,
  );
}

/// The beginnings of the words that tell the dinars, dollars and pounds apart.
final Set<String> _countries = {
  for (final currency in Currency.accountable)
    for (final name in [currency.nameEn, currency.nameFr, currency.nameAr])
      for (final word in foldForWords(name).split(' '))
        if (word.length >= 4 && !_lexicon.containsKeyWord(word))
          word.substring(0, 4),
};

/// Whether [word] may be the country of a currency, in any spelling:
/// "algerien" for "dinars algériens".
bool mayNameCountry(String word) =>
    word.length >= 4 && _countries.contains(foldForWords(word).substring(0, 4));

extension on Map<String, List<_Entry>> {
  bool containsKeyWord(String word) =>
      this[word[0]]?.any((entry) => entry.word == word) ?? false;
}

Currency _cents(List<Currency> held) {
  for (final currency in held) {
    if (currency.storageExponent == 2) return currency;
  }
  return Currency.of('EUR');
}

Currency? _meaning(String name, List<Currency> held) {
  final shared = _shared[name];
  if (shared == null) return Currency.of(name);
  final (usual, all) = shared;
  for (final currency in held) {
    if (all.contains(currency.code)) return currency;
  }
  return usual == null ? null : Currency.of(usual);
}

/// Where [word] ends in [folded] when it is written at [at], or null.
int? _match(String word, String folded, int at) {
  var j = at;
  for (var i = 0; i < word.length; i++) {
    while (j < folded.length && _isMark(folded.codeUnitAt(j))) {
      j++;
    }
    if (j >= folded.length) return null;
    if (word[i] == ' ') {
      final start = j;
      while (j < folded.length && _space.hasMatch(folded[j])) {
        j++;
      }
      if (j == start) return null;
    } else if (folded[j] == word[i]) {
      j++;
    } else {
      return null;
    }
  }
  while (j < folded.length && _isMark(folded.codeUnitAt(j))) {
    j++;
  }
  return j;
}

/// Whether the word is not a part of a longer one.
bool _stands(String folded, int end, _Entry entry, bool afterDigit) {
  final word = entry.word;
  if (!_isLetter(word, word.length - 1)) return true;
  final isAlone = word.length == 1 && entry.kind != WordKind.joiner;
  if (isAlone && entry.kind == WordKind.scale) {
    // "k" multiplies only where nothing else can be meant: "15k", "15 kDT".
    final next = _skipSpaces(folded, end);
    return _startsCurrency(folded, next) ||
        !_isLetter(folded, end) &&
            !_isDigit(folded, end) &&
            (afterDigit || next == folded.length);
  }
  // "C&A" is a shop.
  if (isAlone && _shopSign.matchAsPrefix(folded, end) != null) return false;
  // "C5" is a car, but "15DT500" is an amount.
  return !_isLetter(folded, end) && !(isAlone && _isDigit(folded, end));
}

bool _startsCurrency(String folded, int at) {
  if (at >= folded.length) return false;
  for (final entry in _lexicon[folded[at]] ?? const <_Entry>[]) {
    if (entry.kind != WordKind.currency) continue;
    final end = _match(entry.word, folded, at);
    if (end != null && _stands(folded, end, entry, false)) return true;
  }
  return _code.matchAsPrefix(folded, at) != null &&
      !_isLetter(folded, at + 3) &&
      _knownCodes.contains(folded.substring(at, at + 3).toUpperCase());
}

int _skipSpaces(String text, int at) {
  var i = at;
  while (i < text.length && _space.hasMatch(text[i])) {
    i++;
  }
  return i;
}

bool _isLetter(String text, int at) =>
    at >= 0 && at < text.length && _letter.hasMatch(text[at]);

bool _isDigit(String text, int at) =>
    at >= 0 &&
    at < text.length &&
    text.codeUnitAt(at) >= 0x30 &&
    text.codeUnitAt(at) <= 0x39;
