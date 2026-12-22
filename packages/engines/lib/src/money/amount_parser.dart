import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/currency_table.dart';
import 'package:engines/src/money/exact.dart';
import 'package:engines/src/money/money.dart';

/// What `ENG-004` found in a text.
final class ParsedAmount {
  const new(this.money, {required this.isAmbiguous, required this.rest});

  final Money money;

  /// Another reading was possible. The app repeats the amount in words, with
  /// `echoInWords`, before it saves.
  final bool isAmbiguous;

  /// The text without the amount and its currency: the payee, in quick add.
  final String rest;
}

/// Reads the one amount of [text] (`ENG-004`), or null when there is none, when
/// it is malformed, or when several could be meant. It never guesses.
ParsedAmount? parseAmount(
  String text, {
  required String country,
  Currency? templateCurrency,
  Currency? accountCurrency,
  bool fromKeypad = false,
}) {
  final context =
      templateCurrency ?? accountCurrency ?? Currency.ofCountry(country);
  final clean = _clean(text);
  final tokens = _tokens(clean, context);
  final candidates = _candidates(tokens);

  final named = candidates.where((c) => c.currency != null).toList();
  final chosen = named.isNotEmpty ? named : candidates;
  if (chosen.length != 1) return null;
  final candidate = chosen.single;

  // A currency word elsewhere in the text still decides, when it is the only
  // one: "EUR total 14,50".
  final words = tokens.whereType<_CurrencyWord>().toList();
  final word = candidate.currency == null && words.length == 1
      ? words.single
      : null;
  final currency = candidate.currency ?? word?.currency ?? context;
  if (currency == null) return null;

  final amount = candidate.read(currency);
  if (amount == null || amount.minor.abs() > BigInt.from(0x7FFFFFFFFFFFFFFF)) {
    return null;
  }
  return ParsedAmount(
    Money(checkedInt(amount.minor), currency),
    isAmbiguous: amount.isAmbiguous && !fromKeypad,
    rest: _without(clean, [...candidate.tokens, ?word]),
  );
}

const _spaces = ' \u00a0\u2009\u202f';

/// Direction marks go, and Arabic digits become Latin ones.
String _clean(String text) => text
    .replaceAll(RegExp('[\u200e\u200f\u061c\u202a-\u202e\u2066-\u2069]'), '')
    .replaceAllMapped(RegExp('[\u0660-\u0669\u06f0-\u06f9]'), (match) {
      final code = match[0]!.codeUnitAt(0);
      return '${code - (code < 0x6f0 ? 0x660 : 0x6f0)}';
    });

sealed class _Token {
  const new(this.start, this.end);

  final int start;
  final int end;
}

final class _CurrencyWord extends _Token {
  const new(super.start, super.end, this.currency);

  final Currency currency;
}

/// "millimes", "centimes": the number before it counts minor units.
final class _MinorWord extends _Token {
  const new(super.start, super.end, this.currency);

  final Currency currency;
}

final class _Number extends _Token {
  const new(super.start, super.end, this.text);

  final String text;

  bool get isPlain => RegExp(r'^\d+$').hasMatch(text);
}

final class _Joint extends _Token {
  const new(super.start, super.end);
}

final class _Minus extends _Token {
  const new(super.start, super.end);
}

final class _Other extends _Token {
  const new(super.start, super.end);
}

final _letter = RegExp(r'\p{L}', unicode: true);
final _wordRun = RegExp(r'[\p{L}\p{M}\p{N}_]+', unicode: true);
final _numberRun = RegExp(
  '\\d{1,3}(?:[$_spaces]\\d{3})+(?!\\d)(?:[.,\u066b]\\d+)*|'
  "\\d+(?:[.,'\u2019\u066b\u066c]\\d+)*|"
  r'[.,]\d+',
);

/// Codes that are also words on a receipt: "TOTAL ALL", "TOP", "PEN". They
/// count only when the account already holds that currency.
const _alsoWords = {
  'ALL', 'BAM', 'COP', 'CUP', 'GEL', 'LAK', 'MOP', 'PEN', 'RON', 'SOS', //
  'TOP', 'TRY',
};

