import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:sqlite3/common.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/opening/cipher.dart';
import 'package:store/src/opening/functions.dart';
import 'package:store/src/opening/replaced.dart';
import 'package:store/src/repositories/health_repository.dart';
import 'package:store/src/repositories/search.dart';
import 'package:store/src/repositories/setting_repository.dart';
import 'package:store/src/whole_json.dart';

/// What a backup holds of the ledger (06-architecture.md §9): for each table,
/// its rows as lines of JSON, and the version of the tables.
typedef LedgerRows = ({int version, Map<String, Uint8List> tables});

typedef _Row = Map<String, Object?>;

/// A row of the table of that name, as the next version has it; and, once all
/// rows are read, whether what they named was there.
typedef _Step = ({
  _Row Function(String table, _Row row) row,
  bool Function() isWhole,
});

/// Why rows were not loaded.
enum LoadProblem {
  /// A newer version of the app wrote them.
  newer,

  /// They are not the rows of a ledger.
  damaged,
}

/// Rows that were not loaded: nothing was written.
final class RowsRefused implements Exception {
  const new(this.problem, [this.table]);

  final LoadProblem problem;

  /// Where, when it is known. Never what the row holds.
  final String? table;

  @override
  String toString() => 'Rows refused: ${problem.name} ($table)';
}

/// Why a backup did not take the place of the ledger. Nothing was changed.
enum RestoreProblem {
  /// Something else is at work in the ledger, and did not stop.
  busy,

  /// The phone has no room for both.
  noSpace,
}

final class RestoreRefused implements Exception {
  const new(this.problem);

  final RestoreProblem problem;

  @override
  String toString() => 'Restore refused: ${problem.name}';
}

/// Takes the ledger out as rows, fills an empty one with them, and puts them in
/// the place of the one that is here.
final class BackupRepository {
  const new(this._db);

  final StoreDatabase _db;

  /// The tables that are in a backup.
  static const Set<String> carried = {
    'household',
    'member',
    'setting',
    'pocket_setting',
    'account',
    'category',
    'payee',
    'payee_alias',
    'transaction',
    'person',
    'transaction_split',
    'tag',
    'transaction_tag',
    'conversion',
    'cash_count',
    'fx_rate',
    'import_profile',
    'import_batch',
    'import_merge',
    'budget',
    'budget_line',
    'budget_cycle',
    'series',
    'series_terms',
    'occurrence',
    'series_refusal',
    'declined_transfer',
    'kept_amount',
    'snooze',
    'suggestion',
    'rating',
    'zakat_threshold',
    'zakat_item',
    'zakat_record',
    'attachment',
    'receipt',
    'receipt_line',
    'payment_name',
    'loan_change',
    'event',
    'import_touched',
  };

  /// The version that brought a table, when backups are older than it is.
  static const Map<String, int> _since = {
    'budget': 7, 'budget_line': 7, 'budget_cycle': 8, //
    'series': 9, 'series_terms': 9, 'occurrence': 9, 'series_refusal': 9,
    'declined_transfer': 10,
    'snooze': 11,
    'suggestion': 15,
    'kept_amount': 19,
    'rating': 20,
    'zakat_threshold': 21, 'zakat_item': 21, 'zakat_record': 21, //
    'attachment': 22, 'receipt': 22, 'receipt_line': 22, 'payment_name': 22,
    'person': 23,
    'loan_change': 25,
    'event': 26,
    'import_touched': 27,
  };

  /// The tables that a backup of a [version] has.
  static Set<String> carriedAt(int version) => {
    for (final table in carried)
      if ((_since[table] ?? oldestVersion) <= version) table,
  };

  /// Those the app fills by itself.
  static const Set<String> leftOut = {
    'currency', 'currency_format', 'parameter_value', 'rule_pack', //
  };

  /// What only this phone knows. A restore empties them: what the phone was
  /// given to show was about another ledger.
  static const Set<String> ofPhone = {'scheduled_notification'};

  /// The first version that could write a backup.
  static const oldestVersion = 5;

  /// What keeps a backup from being made (`ENG-014` rule 4).
  static const Set<Invariant> _blocking = {
    Invariant.partsAddUp, Invariant.accountCurrency, Invariant.twoLegs, //
  };

