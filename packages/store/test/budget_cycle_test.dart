import 'dart:math';

import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// Another kind of period once limits exist (`BUD-002` acceptance 2, `ENG-011`
/// rule 14), as the ledger keeps it.
late StoreDatabase _db;
late Store _store;
late String _bank;
late Map<String, String> _categories;
int _minute = 0;

final Currency _eur = Currency.of('EUR');

Day _d(String day) => Day.parse(day);
Money _e(int minor) => Money(minor, _eur);

Change _on(Day day) {
  final change = changeAt(++_minute);
  return Change(at: change.at, today: day, newId: change.newId);
}

LineKey _key(String category, {LimitSpan span = .period}) =>
    (categoryId: _categories[category]!, currency: _eur, span: span);

Future<void> _pay(int minor, String day, {String category = 'transport'}) =>
    _store.entries.save([
      Payment(
        accountId: _bank,
        day: _d(day),
        amount: _e(minor),
        splits: [Split(amount: _e(minor), categoryId: _categories[category])],
      ),
    ], _on(_d(day)));

Future<void> _limit(
  int minor, {
  required String from,
  required String on,
  LineKey? key,
  CarryOver? carry,
}) => _store.budgets.save(
  key ?? _key('transport'),
  amount: _e(minor),
  from: _d(from),
  carry: carry,
  change: _on(_d(on)),
);

Future<Budget> _read(String on, {String? today}) =>
    _store.budgets.watch(on: _d(on), today: _d(today ?? on)).first;

Future<CyclePlan> _plan(BudgetCycle cycle, String on) =>
    _store.budgets.planCycle(cycle, today: _d(on));

/// Agrees to all of it, but for the amounts [others], one after the other.
Future<void> _change(
  BudgetCycle cycle,
  String on, {
  Map<int, int> others = const {},
}) async {
  final plan = await _plan(cycle, on);
  await _store.budgets.changeCycle(
    plan,
    cycle,
    _on(_d(on)),
    others: {
      for (final MapEntry(key: index, value: minor) in others.entries)
        if (index < plan.amounts.length)
          (plan.amounts[index].key, plan.amounts[index].from): _e(minor),
    },
  );
}

/// What the page of the change says: the day, the amount before, the new one.
Future<List<(String, int?, int)>> _asked(BudgetCycle cycle, String on) async =>
    [
      for (final one in (await _plan(cycle, on)).amounts)
        ('${one.from}', one.before?.minor, one.amount.minor),
    ];

Future<List<(String, int?)>> _limitsNow() async => [
  for (final one in (await _store.budgets.limitsOf(_key('transport'))).all)
    ('${one.from}', one.amount?.minor),
];

List<(String, int, int, int)> _told(List<Budget> all) => [
  for (final one in all)
    for (final line in one.lines)
      (
        '${one.period}',
        line.state.limit.minor,
        line.state.carried.minor,
        line.state.spent.minor,
      ),
];

Future<void> _begin() async {
  _db = StoreDatabase(memory());
  _store = Store(_db);
  await _store.identity.createOwner(owner, _on(_d('2025-12-01')));
  _bank = await _store.accounts.save(
    Account(
      name: 'bank',
      type: AccountType.current,
      country: 'FR',
      opening: _e(100000),
      openingDay: _d('2025-12-01'),
    ),
    _on(_d('2025-12-01')),
  );
  _categories = {
    for (final row
        in await _db
            .customSelect('SELECT id, seed_key AS k FROM category')
            .get())
      row.read<String>('k'): row.read<String>('id'),
  };
}

