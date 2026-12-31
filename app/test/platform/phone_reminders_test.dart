import 'package:expense_manager/platform/phone_reminders.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

/// What Android is told, and what it tells: of what it shows, it gives the tag
/// and never the payload (its source, version 23.2.0).
void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final calls = <MethodCall>[];
  final tray = <Map<String, Object?>>[];

  setUp(() {
    debugDefaultTargetPlatformOverride = .android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    calls.clear();
    tray.clear();
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call);
      return switch (call.method) {
        'getActiveNotifications' => tray,
        'initialize' => true,
        _ => null,
      };
    });
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  test('what it shows is known by the mark it was given', () async {
    final phone = PluginReminders();
    await phone.begin((
      channel: 'Rappels',
      buttons: {for (final button in ReminderButton.values) button: 'Fait'},
    ), (_) {});
    calls.clear();
    await phone.hold((
      number: 7,
      title: 'Énergie',
      body: 'À payer le mardi 5 janvier.',
      mark: 'a|1|exact',
      at: DateTime.utc(2100),
      buttons: .due,
      isExact: true,
    ));
    final given = calls.single.arguments as Map;
    final android = given['platformSpecifics'] as Map;
    expect((given['payload'], android['tag']), ('a|1|exact', 'a|1|exact'));

    // Its hour comes.
    tray.add({
      'id': given['id'],
      'channelId': 'reminders',
      'tag': android['tag'],
      'title': given['title'],
      'body': given['body'],
    });
    final [shown] = await phone.shown();
    expect((shown.number, shown.mark), (7, 'a|1|exact'));

    await phone.drop(shown);
    expect(calls.last.method, 'cancel');
    expect(calls.last.arguments, {'id': 7, 'tag': 'a|1|exact'});
  });
}
