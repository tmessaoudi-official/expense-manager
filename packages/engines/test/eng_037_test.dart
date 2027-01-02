import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');
Money _e(int minor) => Money(minor, _eur);

/// A Tuesday.
final Day _today = Day(2026, 12, 22);
Day _on(int day) => Day(2026, 12, day);

MonthEntry _entry(
  int minor, {
  required int day,
  String? id,
  Currency? currency,
  bool isKnown = true,
  Repayments? repaid,
  List<Day> backOn = const [],
}) => MonthEntry(
  id: id ?? 'e$day',
  day: _on(day),
  currency: currency ?? _eur,
  parts: [
    (
      amount: Money(minor, currency ?? _eur),
      kind: null,
      categoryId: null,
      personId: null,
      original: null,
    ),
  ],
  isKnown: isKnown,
  repaid: repaid,
  backOn: backOn,
);

Repayments _repaid(int cost, int back, {required int day}) => (
  sum: CameBack.of(_e(cost), [
    (value: Converted(_e(back), null), isEstimated: false),
  ]),
  last: (id: 'back', day: _on(day)),
  withoutRate: const [],
);

/// One date of a series that is open.
({String id, List<DueDate> dates, bool isSure}) _planned(
  int minor, {
  required int day,
  String id = 'series',
  String account = 'bank',
  String? to,
  Currency? currency,
  bool isIncome = false,
  bool isSure = false,
}) {
  final series = Series(
    id: id,
    isIncome: isIncome,
    terms: [
      Terms(
        from: Day(2020, 1, 1),
        anchor: Day(2020, 1, 1),
        recurrence: const Monthly(day: 1),
        price: Money(minor, currency ?? _eur),
        accountId: account,
        payeeId: to == null ? 'payee' : null,
        toAccountId: to,
      ),
    ],
  );
  return (
    id: id,
    dates: [
      DueDate(
        series: series,
        day: _on(day),
        state: expectedState(_on(day), today: _today),
      ),
    ],
    isSure: isSure,
  );
}

MonthDays _days({
  List<MonthEntry> recorded = const [],
  List<MonthEntry> dated = const [],
  Set<Day> moved = const {},
  List<({String id, List<DueDate> dates, bool isSure})> planned = const [],
  Set<(String, Day)> estimated = const {},
  Set<(String, Day)> late = const {},
  int? rate,
  Day? from,
  Day? until,
}) => MonthDays.of(
  recorded: recorded,
  dated: dated,
  moved: moved,
  planned: pocketFlows(
    planned,
    codeOf: (id) => const {'bank': 'EUR', 'savings': 'EUR', 'tunis': 'TND'}[id],
    convert: (price, code) =>
        rate == null ? null : Money(price.minor * rate, Currency.of(code)),
    today: _today,
    estimated: estimated,
    late: late,
    isEachMove: true,
  ),
  today: _today,
  from: from ?? _on(1),
  until: until ?? _on(31),
);

/// What was recorded on a [day]: money in, money out.
(int, int) _was(MonthDays days, int day, [Currency? currency]) {
  final one = days.on(_on(day), currency ?? _eur);
  return (one.moneyIn.minor, one.moneyOut.minor);
}

/// What is planned.
(int, int) _will(MonthDays days, int day, [Currency? currency]) {
  final one = days.on(_on(day), currency ?? _eur);
  return (one.plannedIn.minor, one.plannedOut.minor);
}

bool _marked(MonthDays days, int day, [Currency? currency]) =>
    days.on(_on(day), currency ?? _eur).isMarked;

