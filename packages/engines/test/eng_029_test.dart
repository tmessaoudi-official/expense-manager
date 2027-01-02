import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');

const Month _march = Month(2027, 3);
const Month _april = Month(2027, 4);

Money _e(int minor) => Money(minor, _eur);

int _made = 0;

/// Money that came, or went when it is below zero.
MonthEntry _entry(
  int minor, {
  String? id,
  Day? day,
  CategoryKind? kind,
  List<(int, CategoryKind?)>? parts,
  bool isKnown = true,
  bool isEstimated = false,
  bool isOccasional = false,
  Repayments? repaid,
  List<Day> backOn = const [],
}) => MonthEntry(
  id: id ?? 'e${_made++}',
  day: day ?? Day(2027, 3, 10),
  currency: _eur,
  parts: [
    for (final (minor, kind) in parts ?? [(minor, kind)])
      (
        amount: _e(minor),
        kind: kind,
        categoryId: null,
        personId: null,
        original: null,
      ),
  ],
  isKnown: isKnown,
  isEstimated: isEstimated,
  isOccasional: isOccasional,
  repaid: repaid,
  backOn: backOn,
);

/// What came back for a purchase of [cost], the last of it on a [day].
Repayments _repaid(
  int cost,
  List<int> back, {
  Day? day,
  bool isEstimated = false,
  List<String> withoutRate = const [],
}) => (
  sum: CameBack.of(_e(cost), [
    for (final minor in back)
      (value: Converted(_e(minor), null), isEstimated: isEstimated),
  ]),
  last: back.isEmpty ? null : (id: 'back', day: day ?? Day(2027, 4, 2)),
  withoutRate: withoutRate,
);

/// The result of March, or of another month, in euros.
MonthResult? _of(
  List<MonthEntry> entries, {
  List<MonthMove> moves = const [],
  Month? month,
  Day? until,
  Currency? currency,
}) => monthResults(
  entries,
  moves,
  from: Day(2027, 1, 1),
  until: until ?? Day(2027, 12, 31),
)[(month ?? _march, (currency ?? _eur).code)];

Set<String> _ids(
  MonthResult? result,
  MonthSide side, {
  Currency? other,
  bool isWithoutOccasional = false,
}) => result!.behind(
  MonthFigure(
    month: result.month,
    until: result.month.last,
    currency: result.currency,
    side: side,
    other: other,
    isWithoutOccasional: isWithoutOccasional,
  ),
);

(int, int, int) _figures(MonthResult? result) => (
  result!.all.moneyIn.minor,
  result.all.moneyOut.minor,
  result.all.difference.minor,
);

MonthVerdict? _verdict(int came, int went) => _of([
  if (came != 0) _entry(came, kind: CategoryKind.income),
  _entry(-went, kind: CategoryKind.expense),
])!.all.verdict;

