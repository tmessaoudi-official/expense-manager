import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:sqlite3/common.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/opening/cipher.dart';
import 'package:store/src/repositories/health_repository.dart';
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

/// Takes the ledger out as rows, and fills an empty one with them.
final class BackupRepository {
  const new(this._db);

  final StoreDatabase _db;

  /// The tables that are in a backup.
  static const Set<String> carried = {
    'household', 'member', 'setting', 'pocket_setting', 'account', 'category',
    'payee', 'payee_alias', 'transaction', 'transaction_split', 'tag',
    'transaction_tag', 'conversion', 'cash_count', 'fx_rate',
    'import_profile', 'import_batch', 'import_merge', 'budget',
    'budget_line', //
  };

  /// The version that brought a table, when backups are older than it is.
  static const Map<String, int> _since = {'budget': 7, 'budget_line': 7};

  /// The tables that a backup of a [version] has.
  static Set<String> carriedAt(int version) => {
    for (final table in carried)
      if ((_since[table] ?? oldestVersion) <= version) table,
  };

  /// Those the app fills by itself.
  static const Set<String> leftOut = {
    'currency', 'currency_format', 'parameter_value', 'rule_pack', //
  };

  /// The first version that could write a backup.
  static const oldestVersion = 5;

  /// What keeps a backup from being made (`ENG-014` rule 4).
  static const Set<Invariant> _blocking = {
    Invariant.partsAddUp, Invariant.accountCurrency, Invariant.twoLegs, //
  };

  /// The rows, unless the ledger does not hold together: then they are null,
  /// and [read] says why. A damaged ledger is not what gets restored later.
  Future<({List<Breach> blocking, LedgerRows? rows})> read(Change change) =>
      _db.transaction(() async {
        // In one with the reading: this very ledger was looked at.
        final blocking = [
          for (final breach in await HealthRepository(_db).look(change))
            if (_blocking.contains(breach.broken)) breach,
        ];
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

  /// Fills this database, new and without a ledger, with [rows]: all of them,
  /// or none. Gives what does not hold together in them.
  Future<List<Breach>> fill(LedgerRows rows) async {
    if (rows.version > _db.schemaVersion) {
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
    final steps = [
      for (var version = rows.version; version < _db.schemaVersion; version++)
        // Without its step, the rows of a backup would be refused one by one.
        _steps[version]!(rows),
    ];
    return await _db.transaction(() async {
      final held = await _db.select(_db.householdTable).get();
      if (held.isNotEmpty) throw StateError('There is a ledger here');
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
  }

  Iterable<TableInfo<Table, Object?>> get _tables =>
      _db.allTables.where((table) => carried.contains(table.actualTableName));

  /// So many rows at a time: between two of them the screen gets its turn.
  static const _page = 1000; // not money: a number of rows

  /// As SQLite holds them, deleted ones too, in the order they were written.
  Future<Uint8List> _lines(TableInfo<Table, Object?> table) async {
    final name = table.actualTableName;
    final lines = BytesBuilder(copy: false);
    var last = 0;
    while (true) {
      final rows = await _db
          .customSelect(
            'SELECT rowid AS $_row, * FROM "$name" '
            'WHERE rowid > ? ORDER BY rowid LIMIT $_page',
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
    // Two new tables, and nothing else.
    6: (_) => (row: (_, row) => row, isWhole: () => true),
  };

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
