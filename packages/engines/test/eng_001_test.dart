import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency eur = Currency.of('EUR');
final Currency tnd = Currency.of('TND');
Day march(int day) => Day(2026, 3, day);

AccountState account(
  Money balance, {
  AccountType type = AccountType.current,
  Convertibility convertibility = Convertibility.unknown,
  bool isOnBudget = true,
  bool isArchived = false,
  bool isApart = false,
}) => AccountState(
  balance: balance,
  type: type,
  convertibility: convertibility,
  isOnBudget: isOnBudget,
  isArchived: isArchived,
  isApart: isApart,
);

void main() {
  final movements = [
    DayTotal(march(2), Money(-1450, eur)),
    DayTotal(march(4), Money(-500, eur)),
  ];
  Money on(int day) => balanceOn(
    march(day),
    opening: Money(10000, eur),
    since: march(1),
    movements: movements,
  );

  test('eng_001_v_1', () {
    expect(on(3), Money(8550, eur));
    expect(on(4), Money(8050, eur));
    expect(on(1), Money(10000, eur));
  });

  test('eng_001_v_4', () {
    Money on(int day, {bool isKnown = true}) => balanceOn(
      march(day),
      opening: Money(isKnown ? 10000 : 0, eur),
      since: isKnown ? march(10) : null,
      movements: [
        DayTotal(march(5), Money(-1450, eur)),
        DayTotal(march(12), Money(-500, eur)),
      ],
    );
    expect(on(10), Money(10000, eur));
    expect(on(12), Money(9500, eur));
    expect(on(5), Money(10000, eur));
    expect(on(4), Money(11450, eur));
    expect(on(12, isKnown: false), Money(-1950, eur));
  });

  test('eng_001_v_2', () {
    final pockets = pocketsOf([
      account(Money(8050, eur)),
      account(Money(500000, eur), type: AccountType.savings, isOnBudget: false),
      account(Money(120000, tnd), type: AccountType.cash),
    ]);
    expect(pockets.map((pocket) => pocket.spendable), [
      Money(8050, eur),
      Money(120000, tnd),
    ]);
    expect(pockets.map((pocket) => pocket.total), [
      Money(508050, eur),
      Money(120000, tnd),
    ]);
  });

  test('eng_001_v_5', () {
    final pocket = pocketsOf([
      account(Money(150000, eur)),
      account(Money(500000, eur), type: AccountType.savings, isOnBudget: false),
      account(Money(8000, eur), isOnBudget: false, isApart: true),
      account(Money(4000, eur), isOnBudget: false, isApart: true),
      account(
        Money(900, eur),
        isOnBudget: false,
        isApart: true,
        isArchived: true,
      ),
    ]).single;
    expect(pocket.total, Money(650000, eur));
    expect(pocket.apart, Money(12000, eur));
    expect(pocket.spendable, Money(150000, eur));
    // None is not the same as nothing left.
    expect(pocketsOf([account(Money(1, eur))]).single.apart, isNull);
    final alone = pocketsOf([
      account(Money.zero(tnd), isOnBudget: false, isApart: true),
    ]).single;
    expect((alone.total, alone.apart), (Money.zero(tnd), Money.zero(tnd)));
    // One that the user counts in what can be spent is in the total too.
    final counted = pocketsOf([account(Money(8000, eur), isApart: true)]);
    expect(counted.single.total, Money(8000, eur));
    expect(counted.single.apart, isNull);
  });

  test('a loan, blocked money and an archived account are not spendable', () {
    final pocket = pocketsOf([
      account(Money(100, eur)),
      account(Money(-90000, eur), type: AccountType.loan),
      account(Money(700, eur), convertibility: Convertibility.blocked),
      account(Money(900, eur), isArchived: true),
    ]).single;
    expect(
      (pocket.spendable, pocket.movable),
      (Money(100, eur), Money(100, eur)),
    );
    expect(pocket.total, Money(-89200, eur));
    expect(pocketsOf([account(Money(900, eur), isArchived: true)]), isEmpty);
  });

  test('local money counts in its own pocket, which says so', () {
    final pockets = pocketsOf([
      account(Money(5000, tnd), convertibility: Convertibility.localOnly),
      account(Money(100, eur)),
    ]);
    expect(pockets.map((pocket) => pocket.spendable.minor), [5000, 100]);
    expect(pockets.map((pocket) => pocket.movable.minor), [0, 100]);
    expect(pockets.map((pocket) => pocket.hasLocalOnly), [true, false]);
    expect(pockets.map((pocket) => pocket.isLocalOnly), [true, false]);
    final mixed = pocketsOf([
      account(Money(5000, tnd), convertibility: Convertibility.localOnly),
      account(Money(100, tnd)),
    ]).single;
    expect((mixed.hasLocalOnly, mixed.isLocalOnly), (true, false));
    expect((mixed.spendable.minor, mixed.movable.minor), (5100, 100));
  });

  test('a movement in another currency is refused, never added', () {
    expect(
      () => balanceOn(
        march(9),
        opening: Money(1, tnd),
        since: null,
        movements: [DayTotal(march(1), Money(1, eur))],
      ),
      throwsA(isA<CurrencyMismatch>()),
    );
  });
}
