import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/covering.dart';
import 'package:store/src/repositories/joining.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/rate_repository.dart';
import 'package:store/src/repositories/search.dart';
import 'package:store/src/repositories/settling.dart';
import 'package:store/src/whole_json.dart';

/// An entry that cannot be saved. The forms find out before; this is the last
/// guard, for every way in.
final class EntryRefused implements Exception {
  const new(this.problems);

  final Set<EntryProblem> problems;

  @override
  String toString() =>
      'EntryRefused: ${problems.map((problem) => problem.name).join(', ')}';
}

/// The change touches a transaction that a statement confirmed, and the user
/// did not agree to it (`LED-010`).
final class EntryReconciled implements Exception {
  const new();

  @override
  String toString() => 'EntryReconciled';
}

/// The entry [reasons] tell of cannot become a loan (`LED-020` acceptance 5).
final class NoLoan implements Exception {
  const new(this.reasons);

  final Set<LoanBar> reasons;

  @override
  String toString() => 'NoLoan: ${reasons.map((one) => one.name).join(', ')}';
}

/// A transaction that no statement confirmed, and the entry it belongs to.
/// While it waits for a rate, what it took is not known.
typedef Open = ({OpenLine line, Entry entry, bool isWaiting, bool isEstimated});

/// What a filter found (`LED-009`): the first [entries], and the [count] and
/// the [totals] of all of them.
final class Found {
  const new({
    required this.entries,
    required this.count,
    required this.totals,
    this.loans = 0,
    this.corrections = 0,
  });

  final List<Entry> entries;
  final int count;

  /// How many of them were lent or borrowed: the [totals] leave them out.
  final int loans;

  /// How many only corrected a balance: the [totals] leave them out too.
  final int corrections;

  /// One for each currency, never one of them all.
  final List<FilterTotal> totals;
}

/// The transactions (`LED-002`, `LED-004`, `LED-005`, `LED-008`). A transfer is
/// two rows and one [Entry]; its identifier is the one of the row that left.
final class EntryRepository {
  const new(this._db);

  final StoreDatabase _db;

  $TransactionTableTable get _rows => _db.transactionTable;
  $TransactionSplitTableTable get _splits => _db.transactionSplitTable;

  /// The [limit] latest entries, newest first. With an [accountId], those that
  /// touch it.
  Stream<List<Entry>> watchLatest({required int limit, String? accountId}) =>
      _db.watching(readTables, () async {
        final household = await _db.householdOrNull();
        if (household == null) return const [];
        final query = _db.select(_rows)
          ..where((row) => row.deletedAt.isNull())
          // One of the two conditions, so that its index gives the order.
          ..where(
            (row) => accountId == null
                // The leg that arrived is shown with the one that left.
                ? row.householdId.equals(household) &
                      (row.transferPeerId.isNull() |
                          row.amountMinor.isSmallerThanValue(0)) &
                      row.restOfId.isNull()
                // What arrived for a purchase is a part of it.
                : row.accountId.equals(accountId) & _isShown(row),
          )
          ..orderBy([
            (row) => OrderingTerm.desc(row.date),
            (row) => OrderingTerm.desc(row.createdAt),
            (row) => OrderingTerm.desc(row.id),
          ])
          ..limit(limit);
        return await _entries(await query.get());
      });

  /// Every entry that is here, newest first, each with what another account
  /// covers of it and without what was taken for it.
  Future<List<Entry>> readWhole() => _db.transaction(() async {
    final query = _db.select(_rows)
      ..where(
        (row) =>
            row.deletedAt.isNull() &
            (row.transferPeerId.isNull() |
                row.amountMinor.isSmallerThanValue(0)) &
            row.restOfId.isNull() &
            row.feeOfId.isNull(),
      )
      ..orderBy([
        (row) => OrderingTerm.desc(row.date),
        (row) => OrderingTerm.desc(row.createdAt),
        (row) => OrderingTerm.desc(row.id),
      ]);
    return await _entries(await query.get());
  });

  /// Every entry [from] a day and until [to] another, oldest first. A transfer
  /// is there once, when it left or arrived on one of these days. What another
  /// account covers of a purchase is there as the transfer it is.
  Future<List<Entry>> readAll({Day? from, Day? to}) =>
      _db.transaction(() async {
        final other = _db.alias(_rows, 'other');
        Expression<bool> hasOther(
          $TransactionTableTable row, [
          Expression<bool> which = const Constant(true),
        ]) => existsQuery(
          _db.select(other)..where(
            (one) =>
                one.id.equalsExp(row.transferPeerId) &
                one.deletedAt.isNull() &
                which,
          ),
        );
        Expression<bool> isIn($TransactionTableTable row) => Expression.and([
          if (from != null) row.date.isBiggerOrEqualValue('$from'),
          if (to != null) row.date.isSmallerOrEqualValue('$to'),
        ]);
        final query = _db.select(_rows)
          ..where(
            (row) =>
                row.deletedAt.isNull() &
                // A leg that lost the other stands alone.
                (row.amountMinor.isSmallerThanValue(0) | hasOther(row).not()) &
                (isIn(row) | hasOther(row, isIn(other))),
          )
          ..orderBy([
            (row) => OrderingTerm.asc(row.date),
            (row) => OrderingTerm.asc(row.createdAt),
            (row) => OrderingTerm.asc(row.id),
          ]);
        return await _entries(await query.get(), isAsBanks: true);
      });

  /// The first [limit] entries of the [filter], newest first, with what all of
  /// them come to.
  Stream<Found> watchFound(EntryFilter filter, {required int limit}) =>
      _db.watching(
        {
          ...readTables,
          _db.categoryTable,
          // One that is closed has nothing left to sort.
          _db.accountTable,
        },
        () async {
          final (:ids, :count, :loans, :corrections, :totals) = await _db
              .search(filter, limit: limit);
          final rows = {
            for (final row in await _in(
              ids,
              (some) =>
                  (_db.select(_rows)..where((row) => row.id.isIn(some))).get(),
            ))
              row.id: row,
          };
          return Found(
            entries: await _entries([for (final id in ids) rows[id]!]),
            count: count,
            loans: loans,
            corrections: corrections,
            totals: totals,
          );
        },
      );

  /// What no statement confirmed on an account [until] a closing day, and what
  /// is dated in the week after it, both newest first (`LED-010`). What the
  /// opening balance holds is not among them.
  Stream<({List<Open> lines, List<Open> later})> watchOpen(
    String accountId, {
    required Day until,
  }) => _db.watching({...readTables, _db.accountTable}, () async {
    final query = _db.select(_rows)
      ..where(
        (row) =>
            row.accountId.equals(accountId) &
            _isShown(row) &
            _db.isOpenedWith(row).not() &
            row.deletedAt.isNull() &
            row.status.equalsValue(EntryStatus.reconciled).not() &
            row.date.isSmallerOrEqualValue('${until.addDays(7)}'),
      )
      ..orderBy([
        (row) => OrderingTerm.desc(row.date),
        (row) => OrderingTerm.desc(row.createdAt),
        (row) => OrderingTerm.desc(row.id),
      ]);
    final rows = await query.get();
    final entries = await _entries(rows);
    final all = [
      for (final (index, row) in rows.indexed)
        (
          line: OpenLine(
            id: row.id,
            day: row.date,
            amount: switch (entries[index]) {
              final Payment entry => entry.ownOf(accountId),
              Transfer() => Money(row.amountMinor, Currency.of(row.currency)),
            },
          ),
          entry: entries[index],
          isWaiting: row.fxStatus == FxStatus.unconverted,
          isEstimated: row.fxStatus == FxStatus.estimated,
        ),
    ];
    return (
      lines: [
        for (final one in all)
          if (one.line.day <= until) one,
      ],
      later: [
        for (final one in all)
          if (one.line.day > until) one,
      ],
    );
  });

