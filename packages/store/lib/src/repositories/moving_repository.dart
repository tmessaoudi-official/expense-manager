import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/moving/moving_here.dart';
import 'package:store/src/moving/moving_writer.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/backup_repository.dart';
import 'package:store/src/repositories/count_repository.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/import_repository.dart';
import 'package:store/src/repositories/joining.dart';
import 'package:store/src/repositories/known_entries.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/series_repository.dart';
import 'package:store/src/repositories/setting_repository.dart';
import 'package:store/src/repositories/settling.dart';
import 'package:store/src/repositories/statement_gap.dart';
import 'package:store/src/tables/imports.dart';
import 'package:store/src/whole_json.dart';

/// An import from another app is there already: it is undone before another.
final class MovingThere implements Exception {
  const new();

  @override
  String toString() => 'MovingThere';
}

/// Once all was written, the account [name] did not hold what it must: nothing
/// was kept.
final class MovingUnbalanced implements Exception {
  const new(this.name, {required this.expected, required this.found});

  final String name;
  final Money expected;
  final Money found;

  @override
  String toString() => 'MovingUnbalanced';
}

/// The file of another app, as it was read, and what it is to become.
typedef MovingFile = ({
  String name,
  String sha256,
  FormerLedger former,
  FormerReading reading,
  MovingPlan plan,
  MovingChoices choices,
});

/// What an import from another app brought.
typedef MovingRecord = ({
  String id,
  String fileName,
  DateTime at,
  ({Day first, Day last})? period,
  int rows,
  int created,

  /// How many were here and in the file.
  int matched,
  int leftOut,
  int accounts,
  int categories,
});

/// The history of another app, moved here (`ENG-043`). It is one write, and its
/// undo another: what the import changed is found by comparing the ledger
/// before and after it.
final class MovingRepository {
  const new(this._db);

  final StoreDatabase _db;

  $ImportBatchTableTable get _batches => _db.importBatchTable;
  $ImportTouchedTableTable get _touched => _db.importTouchedTable;

  /// What no import changes, or what says what it did.
  static const _unread = {
    'setting', 'import_batch', 'import_touched', 'fx_rate', //
  };

  static final List<String> _compared = [
    for (final table in BackupRepository.carried)
      if (!_unread.contains(table)) table,
  ];

  /// The rows that are of a row of the import, and go with it.
  static const _ofEntry = {
    'transaction_split': 'transaction_id',
    'transaction_tag': 'transaction_id',
    'conversion': 'leg_out_id',
  };

  /// The import that is there. Null when there is none.
  Stream<MovingRecord?> watch() => _db.watching({_batches}, () async {
    final row = await _live();
    if (row == null) return null;
    return (
      id: row.id,
      fileName: row.fileName,
      at: row.importedAt,
      period: switch ((row.periodStart, row.periodEnd)) {
        (final first?, final last?) => (first: first, last: last),
        _ => null,
      },
      rows: row.rowCount,
      created: row.createdCount,
      matched: row.matchedCount,
      leftOut: row.leftOutCount,
      accounts: row.createdAccountCount,
      categories: row.createdCategoryCount,
    );
  });

  Future<ImportBatchRow?> _live() =>
      (_db.select(_batches)..where(
            (row) =>
                row.kind.equalsValue(ImportKind.migration) &
                row.deletedAt.isNull(),
          ))
          .getSingleOrNull();

  /// What the import would do to what is here: every entry goes out, for the
  /// other app is the truth, and what was added to one that is there too is
  /// given to its row.
  Future<MovingHere> preview(MovingFile file) => _db.transaction(() async {
    final here = await EntryRepository(_db).readWhole();
    final matches = await _matches(here, file);
    final losses = await _db.lossesOf(here);
    return MovingHere(
      stamp: await _db.movingStamp(),
      entries: [
        for (final one in here)
          (
            entry: one,
            found: matches.of.containsKey(one.id)
                ? .once
                : matches.several.contains(one.id)
                ? .several
                : .never,
            losses: {
              for (final loss in losses[one.id]!)
                // Its receipt goes to the entry of the file.
                if (loss != .receipt || !matches.of.containsKey(one.id)) loss,
            },
          ),
      ],
    );
  });

  Future<Matches> _matches(List<Entry> here, MovingFile file) => _db.matchesOf(
    here,
    file.plan,
    // One that is made is no account of any entry here.
    (formerId) => file.choices.accounts[formerId] ?? 'former:$formerId',
  );

