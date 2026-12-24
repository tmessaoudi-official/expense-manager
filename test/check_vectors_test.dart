import 'package:test/test.dart';

import '../tool/check_vectors.dart';

const _spec = '''
### ENG-002 — Conversion
- **Rules:**
  1. A rule, not a vector.
- **Test vectors:**
  1. First.
     Still the first.
  2. Second.
- **Source:** x

### ENG-004 — Parsing
- **Test vectors:**
  1. Only one.
- **Source:** y
''';

List<String> _check(String body, {Set<String> built = const {'ENG-002'}}) =>
    checkVectors(
      spec: _spec,
      built: built,
      tests: {'a_test.dart': 'void main() {\n$body\n}'},
    );

const _complete = "test('eng_002_v_1', f); test('eng_002_v_2', f);";

void main() {
  test('reads the vectors of each engine, and only those', () {
    expect(readVectors(_spec), {'ENG-002': 2, 'ENG-004': 1});
    expect(readBuilt('# a\nENG-002 # b\n\n'), {'ENG-002'});
  });

  test('accepts a built engine with all of its vectors', () {
    expect(_check(_complete), isEmpty);
  });

  test('refuses a built engine that lost one vector, or all of them', () {
    expect(_check("test('eng_002_v_1', f);"), [
      'ENG-002: vector 2 has no test',
    ]);
    expect(_check(''), hasLength(2));
  });

  test('a vector in a comment or in another text has no test', () {
    expect(
      _check("test('eng_002_v_1', f); // test('eng_002_v_2', f);"),
      hasLength(1),
    );
    expect(_check("test('eng_002_v_1', f); f('eng_002_v_2');"), hasLength(1));
  });

  test('refuses a skipped test', () {
    expect(_check("$_complete test('b', f, skip: 'later');"), hasLength(1));
    expect(_check("$_complete group('b', f, skip: true);"), hasLength(1));
  });

  test('refuses the other ways to switch a test off', () {
    for (final test in [
      "test('b', () => markTestSkipped('later'));",
      "test('b', f, solo: true);",
      "test('b', f, testOn: 'browser');",
      "test('b', f, onPlatform: {'vm': reason});",
    ]) {
      expect(_check('$_complete $test'), hasLength(1), reason: test);
    }
    for (final line in [
      "@Skip('later')",
      "@TestOn('browser')",
      "@OnPlatform({'vm': reason})",
    ]) {
      expect(
        checkVectors(
          spec: _spec,
          built: {'ENG-002'},
          tests: {
            'a_test.dart': '$line\nlibrary;\nvoid main() {\n$_complete\n}',
          },
        ),
        hasLength(1),
        reason: line,
      );
    }
    expect(
      checkVectors(
        spec: _spec,
        built: {'ENG-002'},
        tests: {'a_test.dart': 'void main() {\n$_complete\n}'},
        settings: ['app/dart_test.yaml'],
      ),
      hasLength(1),
    );
  });

  test('a vector in a file that is not run has no test', () {
    expect(
      checkVectors(
        spec: _spec,
        built: {'ENG-002'},
        tests: {'eng_002.dart': 'void main() {\n$_complete\n}'},
      ),
      hasLength(3),
    );
  });

  test('refuses a file of tests that the runner does not open', () {
    List<String> withFile(String path, String source) => checkVectors(
      spec: _spec,
      built: {'ENG-002'},
      tests: {'a_test.dart': 'void main() {\n$_complete\n}', path: source},
    );
    expect(
      withFile('app/test/replay.dart', "void main() { test('a', f); }"),
      contains(contains('never runs')),
    );
    expect(withFile('app/test/phone.dart', 'void help() {}'), isEmpty);
    expect(withFile('app/test/ui/pictures.dart', 'void main() {}'), isEmpty);
  });

  test('refuses a test that checks nothing', () {
    for (final test in [
      "test('b', () {});",
      "test('b', () async { /* later */ });",
      "testWidgets('b', (tester) async {});",
      "group('b', () {});",
    ]) {
      expect(_check('$_complete $test'), hasLength(1), reason: test);
    }
    expect(_check("$_complete test('b', () { f(() {}); });"), isEmpty);
  });

  test('refuses a name that is put together', () {
    expect(_check("$_complete test('eng_002_v_\$n', f);"), hasLength(1));
  });

  test('refuses a test of an engine that is not built or not known', () {
    expect(_check("$_complete test('eng_004_v_1', f);"), hasLength(1));
    expect(_check("$_complete test('eng_002_v_3', f);"), hasLength(1));
    expect(_check(_complete, built: {'ENG-002', 'ENG-099'}), hasLength(1));
  });

  test('fails when the chapter holds no vector at all', () {
    expect(
      () => checkVectors(spec: 'nothing', built: {}, tests: {}),
      throwsFormatException,
    );
  });
}
