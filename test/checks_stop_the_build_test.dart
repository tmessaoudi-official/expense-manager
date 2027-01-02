@Timeout(Duration(minutes: 3))
library;

import 'dart:io';

import 'package:test/test.dart';

/// What each check must say about the broken copy below: one break for every
/// folder and every file it reads.
const _expected = {
  'check_apk': ['the system backup'],
  'check_deps': [
    'app/pubspec.yaml: dependency_overrides',
    'packages/store/pubspec_overrides.yaml',
    'drift is 0.0.1',
  ],
  'check_engine_code': [
    'packages/engines/lib/ui/bad.dart:1: floating point',
    'packages/store/lib/ui/bad.dart:1: floating point',
    'app/lib/ui/bad.dart:3: a calculation',
    'app/lib/web.dart:2: floating point',
  ],
  'check_network': [
    'app/lib/ui/bad.dart:2: HttpClient',
    'packages/engines/lib/ui/bad.dart:2: HttpClient',
    'packages/store/lib/ui/bad.dart:2: HttpClient',
    'sentry_flutter sends',
    'AndroidManifest.xml: sentry',
    'Info.plist: sentry',
  ],
  'check_one_currency': [
    'app/lib/ui/bad.dart:4: an amount',
    'packages/engines/lib/ui/bad.dart:4: an amount',
    'packages/store/lib/ui/bad.dart:4: an amount',
  ],
  'check_platforms': [
    'minSdk is 24',
    'gradle-wrapper.jar is not',
    'app/android/app/build.gradle: Gradle could read it',
  ],
  'check_private_files': ['tool/releve.txt: a new kind'],
  'check_store': ['database.g.dart was out of date', 'the tables changed'],
  'check_tables': [
    'member.week_start is missing',
    'payee_alias has no index',
    'transaction_tag may hold',
    'member is not strict',
    'goal is in tool/built_tables.txt',
  ],
  'check_texts': [
    'app_localizations_fr.dart is older',
    'app/lib/ui/bad.dart:5: "Bonjour"',
  ],
  'check_vectors': [
    'app/test/bad_test.dart: "skip"',
    'packages/engines/test/bad_test.dart: "skip"',
    'packages/store/test/bad_test.dart: "skip"',
    'test/bad_root_test.dart: "skip"',
    'app/test/../dart_test.yaml',
    'packages/engines/test/../dart_test.yaml',
    'packages/store/test/../dart_test.yaml',
    '\ntest/../dart_test.yaml',
  ],
};

const _code = '''
double rate = 3;
final client = HttpClient();
final shown = amount.minor / 100;
final sum = coffee.minor + taxi.minor;
final title = Text('Bonjour');
''';

/// Stand in for the slow tools: each one gives something else than what is
/// committed.
const _tools = {
  'aapt2': "echo \"package: name='a'\"",
  'flutter': 'echo "// new" >> lib/l10n/app_localizations_fr.dart',
  'dart': r'''
for last; do :; done
case "$last" in
  build) echo "// new" >> lib/src/database.g.dart ;;
  *) echo "{}" > "$last" ;;
esac''',
};

