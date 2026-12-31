import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:engines/engines.dart';
import 'package:expense_manager/backup/backup_file.dart';
import 'package:expense_manager/backup/drive_backups.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/backup_files.dart';
import 'package:expense_manager/platform/phone_reminders.dart';
import 'package:expense_manager/platform/receipt_pictures.dart';
import 'package:expense_manager/platform/secure_key_vault.dart';
import 'package:expense_manager/start/language.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../backup/fake_drive.dart';
import '../backup/fake_files.dart' show FakeFiles, cheap;
import '../ledger_fixture.dart';
import '../phone.dart';
import '../reminders/fake_reminders.dart';

/// Stands in for the key storage of a phone. The real ones are `VER-001` and
/// `VER-014`.
final class _Vault implements KeyVault {
  KeyReading reading = const KeyAbsent();

  @override
  Future<KeyReading> read() async => reading;

  /// The phone says yes, and keeps nothing.
  bool isForgetful = false;

  /// The phone answers with an error.
  bool isBroken = false;

  @override
  Future<void> write(Uint8List key) async {
    if (isBroken) throw const FileSystemException('full');
    if (!isForgetful) reading = KeyFound(key);
  }
}

/// A photo that the camera took before the app was closed.
final class _Pictures implements ReceiptPictures {
  new(
    this._files, {
    this.isBroken = false,
    this.isLate = false,
    this.isOpen = false,
    this.waits,
  });

  final FakeFiles _files;
  final bool isBroken;

  /// The phone may still be writing it.
  final bool isLate;

  /// The user is at the camera again.
  final bool isOpen;

  int times = 0;

  @override
  Future<bool> isAsking() async => isOpen;

  @override
  Future<Uint8List?> file() async => null;

  /// It comes once this ends.
  final Future<void>? waits;
  int? tidiedBefore;

  /// The phone gives it once.
  bool isGone = false;

  @override
  Future<Uint8List?> lost() async {
    times++;
    if (isBroken) throw const FileSystemException('gone');
    if (isLate) throw const PhotoNotRead();
    if (isGone) return null;
    await waits;
    await pumpEventQueue(times: 2);
    tidiedBefore = _files.tidied;
    return Uint8List.fromList([1, 2, 3]);
  }

  @override
  Future<Uint8List?> pick() => throw UnimplementedError();

  @override
  Future<Uint8List?> take() => throw UnimplementedError();
}

