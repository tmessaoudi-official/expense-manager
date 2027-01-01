import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');
final Day _day = Day(2027, 1, 10);

Money _e(int minor) => Money(minor, _eur);

PayingAccount _bank(
  String id, {
  bool mustBeUsed = false,
  int? fee,
  int? balance = 100000,
  AccountType type = .current,
}) => PayingAccount(
  id: id,
  type: type,
  spent: _e(0),
  balance: balance == null ? null : _e(balance),
  mustBeUsed: mustBeUsed,
  fee: fee == null ? null : _e(fee),
);

/// 25,00 a day, never on a Sunday when [isClosed].
PayingAccount _meals({
  Day? until,
  bool hasPaidSuch = true,
  bool isClosed = false,
  bool hasRest = false,
  int? balance = 4000,
  int spent = 0,
}) => PayingAccount(
  id: 'meals',
  type: .card,
  spent: _e(spent),
  balance: balance == null ? null : _e(balance),
  limits: AccountLimits(
    dayMostMinor: 2500,
    closedWeekdays: {if (isClosed) DateTime.sunday},
    beyond: hasRest ? .rest : .stop,
    restAccountId: hasRest ? 'bank' : null,
  ),
  hasRest: hasRest,
  untils: [if (until != null) (until: until, left: _e(4000))],
  hasPaidSuch: hasPaidSuch,
);

PayingAccount _gift(int balance, {required bool hasPaidSuch}) => PayingAccount(
  id: 'gift',
  type: .card,
  spent: _e(0),
  balance: _e(balance),
  limits: const AccountLimits(beyond: .stop, onlyAt: 'Un magasin'),
  hasPaidSuch: hasPaidSuch,
);

String _said(PayReason reason) => switch (reason) {
  LostAfter(:final left, :final until) => 'lost ${left.minor} $until',
  MustBeUsed(:final fee) => 'use ${fee?.minor}',
  PaysThatDay(:final left) => 'pays ${left.minor}',
  WorksOnlyAt(:final place) => 'at $place',
  PaysNothing(:final reason) => 'nothing ${reason.name}',
  NeverPaidSuch() => 'never',
  PaysLess(:final pays) => 'short ${pays.minor}',
};

/// Their order, with a star when the first one has a reason to be it.
String _of(List<PayingAccount> accounts, {Day? day, Day? today, int? amount}) {
  final all = whichCard(
    accounts,
    day: day ?? _day,
    today: today ?? _day,
    amount: amount == null ? null : _e(amount),
  );
  return [
    for (final one in all)
      '${one.isFirst && one == all.first ? '*' : ''}${one.id}',
  ].join(' ');
}

List<String> _why(
  List<PayingAccount> accounts,
  String id, {
  int? amount,
  Day? today,
}) => [
  for (final one in whichCard(
    accounts,
    day: _day,
    today: today ?? _day,
    amount: amount == null ? null : _e(amount),
  ))
    if (one.id == id) ...one.reasons.map(_said),
];

