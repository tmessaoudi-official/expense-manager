import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/statement_gap.dart';

/// The account does not hold what the user was shown any more, on the page of a
/// count or of a statement: nothing was written, and the difference is to be
/// looked at again.
final class BalanceMoved implements Exception {
  const new();

  @override
  String toString() => 'BalanceMoved';
}

/// A count of the cash, or a statement whose difference nobody could explain,
/// that may have held an entry all along.
final class ExplainedCount {
  const new _({
    required this.accountId,
    required this.accountName,
    required this.day,
    required this.gap,
    required this.left,
    required this._entryId,
    this.isStatement = false,
  });

  final String accountId;
  final String accountName;

  /// False when it is a count of the cash.
  final bool isStatement;

  /// When it was counted, or the day of the statement.
  final Day day;

  /// What nobody could explain, and what would be [left] of it.
  final Money gap;
  final Money left;

  /// What it wrote.
  final String _entryId;
}

/// The counts of the cash accounts (`LED-010`, `ENG-007` rule 5).
final class CountRepository {
  const new(this._db);

  final StoreDatabase _db;

  /// Keeps what the user [counted] today on a cash account. When that is not
  /// what the ledger holds, one transaction in "Untracked cash" makes up for
  /// it. No other line is confirmed or changed. Gives the count.
  ///
  /// [expected] is the balance the user was shown. When it moved since, this
  /// throws [BalanceMoved].
  Future<String> save(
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
      made = (await EntryRepository(_db).save([
        Payment(
          accountId: accountId,
          day: change.today,
          amount: gap,
          splits: [
            Split(
              amount: gap,
              categoryId: await _untracked(),
              source: CategorySource.user,
            ),
          ],
        ),
      ], change)).single;
      if ((await _held(accountId, change.today)).balance != counted) {
        throw StateError('The account does not come to what was counted');
      }
    }
    final id = change.newId();
    await _db
        .into(_db.cashCountTable)
        .insert(
          CashCountRow(
            householdId: await _db.household(),
            id: id,
            createdAt: change.at,
            updatedAt: change.at,
            accountId: accountId,
            countedOn: change.today,
            countedMinor: counted.minor,
            expectedMinor: expected.minor,
            adjustmentTransactionId: made,
          ),
        );
    return id;
  });

  /// The counts that may have held [entry] all along, before it is saved: of
  /// each cash account it moves, the first one from its day on whose gap it
  /// makes smaller. Only a new entry is asked about: a change may put a slip
  /// right, and nothing here tells. Nothing is asked either when the account
  /// comes to what was counted without a yes.
  ///
  /// Of each other account, the first statement from its day on with a
  /// difference that can hold it whole (`LED-022`).
  Future<List<ExplainedCount>> explainedBy(Entry entry) => _db.transaction(
    () async => [
      if (entry.id == null)
        for (final accountId in {
          for (final move in entry.moves) move.accountId,
        })
          ?await _explained(accountId, [
            for (final move in entry.moves)
              if (move.accountId == accountId) DayTotal(move.day, move.amount),
          ]),
    ],
  );

  Future<ExplainedCount?> _explained(
    String accountId,
    List<DayTotal> moves,
  ) async {
    final account = await AccountRepository(_db).read(accountId);
    if (account == null) return null;
    if (account.type != AccountType.cash) {
      final found = await StatementGaps(_db)
          .explainedBy(accountId, moves, since: account.since);
      return found == null
          ? null
          : ExplainedCount._(
              accountId: accountId,
              accountName: account.title,
              day: found.day,
              gap: found.gap,
              left: found.left,
              entryId: found.id,
              isStatement: true,
            );
    }
    final counts = _db.select(_db.cashCountTable)
      ..where((row) => row.accountId.equals(accountId) & row.deletedAt.isNull())
      ..orderBy([
        (row) => OrderingTerm(expression: row.countedOn),
        (row) => OrderingTerm(expression: row.createdAt),
        (row) => OrderingTerm(expression: row.id),
      ]);
    final all = await counts.get();
    Money upTo(Day day) => balanceOn(
      day,
      opening: Money.zero(account.currency),
      since: account.since,
      movements: moves,
    );

    /// Whether the account comes to what the last count of [day] found, once
    /// the entry is saved.
    Future<bool> isRightOn(Day day) async {
      final last = all.lastWhere((count) => count.countedOn == day);
      final counted = Money(last.countedMinor, account.currency);
      final held = (await _held(accountId, day)).balance;
      return (held + upTo(day) - counted).isZero;
    }

    for (final (i, count) in all.indexed) {
      final made = count.adjustmentTransactionId;
      final booked = made == null ? null : await _booked(accountId, made);
      if (booked == null) continue;
      final moved = upTo(count.countedOn);
      final rest = gapLeft(booked.amount, moved: moved);
      if (rest == booked.amount) continue;
      // A yes moves every later count too: none may be right already, or see
      // something else of the entry, as cash that arrives after this one.
      var isRight = false;
      for (final day in {for (final one in all.skip(i)) one.countedOn}) {
        isRight |= upTo(day) != moved || await isRightOn(day);
      }
      if (isRight) continue;
      return ExplainedCount._(
        accountId: accountId,
        accountName: account.title,
        day: count.countedOn,
        gap: booked.amount,
        left: rest,
        entryId: made!,
      );
    }
    return null;
  }

  /// What a count wrote, while it is still what nobody can explain.
  Future<Payment?> _booked(String accountId, String id) async {
    final entry = await EntryRepository(_db).read(id);
    if (entry is! Payment ||
        entry.foreign != null ||
        entry.fees.isNotEmpty ||
        entry.cover != null ||
        entry.accountId != accountId ||
        entry.splits.length != 1 ||
        entry.splits.single.categoryId != await _untracked() ||
        entry.status == EntryStatus.reconciled) {
      return null;
    }
    return entry;
  }

  /// The counts of [accountIds] are no more, [without] those, and what each had
  /// added goes with it while nobody explained it. True when there was one.
  Future<bool> forget(
    Set<String> accountIds,
    Change change, {
    required Set<String> without,
  }) => _db.transaction(() async {
    final table = _db.cashCountTable;
    final all = [
      for (final row in await (_db.select(
        table,
      )..where((row) => row.deletedAt.isNull())).get())
        if (accountIds.contains(row.accountId) && !without.contains(row.id))
          row,
    ];
    for (final row in all) {
      if (row.adjustmentTransactionId case final id?
          when await _booked(row.accountId, id) != null) {
        await EntryRepository(_db).delete(id, change);
      }
      await (_db.update(table)..where((one) => one.id.equals(row.id))).write(
        CashCountTableCompanion(
          deletedAt: Value(change.at),
          updatedAt: Value(change.at),
        ),
      );
    }
    return all.isNotEmpty;
  });

  /// Writes what is left of the gap: the user said that the count held the
  /// entry. The balance of the account is the one that was counted again. What
  /// the user explained in the meantime is left to them.
  ///
  /// A statement holds [by], the entry, instead: it must be said which one.
  Future<void> explain(ExplainedCount count, Change change, {String? by}) =>
      _db.transaction(() async {
        if (count.isStatement) {
          return await StatementGaps(_db).explain(
            count._entryId,
            count.gap - count.left,
            by: by ?? (throw ArgumentError.notNull('by')),
            change: change,
          );
        }
        final booked = await _booked(count.accountId, count._entryId);
        if (booked == null) return;
        final part = count.gap - count.left;
        await _rewrite(booked, gapLeft(booked.amount, moved: part), change);
      });

  /// Undoes [explain]: gives its part of the gap back, and no other's.
  Future<void> unexplain(ExplainedCount count, Change change) =>
      _db.transaction(() async {
        final part = count.gap - count.left;
        if (count.isStatement) {
          return await StatementGaps(_db)
              .unexplain(count._entryId, part, change);
        }
        final booked = await _booked(count.accountId, count._entryId);
        if (booked != null) {
          return await _rewrite(booked, booked.amount + part, change);
        }
        // Nothing was left of it.
        await EntryRepository(_db).bringBack(count._entryId, change);
        final back = await _booked(count.accountId, count._entryId);
        if (back != null) await _rewrite(back, part, change);
      });

  Future<void> _rewrite(Payment booked, Money gap, Change change) async {
    if (gap == booked.amount) return;
    if (gap.isZero) {
      await EntryRepository(_db).delete(booked.id!, change);
      return;
    }
    await EntryRepository(_db).save([booked.of(gap)], change);
  }

  Future<String> _untracked() async {
    final query = _db.select(_db.categoryTable)
      ..where(
        (row) =>
            row.systemKey.equalsValue(SystemCategory.untrackedCash) &
            row.deletedAt.isNull(),
      );
    return (await query.getSingle()).id;
  }

  Future<AccountBalance> _held(String accountId, Day today) async =>
      (await AccountRepository(_db).balancesOn(today)).singleWhere(
        (held) => held.account.id == accountId,
        orElse: () =>
            throw ArgumentError.value(accountId, 'accountId', 'no such one'),
      );
}