/// These open a real encrypted file, as the app does.
void main() {
  late Directory folder;
  late _Vault vault;
  late FakeFiles files;
  late FakeReminders reminders;

  setUp(() {
    reminders = FakeReminders();
    files = FakeFiles();
    folder = Directory.systemTemp.createTempSync('start');
    vault = _Vault();
  });
  tearDown(() => folder.deleteSync(recursive: true));

  ProviderContainer phone({FakeSecrets? secrets, ReceiptPictures? pictures}) {
    final container = ProviderContainer(
      overrides: [
        ledgerFolderProvider.overrideWithValue(Future.syncValue(folder)),
        keyVaultProvider.overrideWithValue(vault),
        secretsProvider.overrideWithValue(secrets ?? FakeSecrets()),
        driveAccessProvider.overrideWithValue(FakeAccess()),
        backupFilesProvider.overrideWithValue(files),
        phoneRemindersProvider.overrideWithValue(reminders),
        if (pictures != null)
          receiptPicturesProvider.overrideWithValue(pictures),
      ],
    );
    // As the first screen does.
    return container..listen(startViewProvider, (_, _) {});
  }

  /// The app is closed: the next one finds the file as it was left.
  Future<void> close(ProviderContainer phone) async {
    await phone.read(storeProvider).close();
    phone.dispose();
  }

  Future<StartView> viewOf(ProviderContainer phone) async {
    var view = phone.read(startViewProvider);
    while (view == StartView.opening) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      view = phone.read(startViewProvider);
    }
    return view;
  }

  test(
    'the first start creates the ledger, and the next one opens it',
    () async {
      final first = phone();
      expect(first.read(startViewProvider), StartView.opening);
      expect(await viewOf(first), StartView.ready);
      await first.read(saveLanguageProvider)(Language.english);
      first.dispose();
      await pumpEventQueue();

      final second = phone();
      addTearDown(second.dispose);
      // The first is still closing: seen to fail once on the build server, and
      // never again in thousands of tries. This says why, should it come back.
      final view = await viewOf(second);
      expect(
        view,
        StartView.ready,
        reason: '${second.read(openingProvider).error}',
      );
      second.listen(languageProvider, (_, _) {});
      expect(await second.read(languageProvider.future), Language.english);
    },
  );

  test(
    'a ledger from before amounts were asked for asks from now on',
    () async {
      final store = memoryStore();
      addTearDown(store.close);
      await fillToCheck(store);
      await breakLedger(store, 'UPDATE series SET asked_from = NULL');
      final (:rows, blocking: _) = await store.backup.read(testChange());
      final first = phone();
      await viewOf(first);
      await first.read(storeProvider).backup.fill(rows!);
      Future<int> asked(ProviderContainer phone, Day day) async => [
        for (final one
            in await phone.read(storeProvider).series.watch(day).first)
          ...one.toCheck,
      ].length;
      final now = dayOf(DateTime.now());
      final later = now.addDays(40);
      expect(await asked(first, later), 0);
      await close(first);
      final second = phone();
      addTearDown(second.dispose);
      await viewOf(second);
      expect(await asked(second, later), greaterThan(0));
      final from = dayOf(DateTime.now()).addDays(-1);
      expect(await asked(second, from), 0);
    },
  );

  test('a lost key is told, and a new try is enough once it is back', () async {
    final first = phone();
    await viewOf(first);
    await close(first);
    final key = vault.reading;

    vault.reading = const KeyAbsent();
    final second = phone();
    addTearDown(second.dispose);
    expect(await viewOf(second), StartView.keyAbsent);

    vault.reading = key;
    second.read(openingProvider.notifier).tryAgain();
    expect(await viewOf(second), StartView.ready);
  });

  test('starting over deletes the ledger and makes a new key', () async {
    final first = phone();
    await viewOf(first);
    await first.read(saveLanguageProvider)(Language.english);
    await close(first);
    final oldKey = (vault.reading as KeyFound).key;

    vault.reading = const KeyAbsent();
    final second = phone();
    addTearDown(second.dispose);
    await viewOf(second);
    await second.read(openingProvider.notifier).startOver();
    expect(reminders.told, ['drop all']);
    expect(second.read(startViewProvider), StartView.ready);
    expect((vault.reading as KeyFound).key, isNot(oldKey));
    second.listen(languageProvider, (_, _) {});
    expect(await second.read(languageProvider.future), Language.system);
  });

  group('erasing everything', () {
    late FakeSecrets secrets;
    setUp(() {
      secrets = FakeSecrets();
      for (final secret in Secret.values) {
        secrets.kept[secret] = 'x';
      }
    });

    Future<ProviderContainer> used() async {
      final app = phone(secrets: secrets);
      await viewOf(app);
      await app.read(saveLanguageProvider)(Language.english);
      await app
          .read(storeProvider)
          .settings
          .write(.lockPin, 'x', now: DateTime.utc(2026));
      return app;
    }

    Future<void> expectFirstDay(ProviderContainer app) async {
      expect(await viewOf(app), StartView.ready);
      final settings = app.read(storeProvider).settings;
      expect(await settings.read(.language), isNull);
      expect(await settings.read(.lockPin), isNull);
      expect(secrets.kept, isEmpty);
      expect(isErasing(folder), isFalse);
    }

    test('ends as on the first day, with a new key', () async {
      final app = await used();
      addTearDown(app.dispose);
      final oldKey = (vault.reading as KeyFound).key;
      expect(files.forgotten, 0);
      await app.read(openingProvider.notifier).erase();
      await expectFirstDay(app);
      expect(files.forgotten, 1);
      expect(reminders.told, ['drop all']);
      expect((vault.reading as KeyFound).key, isNot(oldKey));
    });

    test('nothing remembers the account of Google, nor its key', () async {
      final app = await used();
      addTearDown(app.dispose);
      final key = await sharedKeyOf('une phrase', cost: cheap);
      await secrets.write(.driveKey, key.write());
      app
        ..listen(driveAccountProvider, (_, _) {})
        ..listen(driveKeyProvider, (_, _) {});
      expect(await app.read(driveAccountProvider.future), 'x');
      expect(await app.read(driveKeyProvider.future), isTrue);
      await app.read(openingProvider.notifier).erase();
      await expectFirstDay(app);
      expect(await app.read(driveAccountProvider.future), isNull);
      expect(await app.read(driveKeyProvider.future), isFalse);
    });

    test('an app that was closed in the middle goes on', () async {
      final app = await used();
      await beginErasing(folder);
      await close(app);
      final again = phone(secrets: secrets);
      addTearDown(again.dispose);
      await expectFirstDay(again);
    });

    test('all is gone, and nothing says otherwise when the new ledger does '
        'not open', () async {
      final app = await used();
      await beginErasing(folder);
      await close(app);
      // Closed in the middle: nobody remembers what was asked.
      vault.isBroken = true;
      final again = phone(secrets: secrets);
      expect(await viewOf(again), StartView.startedOver);
      expect(secrets.kept, isEmpty);
      again.read(openingProvider.notifier).tryAgain();
      expect(await viewOf(again), StartView.startedOver);
      again.dispose();
      // Nor does the next start, or a key that is not kept.
      final third = phone(secrets: secrets);
      addTearDown(third.dispose);
      expect(await viewOf(third), StartView.startedOver);
      vault
        ..isBroken = false
        ..isForgetful = true;
      third.read(openingProvider.notifier).tryAgain();
      expect(await viewOf(third), StartView.startedOver);
      vault.isForgetful = false;
      third.read(openingProvider.notifier).tryAgain();
      await expectFirstDay(third);
      expect(isErased(folder), isFalse);
    });

    test('a ledger that does not close is erased all the same', () async {
      final app = await used();
      addTearDown(app.dispose);
      app.read(openingProvider.notifier).state = AsyncData(
        StoreOpened(storeThatStaysOpen(), isFirstRun: false),
      );
      await app.read(openingProvider.notifier).erase();
      await expectFirstDay(app);
    });

    test(
      'what an export left goes also when the ledger does not open',
      () async {
        vault.isBroken = true;
        final app = phone();
        addTearDown(app.dispose);
        expect(await viewOf(app), isNot(StartView.ready));
        await pumpEventQueue();
        expect(files.tidied, 1);
      },
    );

    test(
      'the photo the camera left is read before its folder is emptied',
      () async {
        final pictures = _Pictures(files);
        final app = phone(pictures: pictures);
        addTearDown(app.dispose);
        await viewOf(app);
        await pumpEventQueue();
        expect(pictures.tidiedBefore, 0);
        expect(files.tidied, 1);
        expect(app.read(photoWaitingProvider.notifier).take(), [1, 2, 3]);
        expect(app.read(photoWaitingProvider), isNull);
      },
    );

    test('one that cannot be read stops nothing', () async {
      final app = phone(pictures: _Pictures(files, isBroken: true));
      addTearDown(app.dispose);
      expect(await viewOf(app), StartView.ready);
      await pumpEventQueue();
      expect(files.tidied, 1);
      expect(app.read(photoWaitingProvider), isNull);
      expect(app.read(photoLostProvider), PhotoLoss.camera);
    });

    test('a camera that is open now keeps its folder', () async {
      final app = phone(pictures: _Pictures(files, isOpen: true));
      addTearDown(app.dispose);
      expect(await viewOf(app), StartView.ready);
      await pumpEventQueue();
      expect(app.read(photoWaitingProvider), isNotNull);
      expect(files.tidied, 0);
    });

    test('two that look for it look once', () async {
      final camera = Completer<void>();
      final pictures = _Pictures(files, waits: camera.future);
      final app = phone(pictures: pictures);
      addTearDown(app.dispose);
      await viewOf(app);
      final second = app.read(photoWaitingProvider.notifier).find();
      camera.complete();
      expect(await second, isTrue);
      expect(pictures.times, 1);
      expect(app.read(photoWaitingProvider), isNotNull);
    });

    test('one that may still come keeps its folder', () async {
      final app = phone(pictures: _Pictures(files, isLate: true));
      addTearDown(app.dispose);
      expect(await viewOf(app), StartView.ready);
      await pumpEventQueue();
      expect(files.tidied, 0);
      expect(app.read(photoLostProvider), PhotoLoss.camera);
      await app.read(openingProvider.notifier).erase();
      expect(app.read(photoLostProvider), isNull);
    });

    test('a photo that nobody saw yet goes too', () async {
      final app = phone(pictures: _Pictures(files));
      addTearDown(app.dispose);
      await viewOf(app);
      await pumpEventQueue();
      expect(app.read(photoWaitingProvider), isNotNull);
      await app.read(openingProvider.notifier).erase();
      expect(app.read(photoWaitingProvider), isNull);
    });

    test('a photo that comes while all is erased goes too', () async {
      final camera = Completer<void>();
      final app = phone(pictures: _Pictures(files, waits: camera.future));
      addTearDown(app.dispose);
      await viewOf(app);
      await app.read(openingProvider.notifier).erase();
      camera.complete();
      await pumpEventQueue();
      expect(app.read(photoWaitingProvider), isNull);
    });

    test('starting over keeps no photo of the ledger before', () async {
      final app = phone(pictures: _Pictures(files));
      addTearDown(app.dispose);
      await viewOf(app);
      await pumpEventQueue();
      await close(app);
      vault.reading = const KeyAbsent();
      final again = phone(pictures: _Pictures(files));
      addTearDown(again.dispose);
      expect(await viewOf(again), StartView.keyAbsent);
      await pumpEventQueue();
      expect(again.read(photoWaitingProvider), isNotNull);
      (again.read(receiptPicturesProvider) as _Pictures).isGone = true;
      expect(
        await again.read(openingProvider.notifier).startOver(),
        StartedOver.done,
      );
      await pumpEventQueue();
      expect(again.read(photoWaitingProvider), isNull);
    });

    test('what could not begin leaves all as it was', () async {
      final app = await used();
      Directory('${folder.path}/${LedgerFiles.erasing}').createSync();
      await expectLater(
        app.read(openingProvider.notifier).erase(),
        throwsA(isA<FileSystemException>()),
      );
      await close(app);
      final again = phone(secrets: secrets);
      addTearDown(again.dispose);
      expect(await viewOf(again), StartView.ready);
      expect(secrets.kept, isNotEmpty);
    });

    test('what does not go keeps the ledger shut, until it does', () async {
      final app = await used();
      addTearDown(app.dispose);
      secrets.isStuck = true;
      await app.read(openingProvider.notifier).erase();
      expect(app.read(startViewProvider), StartView.notErased);
      app.read(openingProvider.notifier).tryAgain();
      expect(await viewOf(app), StartView.notErased);
      secrets.isStuck = false;
      files.refuses = const FileSystemException('busy');
      app.read(openingProvider.notifier).tryAgain();
      expect(await viewOf(app), StartView.notErased);
      files.refuses = null;
      app.read(openingProvider.notifier).tryAgain();
      await expectFirstDay(app);
    });
  });

  test('starting over says when what was to come back did not', () async {
    Future<StartedOver> startOver(
      ProviderContainer phone, {
      bool isRefused = false,
    }) => phone
        .read(openingProvider.notifier)
        .startOver(
          fill: (store) async {
            if (isRefused) throw StateError('no room');
          },
        );
    Future<ProviderContainer> withoutKey() async {
      vault.reading = const KeyAbsent();
      final container = phone();
      await viewOf(container);
      return container;
    }

    final first = phone();
    await viewOf(first);
    await close(first);

    final second = await withoutKey();
    expect(await startOver(second), StartedOver.done);
    await close(second);

    // The new ledger opens, empty.
    final third = await withoutKey();
    expect(await startOver(third, isRefused: true), StartedOver.notFilled);
    expect(third.read(startViewProvider), StartView.ready);
    await close(third);

    // The phone does not let the old one go: it is still there.
    final fourth = await withoutKey();
    Process.runSync('chmod', ['555', folder.path]);
    try {
      expect(await startOver(fourth), StartedOver.notErased);
    } finally {
      Process.runSync('chmod', ['755', folder.path]);
    }
    expect(fourth.read(startViewProvider), StartView.failed);
    expect(File('${folder.path}/ledger.db').existsSync(), isTrue);
    fourth.dispose();

    // It lets the ledger go, and not what is beside it: a part is erased.
    final beside = Directory('${folder.path}/photos/1')
      ..createSync(recursive: true);
    Process.runSync('chmod', ['555', beside.parent.path]);
    final half = await withoutKey();
    try {
      expect(await startOver(half), StartedOver.notErased);
    } finally {
      Process.runSync('chmod', ['755', beside.parent.path]);
    }
    expect(half.read(startViewProvider), StartView.notErased);
    half.dispose();
    beside.parent.deleteSync(recursive: true);
    final whole = phone();
    await viewOf(whole);
    await close(whole);

    // The new one does not even open.
    final fifth = await withoutKey();
    addTearDown(fifth.dispose);
    vault.isForgetful = true;
    expect(await startOver(fifth), StartedOver.notFilled);
    expect(fifth.read(startViewProvider), StartView.startedOver);
  });

  test('starting over does nothing to a ledger that opens', () async {
    final container = phone();
    addTearDown(container.dispose);
    await viewOf(container);
    await container.read(saveLanguageProvider)(Language.english);
    await container.read(openingProvider.notifier).startOver();
    container.listen(languageProvider, (_, _) {});
    expect(await container.read(languageProvider.future), Language.english);
  });

  test('a phone that cannot write is told, and nothing is retried', () async {
    final file = File('${folder.path}/not-a-folder')..createSync();
    final container = ProviderContainer(
      overrides: [
        ledgerFolderProvider.overrideWithValue(
          Future.syncValue(Directory('${file.path}/ledger')),
        ),
        keyVaultProvider.overrideWithValue(vault),
      ],
    );
    addTearDown(container.dispose);
    container.listen(startViewProvider, (_, _) {});
    expect(await viewOf(container), StartView.failed);
  });

  // No start can tell a key that was guessed from one that was not.
  test('only the secure generator of the phone makes a key', () {
    for (final folder in [
      'lib',
      '../packages/engines/lib',
      '../packages/store/lib',
    ]) {
      final files = Directory(folder).listSync(recursive: true);
      for (final file in files.whereType<File>()) {
        if (!file.path.endsWith('.dart')) continue;
        expect(
          file.readAsStringSync(),
          isNot(contains(RegExp(r'\bRandom\('))),
          reason: file.path,
        );
      }
    }
  });
}
