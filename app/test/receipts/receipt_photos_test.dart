import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:expense_manager/receipts/receipt_photos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';

final class _Vault implements KeyVault {
  Uint8List key = Uint8List.fromList(List.generate(keyLength, (at) => at));

  bool isLocked = false;

  @override
  Future<KeyReading> read() async =>
      isLocked ? const KeyUnreadable() : KeyFound(key);

  @override
  Future<void> write(Uint8List key) async => this.key = key;
}

/// The photos of the receipts on the disk (`CAP-007` acceptance 8,
/// docs/spec/06-architecture.md §5.2).
void main() {
  late Directory folder;
  late Store store;
  late _Vault vault;
  late ReceiptPhotos photos;
  // As a photo begins.
  final photo = Uint8List.fromList([
    0xff, 0xd8, 0xff, 0xe0, 0, 0x10, ...'JFIF'.codeUnits, //
    ...List.generate(5000, (at) => at * 7 % 256),
  ]);

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('photos');
    vault = _Vault();
    store = memoryStore();
    addTearDown(() async {
      await store.close();
      folder.deleteSync(recursive: true);
    });
    await fillOwner(store);
    photos = ReceiptPhotos(
      folder: Directory('${folder.path}/photos'),
      vault: vault,
      receipts: store.receipts,
      change: testChange,
    );
  });

  List<File> files() =>
      Directory('${folder.path}/photos').listSync().whereType<File>().toList();

  Future<ReceiptPhoto> begun() async =>
      (await store.receipts.read(await photos.begin(photo)))!.photo!;

  test('a photo comes back as it was, and only through the app', () async {
    final kept = await begun();
    expect(await photos.open(kept), photo);
    final onDisk = files().single.readAsBytesSync();
    expect(kept.size, onDisk.length);
    String text(List<int> bytes) => String.fromCharCodes(bytes);
    expect(text(onDisk), isNot(contains('JFIF')));
    expect(onDisk.sublist(0, 3), isNot([0xff, 0xd8, 0xff]));
    expect(text(onDisk), isNot(contains(text(photo.sublist(100, 116)))));
  });

  test('a large PDF is sealed and opened away from the screen', () async {
    final large = Uint8List(6 * 1024 * 1024)..setAll(0, '%PDF-1.4'.codeUnits);
    var longest = Duration.zero;
    final since = Stopwatch()..start();
    final beat = Timer.periodic(const Duration(milliseconds: 1), (_) {
      if (since.elapsed > longest) longest = since.elapsed;
      since.reset();
    });
    final kept = await store.receipts.read(await photos.begin(large));
    expect(await photos.open(kept!.photo!), large);
    beat.cancel();
    expect(kept.photo!.sha256, '${sha256.convert(large)}');
    expect(longest, lessThan(const Duration(milliseconds: 120)));
  });

  test('the same photo is never sealed alike', () async {
    await begun();
    await begun();
    final [one, two] = [for (final it in files()) it.readAsBytesSync()];
    expect(one, isNot(two));
  });

  test('a file that was changed, exchanged or is gone gives nothing', () async {
    final (one, two) = (await begun(), await begun());
    File at(ReceiptPhoto it) => File('${folder.path}/photos/${it.path}');
    // Each is sealed with its name.
    at(two).writeAsBytesSync(at(one).readAsBytesSync());
    expect(await photos.open(two), isNull);
    final bytes = at(one).readAsBytesSync()..[200] ^= 1;
    at(one).writeAsBytesSync(bytes);
    expect(await photos.open(one), isNull);
    at(one).writeAsBytesSync([1, 2, 3]);
    expect(await photos.open(one), isNull);
    at(one).deleteSync();
    expect(await photos.open(one), isNull);
  });

  test('another ledger does not open it', () async {
    final kept = await begun();
    vault.key = Uint8List(keyLength);
    expect(await photos.open(kept), isNull);
  });

  test('what no receipt names is deleted, and nothing else', () async {
    final kept = await begun();
    final gone = await photos.begin(photo);
    final path = await store.receipts.discard(gone, testChange());
    File('${folder.path}/photos/left.photo').writeAsBytesSync([1]);
    expect(files(), hasLength(3));
    // One that begins meanwhile is not taken for one that was left.
    final (_, late) = await (photos.tidy(), photos.begin(photo)).wait;
    expect(files(), hasLength(2));
    expect(files().map((it) => it.path), isNot(contains(endsWith(path!))));
    expect(await photos.open(kept), photo);
    expect((await store.receipts.read(late))!.photo, isNotNull);
  });

  test('a photo that is let go is deleted, once and twice', () async {
    final kept = await begun();
    await photos.drop(kept.path);
    await photos.drop(kept.path);
    await photos.drop(null);
    expect(files(), isEmpty);
  });

  test('a name from elsewhere leads to no other file', () async {
    final ledger = File('${folder.path}/ledger.db')..writeAsStringSync('it');
    await begun();
    for (final name in ['../ledger.db', ledger.path, '..', '', 'a/b.photo']) {
      await photos.drop(name);
      final other = (path: name, mime: 'image/jpeg', sha256: '', size: 0);
      expect(await photos.open(other), isNull);
    }
    expect(ledger.readAsStringSync(), 'it');
    expect(files(), hasLength(1));
  });

  test(
    'while the phone gives no key, a photo is not said to be gone',
    () async {
      final kept = await begun();
      vault.isLocked = true;
      await expectLater(photos.open(kept), throwsA(isA<PhotosLocked>()));
      await expectLater(photos.begin(photo), throwsA(isA<PhotosLocked>()));
      expect(files(), hasLength(1));
      vault.isLocked = false;
      expect(await photos.open(kept), photo);
    },
  );

  test('the photos of a ledger that was replaced wait with it', () async {
    await begun();
    File('${folder.path}/photos/left.photo').writeAsBytesSync([1]);
    final former = File('${folder.path}/ledger.replaced.1.db')
      ..writeAsBytesSync([1]);
    await photos.tidy();
    expect(files(), hasLength(2));
    former.deleteSync();
    await photos.tidy();
    expect(files(), hasLength(1));
  });

  test('a restore that ends while it looks keeps them too', () async {
    await begun();
    File('${folder.path}/photos/left.photo').writeAsBytesSync([1]);
    final tidying = photos.tidy();
    // The names were not read yet: this comes between the two.
    await Future<void>.value();
    File('${folder.path}/ledger.replaced.1.db').writeAsBytesSync([1]);
    await tidying;
    expect(files(), hasLength(2));
  });

  test('a draft that cannot be written leaves no file', () async {
    await store.close();
    await expectLater(photos.begin(photo), throwsA(anything));
    expect(files(), isEmpty);
    store = memoryStore();
  });
}
