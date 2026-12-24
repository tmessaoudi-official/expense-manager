import 'package:engines/engines.dart';
import 'package:engines/src/fx/published_currencies.dart';
import 'package:test/test.dart';

Money _m(int minor, String code) => Money(minor, Currency.of(code));
Day _d(String day) => Day.parse(day);

RateRequest _ask(
  String base,
  List<String> quotes, {
  FxProvider provider = FxProvider.bct,
  String from = '2026-12-08',
  String to = '2026-12-18',
}) => RateRequest(
  provider: provider,
  base: Currency.of(base),
  quotes: [for (final quote in quotes) Currency.of(quote)],
  from: _d(from),
  to: _d(to),
);

String _answer(List<(String, String, String, String)> rows) {
  final written = [
    for (final (day, base, quote, rate) in rows)
      '{"date":"$day","base":"$base","quote":"$quote","rate":$rate}',
  ];
  return '[${written.join(',')}]';
}

void main() {
  test('eng_013_v_1', () {
    expect(perUnit(Decimal.parse('18.9938'), 1000), Decimal.parse('0.0189938'));
    expect(perUnit(Decimal.parse('3.3565'), 1), Decimal.parse('3.3565'));
    expect(() => perUnit(Decimal.one, 0), throwsArgumentError);
    expect(() => perUnit(Decimal.one, 7), throwsArgumentError);
  });

  test('eng_013_v_2', () {
    // A Saturday, answered with the table of Thursday.
    final rows = readRates(
      _ask('EUR', ['TND'], from: '2026-12-19', to: '2026-12-19'),
      _answer([('2026-12-17', 'EUR', 'TND', '3.3216')]),
    );
    final asked = rows.singleWhere((row) => row.day == _d('2026-12-19'));
    expect(asked.published, _d('2026-12-17'));
    expect(asked.isCarriedForward, isTrue);

    // And the age is counted from the table, not from the question.
    final used = convert(
      _m(100, 'EUR'),
      Currency.of('TND'),
      rates: rows.map((row) => row.rate),
      day: _d('2026-12-19'),
    ) as Converted;
    expect(used.rate!.day, _d('2026-12-17'));
    expect(used.rate!.ageInDays, 2);
  });

  test('eng_013_v_3', () {
    final rows = readRates(
      _ask('EUR', ['TND']),
      _answer([('2026-12-18', 'EUR', 'TND', '3.3353')]),
    );
    final used = convert(
      _m(100, 'EUR'),
      Currency.of('TND'),
      rates: rows.map((row) => row.rate),
      day: _d('2026-12-23'),
    ) as Converted;
    expect(used.money, _m(3335, 'TND'));
    expect(used.rate!.day, _d('2026-12-18'));
    expect(used.rate!.isCarriedForward, isTrue);
  });

  test('eng_013_v_4', () {
    final rows = readRates(_ask('EUR', ['TND']), '[]');
    expect(rows, isEmpty);
    expect(
      convert(
        _m(100, 'EUR'),
        Currency.of('TND'),
        rates: rows.map((row) => row.rate),
        day: _d('2026-12-18'),
      ),
      isA<Unconverted>(),
    );
  });

  test('eng_013_v_5', () {
    final row = readRates(
      _ask('JPY', ['TND']),
      _answer([('2026-12-18', 'JPY', 'TND', '0.0190967')]),
    ).single;
    expect(row.rate.value, Decimal.parse('0.0190967'));
    expect(row.printedValue, isNull);
    expect(row.printedUnit, isNull);
  });

  test('eng_013_v_7', () {
    // The 16th is a Wednesday.
    List<FxProvider> asked(
      DateTime now, {
      FxProvider provider = FxProvider.bct,
      String newest = '2026-12-15',
      int at = 17,
    }) => [
      for (final request in ratesToAsk(
        inUse: {
          Currency.of('EUR'),
          Currency.of(provider == FxProvider.bct ? 'TND' : 'USD'),
        },
        held: [
          HeldRates(
            provider: provider,
            base: Currency.of('EUR'),
            quote: Currency.of(provider == FxProvider.bct ? 'TND' : 'USD'),
            oldest: _d('2026-12-01'),
            newest: _d(newest),
            fetchedAt: DateTime.utc(2026, 12, 16, at),
          ),
        ],
        since: _d('2026-12-01'),
        now: now,
        today: Day(now.year, now.month, now.day),
      ))
        request.provider,
    ];
    DateTime on(int day, int hour) => DateTime.utc(2026, 12, day, hour);
    expect(asked(on(16, 19)), isEmpty);
    expect(asked(on(16, 20)), [FxProvider.bct]);
    expect(asked(on(17, 10)), [FxProvider.bct]);
    expect(asked(on(17, 10), newest: '2026-12-16'), isEmpty);
    expect(asked(on(17, 16), newest: '2026-12-16'), [FxProvider.bct]);
    expect(asked(on(16, 23), provider: FxProvider.ecb), isEmpty);
  });

  test('eng_013_v_6', () {
    final rows = readRates(
      _ask('EUR', ['TND'], from: '2026-12-10', to: '2026-12-20'),
      _answer([
        ('2026-12-16', 'EUR', 'TND', '3.3216'),
        ('2026-12-18', 'EUR', 'TND', '3.3353'),
      ]),
    );
    expect(
      [for (final row in rows) (row.day, row.published, row.isCarriedForward)],
      [
        (_d('2026-12-16'), _d('2026-12-16'), false),
        (_d('2026-12-18'), _d('2026-12-18'), false),
        (_d('2026-12-20'), _d('2026-12-18'), true),
      ],
    );
  });

  group('an answer', () {
    test('gives the rate digit for digit, never through a float', () {
      for (final (written, value) in [
        ('3.33531234567890123456', '3.33531234567890123456'),
        ('1.90967e-2', '0.0190967'),
        ('1.5E+1', '15'),
        ('4', '4'),
      ]) {
        final row = readRates(
          _ask('EUR', ['TND']),
          _answer([('2026-12-18', 'EUR', 'TND', written)]),
        ).single;
        expect(row.rate.value, Decimal.parse(value), reason: written);
      }
    });

    test('that is not what was asked is refused whole', () {
      for (final body in [
        'not json',
        '{}',
        '[1]',
        '[{"date":"2026-12-18","base":"EUR","quote":"TND"}]',
        '[{"date":"2026-12-18","base":"EUR","quote":"TND","rate":null}]',
        _answer([('2026-12-18', 'USD', 'TND', '3.3')]),
        _answer([('2026-12-18', 'EUR', 'USD', '1.1')]),
        _answer([('2026-12-18', 'EUR', 'TND', '0')]),
        _answer([('2026-12-18', 'EUR', 'TND', '-3')]),
        _answer([('2026-13-18', 'EUR', 'TND', '3')]),
        // After the last day asked.
        _answer([('2026-12-19', 'EUR', 'TND', '3')]),
        '${' ' * 10}<html>',
      ]) {
        expect(
          () => readRates(_ask('EUR', ['TND']), body),
          throwsFormatException,
          reason: body,
        );
      }
    });

    test('with an absurd rate is refused before it is computed', () {
      final request = RateRequest(
        provider: FxProvider.bct,
        base: Currency.of('EUR'),
        quotes: [Currency.of('TND')],
        from: _d('2026-12-08'),
        to: _d('2026-12-22'),
      );
      for (final rate in [
        '1e1000000',
        '1e30',
        '1e-30',
        '1${'0' * 5000}',
        '0.${'3' * 5000}',
      ]) {
        expect(
          () => readRates(
            request,
            '[{"date":"2026-12-18","base":"EUR","quote":"TND","rate":$rate}]',
          ),
          throwsFormatException,
        );
      }
    });

    test('carries each currency forward by itself', () {
      final rows = readRates(
        _ask('EUR', ['USD', 'CHF'], provider: FxProvider.ecb),
        _answer([
          ('2026-12-17', 'EUR', 'CHF', '0.93'),
          ('2026-12-18', 'EUR', 'USD', '1.07'),
        ]),
      );
      final carried = rows.where((row) => row.isCarriedForward).single;
      expect(carried.rate.quote.code, 'CHF');
      expect(carried.day, _d('2026-12-18'));
    });
  });

  group('what is asked', () {
    Set<Currency> currencies(String codes) => {
      for (final code in codes.split(' ')) Currency.of(code),
    };

    List<RateRequest> plan(
      String codes, {
      List<HeldRates> held = const [],
      String since = '2026-12-15',
      DateTime? now,
    }) => ratesToAsk(
      inUse: currencies(codes),
      held: held,
      since: _d(since),
      // A Tuesday evening.
      now: now ?? DateTime.utc(2026, 12, 22, 18),
      today: _d('2026-12-22'),
    );

    test('one currency needs no rate', () {
      expect(plan('EUR'), isEmpty);
      expect(plan('TND'), isEmpty);
    });

    // Copied from docs/research/07a-tnd-mechanics.md: the interbank table of
    // the Tunisian bank (§3.1) and the reference file of the European one of
    // 2026-10-30 (§3.4).
    test('each bank is asked for the currencies it quotes, no more, no '
        'less', () {
      expect(
        euroRates,
        'USD JPY CZK DKK GBP HUF PLN RON SEK CHF ISK NOK TRY AUD BRL CAD CNY '
                'HKD IDR ILS INR KRW MXN MYR NZD PHP SGD THB ZAR'
            .split(' ')
            .toSet(),
      );
      expect(
        dinarRates,
        'DZD SAR CAD DKK USD GBP JPY MAD NOK SEK CHF KWD AED EUR LYD MRU BHD '
                'QAR CNY OMR'
            .split(' ')
            .toSet(),
      );
    });

    test('one unit of the foreign currency in dinars, one euro in the '
        'others, never the opposite', () {
      final asked = plan('EUR TND USD GBP');
      expect(
        asked.map((r) => '$r'),
        unorderedEquals([
          'bct EUR>TND 2026-12-05..2026-12-22',
          'bct GBP>TND 2026-12-05..2026-12-22',
          'bct USD>TND 2026-12-05..2026-12-22',
          'ecb EUR>GBP,USD 2026-12-05..2026-12-22',
        ]),
      );
    });

    test('a currency no central bank of ours publishes is asked alone, so '
        'that one refusal costs one currency', () {
      expect(
        plan('EUR XAF MAD').map((r) => '$r'),
        unorderedEquals([
          'blend EUR>MAD 2026-12-05..2026-12-22',
          'blend EUR>XAF 2026-12-05..2026-12-22',
        ]),
      );
    });

    test('every pair in use gets a rate from what is asked', () {
      const all = 'EUR TND USD GBP JPY MAD XAF LYD RUB';
      final codes = all.split(' ');
      for (final from in codes) {
        for (final to in codes) {
          if (from == to) continue;
          final rates = [
            for (final request in plan('$from $to'))
              for (final quote in request.quotes)
                FxRate(
                  base: request.base,
                  quote: quote,
                  value: Decimal.parse('2'),
                  day: _d('2026-12-18'),
                  provider: request.provider,
                ),
          ];
          expect(
            selectRate(
              from: Currency.of(from),
              to: Currency.of(to),
              rates: rates,
              day: _d('2026-12-22'),
            ),
            isNotNull,
            reason: '$from to $to',
          );
        }
      }
    });

    HeldRates held(
      DateTime fetchedAt, {
      String oldest = '2026-12-04',
      String newest = '2026-12-18',
      FxProvider provider = FxProvider.bct,
      String base = 'EUR',
      String quote = 'TND',
    }) => HeldRates(
      provider: provider,
      base: Currency.of(base),
      quote: Currency.of(quote),
      oldest: _d(oldest),
      newest: _d(newest),
      fetchedAt: fetchedAt,
    );

    test('once a day, after the hour of publication', () {
      List<RateRequest> at(DateTime now, DateTime fetched) => plan(
        'EUR USD',
        held: [held(fetched, provider: FxProvider.ecb, quote: 'USD')],
        now: now,
      );
      final tuesdayNoon = DateTime.utc(2026, 12, 22, 12);
      final tuesdayEvening = DateTime.utc(2026, 12, 22, 18);
      final mondayEvening = DateTime.utc(2026, 12, 21, 18);
      final mondayNoon = DateTime.utc(2026, 12, 21, 12);
      expect(at(tuesdayNoon, mondayEvening), isEmpty);
      expect(at(tuesdayNoon, mondayNoon), hasLength(1));
      expect(at(tuesdayEvening, tuesdayNoon), hasLength(1));
      expect(at(tuesdayEvening, tuesdayEvening), isEmpty);
      // Nothing is published at the week-end.
      final friday = DateTime.utc(2026, 12, 18, 17);
      expect(at(DateTime.utc(2026, 12, 20, 20), friday), isEmpty);
      expect(at(DateTime.utc(2026, 12, 21, 9), friday), isEmpty);
      expect(at(DateTime.utc(2026, 12, 21, 17), friday), hasLength(1));
    });

    test('from four in the afternoon on', () {
      final hour = DateTime.utc(2026, 12, 22, 16);
      expect(
        lastPublication(hour.subtract(const Duration(minutes: 1))),
        DateTime.utc(2026, 12, 21, 16),
      );
      expect(lastPublication(hour), hour);
    });

    test('again for a pair, whatever is held of another one or from another '
        'source', () {
      final evening = DateTime.utc(2026, 12, 22, 17);
      final asked = plan(
        'EUR TND USD GBP',
        held: [
          held(evening, provider: FxProvider.blend),
          held(evening, base: 'USD'),
          held(evening, provider: FxProvider.ecb, quote: 'GBP'),
        ],
      );
      expect(
        asked.map((r) => '$r'),
        unorderedEquals([
          'bct EUR>TND 2026-12-05..2026-12-22',
          'bct GBP>TND 2026-12-05..2026-12-22',
          'ecb EUR>USD 2026-12-05..2026-12-22',
        ]),
      );
    });

    test('from a week before the last one held, for tables that come late', () {
      final asked = plan('EUR TND', held: [held(DateTime.utc(2026, 12, 18))]);
      expect('${asked.single}', 'bct EUR>TND 2026-12-11..2026-12-22');
    });

    test('a blend is asked again for a month: its past can change', () {
      final asked = plan(
        'EUR AED',
        held: [
          held(
            DateTime.utc(2026, 12, 18),
            provider: FxProvider.blend,
            quote: 'AED',
          ),
        ],
      );
      expect('${asked.single}', 'blend EUR>AED 2026-11-17..2026-12-22');
    });

    test('for a day to come nothing later than today is asked', () {
      expect(
        '${plan('EUR TND', since: '2027-01-20').single}',
        'bct EUR>TND 2026-12-12..2026-12-22',
      );
    });

    test('not again for days before the first table there is', () {
      final evening = DateTime.utc(2026, 12, 22, 17);
      expect(
        plan(
          'EUR TND',
          since: '1998-03-02',
          held: [held(evening, oldest: '2004-12-23')],
        ),
        isEmpty,
      );
    });

    test('the first day held is not asked again', () {
      final evening = DateTime.utc(2026, 12, 22, 17);
      expect(
        plan('EUR TND', held: [held(evening, oldest: '2026-12-15')]),
        isEmpty,
      );
    });

    test('older days are asked at once, ten days early', () {
      final asked = plan(
        'EUR TND',
        since: '2025-03-20',
        held: [held(DateTime.utc(2026, 12, 22, 17))],
      );
      expect('${asked.single}', 'bct EUR>TND 2025-03-10..2026-12-22');
    });
  });

  group('a rate the user typed', () {
    FxRate typed(String value, String day) => FxRate(
      base: Currency.of('EUR'),
      quote: Currency.of('TND'),
      value: Decimal.parse(value),
      day: _d(day),
      provider: FxProvider.user,
    );

    test('fills a gap', () {
      final used = convert(
        _m(100, 'EUR'),
        Currency.of('TND'),
        rates: [typed('3.4', '2026-12-18')],
        day: _d('2026-12-20'),
      ) as Converted;
      expect(used.money, _m(3400, 'TND'));
      expect(used.rate!.provider, FxProvider.user);
      expect(used.rate!.ageInDays, 2);
    });

    test('and only a gap', () {
      final published = FxRate(
        base: Currency.of('EUR'),
        quote: Currency.of('TND'),
        value: Decimal.parse('3.3'),
        day: _d('2026-12-16'),
        provider: FxProvider.bct,
      );
      final used = convert(
        _m(100, 'EUR'),
        Currency.of('TND'),
        rates: [typed('3.4', '2026-12-18'), published],
        day: _d('2026-12-20'),
      ) as Converted;
      expect(used.money, _m(3300, 'TND'));
    });
  });

  test('a yardstick made of two rates is kept, and never converts', () {
    final rates = [
      for (final (quote, value) in [('USD', '1.2'), ('JPY', '180')])
        FxRate(
          base: Currency.of('EUR'),
          quote: Currency.of(quote),
          value: Decimal.parse(value),
          day: _d('2026-12-18'),
          provider: FxProvider.ecb,
        ),
    ];
    final (dollar, yen) = (Currency.of('USD'), Currency.of('JPY'));
    final day = _d('2026-12-18');
    final found = selectRate(from: dollar, to: yen, rates: rates, day: day)!;
    final kept = FxRate.derived(found, from: dollar, to: yen);
    expect(kept.value, Decimal.parse('150'));
    expect(kept.kind, RateKind.derived);
    expect(selectRate(from: dollar, to: yen, rates: [kept], day: day), isNull);
    final cost = costOfTransfer(
      sent: _m(1000, 'USD'),
      received: _m(1450, 'JPY'),
      reference: kept,
      day: day,
    ) as KnownCost;
    expect(cost.amount, _m(50, 'JPY'));
    expect(cost.rate.isDerived, isTrue);
  });

  test('a yardstick kept on one day is not the rate of the next ones', () {
    FxRate euro(String quote, String value, FxProvider provider) => FxRate(
      base: Currency.of('EUR'),
      quote: Currency.of(quote),
      value: Decimal.parse(value),
      day: _d('2026-12-18'),
      provider: provider,
    );
    final (dollar, franc) = (Currency.of('USD'), Currency.of('XAF'));
    final day = _d('2026-12-18');
    final found = selectRate(
      from: dollar,
      to: franc,
      rates: [
        euro('USD', '1.2', FxProvider.ecb),
        euro('XAF', '655.957', FxProvider.blend),
      ],
      day: day,
    )!;
    final kept = FxRate.derived(found, from: dollar, to: franc);
    expect(selectRate(from: dollar, to: franc, rates: [kept], day: day), null);
  });
}
