import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// Two currencies of a budget seen at one rate (`BUD-005`).
final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');
final Day _first = Day(2026, 12, 1);

FxRate _rate(
  String value,
  Day day, {
  Currency? base,
  Currency? quote,
  FxProvider provider = FxProvider.bct,
}) => FxRate(
  base: base ?? _eur,
  quote: quote ?? _tnd,
  value: Decimal.parse(value),
  day: day,
  provider: provider,
);

AppliedRate? _average(
  List<FxRate> rates, {
  int days = 4,
  Currency? from,
  Currency? to,
}) => averageRate(
  from: from ?? _tnd,
  to: to ?? _eur,
  rates: rates,
  first: _first,
  last: _first.addDays(days - 1),
);

typedef _Paid = ({String id, int minor});

Spending _spent(
  _Paid paid,
  Currency currency,
  Day day, {
  bool isOccasional = false,
}) => (
  id: paid.id,
  day: day,
  amount: Money(paid.minor, currency),
  isOccasional: isOccasional,
  isEstimated: paid.id == 'about',
  // Nothing is known of what it cost, unless it was a gift.
  withoutRate: {if (paid.minor == 0 && paid.id != 'free') paid.id},
);

/// A line of [currency] in December, where each purchase was made on the 10th,
/// and those [before] on the 10th of November.
({String categoryId, LineState state}) _line(
  Currency currency,
  int limit,
  List<_Paid> paid, {
  String categoryId = 'food',
  List<_Paid> before = const [],
  List<_Paid> occasional = const [],
  CarryOver? carry,
}) {
  final november = Day(2026, 11, 10);
  final december = Day(2026, 12, 10);
  return (
    categoryId: categoryId,
    state: stateOf(
      Limits([
        (
          from: Day(2026, 11, 1),
          amount: Money(limit, currency),
          basis: CountBasis.accountAmount,
          carry:
              carry ?? (before.isEmpty ? CarryOver.none : CarryOver.carryBoth),
        ),
      ]),
      cycle: const BudgetCycle.monthly(),
      period: Period(_first, Day(2026, 12, 31)),
      spending: (_) => [
        for (final one in before) _spent(one, currency, november),
        for (final one in paid) _spent(one, currency, december),
        for (final one in occasional)
          for (final day in [november, december])
            _spent(
              (id: '${one.id} ${day.month}', minor: one.minor),
              currency,
              day,
              isOccasional: true,
            ),
      ],
      currency: currency,
      today: Day(2026, 12, 22),
      since: Day(2026, 11, 1),
      isWithoutOccasional: true,
    )!,
  );
}

/// Four dinars for one euro.
final Map<String, AppliedRate> _four = {
  'TND': AppliedRate.of(_rate('4', _first), from: _tnd, day: _first),
};

