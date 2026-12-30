import 'package:engines/src/fx/conversion.dart';
import 'package:engines/src/money/money.dart';

/// A repayment at the rate of its own day, in the currency of the purchase. It
/// is estimated while a rate can still move the repayment itself.
typedef Returned = ({Conversion value, bool isEstimated});

/// What came back for a purchase (`LED-011`), in the currency of the purchase.
final class CameBack {
  const new({
    required this.back,
    required this.missing,
    required this.beyond,
    required this.isEstimated,
    required this.unconverted,
  });

  /// [cost] is what was paid, above zero. When it [isEstimated] itself, so is
  /// all that is told of it.
  factory of(
    Money cost,
    Iterable<Returned> returned, {
    bool isEstimated = false,
  }) {
    var whole = Money.zero(cost.currency);
    var rests = isEstimated;
    var unconverted = 0;
    for (final (:value, :isEstimated) in returned) {
      switch (value) {
        case Converted(:final money, :final rate):
          whole += money;
          rests |= isEstimated || rate != null;
        case Unconverted():
          unconverted++;
      }
    }
    final none = Money.zero(cost.currency);
    final isWhole = whole >= cost;
    return CameBack(
      back: isWhole ? cost : whole,
      missing: isWhole ? none : cost - whole,
      beyond: isWhole ? whole - cost : none,
      isEstimated: rests,
      unconverted: unconverted,
    );
  }

  /// What of it is for the share [paid] of a purchase [of] so much.
  CameBack forShare(Money paid, {required Money of}) {
    final shares = [paid.minor.abs(), (of - paid).minor.abs()];
    Money share(Money all) => all.allocate(shares).first;
    return CameBack(
      back: share(back),
      missing: paid.abs() - share(back),
      beyond: share(beyond),
      isEstimated: isEstimated,
      unconverted: unconverted,
    );
  }

  /// What the purchase costs less: never more than it cost.
  final Money back;

  /// What has not come back yet.
  final Money missing;

  /// What came back beyond the purchase: money in.
  final Money beyond;

  /// Whether a rate can still move it.
  final bool isEstimated;

  /// How many repayments lower nothing, for want of a rate.
  final int unconverted;
}

/// The [parts] of a purchase once [back] of it came back: each is lowered by
/// its share, and together they are lowered by exactly that.
List<Money> lessBack(List<Money> parts, Money back) {
  if (back.isZero) return parts;
  final shares = back.allocate([for (final part in parts) part.minor.abs()]);
  return [for (final (index, part) in parts.indexed) part + shares[index]];
}