  /// Writes the whole [file], and takes out every entry that was here. All of
  /// it or nothing: [stamp] is what the ledger was when the user agreed.
  ///
  /// Throws [MovingThere], [LedgerMoved] or [MovingUnbalanced].
  Future<String> save(
    MovingFile file,
    Change change, {
    required String stamp,
    required MovingWords words,
    void Function(int done, int all)? onProgress,
  }) async {
    final id = await _db.transaction(() async {
      if (await _live() != null) throw const MovingThere();
      if (await _db.movingStamp() != stamp) throw const LedgerMoved();
      await _checkAccounts(file);
      final before = await _rowsNow();
      final entries = EntryRepository(_db);
      final here = await entries.readWhole();
      final matches = await _matches(here, file);
      final paid = await _datesPaid(matches.of.keys.toSet(), change.today);

      final batch = change.newId();
      await _insertBatch(batch, file, matches.of.length, change);
      final writer = MovingWriter(
        _db,
        change,
        batch: batch,
        former: file.former,
        plan: file.plan,
        choices: file.choices,
        words: words,
        matched: {for (final one in here) ?matches.of[one.id]: one},
        onProgress: onProgress,
      );
      await writer.writeAccounts();
      await writer.writeCategories();
      await writer.writeEvents();
      await writer.writeRows();
      await entries.deleteAll(
        [for (final one in here) one.id!],
        change,
        evenReconciled: true,
      );
      await _forgetProofs(change);
      final becomes = {
        for (final MapEntry(:key, :value) in matches.of.entries)
          key: writer.written[value]!,
      };
      await _handOver(becomes, change);
      for (final (:series, :day, :entry) in paid) {
        // Nothing that was lent pays a bill.
        final id = becomes[entry]!;
        if (await _db.isOfLoan(id)) continue;
        await SeriesRepository(_db).link(series, day, id, change);
      }
      await writer.settleLoans();
      await writer.writeRepeats();
      await _check(file, writer.accounts, change.today);
      await writer.closeAccounts();
      await (_db.update(_batches)..where((row) => row.id.equals(batch))).write(
        ImportBatchTableCompanion(
          createdAccountCount: Value(writer.createdAccounts),
          createdCategoryCount: Value(writer.createdCategories),
        ),
      );
      await _keep(batch, before, writer.accounts, matches.of, change);
      await _startHabits(batch, file.choices.habitsSince, change);
      return batch;
    });
    _tellAll();
    return id;
  }

  /// Everything may have changed, in ways that no table was named for.
  void _tellAll() => _db.notifyUpdates({
    for (final table in _db.allTables) TableUpdate.onTable(table),
  });

  /// An account of the file is never one of another currency, nor one that is
  /// no more.
  Future<void> _checkAccounts(MovingFile file) async {
    final here = {
      for (final one in await AccountRepository(_db).all()) one.id!: one,
    };
    for (final MapEntry(:key, :value) in file.choices.accounts.entries) {
      final currency = file.plan.balances[key]?.currency;
      if (currency == null) continue;
      if (here[value]?.currency.code != currency.code) {
        throw const LedgerMoved();
      }
    }
  }

  /// The dates of a series that one of [entries] paid, whether the user said
  /// it or the app saw it.
  Future<List<({String series, Day day, String entry})>> _datesPaid(
    Set<String> entries,
    Day today,
  ) async => [
    for (final one in await SeriesRepository(_db).all(today))
      for (final date in one.dates)
        if (date.paidBy?.id case final id? when entries.contains(id))
          (series: one.id, day: date.day, entry: id),
  ];

  Future<void> _insertBatch(
    String id,
    MovingFile file,
    int matched,
    Change change,
  ) async {
    final days = [
      for (final one in file.plan.payments) one.payment.day,
      for (final one in file.plan.moves) one.day,
    ]..sort();
    await _db
        .into(_batches)
        .insert(
          ImportBatchRow(
            id: id,
            householdId: await _db.household(),
            createdAt: change.at,
            updatedAt: change.at,
            kind: ImportKind.migration,
            fileName: file.name,
            fileSha256: file.sha256,
            importedAt: change.at,
            periodStart: days.firstOrNull,
            periodEnd: days.lastOrNull,
            rowCount: file.former.rows.length,
            createdCount:
                file.plan.payments.length +
                file.plan.moves.length +
                file.plan.corrections.length,
            duplicateCount: 0,
            matchedCount: matched,
            leftOutCount: file.reading.leftOut.length,
            createdAccountCount: 0,
            createdCategoryCount: 0,
          ),
        );
  }

