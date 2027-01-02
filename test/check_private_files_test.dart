import 'dart:convert';

import 'package:test/test.dart';

import '../tool/check_platforms.dart' show gradleWrapperJar, readerLanguage;
import '../tool/check_private_files.dart';

List<int> _text(String s) => utf8.encode(s);
final _zip = [0x50, 0x4B, 0x03, 0x04, 0, 0];
final _png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A];

void main() {
  test('refuses a statement, a database, a photo or a scan by its name', () {
    for (final name in [
      'export.xlsx',
      'docs/Export.XLS',
      'a.csv',
      'a.tsv',
      'a.ods',
      'money.mmbak',
      'ledger.sqlite',
      'ledger.db',
      'receipt.jpg',
      'receipt.HEIC',
      'scan.pdf',
      'app/lib/shot.png',
    ]) {
      expect(checkFile(name, _text('x')), isNotNull, reason: name);
    }
  });

  test('refuses the same files under another name, by their first bytes', () {
    expect(checkFile('notes.txt', _zip), isNotNull);
    expect(checkFile('notes', _png), isNotNull);
    expect(checkFile('a.md', _text('SQLite format 3\u0000')), isNotNull);
    expect(checkFile('a.md', _text('%PDF-1.7')), isNotNull);
    expect(checkFile('a.md', _text('GIF89a')), isNotNull);
    expect(checkFile('a.md', [0xD0, 0xCF, 0x11, 0xE0, 0xA1]), isNotNull);
    expect(checkFile('a.dart', [0xFF, 0xD8, 0xFF, 0xE0]), isNotNull);
  });

  test('accepts invented test files and the app icons', () {
    for (final name in [
      'packages/engines/test/fixtures/import/a.csv',
      'app/test/goldens/home.png',
      'app/android/app/src/main/res/mipmap-hdpi/ic_launcher.png',
      'app/ios/Runner/Assets.xcassets/AppIcon.appiconset/a.png',
    ]) {
      expect(checkFile(name, _png), isNull, reason: name);
    }
  });

  test('accepts the licences that ship with the app, and no other text', () {
    expect(
      checkFile('app/licences/native_libraries.txt', _text('MIT')),
      isNull,
    );
    expect(checkFile('app/licences/mine.txt', _text('MIT')), isNotNull);
    expect(checkFile('app/licences/native_libraries.txt', _zip), isNotNull);
  });

  test('accepts the backups the tests open, and no other', () {
    expect(checkFile('app/test/backup/version_5.backup', _text('{')), isNull);
    expect(checkFile('app/test/backup/by_python.backup', _text('{')), isNull);
    for (final name in [
      'app/test/backup/mine.backup',
      'app/test/fixtures.backup',
      'version_5.backup',
    ]) {
      expect(checkFile(name, _text('{')), isNotNull, reason: name);
    }
  });

  test('a folder that only looks like a listed one is refused', () {
    for (final name in [
      'test/fixtures.png',
      'docs/test/fixtures/a.csv',
      'samples/a.csv',
      'x/app/android/app/src/main/res/a.png',
    ]) {
      expect(checkFile(name, _png), isNotNull, reason: name);
    }
  });

  test('accepts code, text and the Gradle wrapper', () {
    expect(checkFile('app/lib/main.dart', _text('void main() {}')), isNull);
    expect(checkFile('docs/report.html', _text('<!doctype html>')), isNull);
    expect(checkFile(gradleWrapperJar, _zip), isNull);
    expect(checkFile(readerLanguage, const [0]), isNull);
    expect(
      checkFile(readerLanguage.replaceFirst('fra', 'eng'), const [0]),
      isNotNull,
    );
    expect(checkFile('docs/a.md', const []), isNull);
  });

  test('refuses a signing key', () {
    for (final name in ['a.jks', 'b.keystore', 'app/android/key.properties']) {
      expect(checkFile(name, _text('x')), isNotNull, reason: name);
    }
  });

  test('refuses every kind of file it does not know', () {
    for (final name in [
      'ledger.db-wal', 'export.csv.gz', 'releve.csv.bak', 'releve.qfx', //
      'releve.xml', 'releve_bnp.txt', 'photo.avif', 'IMG_0001', 'scan.dat',
      'export.json', 'packages/engines/data/export.json', 'docs/releve.txt',
      'tool/releve.txt', 'tool/releve', '.claude/releve.txt',
    ]) {
      expect(checkFile(name, _text('x')), isNotNull, reason: name);
    }
  });
}
