import 'package:engines/engines.dart';
import 'package:test/test.dart';

import 'foresight.dart';

/// A purchase that is only tried (`ENG-010` rule 7, `ASK-001`).
void main() {
  PocketAhead pocket({int spentToday = 0}) => PocketAhead(
    balance: euros(124000),
    buffer: euros(10000),
    flows: [out(4, 65000), out(9, 1999), salary(12)],
    week: usual(21000),
    spentToday: euros(spentToday),
    today: today,
  );

  test('it says what it would change, and changes nothing', () {
    final before = pocket();
    final after = before.withPurchase(euros(30000), ahead(2));
    expect(before.safe.safe, euros(47001));
    expect(after.safe.safe, euros(17001));
    expect(before.safe.perDay, euros(3916));
    expect(after.safe.perDay, euros(1416));
    expect(before.horizon.lowPoint.expected, euros(24001));
    expect(after.horizon.lowPoint.expected, euros(-5999));
    expect(after.horizon.lowPoint.day, ahead(11));
    expect(before.horizon.state, HorizonState.clear);
    expect(after.horizon.state, HorizonState.shortfall);
    expect(after.horizon.days[1], before.horizon.days[1]);
  });

  test('after the next income, only the days that follow it change', () {
    final before = pocket();
    final after = before.withPurchase(euros(30000), ahead(12));
    expect(after.safe.safe, before.safe.safe);
    expect(after.horizon.days[11], before.horizon.days[11]);
    expect(
      after.horizon.days[12].expected,
      before.horizon.days[12].expected - euros(30000),
    );
  });

  test('today it is not what was spent today', () {
    final before = pocket(spentToday: 1250);
    final after = before.withPurchase(euros(12000), today);
    expect(before.safe.leftToday, euros(4020 - 1250));
    expect(after.safe.leftToday, euros(3020 - 1250));
    expect(after.horizon.days.first.expected, euros(112000));
  });

  test('what is missing is what the reserve cannot pay either', () {
    SafeToSpend after(int price) =>
        pocket().withPurchase(euros(price), today).safe;
    // 470,01 is free, and 100,00 more is the reserve.
    expect(after(47001).missing, euros(0));
    expect(after(50000).safe, euros(-2999));
    expect(after(50000).state, SafeState.short);
    expect(after(50000).missing, euros(0));
    expect(after(57001).missing, euros(0));
    expect(after(57002).missing, euros(1));
    expect(after(60000).missing, euros(2999));
  });

  test('what has no rate is told once, in the days of the figure or after', () {
    final ahead45 = PocketAhead(
      balance: euros(124000),
      buffer: euros(0),
      flows: [
        out(4, 65000),
        for (final days in [2, 20])
          PocketFlow(day: ahead(days), kind: .out, amount: null),
        salary(12),
      ],
      week: usual(21000),
      spentToday: euros(0),
      today: today,
    );
    expect(ahead45.withoutRate, hasLength(2));
    expect(pocket().withoutRate, isEmpty);
  });

  test('one that adds money, or of a day that is over, is none', () {
    expect(() => pocket().withPurchase(euros(-1), today), throwsArgumentError);
    expect(
      () => pocket().withPurchase(euros(1), ahead(-1)),
      throwsArgumentError,
    );
  });
}
