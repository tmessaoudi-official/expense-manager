import 'dart:io';

import 'package:engines/engines.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

const _tables = '''
CREATE TABLE ASSETS (ID INTEGER PRIMARY KEY, uid TEXT, NIC_NAME varchar,
  currencyUid TEXT, groupUid TEXT, ZDATA varchar);
CREATE TABLE ASSETGROUP (uid TEXT, TYPE INTEGER);
CREATE TABLE ZCATEGORY (uid TEXT, NAME varchar, pUid TEXT);
CREATE TABLE CURRENCY (uid varchar, ISO varchar);
CREATE TABLE INOUTCOME (AID INTEGER PRIMARY KEY, uid TEXT, IS_DEL INTEGER,
  DO_TYPE VARCHAR, WDATE VARCHAR, assetUid TEXT, AMOUNT_ACCOUNT REAL,
  IN_ZMONEY VARCHAR, currencyUid TEXT, ctgUid TEXT, txUidTrans TEXT,
  ZCONTENT VARCHAR, ZDATA VARCHAR);
CREATE TABLE REPEATTRANSACTION (uid TEXT, IS_DEL INTEGER, DO_TYPE INTEGER,
  REPEAT_TYPE INTEGER, NEXT_DATE INTEGER, assetUid TEXT, toAssetUid TEXT,
  AMOUNT_SUB REAL, ctgUid TEXT, PAYEE VARCHAR, MEMO VARCHAR);
INSERT INTO CURRENCY VALUES ('EUR_EUR', 'EUR'), ('EUR_TND', 'TND');
INSERT INTO ASSETGROUP VALUES ('1', 1), ('11', 11), ('4', 4);
INSERT INTO ASSETS (uid, NIC_NAME, currencyUid, groupUid, ZDATA) VALUES
  ('a', ' Courant ', 'EUR_EUR', '1', NULL),
  ('b', 'Poche', 'EUR_TND', '11', '1'),
  ('c', 'Livret', 'NONE', '9', '0');
INSERT INTO ZCATEGORY VALUES ('1', 'Food', '0'), ('2', 'Lunch', '1');
''';

void _insert(
  Database file, {
  String? uid = 'r',
  Object? deleted = 0,
  Object? kind = '1',
  String? day = '2026-03-01',
  String? account = 'a',
  Object? amount = 12.3,
  String? typed = '12.3',
  String? currency = 'EUR_EUR',
  String? category = '2',
  String? pair,
  Object? text = 'Pain',
  Object? memo,
}) => file.execute(
  'INSERT INTO INOUTCOME (uid, IS_DEL, DO_TYPE, WDATE, assetUid, '
  'AMOUNT_ACCOUNT, IN_ZMONEY, currencyUid, ctgUid, txUidTrans, ZCONTENT, '
  'ZDATA) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
  [
    uid, deleted, kind, day, account, amount, typed, currency, category, //
    pair, text, memo,
  ],
);

