import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');

Money _e(int minor) => Money(minor, _eur);
Day _d(String day) => Day.parse(day);

const BudgetCycle _months = .monthly();

/// April 2027 has 30 days.
final Period _april = _months.holding(Day(2027, 4, 1));

Pace _pace({
  required int limit,
  required int spent,
  required Day today,
  Period? period,
  List<Spell> earlier = const [],
}) => Pace.of(
  available: _e(limit),
  spent: _e(spent),
  period: period ?? _april,
  today: today,
  earlier: earlier,
);

final Currency _tnd = Currency.of('TND');

Money _t(int minor) => Money(minor, _tnd);

int _made = 0;

MonthEntry _entry(
  Money amount, {
  String? id,
  String day = '2027-04-10',
  String category = 'food',
  CategoryKind? kind = .expense,
  List<MonthPart>? parts,
  Money? price,
  bool isKnown = true,
  bool isEstimated = false,
  bool isOccasional = false,
  Repayments? repaid,
}) => MonthEntry(
  id: id ?? 'e${_made++}',
  day: _d(day),
  currency: amount.currency,
  parts:
      parts ??
      [
        (
          amount: amount,
          kind: kind,
          categoryId: category,
          personId: null,
          original: null,
        ),
      ],
  original: price,
  isKnown: isKnown,
  isEstimated: isEstimated,
  isOccasional: isOccasional,
  repaid: repaid,
);

Repayments _repaid(
  Money cost,
  Money back, {
  bool isEstimated = false,
  List<String> withoutRate = const [],
}) => (
  sum: CameBack.of(cost, [
    (value: Converted(back, null), isEstimated: isEstimated),
  ]),
  last: (id: 'back', day: _d('2027-05-02')),
  withoutRate: withoutRate,
);

List<Spending> _spending(
  List<MonthEntry> entries, {
  Set<String?> categories = const {'food'},
  Currency? currency,
  CountBasis basis = .accountAmount,
}) => spendingOf(
  entries,
  categories: categories,
  currency: currency ?? _eur,
  basis: basis,
);

/// What a line on food counts, all days together.
Money _counted(
  List<MonthEntry> entries, {
  Set<String?> categories = const {'food'},
  Currency? currency,
  CountBasis basis = .accountAmount,
}) => Money.sum(
  _spending(
    entries,
    categories: categories,
    currency: currency,
    basis: basis,
  ).map((one) => one.amount),
  currency ?? _eur,
);

Limits _limits(List<(String, int?)> all, {CarryOver carry = .none}) => Limits([
  for (final (from, minor) in all)
    (
      from: _d(from),
      amount: minor == null ? null : _e(minor),
      basis: .accountAmount,
      carry: carry,
    ),
]);

LineState? _state(
  Limits limits,
  List<MonthEntry> entries, {
  String on = '2027-04-10',
  String today = '2027-04-10',
  BudgetCycle? cycle = _months,
  String? since,
  bool isWithoutOccasional = false,
}) => stateOf(
  limits,
  cycle: cycle,
  period: cycle?.holding(_d(on)) ?? Period.year(_d(on).year),
  spending: (basis) => _spending(entries, basis: basis),
  currency: _eur,
  today: _d(today),
  since: since == null ? null : _d(since),
  isWithoutOccasional: isWithoutOccasional,
);

