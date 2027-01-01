import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Day _today = Day(2026, 9, 30);

final Currency _eur = Currency.of('EUR');
Money _e(num euros) => Money((euros * 100).round(), _eur);

PocketFlow _flow(FlowKind kind, Day day, num? euros) => PocketFlow(
  kind: kind,
  day: day,
  amount: euros == null ? null : _e(euros),
  seriesId: 'x',
);

final List<PocketFlow> _salaries = [
  for (final month in [10, 11, 12])
    _flow(.sureIncome, Day(2026, month, 5), 2000),
];
final List<PocketFlow> _rents = [
  for (final month in [10, 11, 12]) _flow(.out, Day(2026, month, 3), 650),
];

UsualWeek _week(num typical, num low, num high) => UsualWeek(
  occasional: _e(0),
  weeks: 8,
  purchases: 40,
  typical: _e(typical),
  low: _e(low),
  high: _e(high),
);

YearEnd _year({
  num result = 1800,
  num recorded = 0,
  int months = 9,
  List<PocketFlow>? flows,
  Week? week,
  Day? today,
  LimitsAhead? limits,
}) => YearEnd.of(
  result: _e(result),
  recorded: _e(recorded),
  wholeMonths: months,
  flows: flows ?? [..._salaries, ..._rents],
  week: week ?? _week(210, 180, 240),
  today: today ?? _today,
  limits: limits,
);

YearEstimate _known(YearEnd end) => end as YearEstimate;

