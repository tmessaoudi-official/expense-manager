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
      'final x = minor.roundToDouble().round();',
      'final x = minor.floorToDouble().round();',
      'final x = minor.ceilToDouble().round();',
      'final x = minor.truncateToDouble().round();',
      'final x = pow(10, -2);',
      'final x = sqrt(minor);',
      'final x = jsonDecode(answer);',
      'final x = const JsonDecoder().convert(answer);',
      'final x = json.decode(answer);',
    ]) {
      expect(_check(line), hasLength(1), reason: line);
    }
    expect(_check('final x = BigInt.from(10).pow(2);'), isEmpty);
    expect(checkEngineCode(rateFeed, 'final x = jsonDecode(a);'), isEmpty);
    expect(checkEngineCode(wholeJson, 'final x = jsonDecode(a);'), isEmpty);
    expect(checkEngineCode(wholeJson, 'final x = 1.5;'), hasLength(1));
  });

  test('refuses floating point and the clock in a query', () {
    for (final line in [
      r"db.customSelect('SELECT sum(x) / ${n} FROM t');",
      "db.customSelect('SELECT x * 0.01 FROM t');",
      "db.customSelect('SELECT CAST(x AS '\n'real) FROM t');",
      "db.customSelect('SELECT avg(x) FROM t');",
      "db.customSelect('SELECT round(x) FROM t');",
      "db.customStatement('CREATE TABLE t (x REAL)');",
      "const query = 'SELECT x / 100 FROM t';",
      "final x = CustomExpression<int>('x / 3');",
      "final x = const CustomExpression<int>('x / 3');",
      '''db.customSelect("SELECT date('now')");''',
      '''db.customSelect("SELECT strftime('%s', 'NOW')");''',
      "db.customSelect('SELECT date()');",
      "db.customSelect('SELECT unixepoch( )');",
      "db.customStatement('INSERT INTO t VALUES (CURRENT_TIMESTAMP)');",
    ]) {
      expect(_check(line), hasLength(1), reason: line);
    }
    for (final line in [
      '''db.customSelect("SELECT date(l.day, '-15 days') FROM l");''',
      "db.customStatement('PRAGMA user_version = 2');",
      "const text = 'a/b, now';",
      "final key = ref['selection/3.5'];",
    ]) {
      expect(_check(line), isEmpty, reason: line);
    }
  });

  test('refuses a calculation on an amount in the app', () {
    List<String> check(String line) =>
        checkAppCode('a.dart', 'void f() {\n$line\n}');
    for (final line in [
      'final shown = amount.minor / 100;',
      'final shown = amount.minor ~/ 1000;',
      'final shown = amount.minor % 100;',
      'final shown = amount.minor * 0.01;',
      'final m = amount.minor; final shown = m / 100;',
      'amountMinor /= 100;',
      'final shown = rate.value.toDouble();',
      r"final shown = double.parse('$rate');",
      r"final shown = double.tryParse('$rate');",
      r"final shown = num.parse('$rate');",
    ]) {
      expect(check(line), hasLength(1), reason: line);
    }
    for (final line in [
      'final width = room.maxWidth / 2;',
      'final double size = double.infinity;',
      'final isIn = amount.minor > 0;',
      'final x = count.toDouble(); // not money: a width',
      'final x = amount.minor.toDouble(); // only drawn: a height',
    ]) {
      expect(check(line), isEmpty, reason: line);
    }
  });

  test('what is only drawn is still no calculation on an amount', () {
    for (final line in [
      'final x = amount.minor / 100;',
      'final x = amount.minor.toDouble() / 100;',
      'final x = amount.minor.abs().toDouble() * 0.5;',
    ]) {
      expect(
        checkAppCode('a.dart', '$line // only drawn: a height'),
        hasLength(1),
        reason: line,
      );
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

  test('refuses a count of decimals written by hand', () {
    for (final line in [
      'final a = value.toStringAsFixed(2);',
      'final a = value.round(scale: 3);',
      'final a = value.shift(-2);',
      'final a = value.floor(scale: 2);',
    ]) {
      expect(_check(line), hasLength(1), reason: line);
      expect(_check('$line // not money: a share'), isEmpty, reason: line);
    }
    for (final line in [
      'final a = value.toStringAsFixed(currency.decimals);',
      'final a = value.round(scale: decimals);',
      'final a = value.round();',
    ]) {
      expect(_check(line), isEmpty, reason: line);
    }
  });
}