void main() {
  group('the average of a period', () {
    test('weighs each day, and keeps a rate until the next one', () {
      // 0,25 on two days, 0,5 on two others.
      final rate = _average([
        _rate('4', _first),
        _rate('2', _first.addDays(2)),
      ])!;
      expect(rate.value, Decimal.parse('0.375'));
      expect(rate.provider, FxProvider.bct);
      expect(rate.day, _first.addDays(3));
    });

    test('starts from the last rate before it', () {
      expect(
        _average([_rate('4', _first.addDays(-3))])!.value,
        Decimal.parse('0.25'),
      );
    });

    test('leaves out the days before the first rate', () {
      expect(
        _average([_rate('4', _first.addDays(3))])!.value,
        Decimal.parse('0.25'),
      );
    });

    test('takes nothing from a rate of later', () {
      expect(_average([_rate('4', _first.addDays(4))]), isNull);
      expect(_average(const []), isNull);
    });

    test('says that it went through a third currency', () {
      final usd = Currency.of('USD');
      final rate = _average([
        _rate('4', _first),
        _rate('2', _first, quote: usd, provider: FxProvider.ecb),
      ], to: usd)!;
      expect(rate.value, Decimal.parse('0.5'));
      expect(rate.isDerived, isTrue);
      expect(_average([_rate('4', _first)])!.isDerived, isFalse);
    });

    test('of two sources is of neither', () {
      final usd = Currency.of('USD');
      final rate = _average(
        [
          _rate('1.1', _first, quote: usd, provider: FxProvider.user),
          _rate('1.3', _first.addDays(2), quote: usd, provider: FxProvider.ecb),
        ],
        from: _eur,
        to: usd,
      )!;
      expect(rate.value, Decimal.parse('1.2'));
      expect(rate.provider, FxProvider.blend);
    });
  });

  group('seen together', () {
    test('one category has one line, in the currency asked for', () {
      final [food] = seenTogether(
        [
          _line(_tnd, 400000, [(id: 'b', minor: 100000)]),
          _line(_eur, 30000, [(id: 'a', minor: 5000)]),
        ],
        _eur,
        rates: _four,
      );
      // 300,00 € and 400,000 DT; 50,00 € and 100,000 DT.
      expect(food.limit, Money(40000, _eur));
      expect(food.spent, Money(7500, _eur));
      expect(food.remaining, Money(32500, _eur));
    });

    test('what was carried goes with it', () {
      final [food] = seenTogether(
        [
          _line(_tnd, 400000, const [], before: [(id: 'cash', minor: 480000)]),
          _line(_eur, 30000, const [], before: [(id: 'card', minor: 10000)]),
        ],
        _eur,
        rates: _four,
      );
      expect(food.carried, Money(20000 - 2000, _eur));
      expect(food.available, Money(40000 + 18000, _eur));
    });

    test('a purchase that is in both was spent once', () {
      final [food] = seenTogether(
        [
          _line(_tnd, 400000, [
            (id: 'card', minor: 100000),
            (id: 'cash', minor: 40000),
          ]),
          _line(_eur, 30000, [(id: 'card', minor: 2700)]),
        ],
        _eur,
        rates: _four,
      );
      // What the card paid, and not what 100,000 DT would be.
      expect(food.spent, Money(2700 + 1000, _eur));
    });

    test('it is taken off what was carried once', () {
      Money carried({CarryOver dinars = .carryBoth, int more = 0}) =>
          seenTogether(
            [
              _line(
                _tnd,
                400000,
                const [],
                before: [
                  (id: 'card', minor: 100000),
                  (id: 'cash', minor: 40000 + more),
                ],
                carry: dinars,
              ),
              _line(_eur, 30000, const [], before: [(id: 'card', minor: 2700)]),
            ],
            _eur,
            rates: _four,
          ).single.carried;
      // 273,00 €, and 260,000 DT that did not have to lose 100,000 more.
      expect(carried(), Money(27300 + 9000, _eur));
      // These dinars were not carried, or none was left: there is nothing to
      // give back.
      expect(carried(dinars: .none), Money(27300, _eur));
      expect(carried(dinars: .carrySurplus, more: 300000), Money(27300, _eur));
    });

    test('one that waits for a rate counts where its price is known', () {
      final [food] = seenTogether(
        [
          _line(_eur, 30000, [(id: 'card', minor: 0), (id: 'waits', minor: 0)]),
          _line(_tnd, 400000, [(id: 'card', minor: 100000)]),
        ],
        _eur,
        rates: _four,
      );
      expect(food.spent, Money(2500, _eur));
      expect(food.withoutRate, {'waits'});
    });

    test('one that is known to have cost nothing did', () {
      final [food] = seenTogether(
        [
          _line(_eur, 30000, [(id: 'free', minor: 0)]),
          _line(_tnd, 400000, [(id: 'free', minor: 100000)]),
        ],
        _eur,
        rates: _four,
      );
      expect((food.spent, food.isEstimated), (Money(0, _eur), false));
    });

    test('an estimate is said', () {
      bool isEstimated(List<_Paid> dinars, List<_Paid> euros) => seenTogether(
        [_line(_tnd, 400000, dinars), _line(_eur, 30000, euros)],
        _eur,
        rates: _four,
      ).single.isEstimated;
      expect(isEstimated([(id: 'about', minor: 4000)], const []), isTrue);
      expect(isEstimated([(id: 'cash', minor: 4000)], const []), isFalse);
    });

    test('what was left out is said once too', () {
      final [food] = seenTogether(
        [
          _line(
            _eur,
            30000,
            const [],
            occasional: [(id: 'repair', minor: 2700)],
            carry: .carryBoth,
          ),
          _line(
            _tnd,
            400000,
            const [],
            occasional: [
              (id: 'repair', minor: 100000),
              (id: 'gift', minor: 40000),
            ],
          ),
        ],
        _eur,
        rates: _four,
      );
      expect(food.leftOut, Money(2700 + 1000, _eur));
      expect(food.leftOutBefore, Money(2700, _eur));
      expect((food.spent, food.isEstimated), (Money(0, _eur), false));
    });

    test('another category counts it too', () {
      final all = seenTogether(
        [
          _line(_eur, 30000, [(id: 'a', minor: 2700)]),
          _line(_eur, 10000, [(id: 'a', minor: 2700)], categoryId: 'food.out'),
        ],
        _eur,
        rates: const {},
      );
      expect([for (final one in all) one.categoryId], ['food', 'food.out']);
      expect([for (final one in all) one.spent.minor], [2700, 2700]);
    });

    test('a line without a rate is in no figure', () {
      final all = seenTogether(
        [
          _line(_tnd, 400000, [(id: 'b', minor: 100000)]),
          _line(_eur, 30000, [(id: 'a', minor: 5000)]),
          _line(_tnd, 400000, const [], categoryId: 'rent'),
        ],
        _eur,
        rates: const {},
      );
      expect(all.single.limit, Money(30000, _eur));
      expect(all.single.spent, Money(5000, _eur));
    });
  });
}
