import 'package:engines/src/money/currency_format.dart';
import 'package:engines/src/money/exact.dart';
import 'package:engines/src/money/money.dart';

/// Both units, one then many, for the two currencies of daily use.
const _names = {
  ('TND', 'fr'): ('dinar', 'dinars', 'millime', 'millimes'),
  ('TND', 'en'): ('dinar', 'dinars', 'millime', 'millimes'),
  ('EUR', 'fr'): ('euro', 'euros', 'centime', 'centimes'),
  ('EUR', 'en'): ('euro', 'euros', 'cent', 'cents'),
};

/// Repeats an amount with the name of each unit, so that a wrong reading can be
/// heard: "14 dinars 500 millimes" (`ENG-004` rule 1). French, else English.
String echoInWords(Money money, {required String locale}) {
  final language = locale.split(RegExp('[-_]')).first == 'fr' ? 'fr' : 'en';
  final currency = money.currency;
  final unit = powerOfTen(currency.storageExponent);
  final all = BigInt.from(money.minor).abs();
  final major = all ~/ unit;
  final minor = all % unit;

  String counted(BigInt count, String one, String many) {
    // Zero is singular in French and plural in English.
    final single = language == 'fr' ? count < BigInt.two : count == BigInt.one;
    final group = CurrencyFormat.of(locale, currency).groupSeparator;
    return '${groupDigits('$count', group)} ${single ? one : many}';
  }

  final names = _names[(currency.code, language)];
  final parts = <String>[];
  if (names != null) {
    final (one, many, oneSmall, manySmall) = names;
    if (major > BigInt.zero || minor == BigInt.zero) {
      parts.add(counted(major, one, many));
    }
    if (minor > BigInt.zero) parts.add(counted(minor, oneSmall, manySmall));
  } else {
    final (one, many) = language == 'fr'
        ? (currency.oneFr, currency.manyFr)
        : (currency.oneEn, currency.manyEn);
    parts.add(counted(major, one, many));
    if (minor > BigInt.zero) {
      final digits = '$minor'.padLeft(currency.storageExponent, '0');
      parts.add('$digits/$unit');
    }
  }
  return '${money.isNegative ? '-' : ''}${parts.join(' ')}';
}
