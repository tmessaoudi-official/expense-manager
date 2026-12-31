import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// The limits of the budget (`BUD-001` to `BUD-004`, `BUD-008`), as the ledger
/// keeps them.
late StoreDatabase _db;
late Store _store;
late String _bank;
late String _dinars;
late Map<String, String> _categories;
int _minute = 0;

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');

Day _d(String day) => Day.parse(day);
Money _e(int minor) => Money(minor, _eur);

/// A change made on [day].
Change _on(String day) {
  final change = changeAt(++_minute);
  return Change(at: change.at, today: _d(day), newId: change.newId);
}

Future<String> _pay(
  int minor, {
  String day = '2026-12-10',
  String category = 'food.groceries',
  String? account,
  bool isOccasional = false,
}) async => (await _store.entries.save([
  Payment(
    accountId: account ?? _bank,
    day: _d(day),
    amount: Money(minor, account == _dinars ? _tnd : _eur),
    splits: [
      Split(
        amount: Money(minor, account == _dinars ? _tnd : _eur),
        categoryId: _categories[category],
      ),
    ],
    isOccasional: isOccasional,
  ),
], _on('2026-12-22'))).single;

LineKey _key(String category, {Currency? currency, LimitSpan span = .period}) =>
    (
      categoryId: _categories[category]!,
      currency: currency ?? _eur,
      span: span,
    );

Future<void> _limit(
  int? minor, {
  LineKey? key,
  String from = '2026-12-01',
  String on = '2026-12-22',
  CarryOver? carry,
  CountBasis? basis,
}) {
  final line = key ?? _key('food.groceries');
  return _store.budgets.save(
    line,
    amount: minor == null ? null : Money(minor, line.currency),
    from: _d(from),
    carry: carry,
    basis: basis,
    change: _on(on),
  );
}

Future<Budget> _read({
  String on = '2026-12-22',
  String today = '2026-12-22',
  bool isWithoutOccasional = false,
}) => _store.budgets
    .watch(
      on: _d(on),
      today: _d(today),
      isWithoutOccasional: isWithoutOccasional,
    )
    .first;

/// The limit, what was carried and what was spent of each line, in cents.
Future<List<(int, int, int)>> _figures(String on, {String? today}) async => [
  for (final line in (await _read(on: on, today: today ?? on)).lines)
    (line.state.limit.minor, line.state.carried.minor, line.state.spent.minor),
];

/// The entries that a line opens.
Future<Set<String?>> _found(LineFigure line) async => {
  for (final entry
      in (await _store.entries
              .watchFound(EntryFilter(line: line), limit: 99)
              .first)
          .entries)
    entry.id,
};

Matcher _refused(BudgetProblem problem) => throwsA(
  isA<BudgetRefused>().having((it) => it.problem, 'problem', problem),
);

Future<int> _rows({bool isDeleted = false}) async =>
    (await _db
            .customSelect(
              'SELECT count(*) AS n FROM budget_line '
              'WHERE deleted_at IS ${isDeleted ? 'NOT ' : ''}NULL',
            )
            .getSingle())
        .read<int>('n');

