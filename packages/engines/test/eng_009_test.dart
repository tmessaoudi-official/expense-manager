import 'package:engines/engines.dart';
import 'package:test/test.dart';

import 'foresight.dart';

SafeToSpend _safe({
  int balance = 124000,
  int buffer = 10000,
  int spentToday = 0,
  Week? week,
  List<PocketFlow> flows = const [],
}) => SafeToSpend.of(
  balance: euros(balance),
  buffer: euros(buffer),
  spentToday: euros(spentToday),
  week: week ?? learning,
  flows: flows,
  today: today,
);

/// What can be spent (`ENG-009`).
void main() {
  final planned = [out(4, 65000), out(9, 1999), salary(12)];

  test('eng_009_v_1', () {
    final safe = _safe(flows: planned);
    expect(safe.days, 12);
    expect(safe.lastDay, ahead(11));
    expect(safe.safe, euros(47001));
    expect(safe.perDay, euros(3916));
    expect(safe.leftToday, euros(3916));
    expect(safe.income, planned.last);
    expect(safe.taken, planned.take(2));
    expect(safe.state, SafeState.calm);
  });

  test('eng_009_v_2', () {
    final safe = _safe(balance: 122750, spentToday: 1250, flows: planned);
    expect(safe.perDay, euros(3916));
    expect(safe.leftToday, euros(2666));
    expect(safe.safe, euros(45751));
  });

  test('eng_009_v_3', () {
    final tnd = Currency.of('TND');
    final safe = SafeToSpend.of(
      balance: Money(80000, tnd),
      buffer: Money.zero(tnd),
      spentToday: Money.zero(tnd),
      week: learning,
      flows: [
        PocketFlow(kind: .out, day: ahead(1), amount: Money(120000, tnd)),
      ],
      today: today,
    );
    expect(safe.safe, Money(-40000, tnd));
    expect(safe.state, SafeState.short);
    expect(safe.perDay, Money.zero(tnd));
    final other = _safe(flows: planned);
    expect(other.safe, euros(47001));
    // The two are told apart, whatever they are worth together.
    expect(shortPockets([other, safe]), [safe]);
    expect(shortPockets([other]), isEmpty);
  });

  test('eng_009_v_4', () {
    final safe = _safe(
      flows: [
        out(29, 1000),
        out(30, 5000),
        PocketFlow(kind: .otherIncome, day: ahead(5), amount: euros(90000)),
      ],
    );
    expect(safe.days, 30);
    expect(safe.income, isNull);
    // An income that nobody counts on is never added.
    expect(safe.safe, euros(113000));
  });

  test('eng_009_v_5', () {
    final safe = _safe(flows: [out(-7, 3500), ...planned]);
    expect(safe.safe, euros(47001 - 3500));
    expect(safe.taken.first.day, ahead(-7));
  });

  test('eng_009_v_6', () {
    final flows = pocketFlows(
      [
        (
          id: 'salary',
          isSure: true,
          dates: [
            date(today, euros(240000), isIncome: true, careful: euros(220000)),
            date(ahead(30), euros(240000), isIncome: true),
          ],
        ),
        (
          id: 'energy',
          isSure: false,
          dates: [date(ahead(4), euros(8000), careful: euros(12000))],
        ),
      ],
      codeOf: (_) => 'EUR',
      convert: (_, _) => null,
      estimated: {('salary', today)},
    )['EUR']!;
    final safe = _safe(balance: 60000, buffer: 0, flows: flows);
    expect(safe.safe, euros(268000));
    expect(safe.days, 30);
    expect(safe.taken.single.counted, euros(12000));
    expect(safe.toCheck.single.counted, euros(220000));
    expect(safe.lateIncome, isEmpty);
    // The days ahead hold what is usual.
    final horizon = Horizon.of(
      balance: euros(60000),
      buffer: euros(0),
      flows: flows,
      week: learning,
      today: today,
      ahead: 10,
    );
    expect(horizon.days.first.expected, euros(300000));
    expect(horizon.days.last.expected, euros(292000));
  });

  PocketFlow income(int days, int minor, {int? least}) => PocketFlow(
    kind: .sureIncome,
    day: ahead(days),
    amount: euros(minor),
    careful: least == null ? null : euros(least),
  );

  test('eng_009_v_7', () {
    // A small income hides no rent.
    final allowance = income(2, 2000);
    final flows = [allowance, out(5, 90000), income(12, 200000)];
    final safe = _safe(balance: 100000, buffer: 0, flows: flows);
    expect((safe.safe, safe.days), (euros(12000), 12));
    expect(safe.perDay, euros(1000));
    expect(safe.income, flows.last);
    expect(safe.counted, [allowance]);
    expect(safe.taken, [flows[1]]);
  });

  test('eng_009_v_8', () {
    // Nor when no other one comes after it.
    final flows = [income(2, 2000), out(5, 90000)];
    final safe = _safe(balance: 100000, buffer: 0, flows: flows);
    expect((safe.safe, safe.days), (euros(12000), 46));
    expect(safe.lastDay, ahead(45));
    expect(safe.income, isNull);
    expect(safe.isWholeHorizon, isTrue);
    expect(safe.counted, [flows.first]);
  });

  test('the bill that two salaries do not cover is seen from the start', () {
    final flows = [
      income(16, 200000),
      out(40, 260000),
      income(46, 200000), //
    ];
    final safe = _safe(balance: 50000, buffer: 0, flows: flows);
    expect(safe.safe, euros(-10000));
    expect(safe.state, SafeState.short);
  });

  test('an income inside the days counts for the least that it can be', () {
    final flows = [
      income(2, 200000, least: 150000),
      out(5, 180000),
      income(30, 200000), //
    ];
    final safe = _safe(balance: 100000, buffer: 0, flows: flows);
    expect((safe.safe, safe.days), (euros(70000), 30));
  });

  test('an income inside the days that has no rate gives nothing', () {
    final unknown = PocketFlow(kind: .sureIncome, day: ahead(2), amount: null);
    final flows = [unknown, out(5, 90000), income(12, 200000)];
    final safe = _safe(balance: 100000, buffer: 0, flows: flows);
    expect((safe.safe, safe.days), (euros(10000), 12));
    expect(safe.counted, isEmpty);
    expect(safe.incomeWithoutRate, [unknown]);
  });

  test('one income of today is not counted before it comes', () {
    final flows = [income(0, 200000), out(1, 150000), income(30, 200000)];
    final safe = _safe(balance: 10000, buffer: 0, flows: flows);
    expect((safe.safe, safe.days), (euros(10000), 1));
    expect(safe.counted, isEmpty);
  });

  test('an income that covers what follows it changes nothing', () {
    final flows = [
      for (var week = 7; week <= 91; week += 7) ...[
        income(week, 50000),
        out(week + 1, 30000),
      ],
    ];
    final safe = _safe(balance: 20000, buffer: 0, flows: flows);
    expect((safe.safe, safe.days), (euros(20000), 7));
  });

  test('an income that was put off is neither waited for nor counted', () {
    PocketFlow full(int days, {bool isLate = false}) => PocketFlow(
      kind: .sureIncome,
      day: ahead(days),
      amount: euros(240000),
      isLate: isLate,
    );
    final flows = [full(0, isLate: true), out(1, 65000), full(30)];
    final safe = _safe(balance: 60000, buffer: 0, flows: flows);
    expect((safe.days, safe.safe), (30, euros(-5000)));
    expect(safe.lateIncome, [flows.first]);
    final horizon = Horizon.of(
      balance: euros(60000),
      buffer: euros(0),
      flows: flows,
      week: learning,
      today: today,
    );
    expect(horizon.days.first.expected, euros(60000));
    expect(horizon.lowPoint.expected, euros(-5000));
  });

  test('what is late by a day is owed as well', () {
    expect(_safe(flows: [out(-1, 3500)]).safe, euros(110500));
  });

  test('what comes in the day of the income waits for it', () {
    final safe = _safe(flows: [out(12, 40000), salary(12)]);
    expect(safe.safe, euros(114000));
  });

  test('an income of today can still come: the money lasts a day', () {
    final safe = _safe(flows: [out(0, 2000), out(1, 5000), salary(0)]);
    expect(safe.days, 1);
    expect(safe.income?.day, today);
    expect(safe.safe, euros(112000));
  });

  test('an income that is late is told, and not counted', () {
    final late = salary(-2);
    final safe = _safe(flows: [late, salary(28)]);
    expect(safe.lateIncome, [late]);
    expect(safe.days, 28);
    expect(safe.safe, euros(114000));
  });

  test('an income in another season counts as none', () {
    expect(_safe(flows: [salary(90)]).days, 90);
    expect(_safe(flows: [salary(91)]).days, 30);
  });

  test('money that comes from elsewhere is not added', () {
    final move = PocketFlow(kind: .moveIn, day: ahead(2), amount: euros(50000));
    final safe = _safe(flows: [move]);
    expect(safe.safe, euros(114000));
    expect(safe.moves, [move]);
  });

  test('what has no rate is told apart', () {
    final unknown = PocketFlow(kind: .out, day: ahead(2), amount: null);
    final safe = _safe(flows: [unknown]);
    expect(safe.safe, euros(114000));
    expect(safe.taken, isEmpty);
    expect(safe.withoutRate, [unknown]);
  });

  test('careful is under half of a usual day', () {
    // 1 140,00 in 30 days: 38,00 a day. Twice as much in a day is 532,00 a
    // week.
    expect(_safe(week: usual(53200)).state, SafeState.calm);
    expect(_safe(week: usual(53201)).state, SafeState.careful);
    expect(_safe(balance: 9999, week: usual(1)).state, SafeState.short);
    expect(_safe(balance: 10000, week: usual(100)).state, SafeState.careful);
  });

  test('more spent today than there was for it', () {
    final safe = _safe(balance: 8000, spentToday: 5000);
    expect(safe.perDay, euros(3000 ~/ 30));
    expect(safe.leftToday, euros(100 - 5000));
  });
}