void main() {
  setUp(_begin);
  tearDown(() => _db.close());

  test('months become weeks, and what is over stays as it was', () async {
    await _limit(40000, from: '2026-11-01', on: '2026-11-02');
    await _pay(-30000, '2026-11-05');
    await _pay(-10000, '2026-12-05');
    final plan = await _plan(const .weekly(), '2026-12-08');
    expect(plan.calendar.changes.single.from, _d('2026-12-28'));
    expect(plan.amounts, [
      (
        key: _key('transport'),
        from: _d('2026-12-28'),
        before: _e(40000),
        amount: _e(9200),
      ),
    ]);
    // Nothing is done before the user agrees.
    expect((await _read('2026-12-08')).period.last, _d('2026-12-31'));

    await _change(const .weekly(), '2026-12-08', others: {0: 10000});
    await _pay(-4000, '2026-12-29');
    final now = await _read('2026-12-30');
    expect(now.cycle, const BudgetCycle.weekly());
    expect(_told([now]), [('2026-12-28..2027-01-03', 10000, 0, 4000)]);
    final past = await _store.budgets.watchPast(today: _d('2026-12-30')).first;
    expect(_told(past), [
      ('2026-12-01..2026-12-27', 40000, 0, 10000),
      ('2026-11-01..2026-11-30', 40000, 0, 30000),
    ]);
  });

  test('a limit of the year stays', () async {
    final year = _key('food', span: .year);
    await _limit(500000, from: '2026-01-01', on: '2026-12-01', key: year);
    await _limit(40000, from: '2026-12-01', on: '2026-12-01');
    await _change(const .weekly(), '2026-12-08');
    expect(
      (await _read('2026-12-30')).lines
          .map((it) => (it.key.span, it.state.limit.minor))
          .toSet(),
      {(LimitSpan.period, 9200), (LimitSpan.year, 500000)},
    );
  });

  test('it is taken back until it begins, or gives its place', () async {
    await _limit(40000, from: '2026-12-01', on: '2026-12-01');
    await _change(const .weekly(), '2026-12-08', others: {0: 10000});
    final back = await _plan(const .monthly(), '2026-12-20');
    expect(back.calendar.changes, isEmpty);
    expect(back.amounts, isEmpty);
    await _change(const .monthly(), '2026-12-20');
    expect(_told([await _read('2026-12-30')]), [
      ('2026-12-01..2026-12-31', 40000, 0, 0),
    ]);
    // The same again: a row that was taken away comes back.
    await _change(const .weekly(), '2026-12-20');
    await _change(const .weekly(startDay: 7), '2026-12-20');
    expect(_told([await _read('2026-12-30')]), [
      ('2026-12-27..2027-01-02', 9200, 0, 0),
    ]);
    final rows = await _db.select(_db.budgetCycleTable).get();
    expect(
      {for (final one in rows) '${one.effectiveFrom}': one.deletedAt == null},
      {'2026-12-28': false, '2026-12-27': true},
    );
  });

  test('what was planned for later comes back with the periods', () async {
    await _limit(40000, from: '2026-11-01', on: '2026-11-01');
    await _limit(50000, from: '2027-01-01', on: '2026-12-01');
    await _limit(60000, from: '2027-04-01', on: '2026-12-01');
    final before = await _store.budgets.limitsOf(_key('transport'));
    await _change(const .weekly(), '2026-12-08', others: {0: 12000});
    // Another one in its place starts from the same.
    expect(await _asked(const .weekly(startDay: 7), '2026-12-09'), [
      ('2026-12-27', 40000, 11500),
      ('2027-04-04', 11500, 13800),
    ]);
    await _change(const .weekly(startDay: 7), '2026-12-09');
    await _change(const .monthly(), '2026-12-10');
    expect(
      (await _store.budgets.limitsOf(_key('transport'))).isSameAs(before),
      isTrue,
    );
  });

  test('a limit that changed since is told in months', () async {
    await _limit(40000, from: '2026-11-01', on: '2026-11-01');
    await _limit(50000, from: '2027-01-01', on: '2026-12-01');
    await _change(const .weekly(), '2026-12-08');
    await _limit(8000, from: '2026-12-28', on: '2026-12-09');
    expect(await _asked(const .monthly(), '2026-12-10'), [
      ('2027-01-01', 40000, 34800),
    ]);
    // One that has ended since does not come back.
    await _store.budgets.end(
      _key('transport'),
      from: _d('2026-12-01'),
      change: _on(_d('2026-12-10')),
    );
    await _change(const .monthly(), '2026-12-11');
    expect((await _read('2027-01-10', today: '2026-12-11')).lines, isEmpty);
  });

  test('there and back, any number of times, changes nothing', () async {
    await _limit(40000, from: '2026-11-01', on: '2026-11-01');
    await _limit(45000, from: '2027-01-01', on: '2026-12-01');
    await _limit(60000, from: '2027-04-01', on: '2026-12-01');
    final before = await _limitsNow();
    for (final cycle in const [
      BudgetCycle.weekly(),
      BudgetCycle.weekly(startDay: 7),
      BudgetCycle.weekly(),
      BudgetCycle.monthly(),
      BudgetCycle.weekly(),
      BudgetCycle.monthly(startDay: 15),
      BudgetCycle.monthly(),
    ]) {
      // Taken back, it says the amounts of before, and they are left so.
      final isBack = cycle == const BudgetCycle.monthly();
      await _change(cycle, '2026-12-08', others: {if (!isBack) 0: 7700});
    }
    expect(await _limitsNow(), before);
  });

  test('an amount of the very day it begins on comes back', () async {
    await _limit(40000, from: '2026-11-01', on: '2026-11-01');
    // A Monday, and the first of a month.
    await _limit(45000, from: '2027-02-01', on: '2027-01-05');
    final before = await _limitsNow();
    await _change(const .weekly(), '2027-01-10', others: {0: 9900});
    await _change(const .monthly(), '2027-01-11');
    expect(await _limitsNow(), before);
  });

  test('a new limit goes with a change that gives its place', () async {
    await _change(const .weekly(), '2026-12-08');
    expect((await _read('2026-12-08')).isCycleFree, isTrue);
    await _limit(40000, from: '2026-12-01', on: '2026-12-08');
    await _change(const .weekly(), '2026-12-08');
    await _limit(
      30000,
      from: '2026-12-01',
      on: '2026-12-08',
      key: _key('housing'),
    );
    await _change(const .weekly(startDay: 7), '2026-12-08');
    await _change(const .monthly(), '2026-12-08');
    expect(
      [
        for (final line in (await _read(
          '2027-01-10',
          today: '2026-12-08',
        )).lines)
          line.state.limit.minor,
      ]..sort(),
      [30000, 40000],
    );
  });

  test('what was said since is never lost without a word', () async {
    await _limit(40000, from: '2026-11-01', on: '2026-11-01');
    await _change(const .weekly(), '2026-12-08');
    await _limit(8000, from: '2026-12-28', on: '2026-12-08');
    await _change(const .weekly(startDay: 3), '2026-12-08');
    expect(await _asked(const .monthly(), '2026-12-08'), [
      ('2027-01-01', 40000, 34800),
    ]);
  });

  test('a limit that ended since does not come back', () async {
    await _limit(50000, from: '2027-01-01', on: '2026-12-01');
    await _limit(50000, from: '2026-12-01', on: '2026-12-01');
    await _change(const .monthly(startDay: 15), '2026-12-02');
    await _store.budgets.end(
      _key('transport'),
      from: _d('2026-12-01'),
      change: _on(_d('2026-12-03')),
    );
    await _change(const .monthly(), '2026-12-04');
    expect(await _limitsNow(), isEmpty);
  });

  test('what was corrected before it begins stays once taken back', () async {
    await _limit(40000, from: '2026-11-01', on: '2026-11-01');
    await _limit(50000, from: '2027-01-01', on: '2026-12-01');
    await _change(const .weekly(), '2026-12-20');
    // The one that takes its place begins on 15 January.
    expect(await _asked(const .monthly(startDay: 15), '2026-12-20'), [
      ('2027-01-01', 40000, 50000),
    ]);
    await _change(
      const .monthly(startDay: 15),
      '2026-12-20',
      others: {0: 55000},
    );
    await _change(const .monthly(), '2027-01-05');
    expect(await _limitsNow(), [('2026-11-01', 40000), ('2027-01-01', 55000)]);
  });

  test('nothing changes that the page did not say', () async {
    const cycles = [
      BudgetCycle.monthly(),
      BudgetCycle.monthly(startDay: 15),
      BudgetCycle.monthly(startDay: 28),
      BudgetCycle.weekly(),
      BudgetCycle.weekly(startDay: 3),
      BudgetCycle.weekly(startDay: 7),
    ];
    final first = _d('2026-11-01');
    Future<List<int?>> daily() async {
      final limits = await _store.budgets.limitsOf(_key('transport'));
      return [
        for (var i = 0; i < 260; i++)
          limits.on(first.addDays(i))?.amount?.minor,
      ];
    }

    for (var seed = 0; seed < 60; seed++) {
      final random = Random(seed);
      await _db.close();
      await _begin();
      await _limit(40000, from: '2026-11-01', on: '2026-11-01');
      var today = _d('2026-12-01');
      BudgetCalendar? pending;
      final history = <String>['seed $seed'];
      for (var step = 0; step < 9; step++) {
        final was = await daily();
        final plan = <(Day, int)>[];
        // The first day the change says something of. The amount of the day
        // before goes on where the page says nothing else.
        Day? start;
        if (random.nextInt(3) == 0) {
          // As its page offers it: from a period that is not over.
          final budget = await _read('$today');
          var from = budget.period.first;
          for (var i = random.nextInt(3); i > 0; i--) {
            from = (await _read(
              '$from',
              today: '$today',
            )).period.last.addDays(1);
          }
          final minor = (random.nextInt(50) + 10) * 1000;
          await _limit(minor, from: '$from', on: '$today');
          history.add('$today: $minor from $from');
          plan.add((from, minor));
          // Its proportion follows it once the periods change.
          if (pending?.nextAfter(today) case final next?
              when from < next.from) {
            final kind = pending!.on(today);
            final then = inProportion(_e(minor), from: kind, to: next.cycle);
            plan.add((next.from, then.minor));
          }
        } else {
          final cycle = cycles[random.nextInt(cycles.length)];
          final (:calendar, amounts: asked) = await _plan(cycle, '$today');
          for (final one in [
            pending?.nextAfter(today),
            calendar.nextAfter(today),
          ]) {
            if (one != null && (start == null || one.from < start)) {
              start = one.from;
            }
          }
          pending = calendar;
          final others = {
            for (var i = 0; i < asked.length; i++)
              if (random.nextInt(2) == 0) i: (random.nextInt(50) + 10) * 1000,
          };
          await _change(cycle, '$today', others: others);
          history.add('$today: ${cycle.isWeekly} ${cycle.startDay} $others');
          plan.addAll([
            for (final (index, one) in asked.indexed)
              (one.from, others[index] ?? one.amount.minor),
          ]);
        }
        final now = await daily();
        // What is over stays, the user corrects it nowhere on that page.
        final startedOn = start == null ? first.addDays(-1) : today;
        for (var i = 0; i < now.length; i++) {
          final day = first.addDays(i);
          final said = plan.where((one) => one.$1 <= day).lastOrNull;
          if (now[i] == was[i]) continue;
          final goesOn = start != null && day >= start && said == null
              ? now[start.addDays(-1).daysSince(first)]
              : said?.$2;
          if (now[i] == goesOn && day > startedOn) continue;
          fail('$day: ${was[i]} became ${now[i]}, said $said\n$history');
        }
        today = today.addDays(random.nextInt(12));
      }
    }
  });

  test('one that runs is changed again', () async {
    await _limit(40000, from: '2026-12-01', on: '2026-12-01');
    await _change(const .weekly(), '2026-12-08');
    await _change(const .monthly(), '2027-01-05');
    expect(
      [
        for (final day in ['2026-12-20', '2026-12-30', '2027-01-31'])
          _told([await _read(day)]).single,
        _told([await _read('2027-02-01')]).single,
      ],
      [
        ('2026-12-01..2026-12-27', 40000, 0, 0),
        ('2026-12-28..2027-01-03', 9200, 0, 0),
        ('2027-01-25..2027-01-31', 9200, 0, 0),
        ('2027-02-01..2027-02-28', 40000, 0, 0),
      ],
    );
  });

  test('an amount given before it begins follows it', () async {
    await _limit(40000, from: '2026-12-01', on: '2026-12-01');
    await _change(const .weekly(), '2026-12-08');
    await _limit(50000, from: '2026-12-01', on: '2026-12-10');
    expect((await _read('2026-12-10')).lines.single.state.limit, _e(50000));
    expect((await _read('2026-12-30')).lines.single.state.limit, _e(11500));
    // A limit begins with a week.
    await _limit(8000, from: '2026-12-28', on: '2026-12-10');
    expect((await _read('2026-12-10')).lines.single.state.limit, _e(50000));
    expect((await _read('2026-12-30')).lines.single.state.limit, _e(8000));
    await expectLater(
      _limit(8000, from: '2027-01-01', on: '2026-12-10'),
      throwsA(
        isA<BudgetRefused>().having(
          (it) => it.problem,
          'problem',
          BudgetProblem.notAFirstDay,
        ),
      ),
    );
  });

  test('what was not agreed to is not done', () async {
    await _limit(40000, from: '2026-12-01', on: '2026-12-01');
    final plan = await _plan(const .weekly(), '2026-12-08');
    Future<void> change(
      CyclePlan plan, {
      String on = '2026-12-08',
      Map<(LineKey, Day), Money> others = const {},
    }) => _store.budgets.changeCycle(
      plan,
      const .weekly(),
      _on(_d(on)),
      others: others,
    );
    final refused = throwsA(
      isA<BudgetRefused>().having(
        (it) => it.problem,
        'problem',
        BudgetProblem.changedSince,
      ),
    );
    // Not told of one, told of another day, or of another change.
    await expectLater(
      change((calendar: plan.calendar, amounts: const [])),
      refused,
    );
    await expectLater(change(plan, on: '2026-12-28'), refused);
    final (:key, :from, before: _, amount: _) = plan.amounts.single;
    await expectLater(
      change(plan, others: {(key, from): _e(0)}),
      throwsArgumentError,
    );
    // The same line and the same day, from another amount.
    await _limit(50000, from: '2026-12-01', on: '2026-12-08');
    await expectLater(change(plan), refused);
    await _limit(
      2000,
      from: '2026-12-01',
      on: '2026-12-08',
      key: _key('housing'),
    );
    await expectLater(change(plan), refused);
    expect((await _read('2026-12-30')).cycle, const BudgetCycle.monthly());
  });

  test(
    'without a limit, another kind holds at once and leaves no trace',
    () async {
      await _limit(40000, from: '2026-12-01', on: '2026-12-01');
      await _change(const .weekly(), '2026-12-08');
      await _store.budgets.end(
        _key('transport'),
        from: _d('2026-12-01'),
        change: _on(_d('2026-12-08')),
      );
      expect((await _read('2026-12-08')).isCycleFree, isTrue);
      await _store.budgets.chooseCycle(
        const .monthly(startDay: 5),
        _on(_d('2026-12-08')),
      );
      expect(
        (await _read('2026-12-30')).period,
        Period(_d('2026-12-05'), _d('2027-01-04')),
      );
    },
  );

  group('from payday to payday', () {
    Agreed pay(
      String first, {
      Recurrence? every,
      int minor = 230000,
      String? into,
    }) => (
      first: _d(first),
      recurrence: every ?? Monthly(day: _d(first).day),
      price: _e(minor),
      accountId: into ?? _bank,
      toAccountId: null,
      payee: 'Atelier',
      isAmountVariable: false,
      careful: null,
      isChargeUnknown: false,
      trial: null,
    );

    const facts = (
      kind: SeriesKind.income,
      name: null,
      categoryId: null,
      isAutopay: true,
      noticeDays: null,
      commitmentEndsOn: null,
      plannedEndOn: null,
      isReminderOn: true,
      leadDays: 3,
      isCountedOn: true,
      isEstimateCounted: true,
      isUseAsked: true,
    );

    Future<String> income(String first, {Recurrence? every}) async =>
        (await _store.series.create(
          facts,
          pay(first, every: every),
          _on(_d(first)),
        )).id;

    /// The cycle that follows the income as it is now.
    Future<BudgetCycle> cycle(String id, String on) async {
      final of = (await _store.series.watch(_d(on)).first).firstWhere(
        (of) => of.id == id,
      );
      return .payday(Paydays(incomeId: id, terms: of.series.terms));
    }

    Future<List<String>> periods(List<String> days) async => [
      for (final day in days) '${(await _read(day)).period}',
    ];

    test('is chosen at once while nothing rests on the periods', () async {
      final id = await income('2026-11-27');
      final chosen = await cycle(id, '2026-12-08');
      await _store.budgets.chooseCycle(chosen, _on(_d('2026-12-08')));
      expect(await periods(['2026-12-08', '2026-12-27', '2026-11-26']), [
        '2026-11-27..2026-12-26',
        '2026-12-27..2027-01-26',
        '2026-10-27..2026-11-26',
      ]);
      expect((await _read('2026-12-08')).cycle, chosen);
      await _limit(40000, from: '2026-11-27', on: '2026-12-08');
      await _pay(-1000, '2026-11-27');
      await _pay(-2000, '2026-11-26');
      expect((await _read('2026-12-08')).lines.single.state.spent, _e(1000));
      // Months again, and nothing is left of the income.
      await _store.budgets.end(
        _key('transport'),
        from: _d('2026-11-27'),
        change: _on(_d('2026-12-08')),
      );
      await _store.budgets.chooseCycle(const .monthly(), _on(_d('2026-12-08')));
      final row = await _db.select(_db.budgetTable).getSingle();
      expect(row.incomeSeriesId, isNull);
      expect(await periods(['2026-12-08']), ['2026-12-01..2026-12-31']);
    });

    test('comes with limits, and is taken back', () async {
      await _limit(40000, from: '2026-11-01', on: '2026-11-02');
      final id = await income('2026-11-27');
      final chosen = await cycle(id, '2026-12-08');
      await _change(chosen, '2026-12-08');
      expect(await periods(['2026-11-20', '2026-12-08', '2026-12-28']), [
        '2026-11-01..2026-11-30',
        '2026-12-01..2026-12-26',
        '2026-12-27..2027-01-26',
      ]);
      // The same for each month, whatever its first day is.
      expect(await _limitsNow(), [('2026-11-01', 40000)]);
      await _change(const .monthly(), '2026-12-09');
      expect(await periods(['2026-12-28']), ['2026-12-01..2026-12-31']);
      await _change(chosen, '2026-12-09');
      expect(await periods(['2026-12-28']), ['2026-12-27..2027-01-26']);
    });

    test('every two weeks, a limit is what they are of a year', () async {
      await _limit(40000, from: '2026-11-01', on: '2026-11-02');
      final id = await income(
        '2026-12-04',
        every: Weekly(every: 2, weekdays: const [5]),
      );
      await _change(await cycle(id, '2026-12-08'), '2026-12-08');
      expect(await periods(['2027-01-02', '2027-01-16']), [
        '2027-01-01..2027-01-14',
        '2027-01-15..2027-01-28',
      ]);
      expect(await _limitsNow(), [
        ('2026-11-01', 40000),
        ('2027-01-01', 18400),
      ]);
    });

    test('follows another payday, and what is over stays', () async {
      final id = await income('2026-10-27');
      await _store.budgets.chooseCycle(
        await cycle(id, '2026-12-08'),
        _on(_d('2026-12-08')),
      );
      await _limit(40000, from: '2026-11-27', on: '2026-12-08');
      // One that was paid, and one that nobody wrote down.
      final paid = _on(_d('2026-10-27'));
      await _store.entries.save([
        Payment(
          accountId: _bank,
          day: _d('2026-10-27'),
          amount: _e(230000),
          splits: [Split(amount: _e(230000))],
          payee: 'Atelier',
        ),
      ], paid);
      final periodsSeen = _store.budgets
          .watch(on: _d('2026-12-08'), today: _d('2026-12-08'))
          .map((budget) => '${budget.period}');
      final followed = expectLater(
        periodsSeen,
        emitsInOrder([
          '2026-11-27..2026-12-26',
          emitsThrough('2026-11-27..2026-12-29'),
        ]),
      );
      await _store.series.change(
        id,
        facts,
        _on(_d('2026-12-08')),
        agreed: pay('2026-12-30'),
        keepsOpen: false,
      );
      await followed;
      expect(await periods(['2026-11-10', '2026-12-30']), [
        '2026-10-27..2026-11-26',
        '2026-12-30..2027-01-29',
      ]);
      expect((await _read('2027-01-05')).lines.single.state.limit, _e(40000));
    });

    Future<void> moves(
      String id,
      String first, {
      String on = '2026-12-08',
      bool keepsOpen = false,
    }) => _store.series.change(
      id,
      facts,
      _on(_d(on)),
      agreed: pay(first),
      keepsOpen: keepsOpen,
    );

    /// The budget follows [id], with a limit since [since].
    Future<void> follows(String id, {required String since}) async {
      await _store.budgets.chooseCycle(
        await cycle(id, '2026-12-08'),
        _on(_d('2026-12-08')),
      );
      await _limit(40000, from: since, on: '2026-12-08');
    }

    Future<Money?> limitOn(String day) async =>
        (await _read(day)).lines.firstOrNull?.state.limit;

    test('stays when the income that was just added is taken back', () async {
      final (:id, :undo) = await _store.series.create(
        facts,
        pay('2026-12-05'),
        _on(_d('2026-12-08')),
      );
      await follows(id, since: '2026-12-05');
      await _store.series.undo(undo, _on(_d('2026-12-08')));
      expect(await _store.series.watch(_d('2026-12-08')).first, isEmpty);
      expect(await periods(['2026-12-08']), ['2026-12-05..2027-01-04']);
      await _change(const .monthly(), '2026-12-09');
      expect(await periods(['2027-01-10']), ['2027-01-01..2027-01-31']);
    });

    test('nothing that began moves when no payday was seen paid', () async {
      final id = await income('2026-10-01');
      await follows(id, since: '2026-12-01');
      final seen = ['2026-10-05', '2026-11-05'];
      final before = await periods(seen);
      await moves(id, '2026-12-25');
      expect(await periods(seen), before);
      expect(await periods(['2026-12-08', '2026-12-25']), [
        '2026-12-01..2026-12-24',
        '2026-12-25..2027-01-24',
      ]);
      expect(await limitOn('2026-12-08'), _e(40000));
      // The days that nobody paid are not waited for any more.
      final of = (await _store.series.watch(_d('2026-12-08')).first).single;
      expect(of.waiting, isEmpty);
      expect(of.next!.day, _d('2026-12-25'));
      // And once more, before the first date of the new ones.
      await moves(id, '2026-12-28', on: '2026-12-10');
      expect(await periods([...seen, '2026-12-08', '2026-12-28']), [
        ...before,
        '2026-12-01..2026-12-27',
        '2026-12-28..2027-01-27',
      ]);
    });

    test('nor when it begins the periods since a change', () async {
      await _limit(40000, from: '2026-12-01', on: '2026-12-08');
      final id = await income('2026-10-01');
      await _change(await cycle(id, '2026-12-08'), '2026-12-08');
      await moves(id, '2027-01-25', on: '2027-01-20');
      expect(await periods(['2026-12-08', '2027-01-20']), [
        '2026-12-01..2026-12-31',
        '2027-01-01..2027-01-24',
      ]);
    });

    test('nor when its first payday is still to come', () async {
      final id = (await _store.series.create(
        facts,
        pay('2026-12-25'),
        _on(_d('2026-12-07')),
      )).id;
      await follows(id, since: '2026-11-25');
      await moves(id, '2026-12-20');
      expect(await periods(['2026-11-20', '2026-12-08', '2026-12-20']), [
        '2026-10-25..2026-11-24',
        '2026-11-25..2026-12-19',
        '2026-12-20..2027-01-19',
      ]);
      expect(await limitOn('2026-12-08'), _e(40000));
      final of = (await _store.series.watch(_d('2026-12-08')).first).single;
      expect(of.dates.first.day, _d('2026-12-20'));
    });

    test('but a day that was typed wrong is put right the same day', () async {
      final id = (await _store.series.create(
        facts,
        pay('2026-12-01'),
        Change(
          at: DateTime(2026, 12, 8, 0, 20),
          today: _d('2026-12-08'),
          newId: _on(_d('2026-12-08')).newId,
        ),
      )).id;
      await _store.budgets.chooseCycle(
        await cycle(id, '2026-12-08'),
        _on(_d('2026-12-08')),
      );
      await moves(id, '2026-12-05');
      expect(await periods(['2026-11-20', '2026-12-08']), [
        '2026-11-05..2026-12-04',
        '2026-12-05..2027-01-04',
      ]);
      final of = (await _store.series.watch(_d('2026-12-08')).first).single;
      expect(of.dates.first.day, _d('2026-12-05'));
    });

    test('a change to come waits for a payday that moves later', () async {
      await _limit(40000, from: '2026-12-01', on: '2026-12-08');
      final id = await income('2026-11-28');
      await _change(await cycle(id, '2026-12-08'), '2026-12-08');
      expect(await periods(['2026-12-08', '2026-12-28']), [
        '2026-12-01..2026-12-27',
        '2026-12-28..2027-01-27',
      ]);
      await moves(id, '2026-12-30');
      expect(await periods(['2026-12-08', '2026-12-29', '2026-12-30']), [
        '2026-12-01..2026-12-29',
        '2026-12-01..2026-12-29',
        '2026-12-30..2027-01-29',
      ]);
      expect(await limitOn('2026-12-30'), _e(40000));
      await _change(const .monthly(), '2026-12-29');
      expect(await periods(['2026-12-30']), ['2026-12-01..2026-12-31']);
    });

    group('the limits go with it', () {
      late String id;

      /// Weeks of 92, and from 28 December on what an income of a month gets.
      Future<void> plan({Map<int, int> others = const {}}) async {
        await _store.budgets.chooseCycle(
          const .weekly(),
          _on(_d('2026-12-08')),
        );
        await _limit(9200, from: '2026-12-07', on: '2026-12-08');
        await _limit(10000, from: '2027-01-04', on: '2026-12-08');
        id = await income('2026-11-28');
        await _change(
          await cycle(id, '2026-12-08'),
          '2026-12-08',
          others: others,
        );
      }

      test('to a payday that moves later', () async {
        await plan();
        final was = await _limitsNow();
        expect(was, [
          ('2026-12-07', 9200),
          ('2026-12-28', 40000),
          ('2027-01-28', 43500),
        ]);
        final undo = await _store.series.change(
          id,
          facts,
          _on(_d('2026-12-08')),
          agreed: pay('2027-01-08'),
          keepsOpen: false,
        );
        expect(await _limitsNow(), [
          ('2026-12-07', 9200),
          // What was said of the weeks holds while they go on.
          ('2027-01-04', 10000),
          ('2027-01-08', 40000),
          ('2027-01-28', 43500),
        ]);
        expect(await periods(['2026-12-28', '2027-01-04', '2027-01-08']), [
          '2026-12-28..2027-01-03',
          '2027-01-04..2027-01-07',
          '2027-01-08..2027-02-07',
        ]);
        await _store.series.undo(undo, _on(_d('2026-12-08')));
        expect(await _limitsNow(), was);
        expect(await periods(['2026-12-28']), ['2026-12-28..2027-01-27']);
      });

      test('to one that moves earlier', () async {
        await plan();
        await moves(id, '2026-12-20');
        expect(await _limitsNow(), [
          ('2026-12-07', 9200),
          ('2026-12-20', 40000),
          ('2027-01-28', 43500),
        ]);
        expect(await periods(['2026-12-08', '2026-12-14', '2026-12-20']), [
          '2026-12-07..2026-12-13',
          '2026-12-14..2026-12-19',
          '2026-12-20..2027-01-19',
        ]);
      });

      test('to one before what was said of a week', () async {
        await _store.budgets.chooseCycle(
          const .weekly(),
          _on(_d('2026-12-08')),
        );
        await _limit(9200, from: '2026-12-07', on: '2026-12-08');
        await _limit(10000, from: '2026-12-21', on: '2026-12-08');
        id = await income('2026-11-28');
        await _change(await cycle(id, '2026-12-08'), '2026-12-08');
        expect(await limitOn('2026-12-28'), _e(43500));
        await moves(id, '2026-12-20');
        expect(await _limitsNow(), [
          ('2026-12-07', 9200),
          ('2026-12-20', 43500),
        ]);
      });

      test('but to none that is more than a period away', () async {
        await plan();
        final was = await _limitsNow();
        await moves(id, '2027-02-05');
        expect(await _limitsNow(), was);
        expect(await periods(['2026-12-28']), ['2026-12-28..2027-02-04']);
      });

      test('but not those of a year', () async {
        await plan();
        final key = (
          categoryId: _categories['transport']!,
          currency: Currency.of('EUR'),
          span: LimitSpan.year,
        );
        await _limit(90000, from: '2026-01-01', on: '2026-12-08', key: key);
        await _limit(95000, from: '2027-01-01', on: '2026-12-08', key: key);
        await moves(id, '2027-01-08');
        expect(
          [
            for (final one in (await _store.budgets.limitsOf(key)).all)
              '${one.from}',
          ],
          ['2026-01-01', '2027-01-01'],
        );
      });

      test('and come back with it', () async {
        await plan(others: {0: 50000});
        await moves(id, '2027-01-08');
        expect(await _limitsNow(), contains(('2027-01-08', 50000)));
        // The weeks again, as they were.
        await _change(const .weekly(), '2026-12-08');
        expect(await _limitsNow(), [
          ('2026-12-07', 9200),
          ('2027-01-04', 10000),
        ]);
        expect(await periods(['2027-01-12']), ['2027-01-11..2027-01-17']);
      });

      test('with what was said since', () async {
        await plan();
        await _limit(45000, from: '2026-12-28', on: '2026-12-09');
        await moves(id, '2027-01-08', on: '2026-12-09');
        expect(await _limitsNow(), contains(('2027-01-08', 45000)));
        expect(await limitOn('2026-12-28'), _e(9200));
      });

      test('with the last word on the weeks', () async {
        await plan();
        // It holds for all that comes after: no more 100 from 4 January.
        await _limit(12000, from: '2026-12-07', on: '2026-12-09');
        await moves(id, '2027-01-08', on: '2026-12-09');
        expect(await _limitsNow(), [
          ('2026-12-07', 12000),
          ('2027-01-08', 52100),
        ]);
      });
    });

    test('an income of a closed account comes on no day before', () async {
      final id = await income('2026-10-01');
      await follows(id, since: '2026-12-01');
      final other = await _store.accounts.save(
        Account(
          name: 'other',
          type: AccountType.current,
          country: 'FR',
          opening: _e(0),
          openingDay: _d('2025-12-01'),
        ),
        _on(_d('2025-12-01')),
      );
      await _store.accounts.archive(_bank, _on(_d('2026-11-15')));
      await _store.series.change(
        id,
        facts,
        _on(_d('2026-12-08')),
        agreed: pay('2027-01-25', into: other),
        keepsOpen: false,
      );
      final of = (await _store.series.watch(_d('2026-12-08')).first).single;
      expect(
        of.dates.where((one) => one.day > _d('2026-12-08')).first.day,
        _d('2027-01-25'),
      );
    });

    test('goes on once the income ended, and once it is gone', () async {
      final id = await income('2026-10-27');
      await _store.budgets.chooseCycle(
        await cycle(id, '2026-12-08'),
        _on(_d('2026-12-08')),
      );
      final change = _on(_d('2026-12-08'));
      await _store.series.end(id, _d('2026-12-08'), change);
      expect(await periods(['2027-06-01']), ['2027-05-27..2027-06-26']);
      await _store.series.delete(id, _on(_d('2026-12-08')));
      expect(await periods(['2027-06-01']), ['2027-05-27..2027-06-26']);
      expect((await _read('2026-12-08')).cycle.paydays!.incomeId, id);
    });
  });

  test('two limits that become one follow a change to come', () async {
    await _limit(40000, from: '2026-12-01', on: '2026-12-01');
    await _limit(
      20000,
      from: '2026-12-01',
      on: '2026-12-01',
      key: _key('housing'),
    );
    await _change(const .weekly(), '2026-12-08');
    await _store.categories.merge(
      from: _categories['housing']!,
      into: _categories['transport']!,
      change: _on(_d('2026-12-08')),
      limits: {_key('transport'): OtherLimit(_e(50000))},
    );
    expect((await _read('2026-12-08')).lines.single.state.limit, _e(50000));
    expect((await _read('2026-12-30')).lines.single.state.limit, _e(11500));
  });

  // One list of days, filled in by hand, against the calendar of the app.
  for (final group in [
    [1, 2, 3, 4],
    [5, 6, 7, 8],
    [9, 10, 11, 12],
  ]) {
    test('day by day, a list made by hand says the same, $group', () async {
      final met = {
        'changed': 0, 'replaced': 0, 'back': 0, 'cut': 0, 'payday': 0, //
      };
      for (final seed in group) {
        await _db.close();
        await _begin();
        await _replay(seed, met);
      }
      expect(met.values, everyElement(isPositive), reason: '$met');
    });
  }
}