  /// What counted or confirmed the entries that are gone says nothing any more.
  Future<void> _forgetProofs(Change change) async {
    for (final table in const ['loan_change', 'cash_count', 'kept_amount']) {
      await _db.customStatement(
        'UPDATE "$table" SET deleted_at = ?1, updated_at = ?1 '
        'WHERE deleted_at IS NULL',
        [change.at.millisecondsSinceEpoch],
      );
    }
    await (_db.update(
      _db.accountTable,
    )..where((row) => row.lastReconciledOn.isNotNull())).write(
      AccountTableCompanion(
        lastReconciledOn: const Value(null),
        lastReconciledBalanceMinor: const Value(null),
        updatedAt: Value(change.at),
      ),
    );
  }

  /// What hangs on an entry that was here hangs on the one that is it now.
  Future<void> _handOver(Map<String, String> becomes, Change change) async {
    for (final MapEntry(key: was, value: now) in becomes.entries) {
      for (final table in const ['receipt', 'attachment', 'series_refusal']) {
        await _db.customStatement(
          'UPDATE "$table" SET transaction_id = ?1, updated_at = ?2 '
          'WHERE transaction_id = ?3 AND deleted_at IS NULL',
          [now, change.at.millisecondsSinceEpoch, was],
        );
      }
    }
  }

  /// The balance of each account is the one of the other app, and no account
  /// that the file does not know holds more than what it started with.
  Future<void> _check(
    MovingFile file,
    Map<String, String> accounts,
    Day today,
  ) async {
    final expected = {
      for (final MapEntry(:key, :value) in accounts.entries)
        value: file.plan.balances[key]!,
    };
    for (final one in await AccountRepository(_db).balancesOn(today)) {
      final account = one.account;
      final wanted =
          expected[account.id] ??
          (account.openingDay <= today
              ? account.opening
              : Money.zero(account.currency));
      if (one.balance != wanted) {
        throw MovingUnbalanced(
          account.name,
          expected: wanted,
          found: one.balance,
        );
      }
    }
  }

  Future<void> _startHabits(String batch, Day? since, Change change) async {
    if (since == null) return;
    final settings = SettingRepository(_db);
    const key = SettingKey.importedSince;
    final was = await settings.read(key);
    await settings.write(key, '$since', now: change.at);
    await _insertTouched(
      [
        (
          table: 'setting',
          id: key.key,
          former: {
            'value': [was, '$since'],
          },
        ),
      ],
      batch,
      change,
    );
  }

  /// Every row that an import may change, by its table and its identifier,
  /// without those of the import [batch].
  Future<Map<String, Map<String, Map<String, Object?>>>> _rowsNow([
    String? batch,
  ]) async {
    final all = <String, Map<String, Map<String, Object?>>>{};
    for (final table in _compared) {
      final where = switch (table) {
        _ when batch == null => '',
        'transaction' => 'WHERE import_batch_id IS NOT ?1',
        _ when _ofEntry.containsKey(table) =>
          'WHERE ${_ofEntry[table]} NOT IN (SELECT id FROM "transaction" '
              'WHERE import_batch_id = ?1)',
        _ => '',
      };
      final rows = await _db
          .customSelect(
            'SELECT * FROM "$table" $where',
            variables: [if (where.isNotEmpty) Variable(batch)],
          )
          .get();
      all[table] = {for (final row in rows) row.read<String>('id'): row.data};
    }
    return all;
  }

  /// Remembers each row that is not what it was [before], what each of the
  /// [accounts] of the file became, and which of its rows each entry of
  /// [matched] is.
  Future<void> _keep(
    String batch,
    Map<String, Map<String, Map<String, Object?>>> before,
    Map<String, String> accounts,
    Map<String, String> matched,
    Change change,
  ) async {
    final after = await _rowsNow(batch);
    final there = accounts.values.toSet();
    await _insertTouched(
      [
        for (final MapEntry(key: table, value: rows) in after.entries)
          for (final MapEntry(key: id, value: row) in rows.entries)
            if (before[table]![id] case final was?) ...[
              for (final former in [_changed(was, row)])
                if (former.isNotEmpty ||
                    table == 'account' && there.contains(id))
                  (table: table, id: id, former: former),
            ] else
              (table: table, id: id, former: null),
      ],
      batch,
      change,
      refs: {
        'account': accounts.map((ref, id) => MapEntry(id, ref)),
        'transaction': matched,
      },
    );
  }

  static Map<String, List<Object?>> _changed(
    Map<String, Object?> was,
    Map<String, Object?> becomes,
  ) => {
    for (final MapEntry(key: column, :value) in becomes.entries)
      if (column != 'updated_at' && was[column] != value)
        column: [was[column], value],
  };

