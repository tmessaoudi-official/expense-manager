import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:expense_manager/moving/former_files.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

/// The backup of another app is read from a copy, that is gone afterwards,
/// whatever happened.
void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('former'));
  tearDown(() => folder.deleteSync(recursive: true));

  Future<FormerFile> read(Stream<List<int>> pieces) =>
      readFormerFile('histoire.mmbak', pieces, folder: folder);

  Matcher refused(MovingFileFault fault) => throwsA(
    isA<MovingFileRefused>().having((one) => one.fault, 'fault', fault),
  );

  test('a backup is read, with its name and what it is known by', () async {
    final elsewhere = Directory.systemTemp.createTempSync('sample');
    addTearDown(() => elsewhere.deleteSync(recursive: true));
    final path = '${elsewhere.path}/one';
    writeMoneyManagerSample(path);

    final found = await read(File(path).openRead());

    expect(found.name, 'histoire.mmbak');
    expect(found.sha256, '${sha256.convert(File(path).readAsBytesSync())}');
    expect(found.ledger.rows.single.text, 'Pain');
    expect(folder.listSync(), isEmpty);
  });

  test('what is no backup is refused', () async {
    await expectLater(read(Stream.value('bonjour'.codeUnits)), refused(.other));
    await expectLater(read(const Stream.empty()), refused(.other));
    expect(folder.listSync(), isEmpty);
  });

  test('a film is not copied to its end', () async {
    final piece = List.filled(1024 * 1024, 7);
    var given = 0;
    Stream<List<int>> film() async* {
      for (; given < 1000; given++) {
        yield piece;
      }
    }

    await expectLater(read(film()), refused(.tooLarge));
    expect(given, lessThan(70));
    expect(folder.listSync(), isEmpty);
  });

  test('a file that the phone stops giving', () async {
    await expectLater(
      read(Stream.error(const FileSystemException('gone'))),
      throwsA(isA<FormerNotRead>()),
    );
    expect(folder.listSync(), isEmpty);
  });
}
