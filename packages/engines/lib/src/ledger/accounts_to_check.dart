/// Which accounts are to be checked this month (`ENG-044`).
library;

import 'package:engines/src/time/day.dart';
import 'package:engines/src/time/month.dart';

/// The day of the month from which the app asks for it: what was paid by card
/// in the last days of the month before is at the bank by then.
const dayToCheck = 3;

/// Whether an account is to be checked, is checked, or has [still] what it had.
enum CheckState { toCheck, checked, still }

/// Whether the card of the first page and the reminder have begun (rule 5).
bool isTimeToCheck(Day today) => today.day >= dayToCheck;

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