  /// Whether a statement holds the entry, or a part of it: a leg of a transfer,
  /// what was taken for it.
  Future<bool> isReconciled(String id) =>
      _db.transaction(() => isAnyReconciled([id]));

  /// Whether one of [ids] [isReconciled].
  Future<bool> isAnyReconciled(List<String> ids) async {
    if (ids.isEmpty) return false;
    final rows = await _in([
      ...await _db.coveredBy(ids),
    ], (some) => (_db.select(_rows)..where((row) => row.id.isIn(some))).get());
    final legs = [
      for (final row in rows) ...[row.id, ?row.transferPeerId],
    ];
    final all = [...legs, ...await _db.feesUnder(legs)];
    final held = await _in(
      all,
      (some) =>
          (_db.select(_rows)
                ..where(
                  (row) =>
                      row.id.isIn(some) &
                      row.deletedAt.isNull() &
                      row.status.equalsValue(EntryStatus.reconciled),
                )
                ..limit(1))
              .get(),
    );
    return held.isNotEmpty;
  }

  /// The tables an entry is read from.
  Set<TableInfo<Table, Object?>> get readTables => {
    _rows,
    _splits,
    _db.tagTable,
    _db.personTable,
    _db.transactionTagTable,
    _db.payeeTable,
    _db.conversionTable,
    _db.fxRateTable,
    _db.eventTable,
  };

  /// The transfers between two currencies and the purchases in another one,
  /// newest first (`CUR-005`).
  ///
  /// The [last] days are those of an insight: what was written
  /// down late is no news (`GRD-016`).
  Stream<List<Entry>> watchConversions({
    required int limit,
    ({Day today, int days})? last,
  }) => _db.watching(readTables, () async {
    final out = _db.conversionTable;
    final legs = _db.selectOnly(out)
      ..addColumns([out.legOutId])
      ..where(out.deletedAt.isNull());
    final query = _db.select(_rows)
      ..where((row) => row.deletedAt.isNull())
      ..where(
        (row) =>
            row.fxStatus.equalsValue(FxStatus.none).not() |
            row.id.isInQuery(legs),
      )
      ..where(
        (row) => last == null
            ? const Constant(true)
            : row.isHistory.not() &
                  row.date.isBetweenValues(
                    // A day is kept as text, in the order of time.
                    '${last.today.addDays(1 - last.days)}',
                    '${last.today}',
                  ),
      )
      ..orderBy([
        (row) => OrderingTerm.desc(row.date),
        (row) => OrderingTerm.desc(row.createdAt),
      ])
      ..limit(limit);
    return await _entries(await query.get());
  });

  /// Null when there is no such entry or it was deleted.
  Future<Entry?> read(String id) => _db.transaction(() async {
    final row = await _live((await _db.coveredBy([id])).single);
    return row == null ? null : (await _entries([row])).single;
  });

  /// Those of [ids] that are there, in the same order.
  Future<List<Entry>> readThese(List<String> ids) => _db.transaction(() async {
    final rows = {
      for (final row in await _in(
        ids,
        (some) => (_db.select(
          _rows,
        )..where((row) => row.id.isIn(some) & row.deletedAt.isNull())).get(),
      ))
        row.id: row,
    };
    return await _entries([for (final id in ids) ?rows[id]]);
  });

  /// Those of [ids] that were deleted, in the same order.
  Future<List<Entry>> readGone(List<String> ids) => _db.transaction(() async {
    final rows = {
      for (final row in await _in(
        ids,
        (some) => (_db.select(
          _rows,
        )..where((row) => row.id.isIn(some) & row.deletedAt.isNotNull())).get(),
      ))
        row.id: row,
    };
    // What went with each went at the same instant.
    final found = {
      for (final at in {for (final row in rows.values) row.deletedAt})
        for (final one in await _entries([
          for (final row in rows.values)
            if (row.deletedAt == at) row,
        ], goneAt: at))
          one.id: one,
    };
    return [for (final id in ids) ?found[id]];
  });

  /// The one way in: typed, imported, scanned or captured, every entry is
  /// written here, and all of [entries] or none. Returns their identifiers.
  ///
  /// An entry that [isReconciled] is refused with [EntryReconciled] until the
  /// user agreed to change it [evenReconciled].
  Future<List<String>> save(
    List<Entry> entries,
    Change change, {
    bool evenReconciled = false,
  }) => _db.transaction(() async {
    if (!evenReconciled &&
        await isAnyReconciled([for (final entry in entries) ?entry.id])) {
      throw const EntryReconciled();
    }
    final writer = _Writer(_db, change, await _db.household());
    await writer.prepare();
    final ids = [
      for (final entry in entries)
        switch (entry) {
          Payment() => await writer.payment(entry),
          Transfer() => await writer.transfer(entry),
        },
    ];
    await writer.finish();
    // The form may have been filled before the rates of the day came in.
    await Settling(_db, change).entries([
      for (final (index, entry) in entries.indexed)
        if (entry case Payment(foreign: _?) || Entry(id: _?)) ids[index],
    ]);
    return ids;
  });

  /// Hides the entry from every figure. A transfer goes with both its rows, and
  /// each with what was taken for it (docs/spec/02-data-model.md §1.2). Like
  /// [save], it asks for more when the entry [isReconciled].
  Future<void> delete(
    String id,
    Change change, {
    bool evenReconciled = false,
  }) => deleteAll([id], change, evenReconciled: evenReconciled);

  /// [delete] for each of [ids], or for none.
  Future<void> deleteAll(
    List<String> ids,
    Change change, {
    bool evenReconciled = false,
  }) => _db.transaction(() async {
    final rows = await _in(
      [...await _db.coveredBy(ids)],
      (some) => (_db.select(
        _rows,
      )..where((row) => row.id.isIn(some) & row.deletedAt.isNull())).get(),
    );
    if (!evenReconciled &&
        await isAnyReconciled([for (final row in rows) row.id])) {
      throw const EntryReconciled();
    }
    await _mark(rows, was: null, becomes: change.at, at: change.at);
  });

