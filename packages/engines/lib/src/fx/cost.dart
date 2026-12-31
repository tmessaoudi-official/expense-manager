import 'package:decimal/decimal.dart';

import 'package:engines/src/fx/conversion.dart';
import 'package:engines/src/ledger/entry.dart';
import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/exact.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// What a conversion cost against the reference rate (`ENG-003`). It is
/// computed when it is shown and never stored.
sealed class ConversionCost {
  const new({required this.otherFees});

  /// Fees in another currency than the cost. They are never added to it.
  final List<Money> otherFees;
}

final class KnownCost extends ConversionCost {
  const new({
    required this.amount,
    required this.reference,
    required this.basisPoints,
    required this.rate,
    required this.total,
    required super.otherFees,
  });

  /// Below zero when the user did better than the reference.
  final Money amount;

  /// What the reference rate would have given.
  final Money reference;

  /// The share of [reference], in hundredths of a per cent, without the fees.
  /// Null when the reference rounds to nothing.
  final int? basisPoints;

  final AppliedRate rate;

  /// The cost and the fees of the same currency.
  final Money total;
}

/// There is no reference rate. The cost is not zero: nobody knows it.
final class UnknownCost extends ConversionCost {
  const new({required super.otherFees});
}

/// The cost of [of], with its fees that have a rate. Null when it is no
/// conversion, or has no cost yet: an estimate is made with the reference.
ConversionCost? costOfEntry(Entry of) {
  final fees = [
    for (final fee in of.fees)
      if (!fee.isWaiting) fee.amount,
  ];
  return switch (of) {
    Transfer(:final sent, :final received)
        when sent.currency != received.currency =>
      costOfTransfer(
        sent: sent,
        received: received,
        reference: of.reference,
        day: of.day,
        fees: fees,
      ),
    Payment(:final amount, :final foreign?)
        when foreign.status == FxStatus.realised =>
      costOfPayment(
        amount: amount,
        original: foreign.original,
        reference: foreign.reference,
        day: of.day,
        fees: fees,
      ),
    _ => null,
  };
}

/// What several conversions cost, fees included (`INS-006`). One currency is
/// never added to another. How many of them nobody knows the cost of stands
/// apart: they are in no sum.
typedef CostTogether = ({List<Money> costs, int known, int unknown});

CostTogether costTogether(Iterable<ConversionCost> all) {
  final costs = <String, Money>{};
  void add(Money money) => costs[money.currency.code] =
      (costs[money.currency.code] ?? Money.zero(money.currency)) + money;
  var known = 0;
  var unknown = 0;
  for (final one in all) {
    switch (one) {
      case KnownCost(:final total, :final otherFees):
        known++;
        add(total);
        otherFees.forEach(add);
      case UnknownCost():
        unknown++;
    }
  }
  return (
    costs: [
      for (final money in costs.values)
        if (!money.isZero) money,
    ],
    known: known,
    unknown: unknown,
  );
}

/// The cost of a transfer, in the currency that arrived.
ConversionCost costOfTransfer({
  required Money sent,
  required Money received,
  required FxRate? reference,
  required Day day,
  List<Money> fees = const [],
}) => _cost(
  from: sent.abs(),
  into: received.currency,
  reference: reference,
  day: day,
  fees: fees,
  missing: (reference) => reference - received.abs(),
);

/// The cost of a purchase in another currency, in the one of the account. Both
/// amounts have the sign of the movement.
ConversionCost costOfPayment({
  required Money amount,
  required Money original,
  required FxRate? reference,
  required Day day,
  List<Money> fees = const [],
}) => _cost(
  from: original.abs(),
  into: amount.currency,
  reference: reference,
  day: day,
  fees: fees,
  missing: (reference) =>
      amount.isNegative ? amount.abs() - reference : reference - amount,
);

ConversionCost _cost({
  required Money from,
  required Currency into,
  required FxRate? reference,
  required Day day,
  required List<Money> fees,
  required Money Function(Money reference) missing,
}) {
  final same = [
    for (final fee in fees)
      if (fee.currency.code == into.code) fee,
  ];
  final others = [
    for (final fee in fees)
      if (fee.currency.code != into.code) fee,
  ];
  if (reference == null) return UnknownCost(otherFees: fees);
  final rate = AppliedRate.of(reference, from: from.currency, day: day);
  final wanted = rate.apply(from, into);
  final cost = missing(wanted);
  return KnownCost(
    amount: cost,
    reference: wanted,
    basisPoints: wanted.isZero
        ? null
        : checkedInt(
            divideHalfToEven(
              BigInt.from(cost.minor) * powerOfTen(4),
              BigInt.from(wanted.minor),
            ),
          ),
    rate: rate,
    total: Money.sum([cost, ...same], into),
    otherFees: others,
  );
}

/// What a conversion made on [day] would be measured against, before it is
/// saved. The store keeps the same one.
FxRate? yardstickOf({
  required Currency from,
  required Currency to,
  required List<FxRate> rates,
  required Day day,
}) {
  final rate = selectRate(from: from, to: to, rates: rates, day: day);
  if (rate == null) return null;
  return rate.id == null
      ? FxRate.derived(rate, from: from, to: to)
      : rates.firstWhere((stored) => stored.id == rate.id);
}

/// The rate the user got: [to] divided by [from], in major units.
Decimal realisedRate({required Money from, required Money to}) => significant(
  BigInt.from(to.minor).abs() * powerOfTen(from.currency.storageExponent),
  BigInt.from(from.minor).abs() * powerOfTen(to.currency.storageExponent),
);
