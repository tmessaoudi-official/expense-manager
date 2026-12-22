import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency eur = Currency.of('EUR');
final Currency tnd = Currency.of('TND');
final day = Day(2026, 3, 3);

Payment payment(int minor, List<Split> splits) => Payment(
  accountId: 'a',
  day: day,
  amount: Money(minor, eur),
  splits: splits,
);
Split part(int minor, [Currency? currency]) =>
    Split(amount: Money(minor, currency ?? eur));

Transfer transfer({String to = 'b', int sent = 100, Money? received}) =>
    Transfer(
      fromId: 'a',
      toId: to,
      day: day,
      sent: Money(sent, eur),
      received: received ?? Money(sent, eur),
    );

void main() {
  test('what is left to assign is the amount less its parts', () {
    final entry = payment(-3000, [part(-2000), part(-900)]);
    expect(entry.leftToAssign, Money(-100, eur));
    expect(entry.problems, {EntryProblem.splitsDoNotAddUp});
    expect(payment(-3000, [part(-2000), part(-1000)]).problems, isEmpty);
  });

  test('a payment needs a part, all on its own side and currency', () {
    expect(payment(-3000, const []).problems, {EntryProblem.splitsDoNotAddUp});
    expect(payment(0, const []).problems, {
      EntryProblem.nothing,
      EntryProblem.splitsDoNotAddUp,
    });
    expect(payment(-3000, [part(-4000), part(1000)]).problems, {
      EntryProblem.splitOnTheOtherSide,
    });
    expect(payment(-3000, [part(-3000, tnd)]).problems, {
      EntryProblem.mixedCurrencies,
    });
  });

  test('an amount no one can have is refused, before any sum is made', () {
    const most = 1000000000000000;
    expect(payment(most, [part(most)]).problems, isEmpty);
    for (final entry in [
      payment(most + 1, [part(most + 1)]),
      payment(-9223372036854775807, const []),
      payment(5, [part(9223372036854775807), part(9223372036854775807)]),
      transfer(sent: most + 1),
    ]) {
      expect(entry.problems, {EntryProblem.tooLarge});
    }
  });

  test('three equal parts add up exactly', () {
    final parts = Money(-1000, eur).split(3);
    expect(parts.map((part) => part.minor), [-334, -333, -333]);
    expect(
      payment(-1000, [for (final part in parts) Split(amount: part)]).problems,
      isEmpty,
    );
  });

  test('a transfer moves one amount between two accounts', () {
    expect(transfer().problems, isEmpty);
    expect(transfer(to: 'a').problems, {EntryProblem.sameAccount});
    expect(transfer(sent: 0).problems, {EntryProblem.nothing});
    expect(transfer(sent: -5).problems, {EntryProblem.nothing});
    expect(transfer(received: Money(99, eur)).problems, {
      EntryProblem.unequalLegs,
    });
    expect(transfer(received: Money(340, tnd)).problems, isEmpty);
    expect(transfer(received: Money(0, tnd)).problems, {EntryProblem.nothing});
  });

  test('a row is history when it is recorded over 14 days late', () {
    expect(isHistory(day, recordedOn: day.addDays(14)), isFalse);
    expect(isHistory(day, recordedOn: day.addDays(15)), isTrue);
    expect(isHistory(day, recordedOn: day.addDays(-3)), isFalse);
  });

  group('the starting categories', () {
    test('are those of docs/spec/02-data-model.md §12.1', () {
      const groups = startingCategories;
      expect(groups.map((group) => group.key), [
        'housing',
        'food',
        'transport',
        'health',
        'phone_and_internet',
        'family', //
        'personal', 'leisure', 'money', 'other', 'income', 'transfer',
      ]);
      expect(groups.expand((group) => group.categories), hasLength(45));
      expect(
        [
          for (final group in groups)
            for (final category in group.categories)
              if (category.system != null) category.key,
        ],
        [
          'money.fx_and_fees',
          'other.untracked_cash',
          'other.uncategorised',
          'transfer.transfer',
        ],
      );
      expect(
        groups
            .where((group) => group.nature == CategoryNature.discretionary)
            .map((group) => group.key),
        ['leisure'],
      );
    });

    test('have a key and a name of their own in both languages', () {
      final all = [
        for (final group in startingCategories) ...[group, ...group.categories],
      ];
      expect({for (final item in all) item.key}, hasLength(all.length));
      for (final group in startingCategories) {
        for (final category in group.categories) {
          expect(category.key, startsWith('${group.key}.'));
        }
      }
      for (final language in ['fr', 'en']) {
        expect(
          {for (final item in all) startingCategoryName(item.key, language)},
          hasLength(all.length - 1),
          reason: 'only the group and the category "transfer" share a name',
        );
      }
      expect(startingCategoryName('food.groceries', 'fr'), 'Courses');
      expect(startingCategoryName('food.groceries', 'ar'), 'Groceries');
      expect(startingCategoryName('gone', 'fr'), isNull);
    });
  });

  test('names are compared without case, accents or extra spaces', () {
    expect(foldName('  Crèmerie   du PORT '), foldName('cremerie du port'));
    expect(foldName('Œuvres'), foldName('oeuvres'));
    for (final (one, other) in [
      ('ٱلسلام', 'السلام'),
      ('Cafe\u200f', '\u2067Cafe\u2069'),
      ('Καφές', 'ΚΑΦΕΣ'),
      ('Ёлка', 'елка'),
    ]) {
      expect(foldName(one), foldName(other), reason: '$one and $other');
    }
    expect(foldName('مقهى'), isNot(foldName('مطعم')));
    for (final (one, other) in [
      ('Škoda', 'SKODA'),
      ('Kraków', 'krakow'),
      ('Łódź', 'lodz'),
      ('Sūq', 'suq'),
      ('Ştefan', 'stefan'),
      ('Trường', 'truong'),
      ('مُحَمَّد', 'محمد'),
      ('أحمد', 'احمد'),
      ('L’Île', "l'ile"),
      // One letter, or a letter and its accent.
      ('S\u030Coda', '\u0160oda'),
      ('\u0627\u0654', '\u0623'),
    ]) {
      expect(foldName(one), foldName(other), reason: '$one and $other');
    }
  });
}
