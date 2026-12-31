import 'package:engines/src/ledger/budget_line.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';

/// What the save of an expense does to a limit it counts in (`ENG-011` rule 9).
final class LimitEffect {
  const new({required this.stood, required this.after});

  /// The limit before the save. One that is corrected counts in it as it was.
  final LineState stood;

  /// The limit with the expense as it will be.
  final LineState after;

  bool get isOver => after.remaining.isNegative;
  bool get crosses => isOver && !stood.remaining.isNegative;
}

/// The [effects] in the order they are worth telling: a limit that is crossed,
/// one that was over already, then the one with the smallest share left.
List<LimitEffect> mostTelling(Iterable<LimitEffect> effects) => [...effects]
  ..sort(
    (a, b) => a.crosses == b.crosses
        ? byShareLeft(a.after, b.after)
        : a.crosses
        ? -1
        : 1,
  );

/// Orders limits by the share that is left of what could be spent, the smallest
/// first. A share has no currency.
int byShareLeft(LineState a, LineState b) {
  final (hasA, hasB) = (a.available.minor > 0, b.available.minor > 0);
  // Where nothing could be spent, there is no share.
  if (hasA != hasB) return hasA ? 1 : -1;
  if (!hasA) return a.remaining.minor.compareTo(b.remaining.minor);
  return (BigInt.from(a.remaining.minor) * BigInt.from(b.available.minor))
      .compareTo(
        BigInt.from(b.remaining.minor) * BigInt.from(a.available.minor),
      );
}

/// What is over the limits of a period in one currency, above zero, and what is
/// left in the others beside it: neither is taken off the other.
typedef OverLimits = ({Money over, Money left});

/// The total over the [lines] of one period, one for each currency, in the
/// order of their codes (`ENG-011` rule 12). What a category and its group are
/// both over is the same money, and counts once.
List<OverLimits> overLimits(
  Iterable<({String categoryId, String? groupId, LineState state})> lines,
) {
  final byCode = <String, List<({String id, String? group, Money left})>>{};
  for (final (:categoryId, :groupId, :state) in lines) {
    (byCode[state.limit.currency.code] ??= []).add((
      id: categoryId,
      group: groupId,
      left: state.remaining,
    ));
  }
  return [
    for (final code in byCode.keys.toList()..sort())
      _over(byCode[code]!, Currency.of(code)),
  ];
}

OverLimits _over(
  List<({String id, String? group, Money left})> lines,
  Currency currency,
) {
  final none = Money.zero(currency);
  Money larger(Money a, Money b) => a > b ? a : b;
  final ids = {for (final line in lines) line.id};
  // What the categories are over, by the group that has a limit too.
  final inside = <String, Money>{};
  for (final (id: _, :group, :left) in lines) {
    if (group != null && ids.contains(group)) {
      inside[group] = (inside[group] ?? none) + larger(-left, none);
    }
  }
  var (over, rest) = (none, none);
  for (final (:id, :group, :left) in lines) {
    if (group != null && ids.contains(group)) continue;
    over += larger(larger(-left, none), inside[id] ?? none);
    rest += larger(left, none);
  }
  return (over: over, left: rest);
}
