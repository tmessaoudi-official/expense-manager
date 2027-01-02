import 'dart:math';

import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');

Money _e(int minor) => Money(minor, _eur);
Money _t(int minor) => Money(minor, _tnd);
Day _d(String day) => Day.parse(day);

int _made = 0;

/// An expense of [minor] in [currency], typed as [price] when that is another
/// currency, with [back] of it repaid.
MonthEntry _paid(
  int minor, {
  Currency? currency,
  Money? price,
  String day = '2026-12-20',
  String? id,
  Map<String, int>? parts,
  int? back,
  bool isKnown = true,
  bool isEstimated = false,
}) {
  final own = currency ?? _eur;
  return MonthEntry(
    id: id ?? 'e${_made++}',
    day: _d(day),
    currency: own,
    parts: [
      for (final MapEntry(key: category, value: part)
          in (parts ?? {'food': minor}).entries)
        (
          amount: Money(-part, own),
          kind: CategoryKind.expense,
          categoryId: category,
          personId: null,
          original: null,
        ),
    ],
    isKnown: isKnown,
    isEstimated: isEstimated,
    original: price == null ? null : -price,
    repaid: back == null
        ? null
        : (
            sum: CameBack.of(Money(minor, own), [
              (value: Converted(Money(back, own), null), isEstimated: false),
            ]),
            last: (id: 'r', day: _d('2026-12-21')),
            withoutRate: const [],
          ),
  );
}

FxRate _bct(String value, [String day = '2026-12-01']) => FxRate(
  base: _eur,
  quote: _tnd,
  value: Decimal.parse(value),
  day: _d(day),
  provider: FxProvider.bct,
);

EventTerms _terms({
  String first = '2026-12-19',
  String last = '2027-01-03',
  Money? planned,
  Currency? currency,
}) => EventTerms(
  first: _d(first),
  last: _d(last),
  currency: currency ?? _eur,
  planned: planned,
);

EventCost _cost(
  List<MonthEntry> entries, {
  EventTerms? terms,
  List<FxRate> rates = const [],
  String today = '2026-12-22',
}) => costOfEvent(terms ?? _terms(), entries, rates: rates, today: _d(today));

