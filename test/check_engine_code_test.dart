import 'package:test/test.dart';

import '../tool/check_engine_code.dart';

void main() {
  test('refuses floating point, in every form', () {
    for (final line in [
      'double rate = 3;',
      'num total = 0;',
      'final x = amount.toDouble();',
      'final x = 3.3565;',
      'final x = minor / count;',
      r"final x = 'about ${minor / count}';",
      'List<double> shares;',
    ]) {
      expect(checkEngineCode('a.dart', line), hasLength(1), reason: line);
    }
  });

  test('refuses a fixed number of decimals', () {
    for (final line in [
      'final cents = euros * 100;',
      'final dinars = minor ~/ 1000;',
      'final cents = 100 * euros;',
      'final rest = minor % 100;',
    ]) {
      expect(checkEngineCode('a.dart', line), hasLength(1), reason: line);
    }
  });

  test('refuses the clock', () {
    for (final line in [
      'final now = DateTime.now();',
      'final now = DateTime.timestamp();',
      'final watch = Stopwatch();',
    ]) {
      expect(checkEngineCode('a.dart', line), hasLength(1), reason: line);
    }
  });

  test('names the file and the line', () {
    expect(
      checkEngineCode('a.dart', '\n\nfinal x = 1.5;').single,
      startsWith('a.dart:3: '),
    );
  });

  test('accepts what only looks like it', () {
    for (final line in [
      '// a double of 3.5 / 2 at DateTime.now()',
      '/* a double\n of 3.5 */',
      "const text = 'a double, 3.5 / 2 * 100';",
      r"const pattern = r'\d+/\d+';",
      'final points = cost * 10000;',
      'final half = total ~/ parts;',
      'final many = list.take(100);',
      'final number = doubled;',
    ]) {
      expect(checkEngineCode('a.dart', line), isEmpty, reason: line);
    }
  });
}
