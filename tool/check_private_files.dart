/// The repository is public. This refuses any file that could be a real
/// statement, database, receipt or signing key (06-architecture.md §10.1).
library;

import 'dart:io';

import 'check_platforms.dart'
    show gradleWrapperJar, projectFiles, readerLanguage;

/// The only folders that may hold images, spreadsheets and databases. What is
/// in a fixtures folder is invented.
final _allowed = [
  RegExp('^app/android/app/src/main/res/'),
  RegExp(r'^app/ios/Runner/Assets\.xcassets/'),
  RegExp('^(app|packages/[a-z]+)/test/(fixtures|goldens)/'),
];

const _documents = {
  'xls', 'xlsx', 'xlsm', 'ods', 'csv', 'tsv', 'numbers', 'ofx', 'qif', //
  'db', 'sqlite', 'sqlite3', 'mmbak', 'zip', 'pdf',
  'png', 'jpg', 'jpeg', 'heic', 'heif', 'webp', 'gif', 'bmp', 'tif', 'tiff',
};
const _secrets = {'jks', 'keystore', 'p12', 'pfx', 'pem', 'key'};

const _signatures = {
  'a zip or Excel file': [0x50, 0x4B, 0x03, 0x04],
  'an old Excel file': [0xD0, 0xCF, 0x11, 0xE0],
  'a database': [0x53, 0x51, 0x4C, 0x69, 0x74, 0x65, 0x20, 0x66],
  'a PDF': [0x25, 0x50, 0x44, 0x46, 0x2D],
  'a PNG image': [0x89, 0x50, 0x4E, 0x47],
  'a JPEG image': [0xFF, 0xD8, 0xFF],
  'a GIF image': [0x47, 0x49, 0x46, 0x38],
};

/// Every kind of file the repository holds. A new kind is added on purpose: a
/// list of what is refused would always miss one, and the repository is public.
final _known = [
  RegExp(r'^[\w./-]+\.(dart|md|yaml|py|kts|kt|gradle|swift|h|sh)$'),
  RegExp(
    r'^(pubspec\.lock|\.gitignore|app/\.metadata|'
    r'app/(ios|android)/\.gitignore)$',
  ),
  RegExp(r'^\.claude/push-batch$'),
  RegExp(r'^\.github/workflows/\w+\.yml$'),
  RegExp(r'^docs/[\w./-]+\.html$'),
  RegExp(
    '^tool/(check|setup|build_iphone|make_signing_key|start_on_emulator|'
    r'(android_permissions|built_engines|built_tables)\.txt)$',
  ),
  RegExp(r'^app/lib/l10n/\w+\.arb$'),
  RegExp(r'^app/licences/native_libraries\.txt$'),
  RegExp(r'^packages/drive_access/android/src/main/AndroidManifest\.xml$'),
  RegExp(
    r'^app/android/([\w./-]+\.(xml|properties)|gradlew(\.bat)?|\.gitignore)$',
  ),
  RegExp(
    r'^app/ios/[\w./ -]+(\.(plist|pbxproj|xcconfig|xcscheme|storyboard|json|'
    r'xcworkspacedata|xcsettings|entitlements)|/\.gitignore)$',
  ),
  RegExp(r'^packages/engines/data/(currencies\.(json|sha256)|LICENSE-CLDR)$'),
  RegExp(r'^packages/store/drift_schemas/drift_schema_v\d+\.json$'),
  RegExp(r'^packages/store/test/ledgers/v\d+\.sql$'),
  // By name: any other backup could be the user's own.
  RegExp(r'^app/test/backup/(version_\d+|by_python)\.backup$'),
];

/// Why [path] may not be committed, or null when it may. [bytes] is the start
/// of the file: a statement renamed to `notes.txt` is still a statement.
String? checkFile(String path, List<int> bytes) {
  final name = path.split('/').last.toLowerCase();
  final extension = name.contains('.') ? name.split('.').last : '';
  if (_secrets.contains(extension) || name == 'key.properties') {
    return '$path: a signing key or secret';
  }
  if (path == gradleWrapperJar || path == readerLanguage) return null;
  if (_allowed.any((folder) => folder.hasMatch(path))) return null;
  if (_documents.contains(extension)) {
    return '$path: .$extension files are allowed in the listed folders only';
  }
  for (final MapEntry(key: what, value: start) in _signatures.entries) {
    if (bytes.length >= start.length &&
        Iterable<int>.generate(start.length)
            .every((i) => bytes[i] == start[i])) {
      return '$path: this is $what under another name';
    }
  }
  if (!_known.any((kind) => kind.hasMatch(path))) {
    return '$path: a new kind of file. If it is meant to be public, add it to '
        'tool/check_private_files.dart';
  }
  return null;
}

void main() {
  final paths = projectFiles();
  if (paths.isEmpty) {
    stderr.writeln('check_private_files: git listed no file');
    exitCode = 1;
    return;
  }
  final problems = <String>[];
  for (final path in paths) {
    final file = File(path).openSync();
    final problem = checkFile(path, file.readSync(8));
    file.closeSync();
    if (problem != null) problems.add(problem);
  }
  problems.forEach(stderr.writeln);
  stdout.writeln(
    'check_private_files: ${problems.length} problem(s) in '
    '${paths.length} files',
  );
  if (problems.isNotEmpty) exitCode = 1;
}