  static List<Breach> _blockingOf(List<Breach> breaches) => [
    for (final breach in breaches)
      if (_blocking.contains(breach.broken)) breach,
  ];

  /// What keeps a backup from being made now. Nothing, most of the time.
  Future<List<Breach>> blocking(Change change) async =>
      _blockingOf(await HealthRepository(_db).look(change));

  /// How many entries there are, as their list counts them.
  Future<int> entries() async =>
      (await _db.search(const EntryFilter(), limit: 1)).count;

  /// Does with [rows] what a restore would, beside the ledger and off the
  /// thread that draws: what is refused is refused here first. Gives how many
  /// entries they have. Nothing of them is written to the phone.
  static Future<int> rehearse(LedgerRows rows) =>
      Isolate.run(() => _rehearsed(rows));

  static Future<int> _rehearsed(LedgerRows rows) async {
    final db = StoreDatabase(
      NativeDatabase.memory(setup: installFunctions)
          .interceptWith(CleanErrors()),
    );
    try {
      final beside = BackupRepository(db);
      if (_blockingOf(await beside.fill(rows)).isNotEmpty) {
        throw const RowsRefused(LoadProblem.damaged);
      }
      return await beside.entries();
    } finally {
      await db.close();
    }
  }

  /// The rows, unless the ledger does not hold together: then they are null,
  /// and [read] says why. A damaged ledger is not what gets restored later.
  Future<({List<Breach> blocking, LedgerRows? rows})> read(Change change) =>
      _db.transaction(() async {
        // In one with the reading: this very ledger was looked at.
        final blocking = await this.blocking(change);
        if (blocking.isNotEmpty) return (blocking: blocking, rows: null);
        return (
          blocking: blocking,
          rows: (
            version: _db.schemaVersion,
            tables: {
              for (final table in _tables)
                table.actualTableName: await _lines(table),
            },
          ),
        );
      });

  /// The rows that are not deleted, also of a ledger that does not hold
  /// together: this is to look at them elsewhere, not to bring them back.
  Future<LedgerRows> livingRows() => _db.transaction(
    () async => (
      version: _db.schemaVersion,
      tables: {
        for (final table in _tables)
          table.actualTableName: await _lines(
            table,
            where: await _alive(table),
          ),
      },
    ),
  );

  /// What goes with its entry, though it can be without one.
  static const _ofEntries = {'receipt', 'attachment'};

  /// What is said or proposed of an entry, of a series or of an account. Its
  /// `target_id` begins with the identifier of that one.
  static const _ofTargets = {'rating', 'suggestion', 'snooze'};

  /// What a row of the [table] has when neither it nor anything it is a part of
  /// is deleted.
  Future<String> _alive(TableInfo<Table, Object?> table) async {
    final name = table.actualTableName;
    bool canBeDeleted(String name) => _db.allTables
        .firstWhere((table) => table.actualTableName == name)
        .columnsByName
        .containsKey('deleted_at');
    final parts = await _db
        .customSelect('PRAGMA foreign_key_list("$name")')
        .get();
    return [
      if (canBeDeleted(name)) 'deleted_at IS NULL',
      for (final QueryRow(:data) in parts)
        if (data case {'table': final String whole, 'from': final String column}
            when !table.columnsByName[column]!.$nullable ||
                _ofEntries.contains(name) && column == 'transaction_id')
          if (await _alive(
                _db.allTables.firstWhere((one) => one.actualTableName == whole),
              )
              case final alive when alive.isNotEmpty)
            _noneOf(whole, 'id = "$name"."$column" AND NOT ($alive)'),
      if (_ofTargets.contains(name))
        for (final whole in ['transaction', 'series'])
          _noneOf(
            whole,
            'id = substr("$name".target_id, 1, 36) AND '
            '"$whole".deleted_at IS NOT NULL',
          ),
    ].join(' AND ');
  }

  static String _noneOf(String table, String where) =>
      'NOT EXISTS (SELECT 1 FROM "$table" WHERE "$table".$where)';

