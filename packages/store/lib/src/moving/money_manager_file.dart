import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:engines/engines.dart';
import 'package:sqlite3/sqlite3.dart';

/// Why a file could not be read as a backup of Money Manager.
enum MovingFileFault {
  /// It is another kind of file.
  other,

  /// It is larger than any such backup, or holds more.
  tooLarge,

  /// It is one, and it is broken.
  broken,
  tooSlow,
}

final class MovingFileRefused implements Exception {
  const new(this.fault);

  final MovingFileFault fault;

  /// Says nothing of what the file holds.
  @override
  String toString() => 'MovingFileRefused: ${fault.name}';
}

/// The most that is read of a file somebody picked.
typedef MovingFileLimits = ({int bytes, int rows, int letters, Duration time});

const MovingFileLimits movingFileLimits = (
  bytes: 64 * 1024 * 1024,
  rows: 200000,
  letters: 32 * 1024 * 1024,
  time: Duration(seconds: 60), //
);

/// Longer than any text the app writes.
const _longestText = 2000;

/// Reads the backup of Money Manager at [path] (`CAP-012`): a database, which
/// is only read, apart from ours and off the screen's thread. [elapsed] is for
/// how long it has been read: it is asked from there.
///
/// Throws [MovingFileRefused] for anything else.
Future<FormerLedger> readMoneyManagerFile(
  String path, {
  required Duration Function() elapsed,
  MovingFileLimits limits = movingFileLimits,
}) async {
  if (File(path).lengthSync() > limits.bytes) {
    throw const MovingFileRefused(.tooLarge);
  }
  // The reader looks at its clock between two rows. A file made to hold it
  // inside one is left behind here.
  return await Isolate.run(() => _Backup.read(path, limits, elapsed)).timeout(
    limits.time + const Duration(seconds: 5),
    onTimeout: () => throw const MovingFileRefused(.tooSlow),
  );
}

/// The tables, and what is read of each.
const _accounts = (
  'ASSETS',
  [
    'uid', 'NIC_NAME', 'currencyUid', 'groupUid', //
    'ZDATA',
  ],
);
const _groups = ('ASSETGROUP', ['uid', 'TYPE']);
const _categories = ('ZCATEGORY', ['uid', 'NAME', 'pUid']);
const _currencies = ('CURRENCY', ['uid', 'ISO']);
const _rows = (
  'INOUTCOME',
  [
    'uid', 'IS_DEL', 'DO_TYPE', 'WDATE', 'assetUid', 'AMOUNT_ACCOUNT', //
    'IN_ZMONEY', 'currencyUid', 'ctgUid', 'txUidTrans', 'ZCONTENT', 'ZDATA',
  ],
);
const _repeats = (
  'REPEATTRANSACTION',
  [
    'uid', 'IS_DEL', 'DO_TYPE', 'REPEAT_TYPE', 'NEXT_DATE', 'assetUid', //
    'toAssetUid', 'AMOUNT_SUB', 'ctgUid', 'PAYEE', 'MEMO',
  ],
);

/// The end of the year 9999: no day is written beyond it.
const _lastInstant = 253402300799000;

/// The category that Money Manager gives to what it adds when a balance is
/// typed.
const _correction = '-4';

final class _Backup {
  new _(this._database, this._limits, this._elapsed);

  final Database _database;
  final MovingFileLimits _limits;
  final Duration Function() _elapsed;
  var _read = 0;
  var _letters = 0;

  static FormerLedger read(
    String path,
    MovingFileLimits limits,
    Duration Function() elapsed,
  ) {
    Database? database;
    try {
      // Nothing is written beside it, and no lock is asked for.
      final address = Uri.file(path)
          .replace(queryParameters: const {'immutable': '1'});
      database = sqlite3.open('$address', uri: true, mode: .readOnly)
        ..execute('PRAGMA trusted_schema = OFF')
        ..execute('PRAGMA query_only = ON')
        ..execute('PRAGMA cell_size_check = ON');
      return _Backup._(database, limits, elapsed)._all();
    } on SqliteException catch (error) {
      // 26: not a database at all.
      throw MovingFileRefused(error.resultCode == 26 ? .other : .broken);
    } on FormatException {
      // A text that is none.
      throw const MovingFileRefused(.broken);
    } finally {
      database?.close();
    }
  }