  Future<void> _insertTouched(
    List<({String table, String id, Map<String, List<Object?>>? former})> rows,
    String batch,
    Change change, {
    Map<String, Map<String, String>> refs = const {},
  }) async {
    final household = await _db.household();
    await _db.batch((all) {
      all.insertAll(_touched, [
        for (final (:table, :id, :former) in rows)
          ImportTouchedRow(
            id: change.newId(),
            householdId: household,
            createdAt: change.at,
            updatedAt: change.at,
            batchId: batch,
            touchedTable: table,
            rowId: id,
            formerRef: refs[table]?[id],
            former: former == null ? null : jsonEncode(former),
          ),
      ]);
    });
  }

  /// The entries that the import [id] took out and that are still out, the
  /// newest first. Not those that the file holds too, or that a statement
  /// brought again since: they are there already.
  Future<List<Entry>> takenOut(String id) => _db.transaction(() async {
    final again = await _cameAgain(id);
    final rows = await _db
        .customSelect(
          'SELECT t.id FROM import_touched h '
          'JOIN "transaction" t ON t.id = h.row_id '
          "WHERE h.batch_id = ?1 AND h.touched_table = 'transaction' "
          'AND h.deleted_at IS NULL AND h.former_ref IS NULL '
          r"AND json_extract(h.former, '$.deleted_at[0]') IS NULL "
          r"AND t.deleted_at = json_extract(h.former, '$.deleted_at[1]') "
          'AND t.id NOT IN (SELECT value FROM json_each(?2)) '
          'AND (t.transfer_peer_id IS NULL OR t.amount_minor < 0) '
          'AND t.fee_of_id IS NULL AND t.rest_of_id IS NULL '
          'ORDER BY t.date DESC, t.created_at DESC, t.id DESC',
          variables: [
            Variable(id),
            Variable(jsonEncode([...again])),
          ],
        )
        .get();
    return await EntryRepository(_db)
        .readGone([for (final row in rows) row.read<String>('id')]);
  });

  /// The entries that the import [batch] took out, are still out, and that a
  /// line of a statement wrote again since: the same line, or one that the
  /// guard of `ENG-006` would have found them for. With each goes what is one
  /// with it. One line is one entry.
  Future<Set<String>> _cameAgain(String batch) async {
    final out = await _db.knownWhere(
      't.id IN (SELECT h.row_id FROM import_touched h WHERE h.batch_id = ?1 '
      "AND h.touched_table = 'transaction' AND h.deleted_at IS NULL "
      r"AND json_extract(h.former, '$.deleted_at[0]') IS NULL "
      r"AND t.deleted_at = json_extract(h.former, '$.deleted_at[1]') "
      // The file holds the others: their line completes the row of it.
      'AND (t.import_hash IS NOT NULL OR h.former_ref IS NULL))',
      variables: [Variable(batch)],
      asThere: true,
    );
    if (out.isEmpty) return const {};
    final since = [
      for (final row
          in await _db
              .customSelect(
                'SELECT t.* FROM "transaction" t WHERE t.deleted_at IS NULL '
                'AND t.import_hash IS NOT NULL AND (t.import_hash IN '
                '(SELECT value FROM json_each(?1)) OR t.import_batch_id IN '
                "(SELECT b.id FROM import_batch b WHERE b.kind = 'statement')) "
                // One of before the import is no line that came since.
                'AND NOT EXISTS (SELECT 1 FROM import_touched h '
                "WHERE h.row_id = t.id AND h.touched_table = 'transaction' "
                'AND h.deleted_at IS NULL) ORDER BY t.date, t.id',
                variables: [
                  Variable(
                    jsonEncode([for (final one in out) ?one.importHash]),
                  ),
                ],
              )
              .get())
        _db.transactionTable.map(row.data),
    ];
    final free = {for (final one in out) one.id: one};
    final lines = <TransactionRow>[];
    for (final row in since) {
      final same = free.values
          .where((one) => one.importHash == row.importHash)
          .firstOrNull;
      if (same == null) {
        lines.add(row);
      } else {
        free.remove(same.id);
      }
    }
    for (final id in {for (final row in lines) row.accountId}) {
      final asked = <List<KnownEntry>>[];
      for (final verdict in _judged(
        id,
        [
          for (final row in lines)
            if (row.accountId == id) row,
        ],
        [
          for (final one in free.values)
            if (one.accountId == id) one,
        ],
      )) {
        switch (verdict) {
          case MergeLine(:final entry) || KnownLine(:final entry):
            free.remove(entry.id);
          case AskLine(:final entries):
            asked.add(entries);
          case NewLine():
        }
      }
      // The line with the fewest to choose from goes first.
      asked.sort((a, b) => a.length.compareTo(b.length));
      for (final entries in asked) {
        final one = entries
            .where((one) => free.containsKey(one.id))
            .firstOrNull;
        if (one != null) free.remove(one.id);
      }
    }
    final found = [
      for (final one in out)
        if (!free.containsKey(one.id)) one.id,
    ];
    return {
      for (final row in await (_db.select(
        _db.transactionTable,
      )..where((row) => row.id.isIn(found))).get()) ...[
        row.id,
        ?row.transferPeerId,
        ?row.restOfId,
        ?row.feeOfId,
      ],
    };
  }

