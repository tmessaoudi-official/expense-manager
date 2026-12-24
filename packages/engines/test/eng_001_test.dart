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
}) => AccountState(
  balance: balance,
  type: type,
  convertibility: convertibility,
  isOnBudget: isOnBudget,
  isArchived: isArchived,
);

void main() {
  final movements = [
    DayTotal(march(2), Money(-1450, eur)),
    DayTotal(march(4), Money(-500, eur)),
  ];
  Money on(int day) =>
      balanceOn(march(day), opening: Money(10000, eur), movements: movements);

  test('eng_001_v_1', () {
    expect(on(3), Money(8550, eur));
    expect(on(4), Money(8050, eur));
    expect(on(1), Money(10000, eur));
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

  test('a loan, blocked money and an archived account are not spendable', () {
    final pocket = pocketsOf([
      account(Money(100, eur)),
      account(Money(-90000, eur), type: AccountType.loan),
      account(Money(700, eur), convertibility: Convertibility.blocked),
      account(Money(900, eur), isArchived: true),
    ]).single;
    expect(pocket.spendable, Money(100, eur));
    expect(pocket.total, Money(-89200, eur));
    expect(pocketsOf([account(Money(900, eur), isArchived: true)]), isEmpty);
  });

  test('local money counts in its own pocket, which says so', () {
    final pockets = pocketsOf([
      account(Money(5000, tnd), convertibility: Convertibility.localOnly),
      account(Money(100, eur)),
    ]);
    expect(pockets.map((pocket) => pocket.spendable.minor), [5000, 100]);
    expect(pockets.map((pocket) => pocket.hasLocalOnly), [true, false]);
    expect(pockets.map((pocket) => pocket.isLocalOnly), [true, false]);
    final mixed = pocketsOf([
      account(Money(5000, tnd), convertibility: Convertibility.localOnly),
      account(Money(100, tnd)),
    ]).single;
    expect((mixed.hasLocalOnly, mixed.isLocalOnly), (true, false));
  });

  test('a movement in another currency is refused, never added', () {
    expect(
      () => balanceOn(
        march(9),
        opening: Money(1, tnd),
        movements: [DayTotal(march(1), Money(1, eur))],
      ),
      throwsA(isA<CurrencyMismatch>()),
    );
  });
}
