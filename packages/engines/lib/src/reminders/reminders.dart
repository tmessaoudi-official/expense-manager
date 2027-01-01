/// What the phone should remind of, and when (`ENG-012`). It is worked out
/// each time from the ledger. Hours are those of the wall, wherever the phone
/// is: whoever travels is reminded at the same hour there.
library;

import 'package:engines/src/ledger/accounts_to_check.dart';
import 'package:engines/src/reminders/reminder_plan.dart';
import 'package:engines/src/series/expected.dart';
import 'package:engines/src/time/day.dart';
import 'package:engines/src/time/month.dart';

/// How far ahead reminders are worked out (rule 3).
const daysReminded = 60;

/// How many are given to the phone at once (rule 6). An iPhone keeps 64 for
/// each app and forgets the others without a word.
const remindersHanded = 48;

/// A minute of a day on the wall: 540 is nine in the morning.
typedef Moment = ({Day day, int minute});

int _order(Moment one, Moment other) => switch (one.day.compareTo(other.day)) {
  0 => one.minute.compareTo(other.minute),
  final days => days,
};

enum ReminderKind {
  /// A bill is due (`NTF-001`).
  due,

  /// A trial is about to end (`NTF-002`).
  trialEnds,

  /// The last day to cancel is near (`NTF-003`).
  lastDay,

  /// A payment was expected and is not there (`NTF-004`).
  missed,

  /// The day that the user chose to cancel by is near (`NTF-008`).
  plannedEnd,

  /// A limit will not last until its period ends (`NTF-007`).
  pace,

  /// A pocket is expected to run short (`NTF-005`).
  shortfall,

  /// The last day of use of money is near (`NTF-009`).
  expires,

  /// That day has passed and some is left (`NTF-011`). It goes on and off with
  /// [expires].
  expired,

  /// An amount that varies is to be told (`NTF-010`).
  check,

  /// The lunar year of what is saved is complete (`NTF-012`).
  lunarYear,

  /// The card of an account is to be used before the month ends (`NTF-013`).
  cardUse,

  /// The accounts are to be checked, once a month (`NTF-014`).
  accounts,
}

/// How long before it a pocket that runs short is said (rule 3).
const daysWarned = 10;

/// The day of the one warning that a pocket gets, when it is expected to end
/// its first day [below] zero then. That day moves with each purchase: a
/// warning that was [told] of a day covers the ten days around it, until that
/// day has passed and the money is to be missing on another one. One that
/// [isDueToday] was seen before, as a new one, and its hour has yet to come.
/// Null when there is nothing to say.
Day? warnedAbout(
  Day? below, {
  required Day today,
  required Iterable<Day> told,
  bool isDueToday = false,
}) {
  if (below == null) return null;
  final ahead = below.daysSince(today);
  if (ahead == 0 && isDueToday) return below;
  int apart(Day one) => one.daysSince(below).abs();
  bool isPast(Day one) => one < today;
  final near = [
    for (final one in told)
      if (apart(one) <= daysWarned && (ahead <= 0 || !isPast(one))) one,
  ]..sort((a, b) => apart(a).compareTo(apart(b)));
  // One whose day has passed holds only while no other does.
  final open = near.where((one) => !isPast(one)).firstOrNull;
  if (open ?? near.firstOrNull case final one?) return one;
  // Below zero since today, nobody needs to be told.
  return ahead > 0 && ahead <= daysWarned ? below : null;
}

/// The hours when nothing rings, from a minute of the day to another, which can
/// be the next day. The same minute twice is no quiet at all.
final class QuietHours {
  const new({this.from = 22 * 60, this.to = 8 * 60});

  final int from;
  final int to;

  /// [at], or the end of the quiet hours when it is inside them (rule 4).
  Moment after(Moment at) {
    final (:day, :minute) = at;
    if (from <= to) {
      return minute >= from && minute < to ? (day: day, minute: to) : at;
    }
    if (minute >= from) return (day: day.addDays(1), minute: to);
    return minute < to ? (day: day, minute: to) : at;
  }
}

