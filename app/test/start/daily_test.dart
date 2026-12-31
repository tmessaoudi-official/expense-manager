import 'dart:async';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:engines/engines.dart' show Day;
import 'package:expense_manager/ledger/health.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/network.dart';
import 'package:expense_manager/platform/phone_reminders.dart';
import 'package:expense_manager/reminders/reminders.dart';
import 'package:expense_manager/start/daily.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:store/store.dart';
import 'package:workmanager/workmanager.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import '../rates/network.dart';
import '../reminders/bills.dart';
import '../reminders/fake_reminders.dart';

final class _Vault implements KeyVault {
  KeyReading reading = const KeyAbsent();
  bool isBroken = false;

  @override
  Future<KeyReading> read() async =>
      isBroken ? throw StateError('Livret 5200') : reading;

  @override
  Future<void> write(Uint8List key) async => reading = KeyFound(key);
}

final class _System implements Workmanager {
  int asked = 0;

  @override
  Object? noSuchMethod(Invocation invocation) {
    switch (invocation.memberName) {
      case #initialize:
        break;
      case #registerPeriodicTask:
        asked++;
        expect(
          invocation.namedArguments[#existingWorkPolicy],
          ExistingPeriodicWorkPolicy.keep,
        );
      default:
        // An iPhone refuses most of what an Android phone answers.
        throw UnsupportedError('${invocation.memberName}');
    }
    return Future<void>.value();
  }
}

/// What the system does once a day with the app closed
/// (docs/spec/06-architecture.md §8). A real encrypted file, as on a phone.
void main() {
  late Directory folder;
  late _Vault vault;
  late RecordingNetwork network;
  late FakeReminders reminders;

  setUp(() {
    reminders = FakeReminders();
    folder = Directory.systemTemp.createTempSync('daily');
    vault = _Vault();
    network = RecordingNetwork();
  });
  tearDown(() => folder.deleteSync(recursive: true));

  ProviderContainer phone({bool isInBackground = false, bool canLook = true}) =>
      ProviderContainer(
        overrides: [
          if (!canLook)
            dailyLookProvider.overrideWith((_) => throw const StoreFailure(5)),
          ledgerFolderProvider.overrideWithValue(Future.syncValue(folder)),
          keyVaultProvider.overrideWithValue(vault),
          networkProvider.overrideWithValue(network),
          phoneRemindersProvider.overrideWithValue(reminders),
          phoneLocalesProvider.overrideWithValue(() => const [Locale('fr')]),
          clockProvider.overrideWithValue(() => testNow),
          if (isInBackground)
            openerProvider.overrideWithValue(Opener.background),
        ],
      );

  /// Opens the ledger as the app does, and closes it again.
  Future<void> inTheApp(Future<void> Function(Store) use) async {
    final app = phone();
    final opening = await app.read(openingProvider.future) as StoreOpened;
    await use(opening.store);
    await opening.store.close();
    app.dispose();
  }

  Future<void> theDay() => runDailyTask(phone(isInBackground: true));

  test('the missing rates are there before the app is opened', () async {
    await inTheApp(fillLedger);
    network.answer = ratesOf({'EURTND': '3.3512'}, ['2026-12-21']);
    await theDay();
    expect(network.asked, isNotEmpty);
    await inTheApp((store) async {
      final rates = await store.rates.watchOn(testDay).first;
      expect([for (final rate in rates) '${rate.value}'], contains('3.3512'));
    });
  });

  Future<void> aBill(Store store) async =>
      await remindedBill(store, await oneBank(store), Day(2027, 1, 5));

  test('the reminders are set again before the app is opened', () async {
    await inTheApp(aBill);
    await theDay();
    expect(reminders.held, isNotEmpty);
  });

  test('another time zone sets the reminders, and asks for nothing', () async {
    await inTheApp(aBill);
    await runReminderTask(phone(isInBackground: true));
    expect(reminders.held, isNotEmpty);
    expect(network.asked, isEmpty);
    await inTheApp((store) async {
      expect(await store.settings.read(SettingKey.healthDay), isNull);
    });
  });

  test('the ledger is looked at before the app is opened', () async {
    await inTheApp(fillLedger);
    network.answer = (_) => Completer<Response>().future;
    await runDailyTask(
      phone(isInBackground: true),
      within: const Duration(milliseconds: 200),
    );
    await inTheApp((store) async {
      expect(await store.settings.read(SettingKey.healthDay), '2026-12-22');
    });
  });

  test(
    'the rates are asked even when the ledger cannot be looked at',
    () async {
      await inTheApp(fillLedger);
      network.answer = ratesOf({'EURTND': '3.3512'}, ['2026-12-21']);
      await runDailyTask(phone(isInBackground: true, canLook: false));
      expect(network.asked, isNotEmpty);
      await inTheApp((store) async {
        final rates = await store.rates.watchOn(testDay).first;
        expect([for (final rate in rates) '${rate.value}'], contains('3.3512'));
      });
    },
  );

  test('without a connection the day ends quietly', () async {
    await inTheApp(fillLedger);
    await theDay();
    expect(network.asked, hasLength(1));
  });

  test('a service that never answers is given up before the system stops '
      'the app', () async {
    await inTheApp(fillTravels);
    network.answer = (_) => Completer<Response>().future;
    final spent = Stopwatch()..start();
    await runDailyTask(
      phone(isInBackground: true),
      within: const Duration(milliseconds: 200),
    );
    expect(spent.elapsed, lessThan(const Duration(seconds: 10)));
    expect(network.asked, hasLength(1));
  });

  test('nothing is created before the app was opened once', () async {
    await theDay();
    expect(folder.listSync(), isEmpty);
    expect(vault.reading, isA<KeyAbsent>());
    expect(network.asked, isEmpty);
  });

  test('a phone still locked is left alone', () async {
    await inTheApp(fillLedger);
    vault.reading = const KeyLocked();
    await theDay();
    expect(network.asked, isEmpty);
  });

  test('a failure tells the system nothing of the ledger', () async {
    vault.isBroken = true;
    await expectLater(
      theDay(),
      throwsA(
        isA<DailyTaskFailed>().having(
          (failure) => '$failure',
          'words',
          isNot(contains('Livret')),
        ),
      ),
    );
  });

  test('the ledger is closed when the day ends', () async {
    await inTheApp(fillLedger);
    await theDay();
    // The last one that closes a ledger tidies its journal away.
    expect(File('${folder.path}/ledger.db-wal').existsSync(), isFalse);
  });

  group('the system', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
      test('$platform is asked once at each start', () async {
        debugDefaultTargetPlatformOverride = platform;
        final system = _System();
        await askForDailyTask(system);
        expect(system.asked, 1);
      });
    }
  });

  test('an iPhone is told of the same task three times', () {
    // The system stops an app that asks for a task it did not announce.
    final announced = File('ios/Runner/Info.plist').readAsStringSync();
    expect(
      announced,
      matches(
        r'<key>BGTaskSchedulerPermittedIdentifiers</key>\s*<array>\s*'
        '<string>$dailyTaskName</string>',
      ),
    );
    expect(
      announced,
      matches(
        r'<key>UIBackgroundModes</key>\s*<array>\s*'
        r'<string>fetch</string>\s*</array>',
      ),
    );
    expect(
      File('ios/Runner/AppDelegate.swift').readAsStringSync(),
      contains('withIdentifier: "$dailyTaskName"'),
    );
  });
}