  /// Fills this database, new and without a ledger, with [rows]: all of them,
  /// or none. Gives what does not hold together in them.
  Future<List<Breach>> fill(LedgerRows rows) async {
    final steps = _stepsFor(rows);
    return await _db.transaction(() async {
      final held = await _db.select(_db.householdTable).get();
      if (held.isNotEmpty) throw StateError('There is a ledger here');
      return await _fill(rows, steps);
    });
  }

  /// Puts [rows] in the place of all that is here, as one: refused, out of room
  /// or killed at any moment, the ledger is the one it was. That one is kept
  /// beside until the next start. The backup was [madeAt] that instant and has
  /// [size] bytes: it is the last one from now on. Null when the file does not
  /// say: then there is no last one.
  ///
  /// Nothing that was read before holds any more: the store is opened again.
  Future<void> restore(
    LedgerRows rows, {
    required DateTime? madeAt,
    required int size,
    required Change change,
    String? passphraseMark,
  }) async {
    final steps = _stepsFor(rows);
    final path = (await _db.customSelect('PRAGMA database_list').get())
        .firstWhere((row) => row.read<String>('name') == 'main')
        .read<String?>('file');
    // One in memory has no file to keep.
    final database = path == null || path.isEmpty ? null : File(path);
    File? kept;
    try {
      while (true) {
        // What waits in the log goes into the file: the copy is of the file.
        final folded = await _db
            .customSelect('PRAGMA wal_checkpoint(TRUNCATE)')
            .getSingle();
        if (folded.read<int>('busy') != 0) {
          throw const RestoreRefused(RestoreProblem.busy);
        }
        final isDone = await _db.transaction(() async {
          // From here on nobody else writes. The daily task may have, just
          // before: then once more.
          if (database != null && !await _isFolded(database)) return false;
          if (database != null && await hasSomething()) {
            kept = await ReplacedLedgers.copy(database);
          }
          await _db.customStatement('PRAGMA defer_foreign_keys = ON');
          for (final table in _db.allTables) {
            // The lock of this phone is no part of a ledger: a backup of
            // someone else would open it.
            if (table.actualTableName != _setting &&
                !leftOut.contains(table.actualTableName)) {
              await _db.delete(table).go();
            }
          }
          await (_db.delete(_db.settingTable)..where(
                (row) => row.key.isNotIn([
                  for (final key in SettingKey.values)
                    if (key.isOfPhone) key.key,
                ]),
              ))
              .go();
          final breaches = await _fill(rows, steps);
          await (_db.update(_db.seriesTable)
                ..where((row) => row.askedFrom.isNull()))
              .write(SeriesTableCompanion(askedFrom: Value(change.today)));
          if (_blockingOf(breaches).isNotEmpty) {
            throw const RowsRefused(LoadProblem.damaged);
          }
          final settings = SettingRepository(_db);
          // By a clock that ran ahead, nothing would have changed since.
          final last = madeAt != null && madeAt.isAfter(change.at)
              ? change.at
              : madeAt;
          for (final (key, value) in [
            if (last != null) ...[
              (SettingKey.backupAt, last.toUtc().toIso8601String()),
              (SettingKey.backupSize, '$size'),
            ],
            (SettingKey.restoredAt, change.at.toIso8601String()),
            // It is the last backup from here on.
            if (passphraseMark != null)
              (SettingKey.lockPassphrase, passphraseMark),
          ]) {
            await settings.write(key, value, now: change.at);
          }
          // Before the last word: killed in between, there is one copy too many
          // of the ledger that is still here.
          if (kept case final copy?) kept = await ReplacedLedgers.keep(copy);
          return true;
        });
        if (isDone) return;
      }
    } on Object catch (error, trace) {
      if (kept case final copy?) await ReplacedLedgers.drop(copy);
      Error.throwWithStackTrace(_reasonOf(error), trace);
    }
  }

  static Future<bool> _isFolded(File database) async {
    final log = File('${database.path}-wal');
    return !log.existsSync() || await log.length() == 0;
  }

  /// Whether there is more here than what the first run wrote by itself: a
  /// restore replaces it. Deleted rows count, they can still be undone.
  Future<bool> hasSomething() async => await beganAt() != null;

