import 'package:expense_manager/backup/backup_file.dart';
import 'package:expense_manager/backup/passphrase_mark.dart';
import 'package:expense_manager/lock/lock_keeper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../backup/fake_files.dart';
import '../phone.dart';

void main() {
  late Store store;
  late Duration uptime;
  late LockKeeper keeper;

  LockKeeper made() =>
      LockKeeper(uptime: () => uptime, clock: () => testNow, cost: cheap);

  setUp(() {
    store = memoryStore();
    uptime = const Duration(hours: 5);
    keeper = made();
  });
  tearDown(() => store.close());

  Future<String?> setting(SettingKey key) => store.settings.read(key);

  Future<void> fail(int times) async {
    for (var i = 0; i < times; i++) {
      uptime += await keeper.waitLeft(store);
      expect(await keeper.tryPin(store, '0000'), LockTry.wrong);
    }
  }

  Future<void> backUp(String passphrase) async => await store.settings.write(
    .lockPassphrase,
    PassphraseMark.of(await sharedKeyOf(passphrase, cost: cheap)),
    now: testNow,
  );

  test('off until a PIN is chosen', () async {
    expect(await keeper.isOn(store), isFalse);
    await keeper.switchOn(store, '2580');
    expect(await keeper.isOn(store), isTrue);
    expect(await keeper.tryPin(store, '2581'), LockTry.wrong);
    expect(await keeper.tryPin(store, '2580'), LockTry.right);
    await keeper.switchOff(store);
    expect(await keeper.isOn(store), isFalse);
    for (final key in SettingKey.values) {
      if (key.isOfPhone) expect(await setting(key), isNull, reason: key.key);
    }
  });

  test(
    'the PIN itself is nowhere, and two of the same do not look so',
    () async {
      await keeper.switchOn(store, '25802580');
      final first = await setting(.lockPin);
      expect(first, isNot(contains('2580')));
      await keeper.switchOn(store, '25802580');
      expect(await setting(.lockPin), isNot(first));
    },
  );

  test(
    'without a PIN, or with one that cannot be read, none is right',
    () async {
      expect(await keeper.tryPin(store, ''), LockTry.wrong);
      for (final broken in ['', 'x', '{}', '{"key":"","salt":""}']) {
        await store.settings.write(.lockPin, broken, now: testNow);
        await store.settings.forget(.lockFailures);
        expect(await keeper.isOn(store), isTrue, reason: broken);
        expect(await keeper.tryPin(store, ''), LockTry.wrong, reason: broken);
      }
    },
  );

  test('five wrong ones, then 30 seconds, doubled up to 15 minutes', () async {
    await keeper.switchOn(store, '2580');
    await fail(4);
    expect(await keeper.waitLeft(store), Duration.zero);
    for (final seconds in [30, 60, 120, 240, 480, 900, 900, 900]) {
      await fail(1);
      expect(await keeper.waitLeft(store), Duration(seconds: seconds));
    }
  });

  test('during the wait not even the right one is looked at', () async {
    await keeper.switchOn(store, '2580');
    await fail(5);
    uptime += const Duration(seconds: 29);
    expect(await keeper.tryPin(store, '2580'), LockTry.waiting);
    expect(await setting(.lockFailures), '5');
    uptime += const Duration(seconds: 1);
    expect(await keeper.tryPin(store, '2580'), LockTry.right);
    // Then all begins again.
    await fail(4);
    expect(await keeper.waitLeft(store), Duration.zero);
  });

  test('the app that is closed and opened again waits as long', () async {
    await keeper.switchOn(store, '2580');
    await fail(6);
    uptime += const Duration(seconds: 10);
    keeper = made();
    expect(await keeper.waitLeft(store), const Duration(seconds: 50));
  });

  test('the phone was restarted: the whole wait, and no longer', () async {
    await keeper.switchOn(store, '2580');
    await fail(5);
    uptime = const Duration(seconds: 40);
    expect(await keeper.waitLeft(store), const Duration(seconds: 30));
    uptime += const Duration(seconds: 12);
    expect(await keeper.waitLeft(store), const Duration(seconds: 18));
  });

  test('a try counts before it is looked at', () async {
    await keeper.switchOn(store, '2580');
    final answer = keeper.tryPin(store, '2580');
    // Killed here, it was one.
    while (await setting(.lockFailures) == null) {}
    expect(await setting(.lockFailures), '1');
    expect(await answer, LockTry.right);
    expect(await setting(.lockFailures), isNull);
  });

  test('two at once are one', () async {
    await keeper.switchOn(store, '2580');
    final answers = await Future.wait([
      keeper.tryPin(store, '0000'),
      keeper.tryPin(store, '2580'),
    ]);
    expect(answers, [LockTry.wrong, LockTry.busy]);
    expect(await setting(.lockFailures), '1');
  });

  test('a try that cannot be counted is none', () async {
    await keeper.switchOn(store, '2580');
    await store.close();
    await expectLater(keeper.tryPin(store, '2580'), throwsA(anything));
    store = memoryStore();
  });

  test('the passphrase of the last backup opens it too', () async {
    await keeper.switchOn(store, '2580');
    expect(await keeper.hasPassphrase(store), isFalse);
    await backUp(backupWords);
    expect(await keeper.hasPassphrase(store), isTrue);
    expect(await setting(.lockPassphrase), isNot(contains(backupWords)));
    expect(await keeper.tryPassphrase(store, 'x$backupWords'), LockTry.wrong);
    expect(await setting(.lockFailures), '1');
    expect(await keeper.tryPassphrase(store, backupWords), LockTry.right);
    await backUp('une autre phrase');
    expect(await keeper.tryPassphrase(store, backupWords), LockTry.wrong);
    // The PIN does not open what asks for the passphrase.
    expect(await keeper.tryPassphrase(store, '2580'), LockTry.wrong);
  });

  test('the passphrase is known before the lock is on, and after', () async {
    await backUp(backupWords);
    await keeper.switchOn(store, '2580');
    expect(await keeper.hasPassphrase(store), isTrue);
    await keeper.switchOff(store);
    expect(await keeper.hasPassphrase(store), isTrue);
  });

  test('a finger forgets the wrong ones', () async {
    await keeper.switchOn(store, '2580');
    await fail(5);
    await keeper.wasOpened(store);
    expect(await keeper.waitLeft(store), Duration.zero);
    expect(await setting(.lockFailures), isNull);
  });

  test('another PIN takes the place of the one before', () async {
    await keeper.switchOn(store, '2580');
    await store.settings.write(.lockBiometrics, 'on', now: testNow);
    await store.settings.write(.lockTimeout, '300', now: testNow);
    await fail(5);
    await keeper.switchOn(store, '1470');
    expect(await keeper.waitLeft(store), Duration.zero);
    expect(await keeper.tryPin(store, '2580'), LockTry.wrong);
    expect(await keeper.tryPin(store, '1470'), LockTry.right);
    expect(await setting(.lockBiometrics), 'on');
    expect(await setting(.lockTimeout), '300');
  });
}
