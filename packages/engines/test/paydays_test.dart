import 'dart:math';

import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');

Day _d(String day) => Day.parse(day);

Terms _terms(String from, Recurrence recurrence, {String? anchor}) => Terms(
  from: _d(from),
  anchor: _d(anchor ?? from),
  recurrence: recurrence,
  price: Money(210000, _eur),
  accountId: 'account',
  payeeId: 'employer',
);

Paydays _paydays(List<Terms> terms) =>
    Paydays(incomeId: 'salary', terms: terms);

/// The first days of the periods that hold the days from [from] to [until].
List<String> _firsts(Periods periods, String from, String until) {
  final all = <String>[];
  for (
    var period = periods.holding(_d(from));
    period.first <= _d(until);
    period = periods.after(period)
  ) {
    all.add('${period.first}');
  }
  return all;
}

void main() {
  test('bud_002_c1', () {
    final salary = [_terms('2026-12-28', const Monthly(day: 28))];
    final cycle = BudgetCycle.payday(_paydays(salary));
    expect(
      cycle.holding(_d('2027-01-10')),
      Period(_d('2026-12-28'), _d('2027-01-27')),
    );
    expect(
      cycle.holding(_d('2026-12-28')),
      Period(_d('2026-12-28'), _d('2027-01-27')),
    );
    expect(
      cycle.holding(_d('2026-12-27')),
      Period(_d('2026-11-28'), _d('2026-12-27')),
      reason: 'before the first one that is written down too',
    );
  });

  test('the last day of the month, and one that a month does not have', () {
    for (final day in [lastDayOfMonth, 31]) {
      expect(
        _firsts(
          BudgetCycle.payday(
            _paydays([_terms('2027-01-31', Monthly(day: day))]),
          ),
          '2027-02-10',
          '2027-05-01',
        ),
        ['2027-01-31', '2027-02-28', '2027-03-31', '2027-04-30'],
      );
    }
  });

  test('every two weeks', () {
    // The anchor is a Tuesday: the first Friday after it is the 1st.
    final cycle = BudgetCycle.payday(
      _paydays([
        _terms('2026-12-29', Weekly(weekdays: const [5], every: 2)),
      ]),
    );
    expect(cycle.weeks, 2);
    expect(_firsts(cycle, '2026-12-10', '2027-02-01'), [
      '2026-12-04',
      '2026-12-18',
      '2027-01-01',
      '2027-01-15',
      '2027-01-29',
    ]);
  });

  test('other dates leave the periods of before where they were', () {
    final cycle = BudgetCycle.payday(
      _paydays([
        _terms('2027-03-25', const Monthly(day: 25)),
        _terms('2026-12-28', const Monthly(day: 28)),
      ]),
    );
    expect(_firsts(cycle, '2027-01-01', '2027-05-01'), [
      '2026-12-28',
      '2027-01-28',
      '2027-02-28',
      '2027-03-25',
      '2027-04-25',
    ]);
  });

  test('one that moves makes its period longer, a pause leaves no hole', () {
    List<String> firsts(String next) => _firsts(
      BudgetCycle.payday(
        _paydays([
          _terms('2026-12-28', const Monthly(day: 28)),
          _terms('2027-01-10', const Monthly(day: 5), anchor: next),
        ]),
      ),
      '2027-01-01',
      '2027-04-30',
    );
    expect(firsts('2027-02-05'), [
      '2026-12-28',
      '2027-02-05',
      '2027-03-05',
      '2027-04-05',
    ]);
    expect(firsts('2027-04-05'), [
      '2026-12-28',
      '2027-01-28',
      '2027-02-28',
      '2027-04-05',
    ]);
  });

  test('an income of a quarter, a year or once gives the day of the month', () {
    for (final recurrence in [
      const Monthly(day: 15, every: 3),
      const Yearly(month: 1, day: 15),
      const Once(),
    ]) {
      final cycle = BudgetCycle.payday(
        _paydays([_terms('2027-01-15', recurrence)]),
      );
      expect(cycle.weeks, isNull);
      expect(_firsts(cycle, '2027-01-20', '2027-03-31'), [
        '2027-01-15',
        '2027-02-15',
        '2027-03-15',
      ], reason: '$recurrence');
    }
  });

  test('on what the income expects, whatever its terms were', () {
    final random = Random(20261230);
    for (var round = 0; round < 300; round++) {
      final terms = <Terms>[];
      var from = _d('2026-01-01').addDays(random.nextInt(40));
      for (var n = 0; n <= random.nextInt(4); n++) {
        final isWeekly = random.nextBool();
        final recurrence = isWeekly
            ? Weekly(
                weekdays: [random.nextInt(7) + 1],
                every: random.nextInt(3) + 1,
              )
            : Monthly(day: [1, 5, 28, 29, 31, -1][random.nextInt(6)]);
        // The first date is one of its own, as the form writes it.
        final anchor = recurrence
            .days(from.addDays(random.nextInt(30)), until: from.addDays(120))
            .first;
        terms.add(_terms('$from', recurrence, anchor: '$anchor'));
        from = anchor.addDays(1 + random.nextInt(90));
      }
      final cycle = BudgetCycle.payday(_paydays(terms));
      final due = Series(
        id: 'salary',
        isIncome: true,
        terms: terms,
      ).days(until: _d('2027-12-31'));
      // Between two agreements, those of before while they are whole.
      for (final (at, next) in terms.indexed.skip(1)) {
        final former = terms[at - 1];
        final all = former.recurrence
            .days(former.anchor, until: next.anchor.addDays(120))
            .toList();
        for (final (n, day) in all.indexed) {
          if (day >= next.from && n + 1 < all.length) {
            if (all[n + 1] <= next.anchor) due.add(day);
          }
        }
      }
      due.sort();
      final day = due.first.addDays(random.nextInt(400));
      final before = due.lastWhere((one) => one <= day);
      final next = due.firstWhere((one) => one > day);
      expect(
        cycle.holding(day),
        Period(before, next.addDays(-1)),
        reason: 'round $round, $day',
      );
      final period = cycle.holding(day);
      expect(cycle.before(cycle.after(period)), period);
    }
  });

  test('is the same when it says the same', () {
    Paydays of(String id, int day) => Paydays(
      incomeId: id,
      terms: [_terms('2026-12-28', Monthly(day: day))],
    );
    final one = BudgetCycle.payday(of('a', 28));
    expect(one, BudgetCycle.payday(of('a', 28)));
    expect(one.hashCode, BudgetCycle.payday(of('a', 28)).hashCode);
    expect(one, isNot(BudgetCycle.payday(of('b', 28))));
    expect(one, isNot(BudgetCycle.payday(of('a', 27))));
    expect(one, isNot(const BudgetCycle.monthly()));
  });

  group('in a budget', () {
    test('begins on the last payday that the running period reaches', () {
      final next = BudgetCycle.payday(
        _paydays([_terms('2026-12-28', const Monthly(day: 28))]),
      );
      final calendar = BudgetCalendar(const .monthly())
          .changedTo(next, today: _d('2026-12-10'));
      expect(calendar.changes.single.from, _d('2026-12-28'));
      expect(
        calendar.holding(_d('2026-12-10')),
        Period(_d('2026-12-01'), _d('2026-12-27')),
      );
    });

    test('keeps every day in one period when the payday of a change moves', () {
      // It began on the 28th; the date of that month is now the 20th.
      final calendar = BudgetCalendar(const .monthly(), [
        (
          from: _d('2026-12-28'),
          cycle: BudgetCycle.payday(
            _paydays([_terms('2026-12-20', const Monthly(day: 20))]),
          ),
        ),
      ]);
      expect(
        calendar.holding(_d('2026-12-29')),
        Period(_d('2026-12-28'), _d('2027-01-19')),
      );
      expect(
        calendar.before(calendar.holding(_d('2026-12-29'))),
        Period(_d('2026-12-01'), _d('2026-12-27')),
      );
    });

    test('an amount is in proportion to how long it is for', () {
      final fortnight = BudgetCycle.payday(
        _paydays([
          _terms('2027-01-01', Weekly(weekdays: const [5], every: 2)),
        ]),
      );
      final month = BudgetCycle.payday(
        _paydays([_terms('2026-12-28', const Monthly(day: 28))]),
      );
      Money told(int minor, BudgetCycle from, BudgetCycle to) =>
          inProportion(Money(minor, _eur), from: from, to: to);
      expect(told(40000, const .monthly(), month), Money(40000, _eur));
      expect(told(40000, month, fortnight), Money(18400, _eur));
      expect(told(18400, fortnight, month), Money(40000, _eur));
      expect(told(18400, fortnight, const .weekly()), Money(9200, _eur));
    });

    test('a period of more than a month is not a year', () {
      Pace on(String today) => Pace.of(
        available: Money(10000, _eur),
        spent: Money(9000, _eur),
        period: Period(_d('2026-12-28'), _d('2027-02-04')),
        today: _d(today),
      );
      expect(on('2027-01-15').state, PaceState.runsOut);
    });
  });
}