  /// What the guard says of the lines that became [rows] of the account [id],
  /// against [known].
  static List<LineVerdict> _judged(
    String id,
    List<TransactionRow> rows,
    List<KnownEntry> known,
  ) {
    final payees = {
      for (final row in rows) row.descriptionRaw ?? '': row.payeeId,
    };
    return guardLines(
      [
        for (final (at, row) in rows.indexed)
          StatementLine(
            line: at + 1,
            day: row.bookedOn ?? row.date,
            amount: Money(row.amountMinor, Currency.of(row.currency)),
            label: row.descriptionRaw ?? '',
            original: row.originalCurrency == null
                ? null
                : Money(
                    row.originalAmountMinor!,
                    Currency.of(row.originalCurrency!),
                  ),
            reference: row.externalRef,
          ),
      ],
      accountId: id,
      known: known,
      payeeOf: (label) => payees[label],
    );
  }

  /// Puts the entry [entryId] that the import took out back among the others.
  /// An account of the file starts from nothing on its first day there: one
  /// that is older makes it start earlier.
  Future<void> bringBack(String entryId, Change change) =>
      _db.transaction(() async {
        final batch = (await _live())?.id;
        final entries = EntryRepository(_db);
        await entries.bringBack(entryId, change);
        final entry = await entries.read(entryId);
        if (entry == null || batch == null) return;
        final on = switch (entry) {
          Payment(:final accountId, :final cover) => [
            accountId,
            ?cover?.accountId,
          ],
          Transfer(:final fromId, :final toId) => [fromId, toId],
        };
        for (final id in on) {
          final touched = (await _touchedBy(batch, 'account', id)).firstOrNull;
          // Made by the import: nothing here was ever on it.
          if (touched?.former == null) continue;
          final former = readWholeJson(touched!.former!);
          final opening = former['opening_date'];
          final account = (await AccountRepository(_db).read(id))!;
          if (account.openingDay <= entry.day || !account.opening.isZero) {
            continue;
          }
          await (_db.update(
            _db.accountTable,
          )..where((row) => row.id.equals(id))).write(
            AccountTableCompanion(
              openingDate: Value(entry.day),
              updatedAt: Value(change.at),
            ),
          );
          final was = switch (opening) {
            [final was, _] => was,
            _ => '${account.openingDay}',
          };
          await (_db.update(
            _touched,
          )..where((row) => row.id.equals(touched.id))).write(
            ImportTouchedTableCompanion(
              former: Value(
                jsonEncode({
                  ...former,
                  'opening_date': [was, '${entry.day}'],
                }),
              ),
              updatedAt: Value(change.at),
            ),
          );
        }
      });

  Future<List<ImportTouchedRow>> _touchedBy(
    String batch, [
    String? table,
    String? id,
  ]) =>
      (_db.select(_touched)..where(
            (row) => Expression.and([
              row.batchId.equals(batch),
              row.deletedAt.isNull(),
              if (table != null) row.touchedTable.equals(table),
              if (id != null) row.rowId.equals(id),
            ]),
          ))
          .get();

  /// Takes the import [id] back: its entries go, with what the user changed in
  /// them since, and what it had taken out or changed is there again. What the
  /// user changed since in anything else is kept.
  ///
  /// True when something was confirmed, counted or settled since, and no longer
  /// is. Throws [MovingHeld].
  Future<bool> undo(String id, Change change) async {
    final hasLost = await _db.transaction(() async {
      if ((await _live())?.id != id) return false;
      await _checkFree(id);
      await _separate(id, change);
      final touched = await _touchedBy(id);
      await EntryRepository(_db)
          .deleteAll(await _entriesOf(id), change, evenReconciled: true);
      final restored = <String>[];
      var hasLost = false;
      for (final one in touched) {
        if (one.former case final former? when one.touchedTable != 'setting') {
          final isLost = await _putBack(one, readWholeJson(former), change);
          hasLost = hasLost || isLost;
          if (one.touchedTable == 'transaction') restored.add(one.rowId);
        }
      }
      hasLost = await _forgetLater(id, touched, change) || hasLost;
      await _removeCreated(touched, change);
      await _putBackSettings(touched, change);
      await Settling(_db, change).entries(restored);
      await (_db.update(
        _touched,
      )..where((row) => row.batchId.equals(id))).write(
        ImportTouchedTableCompanion(
          deletedAt: Value(change.at),
          updatedAt: Value(change.at),
        ),
      );
      await (_db.update(_batches)..where((row) => row.id.equals(id))).write(
        ImportBatchTableCompanion(
          deletedAt: Value(change.at),
          updatedAt: Value(change.at),
        ),
      );
      return hasLost;
    });
    _tellAll();
    return hasLost;
  }

