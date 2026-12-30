import 'dart:convert';

import 'package:engines/engines.dart';
import 'package:expense_manager/backup/backup_file.dart';
import 'package:expense_manager/backup/drive_backups.dart';
import 'package:expense_manager/backup/passphrase_mark.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/drive_client.dart';
import 'package:expense_manager/platform/network.dart';
import 'package:expense_manager/platform/secure_key_vault.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../phone.dart';
import 'fake_drive.dart';
import 'fake_files.dart';

void main() {
  late FakeDrive google;
  late FakeAccess access;
  late FakeSecrets secrets;
  late Store store;
  late DateTime now;
  late DriveBackups drive;

  Change change() {
    final made = testChange();
    return Change(at: now.toUtc(), today: dayOf(now), newId: made.newId);
  }

  setUp(() async {
    google = FakeDrive();
    access = FakeAccess();
    secrets = FakeSecrets();
    store = memoryStore();
    now = testNow;
    drive = DriveBackups(
      access: access,
      secrets: secrets,
      network: google,
      change: change,
      cost: cheap,
    );
  });
  tearDown(() => store.close());

  Future<String?> setting(SettingKey key) => store.settings.read(key);

  /// Connected, with a passphrase, every day, and something to send.
  Future<void> begin({DriveFrequency frequency = .day}) async {
    await fillOneAccount(store);
    await drive.connect(store);
    await drive.choosePassphrase(store, backupWords, frequency);
  }

  Future<void> write([int minor = -1000]) async {
    final eur = Currency.of('EUR');
    final account = (await store.accounts.watch().first).first.id!;
    await store.entries.save([
      Payment(
        accountId: account,
        day: dayOf(now),
        amount: Money(minor, eur),
        splits: [Split(amount: Money(minor, eur))],
      ),
    ], change());
  }

  /// Whatever changes a file or makes one.
  Iterable<Asked> written() =>
      google.requests.where((asked) => asked.method != 'GET');

  group('nothing goes before the user has said so', () {
    test('neither without an account', () async {
      await fillOneAccount(store);
      expect(await drive.send(store), DriveRun.notDue);
      expect(await drive.send(store, asked: true), DriveRun.notDue);
      expect(google.requests, isEmpty);
      expect(access.pages, 0);
    });

    test('nor when only the account is connected', () async {
      await fillOneAccount(store);
      await drive.connect(store);
      google.requests.clear();
      expect(await drive.send(store), DriveRun.notDue);
      expect(await drive.send(store, asked: true), DriveRun.notDue);
      expect(google.requests, isEmpty);
    });

    test('nor when a ledger was put back', () async {
      await begin();
      expect(await drive.send(store), DriveRun.sent);
      final backup = (await store.backup.read(change())).rows!;
      await store.backup.restore(
        backup,
        madeAt: now,
        size: 1,
        change: change(),
      );
      google.requests.clear();
      expect(await setting(.driveFrequency), isNull);
      expect(await drive.send(store), DriveRun.notDue);
      expect(google.requests, isEmpty);
      // The account outlives it, so that one choice is enough.
      expect(await drive.account(), google.address);
      expect(await drive.hasKey(), isTrue);
    });
  });

  test('an app that was erased meanwhile keeps no account', () async {
    final erased = memoryStore();
    await fillOneAccount(erased);
    await erased.close();
    await expectLater(drive.connect(erased), throwsA(anything));
    expect(secrets.kept, isEmpty);
  });

  test('an empty ledger is never sent', () async {
    await drive.connect(store);
    await drive.choosePassphrase(store, backupWords, .day);
    google.requests.clear();
    expect(await drive.send(store), DriveRun.empty);
    expect(await drive.send(store, asked: true), DriveRun.empty);
    expect(google.requests, isEmpty);
  });

  test('what arrives opens with the passphrase alone', () async {
    await begin();
    await write();
    expect(await drive.send(store), DriveRun.sent);
    final one = google.backups.single;
    final (:rows, :madeAt) = await readBackup(one.bytes!, backupWords);
    final back = memoryStore();
    addTearDown(back.close);
    await back.backup.restore(rows, madeAt: madeAt, size: 1, change: change());
    expect((await back.accounts.watch().first).single.name, 'Livret bleu');
    expect(madeAt!.toUtc(), now.toUtc());
    final folder = google.held.firstWhere((held) => held.bytes == null);
    expect(folder.name, DriveBackups.folderName);
    expect(one.parent, folder.id);
    // It is a backup like the others: no reminder.
    expect(await setting(.backupAt), now.toUtc().toIso8601String());
    expect(await setting(.driveSentAt), now.toUtc().toIso8601String());
    // The folder is made once.
    now = now.add(const Duration(days: 1));
    await write();
    expect(await drive.send(store), DriveRun.sent);
    expect(google.held.where((held) => held.bytes == null), hasLength(1));
  });

  test('a request says nothing of the ledger, nor of the passphrase', () async {
    await begin();
    await write(-12345);
    await drive.send(store);
    await drive.list(store);
    final key = (jsonDecode(secrets.kept[Secret.driveKey]!) as Map).values
        .whereType<String>()
        .toList();
    expect(key, isNotEmpty);
    for (final asked in google.requests) {
      final said = [
        asked.method,
        '${asked.url}',
        '${asked.headers}',
        // The sealed bytes hold their salt, which is no secret.
        if (asked.method != 'PUT') utf8.decode(asked.body),
        if (asked.method == 'PUT')
          utf8.decode(asked.body.sublist(200), allowMalformed: true),
      ].join('\n');
      for (final secret in ['Livret', '12345', '123,45', backupWords]) {
        expect(said, isNot(contains(secret)), reason: said);
      }
    }
    final properties = google.backups.single.properties;
    expect(properties.keys, {'kind', 'made_at', 'phone', 'install'});
    expect(google.backups.single.name, isNot(contains('Livret')));
  });

  test('neither the passphrase nor a token is kept', () async {
    await begin();
    await drive.send(store);
    final kept = [
      ...secrets.kept.values,
      for (final key in SettingKey.values) await setting(key) ?? '',
    ].join('\n');
    expect(kept, isNot(contains(backupWords)));
    expect(kept, isNot(contains('token-')));
  });

  group('when', () {
    for (final (frequency, days) in [
      (DriveFrequency.day, 1),
      (DriveFrequency.week, 7),
      (DriveFrequency.month, 30),
    ]) {
      test('$frequency', () async {
        await begin(frequency: frequency);
        expect(await drive.send(store), DriveRun.sent);
        now = now.add(const Duration(minutes: 1));
        await write();
        now = now.add(Duration(days: days - 1));
        expect(await drive.send(store), DriveRun.notDue);
        now = now.add(const Duration(days: 1));
        expect(await drive.send(store), DriveRun.sent);
        // Nothing changed since.
        now = now.add(const Duration(days: 60));
        expect(await drive.send(store), DriveRun.notDue);
        expect(google.backups, hasLength(2));
      });
    }

    test('never, unless it is asked for', () async {
      await begin(frequency: .never);
      expect(await drive.send(store), DriveRun.notDue);
      expect(await drive.send(store, asked: true), DriveRun.sent);
    });

    test('a last one in the future counts for nothing', () async {
      await begin();
      now = now.add(const Duration(days: 400));
      expect(await drive.send(store), DriveRun.sent);
      now = testNow.add(const Duration(days: 1));
      expect(await drive.send(store), DriveRun.sent);
    });

    test('another passphrase sends at once', () async {
      await begin();
      expect(await drive.send(store), DriveRun.sent);
      await drive.choosePassphrase(store, 'une autre phrase', .day);
      expect(await drive.send(store), DriveRun.sent);
      final [old, late] = google.backups;
      await readBackup(old.bytes!, backupWords);
      await readBackup(late.bytes!, 'une autre phrase');
    });
  });

  group('what the user hears', () {
    /// As the settings say it, [days] after the start.
    Future<DriveNotice?> notice([int days = 0]) async {
      now = testNow.add(Duration(days: days));
      final app = ProviderContainer(
        overrides: [
          storeProvider.overrideWithValue(store),
          clockProvider.overrideWithValue(() => now),
          networkProvider.overrideWithValue(google),
          driveAccessProvider.overrideWithValue(access),
          secretsProvider.overrideWithValue(secrets),
        ],
      );
      addTearDown(app.dispose);
      app.listen(driveNoticeProvider, (_, _) {});
      await app.read(settingsProvider.future);
      await app.pump();
      return await app.read(driveNoticeProvider.future);
    }

    test('one that nobody sends any more is late, and not before', () async {
      await begin();
      await drive.send(store);
      now = testNow.add(const Duration(minutes: 1));
      await write();
      expect(await notice(3), isNull);
      expect(await notice(4), DriveNotice.late);
    });

    test('nothing changed: nothing is late', () async {
      await begin();
      await drive.send(store);
      expect(await notice(40), isNull);
    });

    test('switched on long after the first entry: the wait begins', () async {
      await fillOneAccount(store);
      now = testNow.add(const Duration(days: 40));
      await drive.connect(store);
      await drive.choosePassphrase(store, backupWords, .day);
      google.isAway = true;
      expect(await drive.send(store), DriveRun.later);
      expect(await notice(40), isNull);
      expect(await notice(43), isNull);
      expect(await notice(44), DriveNotice.late);
      google.isAway = false;
      expect(await drive.send(store), DriveRun.sent);
      expect(await notice(44), isNull);
    });

    test(
      'another passphrase: the wait begins, the last one was sent',
      () async {
        await begin();
        await drive.send(store);
        now = testNow.add(const Duration(days: 40));
        await write();
        await drive.choosePassphrase(store, 'une autre phrase', .day);
        expect(await notice(40), isNull);
        expect(await setting(.driveSentAt), testNow.toUtc().toIso8601String());
        expect(await notice(44), DriveNotice.late);
      },
    );

    test('switched on again after a pause: the wait begins', () async {
      await begin();
      await drive.send(store);
      await drive.chooseFrequency(store, .never);
      now = testNow.add(const Duration(days: 40));
      await write();
      expect(await notice(40), isNull);
      await drive.chooseFrequency(store, .week);
      expect(await notice(40), isNull);
      expect(await notice(49), isNull);
      expect(await notice(50), DriveNotice.late);
    });

    test('the first entry comes long after: the wait begins', () async {
      await drive.connect(store);
      await drive.choosePassphrase(store, backupWords, .day);
      expect(await drive.send(store), DriveRun.empty);
      now = testNow.add(const Duration(days: 40));
      await fillOneAccount(store, change());
      expect(await notice(40), isNull);
      expect(await notice(43), isNull);
      expect(await notice(44), DriveNotice.late);
    });

    test('nothing to send for long, then something: the wait begins', () async {
      await begin();
      await drive.send(store);
      now = testNow.add(const Duration(days: 40));
      await write();
      expect(await notice(40), isNull);
      expect(await notice(42), isNull);
      expect(await notice(43), DriveNotice.late);
    });

    test('another passphrase, and nothing ever arrived: again', () async {
      await begin();
      google.isAway = true;
      now = testNow.add(const Duration(days: 10));
      expect(await notice(10), DriveNotice.late);
      await drive.choosePassphrase(store, 'une autre phrase', .day);
      expect(await notice(10), isNull);
      expect(await notice(14), DriveNotice.late);
    });

    test('a list without any does not hide that one is late', () async {
      await begin();
      await drive.send(store);
      now = testNow.add(const Duration(minutes: 1));
      await write();
      google.held.clear();
      expect(await notice(40), DriveNotice.late);
      await drive.list(store);
      expect(await notice(40), DriveNotice.late);
    });

    test('all were deleted elsewhere: the wait begins', () async {
      await begin();
      await drive.send(store);
      google.held.clear();
      now = testNow.add(const Duration(days: 40));
      await drive.list(store);
      expect(await notice(40), isNull);
      expect(await notice(44), DriveNotice.late);
    });
  });

  group('what is deleted', () {
    test('the oldest of this install, beyond ten', () async {
      final other = [for (var i = 0; i < 12; i++) google.hold()];
      await begin();
      for (var i = 0; i < 13; i++) {
        await write();
        expect(await drive.send(store), DriveRun.sent);
        now = now.add(const Duration(days: 1));
      }
      final install = secrets.kept[Secret.driveInstall];
      final mine = google.held.where(
        (one) => one.properties['install'] == install,
      );
      expect(mine, hasLength(13));
      expect(
        [for (final one in mine) one.isTrashed],
        [for (var i = 0; i < 13; i++) i < 3],
      );
      expect(other.any((one) => one.isTrashed), isFalse);
    });

    test('none before the new one is known to be whole', () async {
      await begin();
      for (var i = 0; i < 10; i++) {
        await write();
        await drive.send(store);
        now = now.add(const Duration(days: 1));
      }
      final before = google.backups;
      await write();
      google.isCareless = true;
      expect(await drive.send(store), DriveRun.trouble);
      expect(google.backups, before);
      expect(await setting(.driveTrouble), DriveTrouble.refused.name);
      // The same when Drive does not say what it counted.
      google.isSilent = true;
      expect(await drive.send(store), DriveRun.trouble);
      expect(google.backups, before);
      google.isCareless = false;
      expect(await drive.send(store), DriveRun.sent);
      expect(await setting(.driveTrouble), isNull);
      expect(google.backups, hasLength(10));
    });

    test('never the last one, whatever the page showed', () async {
      final [one, two] = [google.hold(), google.hold()];
      await drive.connect(store);
      final [late, early] = await drive.list(store);
      expect((late.id, early.id), (two.id, one.id));
      expect(await drive.trash(late), isTrue);
      expect(await drive.trash(early), isFalse);
      expect(google.backups.single, one);
    });
  });

  test(
    'its passphrase is the one of the last backup, connected or not',
    () async {
      await begin();
      expect(await setting(.lockPassphrase), isNull);
      await drive.send(store);
      await drive.disconnect(store);
      final mark = await setting(.lockPassphrase);
      expect(await PassphraseMark.fits(mark, backupWords), isTrue);
    },
  );

  group('what goes wrong', () {
    test('no connection: later, and nothing is said', () async {
      await begin();
      google.isAway = true;
      expect(await drive.send(store), DriveRun.later);
      expect(await setting(.driveTrouble), isNull);
      expect(await setting(.driveSentAt), isNull);
      google.isAway = false;
      expect(await drive.send(store), DriveRun.sent);
    });

    test('it is cut while the bytes go: nothing is left there', () async {
      await begin();
      google.refuses = (asked) =>
          asked.method == 'PUT' ? throw ClientException('cut') : null;
      expect(await drive.send(store), DriveRun.later);
      expect(google.backups, isEmpty);
      expect(await setting(.backupAt), isNull);
    });

    for (final (status, said, run, trouble) in [
      (403, 'storageQuotaExceeded', DriveRun.trouble, DriveTrouble.full),
      (403, 'userRateLimitExceeded', DriveRun.later, null),
      (403, 'insufficientPermissions', DriveRun.trouble, DriveTrouble.connect),
      (403, 'domainPolicy', DriveRun.trouble, DriveTrouble.refused),
      (429, '', DriveRun.later, null),
      (503, '', DriveRun.later, null),
      (302, '', DriveRun.trouble, DriveTrouble.refused),
    ]) {
      test('$status $said', () async {
        await begin();
        google.refuses = (asked) => asked.url.path.startsWith('/upload')
            ? Response('{"error":{"errors":[{"reason":"$said"}]}}', status)
            : null;
        expect(await drive.send(store), run);
        expect(DriveTrouble.of(await setting(.driveTrouble)), trouble);
        expect(await setting(.driveRun), isNull);
      });
    }

    test('an old token is asked for anew, once', () async {
      await begin();
      google.tokens = {'token-2'};
      expect(await drive.send(store), DriveRun.sent);
      google
        ..tokens = {}
        ..requests.clear();
      now = now.add(const Duration(days: 1));
      await write();
      expect(await drive.send(store), DriveRun.trouble);
      expect(await setting(.driveTrouble), DriveTrouble.connect.name);
      expect(google.requests, hasLength(2));
      // To connect again is enough.
      google.tokens = null;
      await drive.connect(store);
      expect(await setting(.driveTrouble), isNull);
      expect(await drive.send(store), DriveRun.sent);
    });

    test('the permission was taken back', () async {
      await begin();
      access.refuses = .needsUser;
      expect(await drive.send(store), DriveRun.trouble);
      expect(await setting(.driveTrouble), DriveTrouble.connect.name);
      expect(access.pages, 1, reason: 'only the one the user asked for');
    });

    test('to connect again drops a token that is of no use', () async {
      google.tokens = {'token-2'};
      await drive.connect(store);
      expect(await drive.account(), google.address);
    });

    test('the services of Google do not answer', () async {
      await begin();
      access.refuses = .noServices;
      expect(await drive.send(store), DriveRun.noServices);
      expect(await setting(.driveTrouble), isNull);
      await expectLater(
        drive.connect(store),
        throwsA(
          isA<DriveRefused>().having(
            (error) => error.problem,
            'problem',
            DriveProblem.noServices,
          ),
        ),
      );
    });

    test('the services of Google never answer: later', () async {
      final hasty = DriveBackups(
        access: access,
        secrets: secrets,
        network: google,
        change: change,
        cost: cheap,
        patience: const Duration(milliseconds: 20),
      );
      await begin();
      google.tokens = {'token-2'};
      access.isMuteWhenForgetting = true;
      expect(await hasty.send(store), DriveRun.later);
      expect(await setting(.driveRun), isNull);
      access.isMute = true;
      expect(await hasty.send(store), DriveRun.later);
    });

    test('another passphrase that is not noted is not used', () async {
      await begin();
      final before = secrets.kept[Secret.driveKey];
      final closed = memoryStore();
      await closed.settings.read(.language);
      await closed.close();
      await expectLater(
        drive.choosePassphrase(closed, 'une autre phrase', .day),
        throwsA(anything),
      );
      expect(secrets.kept[Secret.driveKey], before);
      secrets.kept.remove(Secret.driveKey);
      await expectLater(
        drive.choosePassphrase(closed, 'une autre phrase', .day),
        throwsA(anything),
      );
      expect(secrets.kept[Secret.driveKey], isNull);
    });

    test('nor one that the phone may not have kept', () async {
      await begin();
      final before = secrets.kept[Secret.driveKey];
      secrets.isInDoubt = true;
      await expectLater(
        drive.choosePassphrase(store, 'une autre phrase', .day),
        throwsA(isA<DriveNotKept>()),
      );
      expect(secrets.kept[Secret.driveKey], before);
    });

    test('switched off at the very last look: the bytes do not go', () async {
      await begin();
      var isAsked = false;
      google.meanwhile = (asked) async {
        if (!asked.url.query.contains('uploadType=resumable')) return;
        // Drive waits for the bytes. The run looks once more.
        secrets.meanwhile = (_) async {
          secrets.meanwhile = null;
          isAsked = true;
          await drive.chooseFrequency(store, .never);
        };
      };
      expect(await drive.send(store), DriveRun.later);
      expect(isAsked, isTrue);
      expect(google.requests.where((one) => one.method == 'PUT'), isEmpty);
    });

    test('the bytes go to no other address', () async {
      await begin();
      for (final place in [
        'https://api.frankfurter.dev/upload',
        'http://www.googleapis.com/upload',
        '/upload',
      ]) {
        google.asked.clear();
        google.refuses = (asked) => asked.url.path.startsWith('/upload')
            ? Response('', 200, headers: {'location': place})
            : null;
        expect(await drive.send(store), DriveRun.trouble, reason: place);
        expect(google.asked, isEmpty);
        expect(google.requests.where((one) => one.method == 'PUT'), isEmpty);
      }
    });

    test('Drive may say that it made something', () async {
      await begin();
      google.says201 = true;
      expect(await drive.send(store), DriveRun.sent);
    });

    test('a list without an end is no list', () async {
      await drive.connect(store);
      google.requests.clear();
      var page = 0;
      google.refuses = (_) =>
          Response('{"files":[],"nextPageToken":"${page++}"}', 200);
      await expectLater(drive.list(store), throwsA(isA<DriveRefused>()));
      expect(google.requests.length, lessThan(100));
    });

    test('the phone lost the key', () async {
      await begin();
      secrets.kept[Secret.driveKey] = 'x';
      google.requests.clear();
      expect(await drive.send(store), DriveRun.trouble);
      expect(await setting(.driveTrouble), DriveTrouble.key.name);
      expect(written(), isEmpty);
    });

    test('the phone keeps nothing: nothing is switched on', () async {
      await fillOneAccount(store);
      await drive.connect(store);
      secrets.isStuck = true;
      await expectLater(
        drive.choosePassphrase(store, backupWords, .day),
        throwsA(isA<DriveNotKept>()),
      );
      expect(await setting(.driveFrequency), isNull);
      await expectLater(drive.disconnect(store), throwsA(isA<DriveNotKept>()));
    });

    test('the page of a hotel is no answer of Drive', () async {
      await begin();
      google.refuses = (_) => Response('<html>Bienvenue</html>', 200);
      expect(await drive.send(store), DriveRun.trouble);
      await expectLater(drive.list(store), throwsA(isA<DriveRefused>()));
    });
  });

  group('two things at once', () {
    test('a second run steps aside, a cut one does not block', () async {
      await begin();
      DriveRun? second;
      google.meanwhile = (asked) async {
        if (asked.method == 'PUT') second = await drive.send(store);
      };
      expect(await drive.send(store), DriveRun.sent);
      expect(second, DriveRun.busy);
      expect(google.backups, hasLength(1));

      google.meanwhile = null;
      now = now.add(const Duration(days: 1));
      await write();
      await store.settings.write(
        .driveRun,
        now.toUtc().toIso8601String(),
        now: now,
      );
      now = now.add(const Duration(minutes: 9));
      expect(await drive.send(store), DriveRun.busy);
      now = now.add(const Duration(minutes: 1));
      expect(await drive.send(store), DriveRun.sent);
    });

    test('a ledger put back meanwhile knows nothing of it', () async {
      await begin();
      await drive.send(store);
      final backup = (await store.backup.read(change())).rows!;
      now = now.add(const Duration(days: 1));
      await write();
      google.meanwhile = (asked) async {
        if (asked.method != 'PUT') return;
        await store.backup.restore(
          backup,
          madeAt: now,
          size: 1,
          change: change(),
        );
      };
      expect(await drive.send(store), DriveRun.later);
      expect(await setting(.driveSentAt), isNull);
      expect(await setting(.driveFrequency), isNull);
    });

    for (final (what, change) in <(String, Future<void> Function())>[
      ('disconnected', () => drive.disconnect(store)),
      ('switched off', () => drive.chooseFrequency(store, .never)),
      (
        'another passphrase',
        () => drive.choosePassphrase(store, 'une autre phrase', .day),
      ),
    ]) {
      for (final (moment, step) in [
        ('before Drive hears of it', 'backups'),
        ('before the bytes go', 'uploadType=resumable'),
      ]) {
        test('$what $moment: they do not', () async {
          await begin();
          var isPast = false;
          google.meanwhile = (asked) async {
            // Asked by the change itself, not by the run.
            if (isPast) {
              expect(asked.url.path, isNot(startsWith('/upload')));
            }
            if (!asked.url.query.contains(step)) return;
            isPast = true;
            await change();
          };
          expect(await drive.send(store), DriveRun.later);
          expect(isPast, isTrue);
          expect(google.backups, isEmpty);
          expect(await setting(.driveSentAt), isNull);
        });
      }
    }

    test(
      'another passphrase does not wait for the run of the old one',
      () async {
        await begin();
        DriveRun? second;
        google.meanwhile = (asked) async {
          if (asked.method != 'PUT') return;
          google.meanwhile = null;
          await drive.choosePassphrase(store, 'une autre phrase', .day);
          now = now.add(const Duration(seconds: 1));
          second = await drive.send(store);
        };
        expect(await drive.send(store), DriveRun.later);
        expect(second, DriveRun.sent);
        expect(await setting(.driveSentAt), now.toUtc().toIso8601String());
      },
    );

    test(
      'the trouble of a former account is not the one of the next',
      () async {
        await begin();
        google.meanwhile = (asked) async {
          if (!asked.url.path.startsWith('/upload')) return;
          google
            ..meanwhile = null
            ..address = 'autre@example.com';
          await drive.connect(store);
        };
        google.refuses = (asked) => asked.url.path.startsWith('/upload')
            ? Response('storageQuotaExceeded', 403)
            : null;
        await drive.send(store);
        expect(await setting(.driveTrouble), isNull);
        google.refuses = null;
        expect(await drive.send(store), DriveRun.sent);
      },
    );

    test('disconnected meanwhile', () async {
      await begin();
      google.meanwhile = (asked) async {
        if (asked.method == 'PUT') await drive.disconnect(store);
      };
      expect(await drive.send(store), DriveRun.later);
      expect(await setting(.driveSentAt), isNull);
      expect(await drive.send(store, asked: true), DriveRun.notDue);
    });
  });

  test('to disconnect leaves the files, and forgets the rest', () async {
    await begin();
    await drive.send(store);
    google.requests.clear();
    await drive.disconnect(store);
    expect(google.requests, isEmpty);
    expect(google.backups, hasLength(1));
    expect(secrets.kept.keys, [Secret.driveInstall]);
    expect(await setting(.driveFrequency), isNull);
    // Connected again, it is the same install: its files are its own.
    await drive.connect(store);
    await drive.choosePassphrase(store, backupWords, .day);
    expect(await drive.send(store), DriveRun.sent);
    expect({
      for (final one in google.backups) one.properties['install'],
    }, hasLength(1));
  });

  test(
    'all were deleted elsewhere: the next one goes when it is time',
    () async {
      await begin();
      await drive.send(store);
      google.held.clear();
      expect(await drive.list(store), isEmpty);
      expect(await drive.send(store), DriveRun.sent);
    },
  );

  test('a file that is no backup is not read to its end', () async {
    final one = google.hold(bytes: utf8.encode('PK a film'));
    await drive.connect(store);
    await expectLater(
      drive.download((await drive.list(store)).single),
      throwsA(
        isA<DriveRefused>().having(
          (error) => error.problem,
          'problem',
          DriveProblem.notABackup,
        ),
      ),
    );
    one.bytes = utf8.encode('{"x":1}');
    final steps = <double>[];
    final file = (await drive.list(store)).single;
    expect(file.phone, 'Autre Phone 3');
    expect(await drive.download(file, onProgress: steps.add), one.bytes);
    expect(steps.last, 1);
  });
}