void main() {
  group('ENG-030, the end of the year', () {
    // At the usual pace.
    test('eng_030_v_2', () {
      final end = _known(_year());
      expect(end.daysLeft, 92);
      expect(end.income, _e(6000));
      expect(end.bills, _e(1950));
      expect(end.usual, _e(2760));
      expect(end.atUsualPace, (
        expected: _e(3090),
        low: _e(2695.71),
        high: _e(3484.29),
      ));
    });

    // If the budgets are kept.
    test('eng_030_v_3', () {
      final end = _known(
        _year(
          limits: (
            all: [(categoryId: 'food', groupId: 'daily', amount: _e(1800))],
            bills: [(categoryId: 'rent', groupId: 'home', amount: _e(1950))],
            recorded: [],
            others: _week(0, 0, 0),
          ),
        ),
      );
      expect(end.kept!.expected.expected, _e(4050));
      expect(end.kept!.limits, _e(1800));
      expect(end.kept!.bills, _e(1950));
      expect(end.kept!.usual, _e(0));
    });

    // It waits for three whole months.
    test('eng_030_v_4', () {
      expect(
        _year(months: 2),
        isA<YearWaits>()
            .having((it) => it.wholeMonths, 'months', 2)
            .having((it) => it.week, 'week', isNull),
      );
    });

    test('it waits for what is usual, and says what is there', () {
      final end = _year(
        week: Learning(weeks: 3, purchases: 12, occasional: _e(0)),
      );
      expect(
        end,
        isA<YearWaits>()
            .having((it) => it.wholeMonths, 'months', 9)
            .having((it) => it.week?.weeks, 'weeks', 3),
      );
    });

    test('income that nobody counts on is told apart', () {
      final end = _known(
        _year(
          flows: [..._salaries, _flow(.otherIncome, Day(2026, 12, 20), 500)],
        ),
      );
      expect(end.income, _e(6000));
      expect(end.notCounted.single.amount, _e(500));
    });

    test('a bill without a known amount is told apart', () {
      final end = _known(
        _year(flows: [..._rents, _flow(.out, Day(2026, 11, 1), null)]),
      );
      expect(end.bills, _e(1950));
      expect(end.notCounted, hasLength(1));
    });

    test('a late bill is still to be paid, late income is not counted', () {
      final end = _known(
        _year(
          flows: [
            _flow(.out, Day(2026, 9, 20), 40),
            _flow(.sureIncome, Day(2026, 9, 25), 300),
          ],
        ),
      );
      expect(end.bills, _e(40));
      expect(end.income, _e(0));
      expect(end.notCounted.single.amount, _e(300));
    });

    test('an income in the balance for now is counted, one put off is not', () {
      final end = _known(
        _year(
          flows: [
            _flow(.toCheck, Day(2026, 9, 25), 300),
            PocketFlow(
              kind: .sureIncome,
              day: _today,
              amount: _e(500),
              isLate: true,
            ),
          ],
        ),
      );
      expect(end.income, _e(300));
      expect(end.notCounted.single.amount, _e(500));
    });

    test('nothing of the next year is in it', () {
      final end = _known(
        _year(
          flows: [
            _flow(.out, Day(2026, 12, 31), 10),
            _flow(.out, Day(2027, 1, 1), 20),
            _flow(.otherIncome, Day(2027, 1, 1), 20),
          ],
        ),
      );
      expect(end.bills, _e(10));
      expect(end.notCounted, isEmpty);
    });

    test('what is already written down for later counts as it is', () {
      expect(
        _known(_year(recorded: -120)).atUsualPace.expected,
        _e(3090 - 120),
      );
    });

    test('on the last day it is the result', () {
      final end = _known(_year(today: Day(2026, 12, 31), flows: const []));
      expect(end.daysLeft, 0);
      expect(end.atUsualPace, (
        expected: _e(1800),
        low: _e(1800),
        high: _e(1800),
      ));
    });

    test('the parts add up', () {
      final end = _known(_year(recorded: 55.55, week: _week(33.33, 1.01, 99)));
      expect(
        end.result + end.recorded + end.income - end.bills - end.usual,
        end.atUsualPace.expected,
      );
    });
  });

  group('ENG-030 rule 3, the limits', () {
    LimitsAhead ahead(
      List<({String categoryId, String? groupId, num amount})> all, {
      List<({String categoryId, String? groupId, num amount})> bills = const [],
      List<({String categoryId, String? groupId, num amount})> recorded =
          const [],
      UsualWeek? others,
    }) => (
      all: [
        for (final one in all)
          (
            categoryId: one.categoryId,
            groupId: one.groupId,
            amount: _e(one.amount),
          ),
      ],
      bills: [
        for (final one in bills)
          (
            categoryId: one.categoryId,
            groupId: one.groupId,
            amount: _e(one.amount),
          ),
      ],
      recorded: [
        for (final one in recorded)
          (
            categoryId: one.categoryId,
            groupId: one.groupId,
            amount: _e(one.amount),
          ),
      ],
      others: others ?? _week(70, 63, 77),
    );

    KeptYear kept(LimitsAhead limits) => _known(_year(limits: limits)).kept!;

    test('no limit: there is no second figure', () {
      expect(_known(_year(limits: ahead(const []))).kept, isNull);
      expect(_known(_year()).kept, isNull);
    });

    test('the other categories go on as usual', () {
      final it = kept(
        ahead([(categoryId: 'food', groupId: 'daily', amount: 900)]),
      );
      expect(it.usual, _e(920));
      expect(it.expected.expected, _e(1800 + 6000 - 1950 - 900 - 920));
      expect(it.expected.low, _e(1800 + 6000 - 1950 - 900 - 1012));
      expect(it.expected.high, _e(1800 + 6000 - 1950 - 900 - 828));
    });

    test('a bill inside a limit is not paid twice', () {
      final it = kept(
        ahead(
          [(categoryId: 'rent', groupId: 'home', amount: 2100)],
          bills: [(categoryId: 'rent', groupId: 'home', amount: 1950)],
        ),
      );
      expect(it.limits, _e(2100));
      expect(it.bills, _e(0));
    });

    test('nor an expense that is written down for later', () {
      final limits = ahead(
        [(categoryId: 'food', groupId: 'daily', amount: 900)],
        recorded: [(categoryId: 'food', groupId: 'daily', amount: 50)],
      );
      final it = _known(_year(recorded: -80, limits: limits)).kept!;
      expect(it.recorded, _e(-30));
      expect(it.bills, _e(1950));
      expect(it.expected.expected, _e(1800 - 30 + 6000 - 1950 - 900 - 920));
    });

    test('a limit that its own bills pass costs these bills', () {
      final it = kept(
        ahead(
          [(categoryId: 'rent', groupId: 'home', amount: 1500)],
          bills: [(categoryId: 'rent', groupId: 'home', amount: 1950)],
        ),
      );
      expect(it.limits, _e(1950));
      expect(it.bills, _e(0));
    });

    test('a group with a limit holds its categories', () {
      final it = kept(
        ahead(
          [
            (categoryId: 'home', groupId: null, amount: 3000),
            (categoryId: 'rent', groupId: 'home', amount: 2100),
          ],
          bills: [(categoryId: 'power', groupId: 'home', amount: 300)],
        ),
      );
      expect(it.limits, _e(3000));
      expect(it.bills, _e(1950 - 300));
    });

    test('of the limits of a period and of the year, the tighter one', () {
      final it = kept(
        ahead([
          (categoryId: 'food', groupId: 'daily', amount: 900),
          (categoryId: 'food', groupId: 'daily', amount: 700),
        ]),
      );
      expect(it.limits, _e(700));
    });

    test('the parts add up', () {
      final it = kept(
        ahead(
          [(categoryId: 'rent', groupId: 'home', amount: 2100)],
          bills: [
            (categoryId: 'rent', groupId: 'home', amount: 650),
            (categoryId: 'gym', groupId: 'fun', amount: 1300),
          ],
        ),
      );
      expect(it.bills, _e(1300));
      expect(
        it.expected.expected,
        _e(1800 + 6000) - it.bills - it.limits - it.usual,
      );
    });
  });

  group('ENG-030 rule 3, what a limit allows until the end of the year', () {
    const cycle = BudgetCycle.monthly();
    Limits limits(Map<Day, num?> amounts, {CarryOver carry = .none}) => Limits([
      for (final MapEntry(:key, :value) in amounts.entries)
        (
          from: key,
          amount: value == null ? null : _e(value),
          basis: .accountAmount,
          carry: carry,
        ),
    ]);
    Money? until(
      Limits all, {
      num remaining = 0,
      Periods? periods = cycle,
      Period? period,
      Day? today,
    }) => limitAhead(
      all,
      periods: periods,
      period: period ?? Period(Day(2026, 9, 1), Day(2026, 9, 30)),
      remaining: _e(remaining),
      today: today ?? _today,
    );

    test('what is left of the period, then each one to come', () {
      final all = limits({Day(2026, 1, 1): 600});
      expect(until(all), _e(1800));
      expect(until(all, remaining: 45.5), _e(1845.5));
    });

    test('a limit that is over leaves nothing, and takes nothing', () {
      expect(until(limits({Day(2026, 1, 1): 600}), remaining: -80), _e(1800));
    });

    test('what is over is taken off the next ones, when it is wanted', () {
      final all = limits({Day(2026, 1, 1): 600}, carry: .carryBoth);
      expect(until(all, remaining: -80), _e(1720));
      // More than a whole period: the next one leaves nothing either.
      expect(until(all, remaining: -700), _e(1100));
      expect(until(all, remaining: 45.5), _e(1845.5));
      expect(
        until(
          limits({Day(2026, 1, 1): 600}, carry: .carrySurplus),
          remaining: -80,
        ),
        _e(1800),
      );
    });

    test('another amount from a later period on', () {
      expect(
        until(limits({Day(2026, 1, 1): 600, Day(2026, 12, 1): 900})),
        _e(2100),
      );
    });

    test('one that ends before the year is no limit until its end', () {
      expect(
        until(limits({Day(2026, 1, 1): 600, Day(2026, 11, 1): null})),
        isNull,
      );
    });

    test('a period that goes over the end of the year is cut', () {
      // From 25 December to 24 January, seven of its 31 days are in the year.
      expect(
        until(
          limits({Day(2026, 1, 25): 620}),
          periods: const BudgetCycle.monthly(startDay: 25),
          period: Period(Day(2026, 9, 25), Day(2026, 10, 24)),
          remaining: 100,
        ),
        _e(100 + 620 + 620 + 140),
      );
    });

    test('so is what is left of the one that runs', () {
      // 28 December: 4 of the 28 days that are left, today among them.
      expect(
        until(
          limits({Day(2026, 1, 25): 620}),
          periods: const BudgetCycle.monthly(startDay: 25),
          period: Period(Day(2026, 12, 25), Day(2027, 1, 24)),
          remaining: 560,
          today: Day(2026, 12, 28),
        ),
        _e(80),
      );
    });

    test('a limit of the year has what is left of it', () {
      expect(
        until(
          limits({Day(2026, 1, 1): 1200}),
          periods: null,
          period: Period.year(2026),
          remaining: 310,
        ),
        _e(310),
      );
    });
  });

  group('ENG-030 rule 1, the end of the month', () {
    Horizon horizon(Day today, {Week? week}) => Horizon.of(
      balance: _e(3000),
      buffer: _e(0),
      flows: [_flow(.out, Day(2026, 9, 20), 650)],
      week: week ?? _week(70, 63, 77),
      today: today,
    );

    // The horizon of the first vector of ENG-010: its day 12 ends the month.
    test('eng_030_v_1', () {
      final today = Day(2026, 9, 18);
      final end = Horizon.of(
        balance: _e(1240),
        buffer: _e(0),
        flows: [
          _flow(.out, today.addDays(4), 650),
          _flow(.sureIncome, today.addDays(12), 2100),
        ],
        week: _week(210, 210, 210),
        today: today,
      ).endOfMonth;
      expect(end.day, Day(2026, 9, 30));
      expect(end.expected, _e(2330));
    });

    test('is the day of the horizon', () {
      final end = horizon(Day(2026, 9, 10)).endOfMonth;
      expect(end.day, Day(2026, 9, 30));
      expect(end.expected, _e(3000 - 650 - 200));
      expect(end.low, _e(3000 - 650 - 220));
      expect(end.high, _e(3000 - 650 - 180));
    });

    test('on the last day it is the balance', () {
      final end = horizon(Day(2026, 9, 30)).endOfMonth;
      expect(end.day, Day(2026, 9, 30));
      expect(end.expected, _e(3000 - 650));
    });

    test('from the first day of a month of 31 days', () {
      expect(horizon(Day(2026, 10, 1)).endOfMonth.day, Day(2026, 10, 31));
    });
  });
}