  Future<List<String>> _entriesOf(String batch) async => [
    for (final row
        in await _db
            .customSelect(
              'SELECT id FROM "transaction" WHERE import_batch_id = ?1 '
              'AND deleted_at IS NULL',
              variables: [Variable(batch)],
            )
            .get())
      row.read<String>('id'),
  ];

  Future<void> _checkFree(String batch) async {
    final row = await _db
        .customSelect(
          'SELECT 1 FROM import_merge m JOIN "transaction" t '
          'ON t.id = m.transaction_id WHERE t.import_batch_id = ?1 '
          'AND m.batch_id IS NOT NULL AND m.deleted_at IS NULL LIMIT 1',
          variables: [Variable(batch)],
        )
        .getSingleOrNull();
    // A line that came again would be there twice.
    if (row != null || (await _cameAgain(batch)).isNotEmpty) {
      throw const MovingHeld();
    }
  }

  /// A row of the import that the user made one transfer with a row of their
  /// own leaves it, or theirs would go too.
  Future<void> _separate(String batch, Change change) async {
    final rows = await _db
        .customSelect(
          'SELECT t.id, t.transfer_peer_id AS peer FROM "transaction" t '
          'JOIN "transaction" o ON o.id = t.transfer_peer_id '
          'WHERE t.import_batch_id = ?1 AND t.deleted_at IS NULL '
          'AND o.import_batch_id IS NOT ?1',
          variables: [Variable(batch)],
        )
        .get();
    await _db.partRows(
      {
        for (final row in rows) ...[
          row.read<String>('id'),
          row.read<String>('peer'),
        ],
      },
      change,
      isUndo: true,
    );
  }

  /// What an account started with is given back whole, or not at all.
  static const _opening = {
    'opening_balance_minor', 'opening_date', 'is_opening_known', //
    'opening_expires_on',
  };
  static const _proof = {'last_reconciled_on', 'last_reconciled_balance_minor'};

  /// Gives back each column that still holds what the import wrote. True when
  /// a balance was confirmed since, and is not any more.
  Future<bool> _putBack(
    ImportTouchedRow one,
    Map<String, Object?> former,
    Change change,
  ) async {
    final table = one.touchedTable;
    final now =
        (await _db
                .customSelect(
                  'SELECT * FROM "$table" WHERE id = ?1',
                  variables: [Variable(one.rowId)],
                )
                .getSingle())
            .data;
    bool isLeft(String column) =>
        now[column] == (former[column]! as List<Object?>)[1];
    bool isWhole(Set<String> group) =>
        former.keys.where(group.contains).every(isLeft);
    final isProven = former.keys.any(_proof.contains) && !isWhole(_proof);
    final values = {
      for (final MapEntry(:key, :value) in former.entries)
        if (_opening.contains(key)
            ? isWhole(_opening)
            : _proof.contains(key)
            ? isWhole(_proof)
            : isLeft(key))
          key: (value! as List<Object?>)[0],
    };
    if (values.isEmpty) return isProven;
    await _write(table, one.rowId, values, change);
    return isProven;
  }

  Future<void> _write(
    String table,
    String id,
    Map<String, Object?> values,
    Change change,
  ) => _db.customStatement(
    'UPDATE "$table" SET ${values.keys.map((name) => '"$name" = ?').join(', ')}'
    ', updated_at = ? WHERE id = ?',
    [...values.values, change.at.millisecondsSinceEpoch, id],
  );

