import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// What an expense says of its limits (`BUD-009`), and what is over in the
/// periods (`BUD-010`), as the ledger tells them.
late StoreDatabase _db;
late Store _store;
late String _bank;
late Map<String, String> _categories;
int _minute = 0;

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');

Day _d(String day) => Day.parse(day);
Money _e(int minor) => Money(minor, _eur);

Change _on(String day) {
  final change = changeAt(++_minute);
  return Change(at: change.at, today: _d(day), newId: change.newId);
}

Payment _payment(
  int minor, {
  String? id,
  String day = '2026-12-10',
  Map<String, int>? parts,
  String category = 'food.groceries',
  bool isOccasional = false,
  ForeignAmount? foreign,
}) => Payment(
  id: id,
  accountId: _bank,
  day: _d(day),
  amount: _e(minor),
  foreign: foreign,
  splits: [
    for (final MapEntry(:key, :value) in (parts ?? {category: minor}).entries)
      Split(amount: _e(value), categoryId: _categories[key]),
  ],
  isOccasional: isOccasional,
);

Future<String> _pay(
  int minor, {
  String day = '2026-12-10',
  String category = 'food.groceries',
  bool isOccasional = false,
}) async => (await _store.entries.save([
  _payment(minor, day: day, category: category, isOccasional: isOccasional),
], _on('2026-12-22'))).single;

Future<void> _limit(
  int minor, {
  String category = 'food.groceries',
  String from = '2026-12-01',
  LimitSpan span = .period,
  Currency? currency,
  CountBasis? basis,
  CarryOver? carry,
}) => _store.budgets.save(
  (categoryId: _categories[category]!, currency: currency ?? _eur, span: span),
  amount: Money(minor, currency ?? _eur),
  from: _d(from),
  basis: basis,
  carry: carry,
  change: _on(from),
);

/// The name of each limit, what was left, what will be, and whether that one
/// is crossed.
Future<List<(String, int, int, bool)>> _said(
  Payment payment, {
  String today = '2026-12-22',
  bool isWithoutOccasional = false,
  CameBack? repaid,
}) async {
  final running = await _store.budgets
      .watchRunning(today: _d(today), isWithoutOccasional: isWithoutOccasional)
      .first;
  return [
    for (final (:key, :effect) in running.after(payment, repaid: repaid))
      (
        _categories.entries
                .firstWhere((one) => one.value == key.categoryId)
                .key +
            (key.span == LimitSpan.year ? ' year' : ''),
        effect.stood.remaining.minor,
        effect.after.remaining.minor,
        effect.crosses,
      ),
  ];
}

Future<List<Budget>> _past({String today = '2026-12-22', int most = 6}) =>
    _store.budgets.watchPast(today: _d(today), most: most).first;

