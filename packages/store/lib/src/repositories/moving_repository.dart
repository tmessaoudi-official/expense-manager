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
import 'package:store/src/repositories/loan_repository.dart';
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

  /// When it was first read: what is written here since is none of it.
  DateTime readAt,
  FormerLedger former,
  FormerReading reading,
  MovingPlan plan,
  MovingChoices choices,
});

extension on MovingFile {
  /// Whether what was said here of a day, written at a moment, is later than
  /// the file (`ENG-043` rule 22).
  bool Function(Day day, DateTime at) laterThan(Day today) {
    final last = reading.lastDay ?? today;
    return (day, at) => day > last || day == last && at.isAfter(readAt);
  }
}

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

  /// Whether the accounts only started from what they held, with no entry.
  bool isClean,
});

/// What the undo of an import could not give back, or had to leave.
final class MovingUndone {
  const new({
    this.hasLost = false,
    this.accounts = const [],
    this.people = const [],
  });

  /// Something was confirmed, counted or settled since, and no longer is.
  final bool hasLost;

  /// The accounts that the import made and that stay: they were used since.
  final List<String> accounts;

  /// The people of whom what was owed before stays: something was lent or came
  /// back since.
  final List<String> people;
}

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
      // A history has an end, whatever it brought.
      isClean: row.periodEnd == null,
    );
  });

  /// The account here that each one of the other app became, by its identifier
  /// there, while it is here: an import that was undone may have left some, and
  /// the user may have changed their names.
  Future<Map<String, String>> knownAccounts() async => {
    for (final row
        in await _db
            .customSelect(
              'SELECT h.former_ref AS ref, h.row_id AS id '
              'FROM import_touched h JOIN account a ON a.id = h.row_id '
              "WHERE h.touched_table = 'account' "
              'AND h.former_ref IS NOT NULL AND a.deleted_at IS NULL '
              'ORDER BY h.created_at, h.id',
            )
            .get())
      row.read<String>('ref'): row.read<String>('id'),
  };

  /// The name here of each person that an import before this one wrote, by
  /// what in the file says that it is them (see [Mover.whoOf]): the user may
  /// have given them another since, or made two of them one. The last import
  /// says it: who was corrected there does not come back once the other went.
  Future<Map<String, String>> knownPeople() async {
    final names = {
      for (final row
          in await _db
              .customSelect(
                'SELECT h.former_ref AS ref, '
                'CASE WHEN p.deleted_at IS NULL THEN p.name END AS name '
                'FROM import_touched h LEFT JOIN person p ON p.id = h.row_id '
                "WHERE h.touched_table = 'person' "
                'AND h.former_ref IS NOT NULL ORDER BY h.created_at, h.id',
              )
              .get())
        row.read<String>('ref'): row.readNullable<String>('name'),
    };
    return {for (final MapEntry(:key, :value) in names.entries) key: ?value};
  }

  Future<ImportBatchRow?> _live() =>
      (_db.select(_batches)..where(
            (row) =>
                row.kind.equalsValue(ImportKind.migration) &
                row.deletedAt.isNull(),
          ))
          .getSingleOrNull();

  /// What the import would do to what is here. In a history every entry goes
  /// out but the later ones, for the other app is the truth, and what was added
  /// to one that is there too is given to its row. A clean start takes none.
  /// [somebody] is whoever was lent to without a name.
  Future<MovingHere> preview(
    MovingFile file, {
    required Day today,
    required String somebody,
  }) => _db.transaction(() async {
    final here = await EntryRepository(_db).readWhole();
    final found = await _found(here, file);
    final later = await _rowsOf(found.later);
    final losses = await _db.lossesOf(here);
    final repaid = await _db.repaidBy(found.later, found.of.keys);
    bool isGiven(MovingLoss loss, String id) =>
        // Its receipt goes to the entry of the file, and so does what is paid
        // back.
        loss == .receipt && found.of.containsKey(id) ||
        loss == .repayment && repaid.contains(id);
    final (:owed, :unsaid) = await _loansAfter(
      file,
      found.later,
      today: today,
      somebody: somebody,
    );
    return MovingHere(
      others: await _othersAfter(file, later, today),
      owed: owed,
      unsaid: unsaid,
      stamp: await _db.movingStamp(),
      later: _laterOf(later, file, today),
      waiting: {
        for (final row in later)
          if (row.fxStatus == FxStatus.unconverted) row.accountId,
      },
      staying: [
        for (final one in here)
          if (found.later.contains(one.id)) one,
      ],
      entries: [
        if (!file.plan.isClean)
          for (final one in here)
            if (!found.later.contains(one.id))
              (
                entry: one,
                found: found.of.containsKey(one.id)
                    ? .once
                    : found.removed.containsKey(one.id)
                    ? .removed
                    : found.several.contains(one.id)
                    ? .several
                    : .never,
                losses: {
                  for (final loss in losses[one.id]!)
                    if (!isGiven(loss, one.id!)) loss,
                },
              ),
      ],
    );
  });

  /// What each account that the file does not know will hold.
  Future<Map<String, Money>> _othersAfter(
    MovingFile file,
    List<TransactionRow> later,
    Day today,
  ) async {
    final plan = file.plan;
    final there = {for (final id in plan.held.keys) ?file.choices.accounts[id]};
    return {
      for (final one in await AccountRepository(_db).balancesOn(today))
        if (!there.contains(one.account.id))
          one.account.id!: plan.isClean
              ? one.balance
              : _leftOn(one.account, later, today),
    };
  }

  /// Who owes what once the [file] is written, and what was said here of before
  /// the app that goes with it.
  Future<({List<PersonOwes> owed, List<PersonOwes> unsaid})> _loansAfter(
    MovingFile file,
    Set<String> later, {
    required Day today,
    required String somebody,
  }) async {
    final plan = file.plan;
    final said = {
      for (final MapEntry(:key, :value) in plan.owed.entries)
        for (final sum in value.values)
          (formerKey(key.isEmpty ? somebody : key), sum.currency.code): (
            name: key.isEmpty ? somebody : key,
            sum: sum,
          ),
    };
    final there = {
      for (final one in plan.payments)
        if (one.target is ToLoans)
          (
            formerKey(one.person ?? somebody),
            (one.payment.original ?? one.payment.amount).currency.code,
          ),
      for (final MapEntry(:key, :value) in plan.owedBefore.entries)
        for (final code in value.keys)
          (formerKey(key.isEmpty ? somebody : key), code),
    };
    final isLater = file.laterThan(today);
    final owed = <PersonOwes>[];
    final unsaid = <PersonOwes>[];
    for (final one in await LoanRepository(_db).all(today)) {
      final key = (formerKey(one.name), one.currency.code);
      final inFile = said.remove(key)?.sum;
      if (plan.isClean) {
        owed.add((name: one.name, sum: inFile ?? one.trail.now));
        continue;
      }
      var sum = inFile ?? Money.zero(one.currency);
      for (final LoanLine(:move) in one.trail.lines) {
        final isKept = switch (move.from) {
          .entry => later.contains(move.id),
          .start =>
            isLater(move.day, DateTime.fromMillisecondsSinceEpoch(move.at)) &&
                !there.contains(key),
          .settled =>
            isLater(move.day, DateTime.fromMillisecondsSinceEpoch(move.at)) &&
                !file.choices.stillOwed.contains(key.$1) &&
                !(one.name == somebody && file.choices.stillOwed.contains('')),
        };
        if (!isKept) {
          if (move.from == .start) {
            unsaid.add((name: one.name, sum: move.amount));
          }
        } else if (move.from == .settled) {
          sum = Money.zero(one.currency);
        } else if (move.day <= today) {
          sum += move.amount;
        }
      }
      owed.add((name: one.name, sum: sum));
    }
    return (
      owed: [
        for (final one in [...said.values, ...owed])
          if (!one.sum.isZero) one,
      ],
      unsaid: unsaid,
    );
  }

  Future<HereInFile> _found(List<Entry> here, MovingFile file) => _db.matchesOf(
    here,
    file.plan,
    // One that is made is no account of any entry here.
    (formerId) {
      final root = file.plan.accounts[formerId] ?? formerId;
      return file.choices.accounts[root] ?? 'former:$root';
    },
    lastDay: file.reading.lastDay,
    readAt: file.readAt,
  );

  /// Every row of the entries [ids]: of a transfer, a fee, another account.
  Future<List<TransactionRow>> _rowsOf(Set<String> ids) async {
    if (ids.isEmpty) return const [];
    return await _db
        .customSelect(
          'SELECT t.* FROM "transaction" t WHERE t.deleted_at IS NULL AND '
          '(t.id IN (SELECT value FROM json_each(?1)) '
          'OR t.transfer_peer_id IN (SELECT value FROM json_each(?1)) '
          'OR t.fee_of_id IN (SELECT value FROM json_each(?1)) '
          'OR t.rest_of_id IN (SELECT value FROM json_each(?1)))',
          variables: [
            Variable(jsonEncode([...ids])),
          ],
        )
        .asyncMap(_db.transactionTable.mapFromRow)
        .get();
  }

  /// What [rows] moved up to [today], by account. One that waits for its rate
  /// moved nothing yet.
  static Map<String, Money> _sumsOf(Iterable<TransactionRow> rows, Day today) {
    final sums = <String, Money>{};
    for (final row in rows) {
      if (row.date > today || row.fxStatus == .unconverted) continue;
      final amount = Money(row.amountMinor, Currency.of(row.currency));
      sums[row.accountId] = switch (sums[row.accountId]) {
        final sum? => sum + amount,
        null => amount,
      };
    }
    return sums;
  }

  /// The same, by the account of the file.
  static Map<String, Money> _laterOf(
    List<TransactionRow> later,
    MovingFile file,
    Day today,
  ) {
    final sums = _sumsOf(later, today);
    return {
      for (final MapEntry(:key, :value) in file.choices.accounts.entries)
        if (file.plan.held.containsKey(key)) key: ?sums[value],
    };
  }

  /// Writes the whole [file]. In a history, every entry that was here goes out
  /// but those that are later. All of it or nothing: [stamp] is what the ledger
  /// was when the user agreed.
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
      final balances = {
        for (final one in await AccountRepository(_db).balancesOn(change.today))
          one.account.id!: one.balance,
      };
      final here = await EntryRepository(_db).readWhole();
      final found = await _found(here, file);
      final later = await _rowsOf(found.later);
      final plan = file.plan.withLater(_laterOf(later, file, change.today));

      final batch = change.newId();
      await _insertBatch(
        batch,
        file,
        plan.isClean ? 0 : found.of.length,
        change,
      );
      final writer = MovingWriter(
        _db,
        change,
        batch: batch,
        former: file.former,
        plan: plan,
        choices: file.choices,
        words: words,
        matched: {for (final one in here) ?found.of[one.id]: one},
        since: _firstOf(later),
        onProgress: onProgress,
      );
      await writer.readPeople();
      if (plan.isClean) {
        await _startFrom(writer, change);
      } else {
        await _replace(writer, file, here, found, change);
      }
      await writer.writeRepeats();
      await _check(
        plan,
        writer.accounts,
        change.today,
        // Nothing of any other account changed, or its entries are gone.
        others: plan.isClean
            ? (one) => balances[one.id]!
            : (one) => _leftOn(one, later, change.today),
      );
      await writer.closeAccounts();
      await (_db.update(_batches)..where((row) => row.id.equals(batch))).write(
        ImportBatchTableCompanion(
          createdAccountCount: Value(writer.createdAccounts),
          createdCategoryCount: Value(writer.createdCategories),
        ),
      );
      await _keep(
        batch,
        before,
        {for (final root in plan.held.keys) root: writer.accounts[root]!},
        {...found.of, ...found.removed},
        change,
      );
      // Nothing of them changed: only who they are in the file is kept. One may
      // be several there.
      await _insertTouched(
        [
          for (final MapEntry(:key, :value) in (await writer.people()).entries)
            // Who is not here is kept too: they are no more the one of an
            // import before this.
            (table: 'person', id: value ?? batch, former: const {}, ref: key),
        ],
        batch,
        change,
      );
      if (!plan.isClean) {
        await _startHabits(
          batch,
          file.choices.learnsNothing ? _never : file.choices.habitsSince,
          change,
        );
      }
      return batch;
    });
    _tellAll();
    return id;
  }

  /// No entry is of this day: none that was brought in teaches anything.
  static final _never = Day(9999, 12, 31);

  /// The first day of [rows] on each account.
  static Map<String, Day> _firstOf(Iterable<TransactionRow> rows) {
    final days = <String, Day>{};
    for (final row in rows) {
      final first = days[row.accountId];
      if (first == null || row.date < first) days[row.accountId] = row.date;
    }
    return days;
  }

  /// A clean start: what the accounts start from, and who owes what. What is
  /// here stays.
  Future<void> _startFrom(MovingWriter writer, Change change) async {
    await writer.writeAccounts();
    await writer.writeCategories();
    await _forgetBalances(writer.moved, change);
    await _forgetRows('cash_count', change, of: writer.moved);
    await writer.startLoans();
  }

  /// A history: its rows take the place of all that is [here], but for what is
  /// later.
  Future<void> _replace(
    MovingWriter writer,
    MovingFile file,
    List<Entry> here,
    HereInFile found,
    Change change,
  ) async {
    final paid = await _datesPaid(found.of.keys.toSet(), change.today);
    final gone = [
      for (final one in here)
        if (!found.later.contains(one.id)) one,
    ];
    await writer.writeAccounts();
    await writer.writeCategories();
    await writer.writeEvents();
    await writer.writeRows();
    await EntryRepository(_db).deleteAll(
      [for (final one in gone) one.id!],
      change,
      evenReconciled: true,
    );
    // What counted or confirmed the entries that are gone says nothing more.
    final on = {
      ...writer.moved,
      for (final one in gone)
        for (final move in one.moves) move.accountId,
    };
    await _forgetBalances(on, change);
    await _forgetRows('cash_count', change, of: on);
    await _forgetRows('kept_amount', change, of: on);
    final becomes = {
      for (final MapEntry(:key, :value) in found.of.entries)
        key: writer.written[value]!,
    };
    await _handOver(becomes, change);
    for (final (:series, :day, :entry) in paid) {
      // Nothing that was lent pays a bill.
      final id = becomes[entry]!;
      if (await _db.isOfLoan(id)) continue;
      await SeriesRepository(_db).link(series, day, id, change);
    }
    await writer.settleLoans(
      file.reading.lastDay ?? change.today,
      isLater: file.laterThan(change.today),
    );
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
      final currency = file.plan.held[key]?.currency;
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
            periodEnd: file.plan.isClean
                ? null
                : days.lastOrNull ?? file.reading.lastDay ?? change.today,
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

  Future<void> _forgetRows(
    String table,
    Change change, {
    required Set<String> of,
  }) => _db.customStatement(
    'UPDATE "$table" SET deleted_at = ?1, updated_at = ?1 '
    'WHERE deleted_at IS NULL '
    'AND account_id IN (SELECT value FROM json_each(?2))',
    [
      change.at.millisecondsSinceEpoch,
      jsonEncode([...of]),
    ],
  );

  /// No statement confirms what the accounts [of] hold any more.
  Future<void> _forgetBalances(Set<String> of, Change change) =>
      (_db.update(
            _db.accountTable,
          )..where((row) => row.lastReconciledOn.isNotNull() & row.id.isIn(of)))
          .write(
            AccountTableCompanion(
              lastReconciledOn: const Value(null),
              lastReconciledBalanceMinor: const Value(null),
              updatedAt: Value(change.at),
            ),
          );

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
      // What stays and paid it back pays back the other, unless nothing does
      // that: a loan, or the correction of a balance.
      await _db.customStatement(
        'UPDATE "transaction" SET repays_transaction_id = ?1, updated_at = ?2 '
        'WHERE repays_transaction_id = ?3 AND deleted_at IS NULL '
        'AND NOT EXISTS (SELECT 1 FROM "transaction" o '
        'WHERE o.id = ?1 AND ${isAside('o')})',
        [now, change.at.millisecondsSinceEpoch, was],
      );
    }
  }

  /// What the account [one], which the file does not know, holds with what
  /// stays of its entries.
  static Money _leftOn(Account one, List<TransactionRow> later, Day today) {
    final opening = one.openingDay <= today || !one.isOpeningKnown
        ? one.opening
        : Money.zero(one.currency);
    final own = _sumsOf([
      for (final row in later)
        if (row.accountId == one.id &&
            (!one.isOpeningKnown || row.date >= one.openingDay))
          row,
    ], today)[one.id];
    return own == null ? opening : opening + own;
  }

  /// The balance of each account is the one that was said, and that of each one
  /// the file does not know is what it is for [others].
  Future<void> _check(
    MovingPlan plan,
    Map<String, String> accounts,
    Day today, {
    required Money Function(Account account) others,
  }) async {
    final expected = {
      for (final MapEntry(:key, :value) in plan.balances.entries)
        accounts[key]!: value,
    };
    for (final one in await AccountRepository(_db).balancesOn(today)) {
      final account = one.account;
      final wanted = expected[account.id] ?? others(account);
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
          ref: null,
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
    final refs = {
      'account': accounts.map((ref, id) => MapEntry(id, ref)),
      'transaction': matched,
    };
    await _insertTouched(
      [
        for (final MapEntry(key: table, value: rows) in after.entries)
          for (final MapEntry(key: id, value: row) in rows.entries)
            if (before[table]![id] case final was?) ...[
              for (final former in [_changed(was, row)])
                if (former.isNotEmpty ||
                    table == 'account' && there.contains(id) ||
                    table == 'transaction' && _isGone(row))
                  (table: table, id: id, former: former, ref: refs[table]?[id]),
            ] else
              (table: table, id: id, former: null, ref: refs[table]?[id]),
      ],
      batch,
      change,
    );
  }

  /// Whether the user said that [row] took off what was past its last day. Of
  /// one that stays, the undo is told that it was said before the import.
  static bool _isGone(Map<String, Object?> row) =>
      row['deleted_at'] == null &&
      row['expires_on'] != null &&
      (row['amount_minor']! as int) < 0;

  static Map<String, List<Object?>> _changed(
    Map<String, Object?> was,
    Map<String, Object?> becomes,
  ) => {
    for (final MapEntry(key: column, :value) in becomes.entries)
      if (column != 'updated_at' && was[column] != value)
        column: [was[column], value],
  };

  Future<void> _insertTouched(
    List<
      ({
        String table,
        String id,
        Map<String, List<Object?>>? former,
        String? ref,
      })
    >
    rows,
    String batch,
    Change change,
  ) async {
    final household = await _db.household();
    await _db.batch((all) {
      all.insertAll(_touched, [
        for (final (:table, :id, :former, :ref) in rows)
          ImportTouchedRow(
            id: change.newId(),
            householdId: household,
            createdAt: change.at,
            updatedAt: change.at,
            batchId: batch,
            touchedTable: table,
            rowId: id,
            formerRef: ref,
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
      'AND (t.import_hash IS NOT NULL OR h.former_ref IS NULL '
      // But for a row that the user did not want.
      'OR NOT EXISTS (SELECT 1 FROM "transaction" w '
      'WHERE w.import_batch_id = ?1 AND w.external_ref = h.former_ref)))',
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
                // One of before the import is no line that came since, whether
                // it was taken out or stays.
                'AND t.created_at > '
                '(SELECT created_at FROM import_batch WHERE id = ?2) '
                'AND NOT EXISTS (SELECT 1 FROM import_touched h '
                "WHERE h.row_id = t.id AND h.touched_table = 'transaction' "
                'AND h.deleted_at IS NULL) ORDER BY t.date, t.id',
                variables: [
                  Variable(
                    jsonEncode([for (final one in out) ?one.importHash]),
                  ),
                  Variable(batch),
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
  /// An account of the file starts on its first day there: one that is older
  /// makes it start earlier.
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
          // The user said since what it started with.
          final isOther = switch (former['opening_balance_minor']) {
            [_, final wrote] => wrote != account.opening.minor,
            _ => false,
          };
          if (account.openingDay <= entry.day || isOther) continue;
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
  /// user changed since in anything else is kept. Throws [MovingHeld].
  Future<MovingUndone> undo(String id, Change change) async {
    final undone = await _db.transaction(() async {
      if ((await _live())?.id != id) return const MovingUndone();
      await _checkFree(id);
      await _separate(id, change);
      final touched = await _touchedBy(id);
      await EntryRepository(_db)
          .deleteAll(await _entriesOf(id), change, evenReconciled: true);
      final restored = <String>[];
      var hasLost = false;
      for (final one in touched) {
        if (one.former case final former? when one.touchedTable != 'setting') {
          final was = readWholeJson(former);
          // It was only told that it was there.
          if (was.isEmpty) continue;
          final isLost = await _putBack(one, was, change);
          hasLost = hasLost || isLost;
          if (one.touchedTable == 'transaction') restored.add(one.rowId);
        }
      }
      final rests = await _restingOn(id, touched);
      hasLost = await _forgetLater(id, touched, rests, change) || hasLost;
      await _removeCreated(touched, change, without: {...rests.keys});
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
      return MovingUndone(
        hasLost: hasLost,
        accounts: await _leftOf('account', touched),
        people: {...rests.values}.toList()..sort(),
      );
    });
    _tellAll();
    return undone;
  }

  /// The names of the rows of [table] that the import created and that are
  /// still there.
  Future<List<String>> _leftOf(
    String table,
    List<ImportTouchedRow> touched,
  ) async => [
    for (final row
        in await _db
            .customSelect(
              'SELECT name FROM "$table" WHERE deleted_at IS NULL '
              'AND id IN (SELECT value FROM json_each(?1)) ORDER BY name',
              variables: [
                Variable(
                  jsonEncode([
                    for (final one in touched)
                      if (one.touchedTable == table && one.former == null)
                        one.rowId,
                  ]),
                ),
              ],
            )
            .get())
      row.read<String>('name'),
  ];

  /// What the import [batch] wrote as owed before, of whom something was lent
  /// or came back since: without it, that would be a debt of its own. By its
  /// identifier, the name of the person.
  Future<Map<String, String>> _restingOn(
    String batch,
    List<ImportTouchedRow> touched,
  ) async => {
    for (final row
        in await _db
            .customSelect(
              'SELECT c.id, p.name FROM loan_change c '
              'JOIN person p ON p.id = c.person_id '
              "WHERE c.reason = 'start' AND c.deleted_at IS NULL "
              'AND c.id IN (SELECT value FROM json_each(?1)) '
              'AND EXISTS (SELECT 1 FROM transaction_split s '
              'JOIN "transaction" t ON t.id = s.transaction_id '
              'WHERE s.person_id = c.person_id AND s.deleted_at IS NULL '
              'AND t.deleted_at IS NULL AND ${isLoan('t')} '
              'AND coalesce(t.original_currency, t.currency) = c.currency '
              'AND t.import_batch_id IS NOT ?2 '
              'AND t.created_at > c.created_at)',
              variables: [
                Variable(
                  jsonEncode([
                    for (final one in touched)
                      if (one.touchedTable == 'loan_change' &&
                          one.former == null)
                        one.rowId,
                  ]),
                ),
                Variable(batch),
              ],
            )
            .get())
      row.read<String>('id'): row.read<String>('name'),
  };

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
  /// settled, rested on entries that are gone, or on what an account started
  /// with. True when there was one. An account that the import made and that
  /// stays is what it was.
  Future<bool> _forgetLater(
    String batch,
    List<ImportTouchedRow> touched,
    Map<String, String> rests,
    Change change,
  ) async {
    final had = {
      for (final one in touched)
        if (one.touchedTable == 'account')
          if (one.former case final former?)
            if (readWholeJson(former) case final columns
                when columns.keys.any(_opening.contains) ||
                    columns.keys.any(_proof.contains))
              one.rowId: columns,
    };
    // Another entry that it pays back moves no balance.
    final still = [
      for (final one in touched)
        if (one.touchedTable == 'transaction')
          if (one.former case final former?
              when readWholeJson(former).keys
                  .every((column) => column == 'repays_transaction_id'))
            one.rowId,
    ];
    final moved = {
      for (final row
          in await _db
              .customSelect(
                'SELECT t.account_id AS id FROM import_touched h '
                'JOIN "transaction" t ON t.id = h.row_id WHERE h.batch_id = ?1 '
                "AND h.touched_table = 'transaction' "
                'AND h.row_id NOT IN (SELECT value FROM json_each(?3)) '
                // Those that went stood where the user had put them since.
                'UNION SELECT account_id FROM "transaction" '
                'WHERE deleted_at = ?2',
                variables: [
                  Variable(batch),
                  Variable(change.at.millisecondsSinceEpoch),
                  Variable(jsonEncode(still)),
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
    // What was said before the import was of what comes back.
    final since = (await _live())!.createdAt;
    final gaps = await StatementGaps(_db)
        .forget({...had.keys, ...moved}, change, since: since);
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
      'WHERE deleted_at IS NULL AND created_at >= ?3 '
      'AND account_id IN (SELECT value FROM json_each(?2))',
      variables: [
        Variable(change.at.millisecondsSinceEpoch),
        Variable(jsonEncode([...written])),
        Variable(since.millisecondsSinceEpoch),
      ],
      updates: {_db.keptAmountTable},
    );
    final gone = await _forgetGone(written, touched, since, change);
    final settled = await _forgetSettled(batch, touched, rests, since, change);
    return isAny || counts || gaps || kept > 0 || gone || settled;
  }

  /// What the user said [since] was gone at its last day, on the accounts
  /// [of], was of those amounts too: they are asked about again where some is
  /// left.
  /// The expense that this wrote goes, if nobody touched it since. What a bank
  /// or the user wrote, and was said to have taken it off, happened: it only
  /// says so no more.
  Future<bool> _forgetGone(
    Set<String> of,
    List<ImportTouchedRow> touched,
    DateTime since,
    Change change,
  ) async {
    final rows = await _db
        .customSelect(
          'SELECT id, source = ?3 AND import_batch_id IS NULL '
          'AND created_at = updated_at AS is_ours '
          'FROM "transaction" WHERE deleted_at IS NULL '
          'AND expires_on IS NOT NULL AND amount_minor < 0 '
          'AND transfer_peer_id IS NULL AND updated_at >= ?4 '
          'AND account_id IN (SELECT value FROM json_each(?1)) '
          'AND id NOT IN (SELECT value FROM json_each(?2))',
          variables: [
            Variable(jsonEncode([...of])),
            Variable(jsonEncode([..._idsOf(touched, 'transaction')])),
            Variable(EntrySource.manual.name),
            Variable(since.millisecondsSinceEpoch),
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

  /// A person was told since to owe nothing any more: that was said of loans
  /// that are gone, and would be a debt the other way. Not where what was owed
  /// before stays, by [rests], and no loan of the import goes.
  Future<bool> _forgetSettled(
    String batch,
    List<ImportTouchedRow> touched,
    Map<String, String> rests,
    DateTime since,
    Change change,
  ) async {
    final count = await _db.customUpdate(
      'UPDATE loan_change SET deleted_at = ?2, updated_at = ?2 '
      "WHERE reason = 'settled' AND deleted_at IS NULL "
      'AND id NOT IN (SELECT value FROM json_each(?3)) '
      'AND created_at >= ?5 '
      'AND (person_id IN (SELECT s.person_id FROM transaction_split s '
      'JOIN "transaction" t ON t.id = s.transaction_id '
      'WHERE t.import_batch_id = ?1 AND ${isLoan('t')}) '
      'OR person_id IN (SELECT c.person_id FROM loan_change c '
      'WHERE c.id IN (SELECT value FROM json_each(?3)) '
      'AND NOT EXISTS (SELECT 1 FROM loan_change k '
      'WHERE k.person_id = c.person_id AND k.currency = loan_change.currency '
      'AND k.id IN (SELECT value FROM json_each(?4)))))',
      variables: [
        Variable(batch),
        Variable(change.at.millisecondsSinceEpoch),
        Variable(jsonEncode([..._idsOf(touched, 'loan_change')])),
        Variable(jsonEncode([...rests.keys])),
        Variable(since.millisecondsSinceEpoch),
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

  /// What the import created goes, unless the user used it since: and [without]
  /// what something rests on.
  Future<void> _removeCreated(
    List<ImportTouchedRow> touched,
    Change change, {
    required Set<String> without,
  }) async {
    final links = await _links();
    for (final table in _created) {
      for (final one in touched) {
        if (one.touchedTable != table || one.former != null) continue;
        if (without.contains(one.rowId)) continue;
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
