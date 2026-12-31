import 'package:engines/src/foresight/horizon.dart';
import 'package:engines/src/foresight/pocket_flow.dart';
import 'package:engines/src/foresight/safe_to_spend.dart';
import 'package:engines/src/foresight/usual_week.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// What a pocket leaves until an income, and what it is expected to hold in
///  the days to come: as it is, or as a purchase would make it.
final class PocketAhead {
  new({
    required this.balance,
    required this.buffer,
    required Iterable<PocketFlow> flows,
    required this.week,
    required this.spentToday,
    required this.today,
  }) : _flows = [...flows];

  final Money balance;
  final Money buffer;
  final List<PocketFlow> _flows;

  /// What is to be paid in these days, or late, and is counted nowhere: no rate
  /// is known.
  late final Set<PocketFlow> withoutRate = {
    ...safe.withoutRate,
    for (final one in horizon.flows)
      if (one.kind == .out && one.amount == null) one,
  };
  final Week week;

  /// What of the balance went today without a plan, above zero.
  final Money spentToday;
  final Day today;

  late final safe = SafeToSpend.of(
    balance: balance,
    buffer: buffer,
    flows: _flows,
    spentToday: spentToday,
    week: week,
    today: today,
  );

  late final horizon = Horizon.of(
    balance: balance,
    buffer: buffer,
    flows: _flows,
    week: week,
    today: today,
  );

  /// The same with a purchase that is only tried (`ENG-010` rule 7). Nothing of
  /// this one changes, and nothing is kept.
  PocketAhead withPurchase(Money amount, Day day) {
    if (amount.isNegative) throw ArgumentError.value(amount, 'amount');
    if (day < today) throw ArgumentError.value(day, 'day');
    return PocketAhead(
      balance: balance,
      buffer: buffer,
      flows: [
        ..._flows,
        PocketFlow(kind: .out, day: day, amount: amount),
      ],
      week: week,
      spentToday: spentToday,
      today: today,
    );
  }
}
