import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/insights.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');
final _today = Day(2026, 12, 22);

void main() {
  Transfer moved(int received, {List<Fee> fees = const []}) => Transfer(
    fromId: 'bank',
    toId: 'tunis',
    day: _today,
    sent: Money(10000, _eur),
    received: Money(received, _tnd),
    reference: FxRate(
      base: _eur,
      quote: _tnd,
      value: Decimal.parse('3.3'),
      day: _today,
      provider: .ecb,
    ),
    fees: fees,
  );

  test('conversions are told when they cost something, and a fee that waits or '
      'is estimated is a cost nobody knows', () {
    expect(conversionsOf([]), isNull);
    // At the reference, and better than it.
    expect(conversionsOf([moved(330000)]), isNull);
    expect(conversionsOf([moved(331000)]), isNull);
    final told = conversionsOf([moved(329000)])!;
    expect(told.cost.costs, [Money(1000, _tnd)]);
    expect((told.cost.known, told.cost.unknown), (1, 0));
    final waiting = moved(
      329000,
      fees: [
        Fee(
          accountId: 'bank',
          amount: Money.zero(_eur),
          read: Money.zero(_eur),
        ),
      ],
    );
    expect(conversionsOf([waiting]), isNull);
    final both = conversionsOf([moved(329000), waiting])!;
    expect((both.cost.known, both.cost.unknown), (1, 1));
    final guessed = moved(
      329000,
      fees: [
        Fee(accountId: 'bank', amount: Money(90, _eur), isEstimated: true),
      ],
    );
    final all = conversionsOf([moved(329000), guessed])!;
    expect((all.cost.known, all.cost.unknown), (1, 1));
    expect(all.cost.costs, [Money(1000, _tnd)]);
  });

  test('entries without a category stay away until ten more came', () {
    bool isAway(int count, Set<String> seen) =>
        UncategorisedInsight(count).isAmong(seen);
    expect(isAway(12, {}), isFalse);
    expect(isAway(12, {'uncategorised|12'}), isTrue);
    expect(isAway(21, {'uncategorised|12'}), isTrue);
    expect(isAway(22, {'uncategorised|12'}), isFalse);
    expect(isAway(15, {'uncategorised|12', 'uncategorised|11'}), isTrue);
  });

  test('cash waits thirty days for its count', () {
    UncountedInsight? of(int days, {AccountType type = .cash, int? counted}) =>
        UncountedInsight.among(
          AccountBalance(
            balance: Money(4000, _eur),
            account: Account(
              id: 'purse',
              name: 'Tirelire',
              type: type,
              country: 'FR',
              opening: Money(4000, _eur),
              openingDay: _today.addDays(-days),
            ),
            count: counted == null
                ? null
                : (day: _today.addDays(-counted), counted: Money(4000, _eur)),
          ),
          today: _today,
        );
    expect(of(29), isNull);
    expect(of(30)!.since, _today.addDays(-30));
    expect(of(30, type: .current), isNull);
    expect(of(90, counted: 29), isNull);
    expect(of(90, counted: 30)!.since, _today.addDays(-30));
  });
}
