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
  int minor, {
  LineKey? key,
  String from = '2026-12-01',
  String on = '2026-12-22',
  CarryOver carry = .none,
  CountBasis basis = .accountAmount,
}) {
  final line = key ?? _key('food.groceries');
  return _store.budgets.save(
    line,
    amount: Money(minor, line.currency),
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
    Future<void> merge() => _store.categories.merge(
      from: _categories['food.groceries']!,
      into: _categories['transport']!,
      change: _on('2026-12-22'),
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
    });

    test('of two, keep the one of the category that stays', () async {
      await _limit(60000, key: _key('transport'));
      await _limit(5000, from: '2026-11-01', on: '2026-11-10');
      await _limit(
        5000,
        from: '2027-01-01',
        key: _key('food.groceries', currency: _tnd),
      );
      await merge();
      expect(await _figures('2026-11-30'), [(5000, 0, 0)]);
      expect(await _figures('2026-12-22'), [(60000, 0, 0)]);
      expect(
        (await _read(on: '2027-01-10', today: '2027-01-10')).lines,
        hasLength(2),
      );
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