/// What can remind of itself: a bill, a subscription, a transfer or an income
/// that comes back, an account whose money has a last day or whose card is to
/// be used each month, the lunar year of what is saved, or all the accounts
/// together when they are to be checked.
final class Reminded {
  const new({
    required this.id,
    this.isReminderOn = true,
    this.leadDays = 3,
    this.isAutopay = false,
    this.isIncome = false,
    this.open = const [],
    this.asked = const {},
    this.snoozed = const {},
    this.trialEndsOn,
    this.cancelBefore,
    this.plannedEndOn,
    this.lastDays = const [],
    this.passed = const [],
    this.yearEnds = const [],
    this.monthsToUse = const [],
    this.monthsToCheck = const [],
  });

  final String id;

  /// Whether its due dates are announced.
  final bool isReminderOn;

  /// How long before, when the user pays it by hand.
  final int leadDays;
  final bool isAutopay;
  final bool isIncome;

  /// The dates that nothing settled and that the user did not skip.
  final List<Day> open;

  /// Those of [open] whose amount is asked for (`ENG-035`).
  final Set<Day> asked;

  /// "Later": the day it comes back, for some of these dates, or of [passed].
  final Map<Day, Day> snoozed;
  final Day? trialEndsOn;

  /// The last day to cancel, when it is known.
  final Day? cancelBefore;

  /// The day the user means to cancel by.
  final Day? plannedEndOn;

  /// The last days of use of what is left on an account (`ENG-034`).
  final List<Day> lastDays;

  /// Those that have passed, while something is left of what they were of.
  final List<Day> passed;

  /// The days a lunar year is complete, until its trace is kept (`ENG-032`).
  final List<Day> yearEnds;

  /// The months, of now and to come, in which its card was not used yet
  /// (`ENG-039`).
  final List<Month> monthsToUse;

  /// The months, of now and to come, in which accounts are to be checked
  /// (`ENG-044`).
  final List<Month> monthsToCheck;
}

/// The day of [month] on which the accounts are asked about.
Day _checkedFrom(Month month) => month.first.addDays(dayToCheck - 1);

/// Whether what a reminder of that [kind] said [about] a date still waits for
/// the user.
bool isStillOpen(
  Reminded one, {
  required ReminderKind kind,
  required Day about,
  required Day today,
}) => switch (kind) {
  .due || .missed || .check => one.open.contains(about),
  .trialEnds => one.trialEndsOn == about && about >= today,
  .lastDay => one.cancelBefore == about && about >= today,
  .plannedEnd => one.plannedEndOn == about,
  .expires => one.lastDays.contains(about) && about >= today,
  .expired => one.passed.contains(about),
  .lunarYear => one.yearEnds.contains(about),
  .cardUse =>
    about >= today && one.monthsToUse.any((month) => month.last == about),
  .accounts => one.monthsToCheck.any((month) => _checkedFrom(month) == about),
  // Of a limit or of a pocket, and of nothing that comes back.
  .pace || .shortfall => false,
};

/// One reminder. Two that are [same] are one, whatever their hour became. The
/// nearest comes first.
final class Reminder implements Comparable<Reminder> {
  const new({
    required this.kind,
    required this.id,
    required this.about,
    required this.step,
    required this.at,
  });

  final ReminderKind kind;

  /// Of what comes back, of the limit or of the account. For a pocket, its
  /// currency.
  final String id;

  /// The date it speaks of. For a limit, the first day of its period. For a
  /// card to use, the last day of the month.
  final Day about;

  /// Which one of those about that date: how many days before, or `later` and
  /// the day it was put off to.
  final String step;
  final Moment at;

  ReminderKey get same => (kind, id, about, step);

  @override
  int compareTo(Reminder other) {
    for (final order in [
      _order(at, other.at),
      kind.index.compareTo(other.kind.index),
      about.compareTo(other.about),
      id.compareTo(other.id),
      step.compareTo(other.step),
    ]) {
      if (order != 0) return order;
    }
    return 0;
  }
}

/// What the user chose for all reminders.
final class ReminderRules {
  const new({
    this.minute = 9 * 60,
    this.quiet = const QuietHours(),
    this.off = const {.pace, .accounts},
  });

  /// When they fire, unless it is quiet then.
  final int minute;
  final QuietHours quiet;

  /// The kinds that are not wanted. That of the limits (`BUD-003`) and that of
  /// the accounts (`NTF-014`) are only for who asked.
  final Set<ReminderKind> off;

