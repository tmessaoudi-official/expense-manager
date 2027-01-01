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

  test('two names of one person are one, or are not asked again', () async {
    final draft = await draftOf(store);
    expect(draft.alike, [('Mariane', 'Marianne')]);
    final one = draft.withAlike('Mariane', 'Marianne', isOne: true);
    expect(one.alike, isEmpty);
    expect(one.people.map((each) => each.name), ['Omar', 'Mariane']);
    expect(one.people.last.count, 2);
    final two = draft.withAlike('Mariane', 'Marianne', isOne: false);
    expect(two.alike, isEmpty);
    expect(two.people, hasLength(3));
  });

  test('a loan that names nobody is given a name', () async {
    final draft = await draftOf(store);
    final row = draft.unnamed.single.row.id;
    final named = draft.withRowPerson(row, 'Omar');
    expect(named.unnamed.single.row.id, row);
    expect(named.personOf(named.unnamed.single), 'Omar');
    final omar = named.people.firstWhere((one) => one.name == 'Omar');
    expect(omar.count, 3);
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
