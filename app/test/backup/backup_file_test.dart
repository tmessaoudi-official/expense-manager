import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:expense_manager/backup/backup_file.dart';
import 'package:expense_manager/backup/backup_header.dart';
import 'package:expense_manager/backup/backup_refused.dart';
import 'package:expense_manager/backup/sealed_blocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';

/// The backup file (06-architecture.md §9).
const KeyCost _cheap = (memory: 64, passes: 1, lanes: 1);

/// The passphrase of the two files that are kept beside this test.
const _words = 'un café à Sfax';

Matcher _refused(BackupProblem problem) => throwsA(
  isA<BackupRefused>().having((it) => it.problem, 'problem', problem),
);

Uint8List _kept(String name) =>
    File('test/backup/$name.backup').readAsBytesSync();

/// [file] with another first line.
Uint8List _headed(
  Uint8List file,
  Map<String, Object?> Function(Map<String, Object?>) change,
) {
  final end = file.indexOf(0x0A);
  final line = jsonDecode(utf8.decode(file.sublist(0, end)));
  return Uint8List.fromList([
    ...utf8.encode(jsonEncode(change(line as Map<String, Object?>))),
    ...file.sublist(end),
  ]);
}

const Backup _none = (
  rows: (version: 5, tables: <String, Uint8List>{}),
  madeAt: null,
);

