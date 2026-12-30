import 'package:engines/engines.dart';
import 'package:test/test.dart';

import 'foresight.dart';

Horizon _horizon(
  List<PocketFlow> flows, {
  int balance = 124000,
  int buffer = 0,
  Week? week,
}) => Horizon.of(
  balance: euros(balance),
  buffer: euros(buffer),
  flows: flows,
  week: week ?? learning,
  today: today,
);

/// The days to come (`ENG-010`).
void main() {
  final planned = [out(4, 65000), salary(12)];

  test('eng_010_v_1', () {
    final horizon = _horizon(planned, week: usual(21000));
    expect(horizon.days, hasLength(46));
    expect(horizon.days.first, (
      day: today,
      expected: euros(124000),
      low: euros(124000),
      high: euros(124000),
    ));
    expect(horizon.days[4].expected, euros(47000));
    expect(horizon.days[11].expected, euros(26000));
    expect(horizon.days[12].expected, euros(233000));
    expect(horizon.lowPoint.day, ahead(11));
    expect(horizon.state, HorizonState.clear);
    expect(horizon.mainOut, planned.first);
    expect(horizon.nextIncome, planned.last);
  });

  test('eng_010_v_2', () {
    final horizon = _horizon([...planned, out(2, 60000)], week: usual(21000));
    expect(horizon.lowPoint.day, ahead(11));
    expect(horizon.lowPoint.expected, euros(-34000));
    expect(horizon.state, HorizonState.shortfall);
  });

  test('eng_010_v_3', () {
    final horizon = _horizon(planned);
    expect(horizon.week, isA<Learning>());
    expect(horizon.days[11], (
      day: ahead(11),
      expected: euros(59000),
      low: euros(59000),
      high: euros(59000),
    ));
    // The first of those that hold as little.
    expect(horizon.lowPoint.day, ahead(4));
  });

  test('eng_010_v_4', () {
    final horizon = _horizon(
      planned,
      week: usual(21000, low: 14000, high: 28000),
    );
    expect(horizon.days[11].low, euros(15000));
    expect(horizon.days[11].high, euros(37000));
  });

  test('at risk below the buffer, or at the low edge alone', () {
    expect(_horizon(planned, buffer: 59000).state, HorizonState.clear);
    expect(_horizon(planned, buffer: 59001).state, HorizonState.atRisk);
    final week = usual(21000, high: 38000);
    expect(_horizon(planned, week: week).state, HorizonState.atRisk);
  });

  test('what is late is still to be paid, and a late income is not there', () {
    final late = out(-8, 4000);
    final horizon = _horizon([salary(-1), late, out(0, 1000)]);
    expect(horizon.days.first.expected, euros(119000));
    expect(horizon.flows, [late, isNotNull]);
  });

  test('an income that nobody counts on is shown and not added', () {
    final maybe = PocketFlow(
      kind: .otherIncome,
      day: ahead(5),
      amount: euros(1000),
    );
    final move = PocketFlow(kind: .moveIn, day: ahead(6), amount: euros(700));
    final horizon = _horizon([maybe, move, out(46, 1)]);
    expect(horizon.flows, [maybe, move]);
    expect(horizon.days.last.expected, euros(124700));
  });

  test('without anything planned', () {
    final horizon = _horizon(const []);
    expect(horizon.lowPoint.day, today);
    expect((horizon.mainOut, horizon.nextIncome), (null, null));
  });

  test('the edges hold the line between them, and the days follow', () {
    final horizon = _horizon(
      planned,
      week: usual(10001, low: 9000, high: 10003),
    );
    for (final (:day, :expected, :low, :high) in horizon.days) {
      expect(low <= expected && expected <= high, isTrue, reason: '$day');
    }
  });

  test('the first day below zero, and what usual spending took by then', () {
    final horizon = _horizon([...planned, out(2, 60000)], week: usual(21000));
    // 124 000 - 60 000 - 65 000 is -1 000 on the fourth day, before the week.
    expect(horizon.firstShort, ahead(4));
    expect(horizon.usualUntilLow, euros(33000));
    expect(horizon.leadsToLow, [
      for (final one in horizon.flows)
        if (one.day <= ahead(11)) one,
    ]);
    final calm = _horizon(planned);
    expect((calm.firstShort, calm.usualUntilLow), (null, euros(0)));
  });
}
