import 'package:engines/src/money/amount_tokens.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/currency_words.dart';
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
/// it is malformed, or when several could be meant.
///
/// It is certain only when everything beside the number was understood.
/// Anything else is ambiguous, or no amount at all: it never guesses.
ParsedAmount? parseAmount(
  String text, {
  required String country,
  Currency? templateCurrency,
  Currency? accountCurrency,
  bool fromKeypad = false,
}) {
  final held = [?templateCurrency, ?accountCurrency];
  final clean = cleanAmountText(text);
  final tokens = tokensOf(clean, held);
  final candidates = _Reader(tokens).candidates();
  if (candidates == null) return null;

  final named = candidates.where((one) => one.isNamedForSure).toList();
  final chosen = named.isNotEmpty ? named : candidates;
  if (chosen.length != 1) return null;
  final candidate = chosen.single;

  var words = const <WordToken>[];
  var currency = candidate.unit?.currency;
  var isAmbiguous = candidate.isAmbiguous;
  if (candidate.unit == null) {
    // "EUR total 14,50": a currency elsewhere in the text still decides, when
    // it is the only one.
    final others = tokens.whereType<WordToken>().where(
      (token) => token.word.kind == WordKind.currency,
    );
    words = others.where((token) => token.word.isCertain).toList();
    final meanings = {for (final token in words) token.word.currency?.code};
    if (meanings.length > 1) return null;
    if (words.isNotEmpty) {
      currency = words.first.word.currency;
      // "EURO PIZZA 12,50" in an account in dinars.
      isAmbiguous |= currency?.code != held.firstOrNull?.code;
    } else {
      currency = held.firstOrNull ?? Currency.ofCountry(country);
      isAmbiguous |= others.any((token) => token.word.leads);
    }
  }
  if (currency == null) return null;

  final amount = candidate.read(currency);
  if (amount == null || amount.minor > BigInt.from(0x7FFFFFFFFFFFFFFF)) {
    return null;
  }
  return ParsedAmount(
    Money(
      checkedInt(candidate.isNegative ? -amount.minor : amount.minor),
      currency,
    ),
    isAmbiguous: (isAmbiguous || amount.isAmbiguous) && !fromKeypad,
    rest: _without(clean, [...candidate.tokens, ...words]),
  );
}

typedef _Reading = ({BigInt minor, bool isAmbiguous, bool hasDecimals});

/// One amount the text may hold, with the tokens it is made of.
final class _Candidate {
  const new(
    this.tokens,
    this.unit,
    this.read, {
    required this.isNegative,
    required this.isAmbiguous,
  });

  final List<Token> tokens;
  final CurrencyWord? unit;
  final _Reading? Function(Currency currency) read;
  final bool isNegative;
  final bool isAmbiguous;

  bool get isNamedForSure => unit != null && unit!.isCertain;
}

/// Finds the candidates of a list of tokens.
final class _Reader {
  new(this._tokens);

  final List<Token> _tokens;
  final _found = <_Candidate>[];
  final _used = <Token>{};

  Token? _at(int i) => i >= 0 && i < _tokens.length ? _tokens[i] : null;

  CurrencyWord? _word(int i, WordKind kind) => switch (_at(i)) {
    WordToken(:final word) when word.kind == kind => word,
    _ => null,
  };

  bool _touches(int i) {
    final (one, next) = (_at(i), _at(i + 1));
    return one != null && next != null && one.end == next.start;
  }

  /// Null when a number of the text cannot be read as it is written, so that
  /// no part of it is taken for the amount.
  List<_Candidate>? candidates() {
    for (var i = 0; i < _tokens.length; i++) {
      final number = _tokens[i];
      if (number is! NumberToken || _used.contains(number)) continue;
      if (!_read(i, number)) return null;
    }
    return _found;
  }

