import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// What a bill cost through time (`ENG-045`).
final Currency _eurCode = Currency.of('EUR');
final Currency _usd = Currency.of('USD');
final _today = Day(2026, 12, 20);

Money _eur(int minor) => Money(minor, _eurCode);

Terms _terms(
  Day from, {
  Money? price,
  Recurrence? recurrence,
  bool isVariable = false,
  bool isChargeUnknown = false,
  (Day, int)? trial,
}) => Terms(
  from: from,
  anchor: from,
  recurrence: recurrence ?? Monthly(day: from.day),
  price: price ?? _eur(1000),
  accountId: 'bank',
  payeeId: 'payee',
  isAmountVariable: isVariable,
  isChargeUnknown: isChargeUnknown,
  trialEndsOn: trial?.$1,
  trialPrice: trial == null ? null : _eur(trial.$2),
);

Settlement _pay(
  Day day,
  int minor, {
  String? payee = 'payee',
  Money? charged,
  bool isEstimated = false,
  String account = 'bank',
  String? id,
}) => Settlement(
  id: id ?? '$day $minor $payee',
  day: day,
  amount: _eur(minor),
  accountId: account,
  payeeId: payee,
  charged: charged,
  isEstimated: isEstimated,
);

/// The dates of the series from the 5th of [first] on, one a month, each paid
/// with one of the [amounts], and what the page says of them.
BillPrices _of(
  List<int> amounts, {
  Month first = const Month(2025, 1),
  List<Terms>? terms,
  List<Settlement> Function(Day day, int minor)? as,
  List<Settlement> earlier = const [],
}) {
  final start = Day(first.year, first.month, 5);
  final paid = [
    for (final (at, minor) in amounts.indexed)
      if (first.plus(at) case Month(:final year, :final month))
        ...as?.call(Day(year, month, 5), minor) ??
            [_pay(Day(year, month, 5), minor)],
  ];
  return _prices(terms ?? [_terms(start)], [
    // By hand: a price that doubles is not taken by itself.
    for (final one in paid) (one.day, one),
  ], earlier: earlier);
}

BillPrices _prices(
  List<Terms> terms,
  List<(Day, Settlement)> paid, {
  List<Settlement> earlier = const [],
  Day? today,
}) => billPrices(
  follow(
    [
      Series(
        id: 'series',
        terms: terms,
        said: {for (final (day, one) in paid) day: PaidBy(one.id)},
      ),
    ],
    [for (final (_, one) in paid) one],
    today: today ?? _today,
  )['series']!,
  earlier: earlier,
);

/// "2026-01-05 73,36", with the change, and "?" when it was found.
List<String> _said(BillPrices of) => [
  for (final one in of.steps)
    [
      '${one.since} ${one.price.minor}',
      if (one.change case (:final amount, :final bp?)) '${amount.minor} $bp',
      if (one.isFound) '?',
    ].join(' '),
];

