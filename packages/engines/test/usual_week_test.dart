import 'package:engines/engines.dart';
import 'package:test/test.dart';

import 'foresight.dart';

/// The Monday of this week.
final Day _monday = Day(2026, 3, 2);

/// Weekly totals in euros, the last one just before this week, each in three
/// purchases.
List<FreeSpend> _weeks(List<int> totals) => [
  for (final (at, total) in totals.indexed)
    for (final (part, days) in const [(0, 0), (1, 3), (2, 6)])
      (
        id: '$at $part',
        day: _monday.addDays(7 * (at - totals.length) + days),
        amount: euros(total * 100 ~/ 4 * (part == 0 ? 2 : 1)),
        isOccasional: false,
      ),
];

Week _week(
  List<FreeSpend> variable, {
  Day? since,
  int weekStart = 1,
  Day? on,
  bool isWithoutOccasional = true,
  List<BoughtOn>? bought,
}) => Week.of(
  variable,
  bought:
      bought ??
      [
        for (final one in variable)
          (day: one.day, currency: eur, isOfEvent: false),
      ],
  currency: eur,
  since: since ?? _monday.addDays(-7 * 8),
  today: on ?? today,
  weekStart: weekStart,
  isWithoutOccasional: isWithoutOccasional,
);

/// The same purchases, each occasional one at an event.
List<BoughtOn> _spentAway(List<FreeSpend> all) => [
  for (final one in all)
    (day: one.day, currency: eur, isOfEvent: one.isOccasional),
];

