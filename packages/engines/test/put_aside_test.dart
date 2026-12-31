import 'package:engines/engines.dart';
import 'package:test/test.dart';

void main() {
  final eur = Currency.of('EUR');
  final tnd = Currency.of('TND');

  PutAside? of(Money price, String due, {String today = '2026-12-22'}) =>
      PutAside.of(price, due: Day.parse(due), today: Day.parse(today));

  test('each month until the one before it is due', () {
    final it = of(Money(12000, eur), '2027-04-05')!;
    expect(it.first, Day.parse('2027-01-05'));
    expect(it.times, 3);
    expect(it.each, Money(4000, eur));
  });

  test('what does not divide is rounded up, never short', () {
    for (final (minor, each) in [(10000, 3334), (10001, 3334), (9999, 3333)]) {
      final it = of(Money(minor, eur), '2027-04-05')!;
      expect(it.each.minor, each);
      expect(it.each.share(it.times, 1) >= Money(minor, eur), isTrue);
    }
    expect(of(Money(100000, tnd), '2027-04-05')!.each, Money(33334, tnd));
  });

  test('today counts when it is the day of the month', () {
    final it = of(Money(12000, eur), '2027-02-22')!;
    expect(it.first, Day.parse('2026-12-22'));
    expect(it.times, 2);
  });

  test('the end of a month holds in a short one', () {
    final it = of(Money(12000, eur), '2027-05-31', today: '2027-02-10')!;
    expect(it.first, Day.parse('2027-02-28'));
    // The 28th of February, March, April and May.
    expect(it.times, 4);
  });

  test('nothing to spread when it is due soon', () {
    expect(of(Money(12000, eur), '2027-01-30'), isNull);
    expect(of(Money(12000, eur), '2026-12-22'), isNull);
  });
}
