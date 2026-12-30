import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

/// A button under a reminder. Each one opens the app, which does the rest.
enum ReminderButton {
  paid,
  received,
  moved,
  tomorrow,
  skip,
  plan,
  ended,

  /// The amount is typed next.
  amount,
  notReceived,
  notPaid,
}

/// The buttons a reminder can carry, together.
enum ReminderButtons {
  none([]),
  due([.paid, .tomorrow]),
  dueMove([.moved, .tomorrow]),
  missed([.paid, .skip]),
  missedIncome([.received, .skip]),
  missedMove([.moved, .skip]),
  trial([.plan]),
  planned([.ended]),
  check([.amount, .notPaid, .skip]),
  checkIncome([.amount, .notReceived, .skip]);

  new(this.all);

  final List<ReminderButton> all;
}

/// What the phone shows, and when. The mark comes back with it.
typedef PhoneReminder = ({
  int number,
  String title,
  String body,
  String mark,
  DateTime at,
  ReminderButtons buttons,
  bool isExact,
});

/// One that the phone holds, waiting or shown.
typedef HeldReminder = ({
  int number,
  String? title,
  String? body,
  String? mark,
});

/// The user came by a reminder, by one of its buttons or not.
typedef ReminderTap = ({String mark, ReminderButton? button});

/// What the phone lets the app do, and whether it keeps to the hour: where it
/// does not, a reminder can come later.
typedef Allowed = ({bool toShow, bool isExact});

/// The words of the phone that are not of one reminder.
typedef ReminderNames = ({String channel, Map<ReminderButton, String> buttons});

/// The notifications of the phone (docs/spec/06-architecture.md §8).
abstract interface class PhoneReminders {
  /// Before anything else, and again when the words change. It asks the user
  /// for nothing.
  Future<void> begin(ReminderNames names, void Function(ReminderTap) onTap);

  /// What the app was started by. Null when it was not by a reminder.
  Future<ReminderTap?> startedBy();

  Future<List<HeldReminder>> waiting();
  Future<List<HeldReminder>> shown();

  /// Takes the place of the one with the same number.
  Future<void> hold(PhoneReminder one);

  /// One that waits, or that is shown.
  Future<void> drop(HeldReminder one);
  Future<void> dropAll();

  Future<Allowed> allowed();

  /// The question of the phone. It may answer without asking.
  Future<void> askToShow();
  Future<void> askToBeExact();

  /// The page of the phone about this app.
  Future<void> openSettings();
}

final phoneRemindersProvider = Provider<PhoneReminders>(
  (ref) => PluginReminders(),
);

final class PluginReminders implements PhoneReminders {
  new();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _channel = 'reminders';

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation();
  IOSFlutterLocalNotificationsPlugin? get _iPhone =>
      _plugin.resolvePlatformSpecificImplementation();

  ReminderNames _names = (channel: '', buttons: const {});

  static ReminderTap? _tapOf(NotificationResponse? response) =>
      switch (response?.payload) {
        final mark? => (
          mark: mark,
          button: ReminderButton.values.asNameMap()[response!.actionId],
        ),
        null => null,
      };

  @override
  Future<void> begin(
    ReminderNames names,
    void Function(ReminderTap) onTap,
  ) async {
    _names = names;
    await _plugin.initialize(
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('ic_reminder'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
          notificationCategories: [
            for (final set in ReminderButtons.values)
              if (set.all.isNotEmpty)
                DarwinNotificationCategory(
                  set.name,
                  actions: [
                    for (final button in set.all)
                      DarwinNotificationAction.plain(
                        button.name,
                        names.buttons[button]!,
                        options: {DarwinNotificationActionOption.foreground},
                      ),
                  ],
                ),
          ],
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        if (_tapOf(response) case final tap?) onTap(tap);
      },
    );
  }

  @override
  Future<ReminderTap?> startedBy() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    return details?.didNotificationLaunchApp ?? false
        ? _tapOf(details!.notificationResponse)
        : null;
  }

  @override
  Future<List<HeldReminder>> waiting() async => [
    for (final one in await _plugin.pendingNotificationRequests())
      (number: one.id, title: one.title, body: one.body, mark: one.payload),
  ];

  @override
  Future<List<HeldReminder>> shown() async => [
    for (final one in await _plugin.getActiveNotifications())
      if (one.id case final number?)
        (
          number: number,
          title: one.title,
          body: one.body,
          // Android gives the tag of what it shows, and not the payload.
          mark: one.payload ?? one.tag,
        ),
  ];

  @override
  Future<void> hold(PhoneReminder one) async {
    Future<void> schedule(AndroidScheduleMode mode) => _plugin.zonedSchedule(
      id: one.number,
      title: one.title,
      body: one.body,
      payload: one.mark,
      // An instant. The hour of the wall was worked out by the app, which does
      // it again when the zone changes.
      scheduledDate: tz.TZDateTime.from(one.at, tz.UTC),
      androidScheduleMode: mode,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel,
          _names.channel,
          tag: one.mark,
          category: AndroidNotificationCategory.reminder,
          // The locked screen says that there is one, and not of what.
          visibility: NotificationVisibility.private,
          styleInformation: BigTextStyleInformation(one.body),
          actions: [
            for (final button in one.buttons.all)
              AndroidNotificationAction(
                button.name,
                _names.buttons[button]!,
                showsUserInterface: true,
              ),
          ],
        ),
        iOS: DarwinNotificationDetails(
          categoryIdentifier: one.buttons == .none ? null : one.buttons.name,
        ),
      ),
    );
    if (!one.isExact) return await schedule(.inexactAllowWhileIdle);
    try {
      await schedule(.exactAllowWhileIdle);
    } on PlatformException {
      // The user took that right back a moment ago: late is better than never.
      await schedule(.inexactAllowWhileIdle);
    }
  }

  @override
  Future<void> drop(HeldReminder one) =>
      _plugin.cancel(id: one.number, tag: one.mark);

  @override
  Future<void> dropAll() => _plugin.cancelAll();

  @override
  Future<Allowed> allowed() async {
    if (Platform.isAndroid) {
      return (
        toShow: await _android?.areNotificationsEnabled() ?? false,
        isExact: await _android?.canScheduleExactNotifications() ?? false,
      );
    }
    final all = await _iPhone?.checkPermissions();
    return (toShow: all?.isEnabled ?? false, isExact: true);
  }

  @override
  Future<void> askToShow() async {
    await _android?.requestNotificationsPermission();
    await _iPhone?.requestPermissions(alert: true, sound: true);
  }

  @override
  Future<void> askToBeExact() async {
    await _android?.requestExactAlarmsPermission();
  }

  @override
  Future<void> openSettings() async {
    await _plugin.openAppNotificationSettings();
  }
}
