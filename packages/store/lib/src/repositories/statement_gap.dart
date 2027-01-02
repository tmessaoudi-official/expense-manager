import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/joining.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/settling.dart';

/// What nobody could explain on a statement, each written as one entry of the
/// day of that statement, which holds it (`LED-022`).
final class StatementGaps {
  const new(this._db);

  final StoreDatabase _db;

  /// Writes [gap] on the account. Nothing confirms it yet.
  Future<String> write(
    String accountId,
    Money gap, {
    required Day day,
    required String language,
    required Change change,
  }) async {
    final category =
        await _db.unexplainedCategory() ??
        await _db.makeUnexplained(change, language: language);
    return (await EntryRepository(_db).save([
      Payment(
        accountId: accountId,
        day: day,
        amount: gap,
        splits: [
          Split(amount: gap, categoryId: category, source: CategorySource.user),
        ],
      ),
    ], change)).single;
  }

  /// The first one that may have held [moves] all along, and what would be left
  /// of it: from their day on, and only when it can hold them whole. Nothing of
  /// an import is asked about: what another app could not explain is its own.
  Future<({String id, Day day, Money gap, Money left})?> explainedBy(
    String accountId,
    List<DayTotal> moves, {
    required Day? since,
  }) async {
    for (final row in await _rows([accountId])) {
      if (row.status != EntryStatus.reconciled) continue;
      final gap = Money(row.amountMinor, Currency.of(row.currency));
      Money upTo(Day day) => balanceOn(
        day,
        opening: Money.zero(gap.currency),
        since: since,
        movements: moves,
      );
      final moved = upTo(row.date);
      if (moved.isZero ||
          moved.isNegative != gap.isNegative ||
          moved.abs() > gap.abs() ||
          moves.any((one) => one.day > row.date)) {
        continue;
      }
      return (id: row.id, day: row.date, gap: gap, left: gap - moved);
    }
    return null;
  }

  /// The gap [id] held the entry [by], which [moved] its account: the statement
  /// holds it instead.
  Future<void> explain(
    String id,
    Money moved, {
    required String by,
    required Change change,
  }) async {
    final gap = await _still(id);
    if (gap == null) return;
    final left = gapLeft(gap.amount, moved: moved);
    if (gap.amount - left != moved) return;
    await _rewrite(gap, left, change);
    final legs = [by, ?await _peerOf(by)];
    final all = [...legs, ...await _db.feesUnder(legs)];
    await _confirm(
      (row) =>
          row.id.isIn(all) &
          row.accountId.equals(gap.accountId) &
          row.status.equalsValue(EntryStatus.reconciled).not() &
          row.fxStatus.equalsValue(FxStatus.unconverted).not(),
      change,
    );
  }

  /// Undoes [explain]: the gap has its part again.
  Future<void> unexplain(String id, Money moved, Change change) async {
    final gap = await _still(id);
    if (gap != null) return await _rewrite(gap, gap.amount + moved, change);
    // Nothing was left of it.
    await EntryRepository(_db).bringBack(id, change);
    final back = await _still(id);
    if (back != null) await _rewrite(back, moved, change);
  }

  /// Takes away those that were written after [since] on [accountIds]. True
  /// when there was one.
  Future<bool> forget(
    Set<String> accountIds,
    Change change, {
    required DateTime since,
  }) async {
    final all = [
      for (final row in await _rows(accountIds))
        if (row.createdAt.isAfter(since)) row.id,
    ];
    await EntryRepository(_db).deleteAll(all, change, evenReconciled: true);
    return all.isNotEmpty;
  }

  /// Those that are there, the oldest first.
  Future<List<TransactionRow>> _rows(Iterable<String> accountIds) => _db
      .customSelect(
        'SELECT t.* FROM "transaction" t WHERE t.deleted_at IS NULL '
        'AND t.import_batch_id IS NULL AND ${isUnexplained('t')} '
        'AND t.account_id IN '
        '(${[for (final _ in accountIds) '?'].join(', ')}) '
        'ORDER BY t.date, t.created_at, t.id',
        variables: [for (final id in accountIds) Variable(id)],
      )
      .asyncMap(_db.transactionTable.mapFromRow)
      .get();

  /// The entry, while it is still what nobody can explain.
  Future<Payment?> _still(String id) async {
    final entry = await EntryRepository(_db).read(id);
    return entry is Payment &&
            entry.isBare &&
            entry.status == EntryStatus.reconciled &&
            entry.splits.single.categoryId == await _db.unexplainedCategory()
        ? entry
        : null;
  }

  Future<void> _rewrite(Payment gap, Money left, Change change) async {
    final entries = EntryRepository(_db);
    final id = gap.id!;
    if (left == gap.amount) return;
    if (left.isZero) {
      return await entries.delete(id, change, evenReconciled: true);
    }
    await entries.save([gap.of(left)], change, evenReconciled: true);
    // The statement holds the one that changed as it held the other.
    await _confirm((row) => row.id.equals(id), change);
  }

  Future<void> _confirm(
    Expression<bool> Function($TransactionTableTable row) which,
    Change change,
  ) async {
    final query = _db.select(_db.transactionTable)
      ..where((row) => row.deletedAt.isNull() & which(row));
    await Settling(_db, change).confirm(await query.get());
  }

  Future<String?> _peerOf(String id) async => (await (_db.select(
    _db.transactionTable,
  )..where((row) => row.id.equals(id))).getSingleOrNull())?.transferPeerId;
}
