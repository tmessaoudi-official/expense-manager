import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency eur = Currency.of('EUR');
final Currency tnd = Currency.of('TND');
final Day day = Day(2026, 12, 18);

FxRate rate(String value, FxProvider provider) => FxRate(
  base: eur,
  quote: tnd,
  value: Decimal.parse(value),
  day: day,
  provider: provider,
);

Payment payment({
  int minor = -3000,
  Money? original,
  FxStatus status = FxStatus.estimated,
  List<int>? parts,
  List<Fee> fees = const [],
}) => Payment(
  accountId: 'a',
  day: day,
  amount: Money(minor, eur),
  splits: [
    for (final part in parts ?? [minor]) Split(amount: Money(part, eur)),
  ],
  fees: fees,
  foreign: ForeignAmount(
    original: original ?? Money(-100000, tnd),
    status: status,
  ),
);

void main() {
  test('an amount in another currency is another one, on the same side', () {
    expect(payment().problems, isEmpty);
    for (final wrong in [
      payment(original: Money(-3000, eur)),
      payment(original: Money(100000, tnd)),
      payment(original: Money.zero(tnd)),
      payment(status: FxStatus.none),
      payment(status: FxStatus.unconverted),
    ]) {
      expect(wrong.problems, {EntryProblem.badOriginal});
    }
    expect(payment(original: Money(-1000000000000001, tnd)).problems, {
      EntryProblem.tooLarge,
    });
  });

  test('without a rate it may be nothing, in one part', () {
    expect(payment(minor: 0, status: FxStatus.unconverted).problems, isEmpty);
    expect(payment(minor: 0).problems, {EntryProblem.nothing});
    expect(
      payment(minor: 0, status: FxStatus.unconverted, parts: [0, 0]).problems,
      {EntryProblem.partsNeedRate},
    );
  });

  test('a fee is above zero', () {
    Set<EntryProblem> of(int minor) => payment(
      fees: [Fee(accountId: 'a', amount: Money(minor, eur))],
    ).problems;
    expect(of(1), isEmpty);
    expect(of(0), {EntryProblem.nothing});
    expect(of(-1), {EntryProblem.nothing});
  });

  test('an estimate says where its rate is from', () {
    final paid = Money(-100000, tnd);
    final found = estimate(
      paid,
      eur,
      rates: [rate('3.3565', FxProvider.bct), rate('3', FxProvider.user)],
      day: day,
    );
    expect(found.amount, Money(-2979, eur));
    expect(found.foreign.source, FxSource.reference);
    expect(found.foreign.status, FxStatus.estimated);
    expect(found.foreign.rateDay, day);

    final typed = estimate(
      paid,
      eur,
      rates: [rate('4', FxProvider.user)],
      day: day,
    );
    expect(typed.amount, Money(-2500, eur));
    expect(typed.foreign.source, FxSource.user);

    final yen = Currency.of('JPY');
    final joined = estimate(
      Money(-1000, yen),
      tnd,
      rates: [
        rate('3.2', FxProvider.bct),
        FxRate(
          base: eur,
          quote: yen,
          value: Decimal.fromInt(160),
          day: day,
          provider: FxProvider.ecb,
        ),
      ],
      day: day,
    );
    expect(joined.amount, Money(-20000, tnd));
    expect(joined.foreign.source, FxSource.derived);

    final none = estimate(paid, eur, rates: const [], day: day);
    expect(none.amount, Money.zero(eur));
    expect(none.foreign.status, FxStatus.unconverted);
    expect(none.foreign.rate, isNull);
  });

  test('parts keep their shares, and what they are for', () {
    Split part(int minor, [String? category]) =>
        Split(amount: Money(minor, eur), categoryId: category);
    final parts = rescale([
      part(-1800, 'food'),
      part(-1200),
    ], Money(-2979, eur));
    expect([for (final part in parts) part.amount.minor], [-1787, -1192]);
    expect(parts.first.categoryId, 'food');
    expect(rescale([part(0)], Money(-5, eur)).single.amount, Money(-5, eur));
  });
}
