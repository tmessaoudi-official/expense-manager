import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// Was it worth it, and is it used (`ENG-036`).
Bought _bought(
  String id,
  int minor, {
  Day? day,
  String currency = 'EUR',
  bool isAnswered = false,
}) => (
  id: id,
  day: day ?? Day(2026, 12, 16),
  cost: Money(minor, Currency.of(currency)),
  isAnswered: isAnswered,
);

/// A Monday.
final _monday = Day(2026, 12, 21);

List<String> _asked(List<Bought> all) => [
  for (final one in worthAsking(all, weekStart: _monday)) one.id,
];

const _november = Month(2026, 11);
const _october = Month(2026, 10);
const _never = Use.level(UseLevel.never);
const _often = Use.level(UseLevel.often);

void main() {
  // Twenty whole units of its own currency.
  test('eng_036_v_1', () {
    expect(
      _asked([
        _bought('small', 1999),
        _bought('enough', 2000),
        _bought('dinars', 20000, currency: 'TND'),
        _bought('few dinars', 19999, currency: 'TND'),
        _bought('yen', 20, currency: 'JPY'),
      ]),
      ['dinars', 'enough', 'yen'],
    );
  });

  // The week before, from Monday to Sunday.
  test('eng_036_v_2', () {
    expect(
      _asked([
        _bought('sunday before', 9000, day: Day(2026, 12, 13)),
        _bought('monday', 3000, day: Day(2026, 12, 14)),
        _bought('sunday', 4000, day: Day(2026, 12, 20)),
        _bought('today', 9000, day: Day(2026, 12, 21)),
      ]),
      ['sunday', 'monday'],
    );
  });

  // Five at most, the largest first.
  test('eng_036_v_3', () {
    expect(_asked([for (var i = 1; i <= 7; i++) _bought('$i', 2000 + i)]), [
      '7',
      '6',
      '5',
      '4',
      '3',
    ]);
  });

  // What was answered keeps its place.
  test('eng_036_v_4', () {
    expect(
      _asked([
        for (var i = 1; i <= 5; i++)
          _bought('$i', 2000 + i, isAnswered: i <= 4),
        _bought('typed later', 9000),
      ]),
      ['typed later', '4', '3', '2', '1'],
    );
    // Something came back of it since.
    expect(_asked([_bought('cheaper now', 500, isAnswered: true)]), [
      'cheaper now',
    ]);
  });

  // A month it ran in, from the 15th at the latest.
  test('eng_036_v_5', () {
    bool usable(Day from, [Day? to]) =>
        wasUsable(_november, startedOn: from, endedOn: to);
    expect(monthAsked(Day(2026, 12, 1)), _november);
    expect(monthAsked(Day(2026, 12, 31)), _november);
    expect(usable(Day(2026, 11, 15)), isTrue);
    expect(usable(Day(2026, 11, 16)), isFalse);
    expect(usable(Day(2026, 1, 5), Day(2026, 11, 30)), isTrue);
    expect(usable(Day(2026, 1, 5), Day(2026, 11, 29)), isFalse);
  });

  test('a subscription runs before its first date when it renews', () {
    final typed = Day(2026, 12, 10);
    Day from(Day first, Recurrence recurrence, {bool isTrial = false}) =>
        usableFrom(
          first: first,
          recurrence: recurrence,
          recordedOn: typed,
          isTrial: isTrial,
        );
    const monthly = Monthly(day: 5);
    expect(from(Day(2026, 10, 5), monthly), Day(2026, 10, 5));
    // The month that ends on 5 January began on 5 December.
    expect(from(Day(2027, 1, 5), monthly), typed);
    expect(from(Day(2027, 2, 5), monthly), Day(2027, 2, 5));
    expect(from(Day(2027, 1, 5), monthly, isTrial: true), Day(2027, 1, 5));
    expect(from(Day(2027, 6, 1), const Yearly(month: 6, day: 1)), typed);
    expect(
      from(Day(2027, 12, 31), const Yearly(month: 12, day: lastDayOfMonth)),
      Day(2027, 12, 31),
    );
    expect(
      from(Day(2027, 3, 31), const Monthly(day: lastDayOfMonth, every: 3)),
      Day(2027, 3, 31),
    );
    final weekly = Weekly(weekdays: const [DateTime.tuesday], every: 2);
    expect(from(Day(2026, 12, 22), weekly), typed);
    expect(from(Day(2026, 12, 29), weekly), Day(2026, 12, 29));
    expect(from(Day(2026, 12, 11), const Once()), Day(2026, 12, 11));
  });

  // What one time cost.
  test('one that begins again is not used in between, and one whose date only '
      'moved is', () {
    Terms from(Day day, Day anchor) => Terms(
      from: day,
      anchor: anchor,
      recurrence: Monthly(day: anchor.day),
      price: Money(999, Currency.of('EUR')),
      payeeId: 'gym',
      accountId: 'bank',
    );
    final first = from(Day(2026, 1, 5), Day(2026, 1, 5));
    Day since(Month month, List<Terms> terms) =>
        usableSince(terms, month: month, recordedOn: Day(2026, 1, 5));
    final again = [first, from(Day(2026, 7, 5), Day(2027, 1, 10))];
    expect(since(const Month(2026, 6), again), Day(2026, 1, 5));
    for (final month in const [Month(2026, 11), Month(2027, 1)]) {
      expect(since(month, again), Day(2027, 1, 10));
    }
    // A price changed since: it is still the same run.
    final later = [...again, from(Day(2027, 3, 10), Day(2027, 3, 10))];
    expect(since(const Month(2027, 4), later), Day(2027, 1, 10));
    // The payment of 5 July was moved to the 20th.
    final moved = [first, from(Day(2026, 7, 5), Day(2026, 7, 20))];
    expect(since(const Month(2026, 7), moved), Day(2026, 1, 5));
  });

  test('eng_036_v_6', () {
    final month = Money(1349, Currency.of('EUR'));
    expect(const Use.times(4).costEach(month), Money(337, Currency.of('EUR')));
    expect(const Use.times(0).costEach(month), isNull);
    expect(_often.costEach(month), isNull);
  });

  // Never, two months in a row.
  test('eng_036_v_7', () {
    final both = {_october: _never, _november: const Use.times(0)};
    expect(unusedFor(both, asked: _november), (
      first: _october,
      last: _november,
    ));
    // The month after is not answered yet; then nobody answers any more.
    expect(unusedFor(both, asked: _november.next), isNotNull);
    expect(unusedFor(both, asked: _november.plus(2)), isNull);
    expect(unusedFor({_november: _never}, asked: _november), isNull);
    expect(
      unusedFor({_october: _never, _november: _often}, asked: _november),
      isNull,
    );
    expect(
      unusedFor({
        const Month(2026, 9): _never,
        _november: _never,
      }, asked: _november),
      isNull,
    );
    expect(
      unusedFor({...both, _november.next: _often}, asked: _november.next),
      isNull,
    );
  });
}
