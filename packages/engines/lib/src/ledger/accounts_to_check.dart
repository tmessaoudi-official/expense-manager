/// Which accounts are to be checked this month (`ENG-044`).
library;

import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';
import 'package:engines/src/time/month.dart';

/// The day of the month from which the app asks for it: what was paid by card
/// in the last days of the month before is at the bank by then.
const dayToCheck = 3;

/// Whether an account is to be checked, is checked, or has [still] what it had.
enum CheckState { toCheck, checked, still }

/// Whether the card of the first page and the reminder have begun (rule 5).
bool isTimeToCheck(Day today) => today.day >= dayToCheck;

/// How many sums [isMadeOf] looks at before it gives up.
const _mostSums = 5000;

/// Whether some of [amounts], or none, make exactly [sum] (rule 2): what was
/// bought on the day of a count came before it, or after it, and nothing tells
/// which. With so many that they cannot all be tried, whether they could.
bool isMadeOf(Money sum, Iterable<Money> amounts) {
  final zero = Money.zero(sum.currency);
  final all = [
    for (final one in amounts)
      if (!one.isZero) one,
  ]..sort((a, b) => b.abs().compareTo(a.abs()));
  var least = zero;
  var most = zero;
  for (final one in all) {
    one.isNegative ? least += one : most += one;
  }
  var left = sum < least || sum > most ? <Money>{} : {sum};
  for (final one in all) {
    if (left.isEmpty || left.contains(zero)) break;
    if (left.length > _mostSums) return true;
    one.isNegative ? least -= one : most -= one;
    left = {
      for (final some in left)
        for (final rest in [some, some - one])
          if (rest >= least && rest <= most) rest,
    };
  }
  return left.contains(zero);
}

/// Where an account in use is this month.
///
/// [checkedOn] is the day of its last check: a statement, a count, or an
/// opening balance that the user gave. [agrees] tells whether what it confirmed
/// is still what the entries say. [moved] counts what moved since and that
/// nothing confirmed. [writtenOn] is the day the account was written down.
CheckState checkState({
  required Day? checkedOn,
  required bool agrees,
  required bool isEmpty,
  required int moved,
  required Day writtenOn,
  required Day today,
}) {
  final month = Month.of(today);
  final isThisMonth = checkedOn != null && checkedOn >= month.first.addDays(-1);
  return switch (null) {
    _ when !agrees => .toCheck,
    _ when isThisMonth => .checked,
    _ when Month.of(writtenOn) == month => .still,
    _ when moved > 0 => .toCheck,
    _ when checkedOn == null && !isEmpty => .toCheck,
    _ => .still,
  };
}
