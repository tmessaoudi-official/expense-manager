import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/places.dart';
import 'package:expense_manager/moving/moving_draft.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import '../reminders/bills.dart';
import 'former.dart';

/// What the import of another app proposes, and what is left of the user's
/// answers when they pick a newer backup (`ENG-043`, `SCR-012`).
void main() {
  late Store store;

  setUp(() async {
    store = memoryStore();
    addTearDown(store.close);
    await fillLedger(store);
  });

  Future<MovingDraft> again(MovingDraft draft, {String sha256 = 'abc'}) async {
    await store.settings.write(
      .movingAnswers,
      draft.toAnswers(),
      now: testNow.toUtc(),
    );
    return await draftOf(store, formerFile(sha256: sha256));
  }

  test('an account of the same name and currency is the one here', () async {
    final draft = await draftOf(store);
    final here = {
      for (final one in draft.accounts) one.account.name: one.here?.name,
    };
    expect(here, {
      'Compte courant': 'Compte courant',
      'Poche': null,
      'Caisse de Tunis': null,
      'Ancien livret': null,
    });
    final counts = {
      for (final one in draft.accounts) one.account.name: one.count,
    };
    expect(counts['Ancien livret'], 2);
  });

  test('what is sure is ticked, and nothing is taken out', () async {
    final MovingDraft(:choices, :repeats) = await draftOf(store);
    expect(choices.gifts, hasLength(1));
    expect(choices.events.single.name, 'Voyage Lisbonne');
    expect(choices.repeats, {'rent'});
    expect(repeats.map((one) => one.fault), [null, RepeatFault.unknownPace]);
    expect(choices.takenOut, isEmpty);
    expect(choices.stillOwed, isEmpty);
    expect(choices.habitsSince, Day(2024, 1, 1));
  });

  test('a newer backup keeps what was said, and what was refused', () async {
    final first = await draftOf(store);
    final trip = first.events.single;
    final omar = first.people.firstWhere((one) => one.name == 'Omar');
    final said = first
        .withEvent(trip, isOn: false)
        .withRepeat('rent', isOn: false)
        .withGift(first.choices.gifts.single, isOn: false)
        .withHabits(null)
        .withAccount('bank', null)
        .withName(omar, 'Omar B.')
        .withTarget((
          categoryId: 'garden',
          isIncome: false,
        ), const ToNewCategory('Jardin'));
    final later = await again(said, sha256: 'def');
    expect(later.choices.events, isEmpty);
    expect(later.choices.repeats, isEmpty);
    expect(later.choices.gifts, isEmpty);
    expect(later.choices.habitsSince, isNull);
    expect(later.choices.accounts, isEmpty);
    expect(later.people.map((one) => one.name), contains('Omar B.'));
    expect(
      later.choices.targets[(categoryId: 'garden', isIncome: false)],
      const ToNewCategory('Jardin'),
    );
  });

  test(
    'what becomes a loan brings its gifts at once, not the next time the file '
    'is opened',
    () async {
      final draft = (await draftOf(
        store,
        formerFile(
          more: const [
            FormerRow(
              id: 'x1',
              kind: .expense,
              day: '2024-08-01',
              accountId: 'bank',
              amount: '40',
              categoryId: 'garden',
              text: 'cadeau',
            ),
          ],
        ),
      )).withTarget((categoryId: 'garden', isIncome: false), const ToLoans());
      expect(draft.choices.gifts, contains('x1'));
      await store.settings.write(
        .movingAnswers,
        draft.toAnswers(),
        now: testNow.toUtc(),
      );
      final later = await draftOf(store);
      expect(
        later.choices.gifts.difference({'x1'}),
        draft.choices.gifts.difference({'x1'}),
      );
    },
  );

  test('one that was refused stays so when a second trip comes', () async {
    final first = await draftOf(store);
    final said = first.withEvent(first.events.single, isOn: false);
    await store.settings.write(
      .movingAnswers,
      said.toAnswers(),
      now: testNow.toUtc(),
    );
    final later = await draftOf(
      store,
      formerFile(
        sha256: 'def',
        more: [
          for (final (at, day) in const [
            '2025-06-01', '2025-06-02', '2025-06-03', //
          ].indexed)
            FormerRow(
              id: 'y$at',
              kind: .expense,
              day: day,
              accountId: 'bank',
              amount: '40',
              categoryId: 'trip',
            ),
        ],
      ),
    );
    expect(later.events, hasLength(2));
    expect(later.choices.events.single.first, Day(2025, 6, 1));
  });

  test('a text that follows its category follows it when it changes', () async {
    const use = (categoryId: 'garden', isIncome: false);
    final text = (use: use, text: formerKey('graines'));
    final draft = (await draftOf(store))
        .withText(text, const ToLoans())
        .withText(text, null)
        .withTarget(use, const ToNewCategory('Jardin'));
    MovingTarget target(MovingDraft draft) =>
        draft.textsOf(use).firstWhere((one) => one.key == text.text).target;
    expect(target(draft), const ToNewCategory('Jardin'));
    expect(target(await again(draft)), const ToNewCategory('Jardin'));
  });

  test(
    'a bill that is here is ticked once its account is another one',
    () async {
      final bank = (await store.accounts.all()).firstWhere(
        (one) => one.name == 'Compte courant',
      );
      await remindedBill(
        store,
        bank.id!,
        Day(2027, 1, 2),
        payee: 'Loyer',
        price: Money(64000, Currency.of('EUR')),
      );
      final draft = await draftOf(store);
      expect(draft.repeats.first.isHere, isTrue);
      expect(draft.choices.repeats, isEmpty);
      // Wanted all the same, it stays.
      final twice = draft.withRepeat('rent', isOn: true);
      expect((await again(twice)).choices.repeats, {'rent'});
      final apart = draft.withAccount('bank', null);
      expect(apart.choices.repeats, {'rent'});
      expect((await again(apart)).choices.repeats, {'rent'});
      final back = apart.withAccount('bank', draft.choices.accounts['bank']);
      expect(back.choices.repeats, isEmpty);
    },
  );

  test('what comes back and is lent is no bill', () async {
    final draft = await draftOf(store);
    final rent = draft.repeats.first.repeat;
    final lent = draft.withText((
      use: (categoryId: rent.categoryId, isIncome: false),
      text: formerKey(rent.text),
    ), const ToLoans());
    expect(lent.repeats.first.fault, RepeatFault.loan);
    expect(lent.plan.repeats, isEmpty);
  });

  test('what an account holds was true of that backup only', () async {
    final draft = (await draftOf(store))
        .withRealBalance('cash', Money(5000, Currency.of('EUR')));
    expect((await again(draft)).choices.realBalances, {'cash': 5000});
    final later = await again(draft, sha256: 'def');
    expect(later.choices.realBalances, isEmpty);
  });

  test('an account or a category that is gone is asked again', () async {
    final draft = (await draftOf(store))
        .withTarget((
          categoryId: 'garden',
          isIncome: false,
        ), const ToCategory('no more'))
        .withAccount('cash', 'no more');
    final later = await again(draft);
    expect(
      later.choices.targets,
      isNot(contains((categoryId: 'garden', isIncome: false))),
    );
    expect(later.choices.accounts.keys, ['bank']);
  });

  test('a double that is none any more is counted again', () async {
    final draft = await draftOf(store);
    final twice = draft.doubles.single.payment.row;
    final ticked = draft.withTakenOut([twice.id], isOn: true);
    await store.settings.write(
      .movingAnswers,
      ticked.toAnswers(),
      now: testNow.toUtc(),
    );
    // The other one was deleted there.
    final (:name, :ledger, sha256: _) = formerFile();
    final first = ledger.rows.firstWhere(
      (one) =>
          one.id != twice.id && one.day == twice.day && one.text == twice.text,
    );
    final later = await draftOf(store, (
      name: name,
      sha256: 'later',
      ledger: FormerLedger(
        accounts: ledger.accounts,
        categories: ledger.categories,
        rows: [
          for (final one in ledger.rows)
            if (one.id != first.id) one,
        ],
        repeats: ledger.repeats,
      ),
    ));
    expect(later.doubles, isEmpty);
    MovingTarget of(MovingDraft draft) => draft.plan.payments
        .singleWhere((one) => one.payment.row.id == twice.id)
        .target;
    expect(of(ticked), isA<ToCorrection>());
    expect(of(later), isNot(isA<ToCorrection>()));
  });

  test('a gift that is no double any more is ticked at once', () async {
    const more = [
      FormerRow(
        id: 'g1',
        kind: .expense,
        day: '2024-09-01',
        accountId: 'bank',
        amount: '70',
        categoryId: 'omar',
        text: 'cadeau',
      ),
      FormerRow(
        id: 'g2',
        kind: .expense,
        day: '2024-09-01',
        accountId: 'bank',
        amount: '70',
        categoryId: 'omar',
        text: 'cadeau',
      ),
    ];
    final ticked = (await draftOf(store, formerFile(more: more)))
        .withGift('g2', isOn: false)
        .withGift('g2', isOn: true)
        .withTakenOut(['g2'], isOn: true);
    expect(
      ticked.gifts.map((one) => one.payment.row.id),
      isNot(contains('g2')),
    );
    // Counted again, by hand or because the first one was deleted there.
    final back = ticked.withTakenOut(['g2'], isOn: false);
    expect(back.choices.gifts, contains('g2'));

    const use = (categoryId: 'garden', isIncome: false);
    const twice = [
      FormerRow(
        id: 'h1',
        kind: .expense,
        day: '2024-09-01',
        accountId: 'bank',
        amount: '71',
        categoryId: 'garden',
        text: 'cadeau',
      ),
      FormerRow(
        id: 'h2',
        kind: .expense,
        day: '2024-09-01',
        accountId: 'bank',
        amount: '71',
        categoryId: 'garden',
        text: 'cadeau',
      ),
    ];
    final bought = (await draftOf(
      store,
      formerFile(more: twice),
    )).withTakenOut(['h2'], isOn: true);
    final lent = bought.withTarget(use, const ToLoans());
    expect(lent.choices.gifts, isNot(contains('h2')));
    expect(
      lent.withTakenOut(['h2'], isOn: false).choices.gifts,
      contains('h2'),
    );
    // A newer backup, where the first is no more.
    await store.settings.write(
      .movingAnswers,
      lent.toAnswers(),
      now: testNow.toUtc(),
    );
    final later = await draftOf(
      store,
      formerFile(sha256: 'def', more: [twice.last]),
    );
    expect(later.choices.takenOut, isEmpty);
    expect(later.choices.gifts, contains('h2'));
  });

  test('what was only proposed is not kept as said', () async {
    FormerRow row(String id, String text) => FormerRow(
      id: id,
      kind: .expense,
      day: '2024-05-05',
      accountId: 'bank',
      amount: '9',
      text: text,
    );
    const nothing = (categoryId: null, isIncome: false);
    final file = formerFile(more: [row('n1', 'courses')]);
    final key = (use: nothing, text: formerKey('courses'));
    Future<MovingDraft> kept(MovingDraft draft) async {
      await store.settings.write(
        .movingAnswers,
        draft.toAnswers(),
        now: testNow.toUtc(),
      );
      return await draftOf(store, file);
    }

    final draft = await draftOf(store, file);
    final proposed = draft.choices.texts[key]!;
    // The category is said after the file was picked again.
    final lent = (await kept(draft)).withTarget(nothing, const ToLoans());
    expect(lent.choices.texts, isNot(contains(key)));
    expect((await kept(lent)).choices.texts, isNot(contains(key)));
    // The same said by hand goes with no category.
    final said = (await kept(draft.withText(key, proposed)))
        .withTarget(nothing, const ToLoans());
    expect(said.choices.texts[key], proposed);
    expect((await kept(said)).choices.texts[key], proposed);
  });

  test('a category goes before what was proposed for its texts', () async {
    FormerRow row(String id, String text) => FormerRow(
      id: id,
      kind: .expense,
      day: '2024-05-05',
      accountId: 'bank',
      amount: '9',
      text: text,
    );
    final draft = await draftOf(
      store,
      formerFile(more: [row('n1', 'courses'), row('n2', 'autre chose')]),
    );
    const nothing = (categoryId: null, isIncome: false);
    Map<String, Type> of(MovingDraft draft) => {
      for (final one in draft.plan.payments)
        if (one.payment.row.id.startsWith('n'))
          one.payment.row.id: one.target.runtimeType,
    };
    expect(of(draft), {'n1': ToCategory, 'n2': ToNothing});
    final lent = draft.withTarget(nothing, const ToLoans());
    expect(of(lent), {'n1': ToLoans, 'n2': ToLoans});
    await store.settings.write(
      .movingAnswers,
      lent.toAnswers(),
      now: testNow.toUtc(),
    );
    expect(
      of(
        await draftOf(
          store,
          formerFile(more: [row('n1', 'courses'), row('n2', 'autre chose')]),
        ),
      ),
      {'n1': ToLoans, 'n2': ToLoans},
    );
    // What the user said of a text stays, and the others come back with what
    // they were proposed for.
    final said = lent.withText((
      use: nothing,
      text: formerKey('autre chose'),
    ), const ToCorrection());
    expect(of(said), {'n1': ToLoans, 'n2': ToCorrection});
    expect(of(said.withTarget(nothing, const ToNothing())), {
      'n1': ToCategory,
      'n2': ToCorrection,
    });
  });

  test('a gift is in nobody’s loans', () async {
    final draft = await draftOf(
      store,
      formerFile(
        more: const [
          FormerRow(
            id: 'sole',
            kind: .income,
            day: '2024-07-02',
            accountId: 'bank',
            amount: '50',
            categoryId: 'marianne',
            text: 'cadeau',
          ),
        ],
      ),
    );
    final omar = draft.people.firstWhere((one) => one.name == 'Omar');
    expect(omar.given.values.single.minor, 2500);
    expect(omar.taken, isEmpty);
    expect(omar.count, 1);
    // One who only gave is in no list, and can still be one with another.
    final ids = [
      for (final one in draft.loans)
        if (one.row.categoryId == 'marianne') one.row.id,
    ];
    final gifts = ids.fold(draft, (made, id) => made.withGift(id, isOn: true));
    expect(gifts.people.map((one) => one.name), ['Mariane', 'Omar']);
    final one = gifts.withAlike('Mariane', 'Marianne', isOne: true);
    expect(one.people.map((one) => one.name), ['Mariane', 'Omar']);
  });

  test('a gift that was ticked is always listed', () async {
    final draft = await draftOf(store);
    final row = draft.unnamed.single.row.id;
    final gift = draft.gifts.single.payment.row.id;
    // Nothing proposes that one.
    final ticked = draft.withGift(row, isOn: true);
    expect([for (final one in ticked.gifts) one.payment.row.id], [gift, row]);
    // A gift waits for no name.
    expect(ticked.unnamed, isEmpty);
  });

  test('two names of one person are one, or are not asked again', () async {
    final draft = await draftOf(store);
    expect(draft.alike, [('Mariane', 'Marianne')]);
    final one = draft.withAlike('Mariane', 'Marianne', isOne: true);
    expect(one.alike, isEmpty);
    expect(one.people.map((each) => each.name), ['Mariane', 'Omar']);
    final both = one.people.first;
    expect(both.count, 2);
    // They can be two again, each as before.
    expect(draft.people.expand(draft.namesOf), isEmpty);
    expect(one.namesOf(both), ['Mariane', 'Marianne']);
    final again = one.withSeparated(both);
    expect(again.alike, draft.alike);
    expect(
      [for (final each in again.people) (each.name, each.count)],
      unorderedEquals([
        for (final each in draft.people) (each.name, each.count),
      ]),
    );
    final two = draft.withAlike('Mariane', 'Marianne', isOne: false);
    expect(two.alike, isEmpty);
    expect(two.people, hasLength(3));
  });

  test('two that were one are each as before', () async {
    final first = await draftOf(store);
    final row = first.unnamed.single.row.id;
    for (final (owed, other) in const [
      ('Mariane', 'Marianne'),
      ('Marianne', 'Mariane'),
    ]) {
      final draft = first
          .withRowPerson(row, 'Marianne')
          .withOwed(owed, isOwed: true);
      final one = draft.withAlike('Mariane', 'Marianne', isOne: true);
      expect(one.people.first.count, 3);
      expect(one.people.first.isOwed, isTrue);
      for (final joined in [one, await again(one)]) {
        final two = joined.withSeparated(joined.people.first);
        expect(two.choices.rowPeople, {row: 'Marianne'}, reason: owed);
        expect(
          {for (final each in two.people) each.name: each.isOwed},
          {owed: true, other: false, 'Omar': false},
        );
      }
      // What was said of both is said of each.
      final said = one
          .withOwed('Mariane', isOwed: false)
          .withOwed('Mariane', isOwed: true);
      expect(said.withSeparated(said.people.first).choices.stillOwed, {
        formerKey('Mariane'),
        formerKey('Marianne'),
      });
      // A loan named since is where it was said to be.
      final since = one.withRowPerson(row, 'Omar');
      expect(since.withSeparated(since.people.first).choices.rowPeople, {
        row: 'Omar',
      });
    }
  });

  test('a name of before they were one is that of the file again', () async {
    final first = await draftOf(store);
    final row = first.unnamed.single.row.id;
    MovedPerson of(MovingDraft draft, String name) =>
        draft.people.firstWhere((one) => one.name == name);
    final renamed = first.withName(of(first, 'Mariane'), 'Maria');
    final named = renamed.withRowPerson(row, 'Maria');
    final one = named.withName(of(named, 'Marianne'), 'Maria');
    final two = one.withSeparated(of(one, 'Maria'));
    expect(
      {for (final each in two.people) each.name: each.count},
      {'Mariane': 2, 'Marianne': 1, 'Omar': 1},
    );
  });

  test('a loan that names nobody is given a name', () async {
    final draft = await draftOf(store);
    final row = draft.unnamed.single.row.id;
    final named = draft.withRowPerson(row, 'Omar');
    expect(named.unnamed.single.row.id, row);
    expect(named.personOf(named.unnamed.single), 'Omar');
    final omar = named.people.firstWhere((one) => one.name == 'Omar');
    expect(omar.count, 2);
    // And follows the person who changes name.
    final later = named.withName(omar, 'Omar B.');
    expect(later.personOf(later.unnamed.single), 'Omar B.');
  });

  group('the lists put right', () {
    FormerAccountUse of(MovingDraft draft, String id) =>
        draft.accounts.firstWhere((one) => one.account.id == id);
    Money euro(int minor) => Money(minor, Currency.of('EUR'));

    test(
      'an account to make has the name and the kind that were said',
      () async {
        final draft = (await draftOf(store))
            .withAccountName('cash', 'Portefeuille')
            .withAccountType('cash', .wallet);
        for (final one in [draft, await again(draft, sha256: 'def')]) {
          expect(of(one, 'cash').name, 'Portefeuille');
          expect(of(one, 'cash').type, AccountType.wallet);
        }
      },
    );

    test('accounts that are one, then several again', () async {
      final first = await draftOf(store);
      final bank = of(first, 'bank');
      final cash = of(first, 'cash');
      final one = first.withAccountsJoined(['cash', 'bank'], name: 'Courant');
      // The one that is here stands for both.
      expect(one.accounts.map((one) => one.account.id), [
        'bank',
        'tunis',
        'old',
      ]);
      final both = of(one, 'bank');
      expect(both.here?.name, 'Compte courant');
      expect(both.name, 'Courant');
      expect(both.names, ['Compte courant', 'Poche']);
      expect(both.balance, bank.balance + cash.balance);
      // The transfer between the two goes.
      expect(both.count, bank.count + cash.count - 2);
      expect(of(await again(one), 'bank').names, ['Compte courant', 'Poche']);
      final two = one.withAccountsSeparated('bank');
      expect(two.accounts, hasLength(4));
      expect(of(two, 'bank').name, 'Compte courant');
      expect(of(two, 'cash').balance, cash.balance);
    });

    test('three that are one in two steps', () async {
      final one = (await draftOf(store))
          .withAccountsJoined(['cash', 'old'])
          .withAccountsJoined(['bank', 'cash']);
      expect(of(one, 'bank').names, hasLength(3));
      expect(one.withAccountsSeparated('bank').accounts, hasLength(4));
    });

    test('an account that stays out is listed, and comes back', () async {
      final first = (await draftOf(store)).withRealBalance('cash', euro(5000));
      final out = first.withAccountsLeft(['cash'], isLeft: true);
      expect(
        out.accounts.map((one) => one.account.id),
        isNot(contains('cash')),
      );
      final left = out.leftAccounts.single;
      expect((left.name, left.balance.minor), ('Poche', 20000));
      expect(left.isClosed, isFalse);
      // What moved to it is missing where it came from.
      expect(out.plan.openings['bank'], euro(-20000));
      expect(of(out, 'bank').balance, of(first, 'bank').balance);
      final back = (await again(out)).withAccountsLeft(['cash'], isLeft: false);
      expect(back.leftAccounts, isEmpty);
      expect(back.plan.openings['bank'] ?? euro(0), euro(0));
    });

    test('one that comes back does not take the account another got', () async {
      final bank = (await draftOf(store)).choices.accounts['bank'];
      final draft = (await draftOf(store))
          .withAccountsLeft(['bank'], isLeft: true)
          .withAccount('cash', bank)
          .withAccountsLeft(['bank'], isLeft: false);
      expect(draft.choices.accounts, {'cash': bank});
    });

    test(
      'categories are removed together, and come back as proposed',
      () async {
        final first = await draftOf(store);
        const food = (categoryId: 'food', isIncome: false);
        const garden = (categoryId: 'garden', isIncome: false);
        MovingTarget target(MovingDraft draft, FormerUse use) => draft
            .categories
            .firstWhere((one) => one.proposal.use == use)
            .target;
        final out = first.withTargets([food, garden], const ToStart());
        expect(target(out, food), const ToStart());
        expect(
          out.plan.payments.map((one) => one.payment.row.categoryId),
          isNot(contains('garden')),
        );
        expect(of(out, 'bank').balance, of(first, 'bank').balance);
        // What came back for a category that is gone is not expected.
        expect(out.choices.repeats, isEmpty);
        final back = out.withTargets([food, garden], null);
        expect(target(back, garden), target(first, garden));
        expect(back.choices.repeats, {'rent'});
      },
    );

    test('a person who is removed is in no list but theirs', () async {
      final first = await draftOf(store);
      final out = first.withPeopleLeft(['Omar'], isLeft: true);
      expect(out.people.map((one) => one.name), isNot(contains('Omar')));
      expect(out.leftPeople.map((one) => one.name), ['Omar']);
      expect(out.lent, first.lent - 1);
      expect(out.gifts, isEmpty);
      expect(of(out, 'bank').balance, of(first, 'bank').balance);
      final back = (await again(out)).withPeopleLeft(['Omar'], isLeft: false);
      expect(back.people.map((one) => one.name), contains('Omar'));
    });

    test('an event is renamed, made one with another, and two again', () async {
      final first = await draftOf(
        store,
        formerFile(
          more: [
            for (final (at, day) in const [
              '2025-06-01', '2025-06-02', '2025-06-03', //
            ].indexed)
              FormerRow(
                id: 'y$at',
                kind: .expense,
                day: day,
                accountId: 'bank',
                amount: '40',
                categoryId: 'trip',
              ),
          ],
        ),
      );
      expect(first.events, hasLength(2));
      final named = first.withEventName(first.events.first, 'Portugal');
      expect(named.events.first.name, 'Portugal');
      expect(named.events.first.isOn, isTrue);
      final one = named.withEventsJoined(named.events, 'Deux étés');
      final both = one.events.single;
      expect(both.name, 'Deux étés');
      expect((both.first, both.last), (Day(2024, 6, 1), Day(2025, 6, 3)));
      expect(both.rowIds, hasLength(6));
      final two = one.withEventSeparated(both);
      expect(two.events, hasLength(2));
      expect(two.choices.events, hasLength(2));
      final none = one.withEventsOff(one.events);
      expect(none.choices.events, isEmpty);
      expect(none.events, hasLength(2));
      // One that is off keeps its name when it is on again in the same line.
      final off = named.withEvent(named.events.first, isOn: false);
      expect(off.events.first.isOn, isFalse);
    });

    test('an event of which nothing is brought in is not proposed', () async {
      final first = await draftOf(store);
      expect(first.events.single.rowIds, hasLength(3));
      final trip = first.categories
          .map((one) => one.proposal.use)
          .where((one) => one.categoryId == 'trip');
      final out = first.withTargets(trip, const ToStart());
      expect(out.events, isEmpty);
      final back = out.withTargets(trip, null);
      expect(back.events.single.rowIds, hasLength(3));
    });

    test('several that come back are one, or are not expected', () async {
      final first = await draftOf(
        store,
        formerFile(
          repeats: const [
            FormerRepeat(
              id: 'second',
              kind: .expense,
              pace: .monthly,
              next: '2027-01-09',
              accountId: 'bank',
              amount: '20',
            ),
          ],
        ),
      );
      expect(first.choices.repeats, {'rent', 'second'});
      final one = first.withRepeatsJoined({'rent', 'second'}, 'Garage')!;
      expect(one.choices.repeats, hasLength(1));
      final stays = one.repeats.singleWhere(
        (each) => one.choices.repeats.contains(each.repeat.id),
      );
      expect(one.repeatName(stays.repeat), 'Garage');
      // One that is not ticked comes after one that is.
      final ticked = first.withRepeatsOff(['rent']).withRepeatsJoined({
        'rent',
        'second',
      }, 'Garage')!;
      expect(ticked.choices.repeats, {'second'});
      // The rhythm of this one is not known.
      final faulty = first.repeats.singleWhere((each) => each.fault != null);
      final both = {'rent', faulty.repeat.id};
      expect(first.withRepeatsJoined(both, 'Garage')!.choices.repeats, {
        'rent',
        'second',
      });
      expect(first.withRepeatsJoined({faulty.repeat.id}, 'Garage'), isNull);
      expect(first.withRepeatsOff({'rent', 'second'}).choices.repeats, isEmpty);
    });

    test('what comes back has the name that was said', () async {
      final draft = (await draftOf(store)).withRepeatName('rent', 'Garage');
      final later = await again(draft);
      expect(later.repeatName(later.repeats.first.repeat), 'Garage');
    });

    test('nothing is learned, or from a day again', () async {
      final none = (await draftOf(store)).withNothingLearned();
      expect((await again(none)).choices.learnsNothing, isTrue);
      final since = none.withHabits(Day(2025, 1, 1));
      expect(since.choices.learnsNothing, isFalse);
      expect(since.choices.habitsSince, Day(2025, 1, 1));
    });
  });

  test(
    'three that are one can be three again, one of them by a text',
    () async {
      MovedPerson who(MovingDraft draft, String name) =>
          draft.people.singleWhere((one) => one.name == name);
      const use = (categoryId: 'marianne', isIncome: true);
      final said = (await draftOf(store)).withDoor(.history);
      final two = said.withName(who(said, 'Omar'), 'Mariane');
      final three = two
          .withName(who(two, 'Marianne'), 'Mariane')
          .withTarget(use, const ToNothing())
          .withText((use: use, text: ''), const ToLoans());
      final one = who(three, 'Mariane');
      expect(three.namesOf(one), hasLength(2));
      final apart = three.withSeparated(one);
      expect({for (final one in apart.people) one.name}, {'Mariane', 'Omar'});
    },
  );

  group('a clean start', () {
    Money euro(int minor) => Money(minor, Currency.of('EUR'));

    test(
      'leaves out what is closed, and ticks nothing that comes back',
      () async {
        final first = await draftOf(store);
        expect(first.choices.door, isNull);
        final clean = first.withDoor(.clean);
        expect(clean.isClean, isTrue);
        expect(clean.accounts.map((one) => one.account.id), [
          'bank',
          'cash',
          'tunis',
        ]);
        expect(clean.leftAccounts.single.isClosed, isTrue);
        expect(clean.choices.repeats, isEmpty);
        expect(clean.plan.payments, isEmpty);
        // One that is taken in, and one that is ticked, stay so.
        final said = clean
            .withAccountsLeft(['old'], isLeft: false)
            .withRepeat('rent', isOn: true);
        final later = await again(said);
        expect(later.leftAccounts, isEmpty);
        expect(later.choices.repeats, {'rent'});
        // And say nothing of the other way in.
        final history = later
            .withRepeat('rent', isOn: false)
            .withDoor(.history);
        expect(history.choices.repeats, {'rent'});
      },
    );

    test('keeps the doubles that were ticked for the other way in', () async {
      final file = formerFile(
        more: [
          for (final id in const ['o1', 'o2'])
            FormerRow(
              id: id,
              kind: .expense,
              day: '2024-03-10',
              accountId: 'old',
              amount: '7',
              text: 'pain',
            ),
        ],
      );
      final first = (await draftOf(store, file)).withDoor(.history);
      final double = first.doubles.firstWhere(
        (one) => one.payment.row.id == 'o2',
      );
      final said = first.withTakenOut([double.payment.row.id], isOn: true);
      expect(said.choices.takenOut, {'o2'});
      final back = said.withDoor(.clean).withDoor(.history);
      expect(back.choices.takenOut, {'o2'});
    });

    test('shows the gifts of an account that is closed', () async {
      FormerRow lent(String id, String text) => FormerRow(
        id: id,
        kind: .expense,
        day: '2024-09-01',
        accountId: 'old',
        amount: '70',
        categoryId: 'marianne',
        text: text,
      );
      final draft = (await draftOf(
        store,
        formerFile(more: [lent('n1', 'mariage'), lent('n2', 'avance')]),
      )).withDoor(.clean).withOwed('Marianne', isOwed: true);
      expect(draft.choices.gifts, contains('n1'));
      expect(draft.gifts.map((one) => one.payment.row.id), contains('n1'));
      // 30,00 came back and 70,00 were lent.
      expect(draft.owedInFile('Marianne')['EUR']!.minor, 4000);
      expect(
        draft.withGift('n1', isOn: false).owedInFile('Marianne')['EUR']!.minor,
        11000,
      );
      // In the other way in as well, where the account is removed.
      final other = draft.withDoor(.history).withAccountsLeft([
        'old',
      ], isLeft: true);
      expect(other.gifts.map((one) => one.payment.row.id), contains('n1'));
    });

    test('has the loans of a category that the other way in removes', () async {
      const omar = (categoryId: 'omar', isIncome: false);
      const back = (categoryId: 'omar', isIncome: true);
      final other = (await draftOf(store))
          .withDoor(.history)
          .withTargets([omar, back], const ToStart());
      expect(other.people.map((one) => one.name), isNot(contains('Omar')));
      final draft = other.withDoor(.clean);
      expect(draft.people.map((one) => one.name), contains('Omar'));
      expect(draft.gifts, hasLength(1));
      expect(
        draft.withDoor(.history).people.map((one) => one.name),
        isNot(contains('Omar')),
      );
    });

    test('leaves out a person who is removed', () async {
      final clean = (await draftOf(store))
          .withDoor(.clean)
          .withOwed('Omar', isOwed: true);
      expect(clean.plan.owed.keys, contains('Omar'));
      final out = clean.withPeopleLeft(['Omar'], isLeft: true);
      expect(out.people.map((one) => one.name), isNot(contains('Omar')));
      expect(out.plan.owed.keys, isNot(contains('Omar')));
      expect(out.leftPeople.map((one) => one.name), ['Omar']);
    });

    test('asks what is owed in all when something is open here too', () async {
      await store.loans.start(
        'Omar',
        euro(2000),
        Day(2026, 12, 10),
        testChange(),
      );
      final draft = (await draftOf(store))
          .withDoor(.clean)
          .withOwed('Omar', isOwed: true)
          .withOwed('Mariane', isOwed: true);
      expect(draft.openWith('omar').values.single.minor, 2000);
      expect(draft.openWith('Mariane'), isEmpty);
      expect(draft.unsaid.map((one) => one.name), ['Omar']);
      final said = draft.withOwedInAll('Omar', 'EUR', euro(4500));
      expect(said.unsaid, isEmpty);
      expect(said.plan.owed['Omar'], {'EUR': euro(4500)});
      expect(said.owedInFile('Omar'), draft.plan.owed['Omar']);
      expect((await again(said)).unsaid, isEmpty);
      // It was true of that backup and that day only.
      expect((await again(said, sha256: 'def')).unsaid, hasLength(1));
      expect(said.withOwedInAll('Omar', 'EUR', null).unsaid, hasLength(1));
    });

    test(
      'what was to come when the file was first read is not written',
      () async {
        final first = await draftOf(store);
        expect(first.toWrite().readAt, testNow.toUtc());
        await store.settings.write(
          .movingAnswers,
          first.toAnswers(),
          now: testNow.toUtc(),
        );
        final later = MovingDraft.of(
          file: formerFile(
            more: const [
              FormerRow(
                id: 'z1',
                kind: .expense,
                day: '2026-12-28',
                accountId: 'bank',
                amount: '11',
              ),
            ],
          ),
          today: Day(2027, 1, 22),
          now: testNow.toUtc().add(const Duration(days: 31)),
          ground: first.ground,
          saved: first.toAnswers(),
        );
        expect(later.toWrite().readAt, testNow.toUtc());
        expect(
          later.reading.payments.map((one) => one.row.id),
          isNot(contains('z1')),
        );
      },
    );
  });

  group('who was brought in before', () {
    /// Writes [draft], and keeps its answers as the page does.
    Future<String> write(MovingDraft draft) async {
      final batch = await store.moving.save(
        draft.toWrite(),
        testChange(),
        stamp: (await store.moving.preview(
          draft.toWrite(),
          today: testDay,
          somebody: 'Quelqu’un',
        )).stamp,
        words: MovingWords(
          language: 'fr',
          somebody: 'Quelqu’un',
          countryOf: (currency) => Place.ofCurrency(currency).code,
        ),
      );
      await store.settings.write(
        .movingAnswers,
        draft.written.toAnswers(),
        now: testNow.toUtc(),
      );
      return batch;
    }

    Future<String> idOf(String name) async => (await store.people.watch().first)
        .singleWhere((one) => one.name == name)
        .id;

    Future<void> rename(String from, String to) async =>
        await store.people.rename(await idOf(from), to, testChange());

    MovedPerson of(MovingDraft draft, String name) =>
        draft.people.singleWhere((one) => one.name == name);

    Set<String> names(MovingDraft draft) => {
      for (final one in draft.people) one.name,
    };

    Future<void> undo() async => await store.moving.undo(
      (await store.moving.watch().first)!.id,
      testChange(),
    );

    setUp(
      () async => await write(
        (await draftOf(store))
            .withDoor(.clean)
            .withOwed('Omar', isOwed: true)
            .withOwed('Mariane', isOwed: true),
      ),
    );

    test('and has another name here since is that one', () async {
      await rename('Omar', 'Omar B.');
      final next = (await draftOf(store)).withDoor(.history);
      expect(names(next), {'Omar B.', 'Mariane', 'Marianne'});
      // What is in the file is theirs.
      expect(next.owedInFile('Omar B.'), isNotEmpty);
      // The one of after, too.
      final later = await again(next);
      await rename('Omar B.', 'Omar C.');
      expect(names(await again(later)), {'Omar C.', 'Mariane', 'Marianne'});
    });

    test('is each that one, though they changed names', () async {
      await rename('Omar', 'Omar B.');
      await rename('Mariane', 'Omar');
      final first = await draftOf(store);
      final next = await again(await again(first));
      expect(names(next), {'Omar B.', 'Omar', 'Marianne'});
      expect(of(next, 'Omar B.').categoryIds, {'omar'});
      expect(of(next, 'Omar').categoryIds, {'mariane'});
    });

    test('keeps that name, whatever the page says', () async {
      final next = await draftOf(store);
      final omar = of(next, 'Omar');
      expect(next.isHere(omar), isTrue);
      expect(names(next.withName(omar, 'Omar B.')), names(next));
      // Somebody new becomes that one, never the other way round.
      final fresh = of(next, 'Marianne');
      expect(next.isHere(fresh), isFalse);
      expect(next.canJoin(['Omar', 'Marianne']), isTrue);
      expect(next.canJoin(['Omar', 'Mariane']), isFalse);
      expect(next.nameOfHere(['Marianne', 'Omar']), 'Omar');
      final one = next.withName(fresh, 'Omar');
      expect(names(one), {'Omar', 'Mariane'});
      expect(names(one.withSeparated(of(one, 'Omar'))), {
        'Omar',
        'Mariane',
        'Marianne',
      });
      expect(next.alike, [('Mariane', 'Marianne')]);
      final same = next.withAlike('Marianne', 'Mariane', isOne: true);
      expect(names(same), {'Omar', 'Mariane'});
      // And follows them from then on.
      await rename('Mariane', 'Maria');
      expect(names(await again(same)), {'Omar', 'Maria'});
    });

    test('are not two when they are one here', () async {
      await store.people.merge(
        from: await idOf('Omar'),
        into: await idOf('Mariane'),
        change: testChange(),
      );
      final next = await draftOf(store);
      final one = of(next, 'Mariane');
      expect(one.categoryIds, {'omar', 'mariane'});
      expect(next.namesOf(one), isNotEmpty);
      // The user says that they are two all the same: the one of that name
      // stays who is here.
      final two = await again(next.withSeparated(one));
      expect(names(two), {'Mariane', 'Omar', 'Marianne'});
      expect(two.isHere(of(two, 'Mariane')), isTrue);
      expect(two.isHere(of(two, 'Omar')), isFalse);
      // Neither has that name in the file any more: the first stays who is
      // here.
      await rename('Mariane', 'Mariane B.');
      final third = await draftOf(store);
      final apart = third.withSeparated(of(third, 'Mariane B.'));
      expect(names(apart), {'Mariane B.', 'Omar', 'Marianne'});
      expect(of(apart, 'Mariane B.').categoryIds, {'mariane'});
    });

    test('are two again with a loan that names nobody too', () async {
      await undo();
      final first = (await draftOf(store)).withDoor(.history);
      final row = first.unnamed.single.row.id;
      await write(first.withRowPerson(row, 'Mariane'));
      await store.people.merge(
        from: await idOf('Omar'),
        into: await idOf('Mariane'),
        change: testChange(),
      );
      await rename('Mariane', 'Mariane B.');
      final next = await draftOf(store);
      expect(next.choices.rowPeople, {row: 'Mariane B.'});
      final apart = await again(
        next.withSeparated(of(next, 'Mariane B.')),
        sha256: 'def',
      );
      expect(names(apart), {'Mariane B.', 'Omar', 'Marianne'});
      expect(of(apart, 'Mariane B.').categoryIds, {'mariane'});
      expect(apart.choices.rowPeople, {row: 'Mariane B.'});
      expect(apart.owedInFile('Mariane B.')['EUR']!.minor, 9500);
      expect(apart.owedInFile('Omar')['EUR']!.minor, 2500);
    });

    test('are two again, the loan that names nobody with its own', () async {
      await undo();
      final first = (await draftOf(store)).withDoor(.history);
      final row = first.unnamed.single.row.id;
      await write(first.withRowPerson(row, 'Omar'));
      await store.people.merge(
        from: await idOf('Omar'),
        into: await idOf('Mariane'),
        change: testChange(),
      );
      final next = await draftOf(store);
      expect(next.choices.rowPeople, {row: 'Mariane'});
      final apart = next.withSeparated(of(next, 'Mariane'));
      expect(names(apart), {'Mariane', 'Omar', 'Marianne'});
      expect(apart.choices.rowPeople, {row: 'Omar'});
      expect(apart.owedInFile('Mariane')['EUR']!.minor, 8000);
      expect(apart.owedInFile('Omar')['EUR']!.minor, 4000);
    });

    test('a loan that was over is open with another', () async {
      final first = (await draftOf(store)).withDoor(.history);
      final row = first.unnamed.single.row.id;
      final said = MovingDraft.of(
        file: first.file,
        today: testDay,
        now: testNow.toUtc(),
        ground: first.ground,
        saved: first
            .withRowPerson(row, 'Omar')
            .toAnswers()
            .replaceFirst('"settled_parts":[]', '"settled_parts":["row:$row"]'),
      );
      expect(said.owedInFile('Omar')['EUR']!.minor, 2500);
      final next = said.withRowPerson(row, 'Mariane');
      expect(next.owedInFile('Mariane')['EUR']!.minor, 9500);
    });

    test('and was made one with another on the page can be two', () async {
      await undo();
      await store.loans.start(
        'Mariane',
        Money(900, Currency.of('EUR')),
        testDay,
        testChange(),
      );
      final first = await draftOf(store);
      await write(
        first
            .withAlike('Mariane', 'Marianne', isOne: true)
            .withOwed('Mariane', isOwed: true),
      );
      await undo();
      final next = await draftOf(store);
      final one = of(next, 'Mariane');
      expect(one.categoryIds, {'mariane', 'marianne'});
      final two = await again(next.withSeparated(one));
      expect(names(two), {'Mariane', 'Marianne', 'Omar'});
      expect(of(two, 'Mariane').categoryIds, {'mariane'});
      await write(two);
      expect({
        for (final one in await store.people.watch().first) one.name,
      }, containsAll(['Mariane', 'Marianne']));
    });

    test('and has the name of another here since is that other one', () async {
      await undo();
      await write(
        (await draftOf(store))
            .withDoor(.clean)
            .withOwed('Omar', isOwed: false)
            .withOwed('Mariane', isOwed: true),
      );
      // What rests on her keeps her here.
      await store.loans.start(
        'Mariane',
        Money(100, Currency.of('EUR')),
        testDay,
        testChange(),
      );
      await rename('Mariane', 'Omar');
      await undo();
      final next = await draftOf(store);
      final apart = next.withSeparated(of(next, 'Omar'));
      expect(names(apart), {'Mariane', 'Omar', 'Marianne'});
      expect(of(apart, 'Mariane').isOwed, isTrue);
      expect(apart.owedInFile('Mariane')['EUR']!.minor, 8000);
      expect(of(apart, 'Omar').isOwed, isFalse);
      // Two of one name are one: nobody is there twice.
      await write(apart);
      final here = await store.people.watch().first;
      expect(here.where((one) => one.name == 'Omar'), hasLength(1));
      expect(here.where((one) => one.name == 'Mariane'), hasLength(1));
    });

    test('and was settled is so still, once made one with another', () async {
      await undo();
      await store.loans.start(
        'Mariane',
        Money(900, Currency.of('EUR')),
        testDay,
        testChange(),
      );
      await write(
        (await draftOf(store))
            .withDoor(.history)
            .withOwed('Omar', isOwed: false)
            .withOwed('Mariane', isOwed: true),
      );
      await store.people.merge(
        from: await idOf('Omar'),
        into: await idOf('Mariane'),
        change: testChange(),
      );
      await undo();
      final next = await draftOf(store);
      final one = of(next, 'Mariane');
      expect(one.categoryIds, {'omar', 'mariane'});
      // 80,00 to Mariane. The 25,00 of Omar were over.
      expect(next.owedInFile('Mariane')['EUR']!.minor, 8000);
      expect((await again(next)).owedInFile('Mariane')['EUR']!.minor, 8000);
      final two = next.withSeparated(one);
      expect(of(two, 'Mariane').isOwed, isTrue);
      expect(of(two, 'Omar').isOwed, isFalse);
      // Unless the user says since that all of it is owed.
      final all = next
          .withOwed('Mariane', isOwed: false)
          .withOwed('Mariane', isOwed: true);
      expect(all.owedInFile('Mariane')['EUR']!.minor, 10500);
      expect((await again(all)).owedInFile('Mariane')['EUR']!.minor, 10500);
    });

    test('is the one for whom something was bought', () async {
      await store.moving.undo(
        (await store.moving.watch().first)!.id,
        testChange(),
      );
      const use = (categoryId: 'food', isIncome: false);
      final said = (await draftOf(store))
          .withDoor(.history)
          .withTarget(use, const ToSomeone('Lina'));
      await write(said);
      await rename('Lina', 'Lina B.');
      final next = await draftOf(store);
      expect(next.choices.targets[use], const ToSomeone('Lina B.'));
      // It was for somebody else: that is said of the file, not of Lina.
      final other = next.withTarget(use, const ToSomeone('Sara'));
      expect(
        (await again(other)).choices.targets[use],
        const ToSomeone('Sara'),
      );
      expect(
        other
            .withTarget(use, const ToNothing())
            .withTarget(use, const ToSomeone('Lina'))
            .choices
            .targets[use],
        const ToSomeone('Lina'),
      );
      // Once it is written, Sara is the one.
      await store.moving.undo(
        (await store.moving.watch().first)!.id,
        testChange(),
      );
      await write(await again(other));
      await rename('Sara', 'Sara B.');
      expect(
        (await draftOf(store)).choices.targets[use],
        const ToSomeone('Sara B.'),
      );
    });

    test('is not the one of a loan that the user says is not theirs', () async {
      await store.moving.undo(
        (await store.moving.watch().first)!.id,
        testChange(),
      );
      final first = (await draftOf(store)).withDoor(.history);
      final row = first.unnamed.single.row.id;
      await write(first.withRowPerson(row, 'Lina'));
      await rename('Lina', 'Lina B.');
      final next = await draftOf(store);
      expect(next.choices.rowPeople, {row: 'Lina B.'});
      final other = next.withRowPerson(row, 'Omar');
      expect((await again(other)).choices.rowPeople, {row: 'Omar'});
    });

    test('is not the one again after an undo of that', () async {
      await undo();
      await store.loans.start(
        'Lina',
        Money(900, Currency.of('EUR')),
        testDay,
        testChange(),
      );
      final first = (await draftOf(store)).withDoor(.history);
      final row = first.unnamed.single.row.id;
      await write(first.withRowPerson(row, 'Lina'));
      await undo();
      // It was Nabil, whom nobody knows here.
      final other = (await draftOf(store))
          .withRowPerson(row, 'Nabil')
          .withOwed('Nabil', isOwed: true);
      await write(other);
      await undo();
      expect(
        (await store.people.watch().first).map((one) => one.name),
        isNot(contains('Nabil')),
      );
      final next = await draftOf(store);
      expect(next.choices.rowPeople, {row: 'Nabil'});
      // And nothing is owed by the one who was settled.
      expect(next.choices.stillOwed, other.choices.stillOwed);
      expect(next.choices.stillOwed, isNot(contains(formerKey('Lina'))));
    });

    test('a balance that was typed is asked again', () async {
      final said = (await draftOf(store))
          .withRealBalance('bank', Money(10000, Currency.of('EUR')))
          .withOwedInAll('Omar', 'EUR', Money(500, Currency.of('EUR')));
      expect((await again(said)).choices.realBalances, {'bank': 10000});
      final next = await again(said.written);
      expect(next.choices.realBalances, isEmpty);
      expect(next.choices.owedInAll, isEmpty);
      expect(next.choices.stillOwed, said.choices.stillOwed);
    });
  });

  test('answers that cannot be read are asked again', () async {
    for (final bad in ['', '{', '[]', '{"sha256": 3}']) {
      await store.settings.write(.movingAnswers, bad, now: testNow.toUtc());
      expect((await draftOf(store)).choices.events, hasLength(1));
    }
  });
}
