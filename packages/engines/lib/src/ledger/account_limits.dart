import 'package:engines/src/ledger/entry.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';
import 'package:engines/src/time/holidays.dart';

/// What happens beyond a limit: the entry is stopped, or another account pays
/// the rest.
enum BeyondLimit { stop, rest }

/// Why an account does not pay all of an amount.
enum LimitReason { weekday, holiday, dayMost, balance }

/// What an account pays of an amount, and what is left for another one.
typedef LimitShare = ({Money share, Money rest, LimitReason? reason});

/// How much an account pays in a day, and on which days it pays nothing
/// (`LED-014`).
final class AccountLimits {
  const new({
    required this.beyond,
    this.dayMostMinor,
    this.closedWeekdays = const {},
    this.holidaysOf,
    this.restAccountId,
  });

  /// In minor units of the currency of the account, above zero. Null without a
  /// most.
  final int? dayMostMinor;

  /// 1 for Monday to 7 for Sunday.
  final Set<int> closedWeekdays;

  /// One of [holidayCountries]. Null when public holidays change nothing.
  final String? holidaysOf;
  final BeyondLimit beyond;

  /// Set exactly when [beyond] is [BeyondLimit.rest].
  final String? restAccountId;

  /// Why nothing is paid on [day] at all.
  LimitReason? closedOn(Day day) {
    if (closedWeekdays.contains(day.weekday)) return .weekday;
    final country = holidaysOf;
    if (country != null && isHoliday(day, country)) return .holiday;
    return null;
  }

  /// What the account still pays on [day], when its purchases of that day took
  /// [spent] from it, zero or more. Null when nothing limits it.
  Money? leftOn(Day day, {required Money spent}) {
    final nothing = Money.zero(spent.currency);
    if (closedOn(day) != null) return nothing;
    final most = dayMostMinor;
    if (most == null) return null;
    final left = Money(most, spent.currency) - spent;
    return left < nothing ? nothing : left;
  }

  /// What the account pays of [amount], above zero (`ENG-033`). [balance] is
  /// what it holds on that day, when that is known: it counts only when another
  /// account pays the rest.
  LimitShare shareOf(
    Money amount, {
    required Day day,
    required Money spent,
    Money? balance,
  }) {
    final nothing = Money.zero(amount.currency);
    final left = leftOn(day, spent: spent);
    var share = amount;
    LimitReason? reason;
    if (left != null && left < share) {
      share = left;
      reason = closedOn(day) ?? .dayMost;
    }
    if (beyond == .rest && balance != null) {
      final held = balance < nothing ? nothing : balance;
      if (held < share) (share, reason) = (held, .balance);
    }
    return (share: share, rest: amount - share, reason: reason);
  }
}

/// The parts of a purchase that [share] pays, and those of the rest: in their
/// order, the one where [share] ends cut in two (`ENG-033` rule 6). [share] has
/// the sign of the parts, and is never more than their sum.
(List<Split>, List<Split>) divideParts(List<Split> parts, Money share) {
  final mine = <Split>[];
  final theirs = <Split>[];
  var left = share;
  for (final part in parts) {
    if (left.isZero) {
      theirs.add(part);
    } else if (part.amount.minor.abs() <= left.minor.abs()) {
      mine.add(part);
      left -= part.amount;
    } else {
      mine.add(part.of(left));
      theirs.add(part.of(part.amount - left));
      left = Money.zero(share.currency);
    }
  }
  return (mine, theirs);
}

/// The parts of a purchase that two accounts paid, as the user typed them: the
/// one that was cut is whole again.
List<Split> joinParts(List<Split> mine, List<Split> theirs) {
  if (mine.isEmpty || theirs.isEmpty) return [...mine, ...theirs];
  final last = mine.last;
  final first = theirs.first;
  if (last.categoryId != first.categoryId || last.memo != first.memo) {
    return [...mine, ...theirs];
  }
  return [
    ...mine.take(mine.length - 1),
    last.of(last.amount + first.amount),
    ...theirs.skip(1),
  ];
}
