import 'dart:math';

import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _tnd = Currency.of('TND');
final Currency _eur = Currency.of('EUR');
final Currency _usd = Currency.of('USD');

Money _dinars(int whole) => Money(whole * 1000, _tnd);

final Day _start = Day(2025, 6, 27);
final Day _due = Day(2026, 6, 17);

/// An account that opened with [opening].
ZakatHolding _account(
  Money opening, {
  List<(Day, int)> moves = const [],
  Day? since,
  Day? closedOn,
}) => ZakatHolding.account(
  'compte ${opening.currency.code}',
  opening: opening,
  since: since ?? _start,
  movements: [
    for (final (day, minor) in moves)
      DayTotal(day, Money(minor, opening.currency)),
  ],
  closedOn: closedOn,
);

FxRate _rate(
  String value,
  Day day, {
  Currency? base,
  Currency? quote,
  FxProvider provider = .bct,
}) => FxRate(
  base: base ?? _eur,
  quote: quote ?? _tnd,
  value: Decimal.parse(value),
  day: day,
  provider: provider,
);

Zakat _on(
  Day today,
  List<ZakatHolding> holdings, {
  int threshold = 30000,
  List<ZakatThreshold>? thresholds,
  List<FxRate> rates = const [],
  BelowRule rule = .startAgain,
  Day? typedStart,
  List<ZakatKept> kept = const [],
  HijriCalendar calendar = const HijriCalendar(),
}) => zakatOn(
  today,
  holdings: holdings,
  thresholds:
      thresholds ?? [(amount: _dinars(threshold), from: Day(2025, 1, 1))],
  rates: rates,
  calendar: calendar,
  rule: rule,
  typedStart: typedStart,
  kept: kept,
);

