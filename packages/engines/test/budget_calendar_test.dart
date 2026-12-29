import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');

Money _e(int minor) => Money(minor, _eur);
Day _d(String day) => Day.parse(day);

const BudgetCycle _months = .monthly();
const BudgetCycle _weeks = .weekly();

Limits _limits(List<(String, int?)> all, {CarryOver carry = .none}) => Limits([
  for (final (from, minor) in all)
    (
      from: _d(from),
      amount: minor == null ? null : _e(minor),
      basis: .accountAmount,
      carry: carry,
    ),
]);

List<(String, int?)> _told(Limits limits) => [
  for (final one in limits.all) ('${one.from}', one.amount?.minor),
];

void main() {
  group('periods through time', () {
    test('eng_011_v_11', () {
      // The last Monday that December reaches is the 28th.
      final calendar = BudgetCalendar(_months)
          .changedTo(_weeks, today: _d('2026-12-08'));
      expect(calendar.changes.single.from, _d('2026-12-28'));
      expect(
        calendar.holding(_d('2026-12-08')),
        Period(_d('2026-12-01'), _d('2026-12-27')),
      );
      expect(
        _told(
          _limits([('2026-11-01', 40000)]).changedTo(
            _weeks,
            held: BudgetCalendar(_months),
            today: _d('2026-12-08'),
          ),
        ),
        [('2026-11-01', 40000), ('2026-12-28', 9200)],
      );
    });

    test('the new kind begins after today', () {
      for (final (held, next, today, start) in [
        // Monday the 28th is today: the next one.
        (_months, _weeks, '2026-12-28', '2027-01-04'),
        (_months, _weeks, '2026-12-27', '2026-12-28'),
        // The 1st of February follows a Sunday.
        (_months, const BudgetCycle.weekly(), '2027-01-31', '2027-02-01'),
        (_weeks, _months, '2026-12-08', '2027-01-01'),
        (_weeks, _months, '2026-12-30', '2027-01-01'),
        (
          _months,
          const BudgetCycle.monthly(startDay: 25),
          '2026-12-08',
          '2026-12-25',
        ),
        (
          _months,
          const BudgetCycle.monthly(startDay: 25),
          '2026-12-25',
          '2027-01-25',
        ),
      ]) {
        expect(
          BudgetCalendar(held).startOf(next, today: _d(today)),
          _d(start),
          reason: today,
        );
      }
    });

    test('every day is in one period, whatever changed', () {
      final calendar = BudgetCalendar(_months, [
        (from: _d('2026-12-28'), cycle: _weeks),
        (from: _d('2027-04-15'), cycle: const .monthly(startDay: 15)),
        (from: _d('2027-04-18'), cycle: const .weekly(startDay: 7)),
      ]);
      var period = calendar.holding(_d('2026-10-05'));
      final days = <int>[];
      for (var n = 0; n < 300; n++) {
        final day = _d('2026-10-05').addDays(n);
        if (day > period.last) {
          final next = calendar.after(period);
          expect(next.first, period.last.addDays(1));
          expect(calendar.before(next), period);
          days.add(period.days);
          period = next;
        }
        expect(calendar.holding(day), period);
      }
      expect(days.take(4), [31, 30, 27, 7]);
      expect(days, contains(3));
      expect(calendar.on(_d('2026-12-27')), _months);
      expect(calendar.on(_d('2026-12-28')), _weeks);
    });

    test('one that has not begun gives its place, or goes away', () {
      final today = _d('2026-12-08');
      final planned = BudgetCalendar(_months).changedTo(_weeks, today: today);
      expect(planned.nextAfter(today)?.cycle, _weeks);
      expect(planned.changedTo(_months, today: today), BudgetCalendar(_months));
      final other = planned.changedTo(
        const .monthly(startDay: 25),
        today: today,
      );
      expect(other.changes, [
        (
          from: _d('2026-12-25'),
          cycle: const BudgetCycle.monthly(startDay: 25),
        ),
      ]);
      // Once it runs, it is one of those that were.
      final later = planned.changedTo(_months, today: _d('2027-01-05'));
      expect(later.changes, [
        (from: _d('2026-12-28'), cycle: _weeks),
        (from: _d('2027-02-01'), cycle: _months),
      ]);
    });

    test('says from when something changes', () {
      final today = _d('2026-12-08');
      final held = BudgetCalendar(_months);
      expect(held.changesFrom(_weeks, today: today), _d('2026-12-28'));
      final planned = held.changedTo(_weeks, today: today);
      expect(planned.changesFrom(_months, today: today), _d('2026-12-28'));
      expect(
        planned.changesFrom(const .monthly(startDay: 25), today: today),
        _d('2026-12-25'),
      );
    });
  });

  group('amounts in proportion', () {
    test('are whole, unless nothing would be left', () {
      Money week(int minor) =>
          inProportion(_e(minor), from: _months, to: _weeks);
      expect(week(40000), _e(9200));
      expect(week(1000), _e(200));
      expect(week(200), _e(46));
      expect(week(1), _e(1));
      expect(inProportion(_e(9200), from: _weeks, to: _months), _e(40000));
      expect(
        inProportion(
          Money(300000, Currency.of('TND')),
          from: _months,
          to: _weeks,
        ),
        Money(69000, Currency.of('TND')),
      );
      expect(
        inProportion(
          _e(40000),
          from: _months,
          to: const .monthly(startDay: 25),
        ),
        _e(40000),
      );
    });
  });

  group('limits', () {
    Limits weekly(Limits limits, {String today = '2026-12-08'}) => limits
        .changedTo(_weeks, held: BudgetCalendar(_months), today: _d(today));

    test('what was said of the next period holds from the new kind on', () {
      expect(
        _told(weekly(_limits([('2026-11-01', 40000), ('2027-01-01', 50000)]))),
        [('2026-11-01', 40000), ('2026-12-28', 11500)],
      );
      expect(
        _told(weekly(_limits([('2026-11-01', 40000), ('2027-01-01', null)]))),
        [('2026-11-01', 40000), ('2026-12-28', null)],
      );
    });

    test('a later one begins with a period of the new kind', () {
      expect(
        _told(weekly(_limits([('2026-11-01', 40000), ('2027-04-01', 50000)]))),
        [('2026-11-01', 40000), ('2026-12-28', 9200), ('2027-04-05', 11500)],
      );
      expect(_told(weekly(_limits([('2027-04-01', 50000)]))), [
        ('2027-04-05', 11500),
      ]);
    });

    test('what is carried into the next period goes into the new one', () {
      final limits = _limits([('2026-11-01', 40000)])
          .withCarry(.carryBoth, from: _d('2027-01-01'));
      final changed = weekly(limits);
      expect(changed.carryInto(_d('2026-12-01')), CarryOver.none);
      expect(changed.carryInto(_d('2026-12-28')), CarryOver.carryBoth);
    });

    test('another first day changes no amount', () {
      final limits = _limits([('2026-11-01', 40000)]);
      expect(
        limits
            .changedTo(
              const .monthly(startDay: 25),
              held: BudgetCalendar(_months),
              today: _d('2026-12-08'),
            )
            .isSameAs(limits),
        isTrue,
      );
    });

    test('a change that is taken back leaves the amounts of before', () {
      final today = _d('2026-12-08');
      final held = BudgetCalendar(_months).changedTo(_weeks, today: today);
      Limits back(Limits limits) =>
          limits.changedTo(_months, held: held, today: today);
      final limits = _limits([('2026-11-01', 40000)]);
      expect(back(weekly(limits)).isSameAs(limits), isTrue);
      // Corrected to 100 a week, only the ledger can tell what it was.
      final corrected = weekly(limits).corrected({_d('2026-12-28'): _e(10000)});
      expect(_told(back(corrected)), [
        ('2026-11-01', 40000),
        ('2027-01-01', 43500),
      ]);
      expect(
        corrected
            .changedTo(_months, held: held, today: today, was: limits)
            .isSameAs(limits),
        isTrue,
      );
      // 500 from January is not forgotten.
      expect(
        _told(
          back(weekly(_limits([('2026-11-01', 40000), ('2027-01-01', 50000)]))),
        ),
        [('2026-11-01', 40000), ('2027-01-01', 50000)],
      );
      // One that was made since is told in months, and one that ended stays so.
      expect(_told(back(_limits([('2026-12-28', 9200)]))), [
        ('2027-01-01', 40000),
      ]);
      expect(
        _told(back(_limits([('2026-11-01', 40000), ('2026-12-28', null)]))),
        [('2026-11-01', 40000), ('2027-01-01', null)],
      );
    });

    test('a change in the place of another is worked out from before both', () {
      final today = _d('2026-12-08');
      final held = BudgetCalendar(_months).changedTo(_weeks, today: today);
      expect(
        _told(
          weekly(_limits([('2026-11-01', 40100)]))
              .changedTo(const .weekly(startDay: 7), held: held, today: today),
        ),
        // The Sunday of the 27th, and 92 again: not 92 of 399.
        [('2026-11-01', 40100), ('2026-12-27', 9200)],
      );
    });

    test('a corrected amount holds until the next one', () {
      final limits = _limits([
        ('2026-11-01', 40000),
        ('2026-12-28', 9200),
        ('2027-01-04', 9200),
        ('2027-04-05', 11500),
      ]);
      expect(limits.amountsAfter(_d('2026-12-08')), [
        (from: _d('2026-12-28'), amount: _e(9200)),
        (from: _d('2027-04-05'), amount: _e(11500)),
      ]);
      expect(_told(limits.corrected({_d('2026-12-28'): _e(10000)})), [
        ('2026-11-01', 40000),
        ('2026-12-28', 10000),
        ('2027-01-04', 10000),
        ('2027-04-05', 11500),
      ]);
    });

    test('an amount said before a change follows it in proportion', () {
      final today = _d('2026-12-08');
      final calendar = BudgetCalendar(_months).changedTo(_weeks, today: today);
      expect(
        _told(
          weekly(_limits([('2026-11-01', 40000)]))
              .withAmountIn(calendar, _e(50000), from: _d('2026-12-01')),
        ),
        [('2026-11-01', 40000), ('2026-12-01', 50000), ('2026-12-28', 11500)],
      );
      expect(
        _told(
          _limits([]).withAmountIn(calendar, _e(10000), from: _d('2026-12-28')),
        ),
        [('2026-12-28', 10000)],
      );
    });

    test('a period that was cut leaves what was not spent to the next', () {
      final calendar = BudgetCalendar(_months)
          .changedTo(_weeks, today: _d('2026-12-08'));
      final limits = weekly(
        _limits([('2026-12-01', 40000)], carry: .carryBoth),
      );
      final state = stateOf(
        limits,
        cycle: calendar,
        period: calendar.holding(_d('2026-12-30')),
        spending: (_) => [
          (
            id: '1',
            day: _d('2026-12-10'),
            amount: _e(35000),
            isOccasional: false,
            isEstimated: false,
            withoutRate: const {},
          ),
        ],
        currency: _eur,
        today: _d('2026-12-30'),
        since: null,
      )!;
      expect(state.limit, _e(9200));
      expect(state.carried, _e(5000));
      expect(state.remaining, _e(14200));
    });
  });
}
