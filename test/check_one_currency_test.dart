import 'package:test/test.dart';

import '../tool/check_one_currency.dart';

List<String> _check(String line, {String path = 'app/lib/a.dart'}) =>
    checkOneCurrency(path, 'void f() {\n$line\n}');

void main() {
  test('refuses adding amounts without their currency', () {
    for (final line in [
      'final total = coffee.minor + taxi.minor;',
      'final total = coffee.minor - 5;',
      'final total = 5 + coffee.minor;',
      'total += entry.amount.minor;',
      'total -= entry.amount.minor;',
      'final total = row.amountMinor + fee;',
      'final total = (coffee.minor) + 1;',
      'final total = coffee.minor.abs() + 1;',
      'final total = coffee!.minor + 1;',
      'final total = -coffee.minor + 1;',
      'final total = (coffee?.minor ?? 0) + 1;',
      'final total = BigInt.from(coffee.minor) + fee;',
      'final total = all.fold(0, (sum, one) => sum + one.minor);',
      'final total = all.map((one) => one.minor).reduce((a, b) => a + b);',
      'final total = all.map((one) => one.minor).sum;',
      'final total = [for (final one in all) one.minor].sum;',
      'final a = coffee.minor; final total = a + 1;',
    ]) {
      expect(_check(line), hasLength(1), reason: line);
    }
  });

  test('refuses a sum made by the database', () {
    for (final line in [
      'final sum = table.amountMinor.sum();',
      'final sum = table.amountMinor.total();',
      "db.customSelect('SELECT SUM(amount_minor) FROM transactions');",
      "db.customSelect('SELECT total( t.amount_minor ) FROM t');",
      "db.customSelect('SELECT amount_minor + fee_minor FROM t');",
      "db.customSelect('SELECT sum('\n'amount_minor) FROM t');",
    ]) {
      expect(_check(line), hasLength(1), reason: line);
    }
  });

  test('names the file and the line', () {
    expect(
      _check('\nfinal x = a.minor + b.minor;').single,
      startsWith('app/lib/a.dart:3: '),
    );
  });

  test('accepts what never mixes currencies', () {
    for (final line in [
      'final total = coffee + taxi;',
      'final total = Money.sum(amounts, euro);',
      'final isBig = coffee.minor > 10;',
      'final share = coffee.minor * 2;',
      'final index = minority + 1;',
      'final next = index + 1;',
      '// coffee.minor + taxi.minor',
      "const text = 'the sum of amount_minor';",
      "db.customSelect('SELECT amount_minor FROM t');",
      'amountMinor: Value(-amount.minor);',
    ]) {
      expect(
        checkOneCurrency('app/lib/a.dart', switch (line) {
          final l when l.startsWith('amountMinor:') =>
            'void f() {\ng(${l.replaceAll(';', '')});\n}',
          _ => 'void f() {\n$line\n}',
        }),
        isEmpty,
        reason: line,
      );
    }
  });

  test('a line that says why it holds one currency is let through', () {
    const line = 'final total = coffee.minor + tip.minor;';
    expect(_check('$line // one currency: a tip follows its bill'), isEmpty);
    expect(_check('$line // one currency:'), hasLength(1));
  });

  test('only the money type and the conversion engine may', () {
    const line = 'final total = coffee.minor + taxi.minor;';
    for (final path in [
      'packages/engines/lib/src/money/money.dart',
      'packages/engines/lib/src/fx/conversion.dart',
    ]) {
      expect(_check(line, path: path), isEmpty, reason: path);
    }
    for (final path in [
      'packages/engines/lib/src/ledger/balances.dart',
      'packages/store/lib/src/repositories/entry_repository.dart',
      'app/lib/src/fx/fake.dart',
    ]) {
      expect(_check(line, path: path), hasLength(1), reason: path);
    }
  });

  test('refuses the figure of an amount under another currency', () {
    for (final line in [
      'final a = Money(one.balance.minor, into);',
      'final a = Money(-sent.minor, received.currency);',
      'final a = Money(sent.minor.abs(), eur);',
      'f() => [for (final one in all) Money(one.minor, into)];',
      'final a = new Money(sent.minor, eur);',
      // Through a name, a pattern, or the short way to write it.
      'f(a) { final minor = a.minor; return Money(minor, eur); }',
      'f(a) { final minor = -a.minor.abs(); return Money(minor, eur); }',
      'f(a) { final Money(:minor) = a; return Money(-minor, eur); }',
      'f(a) { final Money(minor: m) = a; return Money(m, eur); }',
      'Money f(a) => .new(a.minor, eur);',
      'f(a, b) { final c = b.currency; return Money(a.minor, c); }',
    ]) {
      expect(
        checkOneCurrency('app/lib/a.dart', line),
        hasLength(1),
        reason: line,
      );
    }
    for (final line in [
      'final a = Money(-sent.minor, sent.currency);',
      'final a = Money(one.balance.minor.abs(), one.balance.currency);',
      'final a = Money(typed, eur);',
      'f(a) { final c = a.currency; return Money(a.minor.abs(), c); }',
      'f(a) { final Money(minor: m, currency: c) = a; return Money(-m, c); }',
    ]) {
      expect(checkOneCurrency('app/lib/a.dart', line), isEmpty, reason: line);
    }
    // The same name for two amounts says nothing of either.
    const twice =
        'f(a) { final minor = a.minor; return Money(minor, a.currency); } '
        'g(b) { final minor = b.minor; return Money(minor, b.currency); }';
    expect(checkOneCurrency('app/lib/a.dart', twice), isEmpty);
  });
}