  /// The first time that reminders come after [now]: for what was not known the
  /// day before.
  Moment next(Moment now) {
    // At the end of quiet hours, those of the evening before may come.
    for (var ahead = -1; ; ahead++) {
      final at = quiet.after((day: now.day.addDays(ahead), minute: minute));
      if (_order(at, now) > 0) return at;
    }
  }
}

/// The reminders of [all] from [today] on, the nearest first. Those of that day
/// whose hour has passed are there too: whoever compares them with the phone
/// needs to know that they were wanted, back to the day [since]: who flies east
/// is there tomorrow at once.
List<Reminder> wantedReminders(
  Iterable<Reminded> all, {
  required Day today,
  Day? since,
  ReminderRules rules = const ReminderRules(),
}) {
  final last = today.addDays(daysReminded);
  final found = <Reminder>[
    for (final one in all)
      for (final (:kind, :about, :step, :at) in _of(one, rules))
        if (!rules.off.contains(kind == .expired ? ReminderKind.expires : kind))
          Reminder(
            kind: kind,
            id: one.id,
            about: about,
            step: step,
            at: rules.quiet.after(at),
          ),
  ]..removeWhere((one) => one.at.day < (since ?? today) || one.at.day > last);
  return found..sort();
}

/// Whether the date [about] was put off to [later] since the reminder of that
/// [step] was due: another takes its place. It is read from the step, since an
/// hour is another day in another country.
bool isReplaced(Day about, {required String step, required Day? later}) =>
    later != null &&
    (step.startsWith(_later)
            ? Day.parse(step.substring(_later.length))
            : about.addDays(-int.parse(step))) <
        later;

const _later = 'later ';

/// The day of the month a card to use is first told of.
const _dayToUse = 20;

typedef _Slot = ({ReminderKind kind, Day about, String step, Moment at});

Iterable<_Slot> _of(Reminded one, ReminderRules rules) sync* {
  final minute = rules.minute;
  Iterable<_Slot> before(ReminderKind kind, Day about, Set<int> days) => [
    for (final ahead in days)
      (
        kind: kind,
        about: about,
        step: '$ahead',
        at: (day: about.addDays(-ahead), minute: minute),
      ),
  ];

  for (final day in one.open) {
    final later = one.snoozed[day];
    // Who wants no question is told of the day as of any other.
    final isAsked =
        one.asked.contains(day) && !rules.off.contains(ReminderKind.check);
    if (isAsked) {
      final isLater = later != null && later > day;
      yield (
        kind: .check,
        about: day,
        step: isLater ? '$_later$later' : '0',
        at: (day: isLater ? later : day, minute: minute),
      );
    }
    if (one.isReminderOn && !one.isIncome) {
      // An automatic charge needs nobody on its day.
      final days = one.isAutopay ? {1} : {one.leadDays, if (!isAsked) 0};
      yield* before(.due, day, days).where(
        // Put off: not before.
        (slot) => later == null || later < slot.at.day,
      );
      if (later != null && !(isAsked && later >= day)) {
        yield (
          kind: .due,
          about: day,
          step: '$_later$later',
          at: (day: later, minute: minute),
        );
      }
    }
    if (isAsked) continue;
    // The day it stops being due.
    yield (
      kind: .missed,
      about: day,
      step: '0',
      at: (day: day.addDays(daysDue + 1), minute: minute),
    );
  }
  if (one.trialEndsOn case final end?) yield* before(.trialEnds, end, {3, 1});
  if (one.cancelBefore case final end?) yield* before(.lastDay, end, {7, 1});
  if (one.plannedEndOn case final end?) yield* before(.plannedEnd, end, {3});
  for (final last in one.lastDays) {
    yield* before(.expires, last, {30, 7});
  }
  for (final day in [...one.passed, ...one.lastDays]) {
    final later = one.snoozed[day];
    yield (
      kind: .expired,
      about: day,
      step: later == null ? '-1' : '$_later$later',
      at: (day: later ?? day.addDays(1), minute: minute),
    );
  }
  for (final end in one.yearEnds) {
    yield* before(.lunarYear, end, {0});
  }
  for (final Month(:last) in one.monthsToUse) {
    yield* before(.cardUse, last, {last.day - _dayToUse, 5});
  }
  for (final month in one.monthsToCheck) {
    yield* before(.accounts, _checkedFrom(month), {0});
  }
}
