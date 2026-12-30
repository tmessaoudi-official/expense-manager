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
}) => pocketFlows(
  [(dates: dates, isSure: isSure)],
  codeOf: (id) => _codes[id],
  // Two for one, whatever they are.
  convert: (price, code) =>
      hasRates ? Money(price.minor * 2, Currency.of(code)) : null,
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
}