  /// Undoes a [delete], and only what it hid.
  Future<void> bringBack(String id, Change change) => _db.transaction(() async {
    final whole = (await _db.coveredBy([id])).single;
    final query = _db.select(_rows)..where((row) => row.id.equals(whole));
    final row = await query.getSingleOrNull();
    if (row?.deletedAt == null) return;
    await _mark([row!], was: row.deletedAt, becomes: null, at: change.at);
    // What became a loan meanwhile is repaid by nothing, and repays nothing.
    // Nor does what became the correction of a balance.
    await _db.customUpdate(
      'UPDATE "transaction" SET repays_transaction_id = NULL, updated_at = ?2 '
      'WHERE repays_transaction_id IS NOT NULL '
      'AND (id = ?1 OR repays_transaction_id = ?1) '
      'AND (${isAside('"transaction"')} OR EXISTS (SELECT 1 '
      'FROM "transaction" o WHERE o.id = "transaction".repays_transaction_id '
      'AND ${isAside('o')}))',
      variables: [Variable(whole), Variable(change.at.millisecondsSinceEpoch)],
      updates: {_rows},
    );
    await Settling(_db, change).entries([id]);
  });

  /// Puts the mark "to review" on the entry [id], or takes it off: on both rows
  /// of a transfer. Nothing else of it changes, not even what a statement says.
  Future<void> mark(String id, Change change, {required bool isToReview}) =>
      _db.transaction(() async {
        final row = await _live((await _db.coveredBy([id])).single);
        if (row == null) return;
        await (_db.update(
          _rows,
        )..where((one) => one.id.isIn([row.id, ?row.transferPeerId]))).write(
          TransactionTableCompanion(
            isToReview: Value(isToReview),
            updatedAt: Value(change.at),
          ),
        );
      });

  /// How many entries the user wants to come back to, now and after each
  /// change.
  Stream<int> watchToReview() => _db.watching({
    _rows,
  }, () => _db.countOf(const EntryFilter(isToReview: true)));

  /// Gives the entry [id] these [tags] and no other.
  Future<void> writeTags(String id, Set<String> tags, Change change) async {
    final writer = _Writer(_db, change, await _db.household());
    await writer.prepare();
    await writer._writeTags(id, tags, isNew: false);
    await writer.finish();
  }

  Future<void> _mark(
    List<TransactionRow> rows, {
    required DateTime? was,
    required DateTime? becomes,
    required DateTime at,
  }) async {
    for (var i = 0; i < rows.length; i += _some) {
      await _markSome(
        rows.skip(i).take(_some),
        was: was,
        becomes: becomes,
        at: at,
      );
    }
  }

  /// So few that SQLite takes them with their other sides and their fees.
  static const int _some = _most ~/ 2;

  Future<void> _markSome(
    Iterable<TransactionRow> rows, {
    required DateTime? was,
    required DateTime? becomes,
    required DateTime at,
  }) async {
    final legs = [
      for (final row in rows) ...[row.id, ?row.transferPeerId],
    ];
    final fees = await _db.feesUnder(legs, was: was);
    await (_db.update(_db.conversionTable)..where(
          (other) =>
              other.legOutId.isIn(legs) &
              other.deletedAt.equalsNullable(was?.millisecondsSinceEpoch),
        ))
        .write(
          ConversionTableCompanion(
            deletedAt: Value(becomes),
            updatedAt: Value(at),
          ),
        );
    await (_db.update(_rows)..where(
          (other) =>
              other.id.isIn([...legs, ...fees]) &
              other.deletedAt.equalsNullable(was?.millisecondsSinceEpoch),
        ))
        .write(
          TransactionTableCompanion(
            deletedAt: Value(becomes),
            updatedAt: Value(at),
          ),
        );
  }

  Future<TransactionRow?> _live(String id) =>
      (_db.select(_rows)
            ..where((row) => row.id.equals(id) & row.deletedAt.isNull()))
          .getSingleOrNull();

  /// Every row but what arrived for a purchase of its account.
  static Expression<bool> _isShown($TransactionTableTable row) =>
      row.restOfId.isNull() | row.amountMinor.isSmallerThanValue(0);

  /// The entry of each of [found]: the purchase for what covers it, unless they
  /// are told apart, [isAsBanks] do. Those that were deleted have what was
  /// deleted with them, [goneAt] the same instant.
  Future<List<Entry>> _entries(
    List<TransactionRow> found, {
    bool isAsBanks = false,
    DateTime? goneAt,
  }) async {
    final gone = goneAt?.millisecondsSinceEpoch;
    final rows = isAsBanks || goneAt != null ? found : await _whole(found);
    final covers = isAsBanks
        ? const <String, (TransactionRow, TransactionRow)>{}
        : await _db.coversOf([for (final row in rows) row.id], goneAt: goneAt);
    final ids = [for (final row in rows) row.id];
    final peers = {
      for (final row in await _in(
        [for (final row in rows) ?row.transferPeerId],
        (some) =>
            (_db.select(_rows)..where(
                  (row) =>
                      row.id.isIn(some) & row.deletedAt.equalsNullable(gone),
                ))
                .get(),
      ))
        row.id: row,
    };
    final splits = <String, List<TransactionSplitRow>>{};
    for (final row in await _in(
      ids,
      (some) =>
          (_db.select(_splits)
                ..where(
                  (row) =>
                      row.transactionId.isIn(some) & row.deletedAt.isNull(),
                )
                ..orderBy([(row) => OrderingTerm(expression: row.sortOrder)]))
              .get(),
    )) {
      splits.putIfAbsent(row.transactionId, () => []).add(row);
    }
    final payees = {
      for (final row in await _in(
        {for (final row in rows) ?row.payeeId}.toList(),
        (some) => (_db.select(
          _db.payeeTable,
        )..where((row) => row.id.isIn(some))).get(),
      ))
        row.id: row.displayName,
    };
    final people = {
      for (final row in await _in(
        {
          for (final parts in splits.values)
            for (final part in parts) ?part.personId,
        }.toList(),
        (some) => (_db.select(
          _db.personTable,
        )..where((row) => row.id.isIn(some))).get(),
      ))
        row.id: row.name,
    };
    final moved = people.isEmpty ? null : await _db.transferCategory();
    final unexplained = await _db.unexplainedCategory();
    final events = {
      for (final row in await _in(
        {for (final row in rows) ?row.eventId}.toList(),
        (some) => (_db.select(
          _db.eventTable,
        )..where((row) => row.id.isIn(some) & row.deletedAt.isNull())).get(),
      ))
        row.id: (id: row.id, name: row.name, isOutOfUsual: row.isOutOfUsual),
    };
    final tags = await _tagsOf(ids);
    final fees = await _feesOf([...ids, ...peers.keys], goneAt: goneAt);
    final conversions = {
      for (final row in await _in(
        [...ids, ...peers.keys],
        (some) =>
            (_db.select(_db.conversionTable)..where(
                  (row) =>
                      row.legOutId.isIn(some) &
                      row.deletedAt.equalsNullable(gone),
                ))
                .get(),
      ))
        row.legOutId: row,
    };
    final rates = {
      for (final row in await _in(
        {
          for (final row in rows) ?row.referenceRateId,
          for (final row in conversions.values) ?row.referenceRateId,
        }.toList(),
        (some) => (_db.select(
          _db.fxRateTable,
        )..where((row) => row.id.isIn(some))).get(),
      ))
        row.id: _db.rateOf(row),
    };
    return [
      for (final row in rows)
        // A leg that lost the other is shown as what it is alone: the look at
        // the ledger tells (`ENG-014`), and the other entries stay readable.
        if (peers[row.transferPeerId] case final peer?)
          _transfer(row, peer, tags, fees, conversions, rates)
        else
          _payment(
            row,
            splits[row.id] ?? const [],
            payees,
            people,
            tags,
            fees[row.id] ?? const [],
            rates[row.referenceRateId],
            covers[row.id],
            events[row.eventId],
            isLoan: switch (splits[row.id]) {
              [final only] => only.personId != null && only.categoryId == moved,
              _ => false,
            },
            isUnexplained: switch (splits[row.id]) {
              [TransactionSplitRow(:final categoryId?)] =>
                categoryId == unexplained,
              _ => false,
            },
          ),
    ];
  }

