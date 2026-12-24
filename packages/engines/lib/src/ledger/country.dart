import 'package:engines/src/ledger/entry.dart';
import 'package:engines/src/time/day.dart';

/// Any country the app knows nothing about: the code ISO 3166 leaves to its
/// users.
const otherCountry = 'ZZ';

/// The rules of one country, as shipped with the app (`CUR-006`).
final class RulePack {
  const new({
    required this.country,
    required this.version,
    required this.validFrom,
    required this.isEnabled,
  });

  final String country;
  final int version;
  final Day validFrom;
  final bool isEnabled;
}

/// Tunisia has a pack without anything in it, and it is off: the app says
/// nothing about Tunisian rules.
final List<RulePack> shippedRulePacks = [
  RulePack(
    country: 'FR',
    version: 1,
    validFrom: Day(2026, 1, 1),
    isEnabled: true,
  ),
  RulePack(
    country: 'TN',
    version: 1,
    validFrom: Day(2026, 1, 1),
    isEnabled: false,
  ),
];

/// Where the money of [payment] was spent: what the user said, else the country
/// of its account.
String countryOf(Payment payment, {required String account}) =>
    payment.country ?? account;

/// Whether what rests on the rules of [country] may speak about money spent in
/// [spentIn] on a day (`GRD-014`). Every feature tied to a country asks this.
bool rulesApply(
  String country, {
  required String spentIn,
  required Day on,
  List<RulePack>? packs,
}) {
  if (country != spentIn) return false;
  RulePack? inForce;
  for (final pack in packs ?? shippedRulePacks) {
    if (pack.country == country &&
        pack.validFrom <= on &&
        (inForce == null || pack.version >= inForce.version)) {
      inForce = pack;
    }
  }
  return inForce?.isEnabled ?? false;
}