void main() {
  test('eng_045_v_1', () {
    final of = _of([7336, 7336, 8420, 8420, 8420, 11683]);
    expect(_said(of), [
      '2025-06-05 11683 3263 3875',
      '2025-03-05 8420 1084 1478',
      '2025-01-05 7336',
    ]);
    expect(of.once, isEmpty);
    expect(of.range, isNull);
    expect(of.isWorthTelling, isTrue);
  });

  test('eng_045_v_2', () {
    final of = _of([999, 999, 1499, 999]);
    expect(_said(of), ['2025-01-05 999']);
    expect(
      [
        for (final one in of.once)
          '${one.day} ${one.price.minor} ${one.isFound}',
      ],
      ['2025-03-05 1499 false'],
    );
    expect(of.isWorthTelling, isTrue);
  });

  test('a price that came last is a price, until the former one returns', () {
    expect(_said(_of([999, 999, 1499])), [
      '2025-03-05 1499 500 5005',
      '2025-01-05 999',
    ]);
    // Twice is not once.
    expect(_said(_of([999, 1499, 1499, 999])), hasLength(3));
  });

  test('eng_045_v_3', () {
    final of = _of(
      [900, 950, 870],
      terms: [_terms(Day(2025, 1, 5), price: Money(999, _usd))],
      as: (day, minor) => [_pay(day, minor, charged: Money(999, _usd))],
    );
    expect(_said(of), ['2025-01-05 999']);
    expect(of.isWorthTelling, isFalse);
  });

  test('eng_045_v_4', () {
    final start = Day(2025, 1, 5);
    final of = _prices(
      [_terms(start, price: _eur(1199), trial: (Day(2025, 2, 28), 100))],
      [
        (start, _pay(start, 100)),
        (Day(2025, 2, 5), _pay(Day(2025, 2, 5), 100)),
        (Day(2025, 3, 5), _pay(Day(2025, 3, 5), 1199)),
      ],
    );
    expect(_said(of), ['2025-03-05 1199']);
    expect(of.isWorthTelling, isFalse);
  });

  final january = _pay(Day(2025, 1, 5), 7336, payee: null);
  final february = _pay(Day(2025, 2, 5), 7336, payee: null);

  test('eng_045_v_5', () {
    final of = _of(
      [8420, 8420],
      first: const Month(2025, 3),
      earlier: [january, february],
    );
    expect(_said(of), ['2025-03-05 8420 1084 1478', '2025-01-05 7336 ?']);
    expect(of.found, 2);
  });

  test('eng_045_v_6', () {
    final of = _of(
      [8420, 8420],
      first: const Month(2025, 3),
      earlier: [january, february, _pay(Day(2025, 2, 27), 2000, payee: null)],
    );
    expect(_said(of), ['2025-03-05 8420']);
    expect(of.found, 0);
    expect(of.isWorthTelling, isFalse);
  });

  test('the same name tells it among others, and another name is no match', () {
    BillPrices with2(List<Settlement> earlier) =>
        _of([8420], first: const Month(2025, 3), earlier: earlier);
    final named = _pay(Day(2025, 2, 7), 7336);
    final other = _pay(Day(2025, 2, 5), 7336, payee: 'other');
    expect(with2([named, other]).found, 1);
    expect(with2([other]).found, 0);
    // Two of the same name: nobody knows which.
    expect(with2([named, _pay(Day(2025, 2, 20), 500)]).found, 0);
  });

  test('what is too far in days, in amount or in money is not it', () {
    int found(Settlement one) =>
        _of([8420], first: const Month(2025, 3), earlier: [one]).found;
    Settlement on(int day, [int minor = 8420]) =>
        _pay(Day(2025, 2, day), minor, payee: null);
    expect(found(on(5)), 1);
    expect(found(_pay(Day(2025, 1, 31), 8420, payee: null)), 1);
    expect(found(_pay(Day(2025, 1, 30), 8420, payee: null)), 0);
    expect(found(on(15)), 1);
    expect(found(on(16)), 0);
    expect(found(on(5, 4210)), 1);
    expect(found(on(5, 4209)), 0);
    expect(found(on(5, 16840)), 1);
    expect(found(on(5, 16841)), 0);
    expect(
      found(_pay(Day(2025, 2, 5), 8420, payee: null, isEstimated: true)),
      0,
    );
    expect(found(_pay(Day(2025, 2, 5), 8420, account: 'other')), 0);
  });

  test('a period without one ends the search', () {
    final of = _of(
      [8420],
      first: const Month(2025, 4),
      earlier: [january, february],
    );
    expect(of.found, 0);
  });

  test(
    'before anything was paid, the search goes back from its first date',
    () {
      final of = _prices(
        [_terms(Day(2026, 12, 28), price: _eur(8420))],
        const [],
        earlier: [
          _pay(Day(2026, 10, 28), 7336, payee: null),
          _pay(Day(2026, 11, 28), 7336, payee: null),
        ],
      );
      expect(_said(of), ['2026-10-28 7336 ?']);
      expect(of.found, 2);
    },
  );

  test('eng_045_v_7', () {
    final start = Day(2025, 1, 5);
    final of = _of(
      [4000, 5500, 7000],
      terms: [_terms(start, isVariable: true)],
    );
    expect(of.steps, isEmpty);
    final range = of.range!;
    expect(
      [range.least, range.most, range.average],
      [_eur(4000), _eur(7000), _eur(5500)],
    );
    expect(range.count, 3);
    expect(of.isWorthTelling, isTrue);
    final two = _of([4000, 5500], terms: [_terms(start, isVariable: true)]);
    expect(two.range, isNull);
    expect(two.isWorthTelling, isFalse);
  });

  test('the range is that of the last twelve', () {
    final of = _of(
      [90000, 100, for (var at = 0; at < 11; at++) 4000],
      terms: [_terms(Day(2025, 1, 5), isVariable: true)],
    );
    expect(of.range!.least, _eur(100));
    expect(of.range!.most, _eur(4000));
    expect(of.range!.count, 12);
  });

  test('of a price known in another currency only, the range is told', () {
    final of = _of(
      [910, 930, 920],
      terms: [_terms(Day(2025, 1, 5), isChargeUnknown: true)],
    );
    expect(of.steps, isEmpty);
    expect(of.range!.average, _eur(920));
  });

  test('eng_045_v_8', () {
    final amounts = [
      for (var at = 0; at < 24; at++)
        if (at < 12) 1000 else 1200,
    ];
    final years = _of(amounts).years!;
    expect([years.last, years.before], [_eur(14400), _eur(12000)]);
    expect(years.count, 12);
    expect(years.until, const Month(2026, 12));
    expect(_of(amounts.sublist(1)).years, isNull);
  });

  test('eng_045_v_9', () {
    final start = Day(2026, 3, 2);
    final of = _prices(
      [
        _terms(start, recurrence: Weekly(weekdays: const [1])),
      ],
      [(start, _pay(start, 1000))],
      earlier: [
        for (final day in [2, 9, 16, 23])
          _pay(Day(2026, 2, day), 1000, payee: null),
      ],
    );
    expect(_said(of), ['2026-03-02 1000']);
    expect(of.found, 0);
  });

  test('eng_045_v_10', () {
    final first = Day(2026, 1, 2);
    final next = Day(2027, 1, 2);
    final of = _prices(
      [_terms(first, recurrence: const Yearly(month: 1, day: 2))],
      [
        (first, _pay(Day(2026, 1, 5), 1000)),
        (next, _pay(Day(2026, 12, 28), 1100)),
      ],
      today: Day(2027, 1, 10),
    );
    expect([of.years!.last, of.years!.before], [_eur(1100), _eur(1000)]);
    expect(of.years!.count, 1);
  });

  test('another currency begins another list', () {
    final start = Day(2025, 1, 5);
    final change = Day(2025, 3, 1);
    final of = _prices(
      [
        _terms(start),
        Terms(
          from: change,
          anchor: Day(2025, 3, 5),
          recurrence: const Monthly(day: 5),
          price: Money(1100, _usd),
          accountId: 'bank',
          payeeId: 'payee',
        ),
      ],
      [
        (start, _pay(start, 1000)),
        (
          Day(2025, 3, 5),
          _pay(Day(2025, 3, 5), 990, charged: Money(1100, _usd)),
        ),
      ],
    );
    expect(_said(of), ['2025-03-05 1100', '2025-01-05 1000']);
    expect(of.steps.first.price.currency, _usd);
    expect(of.steps.first.change, isNull);
    expect(of.years, isNull);
  });

  test('a single one that was found is said to be', () {
    final of = _of(
      [1000],
      first: const Month(2025, 4),
      earlier: [
        for (final (month, minor) in [(1, 1000), (2, 1200), (3, 1000)])
          _pay(Day(2025, month, 5), minor),
      ],
    );
    expect(
      [for (final one in of.once) (one.day, one.isFound)],
      [(Day(2025, 2, 5), true)],
    );
  });

  test('two years are not compared while one payment is not known', () {
    BillPrices of({required Set<int> unknown, required int count}) {
      var at = 0;
      return _of(
        List.filled(count, 1000),
        as: (day, minor) => [
          _pay(
            day,
            minor,
            isEstimated: unknown.contains(at++),
            charged: unknown.contains(at - 1) ? Money(1100, _usd) : null,
          ),
        ],
      );
    }

    expect(of(unknown: {}, count: 24).years?.count, 12);
    expect(of(unknown: {3, 20}, count: 24).years, isNull);
    // The last one too: it ends the twelve months.
    expect(of(unknown: {11, 23}, count: 24).years, isNull);
  });

  test('what is estimated in the currency of the price is no price', () {
    final of = _of(
      [1000, 1040, 1000],
      as: (day, minor) => [
        _pay(
          day,
          minor,
          isEstimated: minor == 1040,
          charged: Money(1100, _usd),
        ),
      ],
    );
    expect(_said(of), ['2025-01-05 1000']);
    expect(of.once, isEmpty);
  });
}