  Future<List<TransactionRow>> _whole(List<TransactionRow> rows) async {
    final purchases = {
      for (final row in await _in(
        {for (final row in rows) ?row.restOfId}.toList(),
        (some) => (_db.select(
          _rows,
        )..where((row) => row.id.isIn(some) & row.deletedAt.isNull())).get(),
      ))
        row.id: row,
    };
    return [for (final row in rows) purchases[row.restOfId] ?? row];
  }

  /// A fee of its entry: money taken, or that will be once there is a rate. A
  /// row the user turned into money given back still goes with its entry, and
  /// is none.
  static Expression<bool> _isFee($TransactionTableTable row) =>
      row.amountMinor.isSmallerThanValue(0) |
      (row.amountMinor.equals(0) &
          row.originalAmountMinor.isSmallerThanValue(0));

  Future<Map<String, List<Fee>>> _feesOf(
    List<String> ids, {
    DateTime? goneAt,
  }) async {
    final found = <String, List<Fee>>{};
    for (final row in await _in(
      ids,
      (some) =>
          (_db.select(_rows)
                ..where(
                  (row) =>
                      row.feeOfId.isIn(some) &
                      row.deletedAt.equalsNullable(
                        goneAt?.millisecondsSinceEpoch,
                      ) &
                      _isFee(row),
                )
                ..orderBy([(row) => OrderingTerm(expression: row.createdAt)]))
              .get(),
    )) {
      found
          .putIfAbsent(row.feeOfId!, () => [])
          .add(
            Fee(
              id: row.id,
              accountId: row.accountId,
              amount: -Money(row.amountMinor, Currency.of(row.currency)),
              read: -Money(row.amountMinor, Currency.of(row.currency)),
              isEstimated: row.fxStatus == FxStatus.estimated,
            ),
          );
    }
    return found;
  }

  Future<Map<String, Set<String>>> _tagsOf(List<String> ids) async {
    final (links, names) = (_db.transactionTagTable, _db.tagTable);
    final found = <String, Set<String>>{};
    for (final row in await _in(
      ids,
      (some) =>
          (_db.select(links).join([
                  innerJoin(names, names.id.equalsExp(links.tagId)),
                ])
                ..where(
                  links.transactionId.isIn(some) & links.deletedAt.isNull(),
                )
                ..orderBy([OrderingTerm(expression: names.name)]))
              .get(),
    )) {
      found
          .putIfAbsent(row.readTable(links).transactionId, () => {})
          .add(row.readTable(names).name);
    }
    return found;
  }

  /// SQLite takes a limited number of values in one statement.
  Future<List<T>> _in<T>(
    List<String> ids,
    Future<List<T>> Function(List<String> some) read,
  ) async => [
    for (var i = 0; i < ids.length; i += _most)
      ...await read(ids.skip(i).take(_most).toList()),
  ];

  static const _most = 900;

  Payment _payment(
    TransactionRow row,
    List<TransactionSplitRow> splits,
    Map<String, String> payees,
    Map<String, String> people,
    Map<String, Set<String>> tags,
    List<Fee> fees,
    FxRate? reference,
    (TransactionRow, TransactionRow)? cover,
    InEvent? event, {
    required bool isLoan,
    required bool isUnexplained,
  }) {
    final currency = Currency.of(row.currency);
    final typed = switch (row.originalCurrency) {
      final code? => Currency.of(code),
      null => null,
    };
    return Payment(
      id: row.id,
      accountId: row.accountId,
      day: row.date,
      amount: Money(row.amountMinor, currency),
      splits: [
        for (final split in splits)
          Split(
            amount: Money(split.amountMinor, currency),
            original: split.originalAmountMinor == null
                ? null
                : Money(split.originalAmountMinor!, typed!),
            categoryId: split.categoryId,
            person: people[split.personId],
            memo: split.memo,
            source: split.categorySource,
            confidence: split.confidenceBp,
            evidence: readTexts(split.evidence),
            isConfirmed:
                isGuess(split.categorySource) && split.confirmedAt != null,
          ),
      ],
      payee: payees[row.payeeId],
      rawText: row.descriptionRaw,
      note: row.note,
      tags: tags[row.id] ?? const {},
      occurredAt: row.occurredAt,
      status: row.status,
      source: row.source,
      fees: fees,
      feeOfId: row.feeOfId,
      cover: switch (cover) {
        (final left, _) => (
          accountId: left.accountId,
          amount: -Money(left.amountMinor, Currency.of(left.currency)),
        ),
        null => null,
      },
      country: row.jurisdictionOverride,
      isExpectedBack: row.isReimbursable,
      isOccasional: row.isOccasional,
      event: event,
      isToReview: row.isToReview,
      isByCard: row.isByCard,
      isLoan: isLoan,
      isUnexplained: isUnexplained,
      formerCategory: row.formerCategory,
      expiresOn: row.expiresOn,
      foreign: typed == null
          ? null
          : ForeignAmount(
              original: Money(row.originalAmountMinor!, typed),
              status: row.fxStatus,
              source: row.fxSource,
              rate: row.fxRate == null ? null : Decimal.parse(row.fxRate!),
              rateDay: row.fxRateDate,
              reference: reference,
            ),
    );
  }

  Transfer _transfer(
    TransactionRow row,
    TransactionRow peer,
    Map<String, Set<String>> tags,
    Map<String, List<Fee>> fees,
    Map<String, ConversionRow> conversions,
    Map<String, FxRate> rates,
  ) {
    final (left, arrived) = row.amountMinor < 0 ? (row, peer) : (peer, row);
    final conversion = conversions[left.id];
    return Transfer(
      id: left.id,
      fromId: left.accountId,
      toId: arrived.accountId,
      day: left.date,
      arrivalDay: arrived.date == left.date ? null : arrived.date,
      sent: -Money(left.amountMinor, Currency.of(left.currency)),
      received: Money(arrived.amountMinor, Currency.of(arrived.currency)),
      note: left.note,
      tags: tags[row.id] ?? const {},
      source: left.source,
      fees: fees[left.id] ?? const [],
      method: conversion?.methodLabel,
      expiresOn: arrived.expiresOn,
      isToReview: left.isToReview,
      reference: rates[conversion?.referenceRateId],
    );
  }
}

