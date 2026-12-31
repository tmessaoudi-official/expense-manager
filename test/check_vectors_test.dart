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

List<String> _check(
  String body, {
  Set<String> built = const {'ENG-002'},
  Set<String> waiting = const {},
}) => checkVectors(
  spec: _spec,
  built: built,
  waiting: waiting,
  tests: {'a_test.dart': 'void main() {\n$body\n}'},
);

const _complete = "test('eng_002_v_1', f); test('eng_002_v_2', f);";

void main() {
  test('reads the vectors of each engine, and only those', () {
    expect(readVectors(_spec), {'ENG-002': 2, 'ENG-004': 1});
    expect(readBuilt('# a\nENG-002 # b\n\n'), {'ENG-002'});
  });

  test('reads the vectors that wait for their code', () {
    const list = 'ENG-002 waits 2, 3 # why\nENG-004\n# ENG-004 waits 1\n';
    expect(readBuilt(list), {'ENG-002', 'ENG-004'});
    expect(readWaiting(list), {'eng_002_v_2', 'eng_002_v_3'});
  });

  test('a vector that waits needs no test, and the others do', () {
    const waiting = {'eng_002_v_2'};
    expect(_check("test('eng_002_v_1', f);", waiting: waiting), isEmpty);
    expect(_check('', waiting: waiting), ['ENG-002: vector 1 has no test']);
  });

  test('refuses an engine of which every vector waits: it is not built', () {
    expect(_check('', waiting: {'eng_002_v_1', 'eng_002_v_2'}), [
      'ENG-002 is in $builtList and has no tested vector: it is not built',
    ]);
  });

  test('refuses a vector that waits though it is tested, or is not there', () {
    expect(_check(_complete, waiting: {'eng_002_v_2'}), [
      'eng_002_v_2 has a test: it waits no more in $builtList',
    ]);
    expect(_check(_complete, waiting: {'eng_002_v_3'}), [
      'eng_002_v_3 waits in $builtList and is no vector of a built engine',
    ]);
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

  test('a test of a screen speaks for a vector too, a group does not', () {
    final one = _complete.replaceFirst('test(', 'testWidgets(');
    expect(one, isNot(_complete));
    expect(_check(one), isEmpty);
    expect(
      _check(_complete.replaceFirst('test(', 'group(')),
      contains(contains('has no test')),
    );
  });

  test('only a test that needs Java may wait for it', () {
    List<String> at(String path) => checkVectors(
      spec: _spec,
      built: {'ENG-002'},
      tests: {
        'a_test.dart': 'void main() { $_complete }',
        path: "void main() { test('b', f, skip: 'later'); }",
      },
    );
    expect(at('test/other_test.dart'), hasLength(1));
    expect(at('test/make_signing_key_test.dart'), isEmpty);
    // It proves nothing then.
    expect(
      checkVectors(
        spec: _spec,
        built: {'ENG-002'},
        tests: {
          'test/make_signing_key_test.dart': 'void main() { $_complete }',
        },
      ),
      contains(contains('has no test')),
    );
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
