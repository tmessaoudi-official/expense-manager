import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/currency_format.dart';
import 'package:engines/src/money/money.dart';

/// An amount being typed on the keypad, key by key. The keypad knows the
/// currency, so nothing typed on it is ambiguous.
final class TypedAmount {
  const new() : _text = '', isKept = false, _isGuess = false;

  const new _(this._text, {this.isKept = false}) : _isGuess = false;

  /// A usual amount in the place of the real one: the first digit starts anew.
  new guess(Money money)
    : _text = TypedAmount.of(money)._text,
      isKept = true,
      _isGuess = true;

  /// What the keys would be for [money], without its sign. One that was worked
  /// out from what is typed now is not [isKept].
  factory of(Money money, {bool isKept = true}) {
    final places = money.currency.storageExponent;
    final digits = money.minor.abs().toString().padLeft(places + 1, '0');
    final whole = digits.substring(0, digits.length - places);
    final decimals = digits.substring(digits.length - places);
    return TypedAmount._(
      decimals.replaceAll('0', '').isEmpty ? whole : '$whole.$decimals',
      isKept: isKept,
    );
  }

  /// Reads back a [saved] text. Anything else gives an empty amount.
  factory read(String saved) =>
      RegExp(r'^\d{0,12}(\.\d{0,4})?$').hasMatch(saved)
      ? TypedAmount._(saved, isKept: saved.isNotEmpty)
      : const TypedAmount();

  /// Digits, and a point where the decimals start.
  final String _text;

  /// Whether it was there before anyone typed: an amount that is hidden stays
  /// so until a key changes it (`TRU-004`).
  final bool isKept;

  final bool _isGuess;

  String get saved => _text;
  bool get isEmpty => _text.isEmpty;
  bool get hasPoint => _text.contains('.');

  /// Twelve digits before the point leave room for sums over a lifetime.
  static const _mostWhole = 12;

  TypedAmount digit(int digit, Currency currency) {
    if (_isGuess) return const TypedAmount().digit(digit, currency);
    final point = _text.indexOf('.');
    if (point >= 0
        ? _text.length - point > currency.storageExponent
        : _text.length >= _mostWhole) {
      return this;
    }
    return TypedAmount._(_text == '0' ? '$digit' : '$_text$digit');
  }

  TypedAmount point(Currency currency) => _isGuess
      ? const TypedAmount().point(currency)
      : hasPoint || currency.storageExponent == 0
      ? this
      : TypedAmount._('${isEmpty ? '0' : _text}.');

  TypedAmount erase() =>
      isEmpty ? this : TypedAmount._(_text.substring(0, _text.length - 1));

  /// The same amount with the decimals [currency] has: what is shown is what
  /// is saved.
  TypedAmount fitted(Currency currency) {
    final point = _text.indexOf('.');
    final places = currency.storageExponent;
    if (point < 0 || _text.length - point - 1 <= places && places > 0) {
      return this;
    }
    return TypedAmount._(
      _text.substring(0, places == 0 ? point : point + 1 + places),
      isKept: isKept,
    );
  }

  /// The amount in minor units. Decimals [currency] does not have are left out,
  /// which happens only after a change of currency.
  Money money(Currency currency) {
    final [whole, ...decimals] = _text.split('.');
    final places = currency.storageExponent;
    final rest = (decimals.isEmpty ? '' : decimals.single).padRight(
      places,
      '0',
    );
    final digits = '$whole${rest.substring(0, places)}';
    return Money(digits.isEmpty ? 0 : int.parse(digits), currency);
  }

  /// As [locale] writes it, with the decimals typed so far and no symbol.
  String written(String locale, Currency currency) {
    final format = CurrencyFormat.of(locale, currency);
    final [whole, ...decimals] = _text.split('.');
    return [
      groupDigits(whole.isEmpty ? '0' : whole, format.groupSeparator),
      ...decimals,
    ].join(format.decimalSeparator);
  }

  @override
  bool operator ==(Object other) =>
      other is TypedAmount && other._text == _text;

  @override
  int get hashCode => _text.hashCode;
}
