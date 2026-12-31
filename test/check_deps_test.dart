import 'dart:io';

import 'package:test/test.dart';

import '../tool/check_deps.dart';

const _table = '''
| Part | Package and version | Use | Resolved |
|---|---|---|---|
| Toolchain | Flutter 3.50.3, Dart 3.14.3 | | ✓ |
| Android build | Gradle 9.5.0, Kotlin 2.4.20 | | - |
| Database | drift 2.36.0, sqlite3 3.9.3 | Tables | ✓ |
| Receipts | image 4.13.1, tesseract_ocr 0.6.0 (Android candidate) | | ✓ |
''';

const _engines = '''
name: engines
environment:
  sdk: 3.14.3
''';

const _app = '''
name: expense_manager
environment:
  sdk: 3.14.3
  flutter: 3.50.3
dependencies:
  drift: 2.36.0
  engines: any
  flutter:
    sdk: flutter
  image: 4.13.1
  sqlite3: 3.9.3
  tesseract_ocr: 0.6.0
''';

List<String> _check({
  String app = _app,
  String engines = _engines,
  Map<String, String> locked = const {},
  List<String> overrideFiles = const [],
}) => checkDeps(
  pins: readPins(_table),
  locked: locked,
  overrideFiles: overrideFiles,
  pubspecs: {'app/pubspec.yaml': app, 'packages/engines/pubspec.yaml': engines},
);