/// Words and symbols, longest first. Those in capitals count in capitals only.
const _currencyWords = <(String, String)>[
  ('dinars', 'dinar'),
  ('dinar', 'dinar'),
  ('دينار', 'dinar'),
  ('دنانير', 'dinar'),
  ('dollars', 'dollar'),
  ('dollar', 'dollar'),
  (r'US$', 'USD'),
  (r'$US', 'USD'),
  (r'$', 'dollar'),
  ('euros', 'EUR'),
  ('euro', 'EUR'),
  ('يورو', 'EUR'),
  ('€', 'EUR'),
  ('£', 'GBP'),
  ('¥', 'JPY'),
  ('د.ت.', 'TND'),
  ('د.ت', 'TND'),
  ('dt', 'TND'),
  ('tnd', 'TND'),
  ('eur', 'EUR'),
];

/// Every symbol the app itself may print, longest first, so that what it shows
/// can always be read back. One shared by two currencies is left out.
final List<(String, String)> _shownSymbols = () {
  final meanings = <String, Set<String>>{};
  void add(String code, String symbol) {
    if (symbol != code) (meanings[_clean(symbol)] ??= {}).add(code);
  }

  for (final locale in localeTable.values) {
    locale.symbols.forEach(add);
  }
  for (final currency in Currency.accountable) {
    add(currency.code, currency.defaultSymbol);
  }
  return [
    for (final MapEntry(key: symbol, value: codes) in meanings.entries)
      // A bare dollar sign depends on the account: see _families.
      if (codes.length == 1 && symbol != r'$') (symbol, codes.single),
  ]..sort((a, b) => b.$1.length.compareTo(a.$1.length));
}();

const _minorWords = <(String, String)>[
  ('millimes', 'TND'),
  ('millime', 'TND'),
  ('مليمات', 'TND'),
  ('مليم', 'TND'),
  ('centimes', 'EUR'),
  ('centime', 'EUR'),
  ('cents', 'cent'),
];

/// Words shared by several currencies mean the one in use when it is one of
/// them, and the most likely one otherwise.
const _families = {
  'dinar': {'TND', 'DZD', 'LYD', 'KWD', 'BHD', 'IQD', 'JOD', 'RSD', 'MKD'},
  'dollar': {'USD', 'CAD', 'AUD', 'NZD', 'HKD', 'SGD', 'TWD'},
};

Currency _meaning(String name, Currency? context) {
  final family = _families[name];
  if (family != null) {
    return context != null && family.contains(context.code)
        ? context
        : Currency.of(family.first);
  }
  if (name == 'cent') {
    return context != null && context.storageExponent == 2
        ? context
        : Currency.of('EUR');
  }
  return Currency.of(name);
}

List<_Token> _tokens(String text, Currency? context) {
  final tokens = <_Token>[];
  var at = 0;
  while (at < text.length) {
    if (RegExp(r'\s').hasMatch(text[at])) {
      at++;
      continue;
    }
    final token =
        _wordAt(text, at, tokens, context) ??
        _numberAt(text, at, tokens, context) ??
        _otherAt(text, at);
    tokens.add(token);
    at = token.end;
  }
  return tokens;
}

bool _isLetter(String text, int at) =>
    at >= 0 && at < text.length && _letter.hasMatch(text[at]);

/// A currency word, a minor-unit word, or null. A letter on either side makes
/// it part of another word; a digit does not: "15DT500".
_Token? _wordAt(String text, int at, List<_Token> before, Currency? context) {
  bool stands(String word) {
    final end = at + word.length;
    final first = _isLetter(word, 0);
    final last = _isLetter(word, word.length - 1);
    if (first && _isLetter(text, at - 1)) return false;
    if (last && _isLetter(text, end)) return false;
    // "a7dt" is a word, "7dt" is seven dinars.
    final glued = at > 0 && RegExp(r'\d').hasMatch(text[at - 1]);
    return !first || !glued || (before.isNotEmpty && before.last is _Number);
  }

  for (final (list, minor) in [
    (_minorWords, true),
    (_shownSymbols, false),
    (_currencyWords, false),
  ]) {
    for (final (word, name) in list) {
      if (at + word.length > text.length) continue;
      final found = text.substring(at, at + word.length);
      if (found.toLowerCase() != word.toLowerCase() || !stands(word)) continue;
      final currency = _meaning(name, context);
      return minor
          ? _MinorWord(at, at + word.length, currency)
          : _CurrencyWord(at, at + word.length, currency);
    }
  }
  if (at + 3 <= text.length) {
    final code = text.substring(at, at + 3);
    final currency = Currency.tryOf(code);
    if (currency != null &&
        currency.isAccountable &&
        stands(code) &&
        (!_alsoWords.contains(code) || context?.code == code)) {
      return _CurrencyWord(at, at + 3, currency);
    }
  }
  for (final joint in ['et', 'and', 'و']) {
    if (text.startsWith(joint, at) && stands(joint)) {
      return _Joint(at, at + joint.length);
    }
  }
  return null;
}

