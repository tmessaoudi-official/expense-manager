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

  test('a fee that was read at zero waits for its rate', () {
    Fee read(int minor) =>
        Fee(accountId: 'a', amount: Money.zero(eur), read: Money(minor, eur));
    expect(read(0).isWaiting, isTrue);
    expect(payment(fees: [read(0)]).problems, isEmpty);
    // Wiped by the user.
    expect(read(5).isWaiting, isFalse);
    expect(payment(fees: [read(5)]).problems, {EntryProblem.nothing});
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
    final found = rescale([
      Split(
        amount: Money(-1800, eur),
        categoryId: 'food',
        source: CategorySource.words,
        confidence: 8333,
      ),
    ], Money(-1790, eur)).single;
    expect((found.source, found.confidence), (CategorySource.words, 8333));
    expect(rescale([part(0)], Money(-5, eur)).single.amount, Money(-5, eur));
  });

  test('each new rate shares what was typed, not the last rounding', () {
    Split part(int minor, int typed) =>
        Split(amount: Money(minor, eur), original: Money(typed, tnd));
    var parts = [part(-1800, -60000), part(-1200, -40000)];
    for (final (total, wanted) in [
      (0, [0, 0]),
      (-1, [-1, 0]),
      (-2979, [-1787, -1192]),
      (-3000, [-1800, -1200]),
    ]) {
      parts = rescale(parts, Money(total, eur));
      expect([for (final part in parts) part.amount.minor], wanted);
      expect(
        [for (final part in parts) part.original!.minor],
        [-60000, -40000],
      );
    }
  });

  test('the parts that were typed add up to what was typed', () {
    Set<EntryProblem> problems(
      List<Money?> typed, {
      ForeignAmount? foreign,
      bool isAtHome = false,
    }) => Payment(
      accountId: 'a',
      day: Day(2026, 12, 18),
      amount: Money(-3000, eur),
      splits: [
        for (final (index, original) in typed.indexed)
          Split(amount: Money(index == 0 ? -3000 : 0, eur), original: original),
      ],
      foreign: isAtHome
          ? null
          : ForeignAmount(
              original: Money(-100000, tnd),
              status: FxStatus.estimated,
            ),
    ).problems;
    Money dinars(int minor) => Money(minor, tnd);
    expect(problems([null]), isEmpty);
    expect(problems([null, null], isAtHome: true), isEmpty);
    expect(problems([dinars(-60000), dinars(-40000)]), isEmpty);
    expect(problems([dinars(-100000), dinars(0)]), isEmpty);
    const refused = {EntryProblem.badOriginal};
    expect(problems([dinars(-100000)]), refused);
    expect(problems([null, null]), refused);
    expect(problems([dinars(-100000), null]), refused);
    expect(problems([dinars(-60000), dinars(-30000)]), refused);
    expect(problems([dinars(-140000), dinars(40000)]), refused);
    expect(problems([Money(-60000, eur), Money(-40000, eur)]), refused);
    expect(problems([dinars(-60000), dinars(-40000)], isAtHome: true), refused);
  });
}
