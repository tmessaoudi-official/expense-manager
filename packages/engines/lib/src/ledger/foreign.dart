import 'package:decimal/decimal.dart';

import 'package:engines/src/fx/conversion.dart';
import 'package:engines/src/ledger/entry.dart';
import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// What a merchant charged in another currency than the account's (`CUR-003`).
final class ForeignAmount {
  const new({
    required this.original,
    required this.status,
    this.source,
    this.rate,
    this.rateDay,
    this.reference,
  });

  /// On the same side as the amount of the entry: below zero when it was paid.
  final Money original;

  /// `estimated` until the bank says what it took, then `realised` for ever.
  /// `unconverted` while no rate is known: the entry then counts for nothing,
  /// and says so.
  final FxStatus status;
  final FxSource? source;

  /// Units of the account's currency for one unit of the original.
  final Decimal? rate;
  final Day? rateDay;

  /// The stored rate its cost is measured against. The store finds it.
  final FxRate? reference;
}

/// What [original] takes from an account in [into], as far as the [rates] tell.
({Money amount, ForeignAmount foreign, AppliedRate? rate}) estimate(
  Money original,
  Currency into, {
  required Iterable<FxRate> rates,
  required Day day,
}) => switch (convert(original, into, rates: rates, day: day)) {
  Converted(:final money, :final rate?) => (
    amount: money,
    rate: rate,
    foreign: ForeignAmount(
      original: original,
      status: FxStatus.estimated,
      source: rate.isDerived
          ? FxSource.derived
          : rate.provider == FxProvider.user
          ? FxSource.user
          : FxSource.reference,
      rate: rate.value,
      rateDay: rate.day,
    ),
  ),
  _ => (
    amount: Money.zero(into),
    rate: null,
    foreign: ForeignAmount(original: original, status: FxStatus.unconverted),
  ),
};

/// The parts of a purchase once its amount is [total]: the same shares, adding
/// up exactly. They are the shares of what was typed, where that is known: each
/// new rate starts from there, and never from the rounding of the last one.
List<Split> rescale(List<Split> parts, Money total) {
  final shares = [
    for (final part in parts) (part.original ?? part.amount).minor.abs(),
  ];
  if (parts.length == 1 || shares.every((share) => share == 0)) {
    return [
      for (final (index, part) in parts.indexed)
        part.of(index == 0 ? total : Money.zero(total.currency)),
    ];
  }
  final amounts = total.allocate(shares);
  return [for (final (index, part) in parts.indexed) part.of(amounts[index])];
}