/// A number that can be an amount, or null. Dates, times, percentages and
/// quantities glued to a unit are not.
_Token? _numberAt(String text, int at, List<_Token> before, Currency? context) {
  final match = _numberRun.matchAsPrefix(text, at);
  if (match == null) return null;
  final end = match.end;
  final previous = at == 0 ? ' ' : text[at - 1];
  final next = end == text.length ? ' ' : text[end];

  if ('.,'.contains(text[at])) {
    // "Café,12" and "TOTAL....12,50" are punctuation, ",50" is half a unit.
    final opens = RegExp(r'[\s€£$¥-]').hasMatch(previous);
    if (!opens) return null;
  }
  if (next == '%') return _Other(at, end + 1);
  bool digitAt(int i) =>
      i >= 0 && i < text.length && RegExp(r'\d').hasMatch(text[i]);
  if ('/:-.,'.contains(next) && digitAt(end + 1) ||
      '/:-'.contains(previous) && digitAt(at - 2)) {
    // The whole run goes, so that no part of a date is taken for an amount.
    final run = RegExp(r'[\d/:.,-]+').matchAsPrefix(text, at)!;
    return _Other(at, run.end);
  }
  final number = _Number(at, end, match[0]!);
  if (_isLetter(text, end)) {
    final unit = _wordAt(text, end, [...before, number], context);
    if (unit == null || unit is _Joint) return null;
  }
  return number;
}

_Token _otherAt(String text, int at) {
  if ('-−'.contains(text[at])) return _Minus(at, at + 1);
  final word = _wordRun.matchAsPrefix(text, at);
  return _Other(at, word?.end ?? at + 1);
}

typedef _Reading = ({BigInt minor, bool isAmbiguous});

/// One amount the text may hold, with the tokens it is made of.
final class _Candidate {
  new(this.tokens, this.currency, this._read);

  final List<_Token> tokens;
  final Currency? currency;
  final _Reading? Function(Currency currency) _read;

  bool get isNegative => tokens.any((token) => token is _Minus);

  _Reading? read(Currency currency) {
    final found = _read(currency);
    if (found == null || !isNegative) return found;
    return (minor: -found.minor, isAmbiguous: found.isAmbiguous);
  }
}

List<_Candidate> _candidates(List<_Token> tokens) {
  _Token? at(int i) => i >= 0 && i < tokens.length ? tokens[i] : null;
  final found = <_Candidate>[];
  final used = <_Token>{};

  void add(
    int first,
    int last,
    Currency? currency,
    _Reading? Function(Currency) read,
  ) {
    // A minus sign belongs to the amount only where nothing else could own it:
    // before it at the start of the text, or right after it at the end.
    final before = at(first - 1);
    final after = at(last + 1);
    final parts = [
      if (before is _Minus && first == 1) before,
      ...tokens.sublist(first, last + 1),
      if (after is _Minus && last + 2 == tokens.length) after,
    ];
    used.addAll(parts);
    found.add(_Candidate(parts, currency, read));
  }

  for (var i = 0; i < tokens.length; i++) {
    final number = tokens[i];
    if (number is! _Number || used.contains(number)) continue;
    final next = at(i + 1);
    final previous = at(i - 1);

    if (next is _MinorWord) {
      add(i, i + 1, next.currency, (_) => _count(number.text));
      continue;
    }
    if (next is _CurrencyWord) {
      final joint = at(i + 2) is _Joint ? 1 : 0;
      final small = at(i + 2 + joint);
      final after = at(i + 3 + joint);
      final spelled = after is _MinorWord;
      if (small is _Number &&
          after is! _CurrencyWord &&
          (joint == 0 || spelled)) {
        add(
          i,
          i + (spelled ? 3 : 2) + joint,
          next.currency,
          (currency) => _twoParts(number, small, currency, spelled: spelled),
        );
      } else {
        add(i, i + 1, next.currency, (c) => _single(number.text, c));
      }
      continue;
    }
    if (previous is _CurrencyWord && !used.contains(previous)) {
      add(i - 1, i, previous.currency, (c) => _single(number.text, c));
      continue;
    }
    add(i, i, null, (currency) => _single(number.text, currency));
  }
  return found;
}

