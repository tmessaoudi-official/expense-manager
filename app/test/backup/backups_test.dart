import 'dart:io';
import 'dart:typed_data';

import 'package:engines/engines.dart';
import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/backup/passphrase_mark.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/phone_reminders.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import '../reminders/fake_reminders.dart';
import 'fake_files.dart';

final class _Vault implements KeyVault {
  KeyReading reading = const KeyAbsent();

  @override
  Future<KeyReading> read() async {
    onRead?.call();
    return reading;
  }

  /// Called before a ledger is opened.
  void Function()? onRead;

  @override
  Future<void> write(Uint8List key) async => reading = KeyFound(key);
}

/// How often this process has [path] open. Only Linux tells.
int _openFiles(String path) => !Platform.isLinux
    ? 0
    : Directory('/proc/self/fd')
          .listSync(followLinks: false)
          .whereType<Link>()
          .where((link) {
            try {
              return link.targetSync() == path;
            } on FileSystemException {
              return false;
            }
          })
          .length;

/// A backup and its way back, on real encrypted files that are opened again as
/// the app does it (`TRU-002`). Only the dialogs of the phone are missing.
void main() {
  late Directory folder;
  late _Vault vault;
  late FakeFiles files;
  late FakeReminders reminders;
  setUp(() {
    reminders = FakeReminders();
    folder = Directory.systemTemp.createTempSync('backups');
    vault = _Vault();
    files = FakeFiles();
  });
  tearDown(() => folder.deleteSync(recursive: true));

  Future<ProviderContainer> start({Directory? from}) async {
    final phone = ProviderContainer(
      overrides: [
        ledgerFolderProvider.overrideWithValue(
          Future.syncValue(from ?? folder),
        ),
        keyVaultProvider.overrideWithValue(vault),
        clockProvider.overrideWithValue(() => testNow),
        phoneRemindersProvider.overrideWithValue(reminders),
        ...withFiles(files),
      ],
    )..listen(startViewProvider, (_, _) {});
    await phone.read(openingProvider.future);
    return phone;
  }

  Future<void> close(ProviderContainer phone) async {
    await phone.read(storeProvider).close();
    phone.dispose();
  }

  Future<List<String>> accounts(ProviderContainer phone) async {
    phone.listen(accountsProvider, (_, _) {});
    return [
      for (final held in await phone.read(accountsProvider.future))
        held.account.name,
    ];
  }

  /// A phone with the invented ledger, saved once.
  Future<(ProviderContainer, List<String>)> saved() async {
    final phone = await start();
    final store = phone.read(storeProvider);
    await fillLedger(store);
    final backups = phone.read(backupsProvider);
    final sealed = await backups.seal(store, backupWords);
    expect(await backups.keep(store, sealed), isTrue);
    return (phone, await accounts(phone));
  }

  Future<OpenedBackup> opened(ProviderContainer phone) =>
      phone.read(backupsProvider).open(files.saved.values.single, backupWords);

  test('the ledger is as it was saved once it is opened again', () async {
    final (phone, before) = await saved();
    addTearDown(phone.dispose);
    final store = phone.read(storeProvider);
    final entries = await store.backup.entries();
    await store.accounts.save(
      Account(
        name: 'Livret bleu',
        type: AccountType.current,
        country: 'FR',
        opening: Money(50000, Currency.of('EUR')),
        openingDay: Day(2026, 12, 1),
      ),
      testChange(),
    );
    expect(await store.accounts.watch().first, hasLength(before.length + 1));

    final backup = await opened(phone);
    expect(backup.entries, entries);
    await phone.read(backupsProvider).restore(store, backup);
    // Whether the file of the old one is still open when the new one opens.
    int? open;
    final ledger = '${folder.path}/ledger.db';
    if (Platform.isLinux) expect(_openFiles(ledger), isPositive);
    vault.onRead = () => open = _openFiles(ledger);
    await phone.read(openingProvider.notifier).readAgain();
    // It is open already: who waited may read it, and ask for its rates.
    expect(phone.read(startViewProvider), StartView.ready);
    expect(open, 0);
    expect(phone.read(storeProvider), isNot(same(store)));
    phone.listen(settingsProvider, (_, _) {});
    await phone.read(settingsProvider.future);
    expect(await accounts(phone), before);
    // What came back was saved then: nothing is reminded at once.
    expect(phone.read(lastBackupProvider)?.at, testNow.toUtc());
  });

  test(
    'the passphrase of the last backup is known, saved or restored',
    () async {
      Future<bool> isKnown(Store store, String passphrase) async =>
          await PassphraseMark.fits(
            await store.settings.read(.lockPassphrase),
            passphrase,
          );
      final (phone, _) = await saved();
      addTearDown(phone.dispose);
      final store = phone.read(storeProvider);
      expect(await isKnown(store, backupWords), isTrue);
      final backup = await opened(phone);

      final backups = phone.read(backupsProvider);
      final other = await backups.seal(store, 'une autre phrase');
      // Not before it has a place.
      expect(await isKnown(store, backupWords), isTrue);
      await backups.keep(store, other);
      expect(await isKnown(store, 'une autre phrase'), isTrue);
      expect(await isKnown(store, backupWords), isFalse);

      await backups.restore(store, backup);
      expect(await isKnown(store, backupWords), isTrue);
      expect(await isKnown(store, 'une autre phrase'), isFalse);
    },
  );

  test('a ledger that does not hold together is never sealed', () async {
    final phone = await start();
    addTearDown(phone.dispose);
    final store = memoryStore();
    addTearDown(store.close);
    await fillLedger(store);
    await breakLedger(
      store,
      'UPDATE "transaction" SET deleted_at = 1 '
      'WHERE transfer_peer_id IS NOT NULL AND amount_minor > 0',
    );
    await expectLater(
      phone.read(backupsProvider).seal(store, backupWords),
      throwsA(isA<BackupBlocked>()),
    );
  });

  test('a phone that does not open gets it back with a new key', () async {
    final (first, before) = await saved();
    await close(first);
    final oldKey = (vault.reading as KeyFound).key;

    vault.reading = const KeyAbsent();
    final second = await start();
    addTearDown(second.dispose);
    expect(second.read(startViewProvider), StartView.keyAbsent);
    // It is opened and tried out before anything is erased.
    final backup = await opened(second);
    final backups = second.read(backupsProvider);
    await second
        .read(openingProvider.notifier)
        .startOver(fill: (store) => backups.restore(store, backup));
    expect(second.read(startViewProvider), StartView.ready);
    expect((vault.reading as KeyFound).key, isNot(oldKey));
    expect(await accounts(second), before);
    expect(reminders.told, ['drop all']);
  });

  test('another phone gets it too', () async {
    final (first, before) = await saved();
    await close(first);
    final elsewhere = Directory.systemTemp.createTempSync('elsewhere');
    addTearDown(() => elsewhere.deleteSync(recursive: true));
    vault = _Vault();
    final second = await start(from: elsewhere);
    addTearDown(second.dispose);
    await second
        .read(backupsProvider)
        .restore(second.read(storeProvider), await opened(second));
    await second.read(openingProvider.notifier).readAgain();
    expect(await accounts(second), before);
  });
}