  bool _read(int i, NumberToken number) {
    if (_word(i + 1, WordKind.scale) != null) return false;
    final broken = _endOfBroken(i);
    if (broken != null) {
      _add(i, broken, _unitBeside(i, broken), (_) => null);
      return true;
    }

    // The currency before the number, with or without the sign between them.
    var first = i;
    CurrencyWord? before;
    for (final back in [1, 2]) {
      final word = _word(i - back, WordKind.currency);
      if (back == 2 &&
          !(_at(i - 1) is DashToken && (_touches(i - 2) || _touches(i - 1)))) {
        break;
      }
      if (word == null || _used.contains(_at(i - back))) continue;
      before = word;
      if (word.leads) first = i - back;
      break;
    }

    // The unit after it, which the sign may precede too: "45,90- EUR".
    var last = i;
    if (_at(i + 1) is DashToken && (_touches(i) || _touches(i + 1))) last++;
    final count = _word(last + 1, WordKind.minorUnit);
    if (count != null) {
      _add(i, last + 1, count, (_) => _count(number.text));
      return true;
    }
    final after = _word(last + 1, WordKind.currency);
    if (after != null && after.follows) {
      if (first < i && before!.isCertain) {
        // "€ 5 €" says it twice, "USD 100 EUR 92" is two amounts.
        if (before.currency?.code != after.currency?.code) return false;
        _add(first, last + 1, after, (c) => _single(number.text, c));
        return true;
      }
      return _afterCurrency(
        i,
        last + 1,
        number,
        after,
        isUnclear: before != null,
      );
    }
    _add(
      first,
      i,
      first < i ? before : null,
      (currency) => _single(number.text, currency),
      isUnclear: first == i && (before != null || after != null),
    );
    return true;
  }

  /// "15 DT", with what may be its small part: "15 DT 500", "3 € et 50 c".
  bool _afterCurrency(
    int i,
    int at,
    NumberToken major,
    CurrencyWord unit, {
    required bool isUnclear,
  }) {
    void alone({required bool isUnclear}) => _add(
      i,
      at,
      unit,
      (currency) => _single(major.text, currency),
      isUnclear: isUnclear,
    );

    final joiner = _at(at + 1);
    final isJoined =
        _word(at + 1, WordKind.joiner) != null ||
        (joiner is MarkToken &&
            (joiner.mark == ',' || joiner.mark == '.' && _touches(at + 1)));
    final k = at + (isJoined ? 2 : 1);
    if (_word(k, WordKind.scale) != null) return false;
    final small = _at(k);
    final currency = unit.currency;
    if (small is! NumberToken || currency == null) {
      alone(isUnclear: isUnclear);
      return true;
    }

    final places = currency.storageExponent;
    final whole = _single(major.text, currency);
    final isWhole = whole != null && !whole.hasDecimals;
    final fits = small.isPlain && small.text.length <= places;
    final spelled = _word(k + 1, WordKind.minorUnit);
    if (spelled != null) {
      if (!isWhole || !fits || spelled.minorPlaces != places) return false;
      _add(
        i,
        k + 1,
        unit,
        (_) => _twoParts(whole, small.text, places),
        isUnclear: isUnclear || !spelled.isCertain,
      );
      return true;
    }
    if (!isWhole || _word(k + 1, WordKind.currency) != null) {
      alone(isUnclear: true);
      return true;
    }
    final isLast = _at(k + 1) == null || _at(k + 1) is MarkToken;
    // "VISA 4321 EUR 45": which number owns the currency cannot be told.
    if (unit.isPrefix && !(isLast && i == 0 && fits)) return false;
    if (isLast && !fits) return false;
    if (!isLast && small.text.length != places) {
      alone(isUnclear: true);
      return true;
    }
    final isPoint = joiner is MarkToken;
    _add(
      i,
      k,
      unit,
      (_) => _twoParts(
        whole,
        isPoint ? small.text.padRight(places, '0') : small.text,
        places,
      ),
      isUnclear:
          isUnclear ||
          isJoined ||
          !isLast ||
          unit.isPrefix ||
          small.text.length < places ||
          (i > 0 && major.isPlain && major.text.length > 3),
    );
    return true;
  }

  /// "12;50", "14, 500", "5 0000": numbers that belong together in a way the
  /// rules do not know. Gives the last token of the run, or null.
  int? _endOfBroken(int i) {
    var last = i;
    while (true) {
      final next = _at(last + 1);
      final far = _at(last + 2);
      if (next is MarkToken && next.isSeparator && far is NumberToken) {
        last += 2;
      } else if (next is NumberToken &&
          (RegExp(r'^(?:0\d*$|\D)').hasMatch(next.text) ||
              (_at(last)! as NumberToken).isSpaced)) {
        last += 1;
      } else {
        return last == i ? null : last;
      }
    }
  }

  CurrencyWord? _unitBeside(int first, int last) =>
      _word(last + 1, WordKind.currency) ?? _word(first - 1, WordKind.currency);