void main() {
  /// 32,000 dinars, and one millime below the threshold on one day.
  final dipped = _account(
    _dinars(32000),
    moves: [(Day(2026, 1, 10), -2000001), (Day(2026, 1, 11), 2000001)],
  );

  test('eng_032_v_1', () {
    final all = [_account(_dinars(32000))];
    final before = _on(_due.addDays(-1), all);
    expect(before.startedOn, _start);
    expect(before.endsOn, _due);
    expect(before.waiting, isEmpty);
    expect(before.ifToday, _dinars(800));
    final zakat = _on(_due, all);
    final year = zakat.waiting.single;
    expect((year.startedOn, year.dueOn), (_start, _due));
    expect(year.total, _dinars(32000));
    expect(year.threshold, _dinars(30000));
    expect(year.due, _dinars(800));
    // The day that is due is the first of the next year.
    expect(zakat.startedOn, _due);
    expect(zakat.endsOn, const HijriCalendar().yearAfter(_due));
  });

  test('eng_032_v_2', () {
    final again = _on(_due, [dipped]);
    expect(again.waiting, isEmpty);
    expect(again.startedOn, Day(2026, 1, 11));
    expect(again.fellOn, Day(2026, 1, 10));
    final ends = _on(_due, [dipped], rule: .startAndEnd);
    expect(ends.waiting.single.due, _dinars(800));
    expect(ends.startedOn, _due);
    expect(ends.fellOn, isNull);
  });

  test('eng_032_v_3', () {
    final both = [_account(_dinars(20000)), _account(Money(300000, _eur))];
    final above = _on(_start, both, rates: [_rate('3.35', _start)]);
    expect(above.total, _dinars(30050));
    expect(above.startedOn, _start);
    expect(above.short, isNull);
    final below = _on(_start, both, rates: [_rate('3.33', _start)]);
    expect(below.total, _dinars(29990));
    expect(below.startedOn, isNull);
    expect(below.short, _dinars(10));
    expect(below.ifToday, isNull);
  });

  test('a year says what it was converted at on its last day', () {
    final zakat = _on(
      _due.addDays(3),
      [_account(_dinars(20000)), _account(Money(300000, _eur))],
      rates: [
        _rate('3.35', _start),
        _rate('3.45', _due.addDays(-2)),
        _rate('3.55', _due.addDays(1)),
      ],
    );
    final MapEntry(:key, value: rate) =
        zakat.waiting.single.rates.entries.single;
    expect((key, rate.day, rate.ageInDays), ('EUR', _due.addDays(-2), 2));
    expect(rate.value, Decimal.parse('3.45'));
  });

  test('eng_032_v_4', () {
    final zakat = _on(_start.addDays(9), [
      _account(_dinars(32000)),
      _account(Money(300000, _eur)),
    ]);
    expect(zakat.total, isNull);
    expect(zakat.missing, {'EUR'});
    expect(zakat.startedOn, isNull);
    expect(zakat.daysUnknown, 10);
    expect(zakat.parts.map((one) => one.worth), [
      isA<Converted>(),
      isA<Unconverted>(),
    ]);
  });

  test('eng_032_v_5', () {
    final zakat = _on(_due, [
      _account(_dinars(32000)),
      ZakatHolding.item('dette', -_dinars(5000), from: _due),
    ], threshold: 25000);
    expect(zakat.waiting.single.total, _dinars(27000));
    expect(zakat.waiting.single.due, _dinars(675));
  });

  group('the total of a day', () {
    test('follows what moves, whatever day the account opened on', () {
      final account = _account(
        _dinars(100),
        since: Day(2025, 9, 1),
        moves: [
          (Day(2025, 8, 1), 40000),
          (Day(2025, 9, 1), 5000),
          (Day(2025, 9, 3), -1000),
        ],
      );
      for (final (day, total) in [
        // It held 60 before its first entry, and nobody knows since when.
        (Day(2025, 7, 31), 0),
        (Day(2025, 8, 1), 100),
        (Day(2025, 9, 1), 105),
        (Day(2025, 9, 2), 105),
        (Day(2025, 9, 3), 104),
      ]) {
        expect(_on(day, [account]).total, _dinars(total), reason: '$day');
      }
    });

    test('counts an item from its first day to its last', () {
      final gold = ZakatHolding.item(
        'or',
        _dinars(10),
        from: Day(2025, 7, 1),
        until: Day(2025, 7, 3),
      );
      int on(Day day) => _on(day, [gold]).total!.minor;
      expect(on(Day(2025, 6, 30)), 0);
      expect(on(Day(2025, 7, 1)), 10000);
      expect(on(Day(2025, 7, 3)), 10000);
      expect(on(Day(2025, 7, 4)), 0);
      expect(_on(Day(2025, 7, 4), [gold]).parts, isEmpty);
    });

    test('is lowered by an account below zero', () {
      final zakat = _on(_start, [
        _account(_dinars(40000)),
        _account(-_dinars(15000)),
      ]);
      expect(zakat.total, _dinars(25000));
    });

    test('counts an account until the day it is closed', () {
      final closed = _account(
        _dinars(32000),
        closedOn: Day(2025, 9, 1),
        moves: [(Day(2025, 9, 5), 1000)],
      );
      expect(_on(Day(2025, 8, 31), [closed]).total, _dinars(32000));
      final after = _on(Day(2025, 9, 6), [closed]);
      expect(after.total, _dinars(0));
      expect(after.fellOn, Day(2025, 9, 1));
    });

    test('takes the rate of each day', () {
      final euros = [_account(Money(1000000, _eur))];
      final rates = [
        _rate('3.1', _start),
        _rate('2.9', Day(2025, 7, 10)),
        _rate('3.2', Day(2025, 7, 20)),
      ];
      Zakat on(Day day) => _on(day, euros, rates: rates);
      expect(on(Day(2025, 7, 9)).total, _dinars(31000));
      expect(on(Day(2025, 7, 10)).total, _dinars(29000));
      expect(on(Day(2025, 7, 10)).startedOn, isNull);
      expect(on(Day(2025, 7, 20)).startedOn, Day(2025, 7, 20));
      expect(on(Day(2025, 7, 20)).fellOn, Day(2025, 7, 10));
    });

    test('is worked out as one day alone would be', () {
      // Dollars go through the euro, at a day that both tables have.
      final rates = [
        for (var i = 0; i < 40; i++)
          if (i % 7 < 5) ...[
            _rate('3.${10 + i}', _start.addDays(i)),
            if (i < 12 || i > 30)
              _rate(
                '1.${10 + i}',
                _start.addDays(i),
                quote: _usd,
                provider: .ecb,
              ),
          ],
      ]..shuffle(Random(7));
      final dollars = Money(1000000, _usd);
      for (var i = 0; i < 40; i++) {
        final day = _start.addDays(i);
        final alone = convert(dollars, _tnd, rates: rates, day: day);
        expect(
          _on(day, [_account(dollars)], rates: rates).total,
          (alone as Converted).money,
          reason: '$day',
        );
      }
    });
  });

  group('a day without a rate', () {
    final both = [
      _account(_dinars(32000)),
      // Its euros left before a rate was known.
      _account(Money(100, _eur), moves: [(Day(2025, 7, 7), -100)]),
    ];

    test('neither starts a year nor counts once there is nothing left', () {
      final zakat = _on(Day(2025, 8, 1), both);
      expect(zakat.startedOn, Day(2025, 7, 7));
      expect(zakat.daysUnknown, 10);
      expect(zakat.missing, isEmpty);
    });

    test('breaks no year', () {
      final zakat = _on(Day(2025, 8, 1), both, typedStart: _start);
      expect(zakat.startedOn, _start);
    });

    test('on the due day, leaves the year complete without its sum', () {
      final late = [
        _account(_dinars(32000)),
        _account(Money(100, _eur), since: _due, moves: [(_due, 100)]),
      ];
      // The account was opened that day, with what was put on it.
      final zakat = _on(_due, [
        late.first,
        ZakatHolding.item('or', Money(500, _eur), from: _due),
      ]);
      final year = zakat.waiting.single;
      expect(year.total, isNull);
      expect(year.due, isNull);
      expect(year.missing, {'EUR'});
      expect(zakat.startedOn, _due);
    });
  });

  test('a currency without a rate stays named once it has one', () {
    final zakat = _on(
      _due.addDays(3),
      [
        _account(_dinars(32000)),
        ZakatHolding.item('or', Money(500, _eur), from: _due),
      ],
      rates: [_rate('3.35', _due.addDays(2))],
    );
    expect(zakat.missing, isEmpty);
    expect(zakat.waiting.single.total, isNull);
    expect(zakat.waiting.single.missing, {'EUR'});
  });

  group('an account that is known since less long than another', () {
    final opened = Day(2026, 3, 1);
    ZakatHolding late(Money opening) => ZakatHolding.account(
      'tard',
      opening: opening,
      since: opened,
      movements: const [],
    );

    test('counts for nothing before', () {
      final all = [_account(_dinars(500)), late(_dinars(40000))];
      final before = _on(opened.addDays(-1), all);
      expect(before.total, _dinars(500));
      final zakat = _on(_due, all);
      expect(zakat.startedOn, opened);
      expect(zakat.knownSince, opened);
      expect(zakat.waiting, isEmpty);
    });

    test('takes nothing from a year that the others began', () {
      final all = [_account(_dinars(31000)), late(_dinars(5000))];
      final zakat = _on(_due, all);
      expect(zakat.waiting.single.startedOn, _start);
      expect(zakat.waiting.single.total, _dinars(36000));
    });

    test('proves nothing about the days before when it is a debt', () {
      final all = [_account(_dinars(31000)), late(-_dinars(500))];
      expect(_on(_due, all).startedOn, opened);
    });

    test('was at zero before when it opened at zero', () {
      final empty = [_account(_dinars(31000)), late(_dinars(0))];
      expect(_on(_due, empty).knownSince, _start);
      final fallen = [
        _account(_dinars(31000), moves: [(Day(2026, 1, 1), -2000000)]),
        late(_dinars(0)),
      ];
      expect(_on(_due, fallen).fellOn, Day(2026, 1, 1));
    });

    test('is known since its first entry when that is older', () {
      final account = _account(
        _dinars(32000),
        since: opened,
        moves: [(_start, 1000)],
      );
      final zakat = _on(_due, [account]);
      expect(zakat.knownSince, _start);
      expect(zakat.waiting.single.startedOn, _start);
    });

    test('leaves a year complete, without its sum', () {
      final all = [
        _account(_dinars(31000), since: Day(2023, 1, 1)),
        ZakatHolding.account(
          'tard',
          opening: _dinars(5000),
          since: _due.addDays(10),
          movements: const [],
        ),
      ];
      final zakat = _on(_due.addDays(20), all);
      // The older ones are not told: nothing could be done with them.
      final year = zakat.waiting.single;
      expect(year.total, isNull);
      expect(year.missing, isEmpty);
      expect(year.unknown, {'tard'});
      expect(zakat.startedOn, year.dueOn);
    });
  });

  group('the threshold', () {
    test('is the last one that began, and the first one before that', () {
      final thresholds = [
        (amount: _dinars(33000), from: Day(2026, 1, 1)),
        (amount: _dinars(31000), from: Day(2025, 9, 1)),
      ];
      final all = [_account(_dinars(32000))];
      final early = _on(_start, all, thresholds: thresholds);
      expect(early.threshold, _dinars(31000));
      expect(early.startedOn, _start);
      expect(early.firstThreshold, Day(2025, 9, 1));
      final late = _on(Day(2026, 1, 1), all, thresholds: thresholds);
      expect(late.threshold, _dinars(33000));
      expect(late.fellOn, Day(2026, 1, 1));
    });

    test('is reached when the total is equal to it', () {
      final all = [_account(_dinars(30000))];
      expect(_on(_start, all).startedOn, _start);
      expect(_on(_start, all).ifToday, _dinars(750));
    });
  });

  group('below it on the due day', () {
    final all = [
      _account(
        _dinars(32000),
        moves: [(_due, -_dinars(5000).minor), (_due.addDays(20), 5000000)],
      ),
    ];

    test('nothing is due, whatever the rule', () {
      for (final rule in BelowRule.values) {
        final zakat = _on(_due, all, rule: rule);
        expect(zakat.waiting, isEmpty);
        expect(zakat.startedOn, isNull);
        expect(zakat.fellOn, _due);
        final back = _on(_due.addDays(25), all, rule: rule);
        expect(back.startedOn, _due.addDays(20));
      }
    });
  });

  group('a start that the user typed', () {
    test('takes the place of the one that was found', () {
      final zakat = _on(_due, [
        _account(_dinars(32000)),
      ], typedStart: Day(2025, 10, 1));
      expect(zakat.startedOn, Day(2025, 10, 1));
      expect(zakat.waiting, isEmpty);
    });

    test('can be older than the balances', () {
      final opened = Day(2026, 5, 1);
      final zakat = _on(_due, [
        _account(_dinars(32000), since: opened),
      ], typedStart: _start);
      expect(zakat.waiting.single.due, _dinars(800));
      expect(zakat.daysUnknown, 0);
      expect(zakat.knownSince, opened);
    });

    test('hides the years before it', () {
      final all = [_account(_dinars(32000))];
      final second = const HijriCalendar().yearAfter(_due);
      final zakat = _on(second.addDays(5), all, typedStart: _due);
      expect(zakat.waiting.map((one) => one.dueOn), [second]);
      expect(zakat.startedOn, second);
      expect(zakat.lookedFrom, _due);
    });

    test('is not looked at before it comes', () {
      final zakat = _on(_start, [_account(_dinars(32000))], typedStart: _due);
      expect(zakat.total, _dinars(32000));
      expect(zakat.startedOn, _start);
    });

    test('is broken by a total below, as any other', () {
      final all = [_account(_dinars(20000))];
      expect(_on(_start, all, typedStart: _start).startedOn, isNull);
      final ends = _on(
        Day(2025, 8, 1),
        all,
        typedStart: _start,
        rule: .startAndEnd,
      );
      expect(ends.startedOn, _start);
    });
  });

  group('a year that was kept', () {
    final all = [_account(_dinars(32000))];

    test('is not said again, and the next one starts on its due day', () {
      final zakat = _on(
        _due.addDays(3),
        all,
        kept: [(startedOn: _start, dueOn: _due)],
      );
      expect(zakat.waiting, isEmpty);
      expect(zakat.startedOn, _due);
    });

    test('holds when the ledger says another start since', () {
      // An older entry would start the year ten days sooner.
      final since = _start.addDays(-10);
      final zakat = _on(
        _due.addDays(3),
        [_account(_dinars(32000), since: since)],
        kept: [(startedOn: _start, dueOn: _due)],
      );
      expect(zakat.waiting, isEmpty);
      expect(zakat.startedOn, _due);
    });

    test('leaves an older one that nobody kept', () {
      final second = const HijriCalendar().yearAfter(_due);
      final zakat = _on(second, all, kept: [(startedOn: _due, dueOn: second)]);
      expect(zakat.waiting.map((one) => one.dueOn), [_due]);
      expect(zakat.startedOn, second);
    });

    test('leaves one that would end a day inside it', () {
      // The month was moved after the second year was kept.
      final second = const HijriCalendar().yearAfter(_due);
      final zakat = _on(
        second,
        all,
        kept: [(startedOn: _due, dueOn: second)],
        calendar: HijriCalendar.parse('1448-01:1'),
      );
      final older = zakat.waiting.single;
      expect((older.startedOn, older.dueOn), (_start, _due));
      expect(older.due, _dinars(800));
    });

    test('is followed by nothing when the total is below on its due day', () {
      final zakat = _on(
        _due,
        [_account(_dinars(20000))],
        kept: [(startedOn: _start, dueOn: _due)],
      );
      expect(zakat.startedOn, isNull);
    });
  });

  test('two years that nobody kept both wait', () {
    final second = const HijriCalendar().yearAfter(_due);
    final zakat = _on(second, [_account(_dinars(32000))]);
    expect(zakat.waiting.map((one) => one.dueOn), [_due, second]);
  });

  test('a month that the user moved moves the due day', () {
    final calendar = HijriCalendar.parse('1448-01:1');
    final zakat = _on(_due, [_account(_dinars(32000))], calendar: calendar);
    expect(zakat.endsOn, _due.addDays(1));
    expect(zakat.waiting, isEmpty);
  });

  test('2.5 % is rounded half to even', () {
    expect(zakatOf(Money(20, _eur)), Money(0, _eur));
    expect(zakatOf(Money(60, _eur)), Money(2, _eur));
    expect(zakatOf(Money(41, _eur)), Money(1, _eur));
  });

  test('ten years of entries in three currencies take no time', () {
    final rates = [
      for (var i = 0; i < 3650; i++) ...[
        _rate('3.${100 + i % 300}', Day(2016, 1, 1).addDays(i)),
        _rate(
          '1.${100 + i % 90}',
          Day(2016, 1, 1).addDays(i),
          quote: _usd,
          provider: .ecb,
        ),
      ],
    ];
    final since = Day(2016, 1, 1);
    ZakatHolding busy(Currency currency) => _account(
      Money(5000000, currency),
      since: since,
      moves: [
        for (var i = 0; i < 3650; i++) (since.addDays(i), i.isEven ? 7 : -7),
      ],
    );
    final watch = Stopwatch()..start();
    _on(since.addDays(3649), [
      busy(_tnd),
      busy(_eur),
      busy(_usd),
    ], rates: rates);
    expect(watch.elapsedMilliseconds, lessThan(3000));
    printOnFailure('${watch.elapsedMilliseconds} ms');
  });

  group('a year may be older than the day it is found on', () {
    Day june(int day) => Day(2025, 6, day);

    test('when the day before is not known', () {
      final zakat = _on(_due, [_account(_dinars(32000))]);
      expect(zakat.waiting.single.doubtedOn, _start);
      // The next one starts when that one ends: the doubt is of the first day.
      expect(zakat.doubtedOn, _start);
      expect(_on(_start, [_account(_dinars(32000))]).doubtedOn, _start);
    });

    test('even when the year of that day is not told', () {
      final first = Day(2025, 1, 10);
      final zakat = _on(Day(2026, 12, 31), [
        _account(_dinars(40000), since: first),
        ZakatHolding.account(
          'tard',
          opening: _dinars(5000),
          since: Day(2026, 3, 1),
          movements: const [],
        ),
      ]);
      expect(
        zakat.waiting.single.startedOn,
        const HijriCalendar().yearAfter(first),
      );
      expect(zakat.waiting.single.doubtedOn, first);
    });

    test('when another account was not known on it', () {
      final zakat = _on(june(30), [
        _account(_dinars(10000), since: june(1), moves: [(june(10), 25000000)]),
        _account(_dinars(1), since: june(20)),
      ]);
      expect(zakat.startedOn, june(10));
      expect(zakat.doubtedOn, june(10));
    });

    test('when the day before had no rate', () {
      final zakat = _on(
        june(30),
        [
          _account(Money(0, _eur), since: june(1), moves: [(june(2), 2000000)]),
        ],
        rates: [_rate('3.4', june(10))],
      );
      expect(zakat.startedOn, june(10));
      expect(zakat.doubtedOn, june(10));
    });

    test('and not when the total was below the day before', () {
      final opened = _on(june(30), [
        _account(Money(0, _tnd), since: june(1), moves: [(june(1), 40000000)]),
      ]);
      expect(opened.startedOn, june(1));
      expect(opened.doubtedOn, isNull);
      final crossed = _on(june(30), [
        _account(_dinars(10000), since: june(1), moves: [(june(10), 25000000)]),
      ]);
      expect(crossed.startedOn, june(10));
      expect(crossed.doubtedOn, isNull);
      final item = ZakatHolding.item('or', _dinars(40000), from: june(5));
      expect(_on(june(30), [item]).doubtedOn, isNull);
    });

    test('nor when the user said when it started, or kept one', () {
      final all = [_account(_dinars(32000))];
      final typed = _on(_due, all, typedStart: _start);
      expect(typed.waiting.single.doubtedOn, isNull);
      expect(typed.doubtedOn, isNull);
      final kept = _on(_due, all, kept: [(startedOn: _start, dueOn: _due)]);
      expect(kept.startedOn, _due);
      expect(kept.doubtedOn, isNull);
    });

    test('nor when it began again after a day below', () {
      final zakat = _on(_due, [dipped]);
      expect(zakat.startedOn, Day(2026, 1, 11));
      expect(zakat.doubtedOn, isNull);
    });
  });
}