void main() {
  test('eng_042_v_1', () {
    final cost = _cost(
      [_paid(32040), _paid(400000, currency: _tnd)],
      terms: _terms(planned: _e(90000)),
      rates: [_bct('3.3353')],
    );
    expect(cost.spent, _e(44033));
    expect(cost.left, _e(45967));
    expect((cost.perDay, cost.daysLeft), (_e(3535), 13));
    expect(cost.paid, [_e(32040), _t(400000)]);
    expect(cost.isAbout, isTrue);
    expect(cost.rates['TND']!.single.opposite, Decimal.parse('3.3353'));
  });

  test('eng_042_v_2', () {
    final typed = [_paid(2015, price: _t(66706))];
    final inEuro = _cost(typed);
    expect((inEuro.spent, inEuro.isAbout), (_e(2015), false));
    final inDinar = _cost(typed, terms: _terms(currency: _tnd));
    expect((inDinar.spent, inDinar.isAbout), (_t(66706), false));
    expect(inDinar.paid, [_t(66706)]);
  });

  test('eng_042_v_3', () {
    expect(_cost([_paid(10000, back: 3000)]).spent, _e(7000));
    expect(_cost([_paid(10000, back: 12000)]).spent, _e(0));
  });

  test('eng_042_v_4', () {
    final cost = _cost([_paid(128460)], terms: _terms(planned: _e(120000)));
    expect((cost.above, cost.left, cost.perDay), (_e(8460), null, null));
  });

  test('eng_042_v_5', () {
    final cost = _cost(
      [_paid(6000, day: '2027-05-15'), _paid(4000, day: '2027-06-05')],
      terms: _terms(
        first: '2027-06-01',
        last: '2027-06-10',
        planned: _e(30000),
      ),
      today: '2027-05-20',
    );
    expect((cost.spent, cost.coming), (_e(6000), _e(4000)));
    expect((cost.left, cost.perDay, cost.daysLeft), (_e(20000), _e(2000), 10));
  });

  test('eng_042_v_6', () {
    final cost = _cost([_paid(10000, currency: _tnd, id: 'dinar'), _paid(500)]);
    expect(cost.spent, _e(500));
    expect(cost.withoutRate, {'dinar'});
    expect(cost.costs, hasLength(1));
  });

  test('eng_042_v_7', () {
    final cost = _cost(
      [
        _paid(
          100000,
          currency: _tnd,
          parts: {'a': 33333, 'b': 33333, 'c': 33334},
        ),
      ],
      rates: [_bct('3.3353')],
    );
    expect(cost.spent, _e(2998));
    expect(Money.sum(cost.byCategory.values, _eur), _e(2998));
    expect(cost.byCategory, hasLength(3));
  });

  test('eng_042_v_8', () {
    final cost = _cost([
      _paid(4000),
      _paid(120, parts: {'fees': 120}),
    ]);
    expect(cost.spent, _e(4120));
  });

  test('eng_042_v_9', () {
    final cost = _cost(
      [],
      terms: _terms(
        first: '2027-06-01',
        last: '2027-06-10',
        planned: _e(30000),
      ),
      today: '2027-06-01',
    );
    expect((cost.spent, cost.perDay), (_e(0), _e(3000)));
    expect(_cost([]).left, isNull);
  });

  test('eng_042_v_10', () {
    final waits = _paid(0, price: _t(66706), id: 'w', isKnown: false);
    final inDinar = _cost([waits], terms: _terms(currency: _tnd));
    expect((inDinar.spent, inDinar.isAbout), (_t(66706), false));
    expect(inDinar.withoutRate, isEmpty);
    final inEuro = _cost([waits]);
    expect(inEuro.spent, _e(0));
    expect(inEuro.withoutRate, {'w'});
    expect(inEuro.paid, [_t(66706)]);
  });

  test('eng_042_v_11', () {
    final cost = _cost([_paid(2015, price: _t(66706), isEstimated: true)]);
    expect((cost.spent, cost.isAbout), (_e(2015), true));
    expect(cost.rates, isEmpty);
  });

  test('the rates of several days are all told', () {
    final cost = _cost(
      [
        _paid(100000, currency: _tnd),
        _paid(100000, currency: _tnd, day: '2026-12-22'),
      ],
      rates: [_bct('3.3353'), _bct('3.4', '2026-12-21')],
    );
    expect(cost.rates['TND'], hasLength(2));
    expect(cost.spent, _e(2998 + 2941));
  });

  test('on its last day one is left, and none after it', () {
    final planned = _terms(planned: _e(10000));
    final last = _cost([], terms: planned, today: '2027-01-03');
    expect((last.daysLeft, last.perDay), (1, _e(10000)));
    final after = _cost([], terms: planned, today: '2027-01-04');
    expect((after.daysLeft, after.perDay, after.left), (0, null, _e(10000)));
  });

  test('an event has to end after it begins, and plan more than nothing', () {
    expect(() => _terms(first: '2027-01-04'), throwsArgumentError);
    expect(() => _terms(planned: _e(0)), throwsArgumentError);
    expect(() => _terms(planned: _t(5)), throwsArgumentError);
  });

  test('the categories and the expenses add up, whatever they are', () {
    final random = Random(42);
    for (var round = 0; round < 200; round++) {
      final entries = [
        for (var i = 0; i < 12; i++)
          _paid(
            0,
            currency: random.nextBool() ? _eur : _tnd,
            day: '2026-12-${19 + random.nextInt(6)}',
            parts: {
              for (final category in [
                'a',
                'b',
                'c',
              ].take(1 + random.nextInt(3)))
                category: 1 + random.nextInt(90000),
            },
          ),
      ];
      final cost = _cost(
        entries,
        terms: _terms(planned: _e(100000)),
        rates: [_bct('3.3353'), _bct('3.35', '2026-12-21')],
      );
      expect(Money.sum(cost.byCategory.values, _eur), cost.spent);
      expect(Money.sum(cost.costs.values, _eur), cost.spent + cost.coming);
      final rest = _e(100000) - cost.spent - cost.coming;
      expect(cost.left ?? -cost.above!, rest);
    }
  });

  group('a stay', () {
    final atHome = [
      for (var i = 0; i < 30; i++)
        (day: _d('2026-12-18').addDays(-i), currency: 'EUR', isAside: false),
    ];
    List<PaidIn> inDinar(List<String> days) => [
      for (final day in days) (day: _d(day), currency: 'TND', isAside: false),
    ];
    Stay? told(
      List<PaidIn> paid, {
      String today = '2026-12-24',
      List<({Day first, Day last})> events = const [],
    }) => stayToTell(paid, events: events, today: _d(today));
    final three = [
      '2026-12-19',
      '2026-12-20',
      '2026-12-20',
      '2026-12-20',
      '2026-12-23',
    ];

    test('of three days in another currency is told', () {
      final stay = told([...atHome, ...inDinar(three)])!;
      expect((stay.currency, stay.usual, stay.expenses), ('TND', 'EUR', 5));
      expect((stay.first, stay.last), (_d(three.first), _d(three.last)));
      expect(stay.goesOn, isTrue);
    });

    test('of two days is none, nor is one that an event holds', () {
      expect(told([...atHome, ...inDinar(three.sublist(1))]), isNull);
      expect(
        told([
          ...atHome,
          ...inDinar([...three.sublist(1), ...three.sublist(1)]),
        ]),
        isNull,
      );
      expect(
        told([
          ...atHome,
          ...inDinar(three.sublist(0, 2)),
          ...inDinar(three.sublist(3)),
        ]),
        isNull,
        reason: 'four expenses',
      );
      expect(
        told(
          [...atHome, ...inDinar(three)],
          events: [(first: _d('2026-12-23'), last: _d('2026-12-30'))],
        ),
        isNull,
      );
    });

    test('is over after some days, and old after a month', () {
      final paid = [...atHome, ...inDinar(three)];
      expect(told(paid, today: '2026-12-27')!.goesOn, isTrue);
      expect(told(paid, today: '2026-12-28')!.goesOn, isFalse);
      expect(told(paid, today: '2027-01-22'), isNotNull);
      expect(told(paid, today: '2027-01-23'), isNull);
    });

    test('is cut by a week without one', () {
      expect(
        told([
          ...atHome,
          ...inDinar([
            '2026-12-10',
            '2026-12-16',
            '2026-12-22',
            '2026-12-22',
            '2026-12-22',
          ]),
        ]),
        isNull,
      );
      expect(
        told([
          ...atHome,
          ...inDinar([
            '2026-12-12',
            '2026-12-17',
            '2026-12-22',
            '2026-12-22',
            '2026-12-22',
          ]),
        ]),
        isNotNull,
      );
    });

    test('is not made of bills, which still tell the usual currency', () {
      List<PaidIn> aside(List<PaidIn> all) => [
        for (final one in all)
          (day: one.day, currency: one.currency, isAside: true),
      ];
      expect(told([...atHome, ...aside(inDinar(three))]), isNull);
      expect(told([...aside(atHome), ...inDinar(three)]), isNotNull);
    });

    test('says nothing while the usual currency is not known', () {
      expect(told([...atHome.take(19), ...inDinar(three)]), isNull);
      // As many in each, then one more.
      for (final more in [0, 1]) {
        final september = _d('2026-09-01');
        expect(
          told([
            for (var i = 0; i < 20 + more; i++)
              (day: september.addDays(i), currency: 'EUR', isAside: false),
            for (var i = 0; i < 20; i++)
              (day: september.addDays(i), currency: 'TND', isAside: false),
            ...inDinar(three),
          ])?.usual,
          more == 0 ? null : 'EUR',
        );
      }
    });
  });
}