void main() {
  test('reads the packages of the table, and leaves the toolchain apart', () {
    final pins = readPins(_table);
    expect(pins.packages, {
      'drift': '2.36.0',
      'sqlite3': '3.9.3',
      'image': '4.13.1',
      'tesseract_ocr': '0.6.0',
    });
    expect(pins.flutter, '3.50.3');
    expect(pins.dart, '3.14.3');
  });

  test('accepts pubspecs that match the table', () {
    expect(_check(), isEmpty);
  });

  test('refuses a package outside the table', () {
    expect(
      _check(app: '$_app  dio: 5.0.0\n'),
      contains(contains('dio is not in the table')),
    );
  });

  test('refuses another version, a caret, a range and no version', () {
    for (final bad in ['2.35.0', '^2.36.0', '">=2.36.0 <3.0.0"', 'any', '']) {
      expect(
        _check(app: _app.replaceFirst('drift: 2.36.0', 'drift: $bad')),
        contains(contains('drift must be 2.36.0')),
        reason: bad,
      );
    }
  });

  test('refuses a package taken from git, a path or another host', () {
    for (final source in ['git: https://x.test/a', 'path: ../a', 'hosted: x']) {
      expect(
        _check(app: _app.replaceFirst('drift: 2.36.0', 'drift:\n    $source')),
        contains(contains('drift must be 2.36.0')),
        reason: source,
      );
    }
  });

  test('refuses a pin of the table that nothing uses', () {
    expect(
      _check(app: _app.replaceFirst('  image: 4.13.1\n', '')),
      contains(contains('image is in the table and in no pubspec')),
    );
  });

  test('refuses another Dart or Flutter version, or a range', () {
    expect(
      _check(app: _app.replaceFirst('sdk: 3.14.3', 'sdk: ^3.14.3')),
      contains(contains('sdk must be 3.14.3')),
    );
    expect(
      _check(app: _app.replaceFirst('flutter: 3.50.3', 'flutter: 3.50.2')),
      contains(contains('flutter must be 3.50.3')),
    );
    expect(
      _check(engines: 'name: engines\n'),
      contains(contains('sdk must be 3.14.3')),
    );
  });

  test('refuses an override, which would hide a different version', () {
    expect(
      _check(app: '${_app}dependency_overrides:\n  drift: 2.36.0\n'),
      contains(contains('dependency_overrides')),
    );
  });

  test('keeps Flutter, the database and the network out of engines', () {
    for (final banned in [
      'drift: 2.36.0',
      'image: 4.13.1',
      'flutter:\n    sdk: flutter',
    ]) {
      for (final section in ['dependencies', 'dev_dependencies']) {
        expect(
          _check(engines: '$_engines$section:\n  $banned\n'),
          contains(contains('engines may not depend on')),
          reason: '$section $banned',
        );
      }
    }
  });

  test('refuses a file of overrides beside a pubspec', () {
    expect(
      _check(overrideFiles: ['pubspec_overrides.yaml']),
      contains(contains('pubspec_overrides.yaml hides')),
    );
  });

  test('refuses an installed version that is not the pinned one', () {
    String lock(String kind, String version) =>
        '''
packages:
  drift:
    dependency: $kind
    description:
      name: drift
      url: "https://pub.dev"
    source: hosted
    version: "$version"
''';
    expect(_check(locked: readLock(lock('"direct main"', '2.36.0'))), isEmpty);
    for (final (kind, version) in [
      ('"direct main"', '2.35.0'),
      ('"direct overridden"', '2.36.0'),
    ]) {
      expect(
        _check(locked: readLock(lock(kind, version))),
        contains(contains('pubspec.lock: drift is')),
        reason: '$kind $version',
      );
    }
  });

  test('reads every pinned package from the real lock file', () {
    final pins = readPins(File(architecture).readAsStringSync());
    final locked = readLock(File('pubspec.lock').readAsStringSync());
    // rrule is pinned for a package that no pubspec names before ENG-008.
    expect(pins.packages.keys.toSet().difference(locked.keys.toSet()), isEmpty);
  });

  test('keeps the app out of store', () {
    expect(
      checkDeps(
        pins: readPins(_table),
        locked: const {},
        pubspecs: {
          'app/pubspec.yaml': _app,
          'packages/store/pubspec.yaml':
              'name: store\nenvironment:\n  sdk: 3.14.3\n'
              'dependencies:\n  expense_manager: any\n',
        },
      ),
      contains(contains('store may not depend on expense_manager')),
    );
  });

  test('reads the members of the workspace from its own list', () {
    const root = 'environment:\n  flutter: 3.50.3\n';
    const members = ['pubspec.yaml', 'app/pubspec.yaml', 'x/y/pubspec.yaml'];
    expect(pubspecPaths('${root}workspace:\n  - app\n  - x/y\n'), members);
    expect(pubspecPaths('${root}workspace: [app, x/y]\n'), members);
  });

  test('the way to Google Drive depends on Flutter only', () {
    List<String> check(String more) => checkDeps(
      pins: readPins(_table),
      locked: const {},
      pubspecs: {
        'app/pubspec.yaml': _app,
        'packages/drive_access/pubspec.yaml':
            '''
name: drive_access
environment:
  sdk: 3.14.3
  flutter: 3.50.3
dependencies:
  flutter:
    sdk: flutter
$more
''',
      },
    );
    expect(check(''), isEmpty);
    expect(check('  drift: 2.36.0'), hasLength(1));
    expect(check('  engines: any'), hasLength(1));
  });

  test('refuses a package that nobody said what it may depend on', () {
    expect(
      checkDeps(
        pins: readPins(_table),
        locked: const {},
        pubspecs: {
          'app/pubspec.yaml': _app,
          'packages/extra/pubspec.yaml':
              'name: extra\nenvironment:\n  sdk: 3.14.3\n',
        },
      ),
      ['packages/extra/pubspec.yaml: extra is a new package: $newPackage'],
    );
  });

  test('refuses a package of this repository with a version', () {
    expect(_check(app: _app.replaceFirst('engines: any', 'engines: 1.0.0')), [
      'app/pubspec.yaml: engines must be "any"',
    ]);
  });

  test('fails loudly when the table cannot be found', () {
    expect(() => readPins('no table here'), throwsFormatException);
  });

  test('the real project passes', () {
    expect(checkProject(Directory.current.path), isEmpty);
  });
}
