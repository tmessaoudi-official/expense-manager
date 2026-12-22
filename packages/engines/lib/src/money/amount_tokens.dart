import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/currency_words.dart';

/// Every space a printed number may use between its groups.
const amountSpaces =
    ' \u00a0\u2002\u2003\u2004\u2005\u2006\u2007\u2008\u2009\u200a\u202f';

const _dashes = '-\u2010\u2011\u2012\u2013\u2014\u2015\u2212\ufe63\uff0d';

/// The same, inside a character class.
const _anyDash = '\\-\u2010\u2011\u2012\u2013\u2014\u2015\u2212\ufe63\uff0d';

/// Invisible marks go, Arabic and wide digits become Latin ones, and an Arabic
/// comma between two digits becomes a comma.
String cleanAmountText(String text) => text
    .replaceAll(
      RegExp(
        '[\u00ad\u061c\u200b\u200e\u200f\u202a-\u202e\u2060\u2066-\u2069'
        '\ufeff]',
      ),
      '',
    )
    .replaceAllMapped(RegExp('[\u0660-\u0669\u06f0-\u06f9\uff10-\uff19]'), (
      match,
    ) {
      final code = match[0]!.codeUnitAt(0);
      final zero = switch (code) {
        >= 0xff10 => 0xff10,
        >= 0x6f0 => 0x6f0,
        _ => 0x660,
      };
      return '${code - zero}';
    })
    .replaceAll(RegExp(r'(?<=\d)\u060c(?=\d)'), ',');

/// A piece of the text, from [start] to before [end].
sealed class Token {
  const new(this.start, this.end);

  final int start;
  final int end;
}

/// A word about money: a currency, "millimes", "et", "mille".
final class WordToken extends Token {
  new(int start, this.word) : super(start, word.end);

  final CurrencyWord word;
}

final class NumberToken extends Token {
  const new(super.start, super.end, this.text, {required this.isGlued});

  final String text;

  /// Stuck to a word, as in "taxi12,500": a space is missing, or a digit is
  /// part of the word.
  final bool isGlued;

  bool get isPlain => RegExp(r'^\d+$').hasMatch(text);
  bool get isSpaced => RegExp('[$amountSpaces]').hasMatch(text);
}

final class DashToken extends Token {
  const new(
    super.start,
    super.end, {
    required this.opensWord,
    required this.closesWord,
  });

  /// Nothing touches it on the left: "CARREFOUR -45".
  final bool opensWord;

  /// Nothing touches it on the right: "45- CARREFOUR".
  final bool closesWord;
}

/// One character of punctuation, or a times sign.
final class MarkToken extends Token {
  const new(super.start, super.end, this.mark);

  final String mark;

  /// Between two numbers, it could be a decimal mark badly read.
  bool get isSeparator =>
      ".,;:·•_'\u2019`\u060c\u061b\u066b\u066c".contains(mark);
}

/// A word of the text, a date, a percentage or a quantity.
final class OtherToken extends Token {
  const new(
    super.start,
    super.end, {
    this.isTimes = false,
    this.isPart = false,
  });

  /// "x2", "3x".
  final bool isTimes;

  /// "1/2", "½": it may belong to the number.
  final bool isPart;
}

final _space = RegExp(r'\s');
final _digit = RegExp(r'\d');

/// A letter, or an accent on one; not the variation mark of an emoji.
final _glue = RegExp(r'(?!\ufe0f)[\p{L}\p{M}]', unicode: true);
final _wordRun = RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true);
final _digitsAtTheEnd = RegExp(r'\d+$');
final _arabicPrefix = RegExp(r'^[بل]\u0640?(?=\d+$)');
final _part = RegExp(r'^[1-9]/[2-9]$');
final _signOfPart = RegExp(r'[\u00bc-\u00be\u2150-\u215e]');
final _times = RegExp(r'^(?:x\d+|\d+x)$');
final _numberRun = RegExp(
  // "05 120,50": no amount starts with a zero and thousands.
  '(?!0)\\d{1,3}(?:[$amountSpaces]\\d{3})+(?!\\d)(?:[.,\u066b]\\d+)*|'
  "\\d+(?:[.,'\u2019\u066b\u066c]\\d+)*|"
  '[.,\u066b]\\d+',
);

