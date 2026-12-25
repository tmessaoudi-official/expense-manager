import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/entry_repository.dart';

/// The account does not hold what the user was shown any more, on the page of a
/// count or of a statement: nothing was written, and the difference is to be
/// looked at again.
final class BalanceMoved implements Exception {
  const new();

  @override
  String toString() => 'BalanceMoved';
}

/// The counts of the cash accounts (`LED-010`, `ENG-007` rule 5).
final class CountRepository {
  const new(this._db);

  final StoreDatabase _db;

  /// Keeps what the user [counted] today on a cash account. When that is not
  /// what the ledger holds, one transaction in "Untracked cash" makes up for
  /// it. No other line is confirmed or changed.
  ///
  /// [expected] is the balance the user was shown. When it moved since, this
  /// throws [BalanceMoved].
  Future<void> save(
    String accountId, {
    required Money counted,
    required Money expected,
    required Change change,
  }) => _db.transaction(() async {
    if (counted.minor < 0 || counted.minor > largestAmount) {
      throw ArgumentError.value(counted.minor, 'counted');
    }
    final held = await _held(accountId, change.today);
    if (held.account.type != AccountType.cash) {
      throw ArgumentError.value(accountId, 'accountId', 'not a cash account');
    }
    if (counted.currency.code != held.balance.currency.code) {
      throw ArgumentError.value(counted.currency.code, 'counted');
    }
    if (held.balance != expected) throw const BalanceMoved();
    final gap = gapBetween(stated: counted, computed: expected);
    String? made;
    if (!gap.isZero) {
      final untracked = _db.select(_db.categoryTable)
        ..where(
          (row) =>
              row.systemKey.equalsValue(SystemCategory.untrackedCash) &
              row.deletedAt.isNull(),
        );
      made = (await EntryRepository(_db).save([
        Payment(
          accountId: accountId,
          day: change.today,
          amount: gap,
          splits: [
            Split(
              amount: gap,
              categoryId: (await untracked.getSingle()).id,
              source: CategorySource.user,
            ),
          ],
        ),
      ], change)).single;
      if ((await _held(accountId, change.today)).balance != counted) {
        throw StateError('The account does not come to what was counted');
      }
    }
    await _db
        .into(_db.cashCountTable)
        .insert(
          CashCountRow(
            householdId: await _db.household(),
            id: change.newId(),
            createdAt: change.at,
            updatedAt: change.at,
            accountId: accountId,
            countedOn: change.today,
            countedMinor: counted.minor,
            expectedMinor: expected.minor,
            adjustmentTransactionId: made,
          ),
        );
  });

  Future<AccountBalance> _held(String accountId, Day today) async =>
      (await AccountRepository(_db).balancesOn(today)).singleWhere(
        (held) => held.account.id == accountId,
        orElse: () =>
            throw ArgumentError.value(accountId, 'accountId', 'no such one'),
      );
}
