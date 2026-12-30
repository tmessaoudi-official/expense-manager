import 'package:expense_manager/platform/phone_reminders.dart';
import 'package:expense_manager/reminders/reminders.dart';
import 'package:flutter/services.dart';

/// For the tests that are of something else. The real one works on after the
/// last frame, where the time of a test stands still: the ledger would wait for
/// it for ever to close.
final class IdleKeeper extends ReminderKeeper {
  @override
  Future<void> settle() async {}
}

/// The notifications of a phone, in memory. It writes down what it is told, in
/// [told].
final class FakeReminders implements PhoneReminders {
  new();

  Allowed allowance = (toShow: true, isExact: true);

  /// What the user says to the question of the phone.
  Allowed? answer;
  final Map<int, PhoneReminder> held = {};
  final Map<int, PhoneReminder> tray = {};
  final List<String> told = [];

  /// The numbers that this phone refuses.
  final Set<int> refused = {};

  /// Those whose hour comes while they are handed over.
  final Set<int> tooLate = {};
  ReminderNames? names;
  ReminderTap? launchedBy;
  void Function(ReminderTap)? tap;
  Future<void> Function()? beforeHold;

  /// The hour of one comes.
  void show(int number) => tray[number] = held.remove(number)!;

  static HeldReminder _heldOf(PhoneReminder one) =>
      (number: one.number, title: one.title, body: one.body, mark: one.mark);

  @override
  Future<void> begin(
    ReminderNames names,
    void Function(ReminderTap) onTap,
  ) async {
    told.add('begin ${names.channel}');
    this.names = names;
    tap = onTap;
  }

  @override
  Future<ReminderTap?> startedBy() async => launchedBy;

  @override
  Future<List<HeldReminder>> waiting() async => [...held.values.map(_heldOf)];

  @override
  Future<List<HeldReminder>> shown() async => [...tray.values.map(_heldOf)];

  /// Like the package, it takes none whose hour has come.
  @override
  Future<void> hold(PhoneReminder one) async {
    await beforeHold?.call();
    if (tooLate.contains(one.number)) throw ArgumentError.value(one.at);
    if (refused.contains(one.number)) {
      throw PlatformException(code: 'refused');
    }
    told.add('hold ${one.title}');
    held[one.number] = one;
  }

  @override
  Future<void> drop(HeldReminder one) async {
    final (:number, title: _, body: _, :mark) = one;
    told.add('drop $number');
    held.remove(number);
    if (tray[number]?.mark == mark) tray.remove(number);
  }

  @override
  Future<void> dropAll() async {
    told.add('drop all');
    held.clear();
    tray.clear();
  }

  @override
  Future<Allowed> allowed() async => allowance;

  @override
  Future<void> askToShow() async {
    told.add('ask to show');
    allowance = answer ?? allowance;
  }

  @override
  Future<void> askToBeExact() async {
    told.add('ask to be exact');
    allowance = answer ?? allowance;
  }

  @override
  Future<void> openSettings() async => told.add('settings');
}