/// Writes the entries of one change. The names already known are read once, so
/// that a file of thousands of rows stays fast.
final class _Writer {
  new(this._db, this._change, this._household);

  final StoreDatabase _db;
  final Change _change;
  final String _household;

  late final Map<String, AccountRow> _accounts;
  late final Set<String> _categories;
  late final String _feeCategory;

  /// Null until an import from another app held the correction of a balance.
  late final String? _unexplained;
  final _rates = <Day, List<FxRate>>{};
  late final Map<String, String> _payees;
  late final Map<String, String> _tags;
  late final Map<String, String> _people;

  /// The events that are there.
  late final Set<String> _events;

  // New rows are sent together at the end: one trip to the database instead of
  // one for each row.
  final _newRows = <Insertable<TransactionRow>>[];
  final _newSplits = <Insertable<TransactionSplitRow>>[];
  final _newTags = <Insertable<TransactionTagRow>>[];
  final _newConversions = <Insertable<ConversionRow>>[];

  final _covered = <String>[];
  final _uncovered = <String>[];

  Future<void> finish() async {
    await _db.batch((batch) {
      batch
        ..insertAll(_db.transactionTable, _newRows)
        ..insertAll(_db.transactionSplitTable, _newSplits)
        ..insertAll(_db.transactionTagTable, _newTags)
        ..insertAll(_db.conversionTable, _newConversions);
    });
    for (final id in _covered) {
      await _confirmTogether(id);
    }
    // Its own account paid less than all of it on the statement that held it.
    await _release(_uncovered);
  }

  /// A statement holds one line for a purchase and what arrived for it: when
  /// one of the two is not on it any more, none is.
  Future<void> _confirmTogether(String id) async {
    final table = _db.transactionTable;
    final rows =
        await (_db.select(table)..where(
              (row) =>
                  (row.id.equals(id) |
                      row.restOfId.equals(id) &
                          row.amountMinor.isBiggerThanValue(0)) &
                  row.deletedAt.isNull(),
            ))
            .get();
    final held = rows.where((row) => row.status == EntryStatus.reconciled);
    if (held.isEmpty || held.length == rows.length) return;
    await _release([for (final row in held) row.id]);
  }

  Future<void> _release(List<String> ids) =>
      (_db.update(_db.transactionTable)..where(
            (row) =>
                row.id.isIn(ids) &
                row.status.equalsValue(EntryStatus.reconciled),
          ))
          .write(
            const TransactionTableCompanion(status: Value(EntryStatus.pending)),
          );

  Future<void> prepare() async {
    _accounts = {
      for (final row in await _db.select(_db.accountTable).get()) row.id: row,
    };
    final categories = _db.select(_db.categoryTable)
      ..where((row) => row.deletedAt.isNull());
    final shown = await categories.get();
    _categories = {for (final row in shown) row.id};
    _unexplained = shown
        .where((row) => row.systemKey == SystemCategory.unexplained)
        .firstOrNull
        ?.id;
    _feeCategory = shown
        .singleWhere((row) => row.systemKey == SystemCategory.fxAndFees)
        .id;
    final payees = _db.select(_db.payeeTable)
      ..where((row) => row.deletedAt.isNull());
    _payees = {
      for (final row in await payees.get()) foldName(row.displayName): row.id,
    };
    final tags = _db.select(_db.tagTable)
      ..where((row) => row.deletedAt.isNull());
    _tags = {for (final row in await tags.get()) foldName(row.name): row.id};
    final events = _db.select(_db.eventTable)
      ..where((row) => row.deletedAt.isNull());
    _events = {for (final row in await events.get()) row.id};
    final people = _db.select(_db.personTable)
      ..where((row) => row.deletedAt.isNull());
    _people = {
      for (final row in await people.get()) foldName(row.name): row.id,
    };
  }

  Future<String> payment(Payment entry) async {
    _check(entry);
    _money(entry.accountId, entry.amount);
    if (entry.splits.any(
      (split) =>
          split.categoryId != null && !_categories.contains(split.categoryId),
    )) {
      throw const EntryRefused({EntryProblem.unknownCategory});
    }
    final foreign = entry.foreign;
    // Any other category makes it an ordinary entry again.
    final isUnexplained =
        _unexplained != null &&
        entry.splits.any((split) => split.categoryId == _unexplained);
    if (isUnexplained && !entry.isBare) {
      throw const EntryRefused({EntryProblem.badCorrection});
    }
    if (entry case Payment(isLoan: true, :final id?)) {
      final reasons = await _db.whyNoLoan(id);
      if (reasons.isNotEmpty) throw NoLoan(reasons);
    }
    // What the user says of a purchase holds for no other money.
    final isPurchase =
        !entry.isLoan &&
        !isUnexplained &&
        entry.feeOfId == null &&
        entry.typed.isNegative;
    final yardstick = foreign == null
        ? null
        : await _yardstick(
            foreign.original.currency,
            entry.amount.currency,
            entry.day,
          );
    final values = _shared(entry).copyWith(
      accountId: Value(entry.accountId),
      date: Value(entry.day),
      occurredAt: Value(entry.occurredAt),
      amountMinor: Value(entry.amount.minor),
      currency: Value(entry.amount.currency.code),
      // Nobody is paid by a loan: it names the person. Nor by what only
      // corrected a balance.
      payeeId: Value(
        entry.isLoan || isUnexplained ? null : await _payee(entry.payee),
      ),
      descriptionRaw: Value(entry.rawText),
      status: Value(entry.status),
      jurisdictionOverride: Value(_elsewhere(entry)),
      originalAmountMinor: Value(foreign?.original.minor),
      originalCurrency: Value(foreign?.original.currency.code),
      fxStatus: Value(foreign?.status ?? FxStatus.none),
      fxSource: Value(foreign?.source),
      fxRate: Value(foreign?.rate?.toString()),
      fxRateDate: Value(foreign?.rateDay),
      referenceRateId: Value(yardstick),
      isReimbursable: Value(entry.isExpectedBack && isPurchase),
      isOccasional: Value(entry.isOccasional && isPurchase),
      eventId: Value(isPurchase ? entry.event?.id : null),
      isByCard: Value(isPurchase ? entry.isByCard : null),
      expiresOn: Value(entry.expiresOn),
    );
    final id = entry.id ?? _change.newId();
    if (entry.id == null) {
      _insert(
        id,
        entry,
        values.copyWith(formerCategory: Value(entry.formerCategory)),
      );
    } else {
      final before = await _existing(id, isTransfer: false);
      final isAlone = before.transferPeerId != null;
      if (isAlone) await _forgetConversions(id);
      // The user saw no event, for it was deleted: the undo of that brings back
      // its expenses too, and those that were changed meanwhile.
      final isGone =
          before.eventId != null && !_events.contains(before.eventId);
      await _update(
        before,
        values.copyWith(
          transferPeerId: isAlone ? const Value(null) : const Value.absent(),
          eventId: isPurchase && entry.event == null && isGone
              ? const Value.absent()
              : values.eventId,
        ),
      );
    }
    await _writeSplits(
      id,
      entry.isLoan || isUnexplained
          ? [
              Split(
                amount: entry.amount,
                categoryId: isUnexplained
                    ? _unexplained
                    : await _db.transferCategory(),
                // Nobody chose it, and nobody learns from it.
                source: .rule,
                person: entry.splits.single.person,
              ),
            ]
          : entry.splits,
      isNew: entry.id == null,
      isForSomeone: isPurchase || entry.isLoan,
    );
    await _writeTags(id, entry.tags, isNew: entry.id == null);
    await _writeFees(id, entry, [if (entry.id != null) id]);
    await _writeCover(id, entry);
    return id;
  }

