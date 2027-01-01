import 'package:engines/engines.dart';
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

  test('answers that cannot be read are asked again', () async {
    for (final bad in ['', '{', '[]', '{"sha256": 3}']) {
      await store.settings.write(.movingAnswers, bad, now: testNow.toUtc());
      expect((await draftOf(store)).choices.events, hasLength(1));
    }
  });
}