  FormerLedger _all() {
    for (final (name, columns) in const [
      _accounts, _groups, _categories, _currencies, _rows, _repeats, //
    ]) {
      _check(name, columns);
    }
    final kinds = {for (final one in _of(_groups)) one['uid']!: one['TYPE']!};
    final currencies = {
      for (final one in _of(_currencies)) one['uid']!: one['ISO']!,
    };
    return FormerLedger(
      accounts: [
        for (final one in _of(_accounts))
          FormerAccount(
            id: one['uid']!,
            name: one['NIC_NAME']!.trim(),
            currencyCode: currencies[one['currencyUid']] ?? '',
            kind: formerAccountKind(
              one['NIC_NAME']!,
              switch (kinds[one['groupUid']]) {
                '1' => .current,
                '2' || '3' || '6' => .card,
                '4' || '8' => .savings,
                '11' => .cash,
                _ => .other,
              },
            ),
            isClosed: one['ZDATA'] == '1',
          ),
      ],
      categories: [
        for (final one in _of(_categories))
          FormerCategory(
            id: one['uid']!,
            name: one['NAME']!.trim(),
            parentId: _said(one['pUid']!),
          ),
      ],
      rows: [
        for (final (at, one) in _of(_rows).indexed)
          if (one['IS_DEL'] != '1') _row(one, at, currencies),
      ],
      repeats: [
        for (final one in _of(_repeats))
          if (one['IS_DEL'] != '1')
            FormerRepeat(
              id: one['uid']!,
              kind: switch (one['DO_TYPE']) {
                _ when !_isThere(one) => null,
                '0' => .income,
                '1' => .expense,
                '3' => .movedOut,
                _ => null,
              },
              pace: switch (one['REPEAT_TYPE']) {
                '1' => .monthly,
                '6' => .weekly,
                '15' => .everyFourWeeks,
                '16' => .everySixMonths,
                '17' => .yearly,
                _ => null,
              },
              next: _dayOf(one['NEXT_DATE']!),
              accountId: one['assetUid']!,
              toAccountId: _said(one['toAssetUid']!),
              amount: one['AMOUNT_SUB']!,
              categoryId: _said(one['ctgUid']!),
              text: one['PAYEE']!,
              memo: one['MEMO']!,
            ),
      ],
    );
  }

  final _ids = <String>{};

  FormerRow _row(
    Map<String, String> one,
    int at,
    Map<String, String> currencies,
  ) {
    final isCorrection = one['ctgUid'] == _correction;
    // Everything is found again by this: two rows never share it.
    final uid = one['uid']!;
    var id = uid.isEmpty ? '#$at' : uid;
    for (var again = 0; !_ids.add(id); again++) {
      id = '$uid#$at#$again';
    }
    return FormerRow(
      id: id,
      kind: switch (one['DO_TYPE']) {
        // Neither there nor deleted, as far as anyone knows: it is told.
        _ when !_isThere(one) => null,
        '0' => isCorrection ? .raised : .income,
        '1' => isCorrection ? .lowered : .expense,
        '3' => .movedOut,
        '4' => .movedIn,
        '7' => .raised,
        '8' => .lowered,
        _ => null,
      },
      day: one['WDATE']!,
      accountId: one['assetUid']!,
      amount: one['AMOUNT_ACCOUNT']!,
      typed: _said(one['IN_ZMONEY']!),
      typedCurrencyCode: currencies[one['currencyUid']],
      categoryId: isCorrection ? null : _said(one['ctgUid']!),
      pairId: _said(one['txUidTrans']!),
      text: one['ZCONTENT']!.trim(),
      memo: one['ZDATA']!.trim(),
    );
  }

  static bool _isThere(Map<String, String> one) =>
      one['IS_DEL'] == '' || one['IS_DEL'] == '0';

  static String? _said(String text) =>
      text.isEmpty || text == '0' ? null : text;

  /// The day of an instant that is a midnight, where the phone was then: an
  /// hour or two away from a midnight here is that one.
  static String _dayOf(String text) {
    final instant = int.tryParse(text);
    if (instant == null || instant < 0 || instant > _lastInstant) return '';
    final isHour = instant % Duration.millisecondsPerHour == 0;
    final at = DateTime.fromMillisecondsSinceEpoch(instant)
        .add(Duration(hours: isHour ? 12 : 0));
    return '${Day(at.year, at.month, at.day)}';
  }

  /// Whether [table] is a plain one with [columns]: no view, no table that
  /// runs something when it is read.
  void _check(String table, List<String> columns) {
    // Asked as statements: a table of the file could take the name of the
    // functions that say the same.
    final kinds = _database.select('PRAGMA main.table_list("$table")');
    final held = {
      for (final one in _database.select('PRAGMA main.table_xinfo("$table")'))
        if (one['hidden'] == 0) one['name'],
    };
    if (kinds.length != 1 ||
        kinds.single['type'] != 'table' ||
        kinds.single['wr'] != 0 ||
        !held.containsAll(columns)) {
      throw const MovingFileRefused(.other);
    }
  }

  /// The rows of a table, each value as text, an absent one as an empty text.
  List<Map<String, String>> _of((String, List<String>) table) {
    final (name, columns) = table;
    final texts = [
      for (final column in columns)
        'substr(CAST("$column" AS TEXT), 1, $_longestText)',
    ].join(', ');
    final statement = _database.prepare('SELECT $texts FROM "$name"');
    try {
      final found = <Map<String, String>>[];
      final cursor = statement.selectCursor();
      while (cursor.moveNext()) {
        if (_elapsed() > _limits.time) {
          throw const MovingFileRefused(.tooSlow);
        }
        final row = {
          for (final (at, column) in columns.indexed)
            column: cursor.current.columnAt(at) as String? ?? '',
        };
        for (final text in row.values) {
          _letters += text.length;
        }
        if (++_read > _limits.rows || _letters > _limits.letters) {
          throw const MovingFileRefused(.tooLarge);
        }
        found.add(row);
      }
      return found;
    } finally {
      statement.close();
    }
  }
}
