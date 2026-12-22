import 'package:decimal/decimal.dart';

/// Reads a rate as the user types it: digits, and one point or comma. Null for
/// anything else, and for zero.
Decimal? parseRate(String text) {
  final written = String.fromCharCodes([
    for (final rune in text.trim().runes) _latin(rune),
  ]).replaceAll(',', '.');
  if (!RegExp(r'^\d{1,12}(\.\d{1,10})?$').hasMatch(written)) return null;
  final value = Decimal.parse(written);
  return value > Decimal.zero ? value : null;
}

/// Arabic and Persian digits, and the Arabic decimal separator.
int _latin(int rune) => switch (rune) {
  >= 0x660 && <= 0x669 => rune - 0x660 + 0x30,
  >= 0x6F0 && <= 0x6F9 => rune - 0x6F0 + 0x30,
  0x66B => 0x2C,
  _ => rune,
};
