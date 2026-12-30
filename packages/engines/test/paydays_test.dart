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
    // No day is in two of them, and none is in no one.
    expect(periods.after(period).first, period.last.addDays(1));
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

  test('two days a week begin one period', () {
    expect(
      _firsts(
        BudgetCycle.payday(
          _paydays([
            _terms('2026-12-31', Weekly(weekdays: const [1, 4])),
          ]),
        ),
        '2027-01-04',
        '2027-01-20',
      ),
      ['2027-01-04', '2027-01-11', '2027-01-18'],
    );
  });

  test('what was agreed anew before its first date began nothing', () {
    final cycle = BudgetCycle.payday(
      _paydays([
        _terms('2027-01-28', const Monthly(day: 28)),
        _terms('2027-02-10', const Monthly(day: 5), anchor: '2027-03-05'),
        _terms('2027-03-01', const Monthly(day: 20), anchor: '2027-03-20'),
      ]),
    );
    final period = Period(_d('2027-01-28'), _d('2027-03-19'));
    for (final day in [
      '2027-01-28',
      '2027-02-27',
      '2027-03-06',
      '2027-03-19',
    ]) {
      expect(cycle.holding(_d(day)), period, reason: day);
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

  test('no period that began moves, whatever is changed', () {
    final met = {'unpaid': 0, 'not begun': 0, 'closed': 0, 'moved': 0};
    for (var seed = 1; seed <= 400; seed++) {
      final random = Random(seed);
      Recurrence schedule() => switch (random.nextInt(3)) {
        0 => Weekly(
          weekdays: [1 + random.nextInt(7)],
          every: 1 + random.nextInt(2),
        ),
        1 => const Monthly(day: lastDayOfMonth),
        _ => Monthly(day: 1 + random.nextInt(31)),
      };
      // The first date is one of its own, as the form writes it.
      Terms from(Day day) {
        final every = schedule();
        final first = every.days(day, until: day.addDays(60)).first;
        return _terms('$first', every);
      }

      final begins = _d('2026-03-01').addDays(random.nextInt(30));
      final payments = [
        for (var i = 0; i < random.nextInt(8); i++)
          Settlement(
            id: 'p$i',
            day: begins.addDays(random.nextInt(200)),
            accountId: 'account',
            payeeId: 'employer',
            amount: Money(210000, _eur),
            isIncome: true,
          ),
      ];
      final said = <Day, Said>{};
      var terms = [from(begins)];
      var now = begins.addDays(random.nextInt(60) - 20);
      for (
        var turn = 0;
        turn < 5;
        turn++, now = now.addDays(1 + random.nextInt(40))
      ) {
        final series = Series(
          id: 'salary',
          isIncome: true,
          terms: terms,
          said: said,
          endedOn: random.nextInt(5) == 0
              ? now.addDays(-random.nextInt(40))
              : null,
        );
        final dates = follow([series], payments, today: now)['salary']!;
        final settled = lastSettled(dates, today: now);
        final open = firstOpen(dates, today: now)?.day ?? now;
        final least = settled == null || settled < now.addDays(-14)
            ? now.addDays(-14)
            : settled.addDays(1);
        final wish = open.addDays(random.nextInt(40) - 15);
        final next = from(wish < least ? least : wish);
        final keepsOpen = random.nextBool();
        final change = changeTerms(
          series,
          dates,
          next,
          today: now,
          keepsOpen: keepsOpen,
          keepsPast: true,
          overSince: series.endedOn,
        );
        for (final day in change.passed) {
          expect(day, lessThanOrEqualTo(now));
          said[day] = const Skipped();
        }
        final (was, becomes) = (
          BudgetCycle.payday(_paydays(terms)),
          BudgetCycle.payday(_paydays(change.terms)),
        );
        if (change.passed.isNotEmpty) met['unpaid'] = met['unpaid']! + 1;
        if (terms.first.anchor > now) met['not begun'] = met['not begun']! + 1;
        if (series.endedOn != null) met['closed'] = met['closed']! + 1;
        if (was != becomes) met['moved'] = met['moved']! + 1;
        for (var back = 0; back < 150; back++) {
          final day = now.addDays(-back);
          // The user says that one began since.
          if (day >= next.anchor) continue;
          final (old, given) = (was.holding(day), becomes.holding(day));
          final why = '$seed, $turn: $day on $now';
          // Put off again, what goes on until then goes on for longer.
          final isAgain = terms.length > 1 && terms.last.anchor > now;
          if (isAgain && old.last >= now) {
            expect(given.first, greaterThanOrEqualTo(old.first), reason: why);
            continue;
          }
          expect(given.first, old.first, reason: why);
          if (old.last < now && old.last < next.anchor) {
            expect(given, old, reason: why);
          }
        }
        terms = change.terms;
        // Nothing waits before the new date, but what the user leaves open.
        final then = follow(
          [Series(id: 'salary', isIncome: true, terms: terms, said: said)],
          payments,
          today: now,
        )['salary']!;
        final waits = {
          for (final one in dates)
            if (one.isOpen) one.day,
        };
        for (final one in then) {
          if (one.day >= next.anchor || one.day > now || !one.isOpen) continue;
          expect(waits, contains(one.day), reason: '$seed, $turn');
          expect(
            keepsOpen || settled != null && one.day <= settled,
            isTrue,
            reason: '$seed, $turn: ${one.day}',
          );
        }
      }
    }
    expect(met.values, everyElement(greaterThan(60)), reason: '$met');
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

    test('a change waits for a payday that is a little later', () {
      BudgetCalendar of(List<String> since, String payday) =>
          BudgetCalendar(const .monthly(), [
            (
              from: _d(since.first),
              cycle: BudgetCycle.payday(
                _paydays([_terms(payday, Monthly(day: _d(payday).day))]),
              ),
            ),
            for (final day in since.skip(1))
              (from: _d(day), cycle: const .weekly()),
          ]);
      final later = of(['2026-12-28'], '2026-12-30');
      expect(_firsts(later, '2026-12-08', '2027-01-30'), [
        '2026-12-01',
        '2026-12-30',
        '2027-01-30',
      ]);
      expect(later.on(_d('2026-12-29')), const BudgetCycle.monthly());
      final change = later.nextAfter(_d('2026-12-29'))!;
      expect(change.from, _d('2026-12-28'));
      expect(later.beginOf(change), _d('2026-12-30'));
      expect(
        later.changedTo(const .monthly(), today: _d('2026-12-29')).changes,
        isEmpty,
      );
      // More than half of one is a period, and one that another change ends
      // before it began is none.
      expect(
        _firsts(of(['2026-12-28'], '2027-01-14'), '2026-12-08', '2027-01-14'),
        ['2026-12-01', '2026-12-28', '2027-01-14'],
      );
      expect(
        _firsts(
          of(['2026-12-28', '2026-12-29'], '2026-12-31'),
          '2026-12-08',
          '2027-01-05',
        ),
        ['2026-12-01', '2026-12-29', '2027-01-04'],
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