void main() {
  test('eng_029_v_1', () {
    final result = _of([
      _entry(200000, kind: CategoryKind.income),
      _entry(-170000, kind: CategoryKind.expense),
    ]);
    expect(_figures(result), (200000, 170000, 30000));
    expect(result!.all.verdict, MonthVerdict.saved);
  });

  test('eng_029_v_2', () {
    expect(_verdict(200000, 196000), MonthVerdict.aboutEven);
    expect(_verdict(200000, 195999), MonthVerdict.saved);
    expect(_verdict(200000, 204000), MonthVerdict.aboutEven);
    expect(_verdict(200000, 204001), MonthVerdict.moreOut);
  });

  test('eng_029_v_3', () {
    // What moved to savings is no entry for the engine: one currency.
    final result = _of([
      _entry(200000, kind: CategoryKind.income),
      _entry(-10000, kind: CategoryKind.expense),
    ]);
    expect(_figures(result), (200000, 10000, 190000));
  });

  test('eng_029_v_4', () {
    final entries = [_entry(-300, kind: CategoryKind.expense)];
    final moves = [
      MonthMove(
        id: 'out',
        day: Day(2027, 3, 5),
        money: _e(-30000),
        other: _tnd,
      ),
      MonthMove(
        id: 'in',
        day: Day(2027, 3, 5),
        money: Money(1005000, _tnd),
        other: _eur,
      ),
    ];
    final euros = _of(entries, moves: moves);
    expect(_figures(euros), (0, 300, -300));
    expect(euros!.cameFrom, isEmpty);
    final went = euros.wentTo.single;
    expect((went.other.code, went.money), ('TND', _e(30000)));
    expect(went.ids, {'out'});
    expect(_ids(euros, MonthSide.wentTo, other: _tnd), {'out'});
    expect(_ids(euros, MonthSide.wentTo, other: _eur), isEmpty);

    final dinars = _of(entries, moves: moves, currency: _tnd);
    expect(_figures(dinars), (0, 0, 0));
    expect(dinars!.wentTo, isEmpty);
    final came = dinars.cameFrom.single;
    expect((came.other.code, came.money), ('EUR', Money(1005000, _tnd)));
    expect(came.ids, {'in'});
    expect(_ids(dinars, MonthSide.cameFrom, other: _eur), {'in'});
    expect(_ids(dinars, MonthSide.wentTo, other: _eur), isEmpty);
  });

  test('eng_029_v_6', () {
    final result = monthResults(
      [_entry(-10000, kind: CategoryKind.expense)],
      const [],
      from: Day(2027, 3, 1),
      until: Day(2027, 3, 31),
      corrections: [
        (id: 'a', day: Day(2027, 3, 4), money: _e(-750)),
        (id: 'b', day: Day(2027, 3, 31), money: _e(200)),
        (id: 'c', day: Day(2027, 4, 1), money: _e(900)),
      ],
    )[(const Month(2027, 3), 'EUR')]!;
    expect(_figures(result), (0, 10000, -10000));
    expect(result.unexplained, _e(-550));
    expect(result.hasUnexplained, isTrue);
  });

  test('eng_029_v_5', () {
    MonthEntry lent(List<int> back) => _entry(
      -5000,
      id: 'lunch',
      kind: CategoryKind.expense,
      repaid: _repaid(5000, back),
    );
    expect(
      _figures(
        _of([
          lent([5000]),
        ]),
      ),
      (0, 0, 0),
    );
    expect(
      _of([
        lent([5000]),
      ], month: _april),
      isNull,
    );

    expect(
      _figures(
        _of([
          lent([6000]),
        ]),
      ),
      (0, 0, 0),
    );
    final april = _of([
      lent([6000]),
    ], month: _april);
    expect(_figures(april), (1000, 0, 1000));
    expect(_ids(april, MonthSide.moneyIn), {'back'});
  });

  test('a part without a category is on the side the money went', () {
    expect(_figures(_of([_entry(700), _entry(-200)])), (700, 200, 500));
  });

  test('a refund lowers what was spent, below zero too', () {
    final result = _of([
      _entry(-2000, kind: CategoryKind.expense),
      _entry(5000, kind: CategoryKind.expense),
    ]);
    expect(_figures(result), (0, -3000, 3000));
    expect(result!.all.verdict, isNull);
  });

  test('money taken back from an income lowers what came in', () {
    final result = _of([
      _entry(100000, kind: CategoryKind.income),
      _entry(-4000, kind: CategoryKind.income),
    ]);
    expect(_figures(result), (96000, 0, 96000));
  });

  test('each part of a divided entry goes to its own side', () {
    final result = _of([
      _entry(
        0,
        id: 'mixed',
        parts: [
          (10000, CategoryKind.income),
          (2500, CategoryKind.expense),
          (400, null),
          (99, CategoryKind.transfer),
        ],
      ),
    ]);
    expect(_figures(result), (10400, -2500, 12900));
    expect(_ids(result, MonthSide.moneyIn), {'mixed'});
    expect(_ids(result, MonthSide.moneyOut), {'mixed'});
  });

  test('what came back lowers each part by its share', () {
    final result = _of([
      _entry(
        0,
        parts: [(-3000, CategoryKind.expense), (-2000, CategoryKind.income)],
        repaid: _repaid(5000, [2500]),
      ),
    ]);
    expect(_figures(result), (-1000, 1500, -2500));
    expect(result!.paidBack, _e(1500));
  });

  test('a month with money in only, out only, and neither', () {
    expect(_verdict(5000, 0), MonthVerdict.saved);
    expect(_verdict(0, 5000), MonthVerdict.nothingCameIn);
    expect(_verdict(0, 0), isNull);
    // More was taken back than came.
    expect(_verdict(-5000, 0), MonthVerdict.moreOut);
    expect(_verdict(-5000, -9000), MonthVerdict.saved);
    expect(_verdict(-5000, -5000), MonthVerdict.aboutEven);
  });

  test('the largest amounts do not run over', () {
    expect(
      _verdict(
        largestAmount * 9000,
        largestAmount * 8820,
      ), // not money: a count
      MonthVerdict.aboutEven,
    );
    expect(
      _verdict(
        largestAmount * 9000,
        largestAmount * 8819,
      ), // not money: a count
      MonthVerdict.saved,
    );
  });

  test('occasional expenses are counted, and said', () {
    final result = _of([
      _entry(200000, kind: CategoryKind.income),
      _entry(-50000, id: 'food', kind: CategoryKind.expense),
      _entry(
        -160000,
        id: 'wedding',
        kind: CategoryKind.expense,
        isOccasional: true,
      ),
    ]);
    expect(_figures(result), (200000, 210000, -10000));
    expect(result!.all.verdict, MonthVerdict.moreOut);
    expect(result.occasional, _e(160000));
    expect(_ids(result, MonthSide.occasional), {'wedding'});

    final usual = result.withoutOccasional;
    expect(usual.moneyIn, _e(200000));
    expect(usual.moneyOut, _e(50000));
    expect(usual.difference, _e(150000));
    expect(usual.verdict, MonthVerdict.saved);
    // Each view opens what it counts.
    expect(_ids(result, MonthSide.moneyOut), {'food', 'wedding'});
    expect(_ids(result, MonthSide.moneyOut, isWithoutOccasional: true), {
      'food',
    });
    expect(_ids(result, MonthSide.occasional, isWithoutOccasional: true), {
      'wedding',
    });
  });

  test('what came back for an occasional expense is not occasional', () {
    final result = _of([
      _entry(-10000, isOccasional: true, repaid: _repaid(10000, [4000])),
    ]);
    expect(result!.occasional, _e(6000));
    expect(result.withoutOccasional.moneyOut, _e(0));
    // Nor was it taken off a figure that leaves the expense out.
    expect(result.paidBack, _e(4000));
    expect(result.occasionalPaidBack, _e(4000));
    expect(result.paidBackIn(isWithoutOccasional: false), _e(4000));
    expect(result.paidBackIn(isWithoutOccasional: true), _e(0));
  });

  test('one that came back whole is left out all the same', () {
    final result = _of([
      _entry(-500),
      _entry(-10000, isOccasional: true, repaid: _repaid(10000, [10000])),
    ]);
    expect(result!.occasional, _e(0));
    expect(result.hasOccasional, isTrue);
    expect(_of([_entry(-500)])!.hasOccasional, isFalse);
  });

  test('an estimate that is left out is not said', () {
    final result = _of([
      _entry(-700, isEstimated: true),
      _entry(-900, isEstimated: true, isOccasional: true),
      // Its other part is still counted.
      _entry(
        0,
        parts: [(-500, null), (200, CategoryKind.income)],
        isEstimated: true,
        isOccasional: true,
      ),
    ]);
    expect(result!.estimatedIn(isWithoutOccasional: false), 3);
    expect(result.estimatedIn(isWithoutOccasional: true), 2);
  });

  test('an amount nobody knows counts for nothing, and is said', () {
    final result = _of([
      _entry(-500),
      _entry(0, id: 'taxi', isKnown: false, isOccasional: true),
      _entry(-3000, repaid: _repaid(3000, [], withoutRate: ['dinars'])),
    ]);
    expect(_figures(result), (0, 3500, -3500));
    expect(_ids(result, MonthSide.unknown), {'taxi', 'dinars'});
    expect(_ids(result, MonthSide.occasional), isEmpty);
    expect(result!.estimated, 0);
  });

  test('nobody says that nothing came in while an amount waits', () {
    MonthResult? spent({required bool isKnown}) =>
        _of([_entry(-6420), _entry(0, isKnown: isKnown, isOccasional: true)]);
    expect(spent(isKnown: true)!.all.verdict, MonthVerdict.nothingCameIn);
    expect(spent(isKnown: false)!.all.verdict, isNull);
    expect(spent(isKnown: false)!.withoutOccasional.verdict, isNull);
  });

  test('what has no rate is missing in each month where money came back', () {
    final days = [Day(2027, 4, 3), Day(2027, 5, 3)];
    MonthResult? april(MonthEntry purchase, {bool isAlone = false}) => _of([
      purchase,
      if (!isAlone) _entry(-3000, day: Day(2027, 4, 9)),
    ], month: _april);

    // All of it is known.
    final whole = _entry(-5000, repaid: _repaid(5000, [2000]), backOn: days);
    expect(april(whole)!.all.verdict, MonthVerdict.nothingCameIn);
    expect(april(whole, isAlone: true), isNull);

    for (final (purchase, missing) in [
      (
        _entry(
          -5000,
          repaid: _repaid(5000, [2000], withoutRate: ['dinars']),
          backOn: days,
        ),
        'dinars',
      ),
      (_entry(0, id: 'hotel', isKnown: false, backOn: days), 'hotel'),
    ]) {
      final result = april(purchase)!;
      expect(result.all.verdict, isNull);
      expect(result.withoutOccasional.verdict, isNull);
      expect(_figures(result), (0, 3000, -3000));
      expect(_ids(result, MonthSide.unknown), {missing});
      // A month with nothing else says it too.
      final alone = april(purchase, isAlone: true);
      expect(_figures(alone), (0, 0, 0));
      expect(_ids(alone, MonthSide.unknown), {missing});
      expect(_ids(_of([purchase]), MonthSide.unknown), {missing});
    }
  });

  test('a purchase and its repayment without a rate are two', () {
    final entries = [
      _entry(
        0,
        id: 'hotel',
        isKnown: false,
        repaid: (sum: null, last: null, withoutRate: ['back']),
        backOn: [Day(2027, 4, 3)],
      ),
    ];
    for (final month in [_march, _april]) {
      final result = _of(entries, month: month);
      expect(_ids(result, MonthSide.unknown), {'hotel', 'back'});
      expect(result!.unknown, 2);
    }
  });

  test('a figure up to another day is the same one otherwise', () {
    final figure = MonthFigure(
      month: _march,
      until: Day(2027, 3, 9),
      currency: _eur,
      side: MonthSide.wentTo,
      other: _tnd,
      isWithoutOccasional: true,
    );
    expect(figure.upTo(Day(2027, 3, 9)), figure);
    expect(figure.upTo(Day(2027, 3, 10)), isNot(figure));
    expect(figure.upTo(Day(2027, 3, 10)).until, Day(2027, 3, 10));
  });

  test('what rests on an estimate is said', () {
    final result = _of([
      _entry(-500),
      _entry(-700, isEstimated: true),
      _entry(-3000, repaid: _repaid(3000, [1000], isEstimated: true)),
    ]);
    expect(result!.estimated, 2);
    final april = _of([
      _entry(-3000, repaid: _repaid(3000, [4000], isEstimated: true)),
    ], month: _april);
    expect(april!.estimated, 1);
  });

  test('what is dated later than the last day does not count yet', () {
    final entries = [
      _entry(-100, day: Day(2027, 3, 10)),
      _entry(-20, day: Day(2027, 3, 11)),
      _entry(-3000, day: Day(2027, 3, 1), repaid: _repaid(3000, [4000])),
    ];
    final until = Day(2027, 3, 10);
    expect(_figures(_of(entries, until: until)), (0, 100, -100));
    expect(_of(entries, until: until, month: _april), isNull);
    final later = MonthMove(
      id: 'out',
      day: Day(2027, 3, 11),
      money: _e(-1),
      other: _tnd,
    );
    expect(_of(const [], moves: [later], until: until), isNull);
  });

  test('a purchase before the first day gives only what came back beyond', () {
    final old = _entry(
      -5000,
      day: Day(2026, 12, 31),
      repaid: _repaid(5000, [6000], day: Day(2027, 1, 1)),
    );
    expect(_of([old], month: const Month(2026, 12)), isNull);
    expect(_figures(_of([old], month: const Month(2027, 1))), (1000, 0, 1000));
  });

  test('two currencies are never added up', () {
    final results = monthResults(
      [
        _entry(-100),
        MonthEntry(
          id: 'souk',
          day: Day(2027, 3, 3),
          currency: _tnd,
          parts: [
            (
              amount: Money(-7000, _tnd),
              kind: null,
              categoryId: null,
              personId: null,
              original: null,
            ),
          ],
        ),
      ],
      const [],
      from: _march.first,
      until: _march.last,
    );
    expect(results.keys, {(_march, 'EUR'), (_march, 'TND')});
    expect(results[(_march, 'TND')]!.all.moneyOut, Money(7000, _tnd));
  });

  test('a figure is told apart from every other one', () {
    MonthFigure figure({
      Month? month,
      Day? until,
      Currency? currency,
      MonthSide side = MonthSide.wentTo,
      Currency? other,
      bool isWithoutOccasional = false,
    }) => MonthFigure(
      month: month ?? _march,
      until: until ?? Day(2027, 3, 31),
      currency: currency ?? _eur,
      side: side,
      other: other ?? _tnd,
      isWithoutOccasional: isWithoutOccasional,
    );
    expect(figure(), figure());
    expect(EntryFilter(figure: figure()), EntryFilter(figure: figure()));
    expect(EntryFilter(figure: figure()).isEmpty, isFalse);
    for (final one in [
      figure(month: _april),
      figure(until: Day(2027, 3, 30)),
      figure(currency: _tnd),
      figure(side: MonthSide.cameFrom),
      figure(other: _eur),
      figure(isWithoutOccasional: true),
    ]) {
      expect(one, isNot(figure()));
      expect(EntryFilter(figure: one), isNot(EntryFilter(figure: figure())));
    }
    final kept = EntryFilter(figure: figure()).copyWith(text: 'a');
    expect(kept.figure, figure());
  });

  test('a part that is worth nothing goes the way of its entry', () {
    // A few coins of another currency are less than a cent.
    for (final (minor, side) in [
      (-665, MonthSide.moneyOut),
      (665, MonthSide.moneyIn),
    ]) {
      final result = _of([
        _entry(minor, id: 'one', parts: [(minor, null), (0, null)]),
        _entry(-100, id: 'out', kind: CategoryKind.expense),
        _entry(100, id: 'in', kind: CategoryKind.income),
      ]);
      expect(_ids(result, side), contains('one'));
      for (final other in [MonthSide.moneyOut, MonthSide.moneyIn]) {
        if (other != side) expect(_ids(result, other), isNot(contains('one')));
      }
    }
  });

  test('a bar is a share of the longest, and never lost', () {
    expect(barOf(_e(50), _e(100), steps: 200), 100);
    expect(barOf(_e(100), _e(100), steps: 200), 200);
    expect(barOf(_e(1), _e(99999), steps: 200), 1);
    expect(barOf(_e(0), _e(100), steps: 200), 0);
    expect(barOf(_e(-50), _e(100), steps: 200), 0);
    expect(barOf(_e(0), _e(0), steps: 200), 0);
  });
}