void main() {
  test('eng_037_v_1', () {
    final entries = [
      _entry(-1200, day: 3, id: 'a'),
      _entry(-800, day: 3, id: 'b'),
      _entry(200000, day: 5),
    ];
    final days = _days(recorded: entries);
    expect((_was(days, 3), _was(days, 5)), ((0, 2000), (200000, 0)));
    expect((_was(days, 4), _marked(days, 3)), ((0, 0), false));
    final month = monthResults(
      entries,
      const [],
      from: _on(1),
      until: _today,
    )[(const Month(2026, 12), 'EUR')]!.all;
    expect((month.moneyIn, month.moneyOut), (_e(200000), _e(2000)));
  });

  test('eng_037_v_2', () {
    MonthDays paidBack(int back) => _days(
      recorded: [
        _entry(
          -5000,
          day: 3,
          repaid: _repaid(5000, back, day: 9),
          backOn: [_on(9)],
        ),
      ],
      moved: {_on(9)},
    );
    final whole = paidBack(5000);
    expect((_was(whole, 3), _was(whole, 9)), ((0, 0), (0, 0)));
    expect((_marked(whole, 3), _marked(whole, 9)), (false, true));
    final beyond = paidBack(6000);
    expect((_was(beyond, 3), _was(beyond, 9)), ((0, 0), (1000, 0)));
  });

  test('eng_037_v_3', () {
    final days = _days(
      // Until today, nothing came back.
      recorded: [_entry(-5000, day: 20)],
      dated: [
        _entry(
          -5000,
          day: 20,
          repaid: _repaid(5000, 5000, day: 27),
          backOn: [_on(27)],
        ),
        _entry(-900, day: 28),
      ],
      moved: {_on(27)},
    );
    expect(_was(days, 20), (0, 5000));
    expect((_was(days, 27), _marked(days, 27)), ((0, 0), true));
    // What is dated after today counts on its own day.
    expect(_was(days, 28), (0, 900));
  });

  test('what comes back beyond a purchase after today is only the rest', () {
    MonthEntry purchase(int back, {required int day}) => _entry(
      -5000,
      day: 20,
      id: 'purchase',
      repaid: _repaid(5000, back, day: day),
      backOn: [_on(21), if (day != 21) _on(day)],
    );
    final days = _days(
      // 60,00 came back until today, and 5,00 more are to come.
      recorded: [purchase(6000, day: 21)],
      dated: [purchase(6500, day: 27)],
      moved: {_on(21), _on(27)},
    );
    expect((_was(days, 21), _was(days, 27)), ((1000, 0), (500, 0)));
  });

  test('however old the purchase is', () {
    MonthEntry purchase(int back, {required Day on}) => MonthEntry(
      id: 'purchase',
      day: Day(2026, 11, 20),
      currency: _eur,
      parts: _entry(-5000, day: 1).parts,
      repaid: (
        sum: CameBack.of(_e(5000), [
          (value: Converted(_e(back), null), isEstimated: false),
        ]),
        last: (id: 'back', day: on),
        withoutRate: const [],
      ),
      backOn: [on],
    );
    final dated = [purchase(6500, on: _on(27))];
    final days = _days(
      recorded: [purchase(6000, on: Day(2026, 11, 25))],
      dated: dated,
    );
    expect(_was(days, 27), (500, 0));
    // Without it nobody can tell, and nothing is told.
    expect(() => _days(dated: dated), throwsArgumentError);
  });

  test('eng_037_v_4', () {
    final days = _days(
      planned: [
        _planned(70000, day: 28, id: 'rent'),
        _planned(10000, day: 29, id: 'move', to: 'savings'),
        _planned(4000, day: 30, id: 'gift', isIncome: true),
        _planned(200000, day: 31, id: 'pay', isIncome: true, isSure: true),
      ],
    );
    expect((_will(days, 28), _marked(days, 28)), ((0, 70000), false));
    expect((_will(days, 29), _marked(days, 29)), ((0, 0), true));
    expect((_will(days, 30), _marked(days, 30)), ((0, 0), true));
    expect((_will(days, 31), _marked(days, 31)), ((200000, 0), false));
    // Never in what was recorded.
    expect((_was(days, 28), _was(days, 31)), ((0, 0), (0, 0)));
    // Each is told on its day, a move too.
    expect(
      [
        for (final day in [28, 29, 30, 31])
          [for (final one in days.plannedOn(_on(day))) one.seriesId],
      ],
      [
        ['rent'],
        ['move'],
        ['gift'],
        ['pay'],
      ],
    );
  });

  test('eng_037_v_5', () {
    final days = _days(planned: [_planned(3000, day: 20)]);
    expect((_will(days, 20), _will(days, 22)), ((0, 0), (0, 3000)));
    expect(days.plannedOn(_today), hasLength(1));
    expect(days.plannedOn(_on(20)), isEmpty);
  });

  test('income that waits for its amount is planned; what is no more waited '
      'for is a mark', () {
    MonthDays pay({bool isLate = false, bool isSure = true}) => _days(
      planned: [_planned(200000, day: 21, isIncome: true, isSure: isSure)],
      estimated: {if (!isLate) ('series', _on(21))},
      late: {if (isLate) ('series', _on(21))},
    );
    expect((_will(pay(), 22), _marked(pay(), 22)), ((200000, 0), false));
    expect(_will(pay(isSure: false), 22), (200000, 0));
    final late = pay(isLate: true);
    expect((_will(late, 22), _marked(late, 22)), ((0, 0), true));
  });

  test('another currency, and what has no rate, are marks', () {
    final days = _days(
      recorded: [
        _entry(-30000, day: 3, currency: _tnd),
        _entry(-1500, day: 4, isKnown: false),
      ],
      planned: [
        _planned(9000, day: 28, id: 'here', account: 'tunis', currency: _tnd),
        // In dinars, of an account in euros.
        _planned(3000, day: 29, id: 'web', currency: _tnd),
      ],
    );
    expect((_was(days, 3), _marked(days, 3)), ((0, 0), true));
    expect((_was(days, 3, _tnd), _marked(days, 3, _tnd)), ((0, 30000), false));
    expect((_was(days, 4), _marked(days, 4)), ((0, 0), true));
    expect((_will(days, 28), _marked(days, 28)), ((0, 0), true));
    expect(
      (_will(days, 28, _tnd), _marked(days, 28, _tnd)),
      ((0, 9000), false),
    );
    expect((_will(days, 29), _marked(days, 29)), ((0, 0), true));
    final known = _days(
      rate: 3,
      planned: [_planned(3000, day: 29, currency: _tnd)],
    );
    expect((_will(known, 29), _marked(known, 29)), ((0, 9000), false));
  });

  test('how much is in no figure, and how much may still move, is told', () {
    final days = _days(
      recorded: [
        _entry(-1500, day: 4, isKnown: false),
        // Missing on the day it was paid and on the one it came back.
        _entry(-9000, day: 5, isKnown: false, backOn: [_on(8)]),
        _entry(-1500, day: 6),
        _entry(-1500, day: 7, currency: _tnd, isKnown: false),
      ],
      planned: [
        _planned(3000, day: 29, id: 'web', currency: _tnd),
        _planned(3000, day: 30, id: 'power'),
        // Never in the figures, whatever its rate.
        _planned(3000, day: 30, id: 'saved', currency: _tnd, to: 'savings'),
      ],
    );
    expect(days.doubtsOf(_eur), (unknown: 2, unplanned: 1, estimated: 0));
    expect(days.doubtsOf(_tnd), (unknown: 1, unplanned: 0, estimated: 0));
    expect(days.isEmpty, isFalse);
    expect(_days().isEmpty, isTrue);
    expect(_days(moved: {_on(9)}).isEmpty, isFalse);
    final converted = _days(
      rate: 3,
      planned: [
        _planned(3000, day: 29, id: 'web', currency: _tnd),
        _planned(3000, day: 30, id: 'power'),
      ],
    );
    expect(converted.doubtsOf(_eur), (unknown: 0, unplanned: 0, estimated: 1));
  });

  test('a move between two currencies leaves one, and is a mark in both', () {
    final days = _days(
      rate: 3,
      planned: [_planned(3000, day: 29, to: 'tunis')],
    );
    for (final currency in [_eur, _tnd]) {
      expect(_will(days, 29, currency), (0, 0));
      expect(_marked(days, 29, currency), isTrue);
    }
    expect(days.plannedOn(_on(29)), hasLength(1));
  });

  test('nothing outside of the days that are asked for', () {
    final days = _days(
      from: Day(2026, 12, 25),
      recorded: [_entry(-1000, day: 3)],
      planned: [
        _planned(3000, day: 20),
        _planned(500, day: 24, id: 'b'),
      ],
    );
    expect(
      (_was(days, 3), _will(days, 22), _will(days, 24)),
      ((0, 0), (0, 0), (0, 0)),
    );
    expect(days.plannedOn(_on(22)), isEmpty);
    expect(days.currencies, isEmpty);
  });

  test('nothing is planned after the last day that is known', () {
    final from = Day(2027, 2, 1);
    ({String id, List<DueDate> dates, bool isSure}) on(int day) =>
        _planned(100, day: day, id: '$day');
    // The 67th of December is the 5th of February.
    final days = _days(
      planned: [on(67), on(68)],
      from: from,
      until: Day(2027, 2, 28),
    );
    expect(days.on(Day(2027, 2, 5), _eur).plannedOut, _e(100));
    expect(days.on(Day(2027, 2, 6), _eur).plannedOut, _e(0));
    expect(days.plannedOn(Day(2027, 2, 6)), isEmpty);
  });

  test('the calendar opens months until the last planned day', () {
    expect(MonthDays.lastPlanned(_today), Day(2027, 2, 5));
    expect(_days(recorded: [_entry(-1000, day: 3)]).currencies, {'EUR'});
  });
}