  /// Since when: the first thing that was written, null while there is nothing.
  Future<DateTime?> beganAt() async {
    final found = await _db
        .customSelect(
          'SELECT min(at) AS first FROM (SELECT ' // one for each table
          'min(created_at) AS at FROM account '
          'UNION ALL SELECT min(created_at) FROM "transaction" '
          'UNION ALL SELECT min(created_at) FROM budget_line '
          'UNION ALL SELECT min(created_at) FROM receipt '
          'UNION ALL SELECT min(fetched_at) FROM fx_rate '
          "WHERE rate_kind = 'user' "
          // The shipped ones came with the household. One that was changed
          // says when, by its last change.
          'UNION ALL SELECT min(iif(category.created_at > since, '
          'category.created_at, category.updated_at)) FROM category, '
          '(SELECT min(created_at) AS since FROM household) '
          'WHERE category.updated_at > since)',
        )
        .getSingle();
    return switch (found.read<int?>('first')) {
      final at? => DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
      null => null,
    };
  }

  /// What the user is told, of an [error] that ended a restore.
  static Object _reasonOf(Object error) {
    var cause = error;
    // SQLite gives up a transaction by itself when there is no room left. Then
    // there is nothing to roll back, and each level says so.
    while (cause is CouldNotRollBackException) {
      cause = cause.cause;
    }
    return switch (cause) {
      StoreFailure(:final code) when code & 0xff == SqlError.SQLITE_FULL =>
        const RestoreRefused(RestoreProblem.noSpace),
      StoreFailure(:final code) when code & 0xff == SqlError.SQLITE_BUSY =>
        const RestoreRefused(RestoreProblem.busy),
      FileSystemException(osError: OSError(:final errorCode))
          when _full.contains(errorCode) =>
        const RestoreRefused(RestoreProblem.noSpace),
      _ => cause,
    };
  }

  /// No space left, and no more allowed (`ENOSPC`, `EDQUOT`): Linux, then
  /// Apple.
  static const Set<int> _full = {28, 122, 69};

  static List<_Step> _stepsFor(LedgerRows rows) {
    if (rows.version > StoreDatabase.newestVersion) {
      throw const RowsRefused(LoadProblem.newer);
    }
    if (rows.version < oldestVersion) {
      throw const RowsRefused(LoadProblem.damaged);
    }
    final names = rows.tables.keys.toSet();
    final expected = carriedAt(rows.version);
    if (names.length != expected.length || !names.containsAll(expected)) {
      throw const RowsRefused(LoadProblem.damaged);
    }
    return [
      for (
        var version = rows.version;
        version < StoreDatabase.newestVersion;
        version++
      )
        // Without its step, the rows of a backup would be refused one by one.
        _steps[version]!(rows),
    ];
  }

  Future<List<Breach>> _fill(LedgerRows rows, List<_Step> steps) =>
      _db.transaction(() async {
        // A row may come before the one it points to.
        await _db.customStatement('PRAGMA defer_foreign_keys = ON');
        for (final table in _tables) {
          // One that is younger than the backup stays empty.
          if (rows.tables[table.actualTableName] case final lines?) {
            await _load(table, lines, steps);
          }
        }
        // The check below no longer sees what a step took out of the rows.
        if (!steps.every((step) => step.isWhole())) {
          throw const RowsRefused(LoadProblem.damaged, _transaction);
        }
        final loose = await _db.customSelect('PRAGMA foreign_key_check').get();
        if (loose.isNotEmpty) {
          throw RowsRefused(
            LoadProblem.damaged,
            loose.first.read<String>('table'),
          );
        }
        return await HealthRepository(_db).check();
      });

  /// Whether the user wrote anything after [since], so that a backup of that
  /// instant lacks it. What the app settles when a rate comes keeps its dates.
  /// What is dated after [now] is of a clock that was ahead, and tells nothing.
  Future<bool> changedSince(
    DateTime since, {
    required DateTime now,
  }) => _db.transaction(() async {
    for (final table in _tables) {
      final name = table.actualTableName;
      if (name == _setting) continue;
      final names = {for (final column in table.$columns) column.name};
      final when = name == 'fx_rate'
          ? "rate_kind = 'user' AND fetched_at > ?1 AND fetched_at <= ?2"
          // That one was shown, or holds no more, is no work of the user.
          : name == 'suggestion'
          ? "updated_at > ?1 AND updated_at <= ?2 AND state <> 'expired' "
                'AND (updated_at > created_at OR decided_at IS NOT NULL)'
          : [
              for (final column in ['created_at', 'updated_at', 'deleted_at'])
                if (names.contains(column)) '$column > ?1 AND $column <= ?2',
            ].join(' OR ');
      final found = await _db
          .customSelect(
            'SELECT 1 FROM "$name" WHERE $when LIMIT 1',
            variables: [
              Variable(since.millisecondsSinceEpoch),
              Variable(now.millisecondsSinceEpoch),
            ],
          )
          .get();
      if (found.isNotEmpty) return true;
    }
    return false;
  });