  /// A balance confirmed or counted after the import, or a loan that was
  /// settled, rested on entries that are gone. True when there was one.
  Future<bool> _forgetLater(
    String batch,
    List<ImportTouchedRow> touched,
    Change change,
  ) async {
    final had = {
      for (final one in touched)
        if (one.touchedTable == 'account')
          one.rowId: one.former == null ? null : readWholeJson(one.former!),
    };
    final moved = {
      for (final row
          in await _db
              .customSelect(
                'SELECT t.account_id AS id FROM import_touched h '
                'JOIN "transaction" t ON t.id = h.row_id WHERE h.batch_id = ?1 '
                "AND h.touched_table = 'transaction' "
                // Those that went stood where the user had put them since.
                'UNION SELECT account_id FROM "transaction" '
                'WHERE deleted_at = ?2',
                variables: [
                  Variable(batch),
                  Variable(change.at.millisecondsSinceEpoch),
                ],
              )
              .get())
        row.read<String>('id'),
    };
    var isAny = false;
    for (final row in await (_db.select(
      _db.accountTable,
    )..where((row) => row.lastReconciledOn.isNotNull())).get()) {
      final former = had[row.id];
      if (former != null &&
          former['last_reconciled_on'] is List &&
          (former['last_reconciled_on']! as List).first ==
              '${row.lastReconciledOn}' &&
          (former['last_reconciled_balance_minor'] as List?)?.first ==
              row.lastReconciledBalanceMinor) {
        continue;
      }
      // An account that the import never changed keeps its own.
      if (!had.containsKey(row.id) && !moved.contains(row.id)) continue;
      isAny = true;
      await (_db.update(
        _db.accountTable,
      )..where((one) => one.id.equals(row.id))).write(
        AccountTableCompanion(
          lastReconciledOn: const Value(null),
          lastReconciledBalanceMinor: const Value(null),
          updatedAt: Value(change.at),
        ),
      );
    }
    final counts = await CountRepository(_db).forget(
      {...had.keys, ...moved},
      change,
      without: _idsOf(touched, 'cash_count'),
    );
    final gaps = await StatementGaps(_db).forget(
      {...had.keys, ...moved},
      change,
      since: (await _live())!.createdAt,
    );
    // Where the import wrote nothing, what was said of a last day since was
    // said of what the user typed.
    final written = {
      for (final row
          in await _db
              .customSelect(
                'SELECT DISTINCT account_id AS id FROM "transaction" '
                'WHERE import_batch_id = ?1',
                variables: [Variable(batch)],
              )
              .get())
        row.read<String>('id'),
    };
    // What was kept past its last day was of those amounts.
    final kept = await _db.customUpdate(
      'UPDATE kept_amount SET deleted_at = ?1, updated_at = ?1 '
      'WHERE deleted_at IS NULL '
      'AND account_id IN (SELECT value FROM json_each(?2)) '
      'AND id NOT IN (SELECT value FROM json_each(?3))',
      variables: [
        Variable(change.at.millisecondsSinceEpoch),
        Variable(jsonEncode([...written])),
        Variable(jsonEncode([..._idsOf(touched, 'kept_amount')])),
      ],
      updates: {_db.keptAmountTable},
    );
    final gone = await _forgetGone(written, touched, change);
    final settled = await _forgetSettled(batch, touched, change);
    return isAny || counts || gaps || kept > 0 || gone || settled;
  }

  /// What the user said was gone at its last day, on the accounts [of], was of
  /// those amounts too: they are asked about again where some is left. The
  /// expense that this wrote goes, if nobody touched it since. What a bank or
  /// the user wrote, and was said to have taken it off, happened: it only says
  /// so no more.
  Future<bool> _forgetGone(
    Set<String> of,
    List<ImportTouchedRow> touched,
    Change change,
  ) async {
    final rows = await _db
        .customSelect(
          'SELECT id, source = ?3 AND import_batch_id IS NULL '
          'AND created_at = updated_at AS is_ours '
          'FROM "transaction" WHERE deleted_at IS NULL '
          'AND expires_on IS NOT NULL AND amount_minor < 0 '
          'AND transfer_peer_id IS NULL '
          'AND account_id IN (SELECT value FROM json_each(?1)) '
          'AND id NOT IN (SELECT value FROM json_each(?2))',
          variables: [
            Variable(jsonEncode([...of])),
            Variable(jsonEncode([..._idsOf(touched, 'transaction')])),
            Variable(EntrySource.manual.name),
          ],
        )
        .get();
    final ours = <String>[];
    final others = <String>[];
    for (final row in rows) {
      (row.read<bool>('is_ours') ? ours : others).add(row.read<String>('id'));
    }
    await EntryRepository(_db).deleteAll(ours, change);
    await (_db.update(
      _db.transactionTable,
    )..where((row) => row.id.isIn(others))).write(
      TransactionTableCompanion(
        expiresOn: const Value(null),
        updatedAt: Value(change.at),
      ),
    );
    return rows.isNotEmpty;
  }