void main() {
  final key = SecretKeyData(List.generate(32, (i) => i));
  // Three blocks, the last one shorter.
  final header = BackupHeader.fresh(cost: _cheap, block: 1024);
  final content = Uint8List.fromList(List.generate(2500, (i) => i % 251));
  final sealed = sealBlocks(content, key: key, header: header);
  final start = header.bytes.length;
  const whole = 24 + 1024 + 16;

  Uint8List opened(List<int> file) {
    final bytes = Uint8List.fromList(file);
    return openBlocks(bytes, key: key, header: BackupHeader.read(bytes));
  }

  List<int> block(int index) => sealed.sublist(
    start + index * whole,
    index == 2 ? sealed.length : start + (index + 1) * whole,
  );

  group('a ledger', () {
    test('goes into a file and comes back into a new one', () async {
      final store = memoryStore();
      final other = memoryStore();
      addTearDown(store.close);
      addTearDown(other.close);
      await fillLedger(store);
      final rows = (await store.backup.read(testChange())).rows!;
      final heard = <double>[];
      final file = await writeBackup(
        (rows: rows, madeAt: testNow),
        _words,
        cost: _cheap,
        onProgress: heard.add,
      );
      // Sealed, then opened again.
      expect(heard, [0.5, 1]);
      final (rows: read, :madeAt) = await readBackup(file, _words);
      // The same instant, wherever the phone was.
      expect(madeAt, testNow.toUtc());
      expect(read.version, rows.version);
      expect(read.tables, rows.tables);
      expect(await other.backup.fill(read), isEmpty);
      Future<Map<String, Object>> balances(Store store) async => {
        for (final held in await store.accounts.watchBalances(testDay).first)
          held.account.name: '${held.balance}',
      };
      expect(await balances(other), await balances(store));
      expect(await balances(other), isNotEmpty);
    });

    test('is not readable in the file', () async {
      final store = memoryStore();
      addTearDown(store.close);
      await fillLedger(store);
      final rows = (await store.backup.read(testChange())).rows!;
      final file = await writeBackup(
        (rows: rows, madeAt: testNow),
        _words,
        cost: _cheap,
      );
      final text = latin1.decode(file);
      for (final word in ['rows/', 'jsonl', 'transaction', 'PK\x03\x04']) {
        expect(
          latin1.decode(pack((rows: rows, madeAt: testNow))),
          contains(word),
        );
        expect(text, isNot(contains(word)));
      }
    });

    test('needs a passphrase', () {
      expect(() => writeBackup(_none, ''), throwsArgumentError);
    });
  });

  group('a file that was made', () {
    // Never made again: it stands for the backup of someone who comes back
    // years later. When the tables change, the store needs a step for it.
    for (final (name, what) in [
      ('version_5', 'by the app when backups began'),
      ('by_python', 'by another program, tools/backup_file.py'),
    ]) {
      test('$what still opens, and still fills a ledger', () async {
        final (:rows, :madeAt) = await readBackup(_kept(name), _words);
        // They are of before it was written down.
        expect(madeAt, isNull);
        expect(rows.tables.keys.toSet(), BackupRepository.carriedAt(5));
        final store = memoryStore();
        addTearDown(store.close);
        expect(await store.backup.fill(rows), isEmpty);
        expect([
          for (final one in await store.accounts.watch().first) one.name,
        ], isNotEmpty);
        await expectLater(
          readBackup(_kept(name), 'un cafe à Sfax'),
          _refused(.doesNotOpen),
        );
      });
    }

    test('asks for the cost it was made with', () {
      expect(BackupHeader.read(_kept('version_5')).cost, usualCost);
      expect(usualCost, (memory: 19456, passes: 2, lanes: 1));
    });
  });

  test('Argon2id gives the key of RFC 9106 §5.3', () async {
    final key =
        await const DartArgon2id(
          memory: 32,
          iterations: 3,
          parallelism: 4,
          hashLength: 32,
        ).deriveKey(
          secretKey: SecretKeyData(List.filled(32, 1)),
          nonce: List.filled(16, 2),
          optionalSecret: List.filled(8, 3),
          associatedData: List.filled(12, 4),
        );
    expect(
      [
        for (final byte in await key.extractBytes())
          byte.toRadixString(16).padLeft(2, '0'),
      ].join(),
      '0d640df58d78766c08c037a34a8b53c9d01ef0452d75b65eb52520e96b01e659',
    );
  });

  group('the blocks', () {
    test('give back every length', () {
      for (final length in [0, 1, 1023, 1024, 1025, 2048, 2500]) {
        final some = Uint8List.sublistView(content, 0, length);
        expect(opened(sealBlocks(some, key: key, header: header)), some);
      }
    });

    test('never share a nonce, nor do two files', () {
      final again = sealBlocks(content, key: key, header: header);
      final nonces = {
        for (final file in [sealed, again])
          for (var i = 0; i < 3; i++)
            base64Encode(
              file.sublist(start + i * whole, start + i * whole + 24),
            ),
      };
      expect(nonces, hasLength(6));
      expect(
        BackupHeader.fresh().salt,
        isNot(orderedEquals(BackupHeader.fresh().salt)),
      );
    });

    for (final (what, problem, file) in <(String, BackupProblem, List<int>)>[
      ('changed places', .doesNotOpen, [...block(1), ...block(0), ...block(2)]),
      (
        'changed places further on',
        .damaged,
        [...block(0), ...block(2), ...block(1)],
      ),
      (
        'one is there twice',
        .damaged,
        [...block(0), ...block(1), ...block(1), ...block(2)],
      ),
      ('one is left out', .damaged, [...block(0), ...block(2)]),
      ('the last is cut off', .damaged, [...block(0), ...block(1)]),
      (
        'the last is cut short',
        .damaged,
        [...block(0), ...block(1), ...block(2).take(100)],
      ),
      (
        'nearly nothing is left of the last',
        .damaged,
        [...block(0), ...block(1), ...block(2).take(39)],
      ),
      (
        'something follows',
        .damaged,
        [...block(0), ...block(1), ...block(2), 0],
      ),
      ('all are gone', .doesNotOpen, []),
    ]) {
      test('are refused when $what', () {
        expect(() => opened([...header.bytes, ...file]), _refused(problem));
      });
    }

    test('are refused when any one byte changed', () {
      for (var at = start; at < sealed.length; at += 97) {
        final file = Uint8List.fromList(sealed)..[at] ^= 1;
        expect(
          () => opened(file),
          _refused(at < start + whole ? .doesNotOpen : .damaged),
          reason: '$at',
        );
      }
    });

    test('are refused with another key, or under the header of another '
        'file', () {
      expect(
        () => openBlocks(
          sealed,
          key: SecretKeyData(List.filled(32, 9)),
          header: header,
        ),
        _refused(.doesNotOpen),
      );
      final other = BackupHeader.fresh(cost: _cheap, block: 1024);
      expect(
        () => opened([...other.bytes, ...sealed.skip(start)]),
        _refused(.doesNotOpen),
      );
    });
  });

  group('the header', () {
    Map<String, Object?> keyed(
      Map<String, Object?> line,
      String of,
      Object? to,
    ) => {
      ...line,
      'key': {...line['key']! as Map<String, Object?>, of: to},
    };

    for (final (what, problem, change)
        in <
          (
            String,
            BackupProblem,
            Map<String, Object?> Function(Map<String, Object?>),
          )
        >[
          ('is of another app', .notABackup, (it) => {...it, 'format': 'x'}),
          ('is newer', .newer, (it) => {...it, 'version': 2}),
          ('has photos', .newer, (it) => {...it, 'photos': true}),
          ('is older than the first', .damaged, (it) => {...it, 'version': 0}),
          (
            'asks for all the memory of a phone',
            .damaged,
            (it) => keyed(it, 'memory_kib', 4 * 1024 * 1024),
          ),
          ('asks for no memory', .damaged, (it) => keyed(it, 'memory_kib', 7)),
          ('asks for hours', .damaged, (it) => keyed(it, 'passes', 1000)),
          ('asks for no pass', .damaged, (it) => keyed(it, 'passes', 0)),
          (
            'asks for many lanes',
            .damaged,
            (it) => keyed(keyed(it, 'memory_kib', 1024), 'lanes', 64),
          ),
          ('has a short salt', .damaged, (it) => keyed(it, 'salt', 'AAAA')),
          ('has no salt', .damaged, (it) => keyed(it, 'salt', '?')),
          (
            'has another key function',
            .damaged,
            (it) => keyed(it, 'function', 'md5'),
          ),
          ('has blocks of nothing', .damaged, (it) => {...it, 'block': 0}),
          ('has endless blocks', .damaged, (it) => {...it, 'block': 1 << 40}),
          ('has another cipher', .damaged, (it) => {...it, 'cipher': 'none'}),
        ]) {
      test('is refused before any work when it $what', () {
        expect(
          () => BackupHeader.read(_headed(sealed, change)),
          _refused(problem),
        );
      });
    }

    test('is refused by the blocks when it only looks right', () async {
      final file = await writeBackup(_none, _words, cost: _cheap);
      // The same words in another order: the key is the same.
      final turned = _headed(file, (it) => {'photos': false, ...it});
      expect(BackupHeader.read(turned).salt, BackupHeader.read(file).salt);
      await expectLater(readBackup(turned, _words), _refused(.doesNotOpen));
    });

    test('of what is no backup at all is none', () {
      for (final file in [
        <int>[],
        [0x0A],
        utf8.encode('Date;Montant\n24/12/2026;-3,00\n'),
        utf8.encode('[]\n'),
        [0xFF, 0xFE, 0x0A],
        List.filled(5000, 0x41),
      ]) {
        expect(
          () => BackupHeader.read(Uint8List.fromList(file)),
          _refused(.notABackup),
        );
      }
    });
  });

  test('what is inside and no backup ever held is refused', () {
    expect(unpack(pack(_none)).rows.version, 5);
    expect(() => unpack(Uint8List(0)), _refused(.damaged));
    expect(
      () => unpack(
        pack((
          rows: (version: 5, tables: {'../ledger': Uint8List(1)}),
          madeAt: null,
        )),
      ),
      _refused(.damaged),
    );
  });
}
