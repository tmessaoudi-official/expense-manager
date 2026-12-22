import 'package:engines/src/money/currency_table.dart';

/// A currency of ISO 4217, with what CLDR says about showing it.
final class Currency {
  const new(
    this.code, {
    required this.numericCode,
    required this.storageExponent,
    required this.displayDigits,
    required this.cashDigits,
    required this.cashStep,
    required this.isAccountable,
    required this.defaultSymbol,
    required this.nameEn,
    required this.nameFr,
    required this.nameAr,
    required this.oneEn,
    required this.manyEn,
    required this.oneFr,
    required this.manyFr,
  });

  final String code;
  final String numericCode;

  /// Decimals of the standard. This alone decides how an amount is stored.
  final int storageExponent;

  /// Decimals shown. The Iraqi dinar stores 3 and shows none.
  final int displayDigits;
  final int cashDigits;

  /// Step of cash amounts in stored minor units, 0 for none.
  final int cashStep;

  /// False for metals, test codes and the like: they cannot hold an account.
  final bool isAccountable;
  final String defaultSymbol;
  final String nameEn;
  final String nameFr;
  final String nameAr;
  final String oneEn;
  final String manyEn;
  final String oneFr;
  final String manyFr;

  static const String isoListVersion = isoListVersionOfTable;
  static const String cldrVersion = cldrVersionOfTable;

  static Iterable<Currency> get all => currencyTable.values;
  static Iterable<Currency> get accountable =>
      all.where((currency) => currency.isAccountable);

  static Currency? tryOf(String code) => currencyTable[code];

  static Currency of(String code) =>
      tryOf(code) ?? (throw ArgumentError.value(code, 'code', 'no such code'));

  /// The main currency of a country, by its two-letter code.
  static Currency? ofCountry(String country) =>
      currencyTable[countryCurrency[country]];

  @override
  String toString() => code;
}