/// Rule 3: a count of minor units has no decimals.
_Reading? _count(String text) {
  final digits = _whole(text);
  return digits == null
      ? null
      : (minor: BigInt.parse(digits), isAmbiguous: false);
}

/// Rule 4: "15 DT 500". A minor part shorter than the currency's decimals could
/// be meant either way, unless its unit is spelled out.
_Reading? _twoParts(
  _Number major,
  _Number small,
  Currency currency, {
  required bool spelled,
}) {
  final whole = _whole(major.text);
  final places = currency.storageExponent;
  if (whole == null || !small.isPlain || small.text.length > places) {
    return null;
  }
  return (
    minor: BigInt.parse(whole) * powerOfTen(places) + BigInt.parse(small.text),
    isAmbiguous: !spelled && small.text.length < places,
  );
}

/// A number with no decimals, with or without groups of three.
String? _whole(String text) {
  if (RegExp(r'^\d+$').hasMatch(text)) return text;
  final grouped = RegExp("^\\d{1,3}(?:([$_spaces.,'\u2019\u066c])\\d{3})+\$")
      .hasMatch(text);
  final separators = _separators(text);
  final same = separators.toSet().length == 1 || separators.isEmpty;
  return grouped && same ? text.replaceAll(RegExp(r'\D'), '') : null;
}

/// The separators of [text] in order, spaces left out: they always group.
List<String> _separators(String text) => [
  for (final match in RegExp('[^\\d$_spaces]').allMatches(text)) match[0]!,
];

/// Rules 5 to 9: which separator is the decimal one.
_Reading? _single(String text, Currency currency) {
  final places = currency.storageExponent;
  final spaced = RegExp('[$_spaces]').hasMatch(text);
  final marks = _separators(text);
  final kinds = marks.toSet();

  _Reading? decimal({required bool isAmbiguous}) {
    final cut = text.lastIndexOf(marks.last);
    final whole = cut == 0 ? '0' : _whole(text.substring(0, cut));
    final part = text.substring(cut + 1);
    if (whole == null || part.length > places) return null;
    return (
      minor: BigInt.parse('$whole${part.padRight(places, '0')}'),
      isAmbiguous: isAmbiguous,
    );
  }

  _Reading? grouped({required bool isAmbiguous}) {
    final whole = _whole(text);
    if (whole == null) return null;
    return (
      minor: BigInt.parse(whole) * powerOfTen(places),
      isAmbiguous: isAmbiguous,
    );
  }

  if (marks.isEmpty) return grouped(isAmbiguous: false);
  // These have one meaning only, whatever the currency.
  if (marks.last == '\u066b') return decimal(isAmbiguous: false);
  if (marks.last == '\u066c' || "'\u2019".contains(marks.last)) {
    return grouped(isAmbiguous: false);
  }
  if (kinds.length > 2) return null;
  if (kinds.length == 2 || (spaced && marks.length == 1)) {
    return marks.where((mark) => mark == marks.last).length == 1
        ? decimal(isAmbiguous: false)
        : null;
  }
  if (marks.length > 1) return grouped(isAmbiguous: false);

  final after = text.length - text.lastIndexOf(marks.single) - 1;
  if (after == 3) {
    if (places == 3) return decimal(isAmbiguous: true);
    if (places == 0 || places == 2) return grouped(isAmbiguous: true);
    return null;
  }
  return decimal(isAmbiguous: false);
}

String _without(String text, List<_Token> tokens) {
  final out = StringBuffer();
  var at = 0;
  for (final token in [...tokens]..sort((a, b) => a.start - b.start)) {
    out
      ..write(text.substring(at, token.start))
      ..write(' ');
    at = token.end;
  }
  out.write(text.substring(at));
  return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}