  void _add(
    int first,
    int last,
    CurrencyWord? unit,
    _Reading? Function(Currency) read, {
    bool isUnclear = false,
  }) {
    final parts = _tokens.sublist(first, last + 1);
    var isNegative = parts.any((part) => part is DashToken);
    var isAmbiguous =
        isUnclear ||
        (unit != null && !unit.isCertain) ||
        parts.any((part) => part is NumberToken && part.isGlued) ||
        _at(first - 1) is NumberToken ||
        // "le 12 125,50 €": is the 12 a day, or thousands?
        (_at(first - 1) is OtherToken && _hasPlainSpace(parts.first)) ||
        _at(last + 1) is NumberToken ||
        _isCalculation(first - 1, first - 2) ||
        _isCalculation(last + 1, last + 2);

    final before = _at(first - 1);
    final after = _at(last + 1);
    var from = first;
    var to = last;
    if (before is DashToken) {
      final isSign = first == 1 || (_touches(first - 1) && before.opensWord);
      if (isSign) from = first - 1;
      isAmbiguous |=
          !isSign ||
          isNegative ||
          _at(first - 2) is NumberToken ||
          _at(first - 2) is DashToken;
      isNegative |= isSign;
    } else if (before is MarkToken &&
        before.mark == '+' &&
        _touches(first - 1) &&
        _at(first - 2) is! NumberToken) {
      from = first - 1;
    }
    // "-MUR 12": the sign holds, even if the word is left to the payee.
    if (_at(first - 2) case DashToken(opensWord: true)
        when before is WordToken && _touches(first - 2)) {
      isAmbiguous = true;
      isNegative = true;
    }
    if (after is DashToken) {
      final isLast = last + 2 == _tokens.length;
      final isSign = isLast || (_touches(last) && after.closesWord);
      if (isSign) to = last + 1;
      isAmbiguous |= (isSign && isNegative) || _at(last + 2) is NumberToken;
      isNegative |= isSign;
    }
    if (_isMark(from - 1, '(') && _isMark(to + 1, ')')) {
      // "(45,90)" alone is a debit, "Pain (2,50)" a remark.
      final isAlone = [
        ..._tokens.sublist(0, from - 1),
        ..._tokens.sublist(to + 2),
      ].every((token) => token is WordToken);
      isAmbiguous = true;
      if (isAlone) {
        isNegative = true;
        from--;
        to++;
      }
    }
    final all = _tokens.sublist(from, to + 1);
    _used.addAll(all);
    _found.add(
      _Candidate(
        all,
        unit,
        read,
        isNegative: isNegative,
        isAmbiguous: isAmbiguous,
      ),
    );
  }

  bool _hasPlainSpace(Token token) =>
      token is NumberToken && token.text.contains(' ');

  bool _isMark(int i, String mark) => switch (_at(i)) {
    MarkToken(mark: final found) => found == mark,
    _ => false,
  };

  /// "2 x 5 DT", "5 DT + 3", "12,50 € x2".
  bool _isCalculation(int sign, int far) => switch (_at(sign)) {
    MarkToken(:final mark) => '+*×x'.contains(mark) && _at(far) is NumberToken,
    OtherToken(:final isTimes) => isTimes,
    _ => false,
  };
}

_Reading _twoParts(_Reading major, String small, int places) => (
  minor: major.minor + BigInt.parse(small),
  isAmbiguous: major.isAmbiguous,
  hasDecimals: true,
);

/// Rule 4: a count of minor units has no decimals.
_Reading? _count(String text) {
  final digits = _whole(text);
  return digits == null
      ? null
      : (minor: BigInt.parse(digits), isAmbiguous: false, hasDecimals: false);
}

/// A number with no decimals, with or without groups of three.
String? _whole(String text) {
  if (RegExp(r'^\d+$').hasMatch(text)) return text;
  final grouped = RegExp(
    "^\\d{1,3}(?:([$amountSpaces.,'\u2019\u066c])\\d{3})+\$",
  ).hasMatch(text);
  final separators = _separators(text);
  final same = separators.toSet().length == 1 || separators.isEmpty;
  return grouped && same ? text.replaceAll(RegExp(r'\D'), '') : null;
}

/// The separators of [text] in order, spaces left out: they always group.
List<String> _separators(String text) => [
  for (final match in RegExp('[^\\d$amountSpaces]').allMatches(text)) match[0]!,
];

/// Rules 7 to 10: which separator is the decimal one.
_Reading? _single(String text, Currency currency) {
  final places = currency.storageExponent;
  final spaced = RegExp('[$amountSpaces]').hasMatch(text);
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
      hasDecimals: true,
    );
  }

  _Reading? grouped({required bool isAmbiguous}) {
    final whole = _whole(text);
    if (whole == null) return null;
    return (
      minor: BigInt.parse(whole) * powerOfTen(places),
      isAmbiguous: isAmbiguous,
      hasDecimals: false,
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

String _without(String text, List<Token> tokens) {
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
