import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/currency_table.dart';
import 'package:engines/src/money/exact.dart';
import 'package:engines/src/money/money.dart';

enum SymbolPosition { before, after }

enum DigitsStyle { latin, arabicIndic }

/// How one locale writes money. Generated from CLDR.
final class LocaleFormat {
  const new({
    required this.pattern,
    required this.decimalSeparator,
    required this.groupSeparator,
    required this.minusSign,
    required this.symbols,
    this.arabicMinusSign,
  });

  final String pattern;
  final String decimalSeparator;
  final String groupSeparator;
  final String minusSign;
  final String? arabicMinusSign;
  final Map<String, String> symbols;
}

Iterable<String> get supportedLocales => localeTable.keys;

/// The locale itself, else its language. Arabic always follows Tunisia: plain
/// Arabic in CLDR swaps the two separators.
String _known(String locale) {
  if (localeTable.containsKey(locale)) return locale;
  return switch (locale.split(RegExp('[-_]')).first) {
    'fr' => 'fr-FR',
    'ar' => 'ar-TN',
    _ => 'en-GB',
  };
}

/// One row of the entity `CurrencyFormat` (docs/spec/02-data-model.md).
final class CurrencyFormat {
  factory of(String locale, Currency currency) {
    final known = _known(locale);
    final format = localeTable[known]!;
    return CurrencyFormat._(
      locale: known,
      currency: currency,
      symbol: format.symbols[currency.code] ?? currency.code,
      format: format,
    );
  }

  const new _({
    required this.locale,
    required this.currency,
    required this.symbol,
    required this._format,
  });

  final String locale;
  final Currency currency;
  final String symbol;
  final LocaleFormat _format;

  String get pattern => _format.pattern;
  String get decimalSeparator => _format.decimalSeparator;
  String get groupSeparator => _format.groupSeparator;

  SymbolPosition get symbolPosition =>
      pattern.indexOf('¤') < pattern.indexOf('#')
      ? SymbolPosition.before
      : SymbolPosition.after;

  /// The direction marks of the pattern and of the symbol, null without any.
  String? get bidiMarks {
    final marks = RegExp('[\u200e\u200f\u061c]')
        .allMatches('$pattern$symbol')
        .map((match) => match[0])
        .join();
    return marks.isEmpty ? null : marks;
  }

  String write(Money money, DigitsStyle digits) {
    final arabic = digits == DigitsStyle.arabicIndic;
    final shown = _shown(money);
    final number = _number(
      shown,
      decimal: arabic ? '\u066b' : decimalSeparator,
      group: arabic ? '\u066c' : groupSeparator,
    );
    final forms = pattern.split(';');
    final negative = shown.isNegative;
    // Without a form of its own, a negative amount is the positive one with a
    // minus sign before it.
    final form = !negative
        ? forms.first
        : (forms.length > 1 ? forms[1] : '-${forms.first}');
    final minus = arabic
        ? (_format.arabicMinusSign ?? _format.minusSign)
        : _format.minusSign;
    final text = _fill(form.replaceFirst('-', minus), number);
    return arabic ? _arabicDigits(text) : text;
  }

  /// The symbol where it goes beside [number], which is already written.
  String around(String number) => _fill(pattern.split(';').first, number);

  String _fill(String form, String number) => form
      .replaceFirst(RegExp('[#0.,]+'), number)
      .replaceFirstMapped(RegExp('¤(?=[0-9])'), (_) => '$symbol$_gap')
      .replaceFirst('¤', symbol);

  /// CLDR separates a symbol made of letters from the digits that follow it.
  String get _gap =>
      RegExp(r'\p{S}$', unicode: true).hasMatch(symbol) ? '' : '\u00a0';

  /// The amount in displayed decimals: fewer than stored for some currencies.
  BigInt _shown(Money money) => divideHalfToEven(
    BigInt.from(money.minor),
    powerOfTen(currency.storageExponent - currency.displayDigits),
  );

  String _number(
    BigInt shown, {
    required String decimal,
    required String group,
  }) {
    final places = currency.displayDigits;
    final digits = shown.abs().toString().padLeft(places + 1, '0');
    final whole = groupDigits(
      digits.substring(0, digits.length - places),
      group,
    );
    if (places == 0) return whole;
    return '$whole$decimal${digits.substring(digits.length - places)}';
  }
}

/// [digits] with [separator] between groups of three.
String groupDigits(String digits, String separator) => digits.replaceAllMapped(
  RegExp(r'\d(?=(\d{3})+$)'),
  (match) => '${match[0]}$separator',
);

String _arabicDigits(String text) => text.replaceAllMapped(
  RegExp('[0-9]'),
  (match) => String.fromCharCode(0x660 + int.parse(match[0]!)),
);

/// An amount as the screens show it (`FND-005`).
String formatMoney(
  Money money, {
  required String locale,
  DigitsStyle digits = DigitsStyle.latin,
}) => CurrencyFormat.of(locale, money.currency).write(money, digits);