  /// Both rows of what another account covers, or none: each keeps its place
  /// while the amount changes.
  Future<void> _writeCover(String id, Payment entry) async {
    final cover = entry.cover;
    final before = entry.id == null ? null : (await _db.coversOf([id]))[id];
    if (cover == null) {
      if (before case (final left, final arrived)) {
        await (_db.update(
          _db.transactionTable,
        )..where((row) => row.id.isIn([left.id, arrived.id]))).write(
          TransactionTableCompanion(
            deletedAt: Value(_change.at),
            updatedAt: Value(_change.at),
          ),
        );
        _uncovered.add(id);
      }
      return;
    }
    _money(cover.accountId, cover.amount);
    final left = before?.$1.id ?? _change.newId();
    final arrived = before?.$2.id ?? _change.newId();
    for (final (row, own, peer, account, amount) in [
      (before?.$1, left, arrived, cover.accountId, -cover.amount),
      (before?.$2, arrived, left, entry.accountId, cover.amount),
    ]) {
      final values = TransactionTableCompanion(
        accountId: Value(account),
        date: Value(entry.day),
        amountMinor: Value(amount.minor),
        currency: Value(amount.currency.code),
        transferPeerId: Value(peer),
        restOfId: Value(id),
        updatedAt: Value(_change.at),
      );
      if (row == null) {
        _insert(
          own,
          entry,
          values.copyWith(status: const Value(EntryStatus.pending)),
        );
      } else {
        await _update(row, values);
      }
    }
    _covered.add(id);
  }

  Future<String> transfer(Transfer entry) async {
    _check(entry);
    _money(entry.fromId, entry.sent);
    _money(entry.toId, entry.received);
    final TransactionRow? leftRow;
    final TransactionRow? arrivedRow;
    if (entry.id case final id?) {
      final row = await _existing(id, isTransfer: true);
      final peer = await _existing(row.transferPeerId!, isTransfer: true);
      final (out, into) = row.amountMinor < 0 ? (row, peer) : (peer, row);
      // Turned round: each row stays with its account, and so does what its
      // bank said about it.
      final isTurned =
          out.accountId == entry.toId || into.accountId == entry.fromId;
      (leftRow, arrivedRow) = isTurned ? (into, out) : (out, into);
    } else {
      (leftRow, arrivedRow) = (null, null);
    }
    final left = leftRow?.id ?? _change.newId();
    final arrived = arrivedRow?.id ?? _change.newId();
    for (final (id, before, peer, account, day, amount) in [
      (left, leftRow, arrived, entry.fromId, entry.day, -entry.sent),
      (
        arrived,
        arrivedRow,
        left,
        entry.toId,
        entry.arrivalDay ?? entry.day,
        entry.received,
      ),
    ]) {
      final values = _shared(entry).copyWith(
        accountId: Value(account),
        date: Value(day),
        amountMinor: Value(amount.minor),
        currency: Value(amount.currency.code),
        transferPeerId: Value(peer),
        expiresOn: Value(id == arrived ? entry.expiresOn : null),
      );
      if (before == null) {
        _insert(
          id,
          entry,
          values.copyWith(status: const Value(EntryStatus.pending)),
        );
      } else {
        await _update(before, values);
      }
      await _writeTags(id, entry.tags, isNew: before == null);
    }
    final legs = [
      if (leftRow != null) ...[left, arrived],
    ];
    await _writeConversion(left, arrived, entry, legs);
    await _writeFees(left, entry, legs);
    return left;
  }

  Future<String?> _yardstick(Currency from, Currency to, Day day) async {
    final found = await _db.yardstick(
      from: from,
      to: to,
      day: day,
      rates: _rates[day] ??= await _db.ratesOn(day),
      change: _change,
    );
    return found?.id;
  }

  /// One row for a transfer between two currencies and none otherwise
  /// (invariant 3). [before] are the rows of a transfer that was there.
  Future<void> _writeConversion(
    String left,
    String arrived,
    Transfer entry,
    List<String> before,
  ) async {
    final table = _db.conversionTable;
    final query = _db.select(table)
      ..where((row) => row.legOutId.isIn(before) & row.deletedAt.isNull());
    final row = before.isEmpty ? null : await query.getSingleOrNull();
    final (from, to) = (entry.sent.currency, entry.received.currency);
    if (from.code == to.code) {
      if (row != null) {
        await (_db.update(
          table,
        )..where((other) => other.id.equals(row.id))).write(
          ConversionTableCompanion(
            deletedAt: Value(_change.at),
            updatedAt: Value(_change.at),
          ),
        );
      }
      return;
    }
    final values = ConversionTableCompanion(
      legOutId: Value(left),
      legInId: Value(arrived),
      realisedRate: Value(
        '${realisedRate(from: entry.sent, to: entry.received)}',
      ),
      referenceRateId: Value(await _yardstick(from, to, entry.day)),
      methodLabel: Value(_text(entry.method)),
      updatedAt: Value(_change.at),
    );
    if (row != null) {
      await (_db.update(
        table,
      )..where((other) => other.id.equals(row.id))).write(values);
    } else {
      _newConversions.add(
        values.copyWith(
          id: Value(_change.newId()),
          householdId: Value(_household),
          createdAt: Value(_change.at),
        ),
      );
    }
  }

  /// Each fee is a transaction of its own, in the category of the app for them.
  /// [before] are the rows the fees that are there may belong to.
  Future<void> _writeFees(
    String parent,
    Entry entry,
    List<String> before,
  ) async {
    final table = _db.transactionTable;
    final query = _db.select(table)
      ..where(
        (row) =>
            row.feeOfId.isIn(before) &
            row.deletedAt.isNull() &
            EntryRepository._isFee(row),
      );
    final known = {
      if (before.isNotEmpty)
        for (final row in await query.get()) row.id: row,
    };
    for (final fee in entry.fees) {
      _money(fee.accountId, fee.amount);
      final row = known.remove(fee.id);
      final amount = -fee.amount;
      var values = TransactionTableCompanion(
        accountId: Value(fee.accountId),
        date: Value(entry.day),
        amountMinor: Value(amount.minor),
        currency: Value(amount.currency.code),
        feeOfId: Value(parent),
        updatedAt: Value(_change.at),
      );
      if (row == null) {
        final id = _change.newId();
        _insert(
          id,
          entry,
          values.copyWith(status: const Value(EntryStatus.pending)),
        );
        await _writeSplits(id, [
          Split(
            amount: amount,
            categoryId: _feeCategory,
            source: CategorySource.user,
          ),
        ], isNew: true);
        continue;
      }
      // It is an entry of its own, and may have been changed there: only what
      // was typed here is written.
      final isTyped =
          fee.amount.minor != (fee.read?.minor ?? -row.amountMinor) ||
          row.accountId != fee.accountId;
      if (!isTyped) {
        values = values.copyWith(amountMinor: const Value.absent());
      } else {
        values = values.copyWith(
          originalAmountMinor: const Value(null),
          originalCurrency: const Value(null),
          fxStatus: const Value(FxStatus.none),
          fxSource: const Value(null),
          fxRate: const Value(null),
          fxRateDate: const Value(null),
          referenceRateId: const Value(null),
        );
        await _db.rescaleSplits(
          row.id,
          amount,
          change: _change,
          original: null,
        );
      }
      await _update(row, values);
    }
    final gone = [...known.keys, ...await _db.feesUnder(known.keys)];
    await (_db.update(table)..where((row) => row.id.isIn(gone))).write(
      TransactionTableCompanion(
        deletedAt: Value(_change.at),
        updatedAt: Value(_change.at),
      ),
    );
    await _follow(entry.day, [for (final fee in entry.fees) ?fee.id]);
  }

