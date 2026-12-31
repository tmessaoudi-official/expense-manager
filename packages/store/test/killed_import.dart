import 'dart:io';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/src/opening/cipher.dart';
import 'package:store/store.dart';

import 'killed_restore.dart' show EveryStatement;
import 'ledger.dart';

/// Imports a file in a process of its own, which is killed at the statement of
/// that number: `import_killed_test.dart` looks at what is left.
Future<void> main(List<String> arguments) async {
  final [folder, number] = arguments;
  final killer = _Killer(int.parse(number));
  final db = openLedger(Directory(folder), killer);
  await db.customSelect('SELECT 1').get();
  killer.isArmed = true;
  await importLines(Store(db));
  killer.isArmed = false;
  await db.close();
  stdout.write('whole');
}

final Currency _eur = Currency.of('EUR');

/// A real file with a key, seen by [also].
StoreDatabase openLedger(Directory folder, QueryInterceptor also) =>
    StoreDatabase(
      openEncrypted(
        File('${folder.path}/${LedgerFiles.database}'),
        keyOf(1),
        newestVersion: StoreDatabase.newestVersion,
        mayMigrate: false,
        mayCreate: false,
      ).interceptWith(also),
    );

/// An account, and three purchases that the file knows too.
Future<void> fillForImport(Store store) async {
  await store.identity.createOwner(owner, changeAt(0));
  final account = await store.accounts.save(
    Account(
      name: 'Compte',
      type: AccountType.current,
      country: 'FR',
      opening: Money(100000, _eur),
      openingDay: today.addDays(-60),
    ),
    changeAt(1),
  );
  await store.entries.save([
    for (var i = 0; i < 3; i++)
      Payment(
        accountId: account,
        day: today.addDays(-10 - i),
        amount: Money(-2000 - i, _eur),
        payee: 'Boulangerie',
        splits: [Split(amount: Money(-2000 - i, _eur))],
      ),
  ], changeAt(2));
}

/// Twenty lines: three complete what was typed, the others are new.
Future<void> importLines(Store store) async {
  final account = (await store.accounts.balancesOn(today)).single.account.id!;
  final seen = await store.imports.judge(account, [
    for (var i = 0; i < 20; i++)
      StatementLine(
        line: i + 1,
        day: today.addDays(-10 - i),
        amount: Money(-2000 - i, _eur),
        label: i < 3 ? 'CB BOULANGERIE' : 'CB MAGASIN $i',
      ),
  ]);
  await store.imports.save(
    StatementImport(
      accountId: account,
      fileName: 'releve.csv',
      sha256: 'a file',
      lines: [
        for (final one in seen)
          (
            seen: one,
            choice: switch (one) {
              MergeLine(:final entry) => CompleteEntry(entry.id),
              AskLine(:final entries) => CompleteEntry(entries.first.id),
              _ => const CreateEntry(),
            },
          ),
      ],
    ),
    changeAt(5),
  );
}

final class _Killer extends EveryStatement {
  new(this.number);

  final int number;
  bool isArmed = false;
  int _count = 0;

  @override
  void next() {
    if (isArmed && ++_count == number) {
      Process.killPid(pid, ProcessSignal.sigkill);
      // Nothing of this process runs after it.
      sleep(const Duration(seconds: 30));
    }
  }
}