  /// The clock was ahead at the last backup, kept by the user or sent to their
  /// Drive: it counts as made at [change]. Otherwise nothing would have changed
  /// since, for as long as it was ahead.
  Future<void> settleDate(Change change) => _db.transaction(() async {
    final settings = SettingRepository(_db);
    for (final key in const [
      SettingKey.backupAt,
      SettingKey.driveSentAt,
      SettingKey.driveAwaitedSince,
    ]) {
      final last = DateTime.tryParse(await settings.read(key) ?? '');
      if (last == null || !last.isAfter(change.at)) continue;
      await settings.write(
        key,
        change.at.toUtc().toIso8601String(),
        now: change.at,
      );
    }
  });

  Iterable<TableInfo<Table, Object?>> get _tables =>
      _db.allTables.where((table) => carried.contains(table.actualTableName));

  /// So many rows at a time: between two of them the screen gets its turn.
  static const _page = 1000; // not money: a number of rows

  /// As SQLite holds them, deleted ones too unless [where] says otherwise, in
  /// the order they were written.
  Future<Uint8List> _lines(
    TableInfo<Table, Object?> table, {
    String where = '',
  }) async {
    final name = table.actualTableName;
    final lines = BytesBuilder(copy: false);
    var last = 0;
    while (true) {
      final rows = await _db
          .customSelect(
            'SELECT rowid AS $_row, * FROM "$name" '
            'WHERE rowid > ? ${where.isEmpty ? '' : 'AND $where '}'
            'ORDER BY rowid LIMIT $_page',
            variables: [Variable(last)],
          )
          .get();
      if (rows.isEmpty) return lines.takeBytes();
      final page = StringBuffer();
      for (final QueryRow(:data) in rows) {
        last = data[_row]! as int;
        if (name == _setting && !_travels(data)) continue;
        page.writeln(jsonEncode({...data}..remove(_row)));
      }
      lines.add(utf8.encode('$page'));
    }
  }

  static const _row = '_row';

  /// What brings the rows of version `n` to version `n + 1`, by `n`: the same
  /// as the step of the database, on rows that never were in one.
  static final Map<int, _Step Function(LedgerRows)> _steps = {
    5: _fromFive,
    // New tables, and nothing else.
    6: _asItWas,
    7: _asItWas,
    8: _fromEight,
    // A new table, and an import that may be missing from a row.
    9: _asItWas,
    10: _fromTen,
    11: _fromEleven,
    // What only the phone knows.
    12: _asItWas,
    13: _fromThirteen,
    // A new table.
    14: _asItWas,
    15: _fromFifteen,
    16: _fromSixteen,
    17: _fromSeventeen,
    18: _fromEighteen,
    19: _fromNineteen,
    // New tables.
    20: _asItWas,
    21: _asItWas,
    22: _fromTwentyTwo,
    23: _fromTwentyThree,
    // A new table.
    24: _asItWas,
    25: _fromTwentyFive,
    26: _fromTwentySix,
    27: _fromTwentySeven,
  };

  static _Step _asItWas(LedgerRows _) =>
      (row: (_, row) => row, isWhole: () => true);

  /// Each line of a receipt was as it was read.
  static _Step _fromTwentySeven(LedgerRows _) => (
    row: (table, row) => switch (table) {
      'receipt_line' => {
        ...row,
        'label': null,
        'label_said': null,
        'amount_read_minor': null,
        'unit': null,
        'unit_price': null,
      },
      _ => row,
    },
    isWhole: () => true,
  );