Duration Function() _clock() {
  final clock = Stopwatch()..start();
  return () => clock.elapsed;
}

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('moving'));
  tearDown(() => folder.deleteSync(recursive: true));

  String made(void Function(Database file) fill, {String tables = _tables}) {
    final path = '${folder.path}/été 100%?#.mmbak';
    final file = sqlite3.open(path)..execute(tables);
    fill(file);
    file.close();
    return path;
  }

  Future<FormerLedger> read(void Function(Database file) fill) =>
      readMoneyManagerFile(made(fill), elapsed: _clock());

  Matcher refused(MovingFileFault fault) => throwsA(
    isA<MovingFileRefused>().having((one) => one.fault, 'fault', fault),
  );

  test('the accounts, with their currency and their kind', () async {
    final found = await read((_) {});
    expect(
      [
        for (final one in found.accounts)
          (one.id, one.name, one.currencyCode, one.kind.name, one.isClosed),
      ],
      [
        ('a', 'Courant', 'EUR', 'current', false),
        ('b', 'Poche', 'TND', 'cash', true),
        ('c', 'Livret', '', 'savings', false),
      ],
    );
    expect(found.categories.first.parentId, isNull);
    expect(found.categories.last.parentId, '1');
  });

  test('no two rows share an identifier, whatever the file says', () async {
    final found = await read((file) {
      for (final uid in ['r', 'r', 'r#1', null, null]) {
        _insert(file, uid: uid);
      }
    });
    expect({for (final one in found.rows) one.id}, hasLength(5));
  });

  test(
    'a row that is neither there nor deleted is told, not dropped',
    () async {
      final found = await read((file) {
        _insert(file, uid: 'there');
        _insert(file, uid: 'gone', deleted: 1);
        _insert(file, uid: 'odd', deleted: 2);
      });
      expect(
        {for (final one in found.rows) one.id: one.kind},
        {'there': FormerKind.expense, 'odd': null},
      );
    },
  );

  test('a row keeps what it says', () async {
    final found = await read(
      (file) => _insert(file, pair: '', text: ' Pain ', memo: 'de mie'),
    );
    final row = found.rows.single;
    expect(row.id, 'r');
    expect(row.kind, FormerKind.expense);
    expect(row.day, '2026-03-01');
    expect(row.accountId, 'a');
    expect(row.amount, '12.3');
    expect(row.typed, '12.3');
    expect(row.typedCurrencyCode, 'EUR');
    expect(row.categoryId, '2');
    expect(row.pairId, isNull);
    expect(row.text, 'Pain');
    expect(row.memo, 'de mie');
  });

  test('each kind, and a balance that was typed', () async {
    final found = await read((file) {
      for (final (at, (kind, category)) in const [
        ('0', '2'), ('1', '2'), ('3', null), ('4', null), ('7', null), //
        ('8', null), ('0', '-4'), ('1', '-4'), ('5', '2'), (null, '2'),
      ].indexed) {
        _insert(file, uid: 'r$at', kind: kind, category: category);
      }
    });
    expect(
      [for (final one in found.rows) one.kind?.name],
      [
        'income', 'expense', 'movedOut', 'movedIn', 'raised', 'lowered', //
        'raised', 'lowered', null, null,
      ],
    );
  });

  test('a row that was deleted is not there', () async {
    final found = await read((file) {
      _insert(file, uid: 'gone', deleted: 1);
      _insert(file, uid: 'kept', deleted: null);
    });
    expect(found.rows.single.id, 'kept');
  });

  test('two rows never share an identifier', () async {
    final found = await read((file) {
      for (final uid in ['r', 'r', null, '']) {
        _insert(file, uid: uid);
      }
    });
    expect({for (final one in found.rows) one.id}, hasLength(4));
  });

  test('an amount is as the file holds it, to the last figure', () async {
    final found = await read((file) {
      for (final (at, amount) in [0.1, 1234567.89, 1055.029, 7].indexed) {
        _insert(file, uid: 'r$at', amount: amount);
      }
    });
    expect(
      [for (final one in found.rows) one.amount],
      ['0.1', '1234567.89', '1055.029', '7.0'],
    );
  });

  test('a value of another kind is one that cannot be read', () async {
    final found = await read(
      (file) => _insert(file, amount: 'abc', day: null, text: 12),
    );
    expect(found.rows.single.text, '12');
    final reading = readFormer(found, today: Day(2026, 12, 31));
    expect(reading.leftOut.single.reason, LeftOutReason.badAmount);
  });

  test('the repeating entries', () async {
    final midnight = DateTime(2027, 1, 15).millisecondsSinceEpoch;
    const hour = Duration.millisecondsPerHour;
    final found = await read((file) {
      for (final (at, (next, type, deleted)) in [
        (midnight, 1, 0),
        // Another zone's midnight.
        (midnight - hour, 17, 0),
        (midnight + hour, 3, null),
        (midnight, 1, 1),
      ].indexed) {
        file.execute(
          'INSERT INTO REPEATTRANSACTION VALUES '
          "(?, ?, 1, ?, ?, 'a', '', 9.99, '2', 'Abonnement', NULL)",
          ['p$at', deleted, type, next],
        );
      }
    });
    expect(
      [for (final one in found.repeats) (one.id, one.next, one.pace?.name)],
      [
        ('p0', '2027-01-15', 'monthly'),
        ('p1', '2027-01-15', 'yearly'),
        ('p2', '2027-01-15', null),
      ],
    );
    expect(found.repeats.first.toAccountId, isNull);
    expect(found.repeats.first.amount, '9.99');
  });

  group('refused', () {
    test('what is no database', () async {
      final path = '${folder.path}/photo.mmbak';
      File(path).writeAsStringSync('this is a letter\n' * 200);
      await expectLater(
        readMoneyManagerFile(path, elapsed: _clock()),
        refused(.other),
      );
      File(path).writeAsBytesSync(const []);
      await expectLater(
        readMoneyManagerFile(path, elapsed: _clock()),
        refused(.other),
      );
    });

    test('a database of something else', () async {
      final path = made((_) {}, tables: 'CREATE TABLE notes (text TEXT);');
      await expectLater(
        readMoneyManagerFile(path, elapsed: _clock()),
        refused(.other),
      );
    });

    test('a view or a computed column in place of a table', () async {
      await expectLater(
        read(
          (file) => file
            ..execute('ALTER TABLE ZCATEGORY RENAME TO Z')
            ..execute('CREATE VIEW ZCATEGORY AS SELECT * FROM Z'),
        ),
        refused(.other),
      );
      File('${folder.path}/été 100%?#.mmbak').deleteSync();
      await expectLater(
        read(
          (file) => file
            ..execute('DROP TABLE ASSETGROUP')
            ..execute(
              'CREATE TABLE ASSETGROUP (uid TEXT, TYPE INTEGER AS (1) VIRTUAL)',
            ),
        ),
        refused(.other),
      );
    });

    test('a view that a table of the file calls a table', () async {
      await expectLater(
        read(
          (file) => file
            ..execute('ALTER TABLE ZCATEGORY RENAME TO Z')
            ..execute('CREATE VIEW ZCATEGORY AS SELECT * FROM Z')
            ..execute('CREATE TABLE pragma_table_list (schema, name, type, wr)')
            ..execute(
              'INSERT INTO pragma_table_list '
              "SELECT 'main', name, 'table', 0 FROM sqlite_schema",
            ),
        ),
        refused(.other),
      );
    });

    test('a file that was cut', () async {
      final path = made((file) {
        for (var i = 0; i < 2000; i++) {
          _insert(file, uid: 'r$i');
        }
      });
      final bytes = File(path).readAsBytesSync();
      File(path).writeAsBytesSync(bytes.sublist(0, bytes.length ~/ 2));
      await expectLater(
        readMoneyManagerFile(path, elapsed: _clock()),
        refused(.broken),
      );
    });

    test('one that is too large, holds too much, or takes too long', () async {
      final path = made((file) {
        for (var i = 0; i < 50; i++) {
          _insert(file, uid: 'r$i', text: 'x' * 3000);
        }
      });
      MovingFileLimits limits({
        int bytes = 1 << 30,
        int rows = 1000,
        int letters = 1 << 30,
        Duration time = const Duration(minutes: 1),
      }) => (bytes: bytes, rows: rows, letters: letters, time: time);
      Future<FormerLedger> read(MovingFileLimits limits) =>
          readMoneyManagerFile(path, elapsed: _clock(), limits: limits);

      final found = await read(limits());
      expect(found.rows.first.text, hasLength(2000));
      await expectLater(read(limits(bytes: 1000)), refused(.tooLarge));
      await expectLater(read(limits(rows: 40)), refused(.tooLarge));
      await expectLater(read(limits(letters: 50000)), refused(.tooLarge));
      await expectLater(read(limits(time: .zero)), refused(.tooSlow));
    });
  });

  test('the file is left as it was', () async {
    final path = made(_insert);
    final before = File(path).readAsBytesSync();
    await readMoneyManagerFile(path, elapsed: _clock());
    expect(File(path).readAsBytesSync(), before);
    expect(folder.listSync(), hasLength(1));
  });
}