void main() {
  final until = Day(2027, 2, 28);

  test('eng_040_v_1', () {
    final all = [_bank('bank'), _meals(until: until)];
    expect(_of(all), '*meals bank');
    expect(_why(all, 'meals'), ['lost 4000 2027-02-28', 'pays 2500']);
  });

  test('eng_040_v_2', () {
    final all = [_meals(until: until, hasPaidSuch: false), _bank('bank')];
    expect(_of(all), 'bank meals');
    expect(_why(all, 'meals').last, 'never');
  });

  test('eng_040_v_3', () {
    final all = [_bank('one'), _bank('two', mustBeUsed: true, fee: 900)];
    expect(_of(all), '*two one');
    expect(_why(all, 'two'), ['use 900']);
  });

  test('eng_040_v_4', () {
    expect(
      _of([
        _bank('who', mustBeUsed: true),
        _bank('three', mustBeUsed: true, fee: 300),
        _bank('nine', mustBeUsed: true, fee: 900),
      ]),
      '*nine three who',
    );
  });

  test('eng_040_v_5', () {
    // The 10th is a Sunday.
    final all = [_meals(until: until, isClosed: true), _bank('bank')];
    expect(_of(all), 'bank meals');
    expect(_why(all, 'meals').first, 'nothing weekday');
  });

  test('eng_040_v_6', () {
    expect(_of([_bank('one'), _bank('two', fee: 900)]), 'one two');
  });

  test('eng_040_v_7', () {
    final all = [_gift(0, hasPaidSuch: true), _bank('bank')];
    expect(_of(all), 'bank gift');
    expect(_why(all, 'gift'), ['nothing balance', 'at Un magasin']);
  });

  test('eng_040_v_8', () {
    expect(_of([_gift(3000, hasPaidSuch: false), _bank('b')]), 'b gift');
    expect(_of([_bank('b'), _gift(3000, hasPaidSuch: true)]), '*gift b');
  });

  test('eng_040_v_9', () {
    expect(_of([_bank('bank'), _meals()]), '*meals bank');
  });

  test('eng_040_v_10', () {
    final all = [_bank('one'), _bank('two', mustBeUsed: true, fee: 900)];
    expect(_of(all, day: Day(2026, 12, 31)), 'one two');
  });

  test('eng_040_v_11', () {
    String two(int? balance, [int? amount]) => _of([
      _bank('two', mustBeUsed: true, fee: 900, balance: balance),
      _bank('one'),
    ], amount: amount);
    expect(two(0), 'one two');
    expect(two(500, 6000), 'one two');
    expect(two(null, 6000), '*two one');
  });

  test('eng_040_v_12', () {
    expect(_of([_meals(), _bank('bank')], amount: 3200), 'bank meals');
    expect(_why([_meals()], 'meals', amount: 3200), ['short 2500']);
    expect(
      _of([_bank('bank'), _meals(hasRest: true)], amount: 3200),
      '*meals bank',
    );
  });

  test('what a day already took counts', () {
    final all = [_meals(spent: 2500), _bank('bank')];
    expect(_of(all), 'bank meals');
    expect(_why(all, 'meals'), ['nothing dayMost']);
    expect(_why([_meals(spent: 1000)], 'meals'), ['pays 1500']);
  });

  test('a card without limits can be below zero', () {
    final card = _bank('card', type: .card, balance: -5000, mustBeUsed: true);
    expect(_of([_bank('bank'), card], amount: 6000), '*card bank');
  });

  test('a last day that is passed, or far, is no reason to hurry', () {
    for (final (until, isSoon) in [
      (Day(2027, 1, 9), false),
      (Day(2027, 1, 10), true),
      (Day(2027, 3, 11), true),
      (Day(2027, 3, 12), false),
    ]) {
      final why = _why([_meals(until: until)], 'meals');
      expect(why.length, isSoon ? 2 : 1, reason: '$until');
    }
  });

  test('money that has passed since the purchase is no reason', () {
    final meals = _meals(until: Day(2027, 1, 20));
    for (final (today, isSoon) in [
      (Day(2027, 1, 20), true),
      (Day(2027, 1, 21), false),
    ]) {
      final why = _why([meals], 'meals', today: today);
      expect(why.length, isSoon ? 2 : 1, reason: '$today');
    }
  });

  test('the nearest last day comes first, before a card to use', () {
    PayingAccount wallet(String id, Day until) => PayingAccount(
      id: id,
      type: .wallet,
      spent: _e(0),
      balance: _e(1000),
      untils: [(until: until, left: _e(1000))],
    );
    expect(
      _of([
        _bank('bank', mustBeUsed: true, fee: 900),
        wallet('march', Day(2027, 3, 1)),
        wallet('january', Day(2027, 1, 31)),
      ]),
      '*january march bank',
    );
  });
}