/// The usual week of a pocket (`ENG-016` rules 3, 4, 6 to 8).
void main() {
  test('eng_016_v_1', () {
    final week =
        _week(_weeks([620, 180, 240, 195, 215, 200, 210, 205])) as UsualWeek;
    expect(week.typical, euros(20750));
    expect(week.low, euros(19500));
    expect(week.high, euros(24000));
    expect((week.weeks, week.purchases), (8, 24));
  });

  test('eng_016_v_3', () {
    final week = _week(_weeks([100, 100, 100]), since: _monday.addDays(-7 * 3));
    expect(week, isA<Learning>());
    expect((week.weeks, week.purchases), (3, 9));
  });

  test('eng_016_v_5', () {
    // Ten weeks of 200, the last three of them on a trip.
    final all = _weeks(List.filled(10, 200));
    final trip = _monday.addDays(-21);
    final away = [
      for (final one in all)
        (
          id: one.id,
          day: one.day,
          amount: one.amount,
          isOccasional: one.day >= trip,
        ),
    ];
    final since = _monday.addDays(-70);
    final week =
        _week(away, since: since, bought: _spentAway(away)) as UsualWeek;
    expect(
      (week.weeks, week.typical, week.low),
      (7, euros(20000), euros(20000)),
    );
    expect(week.occasional, euros(60000));
    final counted = _week(
      away,
      since: since,
      isWithoutOccasional: false,
      bought: _spentAway(away),
    );
    expect((counted.weeks, counted.purchases), (8, 24));
  });

  test('eng_016_v_6', () {
    // Ten weeks, of which the last three hold nothing in euros.
    final trip = _monday.addDays(-21);
    final home = [
      for (final one in _weeks(List.filled(10, 200)))
        if (one.day < trip) one,
    ];
    final since = _monday.addDays(-70);
    final week = _week(
      home,
      since: since,
      bought: [
        for (final one in home) (day: one.day, currency: eur, isOfEvent: false),
        for (var day = 0; day < 21; day++)
          (day: trip.addDays(day), currency: tnd, isOfEvent: true),
      ],
    ) as UsualWeek;
    expect(
      (week.weeks, week.typical, week.low),
      (7, euros(20000), euros(20000)),
    );
    // In no event, they are three weeks in which nothing was bought.
    final learning = _week(home, since: since);
    expect(learning, isA<Learning>());
    expect((learning.weeks, learning.purchases), (8, 15));
  });

  test('a week of an event leaves its place only when most of it is', () {
    List<FreeSpend> at(int purchases) => [
      for (final (index, one) in _weeks(List.filled(9, 200)).indexed)
        (
          id: one.id,
          day: one.day,
          amount: one.amount,
          // The week before the last one.
          isOccasional: index >= 21 && index < 21 + purchases,
        ),
    ];
    final since = _monday.addDays(-63);
    final one = _week(at(1), since: since, bought: _spentAway(at(1)));
    // The one before takes no place: 23 purchases, and 100 is said to be out.
    expect((one.weeks, one.purchases), (8, 23));
    expect(one.occasional, euros(10000));
    final two = _week(at(2), since: since, bought: _spentAway(at(2)));
    // That of nine weeks ago is looked at instead, and the rest is still said.
    expect((two.weeks, two.purchases), (8, 24));
    expect(two.occasional, euros(15000));
  });

  test('a week of an event in its own currency is one, whatever the other', () {
    final trip = _monday.addDays(-21);
    final all = _weeks(List.filled(10, 200));
    final away = [
      for (final one in all)
        (
          id: one.id,
          day: one.day,
          amount: one.amount,
          isOccasional: one.day >= trip,
        ),
    ];
    final week = _week(
      away,
      since: _monday.addDays(-70),
      bought: [
        ..._spentAway(away),
        // What was paid in dinars was not put in the event.
        for (var day = 0; day < 21; day++)
          (day: trip.addDays(day), currency: tnd, isOfEvent: false),
      ],
    );
    expect((week.weeks, week.purchases), (7, 21));
  });

  test('no week is looked for more than half a year back', () {
    final away = [
      for (final one in _weeks(List.filled(30, 200)))
        (
          id: one.id,
          day: one.day,
          amount: one.amount,
          isOccasional: one.day >= _monday.addDays(-7 * 23),
        ),
    ];
    final week = _week(
      away,
      since: _monday.addDays(-7 * 30),
      bought: _spentAway(away),
    );
    expect(week, isA<Learning>());
    expect(week.weeks, 3);
  });

  test('from four weeks on, the edges are the least and the most', () {
    final since = _monday.addDays(-7 * 7);
    final week =
        _week(_weeks([10, 70, 20, 60, 30, 50, 40]), since: since) as UsualWeek;
    expect((week.weeks, week.typical), (7, euros(4000)));
    expect((week.low, week.high), (euros(1000), euros(7000)));
  });

  test('four weeks with too few purchases', () {
    final week = _week(_weeks([1, 1, 1, 1]), since: _monday.addDays(-28));
    expect(week, isA<Learning>());
    expect((week.weeks, week.purchases), (4, 12));
  });

  test('a week without a purchase is a week', () {
    final variable = [
      for (final week in [0, 1, 2, 3, 4, 5, 6])
        ..._weeks([10, 10, 10, 10, 10, 10, 10, 10])
            .where((one) => one.id.startsWith('$week ')),
    ];
    final week = _week(variable) as UsualWeek;
    expect((week.weeks, week.purchases), (8, 21));
    expect(week.low, euros(1000));
    expect(_week(const []).weeks, 8);
  });

  test('a week that began before the ledger is not whole', () {
    expect(_week(const [], since: _monday.addDays(-7)).weeks, 1);
    expect(_week(const [], since: _monday.addDays(-6)).weeks, 0);
    expect(_week(const [], since: today).weeks, 0);
    expect(
      Week.of(
        const [],
        bought: const [],
        currency: eur,
        since: null,
        today: today,
        weekStart: 1,
      ).weeks,
      0,
    );
  });

  test('a week begins on the day the user says', () {
    // This week began on Sunday 1 March: what was bought that day is of it.
    final sunday = [
      for (var at = 0; at < 20; at++)
        (
          id: '$at',
          day: Day(2026, 3, 1),
          amount: euros(100),
          isOccasional: false,
        ),
    ];
    expect(_week(sunday).purchases, 20);
    expect(_week(sunday, weekStart: 7).purchases, 0);
    // On its first day, a week has just ended.
    expect(_week(sunday, on: _monday).purchases, 20);
    expect(_week(sunday, on: Day(2026, 3, 1)).purchases, 0);
  });

  test('more given back than spent is nothing spent', () {
    final week = _week([
      ..._weeks([10, 10, 10, 10, 10, 10, 10, 10]),
      for (final at in [1, 2])
        (
          id: 'back $at',
          day: _monday.addDays(-7 * at),
          amount: euros(-5000),
          isOccasional: false,
        ),
    ]) as UsualWeek;
    expect(week.low, euros(0));
  });

  test('an occasional one is out while the switch is on, and is said', () {
    final variable = [
      ..._weeks([10, 10, 10, 10, 10, 10, 10, 10]),
      for (final days in [-3, -10, -17, -24, -31, -7 * 8 - 1])
        (
          id: 'sofa $days',
          day: _monday.addDays(days),
          amount: euros(90000),
          isOccasional: true,
        ),
    ];
    final without = _week(variable) as UsualWeek;
    expect((without.typical, without.purchases), (euros(1000), 24));
    // The one before these weeks is not of them.
    expect(without.occasional, euros(5 * 90000));
    final all = _week(variable, isWithoutOccasional: false) as UsualWeek;
    expect((all.typical, all.purchases), (euros(91000), 29));
    expect(all.occasional, euros(0));
    final learning = _week([variable.last], since: _monday.addDays(-7 * 9));
    expect((learning.purchases, learning.occasional), (0, euros(0)));
  });

  group('what is not planned', () {
    MonthEntry entry(
      String id,
      int minor, {
      bool isKnown = true,
      bool isOccasional = false,
      Currency? currency,
      int? back,
    }) => MonthEntry(
      id: id,
      day: today,
      currency: currency ?? eur,
      parts: [
        (
          amount: Money(minor, currency ?? eur),
          kind: CategoryKind.expense,
          categoryId: 'food',
          personId: null,
          original: null,
        ),
      ],
      isKnown: isKnown,
      isOccasional: isOccasional,
      repaid: back == null
          ? null
          : (
              sum: CameBack.of(euros(-minor), [
                (value: Converted(euros(back), null), isEstimated: false),
              ]),
              last: null,
              withoutRate: const [],
            ),
    );
    List<(String, int)> told(List<MonthEntry> all) => [
      for (final one in variableOf(all, currency: eur, leftOut: {'bill'}))
        (one.id, one.amount.minor),
    ];

    test('is what left, bills and unknown amounts apart', () {
      expect(
        told([
          entry('lunch', -1250),
          entry('bill', -65000),
          entry('gift', 5000),
          entry('waits', -300, isKnown: false),
          entry('tunis', -300, currency: tnd),
        ]),
        [('lunch', 1250)],
      );
    });

    test('costs less what came back', () {
      expect(told([entry('dinner', -8000, back: 6000)]), [('dinner', 2000)]);
      expect(told([entry('dinner', -8000, back: 9000)]), [('dinner', 0)]);
    });

    test('some categories can be left out, part by part', () {
      MonthPart part(int minor, String? categoryId) => (
        amount: euros(minor),
        kind: categoryId == null ? null : CategoryKind.expense,
        categoryId: categoryId,
        personId: null,
        original: null,
      );
      final entries = [
        MonthEntry(
          id: 'shop',
          day: today,
          currency: eur,
          parts: [part(-6000, 'food'), part(-3000, 'home')],
          repaid: (
            sum: CameBack.of(euros(9000), [
              (value: Converted(euros(3000), null), isEstimated: false),
            ]),
            last: null,
            withoutRate: const [],
          ),
        ),
        MonthEntry(
          id: 'what',
          day: today,
          currency: eur,
          parts: [part(-500, null)],
        ),
        MonthEntry(
          id: 'waits',
          day: today,
          currency: eur,
          parts: [part(0, 'food')],
          isKnown: false,
        ),
        // Bought before these days: only what came back of it is known here.
        MonthEntry(
          id: 'before',
          day: today.addDays(-90),
          currency: eur,
          parts: const [],
          repaid: (
            sum: CameBack.of(euros(5000), [
              (value: Converted(euros(2000), null), isEstimated: false),
            ]),
            last: (day: today, id: 'back'),
            withoutRate: const [],
          ),
        ),
      ];
      List<(String, int)> free(Set<String?> without) => [
        for (final one in variableOf(
          entries,
          currency: eur,
          leftOut: const {},
          without: without,
        ))
          (one.id, one.amount.minor),
      ];
      // 60 and 30, of which 30 came back in proportion.
      expect(free({}), [('shop', 6000), ('what', 500)]);
      expect(free({'food'}), [('shop', 2000), ('what', 500)]);
      expect(free({'food', 'home', null}), isEmpty);
      expect(
        [
          for (final one in costsOf(entries, currency: eur))
            (one.categoryId, one.cost.minor),
        ],
        [('food', 4000), ('home', 2000), (null, 500)],
      );
    });

    test('what was bought is so in any currency, without fee or bill', () {
      MonthEntry one(String id, int minor, {bool? isOfEvent = false}) =>
          MonthEntry(
            id: id,
            day: today,
            currency: tnd,
            parts: [
              (
                amount: Money(minor, tnd),
                kind: CategoryKind.expense,
                categoryId: 'food',
                personId: null,
                original: null,
              ),
            ],
            isOfEvent: isOfEvent,
          );
      expect(
        boughtOn(
          [
            entry('lunch', -1250),
            entry('waits', -300, isKnown: false),
            entry('bill', -65000),
            entry('gift', 5000),
            one('tunis', -300, isOfEvent: true),
            one('fee', -300, isOfEvent: null),
          ],
          settling: {'bill'},
        ),
        [
          (day: today, currency: eur, isOfEvent: false),
          (day: today, currency: eur, isOfEvent: false),
          (day: today, currency: tnd, isOfEvent: true),
        ],
      );
    });

    test('says which one is occasional', () {
      final all = variableOf(
        [entry('sofa', -90000, isOccasional: true), entry('lunch', -1250)],
        currency: eur,
        leftOut: const {},
      );
      expect([for (final one in all) one.isOccasional], [true, false]);
    });
  });
}