/// Whether periods of a kind begin on [day], by the calendar on the wall.
bool _isFirst(Day day, _Kind kind) => switch (kind.weeks) {
  null => day.day == kind.start,
  1 => day.weekday == kind.start,
  final weeks => day.daysSince(_d('2026-01-02')) % (7 * weeks) == 0,
};

/// Its weeks, null for a month, its first day, and the income it follows.
typedef _Kind = ({int? weeks, int start, String? incomeId});

const _Kind _months = (weeks: null, start: 1, incomeId: null);

Future<String> _income(Day first, Recurrence recurrence) async =>
    (await _store.series.create(
      (
        kind: SeriesKind.income,
        name: null,
        categoryId: null,
        isAutopay: true,
        noticeDays: null,
        commitmentEndsOn: null,
        plannedEndOn: null,
        isReminderOn: true,
        leadDays: 3,
        isCountedOn: true,
        isEstimateCounted: true,
        isUseAsked: true,
      ),
      (
        first: first,
        recurrence: recurrence,
        price: _e(230000),
        accountId: _bank,
        toAccountId: null,
        payee: 'Atelier',
        isAmountVariable: false,
        careful: null,
        isChargeUnknown: false,
        trial: null,
      ),
      _on(_d('2026-01-01')),
    )).id;