  /// What was taken for a fee is of the day of the fee.
  Future<void> _follow(Day day, List<String> fees) async {
    final under = await _db.feesUnder(fees);
    final query = _db.select(_db.transactionTable)
      ..where((row) => row.id.isIn(under));
    for (final row in await query.get()) {
      await _update(
        row,
        TransactionTableCompanion(
          date: Value(day),
          updatedAt: Value(_change.at),
        ),
      );
    }
  }

  void _check(Entry entry) {
    final problems = entry.problems;
    if (problems.isNotEmpty) throw EntryRefused(problems);
  }

  /// An amount is always in the currency of its account (invariant 2).
  void _money(String accountId, Money amount) {
    final account = _accounts[accountId];
    if (account == null) {
      throw ArgumentError.value(accountId, 'account', 'no such account');
    }
    if (account.currency != amount.currency.code) {
      throw const EntryRefused({EntryProblem.mixedCurrencies});
    }
  }

  /// The country of a purchase when it is not the one of its account, so that
  /// the others follow an account whose country is corrected.
  String? _elsewhere(Payment entry) {
    final country = entry.country;
    if (country == null) return null;
    if (!_countryCode.hasMatch(country)) {
      throw ArgumentError.value(country, 'country', 'two capital letters');
    }
    return country == _accounts[entry.accountId]!.jurisdiction ? null : country;
  }

  static final _countryCode = RegExp(r'^[A-Z]{2}$');

  TransactionTableCompanion _shared(Entry entry) => TransactionTableCompanion(
    note: Value(_text(entry.note)),
    isToReview: Value(entry.isToReview),
    updatedAt: Value(_change.at),
  );

  Future<TransactionRow> _existing(
    String id, {
    required bool isTransfer,
  }) async {
    final query = _db.select(_db.transactionTable)
      ..where((row) => row.id.equals(id) & row.deletedAt.isNull());
    final row = await query.getSingleOrNull();
    // A leg that lost the other one is shown, and changed, as an entry.
    if (row == null || await _hasPeer(row) != isTransfer) {
      throw ArgumentError.value(id, 'id', 'no such entry to change');
    }
    return row;
  }

  Future<bool> _hasPeer(TransactionRow row) async {
    final peer = row.transferPeerId;
    if (peer == null) return false;
    final query = _db.select(_db.transactionTable)
      ..where((other) => other.id.equals(peer) & other.deletedAt.isNull());
    return await query.getSingleOrNull() != null;
  }

  Future<void> _forgetConversions(String leg) =>
      (_db.update(_db.conversionTable)..where(
            (row) =>
                (row.legOutId.equals(leg) | row.legInId.equals(leg)) &
                row.deletedAt.isNull(),
          ))
          .write(
            ConversionTableCompanion(
              deletedAt: Value(_change.at),
              updatedAt: Value(_change.at),
            ),
          );

  /// [values] with the text the row is found by, as it will be.
  TransactionTableCompanion _findable(
    TransactionTableCompanion values, [
    TransactionRow? before,
  ]) => values.copyWith(
    searchText: Value(
      searchTextOf(
        note: values.note.present ? values.note.value : before?.note,
        rawText: values.descriptionRaw.present
            ? values.descriptionRaw.value
            : before?.descriptionRaw,
        formerCategory: before == null
            ? values.formerCategory.value
            : before.formerCategory,
      ),
    ),
  );

  void _insert(String id, Entry entry, TransactionTableCompanion values) =>
      _newRows.add(
        _findable(values).copyWith(
          id: Value(id),
          householdId: Value(_household),
          createdAt: Value(_change.at),
          fxStatus: values.fxStatus.present
              ? values.fxStatus
              : const Value(FxStatus.none),
          // Only a balance that agrees says so.
          status: values.status.value == EntryStatus.reconciled
              ? const Value(EntryStatus.pending)
              : values.status,
          source: Value(entry.source),
          isHistory: Value(isHistory(entry.day, recordedOn: _change.today)),
          isReimbursable: values.isReimbursable.present
              ? values.isReimbursable
              : const Value(false),
          isToReview: values.isToReview.present
              ? values.isToReview
              : const Value(false),
        ),
      );

  Future<void> _update(
    TransactionRow before,
    TransactionTableCompanion changes,
  ) {
    // What a bank said about a row is worth nothing on another account.
    final moved =
        changes.accountId.present &&
        before.accountId != changes.accountId.value;
    final isReconciled = before.status == EntryStatus.reconciled;
    final values = _findable(changes, before).copyWith(
      status: isReconciled
          ? Value(
              _isStillOnStatement(before, changes)
                  ? EntryStatus.reconciled
                  : EntryStatus.pending,
            )
          : changes.status.present &&
                changes.status.value == EntryStatus.reconciled
          ? Value(before.status)
          : changes.status,
    );
    return (_db.update(
      _db.transactionTable,
    )..where((row) => row.id.equals(before.id))).write(
      moved
          ? values.copyWith(
              status: const Value(EntryStatus.pending),
              bookedOn: const Value(null),
              importHash: const Value(null),
              externalRef: const Value(null),
              balanceAfterMinor: const Value(null),
            )
          : values,
    );
  }

  /// The statement held an amount, up to a day. A note or a category is not on
  /// it.
  bool _isStillOnStatement(
    TransactionRow before,
    TransactionTableCompanion changes,
  ) {
    final last = _accounts[before.accountId]!.lastReconciledOn;
    return (!changes.amountMinor.present ||
            changes.amountMinor.value == before.amountMinor) &&
        (!changes.fxStatus.present ||
            changes.fxStatus.value == FxStatus.none ||
            changes.fxStatus.value == FxStatus.realised) &&
        last != null &&
        changes.date.value <= last;
  }