void main() {
  group('periods', () {
    test('a month from its first day', () {
      expect(_april.first, _d('2027-04-01'));
      expect(_april.last, _d('2027-04-30'));
      expect(_april.days, 30);
      expect(_months.after(_april).last, _d('2027-05-31'));
      expect(_months.before(_april).first, _d('2027-03-01'));
    });

    test('a month from another day, over the end of a year', () {
      const cycle = BudgetCycle.monthly(startDay: 25);
      final period = cycle.holding(_d('2027-01-24'));
      expect(period, Period(_d('2026-12-25'), _d('2027-01-24')));
      expect(cycle.holding(_d('2027-01-25')).first, _d('2027-01-25'));
      expect(cycle.after(period), Period(_d('2027-01-25'), _d('2027-02-24')));
      // February has every day a month can start on.
      const last = BudgetCycle.monthly(startDay: 28);
      expect(
        last.holding(_d('2027-02-28')),
        Period(_d('2027-02-28'), _d('2027-03-27')),
      );
    });

    test('a week from the day it starts on', () {
      // 29 December 2026 is a Tuesday.
      for (final (start, first) in [
        (1, '2026-12-28'),
        (2, '2026-12-29'),
        (3, '2026-12-23'),
        (7, '2026-12-27'),
      ]) {
        final cycle = BudgetCycle.weekly(startDay: start);
        final period = cycle.holding(_d('2026-12-29'));
        expect(period.first, _d(first));
        expect(period.days, 7);
        expect(cycle.after(period).first, period.first.addDays(7));
      }
    });

    test('every day is in one period, and the next begins the day after', () {
      for (final cycle in [
        for (final day in [1, 15, 28]) BudgetCycle.monthly(startDay: day),
        for (final day in [1, 4, 7]) BudgetCycle.weekly(startDay: day),
      ]) {
        var period = cycle.holding(_d('2026-01-01'));
        for (var n = 0; n < 800; n++) {
          final day = _d('2026-01-01').addDays(n);
          if (day > period.last) {
            final next = cycle.after(period);
            expect(next.first, period.last.addDays(1));
            expect(cycle.before(next), period);
            period = next;
          }
          expect(cycle.holding(day), period);
          expect(period.holds(day), isTrue);
        }
      }
    });

    test('a year is the one of the calendar', () {
      final year = Period.year(2027);
      expect(year, Period(_d('2027-01-01'), _d('2027-12-31')));
      expect(year.days, 365);
      expect(Period.year(2028).days, 366);
    });
  });

  group('pace', () {
    test('takes nothing from a period in another currency', () {
      expect(
        () => Pace.of(
          available: _e(40000),
          spent: _e(1000),
          period: Period(_d('2027-04-01'), _d('2027-04-30')),
          today: _d('2027-04-10'),
          earlier: [
            for (var i = 0; i < 3; i++)
              (spent: Money(1000, Currency.of('TND')), days: 30),
          ],
        ),
        throwsArgumentError,
      );
    });

    // Half is gone on day 10.
    test('eng_011_v_1', () {
      final pace = _pace(limit: 40000, spent: 20000, today: _d('2027-04-10'));
      expect(pace.perDay, _e(2000));
      expect(pace.projected, _e(60000));
      expect(pace.runsOutOn, _d('2027-04-20'));
      expect(pace.state, PaceState.runsOut);
    });

    // Nothing is said on day 5.
    test('eng_011_v_2', () {
      final pace = _pace(limit: 40000, spent: 10000, today: _d('2027-04-05'));
      expect(pace.state, isNull);
      // 8 days are a quarter of 30, 7 are not.
      Pace on(int day) =>
          _pace(limit: 40000, spent: 20000, today: Day(2027, 4, day));
      expect(on(7).state, isNull);
      expect(on(8).state, PaceState.runsOut);
      // Of 28 days, 7 are just a quarter.
      final february = _months.holding(_d('2027-02-01'));
      expect(
        _pace(
          limit: 40000,
          spent: 20000,
          today: _d('2027-02-07'),
          period: february,
        ).state,
        PaceState.runsOut,
      );
    });

    // The usual days weigh in.
    test('eng_011_v_5', () {
      final pace = _pace(
        limit: 40000,
        spent: 15000,
        today: _d('2027-04-15'),
        earlier: [
          (spent: _e(31000), days: 31),
          (spent: _e(28000), days: 28),
          (spent: _e(31000), days: 31),
        ],
      );
      expect(pace.perDay, _e(1000));
      expect(pace.projected, _e(30000));
      expect(pace.runsOutOn, isNull);
      expect(pace.state, PaceState.onTrack);
    });

    // A year on 1 May.
    test('eng_011_v_6', () {
      Pace on(Day today, int spent) => _pace(
        limit: 120000,
        spent: spent,
        today: today,
        period: Period.year(2027),
      );
      final pace = on(_d('2027-05-01'), 70000);
      expect(pace.perDay, _e(579));
      expect(pace.projected, _e(211157));
      expect(pace.runsOutOn, _d('2027-05-01').addDays(86));
      expect(pace.state, PaceState.runsOut);
      // Nothing but "over" before 1 April.
      expect(on(_d('2027-03-31'), 70000).state, isNull);
      expect(on(_d('2027-03-31'), 120001).state, PaceState.over);
      expect(on(_d('2027-04-01'), 70000).state, PaceState.runsOut);
    });

    test('the rate goes from the usual one to the one of now', () {
      // 10,00 a day before, 20,00 a day now.
      Pace on(int day, {int periods = 3}) => _pace(
        limit: 100000,
        spent: 2000 * day,
        today: Day(2027, 4, day),
        earlier: List.filled(periods, (spent: _e(30000), days: 30)),
      );
      expect(on(3).perDay, _e(1100));
      expect(on(15).perDay, _e(1500));
      expect(on(30).perDay, _e(2000));
      // Two periods are no history.
      expect(on(15, periods: 2).perDay, _e(2000));
    });

    test('"over" begins beyond the last cent, on any day', () {
      Pace on(int day, int spent) =>
          _pace(limit: 40000, spent: spent, today: Day(2027, 4, day));
      expect(on(1, 40001).state, PaceState.over);
      expect(on(1, 40000).state, isNull);
      expect(on(30, 40000).state, PaceState.onTrack);
      final all = on(20, 40000);
      expect(all.state, PaceState.runsOut);
      expect(all.runsOutOn, Day(2027, 4, 20));
      expect(on(20, 40001).runsOutOn, isNull);
    });

    test('it runs out at least 3 days before the end, or 30 in a year', () {
      // 27 days at 10,00: the 27th is 3 days before the end of April.
      Pace april(int limit) =>
          _pace(limit: limit, spent: 10000, today: _d('2027-04-10'));
      expect(april(27999).runsOutOn, _d('2027-04-27'));
      expect(april(27999).state, PaceState.runsOut);
      expect(april(28000).runsOutOn, _d('2027-04-28'));
      expect(april(28000).state, PaceState.onTrack);
      expect(april(30000).runsOutOn, isNull);

      // One euro a day until 30 June, day 181.
      Pace year(int limit) => _pace(
        limit: limit,
        spent: 18100,
        today: _d('2027-06-30'),
        period: Period.year(2027),
      );
      expect(year(33500).runsOutOn, _d('2027-12-01'));
      expect(year(33500).state, PaceState.runsOut);
      expect(year(33600).state, PaceState.onTrack);
    });

    test('nothing spent, or more given back than spent, never runs out', () {
      for (final spent in [0, -5000]) {
        final pace = _pace(limit: 40000, spent: spent, today: _d('2027-04-20'));
        expect(pace.perDay, _e(0));
        expect(pace.projected, _e(spent));
        expect(pace.runsOutOn, isNull);
        expect(pace.state, PaceState.onTrack);
      }
    });

    test('a period that is over was kept, or not', () {
      Pace after(int spent) =>
          _pace(limit: 40000, spent: spent, today: _d('2027-06-10'));
      expect(after(40000).state, PaceState.onTrack);
      expect(after(40000).runsOutOn, isNull);
      expect(after(40000).projected, _e(40000));
      expect(after(40001).state, PaceState.over);
    });

    test('one that has not begun says nothing', () {
      final pace = _pace(limit: 40000, spent: 0, today: _d('2027-03-31'));
      expect(pace.state, isNull);
      expect(pace.perDay, _e(0));
      expect(pace.projected, _e(0));
    });
  });

  test('the usual day is a median, which one large purchase does not move', () {
    Pace after(List<int> spent) => _pace(
      limit: 40000,
      spent: 10000,
      today: _d('2027-04-10'),
      earlier: [for (final one in spent) (spent: _e(one), days: 30)],
    );
    expect(after([30000, 300000, 30000]).perDay, _e(1000));
    expect(after([30000, 300000, 30000]).state, PaceState.onTrack);
    // Of an even number, half way between the two of the middle.
    expect(after([300000, 30000, 60000, 0]).perDay, _e(1333));
  });

  group('what counts', () {
    // A price in dinars paid with a card in euros.
    test('eng_011_v_3', () {
      final entries = [_entry(_e(-3000), price: _t(-100000))];
      for (final (basis, dinars, euros) in [
        (CountBasis.accountAmount, 0, 3000),
        (CountBasis.originalAmount, 100000, 0),
      ]) {
        expect(_counted(entries, currency: _tnd, basis: basis), _t(dinars));
        expect(_counted(entries, basis: basis), _e(euros));
      }
      // Paid from an account in dinars, it counts in both.
      final cash = [_entry(_t(-7000))];
      for (final basis in CountBasis.values) {
        expect(_counted(cash, currency: _tnd, basis: basis), _t(7000));
      }
    });

    // A refund lowers what was spent.
    test('eng_011_v_4', () {
      expect(_counted([_entry(_e(-5000)), _entry(_e(2000))]), _e(3000));
    });

    // What was paid back is taken off its purchase.
    test('eng_011_v_7', () {
      final entries = [
        _entry(
          _e(-5000),
          day: '2027-03-20',
          repaid: _repaid(_e(5000), _e(3500)),
        ),
      ];
      final limits = _limits([('2027-03-01', 40000)]);
      expect(_state(limits, entries, on: '2027-03-01')!.spent, _e(1500));
      expect(_state(limits, entries)!.spent, _e(0));
    });

    test('only the parts that are expenses of the categories', () {
      MonthPart part(int minor, String? category, CategoryKind? kind) => (
        amount: _e(minor),
        kind: kind,
        categoryId: category,
        personId: null,
        original: null,
      );
      final entries = [
        _entry(
          _e(-10000),
          parts: [
            part(-6000, 'food', .expense),
            part(-3000, 'bakery', .expense),
            part(-1000, 'home', .expense),
          ],
        ),
        _entry(_e(-500), kind: .transfer),
        _entry(_e(700), kind: .income),
        _entry(_e(-900), category: 'none', kind: null),
      ];
      expect(_counted(entries), _e(6000));
      expect(_counted(entries, categories: {'food', 'bakery'}), _e(9000));
      expect(_spending(entries, categories: {'rent'}), isEmpty);
    });

    test('what left without a category, for a line on just that', () {
      MonthPart part(int minor, String? category, CategoryKind? kind) => (
        amount: _e(minor),
        kind: kind,
        categoryId: category,
        personId: null,
        original: null,
      );
      final entries = [
        _entry(_e(-900), category: 'none', kind: null),
        _entry(
          _e(-500),
          parts: [part(-200, 'food', .expense), part(-300, null, null)],
        ),
        // It came in: it is no expense, and gives nothing back.
        _entry(_e(5000), category: 'none', kind: null),
      ];
      expect(_counted(entries, categories: {'none', null}), _e(1200));
      expect(_counted(entries, categories: {'food'}), _e(200));
      // One that waits for a rate says so.
      final waits = _entry(
        _e(0),
        id: 'waits',
        category: 'none',
        kind: null,
        price: _t(-9000),
        isKnown: false,
      );
      final came = _entry(
        _e(0),
        category: 'none',
        kind: null,
        price: _t(9000),
        isKnown: false,
      );
      expect(
        _spending([waits, came], categories: {'none', null}).single.withoutRate,
        {'waits'},
      );
    });

    test('each part has its share of the price, and of what came back', () {
      MonthPart part(int minor, String category, [int? price]) => (
        amount: _e(minor),
        kind: .expense,
        categoryId: category,
        personId: null,
        original: price == null ? null : _t(price),
      );
      Money dinars(List<MonthPart> parts, {Repayments? repaid}) => _counted(
        [_entry(_e(-3000), price: _t(-100000), parts: parts, repaid: repaid)],
        currency: _tnd,
        basis: .originalAmount,
      );
      expect(dinars([part(-1000, 'food'), part(-2000, 'home')]), _t(33333));
      final typed = [part(-1000, 'food', -40000), part(-2000, 'home', -60000)];
      expect(dinars(typed), _t(40000));
      expect(dinars(typed, repaid: _repaid(_e(3000), _e(1500))), _t(20000));
      expect(dinars(typed, repaid: _repaid(_e(3000), _e(3000))), _t(0));
    });

    test('a part without a category that is worth no cent has its price', () {
      MonthPart part(int minor, int price) => (
        amount: _e(minor),
        kind: null,
        categoryId: null,
        personId: null,
        original: _t(price),
      );
      Money left(Money whole, Money price, List<MonthPart> parts) => _counted(
        [_entry(whole, price: price, parts: parts)],
        categories: {null},
        currency: _tnd,
        basis: .originalAmount,
      );
      expect(
        left(_e(-1000), _t(-40004), [part(-1000, -40000), part(0, -4)]),
        _t(40004),
      );
      expect(left(_e(0), _t(-4), [part(0, -4)]), _t(4));
      expect(left(_e(0), _t(4), [part(0, 4)]), _t(0));
    });

    test('a price is known without a rate, until money comes back for it', () {
      MonthEntry bought({Repayments? repaid}) => _entry(
        _e(0),
        id: 'souk',
        price: _t(-100000),
        isKnown: false,
        repaid: repaid,
      );
      Spending dinars(MonthEntry entry) =>
          _spending([entry], currency: _tnd, basis: .originalAmount).single;
      expect(dinars(bought()).amount, _t(100000));
      expect(dinars(bought()).withoutRate, isEmpty);
      final back = bought(repaid: (sum: null, last: null, withoutRate: ['b']));
      expect(dinars(back).withoutRate, {'souk', 'b'});
      expect(_spending([bought()]).single.withoutRate, {'souk'});
      expect(_spending([bought()]).single.amount, _e(0));
    });

    test('an estimate is said where one was used', () {
      final entries = [
        _entry(_e(-3000), price: _t(-100000), isEstimated: true),
      ];
      expect(_spending(entries).single.isEstimated, isTrue);
      expect(
        _spending(
          entries,
          currency: _tnd,
          basis: .originalAmount,
        ).single.isEstimated,
        isFalse,
      );
      final repaid = _entry(
        _e(-3000),
        repaid: _repaid(_e(3000), _e(1000), isEstimated: true),
      );
      expect(_state(_limits([('2027-04-01', 1)]), [repaid])!.isEstimated, true);
    });
  });

  group('limits', () {
    test('the latest one that begins before the period is in force', () {
      final limits = _limits([('2027-06-01', 50000), ('2027-03-01', 40000)]);
      Money? on(String day) => _state(limits, const [], on: day)?.limit;
      expect(on('2027-02-10'), isNull);
      expect(on('2027-03-10'), _e(40000));
      expect(on('2027-05-31'), _e(40000));
      expect(on('2027-06-01'), _e(50000));
    });

    test('a limit that ends leaves the periods before as they were', () {
      final limits = _limits([('2027-03-01', 40000), ('2027-05-01', null)]);
      expect(_state(limits, const [], on: '2027-04-30')!.limit, _e(40000));
      expect(_state(limits, const [], on: '2027-05-10'), isNull);
    });

    test('what counts can change without the amounts that come later', () {
      final changed = _limits([('2027-01-01', 40000), ('2027-03-01', 60000)])
          .withBasis(.originalAmount, from: _d('2027-02-01'));
      expect(
        [for (final one in changed.all) (one.amount, one.basis)],
        [
          (_e(40000), CountBasis.accountAmount),
          (_e(40000), CountBasis.originalAmount),
          (_e(60000), CountBasis.originalAmount),
        ],
      );
    });

    test('the last word on an amount holds, and keeps what is carried', () {
      Limit from(String day, int minor, CountBasis basis, CarryOver carry) =>
          (from: _d(day), amount: _e(minor), basis: basis, carry: carry);
      final changed = _limits([('2027-01-01', 40000), ('2027-03-01', 60000)])
          .withCarry(.carryBoth, from: _d('2027-03-01'))
          .withAmount(_e(45000), from: _d('2027-02-01'))
          .withBasis(.originalAmount, from: _d('2027-02-01'));
      expect(changed.all, [
        from('2027-01-01', 40000, .accountAmount, .none),
        from('2027-02-01', 45000, .originalAmount, .none),
        from('2027-03-01', 45000, .originalAmount, .carryBoth),
      ]);
      expect(Limits(const []).withAmount(_e(100), from: _d('2027-02-01')).all, [
        from('2027-02-01', 100, .accountAmount, .none),
      ]);
    });
  });

  test('what is carried can begin again with a period', () {
    final limits = _limits(
      [('2026-11-01', 40000), ('2027-03-01', 50000)],
      carry: .carryBoth,
    ).startingAgain(_d('2026-12-01'), next: _d('2027-01-01'));
    expect(
      [for (final one in limits.all) ('${one.from}', one.amount, one.carry)],
      [
        ('2026-11-01', _e(40000), CarryOver.carryBoth),
        ('2026-12-01', _e(40000), CarryOver.none),
        ('2027-01-01', _e(40000), CarryOver.carryBoth),
        ('2027-03-01', _e(50000), CarryOver.carryBoth),
      ],
    );
  });

  group('two lines that become one, where both have an amount', () {
    final stays = _limits([('2026-10-01', 10000), ('2027-02-01', 12000)]);
    final goes = _limits([('2026-11-01', 5000), ('2027-03-01', null)]);
    final now = _d('2026-12-01');
    List<(String, int?)> said(Limits limits) => [
      for (final one in limits.all) ('${one.from}', one.amount?.minor),
    ];

    test('before today they add up, and from today on the choice holds', () {
      Limits joined(JoinedLimit choice) =>
          stays.joinedWith(goes, from: now, choice: choice);
      const before = [('2026-10-01', 10000), ('2026-11-01', 15000)];
      expect(said(joined(const SumOfLimits())), [
        ...before,
        ('2027-02-01', 17000),
        ('2027-03-01', 12000),
      ]);
      expect(said(joined(const FirstLimit())), [
        ...before,
        ('2026-12-01', 10000),
        ('2027-02-01', 12000),
        ('2027-03-01', 12000),
      ]);
      expect(said(joined(OtherLimit(_e(13000)))), [
        ...before,
        ('2026-12-01', 13000),
        ('2027-02-01', 13000),
        ('2027-03-01', 12000),
      ]);
    });

    test('eng_011_v_10', () {
      final joined = _limits([('2026-11-01', 30000)]).joinedWith(
        _limits([('2026-11-01', 3000)]),
        from: now,
        choice: const FirstLimit(),
      );
      expect(joined.on(_d('2026-11-01'))?.amount, _e(33000));
      expect(joined.on(now)?.amount, _e(30000));
      expect(joined.on(_d('2027-06-01'))?.amount, _e(30000));
    });

    test('it is asked from the first day both have one', () {
      expect(stays.clashWith(goes, from: now), (
        from: now,
        mine: _e(10000),
        its: _e(5000),
        hasOtherRules: false,
        changesLater: true,
      ));
      final later = _limits([('2027-02-01', 7000)]);
      expect(stays.clashWith(later, from: now), (
        from: _d('2027-02-01'),
        mine: _e(12000),
        its: _e(7000),
        hasOtherRules: false,
        changesLater: false,
      ));
      expect(stays.clashWith(goes, from: _d('2027-03-01')), isNull);
      expect(stays.clashWith(Limits(const []), from: now), isNull);
    });

    test('where one has none, the other holds as it was', () {
      final one = _limits([('2026-10-01', 10000), ('2026-11-01', null)]);
      final other = _limits([('2026-12-01', 5000)], carry: CarryOver.carryBoth);
      final joined = one.joinedWith(other, from: now);
      expect(said(joined), [
        ('2026-10-01', 10000),
        ('2026-11-01', null),
        ('2026-12-01', 5000),
      ]);
      expect(joined.carryInto(now), CarryOver.carryBoth);
      expect(one.joinedWith(Limits(const []), from: now).all, one.all);
    });
  });

  group('carried over', () {
    final entries = [
      _entry(_e(-10000), day: '2027-01-10'),
      _entry(_e(-55000), day: '2027-02-10'),
      _entry(_e(-30000), day: '2027-03-10'),
    ];
    Money carried(CarryOver carry, String on) => _state(
      _limits([('2027-01-01', 40000)], carry: carry),
      entries,
      on: on,
    )!.carried;

    test('nothing, what is left, or what is missing too', () {
      for (final (carry, february, march, april) in [
        (CarryOver.none, 0, 0, 0),
        (CarryOver.carrySurplus, 30000, 15000, 25000),
        (CarryOver.carryBoth, 30000, 15000, 25000),
      ]) {
        expect(carried(carry, '2027-01-01'), _e(0));
        expect(carried(carry, '2027-02-01'), _e(february));
        expect(carried(carry, '2027-03-01'), _e(march));
        expect(carried(carry, '2027-04-01'), _e(april));
      }
    });

    test('what was spent too much is taken from the next one, or not', () {
      Money after(CarryOver carry) => _state(
        _limits([('2027-02-01', 40000)], carry: carry),
        entries,
        on: '2027-03-01',
      )!.carried;
      expect(after(.carrySurplus), _e(0));
      expect(after(.carryBoth), _e(-15000));
    });

    test('from the period on in which it was asked for', () {
      final limits = _limits([('2027-01-01', 40000)])
          .withCarry(.carryBoth, from: _d('2027-03-01'));
      Money on(String day) => _state(limits, entries, on: day)!.carried;
      expect(on('2027-02-01'), _e(0));
      expect(on('2027-03-01'), _e(-15000));
      expect(on('2027-04-01'), _e(-5000));
    });

    test('what waits for a rate is said where it was carried to', () {
      final entries = [
        _entry(_e(0), id: 'souk', day: '2027-01-10', isKnown: false),
        _entry(_e(-100), day: '2027-02-10', isEstimated: true),
      ];
      LineState on(String day, CarryOver carry) => _state(
        _limits([('2027-01-01', 40000)], carry: carry),
        entries,
        on: day,
      )!;
      expect(on('2027-03-01', .carryBoth).withoutRate, {'souk'});
      expect(on('2027-03-01', .carryBoth).isEstimated, isTrue);
      expect(on('2027-03-01', .none).withoutRate, isEmpty);
      expect(on('2027-03-01', .none).isEstimated, isFalse);
      expect(on('2027-01-01', .none).withoutRate, {'souk'});
      final broken = _limits([('2027-01-01', 40000)], carry: .carryBoth)
          .withCarry(.none, from: _d('2027-03-01'))
          .withCarry(.carryBoth, from: _d('2027-04-01'));
      expect(_state(broken, entries, on: '2027-02-01')!.withoutRate, {'souk'});
      expect(_state(broken, entries)!.withoutRate, isEmpty);
    });

    test('nothing over a time without a limit', () {
      final limits = _limits([
        ('2027-01-01', 40000),
        ('2027-02-01', null),
        ('2027-03-01', 40000),
      ], carry: .carryBoth);
      Money on(String day) => _state(limits, entries, on: day)!.carried;
      expect(on('2027-03-01'), _e(0));
      expect(on('2027-04-01'), _e(10000));
    });

    test('a year carries nothing', () {
      final state = _state(
        _limits([('2026-01-01', 90000)], carry: .carryBoth),
        entries,
        cycle: null,
      )!;
      expect(state.carried, _e(0));
      expect(state.spent, _e(95000));
      expect(state.pace.state, PaceState.over);
    });
  });

  group('a line', () {
    test('what is after today does not count yet', () {
      final state = _state(_limits([('2027-04-01', 40000)]), [
        _entry(_e(-1000)),
        _entry(_e(-2000), day: '2027-04-11'),
      ])!;
      expect(state.spent, _e(1000));
      expect(state.remaining, _e(39000));
    });

    test('without the occasional expenses, and how much that leaves out', () {
      final entries = [
        _entry(_e(-1000)),
        _entry(_e(-9000), isOccasional: true),
        _entry(_e(-500), day: '2027-03-10', isOccasional: true),
      ];
      final limits = _limits([('2027-04-01', 40000)]);
      final all = _state(limits, entries)!;
      expect((all.spent, all.leftOut), (_e(10000), _e(0)));
      final usual = _state(limits, entries, isWithoutOccasional: true)!;
      expect((usual.spent, usual.leftOut), (_e(1000), _e(9000)));
      expect((all.hasOccasional, usual.hasOccasional), (true, true));
    });

    test('what is carried says what it left out too', () {
      final entries = [
        _entry(_e(-9000), day: '2027-02-10', isOccasional: true),
        _entry(_e(-1000), day: '2027-02-10'),
        _entry(_e(-70000), day: '2027-03-10'),
        _entry(_e(-800), day: '2027-03-10', isOccasional: true),
        _entry(_e(-300), isOccasional: true),
      ];
      (Money, Money, Money) usual(CarryOver carry) {
        final state = _state(
          _limits([('2027-02-01', 40000)], carry: carry),
          entries,
          isWithoutOccasional: true,
        )!;
        return (state.carried, state.leftOutBefore, state.leftOut);
      }

      expect(usual(.carryBoth), (_e(9000), _e(9800), _e(300)));
      expect(usual(CarryOver.none), (_e(0), _e(0), _e(300)));
      expect(usual(.carrySurplus), (_e(9000), _e(9800), _e(300)));
      // March is over its limit without them: they change nothing any more.
      entries.add(_entry(_e(-20000), day: '2027-03-11'));
      expect(usual(.carrySurplus), (_e(0), _e(0), _e(300)));
    });

    test('says whether anything occasional can change it', () {
      final limits = _limits([('2027-03-01', 40000)]);
      bool hasOne(List<MonthEntry> entries) =>
          _state(limits, entries)!.hasOccasional;
      expect(hasOne([_entry(_e(-1000))]), isFalse);
      // Before: what is usual, and what is carried, can rest on it.
      expect(
        hasOne([_entry(_e(-500), day: '2027-03-10', isOccasional: true)]),
        isTrue,
      );
      expect(
        hasOne([_entry(_e(-500), day: '2027-04-11', isOccasional: true)]),
        isFalse,
        reason: 'it is not there yet',
      );
    });

    test('what counts changes from a period on, and not before', () {
      final entries = [
        for (final day in ['2027-03-10', '2027-04-10'])
          _entry(_e(-3000), day: day, price: _t(-100000)),
      ];
      final limits = Limits([
        for (final (from, basis) in [
          ('2027-03-01', CountBasis.originalAmount),
          ('2027-04-01', CountBasis.accountAmount),
        ])
          (from: _d(from), amount: _t(300000), basis: basis, carry: .none),
      ]);
      Money? spent(String on) => stateOf(
        limits,
        cycle: _months,
        period: _months.holding(_d(on)),
        spending: (basis) => _spending(entries, currency: _tnd, basis: basis),
        currency: _tnd,
        today: _d('2027-04-10'),
        since: null,
      )?.spent;
      expect(spent('2027-03-01'), _t(100000));
      expect(spent('2027-04-01'), _t(0));
    });

    test('what is usual and what is carried are counted the same way', () {
      final entries = [
        for (final month in ['01', '02', '03', '04'])
          _entry(_e(-3000), day: '2027-$month-10', price: _t(-100000)),
      ];
      final state = stateOf(
        Limits([
          (
            from: _d('2027-01-01'),
            amount: _t(300000),
            basis: .originalAmount,
            carry: .carryBoth,
          ),
        ]),
        cycle: _months,
        period: _april,
        spending: (basis) => _spending(entries, currency: _tnd, basis: basis),
        currency: _tnd,
        today: _d('2027-04-10'),
        since: _d('2027-01-01'),
      )!;
      expect(state.carried, _t(600000));
      // 1/3 of 10,000 a day, and 2/3 of the 100,000 of 31 days.
      expect(state.pace.perDay, _t(5484));
    });

    test('three whole periods after the first entry make the usual day', () {
      final entries = [
        for (final month in ['01', '02', '03'])
          _entry(_e(-3100), day: '2027-$month-15'),
        _entry(_e(-10000), day: '2027-04-02'),
      ];
      Money perDay(String since) => _state(
        _limits([('2027-04-01', 40000)]),
        entries,
        since: since,
      )!.pace.perDay;
      // 1/3 of 10,00 a day, and 2/3 of 1,00.
      expect(perDay('2027-01-01'), _e(400));
      expect(perDay('2027-01-02'), _e(1000));
    });

    test('for a year, three of the last twelve whole months do', () {
      final entries = [
        for (var month = 1; month <= 9; month++)
          _entry(
            _e(month >= 6 && month <= 8 ? -6200 : -3100),
            day: '2027-0$month-15',
          ),
      ];
      Money perDay(String since) => _state(
        _limits([('2027-01-01', 120000)]),
        entries,
        today: '2027-09-30',
        since: since,
        cycle: null,
      )!.pace.perDay;
      // 372,00 in 273 days, and 2,00 on a usual day for the 92 that are left.
      expect(perDay('2027-06-02'), _e(136));
      expect(perDay('2027-06-01'), _e(152));
    });
  });

  group('what an expense does to a limit', () {
    LimitEffect effect(List<MonthEntry> before, List<MonthEntry> after) {
      final limits = _limits([('2027-04-01', 10000)]);
      return LimitEffect(
        stood: _state(limits, before)!,
        after: _state(limits, after)!,
      );
    }

    test('eng_011_v_8', () {
      final ninety = _entry(_e(-9000));
      final just = effect([ninety], [ninety, _entry(_e(-1000))]);
      expect(just.after.remaining, _e(0));
      expect((just.isOver, just.crosses), (false, false));

      final beyond = _entry(_e(-1001), id: 'beyond');
      final crossing = effect([ninety], [ninety, beyond]);
      expect(crossing.after.remaining, _e(-1));
      expect((crossing.isOver, crossing.crosses), (true, true));

      final next = _entry(_e(-500));
      final second = effect([ninety, beyond], [ninety, beyond, next]);
      expect(second.after.remaining, _e(-501));
      expect((second.isOver, second.crosses), (true, false));

      final corrected = effect(
        [ninety, beyond, next],
        [ninety, _entry(_e(-1200), id: 'beyond'), next],
      );
      expect(corrected.after.remaining, _e(-700));
      expect((corrected.isOver, corrected.crosses), (true, false));
    });

    test('one that is crossed comes first, then one that is over, then the '
        'one with the smallest share left', () {
      LineState at(int limit, int spent) =>
          _state(_limits([('2027-04-01', limit)]), [_entry(_e(-spent))])!;
      final crossed = LimitEffect(stood: at(100, 0), after: at(100, 101));
      final over = LimitEffect(stood: at(100, 200), after: at(100, 300));
      final little = LimitEffect(stood: at(1000, 0), after: at(1000, 950));
      // A smaller amount is left of it, and yet a larger share.
      final much = LimitEffect(stood: at(50, 0), after: at(50, 10));
      expect([much, little, over, crossed]..sort(byTelling), [
        crossed,
        over,
        little,
        much,
      ]);
      expect([crossed, over, little, much]..sort(byTelling), [
        crossed,
        over,
        little,
        much,
      ]);
    });

    test('a limit with nothing to spend in it has the smallest share', () {
      LineState at(int limit, {required int march, int april = 0}) =>
          _state(_limits([('2027-03-01', limit)], carry: .carryBoth), [
            _entry(_e(-march), day: '2027-03-10'),
            _entry(_e(-april), day: '2027-04-02'),
          ])!;
      // 25 of 50, 1 of 10, and nothing of nothing.
      final half = at(100, march: 150, april: 25);
      final tenth = at(100, march: 190, april: 9);
      final none = at(100, march: 200);
      expect(none.available, _e(0));
      expect([half, none, tenth]..sort(byShareLeft), [none, tenth, half]);
      final below = at(100, march: 300);
      expect([none, below]..sort(byShareLeft), [below, none]);
    });
  });

  group('the total over the limits', () {
    LineState at(int limit, int spent, {Currency? currency}) => stateOf(
      Limits([
        (
          from: _d('2027-04-01'),
          amount: Money(limit, currency ?? _eur),
          basis: .accountAmount,
          carry: .none,
        ),
      ]),
      cycle: _months,
      period: _april,
      spending: (basis) => _spending(
        [_entry(Money(-spent, currency ?? _eur))],
        currency: currency,
        basis: basis,
      ),
      currency: currency ?? _eur,
      today: _d('2027-04-10'),
      since: null,
    )!;

    test('eng_011_v_9', () {
      final inside = [
        (categoryId: 'a', groupId: 'g', state: at(10000, 13000)),
        (categoryId: 'b', groupId: 'g', state: at(10000, 8000)),
      ];
      expect(
        overLimits([
          (categoryId: 'g', groupId: null, state: at(40000, 45000)),
          ...inside,
        ]),
        [(over: _e(5000), left: _e(0))],
      );
      expect(
        overLimits([
          ...inside,
          (categoryId: 'g', groupId: null, state: at(40000, 36000)),
        ]),
        [(over: _e(3000), left: _e(4000))],
      );
    });

    test('categories are added where their group has no limit', () {
      expect(
        overLimits([
          (categoryId: 'a', groupId: 'g', state: at(10000, 13000)),
          (categoryId: 'b', groupId: 'g', state: at(10000, 10500)),
          (categoryId: 'c', groupId: 'g', state: at(10000, 8000)),
          (categoryId: 'h', groupId: null, state: at(10000, 9000)),
        ]),
        [(over: _e(3500), left: _e(3000))],
      );
    });

    test('each currency has its own, in the order of the codes', () {
      // The group has a limit in dinars only: it caps nothing in euros.
      expect(
        overLimits([
          (categoryId: 'g', groupId: null, state: at(100, 90, currency: _tnd)),
          (categoryId: 'a', groupId: 'g', state: at(10000, 13000)),
        ]),
        [(over: _e(3000), left: _e(0)), (over: _t(0), left: _t(10))],
      );
      expect(overLimits([]), isEmpty);
    });
  });
}
