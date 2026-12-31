import 'dart:typed_data';

import 'package:engines/engines.dart';
import 'package:expense_manager/backup/backup_file.dart';
import 'package:expense_manager/backup/backup_header.dart';
import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/platform/backup_files.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../phone.dart';

/// The cheapest key there is: a test is not a thief.
const KeyCost cheap = (memory: 64, passes: 1, lanes: 1);

/// What opens [sealedBackup].
const backupWords = 'un café à Sfax';

/// Stands in for the dialogs of the phone.
final class FakeFiles implements BackupFiles {
  /// What was saved, by name.
  final Map<String, Uint8List> saved = {};

  /// What the user picks next. Null closes the dialog.
  Uint8List? picked;

  /// What the phone answers instead.
  Exception? refuses;
  bool isClosed = false;

  /// How many times the user was asked for a file.
  int picks = 0;

  /// While the dialog is up.
  Future<void> Function()? meanwhile;

  @override
  Future<bool> save(String name, Uint8List bytes) async {
    if (refuses case final reason?) throw reason;
    await meanwhile?.call();
    if (isClosed) return false;
    saved[name] = bytes;
    return true;
  }

  /// How many times the copies of what was saved were erased.
  int tidied = 0;

  @override
  Future<void> tidy() async => tidied++;

  /// How many times all that the dialogs left behind was erased.
  int forgotten = 0;

  @override
  Future<void> forget() async {
    if (refuses case final reason?) throw reason;
    forgotten++;
  }

  @override
  Future<Uint8List?> pick() async {
    picks++;
    await meanwhile?.call();
    if (refuses case final reason?) throw reason;
    return picked;
  }
}

/// The app with these dialogs, and keys that take no time.
List<Override> withFiles(FakeFiles files) => [
  backupFilesProvider.overrideWithValue(files),
  backupsProvider.overrideWithValue(
    Backups(
      files: files,
      change: testChange,
      clock: () => testNow,
      cost: cheap,
    ),
  ),
];

/// A backup of another ledger, with one account and [count] expenses.
Future<Uint8List> sealedBackup(
  WidgetTester tester, {
  int count = 3,
  Future<void> Function(Store)? also,
}) async => (await tester.runAsync(() async {
  final store = memoryStore();
  final eur = Currency.of('EUR');
  final change = testChange();
  final account = await fillOneAccount(store);
  await store.entries.save([
    for (var i = 0; i < count; i++)
      Payment(
        accountId: account,
        day: Day(2026, 12, 2),
        amount: Money(-1000, eur),
        splits: [Split(amount: Money(-1000, eur))],
      ),
  ], change);
  await also?.call(store);
  final rows = (await store.backup.read(change)).rows!;
  await store.close();
  return await writeBackup(
    (rows: rows, madeAt: DateTime(2026, 12, 12, 6, 12)),
    backupWords,
    cost: cheap,
  );
}))!;

/// An account with what it held, and nothing else yet.
Future<String> fillOneAccount(Store store, [Change? made]) async {
  final eur = Currency.of('EUR');
  final change = made ?? testChange();
  await store.identity.createOwner(
    Person(
      id: change.newId(),
      householdId: change.newId(),
      name: '',
      locale: 'fr-FR',
      homeCurrency: eur,
      reportingCurrency: eur,
      digits: DigitsStyle.latin,
      weekStart: 1,
      country: 'FR',
    ),
    change,
  );
  return await store.accounts.save(
    Account(
      name: 'Livret bleu',
      type: AccountType.current,
      country: 'FR',
      opening: Money(50000, eur),
      openingDay: Day(2026, 12, 1),
    ),
    change,
  );
}

/// Another account, in dinars: rates are asked for.
Future<void> addDinars(Store store) => store.accounts.save(
  Account(
    name: 'Tunis',
    type: AccountType.current,
    country: 'TN',
    opening: Money(100000, Currency.of('TND')),
    openingDay: Day(2026, 12, 1),
  ),
  testChange(),
);