void main() {
  setUp(() async {
    _db = StoreDatabase(memory());
    addTearDown(_db.close);
    _store = Store(_db);
    await _store.identity.createOwner(owner, _on('2026-10-01'));
    Future<String> account(String name, Currency currency) =>
        _store.accounts.save(
          Account(
            name: name,
            type: AccountType.current,
            country: 'FR',
            opening: Money(100000, currency),
            openingDay: _d('2026-09-01'),
          ),
          _on('2026-10-01'),
        );
    _bank = await account('bank', _eur);
    _dinars = await account('dinars', _tnd);
    _categories = {
      for (final row
          in await _db
              .customSelect('SELECT id, seed_key AS k FROM category')
              .get())
        row.read<String>('k'): row.read<String>('id'),
    };
  });

  test('without a limit there is no line, and nothing was made', () async {
    final budget = await _read();
    expect(budget.lines, isEmpty);
    expect(budget.since, isNull);
    expect(budget.isCycleFree, isTrue);
    expect(budget.period, Period(_d('2026-12-01'), _d('2026-12-31')));
    expect(await _db.select(_db.budgetTable).get(), isEmpty);
  });

  test('a limit in euros counts what was spent in euros', () async {
    await _pay(-3000);
    await _pay(-9000, account: _dinars);
    await _pay(-4000, category: 'food');
    await _pay(-1000, day: '2026-11-30');
    await _limit(40000);
    final line = (await _read()).lines.single;
    expect(line.key, _key('food.groceries'));
    expect(line.state.spent, _e(3000));
    expect(line.state.remaining, _e(37000));
    await _limit(200000, key: _key('food.groceries', currency: _tnd));
    expect(
      [for (final line in (await _read()).lines) '${line.state.spent}'],
      ['${_e(3000)}', '${Money(9000, _tnd)}'],
    );
  });

  test('a group counts all that is in it, and its own', () async {
    await _pay(-3000);
    await _pay(-4000, category: 'food');
    await _limit(40000, key: _key('food'));
    await _limit(20000);
    expect(await _figures('2026-12-22'), [(40000, 0, 7000), (20000, 0, 3000)]);
  });

  test('a new limit leaves the periods before as they were', () async {
    await _limit(40000, from: '2026-10-01', on: '2026-10-10');
    await _limit(50000, on: '2026-11-10');
    Future<int> of(String day) async => (await _figures(day)).single.$1;
    expect(await of('2026-10-31'), 40000);
    expect(await of('2026-11-30'), 40000);
    expect(await of('2026-12-01'), 50000);
    // The last word holds for the one that was planned too.
    await _limit(45000, from: '2026-11-01', on: '2026-11-10');
    expect(await of('2026-10-31'), 40000);
    expect(await of('2026-11-30'), 45000);
    expect(await of('2026-12-01'), 45000);
    expect((await _read()).since, _d('2026-10-01'));
  });

  test('what is carried changes from the next period on', () async {
    await _pay(-10000, day: '2026-10-10');
    await _pay(-10000, day: '2026-11-10');
    await _limit(40000, from: '2026-10-01', on: '2026-10-10');
    await _limit(
      40000,
      from: '2026-11-01',
      on: '2026-11-10',
      carry: .carryBoth,
    );
    expect(await _figures('2026-11-30'), [(40000, 0, 10000)]);
    expect(await _figures('2026-12-22'), [(40000, 30000, 0)]);
    // Another amount for December says nothing against it.
    await _limit(50000, on: '2026-11-20', carry: .carryBoth);
    expect(await _figures('2026-12-22'), [(50000, 30000, 0)]);
  });

  test('a new line carries from its first period on', () async {
    await _pay(-50000, day: '2026-11-10');
    await _limit(
      40000,
      from: '2026-11-01',
      on: '2026-11-10',
      carry: .carryBoth,
    );
    expect(await _figures('2026-12-22'), [(40000, -10000, 0)]);
    expect(await _rows(), 1);
  });

  test(
    'a limit that ends is in the periods before, and can come back',
    () async {
      await _limit(40000, from: '2026-11-01', on: '2026-11-10');
      await _store.budgets.end(
        _key('food.groceries'),
        from: _d('2026-12-01'),
        change: _on('2026-12-02'),
      );
      expect(await _figures('2026-11-30'), [(40000, 0, 0)]);
      expect(await _figures('2026-12-22'), isEmpty);
      await _limit(30000);
      expect(await _figures('2026-12-22'), [(30000, 0, 0)]);
    },
  );

  test('one that ends where it began is gone, and can be made again', () async {
    await _limit(40000, carry: .carryBoth);
    Future<void> end() => _store.budgets.end(
      _key('food.groceries'),
      from: _d('2026-12-01'),
      change: _on('2026-12-22'),
    );
    await end();
    expect((await _rows(), await _rows(isDeleted: true)), (0, 1));
    expect((await _read()).isCycleFree, isTrue);
    await end();
    await _limit(30000);
    expect(await _figures('2026-12-22'), [(30000, 0, 0)]);
    expect((await _rows(), await _rows(isDeleted: true)), (1, 0));
    expect(
      (await _store.budgets.limitsOf(_key('food.groceries'))).all.single.carry,
      CarryOver.none,
    );
  });

  test('a line that begins later is told apart', () async {
    await _limit(40000, from: '2027-01-01');
    final budget = await _read();
    expect(budget.lines, isEmpty);
    expect(budget.isCycleFree, isFalse);
    final line = budget.coming.single;
    expect((line.key, line.from), (_key('food.groceries'), _d('2027-01-01')));
    final january = await _read(on: '2027-01-05', today: '2027-01-05');
    expect(january.coming, isEmpty);
    expect(january.lines, hasLength(1));
  });

  group('the entries of a line', () {
    late LineFigure figure;

    setUp(() {
      figure = (
        categoryId: _categories['food']!,
        currency: _eur,
        basis: .accountAmount,
        period: Period(_d('2026-12-01'), _d('2026-12-31')),
        until: _d('2026-12-22'),
        isWithoutOccasional: false,
      );
    });

    test('eng_017_v_3', () async {
      final seen = <Set<String?>>[];
      final listening = _store.entries
          .watchFound(EntryFilter(line: figure), limit: 99)
          .listen((all) => seen.add({for (final one in all.entries) one.id}));
      addTearDown(listening.cancel);
      final before = await _pay(-1000);
      await pumpEventQueue();
      expect(seen.last, {before});
      final added = await _pay(-2500);
      await _pay(-700, category: 'transport');
      await pumpEventQueue();
      expect(seen.last, {before, added});
    });

    test('of a price are those with that price', () async {
      final paid = await _pay(-1000);
      final priced = (await _store.entries.save([
        Payment(
          accountId: _bank,
          day: _d('2026-12-10'),
          amount: _e(-3000),
          foreign: ForeignAmount(
            original: Money(-100000, _tnd),
            status: .realised,
            source: .statement,
          ),
          splits: [
            Split(amount: _e(-3000), categoryId: _categories['food.groceries']),
          ],
        ),
      ], _on('2026-12-22'))).single;
      expect(await _found(figure), {paid, priced});
      expect(
        await _found((
          categoryId: figure.categoryId,
          currency: _tnd,
          basis: .originalAmount,
          period: figure.period,
          until: figure.until,
          isWithoutOccasional: false,
        )),
        {priced},
      );
    });

    test('are those it counts, and no other', () async {
      final own = await _pay(-1000);
      final repair = await _pay(-9000, isOccasional: true);
      final first = await _pay(-100, day: '2026-12-01');
      final last = await _pay(-100, day: '2026-12-22');
      await _pay(-100, day: '2026-11-30');
      await _pay(-100, day: '2026-12-23');
      await _pay(-100, category: 'transport');
      await _pay(-3000, account: _dinars);
      expect(await _found(figure), {own, repair, first, last});
      expect(
        await _found((
          categoryId: figure.categoryId,
          currency: figure.currency,
          basis: figure.basis,
          period: figure.period,
          until: figure.until,
          isWithoutOccasional: true,
        )),
        {own, first, last},
      );
    });

    test('follow a change, and are a filter of their own', () async {
      final own = await _pay(-1000);
      final filter = EntryFilter(line: figure);
      expect(filter.isEmpty, isFalse);
      expect(filter, isNot(const EntryFilter()));
      expect(await _found(figure), {own});
      await _store.entries.delete(own, _on('2026-12-22'));
      expect(await _found(figure), isEmpty);
    });
  });

  group('seen in one currency', () {
    Future<Budget> seen({String on = '2026-12-22'}) => _store.budgets
        .watch(on: _d(on), today: _d('2026-12-22'), into: _eur)
        .first;
    Future<void> rate(String value, String day) => _store.rates.keep([
      DatedRate(
        day: _d(day),
        rate: FxRate(
          base: _eur,
          quote: _tnd,
          value: Decimal.parse(value),
          day: _d(day),
          provider: .bct,
        ),
      ),
    ], _on('2026-12-22'));
    FxRate declared(String value, {Currency? quote}) => FxRate(
      base: _eur,
      quote: quote ?? _tnd,
      value: Decimal.parse(value),
      day: _d('2026-12-22'),
      provider: .user,
    );

    setUp(() async {
      await _limit(30000);
      await _limit(400000, key: _key('food.groceries', currency: _tnd));
      await _limit(
        90000,
        key: _key('food.groceries', span: .year),
        from: '2026-01-01',
      );
      await _pay(-5000);
      await _pay(-100000, account: _dinars);
    });

    test('is not made unless it is asked for', () async {
      expect((await _read()).together, isNull);
    });

    test('at the average of the period, until today', () async {
      await rate('4', '2026-11-28');
      // From the 12th to the 22nd: eleven days of twenty-two.
      await rate('2', '2026-12-12');
      await rate('1', '2026-12-23');
      final together = (await seen()).together!;
      final (rate: applied, :isDeclared) = together.rates['TND']!;
      expect(isDeclared, isFalse);
      expect(applied.value, Decimal.parse('0.375'));
      expect(together.lines.single.limit, _e(30000 + 15000));
      expect(together.lines.single.spent, _e(5000 + 3750));
      expect(together.withoutRate, isEmpty);
    });

    test('a rate of today is enough', () async {
      await rate('4', '2026-12-22');
      final together = (await seen()).together!;
      expect(together.rates['TND']!.rate.value, Decimal.parse('0.25'));
    });

    test('at the rate that was declared, whichever way it is said', () async {
      await rate('4', '2026-11-28');
      await _store.budgets.declareRate(declared('5'), _on('2026-12-22'));
      final together = (await seen()).together!;
      expect(together.rates['TND']!.isDeclared, isTrue);
      expect(together.lines.single.limit, _e(30000 + 8000));
      await _store.budgets.declareRate(null, _on('2026-12-22'));
      expect((await seen()).together!.rates['TND']!.isDeclared, isFalse);
    });

    test('a rate declared for another currency is not taken', () async {
      await _store.budgets.declareRate(
        declared('5', quote: Currency.of('USD')),
        _on('2026-12-22'),
      );
      final together = (await seen()).together!;
      expect(together.rates, isEmpty);
      expect(together.withoutRate, {'TND'});
      expect(together.lines.single.limit, _e(30000));
    });

    test('changes no line, and follows a new rate', () async {
      final before = await _read();
      final states = _store.budgets
          .watch(on: _d('2026-12-22'), today: _d('2026-12-22'), into: _eur)
          .map((it) => (it.together!.rates.length, it.lines.length));
      final done = expectLater(states, emitsThrough((1, 3)));
      await pumpEventQueue();
      await rate('4', '2026-12-01');
      await done;
      final after = await seen();
      expect(
        [for (final one in after.lines) (one.state.limit, one.state.spent)],
        [for (final one in before.lines) (one.state.limit, one.state.spent)],
      );
    });
  });

  test('a limit that was taken away comes back as it was', () async {
    final key = _key('food.groceries');
    await _limit(30000, from: '2026-11-01', on: '2026-11-10');
    await _limit(40000, carry: .carryBoth);
    await _limit(50000, from: '2027-01-01', carry: .carrySurplus);
    final before = await _store.budgets.limitsOf(key);
    expect(before.all, hasLength(4));
    final left = await _store.budgets.end(
      key,
      from: _d('2026-12-01'),
      change: _on('2026-12-22'),
    );
    expect((await _read()).lines, isEmpty);
    await _store.budgets.putBack(key, before, _on('2026-12-22'), left: left);
    expect((await _store.budgets.limitsOf(key)).all, before.all);
  });

  test('it does not come back over what was done since', () async {
    final key = _key('food.groceries');
    Future<(Limits, LimitsLeft)> takeAway() async => (
      await _store.budgets.limitsOf(key),
      await _store.budgets.end(
        key,
        from: _d('2026-12-01'),
        change: _on('2026-12-22'),
      ),
    );
    await _limit(30000);
    var (before, left) = await takeAway();
    Future<void> undo() =>
        _store.budgets.putBack(key, before, _on('2026-12-22'), left: left);
    await _limit(20000);
    await expectLater(undo(), _refused(.changedSince));
    expect(await _figures('2026-12-22'), [(20000, 0, 0)]);

    (before, left) = await takeAway();
    // Nothing rests on the periods any more: they can become weeks, and the 1st
    // of December does not begin one.
    await _store.budgets.chooseCycle(const .weekly(), _on('2026-12-22'));
    await expectLater(undo(), _refused(.changedSince));
    expect((await _read()).isCycleFree, isTrue);
  });

  test('a limit of a month does not come back as one of a week', () async {
    // This first of the month is a Monday.
    final key = _key('food.groceries');
    await _limit(30000, from: '2027-02-01');
    final before = await _store.budgets.limitsOf(key);
    final left = await _store.budgets.end(
      key,
      from: _d('2027-02-01'),
      change: _on('2026-12-22'),
    );
    await _store.budgets.chooseCycle(const .weekly(), _on('2026-12-22'));
    await expectLater(
      _store.budgets.putBack(key, before, _on('2026-12-22'), left: left),
      _refused(.changedSince),
    );
    expect((await _read()).isCycleFree, isTrue);
  });

  test('it does not come back to a category that is gone', () async {
    final key = _key('food.groceries');
    await _limit(30000);
    final before = await _store.budgets.limitsOf(key);
    final left = await _store.budgets.end(
      key,
      from: _d('2026-12-01'),
      change: _on('2026-12-22'),
    );
    await _store.categories.merge(
      from: key.categoryId,
      into: _categories['food.restaurants']!,
      change: _on('2026-12-22'),
    );
    await expectLater(
      _store.budgets.putBack(key, before, _on('2026-12-22'), left: left),
      _refused(.changedSince),
    );
    expect((await _read()).isCycleFree, isTrue);
  });

  test('an amount that is given again holds for later as well', () async {
    final key = _key('food.groceries');
    await _limit(30000, carry: .carrySurplus, basis: .originalAmount);
    await _limit(27500, from: '2027-01-01');
    await _limit(30000);
    var limits = await _store.budgets.limitsOf(key);
    expect(limits.on(_d('2027-01-01'))!.amount, _e(30000));

    await _store.budgets.end(
      key,
      from: _d('2027-01-01'),
      change: _on('2026-12-22'),
    );
    await _limit(30000);
    limits = await _store.budgets.limitsOf(key);
    expect(limits.on(_d('2027-01-01'))!.amount, _e(30000));
    expect(limits.all.map((one) => (one.basis, one.carry)).toSet(), {
      (CountBasis.originalAmount, CarryOver.carrySurplus),
    });
  });

  test('what is carried changes after the period that is chosen', () async {
    final key = _key('food.groceries');
    Future<List<(Day, CarryOver)>> carried() async => [
      for (final one in (await _store.budgets.limitsOf(key)).all)
        (one.from, one.carry),
    ];
    await _limit(30000);
    await _limit(null, from: '2027-02-01', carry: .carryBoth);
    final planned = [
      (_d('2026-12-01'), CarryOver.none),
      (_d('2027-03-01'), CarryOver.carryBoth),
    ];
    expect(await carried(), planned);
    // December did not say it yet, though a later month does.
    await _limit(null, carry: .carryBoth);
    expect(await carried(), [
      planned.first,
      (_d('2027-01-01'), CarryOver.carryBoth),
      planned.last,
    ]);
    // Said again, it writes nothing.
    final before = await carried();
    await _limit(null, carry: .carryBoth);
    expect(await carried(), before);
    // A later month that says otherwise follows, though the next one does not
    // change.
    await _limit(null, from: '2027-01-01', carry: .none);
    await _limit(null, carry: .carryBoth);
    expect((await carried()).skip(1).map((one) => one.$2).toSet(), {
      CarryOver.carryBoth,
    });
  });

  test('a limit that begins again leaves alone what the month before '
      'said', () async {
    final key = _key('food.groceries');
    for (final (said, again, carried) in [
      (CarryOver.none, CarryOver.carrySurplus, 0),
      (CarryOver.carrySurplus, CarryOver.none, 30000),
    ]) {
      await _limit(30000, carry: said);
      await _store.budgets.end(
        key,
        from: _d('2027-01-01'),
        change: _on('2026-12-22'),
      );
      await _limit(30000, from: '2027-01-01', carry: again);
      expect(await _figures('2027-01-05'), [(30000, carried, 0)]);
      final limits = await _store.budgets.limitsOf(key);
      expect(limits.carryInto(_d('2027-02-01')), again);
      await _store.budgets.end(
        key,
        from: _d('2026-12-01'),
        change: _on('2026-12-22'),
      );
    }
  });

  test('without an amount yet, one is needed', () async {
    await expectLater(_limit(null, carry: .carryBoth), throwsArgumentError);
    expect((await _read()).lines, isEmpty);
  });

  test('what is not said keeps what was planned for later', () async {
    final key = _key('food.groceries');
    await _limit(30000);
    await _limit(27500, from: '2027-01-01');
    await _limit(null, carry: .carryBoth);
    await _limit(null, basis: .originalAmount);
    final all = (await _store.budgets.limitsOf(key)).all;
    expect(
      [for (final one in all) (one.from, one.amount, one.basis, one.carry)],
      [
        (
          _d('2026-12-01'),
          _e(30000),
          CountBasis.originalAmount,
          CarryOver.none,
        ),
        (
          _d('2027-01-01'),
          _e(27500),
          CountBasis.originalAmount,
          CarryOver.carryBoth,
        ),
      ],
    );
  });

  test(
    'what has no category counts in the line that is on just that',
    () async {
      final none = await _pay(-700, category: 'other.uncategorised');
      final payment = Payment(
        accountId: _bank,
        day: _d('2026-12-10'),
        amount: _e(-1000),
        splits: [
          Split(amount: _e(-600), categoryId: _categories['food.groceries']),
          Split(amount: _e(-400)),
        ],
      );
      final part = (await _store.entries.save([
        payment,
      ], _on('2026-12-22'))).single;
      await _pay(5000, category: 'other.uncategorised');
      await _limit(20000);
      await _limit(30000, key: _key('other'));
      await _limit(40000, key: _key('other.uncategorised'));
      expect(await _figures('2026-12-22'), [
        (20000, 0, 600),
        (30000, 0, 1100),
        (40000, 0, 1100),
      ]);
      // The list that the line opens is the same.
      for (final category in ['other', 'other.uncategorised']) {
        expect(
          await _found((
            categoryId: _categories[category]!,
            currency: _eur,
            basis: .accountAmount,
            period: const BudgetCycle.monthly().holding(_d('2026-12-01')),
            until: _d('2026-12-22'),
            isWithoutOccasional: false,
          )),
          {none, part},
        );
      }
    },
  );

  test('a category says whether it has, or had, a limit', () async {
    Future<bool> has(String category) =>
        _store.budgets.hasLimits(_categories[category]!);
    await _limit(40000, from: '2026-11-01', on: '2026-11-10');
    await _store.budgets.end(
      _key('food.groceries'),
      from: _d('2026-12-01'),
      change: _on('2026-12-22'),
    );
    expect((await has('food.groceries'), await has('food')), (true, false));
  });

  test('a limit for the year leaves the periods free', () async {
    await _limit(
      90000,
      key: _key('food.groceries', span: .year),
      from: '2026-01-01',
    );
    expect((await _read()).isCycleFree, isTrue);
    await _store.budgets.chooseCycle(const .weekly(), _on('2026-12-22'));
    expect((await _read()).cycle, const BudgetCycle.weekly());
    await _limit(10000, from: '2026-12-21');
    expect((await _read()).isCycleFree, isFalse);
  });

  test('a year is beside its periods, and neither moves the other', () async {
    final year = _key('food.groceries', span: .year);
    await _pay(-3000);
    await _pay(-7000, day: '2026-10-10');
    await _limit(5000);
    await _limit(9000, key: year, from: '2026-01-01');
    expect(await _figures('2026-12-22'), [(5000, 0, 3000), (9000, 0, 10000)]);
    expect(
      [for (final line in (await _read()).lines) line.state.pace.state],
      [PaceState.onTrack, PaceState.over],
    );
    await _limit(6000);
    expect((await _figures('2026-12-22')).last, (9000, 0, 10000));
    // Seen from a period that is over, it is the year that it ended in.
    final seen = await _read(today: '2027-01-10');
    expect(seen.lines.last.state.period, Period.year(2026));
  });

  group('is refused:', () {
    test(
      'a limit of what is no expense',
      () => expectLater(
        _limit(100, key: _key('income.salary')),
        _refused(.notAnExpense),
      ),
    );

    test(
      'one from the middle of a period',
      () =>
          expectLater(_limit(100, from: '2026-12-02'), _refused(.notAFirstDay)),
    );

    test(
      'one from a period that is over',
      () => expectLater(_limit(100, from: '2026-11-01'), _refused(.isPast)),
    );

    test('one of nothing', () => expectLater(_limit(0), throwsArgumentError));

    test('other periods under a line', () async {
      await _limit(100);
      await expectLater(
        _store.budgets.chooseCycle(const .weekly(), _on('2026-12-22')),
        _refused(.hasLines),
      );
      expect((await _read()).isCycleFree, isFalse);
    });
  });

  test('periods can begin on another day, or be weeks', () async {
    await _pay(-3000, day: '2026-12-20');
    await _pay(-1000, day: '2026-12-24');
    await _store.budgets.chooseCycle(
      const .monthly(startDay: 25),
      _on('2026-12-22'),
    );
    expect((await _read()).period, Period(_d('2026-11-25'), _d('2026-12-24')));
    await _store.budgets.chooseCycle(
      const .weekly(startDay: 7),
      _on('2026-12-22'),
    );
    await _limit(5000, from: '2026-12-20', carry: .carrySurplus);
    final budget = await _read(today: '2026-12-24');
    expect(budget.period, Period(_d('2026-12-20'), _d('2026-12-26')));
    expect(budget.cycle, const BudgetCycle.weekly(startDay: 7));
    expect(await _figures('2026-12-26'), [(5000, 0, 4000)]);
    expect(await _figures('2026-12-27'), [(5000, 1000, 0)]);
    expect(await _db.select(_db.budgetTable).get(), hasLength(1));
  });

  test('without the occasional expenses, and how much that leaves', () async {
    await _pay(-3000);
    await _pay(-9000, isOccasional: true);
    await _limit(40000);
    final state = (await _read(isWithoutOccasional: true)).lines.single.state;
    expect((state.spent, state.leftOut), (_e(3000), _e(9000)));
    expect((await _read()).lines.single.state.spent, _e(12000));
  });

  test('a period looks back three of them for what is usual', () async {
    await _pay(-3000, day: '2026-09-01');
    await _pay(-3100, day: '2026-10-05');
    await _pay(-90000, day: '2026-11-05');
    await _limit(40000, on: '2026-12-10');
    final line = (await _read(on: '2026-12-10', today: '2026-12-10')).lines;
    // The middle one is 1,00 a day, and 21 days of 31 are left.
    expect(line.single.state.pace.perDay, _e(68));
  });

  test('what is carried comes from the first period of the line', () async {
    await _pay(-50000, day: '2026-07-10');
    await _limit(
      40000,
      from: '2026-07-01',
      on: '2026-07-10',
      carry: .carryBoth,
    );
    expect(await _figures('2026-12-22'), [(40000, 150000, 0)]);
  });

  test('is read again after a limit changes', () async {
    final limits = _store.budgets
        .watch(on: _d('2026-12-22'), today: _d('2026-12-22'))
        .map((it) => [for (final one in it.lines) one.state.limit.minor]);
    final done = expectLater(
      limits,
      emitsInOrder([
        <int>[],
        [100],
        [200],
      ]),
    );
    await pumpEventQueue();
    await _limit(100);
    await pumpEventQueue();
    await _limit(200);
    await done;
  });

  test('a year looks back twelve months for what is usual', () async {
    // 31,00 in each month from January to November, and none in December.
    for (var month = 1; month <= 11; month++) {
      final two = '$month'.padLeft(2, '0');
      await _pay(-3100, day: '2026-$two-05');
    }
    await _limit(
      90000,
      key: _key('food.groceries', span: .year),
      from: '2027-01-01',
      on: '2027-01-10',
    );
    final line = (await _read(on: '2027-04-10', today: '2027-04-10')).lines;
    // The middle one of twelve months is 1,00 a day, and 265 of 365 are left.
    expect(line.single.state.spent, _e(0));
    expect(line.single.state.pace.perDay, _e(73));
  });

  test(
    'the three that cost the most are told before the first limit',
    () async {
      await _pay(-3000, day: '2026-11-10');
      await _pay(-3000, day: '2026-10-10');
      await _pay(-9000, day: '2026-11-10', category: 'transport');
      await _pay(-2000, day: '2026-11-10', category: 'housing.energy');
      await _pay(-1000, day: '2026-11-10', category: 'food');
      await _pay(-900000, day: '2026-11-10', account: _dinars);
      await _pay(-99000, day: '2026-08-31', category: 'food');
      await _pay(-99000, category: 'food');
      // A limit on what has no category is no advice.
      await _pay(-9900, day: '2026-11-10', category: 'other.uncategorised');
      expect(
        [
          for (final (:categoryId, :spent) in (await _read()).costliest)
            (categoryId, spent),
        ],
        [
          (_categories['transport'], _e(9000)),
          (_categories['food.groceries'], _e(6000)),
          (_categories['housing.energy'], _e(2000)),
        ],
      );
      await _limit(100);
      expect((await _read()).costliest, isEmpty);
    },
  );

  group('two categories that become one', () {
    Future<void> merge({
      Map<LineKey, JoinedLimit> limits = const {},
      String into = 'transport',
    }) => _store.categories.merge(
      from: _categories['food.groceries']!,
      into: _categories[into]!,
      change: _on('2026-12-22'),
      limits: limits,
    );
    Future<List<LimitClash>> clashes({String into = 'transport'}) =>
        _store.budgets.clashes(
          from: _categories['food.groceries']!,
          into: _categories[into]!,
          today: _d('2026-12-22'),
        );

    test('keep the limit of the one that had one', () async {
      await _pay(-3000);
      await _pay(-500, category: 'transport');
      await _limit(40000, from: '2026-11-01', on: '2026-11-10');
      await merge();
      final line = (await _read()).lines.single;
      expect(line.key, _key('transport'));
      expect((line.state.limit, line.state.spent), (_e(40000), _e(3500)));
      expect(await _figures('2026-11-30'), [(40000, 0, 0)]);
      expect(await _rows(), 1);
    });

    group('of two', () {
      late LineKey transport;
      setUp(() async {
        transport = _key('transport');
        await _limit(
          60000,
          key: transport,
          from: '2026-11-01',
          on: '2026-11-10',
        );
        await _limit(5000, from: '2026-11-01', on: '2026-11-10');
        await _pay(-62000, day: '2026-11-05', category: 'transport');
        await _pay(-4000, day: '2026-11-06');
      });

      test('the user is asked, line by line', () async {
        await _limit(
          7000,
          from: '2027-01-01',
          key: _key('food.groceries', currency: _tnd),
        );
        expect(await clashes(), [
          (
            key: transport,
            from: _d('2026-12-01'),
            stays: _e(60000),
            goes: _e(5000),
            hasOtherRules: false,
            changesLater: false,
          ),
        ]);
        await _limit(
          9000,
          from: '2027-01-01',
          key: _key('transport', currency: _tnd),
        );
        expect((await clashes()).last, (
          key: _key('transport', currency: _tnd),
          from: _d('2027-01-01'),
          stays: Money(9000, _tnd),
          goes: Money(7000, _tnd),
          hasOtherRules: false,
          changesLater: false,
        ));
      });

      test('and told what else the answer decides', () async {
        await _limit(80000, key: transport, from: '2027-02-01');
        await _store.budgets.save(
          _key('food.groceries'),
          from: _d('2026-12-01'),
          change: _on('2026-12-22'),
          basis: CountBasis.originalAmount,
        );
        final clash = (await clashes()).single;
        expect((clash.hasOtherRules, clash.changesLater), (true, true));
      });

      test('nothing is done without an answer', () async {
        await expectLater(merge(), throwsA(isA<BudgetRefused>()));
        expect(await _rows(), 2);
        expect(await _figures('2026-11-30'), hasLength(2));
      });

      test('the sum', () async {
        await merge(limits: {transport: const SumOfLimits()});
        expect(await _figures('2026-12-22'), [(65000, 0, 0)]);
        // As before: 20 over in one, 10 left in the other.
        expect(await _figures('2026-11-30'), [(65000, 0, 66000)]);
        expect(await _rows(), 1);
      });

      test('the one of the category that stays', () async {
        await merge(limits: {transport: const FirstLimit()});
        expect(await _figures('2026-12-22'), [(60000, 0, 0)]);
        expect(await _figures('2026-11-30'), [(65000, 0, 66000)]);
      });

      test('another amount', () async {
        await merge(limits: {transport: OtherLimit(_e(62000))});
        expect(await _figures('2026-12-22'), [(62000, 0, 0)]);
        expect(await _figures('2026-11-30'), [(65000, 0, 66000)]);
        await expectLater(
          merge(limits: {transport: OtherLimit(_e(0))}),
          throwsA(anything),
        );
      });
    });

    test('a group keeps its limit: it counted the other one already', () async {
      await _limit(60000, key: _key('food'));
      await _limit(5000);
      expect(await clashes(into: 'food'), isEmpty);
      await merge(into: 'food');
      expect(await _figures('2026-12-22'), [(60000, 0, 0)]);
    });

    test('nor does it take one for the time when it had none', () async {
      await _limit(10000, from: '2026-09-01', on: '2026-09-02');
      await _limit(
        40000,
        key: _key('food'),
        from: '2026-11-01',
        on: '2026-11-02',
        carry: CarryOver.carryBoth,
      );
      for (final month in ['09', '10', '11', '12']) {
        await _pay(-39000, day: '2026-$month-05');
      }
      final before = (await _read()).lines.first.state;
      expect(before.remaining, _e(2000));
      await merge(into: 'food');
      final after = (await _read()).lines.single.state;
      expect((after.carried, after.remaining), (_e(1000), _e(2000)));
      expect(await _figures('2026-10-31'), isEmpty);
    });

    test('a group without a limit stays without', () async {
      await _limit(10000);
      await merge(into: 'food');
      expect((await _read()).lines, isEmpty);
    });

    group('and what was carried', () {
      setUp(() async {
        await _limit(
          40000,
          key: _key('transport'),
          from: '2026-11-01',
          on: '2026-11-02',
          carry: CarryOver.carryBoth,
        );
        await _pay(-39000, day: '2026-11-05', category: 'transport');
      });

      test('goes on when the other one was spent nothing on', () async {
        await merge();
        expect(await _figures('2026-12-22'), [(40000, 1000, 0)]);
      });

      test('begins again when the other one had no limit for it', () async {
        await _pay(-20000, day: '2026-11-06');
        await merge();
        expect(await _figures('2026-12-22'), [(40000, 0, 0)]);
        // The month after, it is carried again.
        final next = await _read(on: '2027-01-02', today: '2027-01-02');
        expect(next.lines.single.state.carried, _e(40000));
      });

      test('begins again when only one of the two was carried', () async {
        await _limit(5000, from: '2026-11-01', on: '2026-11-02');
        await merge(limits: {_key('transport'): const FirstLimit()});
        expect(await _figures('2026-12-22'), [(40000, 0, 0)]);
      });

      test('goes on when both were', () async {
        await _limit(
          5000,
          from: '2026-11-01',
          on: '2026-11-02',
          carry: CarryOver.carryBoth,
        );
        await merge(limits: {_key('transport'): const FirstLimit()});
        expect(await _figures('2026-12-22'), [(40000, 6000, 0)]);
      });
    });

    test('and a day that a deleted limit still holds', () async {
      await _limit(60000, key: _key('transport'));
      await _store.budgets.end(
        _key('transport'),
        from: _d('2026-12-01'),
        change: _on('2026-12-22'),
      );
      await _limit(5000);
      await merge();
      expect(await _figures('2026-12-22'), [(5000, 0, 0)]);
    });
  });
}