final _percent = RegExp(
  r'\s*(?:[%\u066a\u2030]|(?:pour\s?cent|per\s?cent|بالمئة|بالمائة|'
  r'في المئة|في المائة)(?!\p{L}))',
  unicode: true,
);

/// "2h 10,50" and "2h 10 €" are a length and a price.
final _time = RegExp(
  r'(?:[01]?\d|2[0-4])\s?h\s?[0-5]\d(?![\p{L}\d]|[.,]\d)',
  unicode: true,
);
final _dateRun = RegExp('[\\d/:.,$_anyDash]+');
final _quantity = RegExp(
  r'\s*(?:kg|g|gr|mg|kilos?|l|cl|ml|litres?|liters?|km|cm|mm|kwh|h|min|mn|'
  r'pcs|pieces?|كغ|كلغ|لتر)(?![\p{L}\p{N}])',
  unicode: true,
);

/// A letter after a number that starts a name and is no unit: "45 H&M",
/// "30 L'Oréal", "12 G. Dupont". But "500 g. bio" is half a kilo.
final _name = RegExp(
  "\\s*(?:\\p{L}(?:&|['\u2019])|\\p{Lu}(?:\\s*&|\\.\\s?\\p{Lu}))",
  unicode: true,
);
final _month = RegExp(
  r'\s*(?:er\s+)?(?:janvier|janv|jan|january|fevrier|fevr|fev|february|feb|'
  'mars|march|mar|avril|avr|april|apr|mai|may|juin|june|jun|juillet|juil|july|'
  'jul|aout|august|aug|septembre|september|sept|sep|octobre|october|oct|'
  'novembre|november|nov|decembre|december|dec|'
  'جانفي|فيفري|مارس|افريل|أفريل|ماي|'
  r'جوان|جويلية|اوت|أوت|سبتمبر|اكتوبر|أكتوبر|نوفمبر|ديسمبر)(?![\p{L}\p{N}])\.?',
  unicode: true,
);
final _year = RegExp(r'\s+(?:19|20)\d\d(?!\d|[.,]\d)');

/// Splits a text already cleaned by [cleanAmountText].
List<Token> tokensOf(String text, List<Currency> held) =>
    _Tokenizer(text, held).run();

final class _Tokenizer {
  new(this._text, this._held) : _folded = foldForWords(_text);

  final String _text;
  final String _folded;
  final List<Currency> _held;
  final _tokens = <Token>[];

  List<Token> run() {
    var at = 0;
    while (at < _text.length) {
      if (_space.hasMatch(_text[at])) {
        at++;
        continue;
      }
      final token = _wordAt(at) ?? _numberAt(at) ?? _otherAt(at);
      _tokens.add(token);
      at = token.end;
    }
    return _tokens;
  }

  bool _has(RegExp kind, int at) =>
      at >= 0 && at < _text.length && kind.hasMatch(_text[at]);

  Token? _wordAt(int at) {
    final word = currencyWordAt(_text, _folded, at, _held);
    return word == null ? null : WordToken(at, word);
  }