  /// Keeps the rows that are there, in order, so that a part keeps its
  /// identifier when only its amount changes.
  Future<void> _writeSplits(
    String transaction,
    List<Split> splits, {
    required bool isNew,
    bool isForSomeone = false,
  }) async {
    final table = _db.transactionSplitTable;
    final query = _db.select(table)
      ..where(
        (row) => row.transactionId.equals(transaction) & row.deletedAt.isNull(),
      )
      ..orderBy([(row) => OrderingTerm(expression: row.sortOrder)]);
    final before = isNew ? const <TransactionSplitRow>[] : await query.get();
    final people = [
      for (final split in splits)
        if (isForSomeone) await _person(split.person) else null,
    ];
    final known = _pair(before, splits, people);
    final spare = [...before.where((row) => !known.contains(row))];
    for (final (index, split) in splits.indexed) {
      final source = split.categoryId == null
          ? CategorySource.none
          : split.source;
      final values = TransactionSplitTableCompanion(
        categoryId: Value(split.categoryId),
        amountMinor: Value(split.amount.minor),
        originalAmountMinor: Value(split.original?.minor),
        personId: Value(people[index]),
        memo: Value(_text(split.memo)),
        categorySource: Value(source),
        // Not said is not changed: a form knows neither.
        confidenceBp: Value.absentIfNull(split.confidence),
        evidence: Value.absentIfNull(writeTexts(split.evidence)),
        sortOrder: Value(index),
        updatedAt: Value(_change.at),
      );
      final row = known[index];
      final isSame =
          row != null &&
          row.categoryId == split.categoryId &&
          row.categorySource == source;
      // The usual one of a payee was chosen for all of them, not for this one.
      final isAgreed = isGuess(source)
          ? split.isConfirmed
          : source == CategorySource.user || source == CategorySource.imported;
      // How sure the app was, and the user's word, were about another one. What
      // it proposed stays, to know how often it was right.
      final said = isSame
          ? values.copyWith(
              // A choice of the user without a moment is of a ledger of before:
              // saved again, it is not said again.
              confirmedAt:
                  isAgreed && isGuess(source) && row.confirmedAt == null
                  ? Value(_change.at)
                  : const Value.absent(),
            )
          : values.copyWith(
              confidenceBp: Value(split.confidence),
              evidence: Value(writeTexts(split.evidence)),
              confirmedAt: Value(isAgreed ? _change.at : null),
              proposedCategoryId: Value(
                isGuess(source)
                    ? split.categoryId
                    : split.proposedId ?? row?.proposedCategoryId,
              ),
            );
      final target = row ?? (spare.isEmpty ? null : spare.removeAt(0));
      if (target != null) {
        await (_db.update(
          table,
        )..where((other) => other.id.equals(target.id))).write(said);
      } else {
        _newSplits.add(
          said.copyWith(
            id: Value(_change.newId()),
            householdId: Value(_household),
            createdAt: Value(_change.at),
            transactionId: Value(transaction),
          ),
        );
      }
    }
    for (final row in spare) {
      await (_db.update(
        table,
      )..where((other) => other.id.equals(row.id))).write(
        TransactionSplitTableCompanion(
          deletedAt: Value(_change.at),
          updatedAt: Value(_change.at),
        ),
      );
    }
  }

  /// The row that each of [splits] was before, null when it is a new part. A
  /// part that moved is known by its category, and by its name among [people].
  /// The others are the corrected ones, when there are as many parts as there
  /// were.
  static List<TransactionSplitRow?> _pair(
    List<TransactionSplitRow> before,
    List<Split> splits,
    List<String?> people,
  ) {
    final found = List<TransactionSplitRow?>.filled(splits.length, null);
    for (final isSame in <bool Function(int, int)>[
      (index, at) =>
          index == at &&
          before[at].personId == people[index] &&
          before[at].categoryId == splits[index].categoryId &&
          before[at].categorySource == splits[index].source,
      (index, at) =>
          before[at].personId == people[index] &&
          before[at].categoryId == splits[index].categoryId &&
          before[at].categorySource == splits[index].source,
      (index, at) =>
          index == at &&
          before[at].categoryId == splits[index].categoryId &&
          before[at].categorySource == splits[index].source,
      (index, at) =>
          before[at].categoryId == splits[index].categoryId &&
          before[at].categorySource == splits[index].source,
      (index, at) => before[at].categoryId == splits[index].categoryId,
      (index, at) => index == at && before.length == splits.length,
    ]) {
      for (var index = 0; index < splits.length; index++) {
        for (var at = 0; at < before.length && found[index] == null; at++) {
          if (!found.contains(before[at]) && isSame(index, at)) {
            found[index] = before[at];
          }
        }
      }
    }
    return found;
  }

  Future<void> _writeTags(
    String transaction,
    Set<String> names, {
    required bool isNew,
  }) async {
    final table = _db.transactionTagTable;
    final wanted = {
      for (final name in names)
        if (name.trim().isNotEmpty) await _tag(name.trim()),
    };
    final query = _db.select(table)
      ..where((row) => row.transactionId.equals(transaction));
    final before = {
      if (!isNew)
        for (final row in await query.get()) row.tagId: row,
    };
    for (final tag in {...wanted, ...before.keys}) {
      final row = before[tag];
      final isWanted = wanted.contains(tag);
      if (row == null) {
        _newTags.add(
          TransactionTagRow(
            id: _change.newId(),
            householdId: _household,
            createdAt: _change.at,
            updatedAt: _change.at,
            transactionId: transaction,
            tagId: tag,
          ),
        );
      } else if ((row.deletedAt == null) != isWanted) {
        await (_db.update(
          table,
        )..where((other) => other.id.equals(row.id))).write(
          TransactionTagTableCompanion(
            deletedAt: Value(isWanted ? null : _change.at),
            updatedAt: Value(_change.at),
          ),
        );
      }
    }
  }

  Future<String> _tag(String name) async {
    if (_tags[foldName(name)] case final known?) return known;
    final id = _change.newId();
    await _db
        .into(_db.tagTable)
        .insert(
          TagRow(
            id: id,
            householdId: _household,
            createdAt: _change.at,
            updatedAt: _change.at,
            name: name,
          ),
        );
    return _tags[foldName(name)] = id;
  }

  Future<String?> _person(String? name) async {
    final clean = _text(name);
    if (clean == null) return null;
    if (_people[foldName(clean)] case final known?) return known;
    final id = _change.newId();
    await _db
        .into(_db.personTable)
        .insert(
          PersonRow(
            id: id,
            householdId: _household,
            createdAt: _change.at,
            updatedAt: _change.at,
            name: clean,
          ),
        );
    return _people[foldName(clean)] = id;
  }

  Future<String?> _payee(String? name) async {
    final clean = _text(name);
    if (clean == null) return null;
    if (_payees[foldName(clean)] case final known?) return known;
    final id = _change.newId();
    await _db
        .into(_db.payeeTable)
        .insert(
          PayeeRow(
            id: id,
            householdId: _household,
            createdAt: _change.at,
            updatedAt: _change.at,
            displayName: clean,
          ),
        );
    return _payees[foldName(clean)] = id;
  }

  String? _text(String? text) =>
      text == null || text.trim().isEmpty ? null : text.trim();
}
