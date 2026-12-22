import 'package:engines/engines.dart';

/// Where an account can be. The app knows something about France and Tunisia;
/// any other country is "ZZ", the code ISO 3166 leaves to its users.
enum Place {
  france('FR'),
  tunisia('TN'),
  other('ZZ');

  new(this.code);

  final String code;

  static Place of(String code) =>
      values.firstWhere((place) => place.code == code, orElse: () => other);

  /// Most accounts in [currency] are there.
  static Place ofCurrency(Currency currency) => switch (currency.code) {
    'EUR' => france,
    'TND' => tunisia,
    _ => other,
  };
}

/// The currencies offered first.
final List<Currency> usualCurrencies = [Currency.of('EUR'), Currency.of('TND')];

/// The currency of a first account, from where the phone is set.
Currency currencyOfPhone(String? country) =>
    usualCurrencies[country == Place.tunisia.code ? 1 : 0];