  /// A number that can be an amount, or what it is instead. A number that is
  /// refused is taken whole, so that no part of it can pass for an amount.
  Token? _numberAt(int at) {
    final match = _numberRun.matchAsPrefix(_text, at);
    if (match == null) return null;
    final number = match[0]!;
    final end = match.end;
    var isGlued = _has(_glue, at - 1) && _tokens.last is OtherToken;

    if (!_has(_digit, at)) {
      // ",50" is half a unit; "Café,12" and "DT,500" are punctuation.
      final previous = at == 0 ? ' ' : _text[at - 1];
      if (!RegExp('[\\s€£\$¥($_anyDash]').hasMatch(previous)) return null;
      // The small part of "15€,50".
      if (_tokens.length > 1 &&
          _tokens.last is WordToken &&
          _tokens[_tokens.length - 2] is NumberToken) {
        return null;
      }
    } else if (_tokens.lastOrNull case MarkToken(:final mark, :final end)
        when end == at &&
            '.,'.contains(mark) &&
            _has(RegExp(r'[^\s.]'), at - 2)) {
      isGlued = true;
    } else if (_tokens.lastOrNull case OtherToken(:final end)
        when _has(_digit, end - 1) && RegExp(r'^\d{3}\D').hasMatch(number)) {
      // "TOTAL1 234,50": the first digit may be the thousands.
      isGlued = true;
    }

    final time = _time.matchAsPrefix(_folded, at);
    final notMoney =
        (time == null || _hasUnitAt(time.end) ? null : time) ??
        _percent.matchAsPrefix(_folded, end) ??
        (_name.matchAsPrefix(_text, end) == null
            ? _quantity.matchAsPrefix(_folded, end)
            : null);
    if (notMoney != null) return OtherToken(at, notMoney.end);
    if (_has(RegExp('[%\u066a]'), at - 1)) return OtherToken(at, end);
    if (RegExp(r'^\d{1,2}$').hasMatch(number)) {
      final month = _month.matchAsPrefix(_folded, end);
      if (month != null) {
        final year = _year.matchAsPrefix(_text, month.end);
        final isYear = year != null && !_hasUnitAt(year.end);
        return OtherToken(at, isYear ? year.end : month.end);
      }
    }
    if (_has(RegExp('[/:$_anyDash]'), end) && _has(_digit, end + 1)) {
      // The whole run goes, so that no part of a date is taken for an amount.
      final run = _dateRun.matchAsPrefix(_text, at)!;
      return OtherToken(at, run.end, isPart: _part.hasMatch(run[0]!));
    }
    if (_has(RegExp(r'[\p{L}\p{M}\p{N}]', unicode: true), end)) {
      final unit = currencyWordAt(_text, _folded, end, _held);
      if (unit == null || unit.kind == WordKind.joiner) {
        return _plainWord(at, _wordRun.matchAsPrefix(_text, end)!.end);
      }
    }
    // "20,-" is a price without cents.
    final dash = RegExp('[.,][$_anyDash]+(?!\\d)').matchAsPrefix(_text, end);
    return NumberToken(at, dash?.end ?? end, number, isGlued: isGlued);
  }

  /// Whether a currency or its small unit comes next.
  bool _hasUnitAt(int from) {
    var at = from;
    while (_has(_space, at)) {
      at++;
    }
    if (at >= _text.length) return false;
    final word = currencyWordAt(_text, _folded, at, _held);
    return word != null &&
        (word.kind == WordKind.currency || word.kind == WordKind.minorUnit) &&
        word.follows;
  }

  Token _otherAt(int at) {
    if (_dashes.contains(_text[at])) {
      return DashToken(
        at,
        at + 1,
        opensWord: at == 0 || _has(RegExp(r'[\s(:]'), at - 1),
        closesWord: at + 1 == _text.length || _has(RegExp(r'[\s)]'), at + 1),
      );
    }
    final word = _wordRun.matchAsPrefix(_text, at);
    if (word == null) return MarkToken(at, at + 1, _text[at]);
    if (_folded.substring(at, word.end) == 'x') {
      return MarkToken(at, word.end, 'x');
    }
    return _plainWord(at, word.end);
  }

  Token _plainWord(int at, int end) {
    final run = _folded.substring(at, end);
    // "ب20": Arabic writes "for" and "to" stuck to the number.
    final joined = _arabicPrefix.firstMatch(run);
    if (joined != null) return OtherToken(at, at + joined.end);
    // "taxi12,500": the digits belong to the number that follows.
    if (_has(RegExp('[.,\u066b\u066c]'), end) && _has(_digit, end + 1)) {
      final digits = _digitsAtTheEnd.firstMatch(run);
      if (digits != null && digits.start > 0) {
        return OtherToken(at, at + digits.start);
      }
    }
    return OtherToken(
      at,
      end,
      isTimes: _times.hasMatch(run),
      isPart: _signOfPart.hasMatch(run),
    );
  }
}
