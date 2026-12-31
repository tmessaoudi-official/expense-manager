import 'package:engines/engines.dart';
import 'package:test/test.dart';

import 'foresight.dart';

final Currency _usd = Currency.of('USD');
Money _dollars(int minor) => Money(minor, _usd);

/// The accounts whose money can be spent. The savings are not there.
const _codes = {'bank': 'EUR', 'cash': 'EUR', 'dinars': 'TND'};

Map<String, List<PocketFlow>> _flows(
  List<DueDate> dates, {
  bool isSure = false,
  bool hasRates = true,
  Set<Day> estimated = const {},
}) => pocketFlows(
  [(id: 'series', dates: dates, isSure: isSure)],
  codeOf: (id) => _codes[id],
  // Two for one, whatever they are.
  convert: (price, code) =>
      hasRates ? Money(price.minor * 2, Currency.of(code)) : null,
  today: today,
  estimated: {for (final day in estimated) ('series', day)},
);

/// What the planned dates do to each pocket (`ENG-009` rules 2, 3 and 9).
void main() {
  final day = ahead(3);

  test('a bill leaves, and what was paid does not leave again', () {
    final flows = _flows([
      date(ahead(-30), euros(900), paid: euros(900)),
      date(day, euros(900)),
    ]);
    final one = flows['EUR']!.single;
    expect((one.kind, one.day), (FlowKind.out, day));
    expect((one.amount, one.isEstimate), (euros(900), false));
  });

  test('an income is counted on when the user says so', () {
    final one = date(day, euros(900), isIncome: true);
    expect(_flows([one])['EUR']!.single.kind, FlowKind.otherIncome);
    expect(
      _flows([one], isSure: true)['EUR']!.single.kind,
      FlowKind.sureIncome,
    );
  });

  test('a move inside a pocket changes nothing of it', () {
    expect(_flows([date(day, euros(900), to: 'cash')]), isEmpty);
  });

  test('money put aside leaves, and money taken from there comes', () {
    expect(
      _flows([date(day, euros(900), to: 'savings')])['EUR']!.single.kind,
      FlowKind.out,
    );
    final back = date(day, euros(900), account: 'savings', to: 'bank');
    expect(_flows([back])['EUR']!.single.kind, FlowKind.moveIn);
  });

  test('a move between two pockets is in both', () {
    final flows = _flows([date(day, euros(900), to: 'dinars')]);
    expect(flows['EUR']!.single.amount, euros(900));
    final there = flows['TND']!.single;
    expect((there.kind, there.isEstimate), (FlowKind.moveIn, true));
    expect(there.amount, Money(1800, Currency.of('TND')));
  });

  test('a bill of the savings is not of the pocket', () {
    expect(_flows([date(day, euros(900), account: 'savings')]), isEmpty);
  });

  test('a price from elsewhere: what the account gave, then a rate', () {
    final open = date(day, _dollars(1000));
    final paid = date(ahead(-30), _dollars(1000), paid: euros(920));
    PocketFlow one(List<DueDate> dates, {bool hasRates = true}) =>
        _flows(dates, hasRates: hasRates)['EUR']!.single;
    expect(one([paid, open]).amount, euros(920));
    expect(one([paid, open]).isEstimate, isTrue);
    // A price that does not vary has nothing worse, whatever the rate.
    expect(one([paid, open]).counted, euros(920));
    expect(one([paid, open]).careful, isNull);
    // It was another price.
    final cheaper = date(ahead(-30), _dollars(500), paid: euros(460));
    expect(one([cheaper, open]).amount, euros(2000));
    expect(one([open]).amount, euros(2000));
    expect(one([open], hasRates: false).amount, isNull);
  });

  test('a price that varies is about right', () {
    final flows = _flows([date(day, euros(900), isVariable: true)]);
    expect(flows['EUR']!.single.isEstimate, isTrue);
  });

  group('an amount that varies', () {
    PocketFlow one(
      DueDate date, {
      bool hasRates = true,
      bool isEstimated = false,
    }) => _flows(
      [date],
      isSure: true,
      hasRates: hasRates,
      estimated: {if (isEstimated) date.day},
    )['EUR']!.single;

    test('is counted with care when it leaves', () {
      final flow = one(date(day, euros(8000), careful: euros(12000)));
      expect((flow.amount, flow.counted), (euros(8000), euros(12000)));
      final plain = one(date(day, euros(8000), isVariable: true));
      expect(plain.counted, euros(8000));
    });

    test('is counted with care in another currency too', () {
      final flow = one(date(day, _dollars(8000), careful: _dollars(12000)));
      expect((flow.amount, flow.counted), (euros(16000), euros(24000)));
      final unknown = one(
        date(day, _dollars(8000), careful: _dollars(12000)),
        hasRates: false,
      );
      expect((unknown.amount, unknown.counted), (null, null));
    });

    test('is never counted for less than what it took the last time', () {
      final flow = _flows([
        date(ahead(-30), _dollars(1000), isVariable: true, paid: euros(3000)),
        date(day, _dollars(1000), careful: _dollars(1200)),
      ])['EUR']!.single;
      expect((flow.amount, flow.counted), (euros(3000), euros(3000)));
    });

    test('comes in on its day with the least that it can be', () {
      final paid = date(
        ahead(-1),
        euros(9000),
        isIncome: true,
        careful: euros(7000),
      );
      final flow = one(paid, isEstimated: true);
      expect((flow.kind, flow.isEstimate), (FlowKind.toCheck, true));
      expect((flow.amount, flow.counted), (euros(9000), euros(7000)));
      // One that is to come, too: the bills after it may rest on it.
      final later = one(paid);
      expect((later.kind, later.counted), (FlowKind.sureIncome, euros(7000)));
      expect(later.amount, euros(9000));
    });
  });

  group('an entry of a day to come', () {
    List<(FlowKind, Money?)> flows(
      Money? amount, {
      String account = 'bank',
      String? other,
      int? otherOn,
      bool isOut = false,
      bool isIncome = false,
    }) => [
      for (final one
          in pocketFlows(
                const [],
                codeOf: (id) => _codes[id],
                convert: (_, _) => null,
                today: today,
                ahead: [
                  (
                    id: 'entry',
                    day: ahead(3),
                    accountId: account,
                    other: other,
                    otherDay: switch (otherOn) {
                      final days? => ahead(days),
                      null => other == null ? null : ahead(3),
                    },
                    amount: amount,
                    isOut: isOut,
                    isIncome: isIncome,
                  ),
                ],
              )['EUR'] ??
              const <PocketFlow>[])
        (one.kind, one.amount),
    ];

    test('leaves, or is counted on', () {
      expect(flows(euros(-900), isOut: true), [(FlowKind.out, euros(900))]);
      expect(flows(euros(900), isIncome: true), [
        (FlowKind.sureIncome, euros(900)),
      ]);
    });

    test('that has no rate yet is told without its amount', () {
      expect(flows(null, isOut: true), [(FlowKind.out, null)]);
    });

    test('moves money between pockets, and not inside one', () {
      expect(flows(euros(900), other: 'savings'), [
        (FlowKind.moveIn, euros(900)),
      ]);
      expect(flows(euros(-900), other: 'cash', isOut: true), isEmpty);
      expect(flows(euros(-900), other: 'dinars', isOut: true), hasLength(1));
      // It left before today, and no balance holds it.
      expect(flows(euros(900), other: 'cash', otherOn: 0), [
        (FlowKind.moveIn, euros(900)),
      ]);
    });

    test('is on its way inside a pocket between two days to come', () {
      expect(flows(euros(-900), other: 'cash', otherOn: 5, isOut: true), [
        (FlowKind.moveOut, euros(900)),
      ]);
      expect(flows(euros(900), other: 'cash', otherOn: 1), [
        (FlowKind.moveIn, euros(900)),
      ]);
    });

    test('leaves when the balance holds it at the other end already', () {
      for (final days in [0, -2]) {
        expect(flows(euros(-900), other: 'cash', otherOn: days, isOut: true), [
          (FlowKind.out, euros(900)),
        ]);
      }
    });

    test('of money that is not to be spent is in no pocket', () {
      expect(flows(euros(-900), account: 'savings', isOut: true), isEmpty);
    });
  });
}
