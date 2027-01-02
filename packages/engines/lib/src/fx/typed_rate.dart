import 'package:decimal/decimal.dart';

import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/exact.dart';

/// The currencies a rate is told for one unit of, the first one first: one euro
/// is so many dinars, never the other way round. They are the ones worth more
/// than nearly all others, so the figure is above one.
const _oneOf = [
  'KWD', 'BHD', 'OMR', 'JOD', 'GBP', 'EUR', 'CHF', 'USD', 'CAD', 'AUD', //
  'SGD', 'NZD', 'TND',
];

/// Two currencies in the direction people say their rate, before any is known.
({Currency base, Currency quote}) asSaid(Currency a, Currency b) {
  int place(Currency currency) => switch (_oneOf.indexOf(currency.code)) {
    -1 => _oneOf.length,
    final place => place,
  };
  return place(b) < place(a) ? (base: b, quote: a) : (base: a, quote: b);
}

/// The same rate for one unit of the other currency.
Decimal turned(Decimal rate) {
  final exact = rate.toRational();
  return significant(exact.denominator, exact.numerator);
}

/// Whether a rate that was [typed] is so far from the [known] one of the same
/// two currencies that a digit or the direction is likely to be wrong: more
/// than half as high again, or as much lower (`ENG-013` rule 6).
bool isFarFrom(Decimal typed, Decimal known) {
  final two = Decimal.fromInt(2);
  final three = Decimal.fromInt(3);
  return typed * two > known * three || known * two > typed * three;
}

/// Reads a rate as the user types it. Null for zero, which is no rate.
Decimal? parseRate(String text) => switch (parseNumber(text)) {
  final value? when value > Decimal.zero => value,
  _ => null,
};

/// Reads a number without a sign as the user types it: digits, and one point or
/// comma. Null for anything else.
///
/// In a language that [commaPartsThousands], "1,000" is a thousand.
Decimal? parseNumber(String text, {bool commaPartsThousands = false}) {
  if (commaPartsThousands && _parted.hasMatch(text.trim())) {
    return parseNumber(text.replaceAll(',', ''));
  }
  final written = String.fromCharCodes([
    for (final rune in text.trim().runes) _latin(rune),
  ]).replaceAll(',', '.');
  if (!RegExp(r'^\d{1,12}(\.\d{1,10})?$').hasMatch(written)) return null;
  return Decimal.parse(written);
}

final _parted = RegExp(r'^\d{1,3}(,\d{3})+(\.\d+)?$');

/// Arabic and Persian digits, and the Arabic decimal separator.
int _latin(int rune) => switch (rune) {
  >= 0x660 && <= 0x669 => rune - 0x660 + 0x30,
  >= 0x6F0 && <= 0x6F9 => rune - 0x6F0 + 0x30,
  0x66B => 0x2C,
  _ => rune,
};