Future<void> _replay(int seed, Map<String, int> met) async {
  final random = Random(seed);
  const days = 430;
  Day at(int index) => _d('2026-01-01').addDays(index);
  var kind = _months;
  final monthly = await _income(_d('2026-01-25'), const Monthly(day: 25));
  final fortnightly = await _income(
    _d('2026-01-02'),
    Weekly(every: 2, weekdays: const [5]),
  );
  // What was chosen and has not begun.
  int? planned;
  _Kind? next;
  final begins = [for (var i = 0; i < days; i++) _isFirst(at(i), kind)];
  final limit = List.filled(days, 40000);
  final spent = List.filled(days, 0);
  await _limit(40000, from: '2026-01-01', on: '2026-01-01');

  int firstOf(int day) {
    var first = day;
    while (!begins[first]) {
      first--;
    }
    return first;
  }

  int endOf(int day) {
    var last = day;
    while (last + 1 < days && !begins[last + 1]) {
      last++;
    }
    return last;
  }

  final log = <String>['seed $seed'];
  for (var today = 3; today < 340; today += 1 + random.nextInt(12)) {
    final on = '${at(today)}';
    if (planned != null && planned <= today) {
      (kind, next, planned) = (next!, null, null);
    }
    if (random.nextInt(3) == 0) {
      final wanted = random.nextInt(4) == 0
          ? kind
          : switch (random.nextInt(4)) {
              0 => (weeks: null, start: 25, incomeId: monthly),
              1 => (weeks: 2, start: 5, incomeId: fortnightly),
              2 => (weeks: 1, start: 1 + random.nextInt(7), incomeId: null),
              _ => (weeks: null, start: 1 + random.nextInt(28), incomeId: null),
            };
      if (wanted == kind && planned == null) continue;
      final cycle = switch (wanted) {
        (weeks: _, start: _, :final incomeId?) => BudgetCycle.payday(
          Paydays(
            incomeId: incomeId,
            terms: (await _store.series.watch(at(today)).first)
                .firstWhere((of) => of.id == incomeId)
                .series
                .terms,
          ),
        ),
        (weeks: null, :final start, incomeId: _) => BudgetCycle.monthly(
          startDay: start,
        ),
        (weeks: _, :final start, incomeId: _) => BudgetCycle.weekly(
          startDay: start,
        ),
      };
      met['payday'] = met['payday']! + (wanted.incomeId == null ? 0 : 1);
      final plan = await _plan(cycle, on);
      final given = 100 + random.nextInt(50000);
      log.add('$on $wanted $given');
      await _change(cycle, on, others: {0: given});
      // By hand: first as if nothing had been planned.
      met['replaced'] = met['replaced']! + (planned == null ? 0 : 1);
      for (var i = today + 1; i < days; i++) {
        begins[i] = _isFirst(at(i), kind);
        limit[i] = limit[today];
      }
      (planned, next) = (null, null);
      if (wanted == kind) {
        met['back'] = met['back']! + 1;
        expect(plan.amounts, isEmpty, reason: '$log');
      } else {
        met['changed'] = met['changed']! + 1;
        final end = endOf(today) + 1;
        final firsts = [
          for (var i = today + 1; i < days; i++)
            if (_isFirst(at(i), wanted)) i,
        ];
        final from =
            firsts.where((one) => one <= end).lastOrNull ?? firsts.first;
        if (!begins[from]) met['cut'] = met['cut']! + 1;
        for (var i = from; i < days; i++) {
          begins[i] = _isFirst(at(i), wanted);
          // The same kind from another day keeps its amount: none is asked.
          if (wanted.weeks != kind.weeks) limit[i] = given;
        }
        expect(
          plan.calendar.nextAfter(at(today))?.from,
          at(from),
          reason: '$log',
        );
        expect(
          plan.amounts,
          hasLength(wanted.weeks == kind.weeks ? 0 : 1),
          reason: '$log',
        );
        (planned, next) = (from, wanted);
      }
    }
    final minor = 100 + random.nextInt(9000);
    await _pay(-minor, on);
    spent[today] += minor;
    // Of any day until now, and of one to come.
    for (final day in [random.nextInt(today + 1), today + random.nextInt(60)]) {
      final budget = await _read('${at(day)}', today: on);
      final (first, last) = (firstOf(day), endOf(day));
      final why = '$log, ${at(day)} on $on';
      expect(budget.period, Period(at(first), at(last)), reason: why);
      final state = budget.lines.single.state;
      expect(state.limit.minor, limit[first], reason: why);
      expect(
        state.spent.minor,
        [for (var i = first; i <= last; i++) spent[i]].reduce((a, b) => a + b),
        reason: why,
      );
    }
  }
}
