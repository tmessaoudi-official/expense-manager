import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency eur = Currency.of('EUR');
final Currency tnd = Currency.of('TND');
final Currency jpy = Currency.of('JPY');

/// Presses [keys]: digits, "," for the point and "<" to erase.
TypedAmount press(String keys, Currency currency) =>
    keys.split('').fold(const TypedAmount(), (amount, key) {
      return switch (key) {
        ',' => amount.point(currency),
        '<' => amount.erase(),
        _ => amount.digit(int.parse(key), currency),
      };
    });

void main() {
  test('each currency has its own decimals on the keypad', () {
    expect(press('14,567', eur).money(eur), Money(1456, eur));
    expect(press('14,5678', tnd).money(tnd), Money(14567, tnd));
    expect(press('14,5', jpy).money(jpy), Money(145, jpy));
  });

  test('every state while typing is an amount', () {
    expect(press('', eur).money(eur), Money(0, eur));
    expect(press(',', eur).money(eur), Money(0, eur));
    expect(press(',5', eur).money(eur), Money(50, eur));
    expect(press('0005', eur).money(eur), Money(500, eur));
    expect(press('12,,5', eur).money(eur), Money(1250, eur));
    expect(press('12,5<<<<<<', eur).isEmpty, isTrue);
    expect(press('1234567890123456', eur).money(eur).minor, 12345678901200);
  });

  test('it is shown as typed, the way the language writes numbers', () {
    expect(press('1234,5', eur).written('fr-FR', eur), '1\u202f234,5');
    expect(press('1234,', tnd).written('fr-TN', tnd), '1\u202f234,');
    expect(press('1234,50', eur).written('en-GB', eur), '1,234.50');
    expect(press('', eur).written('fr-FR', eur), '0');
    expect(CurrencyFormat.of('fr-FR', eur).around('4,'), '4,\u00a0€');
    expect(CurrencyFormat.of('en-GB', eur).around('4.'), '€4.');
    expect(CurrencyFormat.of('en-GB', tnd).around('4.'), 'TND\u00a04.');
  });

  test('it knows whether it was there before anyone typed', () {
    final kept = TypedAmount.of(Money(1450, eur));
    expect(kept.isKept, isTrue);
    expect(TypedAmount.read(kept.saved).isKept, isTrue);
    expect(kept.erase().isKept, isFalse);
    expect(kept.digit(1, tnd).isKept, isFalse);
    expect(TypedAmount.of(Money(14, jpy)).point(eur).isKept, isFalse);
    expect(press('14', eur).isKept, isFalse);
    expect(const TypedAmount().isKept, isFalse);
    expect(TypedAmount.read('').isKept, isFalse);
  });

  test('a saved amount comes back as keys', () {
    for (final (minor, currency, keys) in [
      (-1450, eur, '14,50'),
      (1400, eur, '14'),
      (5, eur, '0,05'),
      (100500, tnd, '100,500'),
      (145, jpy, '145'),
    ]) {
      final amount = TypedAmount.of(Money(minor, currency));
      expect(amount, press(keys, currency));
      expect(amount.money(currency).minor, minor.abs());
      expect(TypedAmount.read(amount.saved), amount);
    }
    expect(TypedAmount.read('1e5'), const TypedAmount());
  });

  test('a change of currency drops the decimals it does not have', () {
    final typed = press('1,234', tnd);
    expect(typed.money(eur), Money(123, eur));
    expect(typed.money(jpy), Money(1, jpy));
  });

  test('another currency keeps only the decimals it has', () {
    final typed = TypedAmount.read('14.569');
    String fitted(TypedAmount typed, String code) =>
        typed.fitted(Currency.of(code)).saved;
    expect(fitted(typed, 'TND'), '14.569');
    expect(fitted(typed, 'EUR'), '14.56');
    expect(fitted(typed, 'JPY'), '14');
    expect(fitted(TypedAmount.read('14.5'), 'EUR'), '14.5');
    expect(fitted(TypedAmount.read('14.'), 'JPY'), '14');
    expect(fitted(TypedAmount.read('14'), 'JPY'), '14');
  });

  test('a usual amount goes when a digit is typed', () {
    final usual = TypedAmount.guess(Money(231450, eur));
    expect((usual.money(eur), usual.isKept), (Money(231450, eur), true));
    expect(usual.digit(9, eur).digit(8, eur).money(eur), Money(9800, eur));
    expect(usual.point(eur).digit(5, eur).money(eur), Money(50, eur));
    // Or it is corrected from its end.
    final less = usual.erase();
    expect(less.money(eur), Money(231450, eur));
    expect(less.digit(7, eur).money(eur), Money(231457, eur));
  });

  test('categories are offered by payee first, then by use', () {
    Payment to(String? payee, String category) => Payment(
      accountId: 'a',
      day: Day(2026, 3, 1),
      amount: Money(-1, eur),
      payee: payee,
      splits: [Split(amount: Money(-1, eur), categoryId: category)],
    );
    final recent = [
      to('Café', 'coffee'),
      to(null, 'food'),
      to(null, 'food'),
      to('Marché', 'gone'),
      to('Marché', 'gifts'),
      to(null, 'fuel'),
    ];
    List<String> offered({String? payee, String? usual}) => quickCategories(
      recent: recent,
      among: {'coffee', 'food', 'gifts', 'fuel', 'rent'},
      payee: payee,
      usual: usual,
    );
    expect(offered(), ['food', 'coffee', 'gifts']);
    expect(offered(payee: 'marche'), ['gifts', 'food', 'coffee']);
    expect(offered(payee: 'marche', usual: 'rent'), ['rent', 'gifts', 'food']);
    expect(offered(usual: 'gone'), ['food', 'coffee', 'gifts']);
    expect(quickCategories(recent: [], among: {'food'}), isEmpty);
  });

  test('what came from another app is not offered when it is not learned', () {
    Payment bought(String category, int day, EntrySource source) => Payment(
      accountId: 'a',
      day: Day(2026, 3, day),
      amount: Money(-1, eur),
      payee: 'Café',
      source: source,
      splits: [Split(amount: Money(-1, eur), categoryId: category)],
    );
    List<String> offered(Day? since) => quickCategories(
      recent: [
        bought('coffee', 1, .migration),
        bought('coffee', 2, .migration),
        bought('food', 5, .migration),
        bought('gifts', 1, .manual),
      ],
      among: {'coffee', 'food', 'gifts'},
      payee: 'cafe',
      since: since,
    );
    expect(offered(null), ['coffee', 'food', 'gifts']);
    expect(offered(Day(2026, 3, 5)), ['food', 'gifts']);
    expect(offered(Day(9999, 12, 31)), ['gifts']);
  });
}
