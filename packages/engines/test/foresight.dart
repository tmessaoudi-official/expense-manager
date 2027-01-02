import 'package:engines/engines.dart';

final Currency eur = Currency.of('EUR');
final Currency tnd = Currency.of('TND');
Money euros(int minor) => Money(minor, eur);

/// A Tuesday.
final Day today = Day(2026, 3, 3);
Day ahead(int days) => today.addDays(days);

final learning = Learning(weeks: 0, purchases: 0, occasional: euros(0));

UsualWeek usual(int typical, {int? low, int? high}) => UsualWeek(
  occasional: euros(0),
  weeks: 8,
  purchases: 40,
  typical: euros(typical),
  low: euros(low ?? typical),
  high: euros(high ?? typical),
);

PocketFlow out(int days, int minor) =>
    PocketFlow(kind: .out, day: ahead(days), amount: euros(minor));
PocketFlow salary(int days, [int minor = 210000]) =>
    PocketFlow(kind: .sureIncome, day: ahead(days), amount: euros(minor));

/// One date of a series, open unless it was [paid].
DueDate date(
  Day day,
  Money price, {
  String account = 'bank',
  String? to,
  bool isIncome = false,
  bool isVariable = false,
  Money? careful,
  Money? paid,
}) {
  final series = Series(
    id: 'series',
    isIncome: isIncome,
    terms: [
      Terms(
        from: Day(2020, 1, 1),
        anchor: Day(2020, 1, 1),
        recurrence: const Monthly(day: 1),
        price: price,
        accountId: account,
        payeeId: to == null ? 'payee' : null,
        toAccountId: to,
        isAmountVariable: isVariable || careful != null,
        careful: careful,
      ),
    ],
  );
  return DueDate(
    series: series,
    day: day,
    state: expectedState(day, today: today, isPaid: paid != null),
    paidBy: paid == null
        ? null
        : Settlement(id: 'paid', day: day, amount: paid, accountId: account),
  );
}