  static Set<String> _idsOf(List<ImportTouchedRow> touched, String table) => {
    for (final one in touched)
      if (one.touchedTable == table) one.rowId,
  };

  /// A person was told to owe nothing any more: that was said of loans that are
  /// gone, and would be a debt the other way.
  Future<bool> _forgetSettled(
    String batch,
    List<ImportTouchedRow> touched,
    Change change,
  ) async {
    final count = await _db.customUpdate(
      'UPDATE loan_change SET deleted_at = ?2, updated_at = ?2 '
      "WHERE reason = 'settled' AND deleted_at IS NULL "
      'AND id NOT IN (SELECT value FROM json_each(?3)) '
      'AND (person_id IN (SELECT s.person_id FROM transaction_split s '
      'JOIN "transaction" t ON t.id = s.transaction_id '
      'WHERE t.import_batch_id = ?1 AND ${isLoan('t')}) '
      'OR person_id IN (SELECT c.person_id FROM loan_change c '
      'WHERE c.id IN (SELECT value FROM json_each(?3))))',
      variables: [
        Variable(batch),
        Variable(change.at.millisecondsSinceEpoch),
        Variable(jsonEncode([..._idsOf(touched, 'loan_change')])),
      ],
      updates: {_db.loanChangeTable},
    );
    return count > 0;
  }

  /// The tables of what an import creates beside its entries, each before what
  /// it may point to.
  static const _created = [
    'occurrence', 'series_refusal', 'loan_change', 'series_terms', //
    'series', 'event', 'tag', 'payee', 'person', 'category', 'account',
  ];

  /// What goes whatever still points to it: it is nothing without the import.
  static const _bound = {
    'occurrence', 'series_refusal', 'loan_change', 'series_terms', 'series', //
  };

  /// The rows whose life is that of another.
  static const _partOf = {
    'transaction_split': ('transaction_id', 'transaction'),
    'transaction_tag': ('transaction_id', 'transaction'),
    'series_terms': ('series_id', 'series'),
    'occurrence': ('series_id', 'series'),
    'series_refusal': ('series_id', 'series'),
    'budget_line': ('budget_id', 'budget'),
    'budget_cycle': ('budget_id', 'budget'),
    'receipt_line': ('receipt_id', 'receipt'),
    'payee_alias': ('payee_id', 'payee'),
  };

  /// What the import created goes, unless the user used it since.
  Future<void> _removeCreated(
    List<ImportTouchedRow> touched,
    Change change,
  ) async {
    final links = await _links();
    for (final table in _created) {
      for (final one in touched) {
        if (one.touchedTable != table || one.former != null) continue;
        final isFree =
            _bound.contains(table) || !await _isUsed(links[table]!, one.rowId);
        if (!isFree) continue;
        await _write(table, one.rowId, {
          'deleted_at': change.at.millisecondsSinceEpoch,
        }, change);
      }
    }
  }

  /// Which columns of which tables point to each table.
  Future<Map<String, List<({String table, String column})>>> _links() async {
    final links = {for (final table in _created) table: <_Link>[]};
    for (final table in _compared) {
      final rows = await _db
          .customSelect('PRAGMA foreign_key_list("$table")')
          .get();
      for (final row in rows) {
        links[row.read<String>('table')]?.add((
          table: table,
          column: row.read<String>('from'),
        ));
      }
    }
    return links;
  }

  Future<bool> _isUsed(List<_Link> links, String id) async {
    for (final (:table, :column) in links) {
      final of = _partOf[table];
      final row = await _db
          .customSelect(
            'SELECT 1 FROM "$table" r WHERE r."$column" = ?1 '
            'AND r.deleted_at IS NULL '
            '${of == null ? '' : 'AND EXISTS (SELECT 1 FROM "${of.$2}" o '
                      'WHERE o.id = r.${of.$1} AND o.deleted_at IS NULL)'} '
            'LIMIT 1',
            variables: [Variable(id)],
          )
          .getSingleOrNull();
      if (row != null) return true;
    }
    return false;
  }

  Future<void> _putBackSettings(
    List<ImportTouchedRow> touched,
    Change change,
  ) async {
    final settings = SettingRepository(_db);
    for (final one in touched) {
      if (one.touchedTable != 'setting') continue;
      final key = SettingKey.of(one.rowId);
      if (key == null) continue;
      final [was, wrote] =
          readWholeJson(one.former!)['value']! as List<Object?>;
      if (await settings.read(key) != wrote) continue;
      await settings.writeAll({key: was as String?}, now: change.at);
    }
  }
}

typedef _Link = ({String table, String column});
