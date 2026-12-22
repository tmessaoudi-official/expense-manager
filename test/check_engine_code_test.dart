import 'package:test/test.dart';

import '../tool/check_engine_code.dart';

List<String> _check(String line, {bool onlyFloatingPoint = false}) =>
    checkEngineCode(
      'a.dart',
      line.startsWith('// ') ||
              line.startsWith('/*') ||
              line.contains('=>') ||
              line.startsWith('import')
          ? line
          : 'void f() {\n$line\n}',
      onlyFloatingPoint: onlyFloatingPoint,
    );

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
      'x /= 3;',
      'const rate = 1e-3;',
      'final rate = .5;',
      r"final s = '${m['a'] / 3}';",
      "final rate = (json['rate'] as num);",
    ]) {
      expect(_check(line), hasLength(1), reason: line);
    }
  });

  test('refuses a fixed number of decimals', () {
    for (final line in [
      'final cents = euros * 100;',
      'final dinars = minor ~/ 1000;',
      'final cents = 100 * euros;',
      'final rest = minor % 100;',
      'minor *= 100;',
      'minor ~/= 100;',
      'final cents = euros * (100);',
      'final cents = euros * 1_000;',
      'final cents = euros * BigInt.from(100);',
      'final cents = (amount * Decimal.fromInt(100)).toBigInt();',
      'final all = (salary + bonus) *\n    1000;',
    ]) {
      expect(_check(line), hasLength(1), reason: line);
    }
  });

  test('refuses the clock', () {
    for (final line in [
      'final now = DateTime.now();',
      'final now = DateTime.timestamp();',
      'final watch = Stopwatch();',
      'final n = DateTime\n    .now();',
      'DateTime n = .now();',
      'final read = DateTime.now;',
      'final n = tz.TZDateTime.now(zone);',
      'DateTimeColumn get at => dateTime().withDefault(currentDateAndTime)();',
    ]) {
      expect(_check(line), hasLength(1), reason: line);
    }
  });

  test('names the file and the line', () {
    expect(_check('\nfinal x = 1.5;').single, startsWith('a.dart:3: '));
  });

  test('accepts what only looks like it', () {
    for (final line in [
      '// a double of 3.5 / 2 at DateTime.now()',
      '/* a double\n of 3.5 */',
      "const text = 'a double, 3.5 / 2 * 100';",
      r"const pattern = r'\d+/\d+';",
      'final points = cost * 10000;',
      'final half = total ~/ parts;',
      'final number = doubled;',
    ]) {
      expect(_check(line), isEmpty, reason: line);
    }
  });

  test('a line that says why its 100 is not money is let through', () {
    const line = 'final leap = year % 100 != 0;';
    expect(_check(line), hasLength(1));
    expect(_check('$line // not money: leap years'), isEmpty);
    expect(_check('final x = 1.5; // not money: no'), hasLength(1));
  });

  test('where rates arrive, only floating point is refused', () {
    const now = 'final now = DateTime.now();';
    expect(_check(now, onlyFloatingPoint: true), isEmpty);
    const rate = "final rate = (json['rate'] as num).toDouble();";
    expect(_check(rate, onlyFloatingPoint: true), hasLength(1));
  });
}
