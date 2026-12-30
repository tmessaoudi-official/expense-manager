/// The reminders that the phone was given, beside those that are wanted now
/// (`ENG-012` rules 5 to 7). Here every hour is an instant.
library;

import 'package:engines/src/reminders/reminders.dart';
import 'package:engines/src/time/day.dart';

/// What makes one reminder and no other: see [Reminder.same].
typedef ReminderKey = (ReminderKind, String, Day, String);

enum PlannedState {
  /// The phone has it, or should.
  scheduled,

  /// It is in sight.
  delivered,

  /// The user came by it.
  opened,

  /// Its time passed and the phone keeps no trace of it. That does not prove
  /// that it was never shown.
  missed,
}

/// One that was given to the phone.
typedef Planned = ({DateTime at, PlannedState state});

/// How late a phone may be before a reminder that still waits is lost. Without
/// the right to be exact, Android groups them.
const reminderPatience = Duration(hours: 2);

/// What the phone tells of the reminders it has.
final class OnPhone {
  const new({this.waiting = const {}, this.shown = const {}});

  /// Those whose hour it still waits for.
  final Set<ReminderKey> waiting;

  /// Those that are in sight.
  final Set<ReminderKey> shown;
}

/// What the plan becomes at [now]. One that is no longer wanted and was never
/// due is out of it. The phone is then made to hold those that are
/// `scheduled`, and nothing else.
Map<ReminderKey, Planned> planReminders({
  required Map<ReminderKey, DateTime> wanted,
  required Map<ReminderKey, Planned> plan,
  required OnPhone phone,
  required DateTime now,

  /// When one comes that is late: its hour was moved to one that is gone. It is
  /// asked of the instant that it had, which is still ahead.
  required DateTime Function(DateTime) atOnce,
  int most = remindersHanded,
}) {
  final next = <ReminderKey, Planned>{};
  final ahead = <ReminderKey, DateTime>{
    for (final MapEntry(:key, value: at) in wanted.entries)
      if (at.isAfter(now)) key: at,
  };
  for (final MapEntry(:key, value: one) in plan.entries) {
    if (one.state != .scheduled) {
      // Out of sight, and the user never came by it: they may not have seen it.
      final isGone = one.state == .delivered && !phone.shown.contains(key);
      next[key] = isGone ? (at: one.at, state: .missed) : one;
      // Told once, also when its hour was moved since.
      ahead.remove(key);
    } else if (!one.at.isAfter(now)) {
      next[key] = (at: one.at, state: _past(key, one.at, phone, now));
      ahead.remove(key);
    } else if (wanted[key] case final at? when !at.isAfter(now)) {
      // Its hour was moved to one that is gone: in another zone, or by the
      // user. It is late, and not forgotten.
      ahead[key] = atOnce(one.at);
    }
  }
  final nearest = ahead.entries.toList()
    ..sort((a, b) => a.value.compareTo(b.value));
  for (final MapEntry(:key, value: at) in nearest.take(most)) {
    next[key] = (at: at, state: .scheduled);
  }
  return next;
}

PlannedState _past(ReminderKey key, DateTime at, OnPhone phone, DateTime now) {
  if (phone.shown.contains(key)) return .delivered;
  if (phone.waiting.contains(key)) {
    return now.difference(at) < reminderPatience ? .scheduled : .missed;
  }
  return .missed;
}