void main() {
  late Directory folder;

  setUp(() => folder = Directory.systemTemp.createTempSync('checks'));
  tearDown(() => folder.deleteSync(recursive: true));

  File at(String path) => File('${folder.path}/copy/$path');
  void write(String path, String text) => at(path)
    ..createSync(recursive: true)
    ..writeAsStringSync(text);
  void add(String path, String text) =>
      at(path).writeAsStringSync(text, mode: FileMode.append);
  void change(String path, Map<String, String> changes) {
    var text = at(path).readAsStringSync();
    changes.forEach((from, to) {
      expect(text, contains(from), reason: 'the break must land in $path');
      text = text.replaceAll(from, to);
    });
    write(path, text);
  }

  void git(List<String> arguments, {String? into}) {
    final result = Process.runSync('git', arguments, workingDirectory: into);
    expect(result.exitCode, 0, reason: '${result.stderr}');
  }

  // Where they are told what to look at, the functions of a check can be right
  // while the command reads one folder less, or finds and lets it through.
  test('each check stops the build on what it finds', () async {
    final listed =
        Process.runSync('git', [
              'ls-files', '-z', '--cached', '--others', '--exclude-standard', //
            ]).stdout
            as String;
    for (final path in listed.split('\u0000')) {
      if (path.isEmpty || !File(path).existsSync()) continue;
      at(path).parent.createSync(recursive: true);
      File(path).copySync(at(path).path);
    }
    git(['init', '--quiet'], into: '${folder.path}/copy');

    for (final package in ['app', 'packages/engines', 'packages/store']) {
      write('$package/lib/ui/bad.dart', _code);
      write(
        '$package/test/bad_test.dart',
        "void main() => test('a', f, skip: true);",
      );
      write('$package/dart_test.yaml', 'skip: true');
    }
    write('dart_test.yaml', 'skip: true');
    write(
      'test/bad_root_test.dart',
      "void main() => test('a', f, skip: true);",
    );
    write(
      'app/lib/web.dart',
      "import 'package:http/http.dart';\ndouble rate = 3;\n",
    );
    add('app/pubspec.yaml', 'dependency_overrides:\n  drift: 0.0.1\n');
    write('packages/store/pubspec_overrides.yaml', '');
    add('pubspec.lock', '''
  drift:
    dependency: "direct main"
    version: "0.0.1"
  sentry_flutter:
    version: "0.0.1"
''');
    add('app/android/app/src/main/AndroidManifest.xml', 'sentry');
    add('app/ios/Runner/Info.plist', 'sentry');
    change('app/android/app/build.gradle.kts', {'minSdk = 24': 'minSdk = 23'});
    add('app/android/gradle/wrapper/gradle-wrapper.jar', 'x');
    write('app/android/app/build.gradle', '');
    write('tool/releve.txt', '12/12/2026;SALAIRE;1000,00');
    add('tool/built_tables.txt', 'goal');
    const schemas = 'packages/store/drift_schemas/drift_schema_v';
    var newest = 1;
    while (at('$schemas${newest + 1}.json').existsSync()) {
      newest++;
    }
    change('$schemas$newest.json', {
      r'\"week_start\"': r'\"first_day\"',
      'CREATE INDEX': 'CREATE OTHER',
      'UNIQUE (': 'OTHER (',
      ' STRICT': '',
    });
    final tools = Directory('${folder.path}/tools')..createSync();
    _tools.forEach((name, script) {
      final path = '${tools.path}/$name';
      File(path).writeAsStringSync('#!/bin/sh\n$script\n');
      expect(Process.runSync('chmod', ['+x', path]).exitCode, 0);
    });

    final run = await Process.run(
      Platform.resolvedExecutable,
      [File('test/run_checks.dart').absolute.path],
      workingDirectory: '${folder.path}/copy',
      environment: {'PATH': '${tools.path}:${Platform.environment['PATH']}'},
    );
    final said = '${run.stderr}';
    expect(run.exitCode, 0, reason: said);
    final ends = RegExp(
      r'^([\s\S]*?)^== (\w+) (\d+)$',
      multiLine: true,
    ).allMatches(said);
    expect({for (final end in ends) end[2]}, _expected.keys.toSet());
    for (final end in ends) {
      for (final problem in _expected[end[2]]!) {
        expect(end[1], contains(problem), reason: end[2]);
      }
      expect(end[3], '1', reason: '${end[2]} lets the build go on');
    }
  });

  test('tool/check runs every check, and stops at the first that fails', () {
    final script = File('tool/check').readAsStringSync();
    expect(script, contains('\nset -euo pipefail\n'));
    final checks = [
      for (final file in Directory('tool').listSync())
        ?RegExp(r'check_\w+(?=\.dart$)').stringMatch(file.path),
    ];
    expect(_expected.keys, unorderedEquals(checks));
    for (final command in [
      for (final name in checks) 'dart run tool/$name.dart',
      'python3 tools/spec_lint.py',
      'python3 tools/test_spec_lint.py',
    ]) {
      expect(script, contains('\n  step $command'), reason: command);
    }
  });

  test('the parts of the build server are the whole of tool/check code', () {
    final script = File('tool/check').readAsStringSync();
    expect(script, contains('\ncode() {\n  rest\n  app\n}\n'));
    final workflow = File('.github/workflows/check.yml').readAsStringSync();
    expect(workflow, contains(r'- run: tool/check ${{ matrix.part }}'));
    final parts = RegExp(r'\n +part: \[([^\]]+)\]')
        .firstMatch(workflow)![1]!
        .split(', ');
    final shares = parts.length - 1;
    expect(parts, [
      'rest',
      for (var part = 1; part <= shares; part++) 'app $part $shares',
    ]);
  });
}