  /// Nothing came from another app.
  static _Step _fromTwentySix(LedgerRows _) => (
    row: (table, row) => switch (table) {
      _transaction => {...row, 'former_category': null},
      _ => row,
    },
    isWhole: () => true,
  );

  /// No expense was in an event.
  static _Step _fromTwentyFive(LedgerRows _) => (
    row: (table, row) => switch (table) {
      _transaction => {...row, 'event_id': null},
      _ => row,
    },
    isWhole: () => true,
  );

  /// No card was to be used each month, and no entry was marked.
  static _Step _fromTwentyThree(LedgerRows _) => (
    row: (table, row) => switch (table) {
      'account' => {
        ...row,
        'monthly_use': null,
        'monthly_fee_minor': null,
        'monthly_use_said_on': null,
      },
      'transaction' => {...row, 'is_to_review': 0, 'is_by_card': null},
      _ => row,
    },
    isWhole: () => true,
  );

  /// No expense said for whom it was paid.
  static _Step _fromTwentyTwo(LedgerRows _) => (
    row: (table, row) => switch (table) {
      'transaction_split' => {...row, 'person_id': null},
      _ => row,
    },
    isWhole: () => true,
  );

  /// Nobody was asked whether a subscription is used.
  static _Step _fromNineteen(LedgerRows _) => (
    row: (table, row) => switch (table) {
      'series' => {...row, 'is_use_asked': 1},
      _ => row,
    },
    isWhole: () => true,
  );

  /// What arrived on an account had no rule for its last day.
  static _Step _fromEighteen(LedgerRows _) => (
    row: (table, row) => switch (table) {
      'account' => {
        ...row,
        'expiry_unit': null,
        'expiry_count': null,
        'expiry_on': null,
      },
      _ => row,
    },
    isWhole: () => true,
  );

  /// No amount was asked for. [restore] says from when on they are.
  static _Step _fromSeventeen(LedgerRows _) => (
    row: (table, row) => switch (table) {
      'series' => {...row, 'is_estimate_counted': 1, 'asked_from': null},
      'series_terms' => {...row, 'careful_minor': null},
      _ => row,
    },
    isWhole: () => true,
  );

  /// Money worked everywhere, and for ever.
  static _Step _fromSixteen(LedgerRows _) => (
    row: (table, row) => switch (table) {
      'account' => {...row, 'only_at': null, 'opening_expires_on': null},
      'transaction' => {...row, 'expires_on': null},
      _ => row,
    },
    isWhole: () => true,
  );

  /// No account had limits.
  static _Step _fromFifteen(LedgerRows _) => (
    row: (table, row) => switch (table) {
      'account' => {
        ...row,
        'day_most_minor': null,
        'closed_weekdays': 0,
        'holidays_of': null,
        'beyond': null,
        'rest_account_id': null,
      },
      'transaction' => {...row, 'rest_of_id': null},
      _ => row,
    },
    isWhole: () => true,
  );

  /// Every account was the user's own.
  static _Step _fromThirteen(LedgerRows _) => (
    row: (table, row) => switch (table) {
      'account' => {...row, 'owner_name': null},
      _ => row,
    },
    isWhole: () => true,
  );

  /// Every income was one to count on.
  static _Step _fromEleven(LedgerRows _) => (
    row: (table, row) => switch (table) {
      'series' => {...row, 'is_income_guaranteed': 1},
      _ => row,
    },
    isWhole: () => true,
  );

  /// Nothing was announced. What the user pays by hand is from now on.
  static _Step _fromTen(LedgerRows _) => (
    row: (table, row) => switch (table) {
      'series' => {
        ...row,
        'is_reminder_on': row['is_autopay'] == 1 ? 0 : 1,
        'reminder_lead_days': 3,
      },
      _ => row,
    },
    isWhole: () => true,
  );

  /// No budget went from payday to payday.
  static _Step _fromEight(LedgerRows _) => (
    row: (table, row) => switch (table) {
      'budget' || 'budget_cycle' => {...row, 'income_series_id': null},
      _ => row,
    },
    isWhole: () => true,
  );