void main() {
  setUp(() async {
    _db = StoreDatabase(memory());
    addTearDown(_db.close);
    _store = Store(_db);
    await _store.identity.createOwner(owner, _on('2026-01-01'));
    _bank = await _store.accounts.save(
      Account(
        name: 'bank',
        type: AccountType.current,
        country: 'FR',
        opening: _e(100000),
        openingDay: _d('2026-01-01'),
      ),
      _on('2026-01-01'),
    );
    _categories = {
      for (final row
          in await _db
              .customSelect('SELECT id, seed_key AS k FROM category')
              .get())
        row.read<String>('k'): row.read<String>('id'),
    };
  });

  group('an expense', () {
    test('a repayment that is linked, or no longer, counts once', () async {
      await _limit(10000);
      final purchase = await _pay(-9000);
      final refund = await _pay(3000, day: '2026-12-12');
      Future<int> left() async =>
          (await _store.budgets
                  .watch(on: _d('2026-12-22'), today: _d('2026-12-22'))
                  .first)
              .lines
              .single
              .state
              .remaining
              .minor;
      expect(await left(), 4000);
      Future<int> told({
        Set<String> taken = const {},
        List<Payment> freed = const [],
        CameBack? repaid,
      }) async =>
          (await _store.budgets.watchRunning(today: _d('2026-12-22')).first)
              .after(
                _payment(-9000, id: purchase),
                repaid: repaid,
                taken: taken,
                freed: freed,
              )
              .single
              .effect
              .after
              .remaining
              .minor;
      CameBack back(int minor) => CameBack.of(_e(9000), [
        if (minor > 0) (value: Converted(_e(minor), null), isEstimated: false),
      ]);
      expect(await told(taken: {refund}, repaid: back(3000)), 4000);
      await _store.repayments.link(purchase, refund, _on('2026-12-22'));
      expect(await left(), 4000);
      expect(
        await told(
          freed: [_payment(3000, id: refund, day: '2026-12-12')],
          repaid: back(0),
        ),
        4000,
      );
      expect(await told(repaid: back(3000)), 4000);
    });

    test('says what will be left, and what the save then leaves', () async {
      await _limit(10000);
      await _pay(-9000);
      expect(await _said(_payment(-1000)), [
        ('food.groceries', 1000, 0, false),
      ]);
      expect(await _said(_payment(-1001)), [
        ('food.groceries', 1000, -1, true),
      ]);
      await _pay(-1001);
      expect(await _said(_payment(-500)), [
        ('food.groceries', -1, -501, false),
      ]);
    });

    test('that is corrected takes its own place', () async {
      await _limit(10000);
      final id = await _pay(-9000);
      expect(await _said(_payment(-9500, id: id)), [
        ('food.groceries', 1000, 500, false),
      ]);
      expect(await _said(_payment(-10500, id: id)), [
        ('food.groceries', 1000, -500, true),
      ]);
      // As it is.
      expect(await _said(_payment(-9000, id: id)), [
        ('food.groceries', 1000, 1000, false),
      ]);
      // Out of the category, it says nothing of it any more.
      expect(
        await _said(_payment(-9000, id: id, category: 'transport.fuel')),
        isEmpty,
      );
    });

    test('counts in its category, its group and its year', () async {
      await _limit(10000);
      await _limit(1500, category: 'food');
      await _limit(100000, span: .year, from: '2026-01-01');
      expect(await _said(_payment(-2000)), [
        ('food', 1500, -500, true),
        ('food.groceries', 10000, 8000, false),
        ('food.groceries year', 100000, 98000, false),
      ]);
      // Before the month that runs, only the year is left.
      expect(await _said(_payment(-2000, day: '2026-11-30')), [
        ('food.groceries year', 100000, 98000, false),
      ]);
    });

    test('gives each part to its own limit', () async {
      await _limit(10000);
      await _limit(300, category: 'transport');
      expect(
        await _said(
          _payment(
            -2000,
            parts: {'food.groceries': -1500, 'transport.fuel': -500},
          ),
        ),
        [
          ('transport', 300, -200, true),
          ('food.groceries', 10000, 8500, false),
        ],
      );
    });

    test('of tomorrow, or of another category, says nothing', () async {
      await _limit(10000);
      expect(await _said(_payment(-20000, day: '2026-12-23')), isEmpty);
      expect(await _said(_payment(-20000, day: '2025-12-22')), isEmpty);
      expect(await _said(_payment(-20000, category: 'transport')), isEmpty);
      // Money that comes back to the category takes nothing from it.
      expect(await _said(_payment(20000)), isEmpty);
    });

    test('that has no category is spent from the limit on those', () async {
      await _limit(1000, category: 'other.uncategorised');
      final bare = Payment(
        accountId: _bank,
        day: _d('2026-12-10'),
        amount: _e(-1200),
        splits: [Split(amount: _e(-1200))],
      );
      expect(await _said(bare), [('other.uncategorised', 1000, -200, true)]);
      expect(await _said(_payment(-1200, category: 'other.uncategorised')), [
        ('other.uncategorised', 1000, -200, true),
      ]);
    });

    test('that is occasional says nothing where those are left out', () async {
      await _limit(1000);
      final repair = _payment(-5000, isOccasional: true);
      expect(await _said(repair), [('food.groceries', 1000, -4000, true)]);
      expect(await _said(repair, isWithoutOccasional: true), isEmpty);
    });

    test('counts by its price where the limit does', () async {
      await _limit(100000, currency: _tnd, basis: .originalAmount);
      final priced = _payment(
        -3000,
        foreign: ForeignAmount(
          original: Money(-100500, _tnd),
          status: .estimated,
          source: .reference,
        ),
      );
      expect(await _said(priced), [('food.groceries', 100000, -500, true)]);
    });

    test('is lowered by what came back for it', () async {
      await _limit(1000);
      expect(
        await _said(
          _payment(-1500),
          repaid: CameBack.of(_e(1500), [
            (value: Converted(_e(700), null), isEstimated: false),
          ]),
        ),
        [('food.groceries', 1000, 200, false)],
      );
    });

    test('knows what a period before left', () async {
      await _limit(10000, from: '2026-11-01', carry: .carryBoth);
      await _pay(-12000, day: '2026-11-10');
      expect(await _said(_payment(-9000)), [
        ('food.groceries', 8000, -1000, true),
      ]);
    });
  });

  group('the periods before', () {
    test('are none without a limit, or in its first period', () async {
      expect(await _past(), isEmpty);
      await _limit(10000);
      expect(await _past(), isEmpty);
    });

    test('begin with the last one, and end where the limits began', () async {
      await _limit(10000, from: '2026-10-01');
      await _limit(5000, from: '2026-11-01');
      await _pay(-7000, day: '2026-10-05');
      await _pay(-7000, day: '2026-11-05');
      final past = await _past();
      expect(
        [for (final one in past) '${one.period.first}'],
        ['2026-11-01', '2026-10-01'],
      );
      expect(
        [for (final one in past) one.over],
        [
          [(over: _e(2000), left: _e(0))],
          [(over: _e(0), left: _e(3000))],
        ],
      );
    });

    test('are six at most', () async {
      await _limit(10000, from: '2026-01-01');
      final past = await _past();
      expect(past, hasLength(6));
      expect(past.last.period.first, _d('2026-06-01'));
    });
  });

  test('a group and its category are over by the same money once', () async {
    await _limit(1000);
    await _limit(1500, category: 'food');
    await _limit(100, span: .year, from: '2026-01-01');
    await _limit(500, category: 'transport');
    await _pay(-2000);
    final budget = await _store.budgets
        .watch(on: _d('2026-12-22'), today: _d('2026-12-22'))
        .first;
    // 10,00 over in groceries, 5,00 in the group: the larger one. The year is
    // not of the period.
    expect(budget.over, [(over: _e(1000), left: _e(500))]);
  });
}
