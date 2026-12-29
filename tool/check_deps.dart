/// Compares every `pubspec.yaml` with the table of 06-architecture.md §2, and
/// holds the boundary between the packages (§4).
library;

import 'dart:io';

const architecture = 'docs/spec/06-architecture.md';

/// The pubspec of the workspace, [root], and the one of each of its members.
List<String> pubspecPaths(String root) => [
  'pubspec.yaml',
  for (final member in RegExp(
    r'[^\s,\[\]-][^\s,\[\]]*',
  ).allMatches(_sections(root)['workspace']?[''] ?? ''))
    '${member[0]}/pubspec.yaml',
];

/// The packages of this repository. They have no version of their own.
const _own = {'engines', 'store', 'drive_access', 'expense_manager'};

/// The packages that come with Flutter, let through where Flutter is allowed.
const _flutterSdk = {'flutter', 'flutter_localizations', 'flutter_test'};

/// These may name anything that is in the table.
const _free = {'expense_manager', 'expense_manager_workspace'};

const newPackage = 'say in tool/check_deps.dart what it may depend on';

/// All the other packages may name, to run or to test.
const Map<String, Set<String>> _allowed = {
  'engines': {'decimal', 'intl', 'rrule', 'timezone', 'crypto', 'test'},
  'store': {
    'engines', 'drift', 'sqlite3', 'crypto', //
    'build_runner', 'drift_dev', 'test',
  },
  'drive_access': {'flutter'},
};

class Pins {
  new({required this.flutter, required this.dart, required this.packages});

  final String flutter;
  final String dart;
  final Map<String, String> packages;
}

/// Reads the pinned versions from the first table of [chapter].
Pins readPins(String chapter) {
  final rows = chapter
      .split('\n')
      .skipWhile((line) => !line.startsWith('| Part | Package and version'))
      .takeWhile((line) => line.startsWith('|'))
      .skip(2)
      .map((line) => line.split('|')[2]);
  String? flutter;
  String? dart;
  final packages = <String, String>{};
  for (final cell in rows) {
    for (final match in RegExp(
      r'([A-Za-z][A-Za-z0-9_ ]*?) (\d+\.\d+\.\d+)',
    ).allMatches(cell)) {
      final name = match[1]!.trim();
      final version = match[2]!;
      if (name == 'Flutter') {
        flutter = version;
      } else if (name == 'Dart') {
        dart = version;
      } else if (RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(name)) {
        packages[name] = version;
      }
    }
  }
  if (flutter == null || dart == null || packages.isEmpty) {
    throw const FormatException(
      'The table of pinned versions was not found in $architecture §2',
    );
  }
  return Pins(flutter: flutter, dart: dart, packages: packages);
}

/// The top-level sections of a pubspec: section, then name, then value. A value
/// spread over several lines is joined into one.
Map<String, Map<String, String>> _sections(String pubspec) {
  final sections = <String, Map<String, String>>{};
  var section = '';
  var name = '';
  for (final raw in pubspec.split('\n')) {
    final line = raw.replaceFirst(RegExp(r'(^|\s)#.*$'), '').trimRight();
    if (line.isEmpty) continue;
    final indent = line.length - line.trimLeft().length;
    final text = line.trim();
    final colon = text.indexOf(':');
    if (indent == 0) {
      section = colon < 0 ? text : text.substring(0, colon);
      sections[section] = {};
      name = '';
      if (colon >= 0) sections[section]![''] = text.substring(colon + 1).trim();
    } else if (indent == 2 && colon > 0) {
      name = text.substring(0, colon);
      sections[section]![name] = text.substring(colon + 1).trim();
    } else {
      sections[section]![name] = '${sections[section]![name] ?? ''} $text'
          .trim();
    }
  }
  return sections;
}

/// What was really installed, from `pubspec.lock`. It calls a package that only
/// `app` names "transitive", so every package is read.
Map<String, String> readLock(String lock) => {
  for (final match in RegExp(
    r'^  (\w+):\n    dependency: "?([\w ]+)"?\n(?:      .*\n|    (?!version).*\n)*'
    '    version: "(.+?)"',
    multiLine: true,
  ).allMatches(lock))
    match[1]!: match[2] == 'direct overridden' ? 'overridden' : match[3]!,
};

List<String> checkDeps({
  required Pins pins,
  required Map<String, String> pubspecs,
  required Map<String, String> locked,
  List<String> overrideFiles = const [],
}) {
  final problems = [
    for (final path in overrideFiles) '$path hides the real versions',
  ];
  locked.forEach((name, version) {
    final pinned = pins.packages[name];
    if (pinned != null && version != pinned) {
      problems.add('pubspec.lock: $name is $version, the table says $pinned');
    }
  });
  final used = <String>{};
  pubspecs.forEach((path, content) {
    final sections = _sections(content);
    final self = sections['name']?[''] ?? '';
    if (!_free.contains(self) && !_allowed.containsKey(self)) {
      problems.add('$path: $self is a new package: $newPackage');
    }
    final environment = sections['environment'] ?? {};
    if (environment['sdk'] != pins.dart) {
      problems.add('$path: sdk must be ${pins.dart}');
    }
    final needsFlutter = (sections['dependencies'] ?? {}).containsKey(
      'flutter',
    );
    if ((needsFlutter || environment.containsKey('flutter')) &&
        environment['flutter'] != pins.flutter) {
      problems.add('$path: flutter must be ${pins.flutter}');
    }
    for (final section in sections.keys) {
      if (section.startsWith('dependency_overrides')) {
        problems.add('$path: dependency_overrides hides the real version');
      }
    }
    for (final section in ['dependencies', 'dev_dependencies']) {
      (sections[section] ?? {}).forEach((name, value) {
        if (name.isEmpty) {
          if (value.isNotEmpty) {
            problems.add('$path: write $section one package per line');
          }
          return;
        }
        if (!(_allowed[self]?.contains(name) ?? true)) {
          problems.add('$path: $self may not depend on $name');
        } else if (_own.contains(name)) {
          if (value != 'any') problems.add('$path: $name must be "any"');
        } else if (_flutterSdk.contains(name)) {
          if (value != 'sdk: flutter') {
            problems.add('$path: $name must come from the Flutter SDK');
          }
        } else if (!pins.packages.containsKey(name)) {
          problems.add('$path: $name is not in the table of $architecture §2');
        } else {
          used.add(name);
          if (value != pins.packages[name]) {
            problems.add('$path: $name must be ${pins.packages[name]}');
          }
        }
      });
    }
  });
  for (final name in pins.packages.keys) {
    if (!used.contains(name)) {
      problems.add('$name is in the table and in no pubspec');
    }
  }
  return problems;
}

List<String> checkProject(String root) {
  final paths = pubspecPaths(File('$root/pubspec.yaml').readAsStringSync());
  return checkDeps(
    pins: readPins(File('$root/$architecture').readAsStringSync()),
    pubspecs: {
      for (final path in paths) path: File('$root/$path').readAsStringSync(),
    },
    locked: readLock(File('$root/pubspec.lock').readAsStringSync()),
    overrideFiles: [
      for (final path in paths)
        if (path.replaceFirst('pubspec.yaml', 'pubspec_overrides.yaml')
            case final file when File('$root/$file').existsSync())
          file,
    ],
  );
}

void main() {
  final problems = checkProject(Directory.current.path)
    ..forEach(stderr.writeln);
  stdout.writeln('check_deps: ${problems.length} problem(s)');
  if (problems.isNotEmpty) exitCode = 1;
}