  /// A purchase named its one repayment. Now the repayment names the purchase.
  static _Step _fromFive(LedgerRows rows) {
    const former = 'reimbursed_transaction_id';
    final repaid = <String, _Row>{};
    try {
      final text = utf8.decode(rows.tables[_transaction]!);
      for (final line in const LineSplitter().convert(text)) {
        // Few rows have one: the others are not read twice.
        if (!_names.hasMatch(line)) continue;
        final row = readWholeJson(line);
        if (row[former] case final id?) {
          if (id is! String) throw const FormatException('no name of a row');
          final other = repaid[id];
          if (other == null || _isBefore(row, other)) repaid[id] = row;
        }
      }
    } on FormatException catch (_, trace) {
      Error.throwWithStackTrace(
        const RowsRefused(LoadProblem.damaged, _transaction),
        trace,
      );
    }
    return (
      row: (table, row) {
        if (table == 'account') return {...row, 'is_zakat_counted': 0};
        if (table != _transaction) return row;
        if (!row.containsKey(former)) {
          throw const FormatException('other columns');
        }
        return {...row}
          ..remove(former)
          ..['repays_transaction_id'] = repaid.remove(row['id'])?['id']
          ..['is_occasional'] = 0;
      },
      isWhole: () => repaid.isEmpty,
    );
  }

  static final _names = RegExp(
    r'"reimbursed_transaction_id"\s*:\s*(?!\s|null)',
  );

  /// The one that is there, then the one that changed last.
  static bool _isBefore(_Row one, _Row other) {
    final (isGone, isOtherGone) = (
      one['deleted_at'] != null,
      other['deleted_at'] != null,
    );
    if (isGone != isOtherGone) return isOtherGone;
    final (at, otherAt) = (one['updated_at'], other['updated_at']);
    final (id, otherId) = (one['id'], other['id']);
    if (at is! int || otherAt is! int || id is! String || otherId is! String) {
      throw const FormatException('no value of a row');
    }
    return at == otherAt ? id.compareTo(otherId) < 0 : at > otherAt;
  }

  static const _transaction = 'transaction';

  Future<void> _load(
    TableInfo<Table, Object?> table,
    Uint8List lines,
    List<_Step> steps,
  ) async {
    final name = table.actualTableName;
    final columns = [for (final column in table.$columns) column.name];
    // The names are those of the table: nothing of the file becomes SQL.
    final names = columns.map((column) => '"$column"').join(', ');
    final marks = List.filled(columns.length, '?').join(', ');
    final insert = 'INSERT INTO "$name" ($names) VALUES ($marks)';
    try {
      final all = const LineSplitter().convert(utf8.decode(lines));
      for (var from = 0; from < all.length; from += _page) {
        final rows = [
          for (final line in all.skip(from).take(_page))
            ?_values(
              name,
              columns,
              steps.fold(
                readWholeJson(line),
                (row, step) => step.row(name, row),
              ),
            ),
        ];
        await _db.batch((batch) {
          for (final row in rows) {
            batch.customStatement(insert, row);
          }
        });
      }
    } on Object catch (error, trace) {
      if (error is! FormatException && !_isRefusal(error)) rethrow;
      Error.throwWithStackTrace(RowsRefused(LoadProblem.damaged, name), trace);
    }
  }

  /// What [row] holds, in the order of the [columns]. Null for a row that does
  /// not travel.
  static List<Object?>? _values(
    String table,
    List<String> columns,
    Map<String, Object?> row,
  ) {
    if (row.length != columns.length || !columns.every(row.containsKey)) {
      throw const FormatException('other columns');
    }
    if (table == _setting && !_travels(row)) return null;
    return [
      for (final column in columns)
        switch (row[column]) {
          final Object? value && (null || int() || String()) => value,
          _ => throw const FormatException('no value of a row'),
        },
    ];
  }

  static const _setting = 'setting';

  static bool _travels(Map<String, Object?> row) =>
      SettingKey.of('${row['key']}')?.travels ?? false;

  /// The table would not have this row. Anything else, a full disk say, is no
  /// fault of the rows.
  static bool _isRefusal(Object error) => switch (error) {
    SqliteException(:final resultCode) => _refusals.contains(resultCode),
    StoreFailure(:final code) => _refusals.contains(code & 0xff),
    _ => false,
  };

  static const Set<int> _refusals = {
    SqlError.SQLITE_CONSTRAINT, SqlError.SQLITE_MISMATCH, //
  };
}
