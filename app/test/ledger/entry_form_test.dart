import 'dart:convert';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ledger/events.dart';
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

  test('the country of a purchase is kept, changed and drafted (CUR-006)', () {
    final form = EntryForm(
      kind: EntryKind.expense,
      amount: typed(1450),
      accountId: 'courant',
      country: 'TN',
    );
    final spent = entryOf(form) as Payment;
    expect(spent.country, 'TN');
    expect(EntryForm.of(spent).country, 'TN');
    expect(form.duplicate().country, 'TN');
    expect(form.withAccount(accounts['dinars']!).country, 'TN');
    final back = EntryForm.read(form.toDraft(today: today), today: today)!;
    expect(back.country, 'TN');
    expect(form.copyWith(country: () => null).country, isNull);
    // A draft of the version before has none.
    expect(
      (entryOf(form.copyWith(country: () => null)) as Payment).country,
      isNull,
    );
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
    for (final wrong in ['courant', 'gone']) {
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

  group('money of one place (LED-015)', () {
    final june = Day(2026, 6, 30);
    final all = {
      ...accounts,
      'amazon': Account(
        id: 'amazon',
        name: 'Amazon',
        type: AccountType.wallet,
        country: 'FR',
        opening: Money(0, eur),
        openingDay: today,
        limits: const AccountLimits(beyond: BeyondLimit.stop, onlyAt: 'Amazon'),
      ),
    };
    Entry write(EntryForm form) => form.toEntry(all, now: now, today: today);
    final card = EntryForm(
      kind: EntryKind.transfer,
      amount: typed(3800),
      accountId: 'courant',
      toAccountId: 'amazon',
      expiresOn: june,
    );
    Payment? gain(EntryForm form) =>
        form.gainEntry(all, today: today, note: 'Remise', categoryId: 'other');

    test('what arrives has a last day, where it is limited', () {
      expect(write(card).expiresOn, june);
      expect(EntryForm.of(write(card)).expiresOn, june);
      expect(write(card.copyWith(toAccountId: 'livret')).expiresOn, isNull);
      final given = EntryForm(
        kind: EntryKind.income,
        amount: typed(4000),
        accountId: 'amazon',
        expiresOn: june,
      );
      expect(write(given).expiresOn, june);
      expect(given.duplicate().expiresOn, isNull);
      final draft = given.toDraft(today: today);
      expect(EntryForm.read(draft, today: today)!.expiresOn, june);
      // An account whose limits were turned off keeps what was saved.
      final plain = Payment(
        id: 'x',
        accountId: 'courant',
        day: today,
        amount: Money(4000, eur),
        splits: [Split(amount: Money(4000, eur))],
        expiresOn: june,
      );
      expect(write(EntryForm.of(plain)).expiresOn, june);
      // It can still be another day, or none.
      final later = june.addDays(31);
      final moved = EntryForm.of(plain).copyWith(expiresOn: () => later);
      expect(moved.hasLastDayOn(all['courant']), isTrue);
      expect(write(moved).expiresOn, later);
      final none = EntryForm.of(plain).copyWith(expiresOn: () => null);
      expect(none.hasLastDayOn(all['courant']), isTrue);
      expect(write(none).expiresOn, isNull);
      // It does not follow what moves to another one.
      final kept = Payment(
        id: 'y',
        accountId: 'amazon',
        day: today,
        amount: Money(4000, eur),
        splits: [Split(amount: Money(4000, eur))],
        expiresOn: june,
      );
      expect(
        write(EntryForm.of(kept).copyWith(accountId: 'courant')).expiresOn,
        isNull,
      );
      final turned = EntryForm.of(
        Transfer(
          id: 'z',
          fromId: 'courant',
          toId: 'amazon',
          day: today,
          sent: Money(3800, eur),
          received: Money(3800, eur),
          expiresOn: june,
        ),
      ).copyWith(accountId: 'amazon', toAccountId: 'courant');
      expect(write(turned).expiresOn, isNull);
    });

    group('by the rule of the account', () {
      final next = Day(2027, 2, 28);
      final ruled = {
        ...accounts,
        'smile': Account(
          id: 'smile',
          name: 'Smile',
          type: AccountType.card,
          country: 'FR',
          opening: Money(0, eur),
          openingDay: today,
          limits: const AccountLimits(
            beyond: BeyondLimit.stop,
            expiry: ExpiresAfter(1, .year),
          ),
        ),
        'resto': Account(
          id: 'resto',
          name: 'Resto',
          type: AccountType.card,
          country: 'FR',
          opening: Money(0, eur),
          openingDay: today,
          limits: const AccountLimits(
            beyond: BeyondLimit.stop,
            onlyAt: 'Resto',
            expiry: ExpiresEachYear(month: 2, day: 31, yearsAfter: 1),
          ),
        ),
      };
      Day? until(EntryForm form) =>
          form.toEntry(ruled, now: now, today: today).expiresOn;
      Payment income({required Day day, Day? expiresOn, int minor = 4000}) =>
          Payment(
            id: 'x',
            accountId: 'resto',
            day: day,
            amount: Money(minor, eur),
            splits: [Split(amount: Money(minor, eur))],
            expiresOn: expiresOn,
          );
      final given = EntryForm(
        kind: EntryKind.income,
        amount: typed(4000),
        accountId: 'resto',
      );

      test('it follows the day of what is new', () {
        expect(until(given), next);
        expect(
          until(given.copyWith(day: () => Day(2025, 12, 20))),
          Day(2026, 2, 28),
        );
        expect(until(given.copyWith(accountId: 'courant')), isNull);
      });

      test('what the user said stays, none too', () {
        final june = Day(2026, 6, 30);
        final said = given.copyWith(expiresOn: () => june);
        expect(until(said.copyWith(day: () => Day(2025, 12, 20))), june);
        final none = given.copyWith(expiresOn: () => null);
        expect(until(none.copyWith(note: 'x')), isNull);
        final draft = none.toDraft(today: today);
        expect(until(EntryForm.read(draft, today: today)!), isNull);
        final untold = given.toDraft(today: today);
        expect(until(EntryForm.read(untold, today: today)!), next);
      });

      test('a transfer counts from the day it arrives', () {
        final saved = EntryForm.of(
          Transfer(
            id: 'z',
            fromId: 'courant',
            toId: 'resto',
            day: Day(2025, 12, 31),
            arrivalDay: Day(2026, 1, 2),
            sent: Money(3800, eur),
            received: Money(3800, eur),
            expiresOn: next,
          ),
        );
        expect(until(saved), next);
        // One that arrived before it left keeps its day too, until the user
        // changes the day it left.
        final sooner = Day(2025, 12, 30);
        final arrived = EntryForm.of(
          Transfer(
            id: 'z',
            fromId: 'courant',
            toId: 'resto',
            day: Day(2025, 12, 31),
            arrivalDay: sooner,
            sent: Money(3800, eur),
            received: Money(3800, eur),
          ),
        );
        Day? arrivalOf(EntryForm form) => (form.toEntry(
          ruled,
          now: DateTime(2026),
          today: today,
        ) as Transfer).arrivalDay;
        expect(arrivalOf(arrived.copyWith(note: 'x')), sooner);
        final again = arrived.copyWith(day: () => Day(2026, 1, 3));
        expect(arrivalOf(again), isNull);
        // It left another day, and arrived the same one.
        final early = Day(2025, 12, 30);
        expect(until(saved.copyWith(day: () => early)), next);
        final moved = EntryForm(
          kind: EntryKind.transfer,
          amount: typed(3800),
          accountId: 'courant',
          toAccountId: 'resto',
        );
        expect(until(moved), next);
        final gained = moved.copyWith(other: typed(4000));
        expect(
          gained
              .gainEntry(ruled, today: today, note: 'x', categoryId: 'other')
              ?.expiresOn,
          until(gained),
        );
      });

      test('a saved one follows only a day that the rule gave', () {
        final march = Day(2026, 3, 1);
        final before = Day(2025, 12, 20);
        Day? moved(Day? was) => until(
          EntryForm.of(income(day: march, expiresOn: was))
              .copyWith(day: () => before),
        );
        expect(moved(next), Day(2026, 2, 28));
        expect(moved(Day(2027, 3, 31)), Day(2027, 3, 31));
        expect(moved(null), isNull);
        // One that has passed is what the question is about.
        final passed = Day(2026, 2, 28);
        expect(
          until(
            EntryForm.of(income(day: before, expiresOn: passed))
                .copyWith(day: () => march),
          ),
          passed,
        );
      });

      test('one that moves to another account keeps what the user said', () {
        Day? moved(Day? was, [String to = 'smile']) => until(
          EntryForm.of(income(day: today, expiresOn: was))
              .copyWith(accountId: to),
        );
        final march = Day(2027, 3, 31);
        expect(moved(march), march);
        // One of the rule of before gives way to the rule of now.
        expect(moved(next), Day(today.year + 1, today.month, today.day));
        expect(moved(null), Day(today.year + 1, today.month, today.day));
        expect(moved(march, 'courant'), isNull);
      });

      test('a transfer that was an income keeps what the user said', () {
        final june = Day(2026, 6, 30);
        final said = given.copyWith(expiresOn: () => june);
        final transfer = said.copyWith(kind: EntryKind.transfer);
        expect(until(transfer.copyWith(kind: EntryKind.income)), june);
        final none = given.copyWith(expiresOn: () => null);
        expect(
          until(
            none
                .copyWith(kind: EntryKind.transfer)
                .copyWith(kind: EntryKind.income),
          ),
          isNull,
        );
      });

      test('a purchase that becomes an income follows it', () {
        final turned = EntryForm.of(income(day: today, minor: -4000))
            .copyWith(kind: EntryKind.income);
        expect(until(turned), next);
      });
    });

    test('an expense names one of its own account only', () {
      final off = EntryForm(
        kind: EntryKind.expense,
        amount: typed(1200),
        accountId: 'amazon',
        expiresOn: june,
      );
      expect(write(off).expiresOn, june);
      expect(off.copyWith(note: 'Perdu').expiresOn, june);
      expect(off.copyWith(accountId: 'courant').expiresOn, isNull);
      expect(off.copyWith(kind: EntryKind.income).expiresOn, isNull);
    });

    test('a look at the other way forgets no last day', () {
      for (final kind in [EntryKind.expense, EntryKind.income]) {
        final other = kind == EntryKind.income
            ? EntryKind.expense
            : EntryKind.income;
        final form = EntryForm(
          kind: kind,
          amount: typed(1200),
          accountId: 'amazon',
        ).copyWith(expiresOn: () => june);
        final looked = form.copyWith(kind: other);
        expect(looked.expiresOn, isNull);
        expect(looked.isLastDayChosen, isFalse);
        final back = looked.copyWith(kind: kind);
        expect((back.expiresOn, back.isLastDayChosen), (june, true));
        // It was about the account that was left.
        final moved = looked.copyWith(accountId: 'courant');
        expect(moved.copyWith(kind: kind).expiresOn, isNull);
      }
    });

    test('a card bought for less than it holds gives the difference', () {
      expect(card.gainOn(all['courant']!, all['amazon']), Money(0, eur));
      expect(gain(card), isNull);
      final better = card.copyWith(other: typed(4000));
      expect(better.gap(all), isNull);
      final moved = write(better) as Transfer;
      expect((moved.sent.minor, moved.received.minor), (3800, 3800));
      final gained = gain(better)!;
      expect(
        (gained.accountId, gained.amount.minor, gained.expiresOn, gained.note),
        ('amazon', 200, june, 'Remise'),
      );
      expect(gained.splits.single.categoryId, 'other');
      expect(gained.problems, isEmpty);
      expect(card.copyWith(other: typed(3600)).gap(all), FormGap.less);
      // Nothing of it once the money goes elsewhere, or once it is saved.
      expect(gain(better.copyWith(toAccountId: 'livret')), isNull);
      expect(gain(EntryForm.of(moved)), isNull);
    });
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

  group('a category that the app found', () {
    const pharmacy = Proposal(
      categoryId: 'pharmacy',
      source: CategorySource.starter,
      confidence: 5000,
      words: {'PHARMACIE'},
    );
    final form =
        EntryForm(
          kind: EntryKind.expense,
          amount: typed(500),
          accountId: 'courant',
        ).copyWith(
          categoryId: () => pharmacy.categoryId,
          isGuess: true,
          proposal: () => pharmacy,
        );
    Split splitOf(EntryForm form) => (entryOf(form) as Payment).splits.single;
    EntryForm drafted(EntryForm form) =>
        EntryForm.read(form.toDraft(today: today), today: today)!;

    test('says why, and is not confirmed by saving it', () {
      for (final one in [form, drafted(form), form.duplicate()]) {
        final split = splitOf(one);
        expect(split.categoryId, 'pharmacy');
        expect(split.source, CategorySource.starter);
        expect(split.confidence, 5000);
        expect(split.evidence, {'PHARMACIE'});
        expect(split.isConfirmed, isFalse);
      }
    });

    test('is confirmed once it is picked', () {
      final picked = form.copyWith(categoryId: () => 'pharmacy');
      for (final one in [picked, drafted(picked)]) {
        final split = splitOf(one);
        expect(split.source, CategorySource.starter);
        expect(split.isConfirmed, isTrue);
      }
      // The copy is the user's own choice: nothing was found for it.
      final copy = splitOf(picked.duplicate());
      expect(copy.source, CategorySource.user);
      expect((copy.isConfirmed, copy.proposedId), (false, null));
    });

    test('is remembered when another one is picked, or none', () {
      final other = splitOf(form.copyWith(categoryId: () => 'pets'));
      expect(other.source, CategorySource.user);
      expect((other.proposedId, other.confidence), ('pharmacy', null));
      expect(other.isConfirmed, isFalse);
      final none = splitOf(form.copyWith(categoryId: () => null));
      expect(none.source, CategorySource.none);
      expect(none.proposedId, 'pharmacy');
    });

    test('is the choice of the user when they go back to it', () {
      final saved = EntryForm.of(
        Payment(
          id: 'saved',
          accountId: 'courant',
          day: today,
          amount: Money(-500, eur),
          splits: [
            Split(
              amount: Money(-500, eur),
              categoryId: 'bakery',
              source: CategorySource.starter,
              evidence: const {'BOULANGERIE'},
            ),
          ],
        ),
      );
      expect(saved.why.words, {'BOULANGERIE'});
      // Another name was typed, and it said something else.
      final other = saved.copyWith(
        categoryId: () => 'pharmacy',
        isGuess: true,
        proposal: () => pharmacy,
      );
      expect(other.why.words, {'PHARMACIE'});
      final back = other.copyWith(categoryId: () => 'bakery');
      expect(back.why.source, CategorySource.user);
      final split = splitOf(back);
      expect(split.source, CategorySource.user);
      expect(split.proposedId, 'pharmacy');
    });

    test('goes with the first part when the purchase is divided', () {
      final first = FormPart(
        amount: typed(300),
        categoryId: form.categoryId,
        isGuess: form.isGuess,
        proposal: form.proposal,
      );
      final divided = form.withParts([
        first,
        FormPart(amount: typed(200)).withCategory('gifts'),
      ]);
      for (final one in [divided, drafted(divided)]) {
        final [found, picked] = (entryOf(one) as Payment).splits;
        expect(found.source, CategorySource.starter);
        expect(
          (found.isConfirmed, found.evidence.single),
          (false, 'PHARMACIE'),
        );
        expect((picked.source, picked.proposedId), (CategorySource.user, null));
      }
      final picked = divided.withParts([
        first.withCategory('pharmacy').withAmount(typed(500)),
      ]);
      expect(splitOf(picked).isConfirmed, isTrue);
    });

    test('is not for money that goes the other way', () {
      EntryForm flipped(EntryForm form) => form.withKind(
        EntryKind.income,
        incomeCategories: const {'salary'},
        account: accounts['courant']!,
      );
      final back = flipped(form);
      expect((back.categoryId, back.isGuess), (null, false));
      expect(back.proposal, isNull);
      final parts = form.withParts([
        FormPart(
          amount: typed(300),
          categoryId: 'pharmacy',
          isGuess: true,
          proposal: pharmacy,
        ),
        FormPart(amount: typed(200)).withCategory('gifts'),
      ]);
      expect(
        [for (final part in flipped(parts).parts) part.categoryId],
        [null, 'gifts'],
      );
      // One that was picked is the category of a refund.
      final picked = flipped(form.copyWith(categoryId: () => 'pharmacy'));
      expect(picked.categoryId, 'pharmacy');
      // The kind that is on already changes nothing.
      final same = form.withKind(
        EntryKind.expense,
        incomeCategories: const {},
        account: accounts['courant']!,
      );
      expect((same.isGuess, same.proposal), (true, pharmacy));
    });

    test('is forgotten with a category that is gone', () {
      final other = form.copyWith(categoryId: () => 'pets');
      expect(splitOf(other.withOnly({'pets'})).proposedId, isNull);
      final gone = form.withOnly({'pets'});
      expect((gone.isGuess, gone.proposal), (false, null));
      expect(splitOf(gone).categoryId, isNull);
    });

    test('still waits when the entry is opened again', () {
      Payment saved({
        CategorySource source = CategorySource.starter,
        bool isConfirmed = false,
      }) => Payment(
        id: 'x',
        accountId: 'courant',
        day: today,
        amount: Money(-500, eur),
        splits: [
          Split(
            amount: Money(-500, eur),
            categoryId: 'pharmacy',
            source: source,
            confidence: 5000,
            evidence: const {'PHARMACIE'},
            isConfirmed: isConfirmed,
          ),
        ],
      );
      final again = EntryForm.of(saved());
      expect(again.isGuess, isTrue);
      expect(splitOf(again.copyWith(note: 'x')).isConfirmed, isFalse);
      expect(
        splitOf(again.copyWith(categoryId: () => 'pharmacy')).isConfirmed,
        isTrue,
      );
      final agreed = EntryForm.of(saved(isConfirmed: true));
      expect(agreed.isGuess, isFalse);
      expect(splitOf(agreed).isConfirmed, isTrue);
      expect(splitOf(agreed).source, CategorySource.starter);
      // What needs no word of the user is no guess.
      for (final source in [CategorySource.user, CategorySource.rule]) {
        final own = EntryForm.of(saved(source: source));
        expect(own.isGuess, isFalse);
        expect((splitOf(own).source, own.proposal), (source, null));
      }
    });

    test('is not in the draft of an older app, which opens', () {
      const draft =
          '{"kind":"expense","amount":"5","account":"courant","to":null,'
          '"category":"food","guess":true,"parts":[["3","food",true]],'
          '"payee":"x","day":null,"on":"2026-03-03","note":"","tags":[]}';
      final back = EntryForm.read(draft, today: today)!;
      expect((back.isGuess, back.proposal), (true, null));
      expect(back.parts.single.isGuess, isTrue);
    });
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

  group('two currencies:', () {
    final usd = Currency.of('USD');
    final rates = [
      FxRate(
        id: 'bct',
        base: eur,
        quote: tnd,
        value: Decimal.parse('3.3353'),
        day: Day(2026, 3, 2),
        provider: FxProvider.bct,
      ),
      FxRate(
        id: 'ecb',
        base: eur,
        quote: usd,
        value: Decimal.parse('1.1'),
        day: Day(2026, 3, 2),
        provider: FxProvider.ecb,
      ),
    ];
    Entry saved(EntryForm form, {List<FxRate>? known}) =>
        form.toEntry(accounts, now: now, today: today, rates: known ?? rates);
    final exchange = EntryForm(
      kind: EntryKind.transfer,
      amount: typed(10000),
      accountId: 'courant',
      toAccountId: 'dinars',
      other: typed(330000, tnd),
      fee: typed(250),
      method: ' au guichet ',
    );
    final abroad = EntryForm(
      kind: EntryKind.expense,
      amount: typed(5500, usd),
      currency: usd,
      accountId: 'courant',
      categoryId: 'food',
    );

    test('a transfer needs what arrived, never a rate', () {
      expect(
        exchange.copyWith(other: const TypedAmount()).gap(accounts),
        FormGap.other,
      );
      expect(exchange.gap(accounts), isNull);
      final moved = saved(exchange, known: const []) as Transfer;
      expect(
        (moved.sent, moved.received, moved.method),
        (Money(10000, eur), Money(330000, tnd), 'au guichet'),
      );
      expect(moved.fees.single.amount, Money(250, eur));
      expect(moved.problems, isEmpty);
    });

    test('a change of account asks again for what arrived elsewhere', () {
      final livret = accounts['livret']!;
      final dinars = accounts['dinars']!;
      expect(
        exchange.withDestination(livret, before: dinars).other.isEmpty,
        isTrue,
      );
      expect(
        exchange.withDestination(dinars, before: dinars).other,
        exchange.other,
      );
      final same =
          saved(exchange.withDestination(livret, before: dinars)) as Transfer;
      expect((same.received, same.method), (Money(10000, eur), null));
      // Dinars have three decimals, euros two.
      final back = exchange
          .withAccount(dinars)
          .copyWith(amount: typed(1234567, tnd))
          .withAccount(livret);
      expect(back.amount.money(eur), Money(123456, eur));
    });

    test('a purchase abroad is an estimate until the bank says', () {
      final guessed = saved(abroad) as Payment;
      expect(guessed.amount, Money(-5000, eur));
      expect(guessed.splits.single.amount, Money(-5000, eur));
      expect(guessed.foreign!.original, Money(-5500, usd));
      expect(guessed.foreign!.status, FxStatus.estimated);

      final told = saved(abroad.copyWith(other: typed(5123))) as Payment;
      expect(told.amount, Money(-5123, eur));
      expect(
        (told.foreign!.status, told.foreign!.source),
        (FxStatus.realised, FxSource.user),
      );
      expect(told.problems, isEmpty);

      final unknown = saved(abroad, known: const []) as Payment;
      expect(unknown.foreign!.status, FxStatus.unconverted);
      expect(unknown.problems, isEmpty);

      final refund = saved(abroad.copyWith(kind: EntryKind.income)) as Payment;
      expect(
        (refund.amount, refund.foreign!.original),
        (Money(5000, eur), Money(5500, usd)),
      );
    });

    test('its parts are typed in its currency, and keep their cents', () {
      final divided = abroad.copyWith(
        categoryId: () => null,
        parts: [
          FormPart(amount: typed(1833, usd), categoryId: 'food'),
          FormPart(amount: typed(1833, usd), categoryId: 'home'),
          FormPart(amount: typed(1834, usd), categoryId: 'gift'),
        ],
      );
      expect(divided.gap(accounts, rates: rates, today: today), isNull);
      expect(divided.gap(accounts, today: today), FormGap.other);
      final entry = saved(divided) as Payment;
      expect(entry.problems, isEmpty);
      final again = EntryForm.of(entry);
      expect(again.parts.map((part) => part.amount), [
        for (final part in divided.parts) part.amount,
      ]);
      // Whatever is asked of the cents, they go to the same place again.
      expect(
        [for (final split in (saved(again) as Payment).splits) split.amount],
        [for (final split in entry.splits) split.amount],
      );
      final home =
          saved(divided.withCurrency(eur, accounts['courant']!)) as Payment;
      expect(home.problems, isEmpty);
      expect(home.splits.map((split) => split.original), everyElement(isNull));
    });

    test('its parts are read as they were typed, not from what the bank '
        'took', () {
      final sixtyForty = abroad.copyWith(
        amount: typed(10000, usd),
        other: typed(2979),
        categoryId: () => null,
        parts: [
          FormPart(amount: typed(6000, usd), categoryId: 'food'),
          FormPart(amount: typed(4000, usd), categoryId: 'home'),
        ],
      );
      final entry = saved(sixtyForty) as Payment;
      expect(
        [for (final split in entry.splits) split.amount.minor],
        [-1787, -1192],
      );
      expect(EntryForm.of(entry).parts.map((part) => part.amount), [
        typed(6000, usd),
        typed(4000, usd),
      ]);
    });

    test('an entry opens as it was typed', () {
      final foreign = EntryForm.of(saved(abroad.copyWith(other: typed(5123))));
      expect(
        (foreign.amount, foreign.currency, foreign.other),
        (typed(5500, usd), usd, typed(5123)),
      );
      expect(EntryForm.of(saved(abroad)).other.isEmpty, isTrue);
      final moved = EntryForm.of(saved(exchange));
      expect(
        (moved.other, moved.fee, moved.method),
        (exchange.other, exchange.fee, 'au guichet'),
      );
      // What the bank said is not said by the user when nothing changes.
      final fromBank = Payment(
        id: 'b',
        accountId: 'courant',
        day: today,
        amount: Money(-5123, eur),
        splits: [Split(amount: Money(-5123, eur))],
        foreign: ForeignAmount(
          original: Money(-5500, usd),
          status: FxStatus.realised,
          source: FxSource.statement,
        ),
      );
      final kept = saved(EntryForm.of(fromBank)) as Payment;
      expect(kept.foreign!.source, FxSource.statement);
    });

    test('a form knows whether its entry was changed since', () {
      Payment bought({int minor = -5000, String? note, bool isReal = false}) =>
          Payment(
            id: 'b',
            accountId: 'courant',
            day: today,
            amount: Money(minor, eur),
            splits: [Split(amount: Money(minor, eur))],
            note: note,
            foreign: ForeignAmount(
              original: Money(-5500, usd),
              status: isReal ? FxStatus.realised : FxStatus.estimated,
            ),
          );
      final form = EntryForm.of(bought());
      expect(form.isStill(bought()), isTrue);
      // A rate came in meanwhile: nobody typed that.
      expect(form.isStill(bought(minor: -5123)), isTrue);
      expect(form.isStill(bought(minor: -5123, isReal: true)), isFalse);
      expect(form.isStill(bought(note: 'pour Léa')), isFalse);
    });

    test('a rate that moved a fee is no change that somebody made', () {
      Fee fee(int minor, {bool isEstimated = true}) => Fee(
        id: 'f',
        accountId: 'courant',
        amount: Money(minor, eur),
        read: Money(minor, eur),
        isEstimated: isEstimated,
      );
      for (final entry in [
        (Fee? fee) => Payment(
          id: 'b',
          accountId: 'courant',
          day: today,
          amount: Money(-5000, eur),
          splits: [Split(amount: Money(-5000, eur))],
          fees: [?fee],
        ),
        (Fee? fee) => Transfer(
          id: 'b',
          fromId: 'courant',
          toId: 'livret',
          day: today,
          sent: Money(5000, eur),
          received: Money(5000, eur),
          fees: [?fee],
        ),
      ]) {
        final form = EntryForm.of(entry(fee(299)));
        expect(form.isStill(entry(fee(299))), isTrue);
        expect(form.isStill(entry(fee(290))), isTrue);
        // The bank said it, or somebody took it away.
        expect(form.isStill(entry(fee(290, isEstimated: false))), isFalse);
        expect(form.isStill(entry(null)), isFalse);
        final known = EntryForm.of(entry(fee(299, isEstimated: false)));
        expect(known.isStill(entry(fee(290, isEstimated: false))), isFalse);
        // One that waited for its first rate.
        final waited = EntryForm.of(entry(fee(0)));
        expect(waited.isStill(entry(fee(290))), isTrue);
      }
    });

    test('the currency of the account is no other currency', () {
      expect(abroad.withCurrency(eur, accounts['courant']!).currency, isNull);
      final yen = abroad
          .copyWith(amount: typed(1234, usd), other: typed(1000))
          .withCurrency(Currency.of('JPY'), accounts['courant']!);
      expect(yen.amount.saved, '12');
      // On another account the bank took another amount.
      expect(
        abroad
            .copyWith(other: typed(1))
            .withAccount(accounts['dinars']!)
            .other
            .isEmpty,
        isTrue,
      );
      final moved = abroad.withKind(
        EntryKind.transfer,
        incomeCategories: const {},
        account: accounts['courant']!,
      );
      expect(moved.currency, isNull);
    });

    test('a fee goes with the other currency it was taken for', () {
      final courant = accounts['courant']!;
      final paid = abroad.copyWith(fee: typed(300));
      expect(paid.withCurrency(tnd, courant).fee, typed(300));
      expect(saved(paid.withCurrency(eur, courant)).fees, isEmpty);
      expect(saved(paid.withAccount(accounts['livret']!)).fees, hasLength(1));
      expect(exchange.withCurrency(eur, courant).fee, typed(250));
    });

    test('the same account again changes nothing', () {
      final told = abroad.copyWith(other: typed(5123), fee: typed(300));
      expect(told.withAccount(accounts['courant']!), same(told));
    });

    test('too little to be a cent waits for what the bank took', () {
      final tiny = abroad.copyWith(amount: typed(10, tnd), currency: () => tnd);
      expect(tiny.gap(accounts, rates: rates, today: today), FormGap.other);
      // Nothing is known yet: it is saved, and says so.
      expect(tiny.gap(accounts, today: today), isNull);
      expect(
        tiny
            .copyWith(other: typed(1))
            .gap(accounts, rates: rates, today: today),
        isNull,
      );
    });

    test('a draft brings all of it back', () {
      final draft = EntryForm.read(
        abroad
            .copyWith(other: typed(5123), fee: typed(99), method: 'x')
            .toDraft(today: today),
        today: today,
      )!;
      expect(
        (draft.currency, draft.other, draft.fee, draft.method),
        (usd, typed(5123), typed(99), 'x'),
      );
    });

    test('a fee the form does not show is kept', () {
      final before = Transfer(
        id: 't',
        fromId: 'courant',
        toId: 'dinars',
        day: today,
        sent: Money(10000, eur),
        received: Money(330000, tnd),
        fees: [
          Fee(id: 'f1', accountId: 'dinars', amount: Money(5000, tnd)),
          Fee(id: 'f2', accountId: 'courant', amount: Money(250, eur)),
        ],
      );
      final form = EntryForm.of(before);
      expect(form.fee, typed(250));
      List<(String?, int)> fees(EntryForm form) => [
        for (final fee in saved(form).fees) (fee.id, fee.amount.minor),
      ];
      expect(fees(form.copyWith(fee: typed(300))), [('f2', 300), ('f1', 5000)]);
      expect(fees(form.copyWith(fee: const TypedAmount())), [('f1', 5000)]);
    });

    test('a fee that was worked out is told, until another is typed', () {
      final courant = account('courant', eur);
      final form = EntryForm.of(
        Transfer(
          id: 't',
          fromId: 'courant',
          toId: 'dinars',
          day: today,
          sent: Money(10000, eur),
          received: Money(330000, tnd),
          fees: [
            Fee(
              id: 'f',
              accountId: 'courant',
              amount: Money(250, eur),
              isEstimated: true,
            ),
          ],
        ),
      );
      expect(form.isFeeEstimated(courant), isTrue);
      expect(form.copyWith(fee: typed(300)).isFeeEstimated(courant), isFalse);
      expect(
        form.copyWith(fee: const TypedAmount()).isFeeEstimated(courant),
        isFalse,
      );
    });

    test('a fee says what it was, and one without a rate stays as it '
        'is', () {
      Fee read(String id, int minor) => Fee(
        id: id,
        accountId: 'courant',
        amount: Money(minor, eur),
        read: Money(minor, eur),
      );
      final form = EntryForm.of(
        Transfer(
          id: 't',
          fromId: 'courant',
          toId: 'livret',
          day: today,
          sent: Money(10000, eur),
          received: Money(10000, eur),
          fees: [read('f1', 0), read('f2', 250)],
        ),
      );
      expect(form.fee, typed(250));
      List<(String?, int, int?)> fees(EntryForm form) => [
        for (final fee in saved(form).fees)
          (fee.id, fee.amount.minor, fee.read?.minor),
      ];
      expect(fees(form), [('f2', 250, 250), ('f1', 0, 0)]);
      expect(fees(form.copyWith(fee: typed(300))), [
        ('f2', 300, 250),
        ('f1', 0, 0),
      ]);
      expect(fees(form.copyWith(fee: const TypedAmount())), [('f1', 0, 0)]);
    });
  });

  test('an occasional expense is kept, drafted, and not copied (LED-013)', () {
    final form = EntryForm(
      kind: EntryKind.expense,
      amount: typed(4500),
      accountId: 'courant',
      isOccasional: true,
    );
    final spent = entryOf(form) as Payment;
    expect(spent.isOccasional, isTrue);
    expect(EntryForm.of(spent).isOccasional, isTrue);
    expect(
      EntryForm.read(form.toDraft(today: today), today: today)!.isOccasional,
      isTrue,
    );
    expect(form.duplicate().isOccasional, isFalse);
    final income = form.withKind(
      EntryKind.income,
      incomeCategories: const {},
      account: accounts['courant']!,
    );
    expect((entryOf(income) as Payment).isOccasional, isFalse);
  });

  test('what is expected back is kept, drafted, and not copied (LED-011)', () {
    final form = EntryForm(
      kind: EntryKind.expense,
      amount: typed(4500),
      accountId: 'courant',
      isExpectedBack: true,
    );
    EntryForm drafted(EntryForm form) =>
        EntryForm.read(form.toDraft(today: today), today: today)!;
    final spent = entryOf(form) as Payment;
    expect(spent.isExpectedBack, isTrue);
    expect(EntryForm.of(spent).isExpectedBack, isTrue);
    expect(drafted(form).isExpectedBack, isTrue);
    expect(form.duplicate().isExpectedBack, isFalse);
    // Even alone, it was typed.
    const empty = EntryForm(kind: EntryKind.expense);
    expect(empty.isEmpty, isTrue);
    expect(empty.copyWith(isExpectedBack: true).isEmpty, isFalse);
    expect(empty.copyWith(isOccasional: true).isEmpty, isFalse);

    final income = form.withKind(
      EntryKind.income,
      incomeCategories: const {},
      account: accounts['courant']!,
    );
    expect((entryOf(income) as Payment).isExpectedBack, isFalse);
    expect(drafted(income).link, isNull);
    final linked = income.copyWith(link: () => (id: 'dinner'));
    expect(linked.isEmpty, isFalse);
    expect(drafted(linked).link, (id: 'dinner'));
    expect(linked.duplicate().link, isNull);
  });

  test('whom it is for is kept, drafted and copied, for an expense '
      'only (LED-016)', () {
    EntryForm drafted(EntryForm form) =>
        EntryForm.read(form.toDraft(today: today), today: today)!;
    EntryForm turned(EntryForm form) => form.withKind(
      EntryKind.income,
      incomeCategories: const {},
      account: accounts['courant']!,
    );
    final form = EntryForm(
      kind: EntryKind.expense,
      amount: typed(4500),
      accountId: 'courant',
      person: 'Léa',
    );
    final spent = entryOf(form) as Payment;
    expect(spent.splits.single.person, 'Léa');
    expect(EntryForm.of(spent).person, 'Léa');
    expect(drafted(form).person, 'Léa');
    expect(form.duplicate().person, 'Léa');
    expect((entryOf(turned(form)) as Payment).splits.single.person, isNull);
    // Even alone, it was said.
    const empty = EntryForm(kind: EntryKind.expense);
    expect(empty.copyWith(person: () => 'Léa').isEmpty, isFalse);

    // Two parts of one category, each for its own.
    final divided = form.withParts([
      FormPart(amount: typed(3000), categoryId: 'food', person: 'Léa'),
      FormPart(amount: typed(1500), categoryId: 'food', person: 'Sami'),
    ]);
    expect(divided.person, isNull);
    List<String?> names(EntryForm form) => [
      for (final part in form.parts) part.person,
    ];
    expect(
      [for (final part in (entryOf(divided) as Payment).splits) part.person],
      ['Léa', 'Sami'],
    );
    expect(names(EntryForm.of(entryOf(divided))), ['Léa', 'Sami']);
    expect(names(drafted(divided)), ['Léa', 'Sami']);
    expect(names(divided.duplicate()), ['Léa', 'Sami']);
    // Seen as an income, the names wait, and are not written.
    expect(names(turned(divided)), ['Léa', 'Sami']);
    expect(
      [
        for (final part in (entryOf(turned(divided)) as Payment).splits)
          part.person,
      ],
      [null, null],
    );
    // Another category, another amount: still for the same one.
    final part = divided.parts.last;
    expect(part.withCategory('home').person, 'Sami');
    expect(part.withAmount(typed(1)).person, 'Sami');
    // One part left is the whole.
    expect(divided.withParts([part]).person, 'Sami');
  });

  group('to come back to, and by card (LED-017, LED-018)', () {
    EntryForm drafted(EntryForm form) =>
        EntryForm.read(form.toDraft(today: today), today: today)!;
    final bought = EntryForm(
      kind: EntryKind.expense,
      amount: typed(1450),
      accountId: 'courant',
      payee: 'Marché',
    );

    test('are kept, drafted and saved, and a copy has neither', () {
      final form = bought.copyWith(isToReview: true, isByCard: () => true);
      final spent = entryOf(form) as Payment;
      expect((spent.isToReview, spent.isByCard), (true, true));
      for (final same in [EntryForm.of(spent), drafted(form)]) {
        expect((same.isToReview, same.isByCard), (true, true));
      }
      final copy = EntryForm.of(spent).duplicate();
      expect((copy.isToReview, copy.isByCard), (false, null));
      // Nothing was said: it is no answer.
      expect((entryOf(bought) as Payment).isByCard, isNull);
      expect(drafted(bought).isByCard, isNull);
      // A mark alone is worth keeping.
      const empty = EntryForm(kind: EntryKind.expense);
      expect(empty.isEmpty, isTrue);
      expect(empty.copyWith(isToReview: true).isEmpty, isFalse);
    });

    test('a transfer has the mark, and no card', () {
      final form = EntryForm(
        kind: EntryKind.transfer,
        amount: typed(1000),
        accountId: 'courant',
        toAccountId: 'livret',
        isToReview: true,
      );
      final sent = entryOf(form);
      expect(sent.isToReview, isTrue);
      expect(EntryForm.of(sent).isToReview, isTrue);
    });

    test('what was said of a card is kept with its account', () {
      final form = bought.copyWith(
        isToReview: true,
        isByCard: () => false,
        cardOf: 'courant',
      );
      expect(form.withAccount(accounts['courant']!).isByCard, isFalse);
      expect(form.copyWith(amount: typed(1)).isByCard, isFalse);
      expect(form.copyWith(payee: 'Autre').isByCard, isFalse);
      final moved = form.withAccount(accounts['livret']!);
      expect(
        (moved.isByCard, moved.cardOf, moved.isToReview),
        (false, 'courant', true),
      );
      expect(drafted(moved).cardOf, 'courant');
      final income = form.withKind(
        EntryKind.income,
        incomeCategories: const {},
        account: accounts['courant']!,
      );
      expect(income.isToReview, isTrue);
      expect((entryOf(income) as Payment).isByCard, isNull);
      // What a fee beside an entry paid is never asked.
      final fee = EntryForm.of(
        Payment(
          id: 'f',
          accountId: 'courant',
          day: today,
          amount: Money(-100, eur),
          splits: [Split(amount: Money(-100, eur))],
          feeOfId: 'e',
        ),
      ).copyWith(isByCard: () => true);
      expect((entryOf(fee) as Payment).isByCard, isNull);
    });

    test('they are said alone when nothing else of a saved one changed', () {
      final saved = EntryForm.of(
        Payment(
          id: 'e',
          accountId: 'courant',
          day: today,
          amount: Money(-1450, eur),
          splits: [Split(amount: Money(-1450, eur))],
          payee: 'Marché',
        ),
      );
      ({bool mark, bool card, bool event}) said(EntryForm form) =>
          form.onlySaid;
      const none = (mark: false, card: false, event: false);
      const trip = (id: 'v', name: 'Djerba', isOutOfUsual: true);
      final marked = saved.copyWith(isToReview: true);
      expect(said(saved), none);
      expect(said(marked), (mark: true, card: false, event: false));
      expect(said(saved.copyWith(isByCard: () => false)), (
        mark: false,
        card: true,
        event: false,
      ));
      expect(said(marked.copyWith(isByCard: () => true)), (
        mark: true,
        card: true,
        event: false,
      ));
      final inTrip = marked.copyWith(event: () => trip, isEventSaid: true);
      expect(said(inTrip), (mark: true, card: false, event: true));
      expect(said(inTrip.copyWith(event: () => null)), (
        mark: true,
        card: false,
        event: false,
      ), reason: 'put in, then taken out again');
      expect(said(inTrip.copyWith(note: 'x')), none);
      // Anything else is a change to agree to.
      expect(said(marked.copyWith(note: 'x')), none);
      expect(said(marked.copyWith(amount: typed(1))), none);
      expect(said(marked.copyWith(day: () => today.addDays(1))), none);
      expect(said(marked.copyWith(link: () => (id: null))), none);
      expect(said(marked.copyWith(repaid: {'i': true})), none);
      expect(
        said(
          marked.copyWith(
            cover: () => (accountId: 'livret', amount: typed(100)),
          ),
        ),
        none,
      );
      // A new one is written whole.
      expect(said(bought.copyWith(isToReview: true)), none);
    });
  });

  group('of an event (LED-021)', () {
    EntryForm drafted(EntryForm form) =>
        EntryForm.read(form.toDraft(today: today), today: today)!;
    const trip = (id: 'v', name: 'Djerba', isOutOfUsual: true);
    const move = (id: 'd', name: 'Déménagement', isOutOfUsual: false);
    Event event(InEvent of, Day first, Day last) => Event(
      id: of.id,
      writtenAt: now,
      facts: (
        name: of.name,
        kind: .trip,
        first: first,
        last: last,
        currency: eur,
        planned: null,
        isOutOfUsual: of.isOutOfUsual,
        isProposed: true,
      ),
    );
    final events = [
      event(trip, today, today.addDays(5)),
      event(move, today.addDays(-9), today.addDays(-8)),
    ];
    final bought = EntryForm(
      kind: EntryKind.expense,
      amount: typed(1450),
      accountId: 'courant',
    );

    test('is saved, and only for an expense', () {
      final form = bought.copyWith(event: () => trip, isEventSaid: true);
      final spent = entryOf(form) as Payment;
      expect(spent.event, trip);
      expect(EntryForm.of(spent).event, trip);
      final turned = form.withKind(
        EntryKind.income,
        incomeCategories: const {},
        account: accounts['courant']!,
      );
      expect((entryOf(turned) as Payment).event, isNull);
      // That of its own day is for a copy.
      final copy = EntryForm.of(spent).duplicate();
      expect((copy.event, copy.isEventSaid), (null, false));
    });

    test('is drafted once it was chosen, and told again with its name', () {
      // A proposal is made again when the draft is back.
      final proposed = drafted(bought.copyWith(event: () => trip));
      expect((proposed.event, proposed.isEventSaid), (null, false));
      final chosen = drafted(
        bought.copyWith(event: () => trip, isEventSaid: true),
      );
      expect(withEventOf(chosen, events: events, proposed: null).event, trip);
      // A no is worth keeping, even alone.
      const empty = EntryForm(kind: EntryKind.expense);
      final no = empty.copyWith(isEventSaid: true);
      expect(no.isEmpty, isFalse);
      expect(
        withEventOf(drafted(no), events: events, proposed: trip).event,
        isNull,
      );
    });

    test('is the proposed one until the user chose', () {
      EntryForm said(EntryForm form, [InEvent? proposed = trip]) =>
          withEventOf(form, events: events, proposed: proposed);
      expect(said(bought).event, trip);
      expect(said(said(bought), null).event, isNull);
      final chosen = bought.copyWith(event: () => move, isEventSaid: true);
      expect(said(chosen).event, move);
      // One that was deleted since was not chosen.
      expect(
        withEventOf(chosen, events: events.sublist(0, 1), proposed: trip),
        isA<EntryForm>()
            .having((form) => form.event, 'event', trip)
            .having((form) => form.isEventSaid, 'is said', isFalse),
      );
      // Nothing is proposed for an entry that is there.
      final saved = EntryForm.of(
        Payment(
          id: 'e',
          accountId: 'courant',
          day: today,
          amount: Money(-1450, eur),
          splits: [Split(amount: Money(-1450, eur))],
        ),
      );
      expect(said(saved).event, isNull);
    });
  });

  group('a loan (LED-020)', () {
    final lent = EntryForm(
      kind: EntryKind.loan,
      amount: typed(3000),
      accountId: 'courant',
      person: 'Léa',
    );

    test('leaves the account when it is given, arrives when received', () {
      expect(lent.gap(accounts), isNull);
      final given = entryOf(lent) as Payment;
      expect(
        (given.amount.minor, given.isLoan, given.splits.single.person),
        (-3000, true, 'Léa'),
      );
      expect(given.splits.single.categoryId, isNull);
      expect(given.problems, isEmpty);
      final received = entryOf(lent.copyWith(isGiven: false)) as Payment;
      expect((received.amount.minor, received.isLoan), (3000, true));
      expect(received.problems, isEmpty);
    });

    test('asks for whom, after the amount', () {
      final nobody = lent.copyWith(person: () => null);
      expect(nobody.gap(accounts), FormGap.person);
      expect(nobody.copyWith(person: () => ' ').gap(accounts), FormGap.person);
      expect(
        nobody.copyWith(amount: const TypedAmount()).gap(accounts),
        FormGap.amount,
      );
    });

    test('has nothing of a purchase, which waits for it', () {
      final shopping = EntryForm(
        kind: EntryKind.expense,
        amount: typed(3000),
        accountId: 'courant',
        payee: 'Marché',
        isExpectedBack: true,
        isOccasional: true,
        isByCard: true,
        person: 'Léa',
        parts: [
          FormPart(amount: typed(1000), categoryId: 'food'),
          FormPart(amount: typed(2000), categoryId: 'salary'),
        ],
        expiresOn: today,
      );
      final loan = shopping.withKind(
        EntryKind.loan,
        incomeCategories: {},
        account: accounts['courant']!,
      );
      expect((loan.isGiven, loan.gap(accounts)), (true, null));
      final entry = entryOf(loan) as Payment;
      expect(entry.problems, isEmpty);
      expect(entry.splits.single.amount.minor, -3000);
      expect(
        (entry.payee, entry.isByCard, entry.isExpectedBack, entry.isOccasional),
        (null, null, false, false),
      );
      expect(entry.expiresOn, isNull);
      expect(loan.hasLastDayOn(accounts['courant']), isFalse);
      expect(loan.pickedNow, isNull);
      final again = loan.withKind(
        EntryKind.expense,
        incomeCategories: {'salary'},
        account: accounts['courant']!,
      );
      expect((entryOf(again) as Payment).payee, 'Marché');
      expect([for (final part in again.parts) part.categoryId], ['food', null]);
    });

    test('takes no fee, and is owed in the currency it was typed in', () {
      final abroad = lent
          .withCurrency(tnd, accounts['courant']!)
          .copyWith(amount: typed(50000, tnd), fee: typed(200))
          .copyWith(other: typed(1500));
      final entry = entryOf(abroad) as Payment;
      expect(entry.fees, isEmpty);
      expect((entry.amount.minor, entry.typed.minor), (-1500, -50000));
      expect(entry.problems, isEmpty);
      final received = entryOf(abroad.copyWith(isGiven: false)) as Payment;
      expect((received.amount.minor, received.typed.minor), (1500, 50000));
    });

    test('is read, drafted and copied as it is', () {
      for (final isGiven in [true, false]) {
        final form = lent.copyWith(isGiven: isGiven);
        final entry = entryOf(form) as Payment;
        final stored = Payment(
          id: 'one',
          accountId: 'courant',
          day: today,
          amount: entry.amount,
          isLoan: true,
          splits: [
            Split(
              amount: entry.amount,
              categoryId: 'moved',
              person: 'Léa',
              source: CategorySource.rule,
            ),
          ],
        );
        final read = EntryForm.of(stored);
        expect(
          (read.kind, read.isGiven, read.person, read.categoryId),
          (EntryKind.loan, isGiven, 'Léa', null),
        );
        expect(read.isStill(stored), isTrue);
        final draft = EntryForm.read(form.toDraft(today: today), today: today)!;
        expect((draft.kind, draft.isGiven), (EntryKind.loan, isGiven));
        expect((read.isWaySaid, form.isWaySaid), (true, false));
        final said = EntryForm.read(read.toDraft(today: today), today: today)!;
        expect(said.isWaySaid, isTrue);
        final copy = entryOf(read.duplicate()) as Payment;
        expect((copy.amount, copy.isLoan), (entry.amount, true));
        // The category of what only moves is not one to spend in.
        final spent = read.withKind(
          EntryKind.expense,
          incomeCategories: {},
          account: accounts['courant']!,
        );
        final payment = entryOf(spent) as Payment;
        expect(
          (payment.isLoan, payment.splits.single.categoryId),
          (false, null),
        );
        expect(payment.splits.single.source, CategorySource.none);
      }
    });

    test('goes the way of what it was', () {
      EntryForm turned(EntryForm form, EntryKind kind) => form.withKind(
        kind,
        incomeCategories: {},
        account: accounts['courant']!,
      );
      final income = EntryForm(
        kind: EntryKind.income,
        amount: typed(100),
        accountId: 'courant',
      );
      expect(turned(income, EntryKind.loan).isGiven, isFalse);
      // A look at another kind does not turn it round.
      for (final isGiven in [true, false]) {
        final loan = lent.copyWith(isGiven: isGiven, isWaySaid: true);
        for (final kind in [
          EntryKind.expense,
          EntryKind.income,
          EntryKind.transfer,
        ]) {
          expect(
            turned(turned(loan, kind), EntryKind.loan).isGiven,
            isGiven,
            reason: '$kind $isGiven',
          );
          for (final next in EntryKind.values) {
            final back = turned(turned(turned(loan, kind), next), .loan);
            expect(back.isGiven, isGiven, reason: '$kind $next $isGiven');
          }
        }
      }
      // One that nobody said follows what was typed last.
      final unsaid = turned(income, EntryKind.loan);
      expect(
        turned(turned(turned(unsaid, .transfer), .expense), .loan).isGiven,
        isTrue,
      );
      expect(
        turned(turned(turned(unsaid, .expense), .income), .loan).isGiven,
        isFalse,
      );
      final given = turned(turned(income, .expense), .loan);
      expect(turned(turned(given, .income), .loan).isGiven, isFalse);
      final spent = turned(income, EntryKind.expense);
      expect(turned(spent, EntryKind.loan).isGiven, isTrue);
      // A draft that was kept before there were loans says nothing of it.
      final kept = (jsonDecode(income.toDraft(today: today)) as Map)
        ..remove('given');
      final read = EntryForm.read(jsonEncode(kept), today: today)!;
      expect(turned(read, EntryKind.loan).isGiven, isFalse);
    });

    test('keeps what was said of a purchase, or of an income', () {
      EntryForm looked(EntryForm form) {
        final loan = form.withKind(
          EntryKind.loan,
          incomeCategories: {},
          account: accounts['courant']!,
        );
        final written = entryOf(loan) as Payment;
        expect(
          (written.isExpectedBack, written.isOccasional, written.country),
          (false, false, null),
        );
        return loan.withKind(
          form.kind,
          incomeCategories: {},
          account: accounts['courant']!,
        );
      }

      final shopping = EntryForm(
        kind: EntryKind.expense,
        amount: typed(3000),
        accountId: 'courant',
        isExpectedBack: true,
        isOccasional: true,
        country: otherCountry,
        repaid: const {'x': true},
        cover: (accountId: 'livret', amount: typed(1000)),
      );
      final again = looked(shopping);
      expect((again.isExpectedBack, again.isOccasional), (true, true));
      expect(again.repaid, {'x': true});
      expect(again.country, otherCountry);
      expect(again.cover?.accountId, 'livret');
      final came = EntryForm(
        kind: EntryKind.income,
        amount: typed(3000),
        accountId: 'courant',
        link: (id: 'dinner'),
      );
      expect(looked(came).link, (id: 'dinner'));
      // Each of them is of one kind: it waits behind the others, unwritten.
      EntryForm turned(EntryForm form, EntryKind kind) => form.withKind(
        kind,
        incomeCategories: {},
        account: accounts['courant']!,
      );
      for (final kind in [EntryKind.income, EntryKind.transfer]) {
        final other = turned(shopping, kind);
        if (entryOf(other.copyWith(toAccountId: 'livret')) case Payment(
          :final isExpectedBack,
          :final isOccasional,
          :final cover,
        )) {
          expect((isExpectedBack, isOccasional, cover), (false, false, null));
        }
        final back = turned(other, EntryKind.expense);
        expect((back.isExpectedBack, back.isOccasional), (true, true));
        expect((back.repaid, back.cover), (shopping.repaid, shopping.cover));
      }
      final back = turned(turned(came, EntryKind.expense), EntryKind.income);
      expect(back.link, (id: 'dinner'));
    });
  });
}
