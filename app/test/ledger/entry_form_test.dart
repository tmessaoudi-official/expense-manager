import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';

final Currency eur = Currency.of('EUR');
final Currency tnd = Currency.of('TND');
final today = Day(2026, 3, 3);
final now = DateTime.utc(2026, 3, 3, 12);

Account account(String id, Currency currency) => Account(
  id: id,
  name: id,
  type: AccountType.current,
  country: 'FR',
  opening: Money(0, currency),
  openingDay: today,
);
final Map<String, Account> accounts = {
  'courant': account('courant', eur),
  'livret': account('livret', eur),
  'dinars': account('dinars', tnd),
};

TypedAmount typed(int minor, [Currency? currency]) =>
    TypedAmount.of(Money(minor, currency ?? eur));

void main() {
  Entry entryOf(EntryForm form) =>
      form.toEntry(accounts, now: now, today: today);

  test('an expense leaves the account, an income arrives', () {
    final form = EntryForm(
      kind: EntryKind.expense,
      amount: typed(1450),
      accountId: 'courant',
      categoryId: 'food',
      payee: 'Marché',
    );
    expect(form.gap(accounts), isNull);
    final spent = entryOf(form) as Payment;
    expect(
      (spent.amount.minor, spent.day, spent.occurredAt),
      (-1450, today, now),
    );
    expect(spent.problems, isEmpty);
    expect(spent.splits.single.source, CategorySource.user);
    final refund = entryOf(form.copyWith(kind: EntryKind.income)) as Payment;
    expect(
      (refund.amount.minor, refund.splits.single.amount.minor),
      (1450, 1450),
    );
    // Typed the day after: the hour is not known.
    final late = form.copyWith(day: () => today.addDays(-1));
    expect((entryOf(late) as Payment).occurredAt, isNull);
  });

  test('says what is missing, one thing at a time', () {
    var form = const EntryForm(kind: EntryKind.expense);
    expect(form.gap(accounts), FormGap.account);
    form = form.copyWith(accountId: 'courant');
    expect(form.gap(accounts), FormGap.amount);
    form = form.copyWith(amount: typed(1000));
    expect(form.gap(accounts), isNull);
    form = form.copyWith(parts: [FormPart(amount: typed(900))]);
    expect(form.gap(accounts), FormGap.parts);
    expect(form.leftToAssign(eur), Money(100, eur));
    form = form.copyWith(kind: EntryKind.transfer);
    expect(form.gap(accounts), FormGap.destination);
    for (final wrong in ['courant', 'dinars', 'gone']) {
      expect(
        form.copyWith(toAccountId: wrong).gap(accounts),
        FormGap.destination,
      );
    }
    form = form.copyWith(toAccountId: 'livret');
    expect(form.gap(accounts), isNull);
    final moved = entryOf(form) as Transfer;
    expect(
      (moved.fromId, moved.toId, moved.sent.minor),
      ('courant', 'livret', 1000),
    );
  });

  test('a changed entry keeps what the form does not show', () {
    final before = Payment(
      id: 'x',
      accountId: 'courant',
      day: Day(2026, 1, 5),
      amount: Money(-1000, eur),
      splits: [
        Split(
          amount: Money(-1000, eur),
          categoryId: 'food',
          memo: 'pain',
          source: CategorySource.learned,
        ),
      ],
      payee: 'Boulangerie',
      rawText: 'CB BOUL',
      occurredAt: DateTime.utc(2026, 1, 5, 8),
      status: EntryStatus.cleared,
      source: EntrySource.import,
      note: 'n',
      tags: const {'t'},
    );
    final form = EntryForm.of(before);
    final same = entryOf(form) as Payment;
    expect(
      (same.id, same.day, same.amount, same.rawText, same.occurredAt),
      ('x', before.day, before.amount, 'CB BOUL', before.occurredAt),
    );
    expect(
      (same.status, same.source, same.note),
      (EntryStatus.cleared, EntrySource.import, 'n'),
    );
    expect(same.splits.single.memo, 'pain');
    expect(same.splits.single.source, CategorySource.learned);
    final changed =
        entryOf(form.copyWith(categoryId: () => 'gifts')) as Payment;
    expect(changed.splits.single.source, CategorySource.user);
    final again = entryOf(form.duplicate()) as Payment;
    expect((again.id, again.day, again.rawText), (null, today, null));
    expect(
      (again.status, again.source),
      (EntryStatus.pending, EntrySource.manual),
    );
  });

  test('a category filled in from the payee says so, until it is picked', () {
    final form = EntryForm(
      kind: EntryKind.expense,
      amount: typed(5),
      accountId: 'courant',
    ).copyWith(categoryId: () => 'food', isGuess: true);
    CategorySource source(EntryForm form) =>
        (entryOf(form) as Payment).splits.single.source;
    expect(source(form), CategorySource.payeeDefault);
    expect(source(form.copyWith(payee: 'x')), CategorySource.payeeDefault);
    expect(
      source(form.copyWith(categoryId: () => 'food')),
      CategorySource.user,
    );
  });

  test('a divided purchase keeps its parts', () {
    final form = EntryForm.of(
      Payment(
        id: 'x',
        accountId: 'courant',
        day: today,
        amount: Money(-1000, eur),
        splits: [
          Split(amount: Money(-600, eur), categoryId: 'food', memo: 'a'),
          Split(amount: Money(-400, eur)),
        ],
      ),
    );
    final entry = entryOf(form) as Payment;
    expect(
      [for (final s in entry.splits) (s.amount.minor, s.categoryId, s.memo)],
      [(-600, 'food', 'a'), (-400, null, null)],
    );
  });

  test('a draft comes back whole, and a broken one is ignored', () {
    final form = EntryForm(
      kind: EntryKind.transfer,
      amount: typed(14567, tnd),
      accountId: 'dinars',
      toAccountId: 'livret',
      categoryId: 'food',
      parts: [FormPart(amount: typed(5), categoryId: 'c')],
      payee: 'Un "nom"',
      day: Day(2026, 2, 28),
      note: 'ligne\nligne',
      tags: const {'a', 'b'},
    );
    final back = EntryForm.read(form.toDraft(today: today), today: today)!;
    expect(back.toDraft(today: today), form.toDraft(today: today));
    expect((back.day, back.amount), (form.day, form.amount));
    expect(back.tags, form.tags);
    for (final broken in [null, '', '{', '[]', '{"kind":"x"}']) {
      expect(EntryForm.read(broken, today: today), isNull);
    }
    expect(const EntryForm(kind: EntryKind.income).isEmpty, isTrue);
    expect(form.isEmpty, isFalse);
  });

  test('a draft keeps the day it was typed on', () {
    const form = EntryForm(kind: EntryKind.expense, payee: 'x');
    final draft = form.toDraft(today: today);
    expect(EntryForm.read(draft, today: today)!.day, isNull);
    expect(EntryForm.read(draft, today: today.addDays(3))!.day, today);
  });

  test('the hour goes with the day', () {
    final before = Payment(
      id: 'x',
      accountId: 'courant',
      day: today,
      amount: Money(-5, eur),
      splits: [Split(amount: Money(-5, eur))],
      occurredAt: now,
    );
    final form = EntryForm.of(before);
    expect((entryOf(form) as Payment).occurredAt, now);
    final moved = form.copyWith(day: () => today.addDays(-9));
    expect((entryOf(moved) as Payment).occurredAt, isNull);
  });

  test('a part filled in from the payee says so too', () {
    final form = EntryForm(
      kind: EntryKind.expense,
      amount: typed(500),
      accountId: 'courant',
      parts: [
        FormPart(amount: typed(300), categoryId: 'food', isGuess: true),
        FormPart(amount: typed(200)).withCategory('gifts'),
      ],
    );
    expect((entryOf(form) as Payment).splits.map((split) => split.source), [
      CategorySource.payeeDefault,
      CategorySource.user,
    ]);
    final back = EntryForm.read(form.toDraft(today: today), today: today)!;
    expect(back.parts.first.isGuess, isTrue);
  });

  test('another account keeps only the decimals it has', () {
    final form = EntryForm(
      kind: EntryKind.expense,
      amount: typed(14569, tnd),
      accountId: 'dinars',
      parts: [FormPart(amount: typed(14569, tnd))],
    ).withAccount(accounts['courant']!);
    expect((form.amount.saved, form.accountId), ('14.56', 'courant'));
    expect(form.parts.single.amount.saved, '14.56');
  });
}
