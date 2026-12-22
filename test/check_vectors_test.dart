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

void main() {
  test('reads the vectors of each engine, and only those', () {
    expect(readVectors(_spec), {'ENG-002': 2, 'ENG-004': 1});
  });

  test('accepts an engine with all of its vectors, and one not started', () {
    expect(checkVectors(_spec, "test('eng_002_v_1'); 'eng_002_v_2'"), isEmpty);
    expect(checkVectors(_spec, ''), isEmpty);
  });

  test('refuses an engine that is only partly tested', () {
    expect(
      checkVectors(_spec, "'eng_002_v_1'"),
      contains('ENG-002: vector 2 has no test'),
    );
  });

  test('refuses a test of a vector or an engine that does not exist', () {
    expect(
      checkVectors(_spec, "'eng_004_v_1' 'eng_004_v_2'"),
      contains('eng_004_v_2 tests no vector of the specification'),
    );
    expect(checkVectors(_spec, "'eng_099_v_1'"), isNotEmpty);
  });

  test('fails when the chapter holds no vector at all', () {
    expect(() => checkVectors('nothing', ''), throwsFormatException);
  });
}
