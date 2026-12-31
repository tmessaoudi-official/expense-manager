import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ui/foresight/safe_figure.dart';
import 'package:expense_manager/ui/foresight/safe_screen.dart';
import 'package:expense_manager/ui/series/upcoming_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

final Currency _eur = Currency.of('EUR');
Money _euros(int minor) => Money(minor, _eur);

/// What can be spent until the next income (`FOR-001`). Today is Tuesday 22
/// December 2026.
void main() {
  const tall = Size(412, 1600);

  Future<String> bank(Store store, [int minor = 100000]) async {
    await fillOwner(store);
    return await store.accounts.save(
      Account(
        name: 'Compte courant',
        type: AccountType.current,
        country: 'FR',
        opening: _euros(minor),
        openingDay: Day(2026, 1, 1),
      ),
      testChange(),
    );
  }

  Future<String> plan(
    Store store,
    String account,
    int days,
    Money price, {
    String payee = 'Loyer',
    SeriesKind kind = SeriesKind.bill,
    bool isCountedOn = true,
  }) async {
    final day = testDay.addDays(days);
    return (await store.series.create(
      (
        kind: kind,
        name: null,
        categoryId: null,
        isAutopay: true,
        noticeDays: null,
        commitmentEndsOn: null,
        plannedEndOn: null,
        isReminderOn: false,
        leadDays: 3,
        isCountedOn: isCountedOn,
        isEstimateCounted: true,
        isUseAsked: true,
      ),
      (
        first: day,
        recurrence: Monthly(day: day.day),
        price: price,
        accountId: account,
        toAccountId: null,
        payee: payee,
        isAmountVariable: false,
        careful: null,
        isChargeUnknown: false,
        trial: null,
      ),
      testChange(),
    )).id;
  }

  Future<void> pay(
    Store store,
    String account,
    int days,
    int minor, [
    String? payee,
  ]) => store.entries.save([
    Payment(
      accountId: account,
      day: testDay.addDays(days),
      amount: _euros(minor),
      splits: [Split(amount: _euros(minor))],
      payee: payee,
    ),
  ], testChange());

  List<String> figure(WidgetTester tester) =>
      linesOf(tester, find.byType(SafeFigure));

  testWidgets('without anything planned it is what the accounts hold', (
    tester,
  ) async {
    await showApp(tester, phone: tall, ledger: bank);
    expect(figure(tester), [
      'Euro : à dépenser',
      '1 000,00 €',
      'Rien à payer d’ici là',
      'Aucun revenu prévu. Compté sur 30 jours',
      '33,33 € par jour',
    ]);
  });

  testWidgets('of a purchase to come, the part of the account is said', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) => fillCovered(store, day: testDay.addDays(1)),
    );
    await tapAndSettle(tester, find.byType(SafeFigure).first);
    final lines = linesOf(tester, find.byType(SafeScreen));
    expect(lines.join(' '), contains('-22,00 €'));
    expect(lines.join(' '), isNot(contains('-32,00 €')));
  });

  testWidgets('of two accounts that count, each part has its line', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        await fillCovered(store, day: testDay.addDays(1));
        final card = (await store.accounts.watch().first).firstWhere(
          (one) => one.name == 'Carte resto',
        );
        await store.accounts.save(
          Account(
            id: card.id,
            name: card.name,
            type: card.type,
            country: card.country,
            opening: card.opening,
            openingDay: card.openingDay,
            limits: card.limits,
          ),
          testChange(),
        );
      },
    );
    await tapAndSettle(tester, find.byType(SafeFigure).first);
    final lines = linesOf(tester, find.byType(SafeScreen)).join(' ');
    expect(lines, allOf(contains('-10,00 €'), contains('-22,00 €')));
    expect(
      lines,
      allOf(contains('déc. · Carte'), contains('déc. · Compte courant')),
    );
    expect(lines, isNot(contains('-32,00 €')));
  });

  testWidgets('bills are taken off until the next income', (tester) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        final account = await bank(store);
        await plan(store, account, 4, _euros(60000));
        await plan(
          store,
          account,
          10,
          _euros(210000),
          payee: 'Employeur',
          kind: SeriesKind.income,
        );
        await pay(store, account, 0, -1000, 'Boulangerie');
      },
    );
    expect(figure(tester), [
      'Euro : à dépenser',
      '390,00 €',
      'Ce qui est prévu est couvert',
      'Jusqu’au 1er janv. 2027 : Employeur',
      '40,00 € par jour, encore 30,00 € aujourd’hui',
      '990,00 € sur vos comptes',
    ]);
    // Each amount opens what it comes from.
    await tapAndSettle(tester, find.byType(SafeFigure));
    final page = find.byType(SafeScreen);
    final lines = linesOf(tester, page);
    expect(lines, containsAllInOrder(['Sur vos comptes', '990,00 €']));
    expect(lines, containsAllInOrder(['Loyer', '26 déc.', '-600,00 €']));
    expect(
      lines,
      containsAllInOrder([
        'À dépenser',
        '390,00 €',
        'Par jour',
        'Pour 10 jours, aujourd’hui compris',
        'Calculé avec les 10,00 € dépensés aujourd’hui',
        '40,00 €',
        'Encore aujourd’hui',
        'Dépensé aujourd’hui sans être prévu : 10,00 €',
        '30,00 €',
      ]),
    );
    await tapAndSettle(tester, find.text('Loyer'));
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('what does not suffice says how much is missing', (tester) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        final account = await bank(store, 50000);
        await plan(store, account, 4, _euros(60000));
      },
    );
    expect(figure(tester), [
      'Euro : à dépenser',
      // Twice: the one after a month is before an income too.
      '-700,00 €',
      'Il manque 700,00 €',
      'Aucun revenu prévu. Compté sur 46 jours',
      '500,00 € sur vos comptes',
    ]);
    expect(
      find.descendant(
        of: find.byType(SafeFigure),
        matching: find.byIcon(Icons.error_outline),
      ),
      findsOneWidget,
    );
  });

  testWidgets('what the reserve can pay is not missing', (tester) async {
    late Store store;
    await showApp(
      tester,
      phone: tall,
      ledger: (it) async {
        store = it;
        final account = await bank(store, 40000);
        await plan(store, account, 4, _euros(15000));
        await store.foresight.keepAside(_euros(20000), testChange());
      },
    );
    // Two rents: 100,00 are left, of the 200,00 that are kept.
    expect(
      figure(tester),
      containsAllInOrder([
        '-100,00 €',
        'Prend 100,00 € sur votre réserve de 200,00 €',
      ]),
    );
    expect(says('Il manque'), findsNothing);
    // One of 105,00 more, and the reserve is not enough either.
    await readLedger(
      tester,
      store.accounts.watch().first.then(
        (all) => plan(store, all.single.id!, 5, _euros(5500), payee: 'Eau'),
      ),
    );
    await letLedgerWork(tester);
    expect(
      figure(tester),
      containsAllInOrder([
        '-210,00 €',
        'Il manque 10,00 €, même avec votre réserve de 200,00 €',
      ]),
    );
  });

  testWidgets('what is short has no longer pace on its page either', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        final account = await bank(store);
        // 60,00 are left, for 65,00 that come before an income. After it the
        // money has to last longer, with less for each day.
        await pay(store, account, 0, -4000, 'Boulangerie');
        await pay(store, account, -1, -90000, 'Voyage');
        await plan(store, account, 2, _euros(6500), payee: 'Eau');
        await plan(
          store,
          account,
          3,
          _euros(20000),
          payee: 'Employeur',
          kind: SeriesKind.income,
        );
        await plan(store, account, 20, _euros(9500), payee: 'Énergie');
      },
    );
    await tapAndSettle(tester, find.byType(SafeFigure));
    final lines = linesOf(tester, find.byType(SafeScreen));
    expect(lines, containsAllInOrder(['À dépenser', '-5,00 €']));
    expect(lines.where((line) => line.contains('À répartir')), isEmpty);
    expect(lines.where((line) => line.startsWith('Compté aussi')), isEmpty);
  });

  testWidgets('what is short has no amount a day on its page either', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        final account = await bank(store, 70000);
        await plan(store, account, 4, _euros(60000));
        // What was spent today is a part of a day, not money that is left.
        await pay(store, account, 0, -20000, 'Boulangerie');
      },
    );
    await tapAndSettle(tester, find.byType(SafeFigure));
    final lines = linesOf(tester, find.byType(SafeScreen));
    expect(lines, containsAllInOrder(['À dépenser', '-700,00 €']));
    expect(lines, isNot(contains('Par jour')));
    expect(lines, isNot(contains('À répartir sur 46 jours')));
  });

  testWidgets('more than the day had is said', (tester) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async => await pay(store, await bank(store), 0, -10000),
    );
    expect(
      figure(tester),
      contains(
        '33,33 € par jour, dépassé de 66,67 € '
        'aujourd’hui',
      ),
    );
    await tapAndSettle(tester, find.byType(SafeFigure));
    expect(
      linesOf(tester, find.byType(SafeScreen)),
      containsAllInOrder(['Dépassé aujourd’hui', '66,67 €']),
    );
  });

  testWidgets('an entry of a day to come opens from there', (tester) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async =>
          await pay(store, await bank(store), 5, -30000, 'Voyage'),
    );
    expect(figure(tester)[1], '700,00 €');
    await tapAndSettle(tester, find.byType(SafeFigure));
    await waitFor(tester, find.text('Voyage'));
    expect(says('27 déc.'), findsWidgets);
    await tapAndSettle(tester, find.text('Voyage'));
    expect(find.byType(SafeScreen), findsNothing);
  });

  testWidgets('a reserve is kept out, and an undo gives it back', (
    tester,
  ) async {
    await showApp(tester, phone: tall, ledger: bank);
    await tapAndSettle(tester, find.byType(SafeFigure));
    await tapAndSettle(tester, find.text('Garder une réserve'));
    await answer(tester, '300');
    await waitFor(tester, find.text('Réserve'));
    expect(
      linesOf(tester, find.byType(SafeScreen)),
      containsAllInOrder(['-300,00 €', 'À dépenser', '700,00 €']),
    );
    await tester.tap(find.text('Annuler'));
    await waitFor(tester, find.text('Garder une réserve'));
  });

  testWidgets('an income is counted on until the user says otherwise', (
    tester,
  ) async {
    final store = await showApp(
      tester,
      phone: tall,
      ledger: (store) async => await plan(
        store,
        await bank(store),
        10,
        _euros(210000),
        payee: 'Employeur',
        kind: SeriesKind.income,
      ),
    );
    expect(figure(tester), contains('Jusqu’au 1er janv. 2027 : Employeur'));
    await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
    await tapAndSettle(tester, find.widgetWithText(SeriesTile, 'Employeur'));
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    final toggle = find.widgetWithText(SwitchListTile, 'Je compte dessus');
    await findAndTap(tester, toggle);
    await save(tester);
    final all = await readLedger(tester, store.series.watch(testDay).first);
    expect(all.single.facts.isCountedOn, isFalse);
  });

  testWidgets('a payment without a rate is told, not forgotten', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async => await plan(
        store,
        await bank(store),
        3,
        Money(1000, Currency.of('USD')),
      ),
    );
    expect(figure(tester), contains('Sans 2 paiements dont le taux manque'));
    await tapAndSettle(tester, find.byType(SafeFigure));
    expect(
      linesOf(tester, find.byType(SafeScreen)),
      allOf(
        containsAllInOrder(['Taux manquant, non retiré', 'Loyer']),
        isNot(contains('Rien à payer d’ici là')),
      ),
    );
  });

  testWidgets('an income that is late is told, and not counted', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async => await plan(
        store,
        await bank(store),
        -12,
        _euros(210000),
        payee: 'Employeur',
        kind: SeriesKind.income,
      ),
    );
    expect(figure(tester)[1], '1 000,00 €');
    await tapAndSettle(tester, find.byType(SafeFigure));
    expect(
      linesOf(tester, find.byType(SafeScreen)),
      containsAllInOrder([
        'Attendu, pas encore arrivé, non compté',
        'Employeur',
      ]),
    );
  });

  testWidgets('a small income hides no rent', (tester) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        final account = await bank(store);
        await plan(
          store,
          account,
          2,
          _euros(2000),
          payee: 'Remise',
          kind: SeriesKind.income,
        );
        await plan(store, account, 5, _euros(90000));
        await plan(
          store,
          account,
          12,
          _euros(210000),
          payee: 'Employeur',
          kind: SeriesKind.income,
        );
      },
    );
    expect(figure(tester)[1], '120,00 €');
    expect(figure(tester), contains('Jusqu’au 3 janv. 2027 : Employeur'));
    await tapAndSettle(tester, find.byType(SafeFigure));
    expect(
      linesOf(tester, find.byType(SafeScreen)),
      containsAllInOrder([
        'Revenus prévus, au plus bas',
        'Remise',
        '24 déc.',
        '+20,00 €',
        'Retiré jusqu’au 2 janv. 2027',
        'Loyer',
      ]),
    );
  });

  testWidgets('a day lasts through the bill that a small income precedes', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        final account = await bank(store, 50000);
        for (final (days, minor, payee, kind) in [
          (2, 10000, 'Remise', SeriesKind.income),
          (20, 9000, 'Eau', SeriesKind.bill),
          (30, 210000, 'Employeur', SeriesKind.income),
        ]) {
          await plan(
            store,
            account,
            days,
            _euros(minor),
            payee: payee,
            kind: kind,
          );
        }
      },
    );
    expect(
      figure(tester),
      containsAllInOrder([
        '500,00 €',
        'Jusqu’au 24 déc. : Remise',
        '17,00 € par jour',
        'Le montant par jour compte jusqu’au 20 janv. 2027',
      ]),
    );
    await tapAndSettle(tester, find.byType(SafeFigure));
    expect(
      linesOf(tester, find.byType(SafeScreen)),
      containsAllInOrder([
        'À dépenser',
        '500,00 €',
        'Par jour',
        'Pour 30 jours, aujourd’hui compris',
        '17,00 €',
        'Compté aussi pour le montant par jour, jusqu’au 20 janv. 2027',
        'À dépenser',
        '500,00 €',
        'Remise',
        '+100,00 €',
        'Eau',
        '-90,00 €',
        'À répartir sur 30 jours',
        '510,00 €',
      ]),
    );
  });

  testWidgets('the bill after the only income is counted, and says so', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        final account = await bank(store, 200000);
        await plan(
          store,
          account,
          2,
          _euros(2000),
          payee: 'Remise',
          kind: SeriesKind.income,
        );
        await plan(store, account, 5, _euros(90000));
      },
    );
    // Both come twice.
    expect(figure(tester)[1], '240,00 €');
    expect(
      figure(tester),
      contains(
        'Compté jusqu’au 5 févr. 2027, avec les revenus prévus d’ici là',
      ),
    );
  });

  testWidgets('an income without a rate, and money from savings, are named', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        final account = await bank(store);
        await plan(
          store,
          account,
          2,
          Money(10000, Currency.of('USD')),
          payee: 'Client',
          kind: SeriesKind.income,
        );
        await plan(store, account, 5, _euros(90000));
        await plan(
          store,
          account,
          12,
          _euros(210000),
          payee: 'Employeur',
          kind: SeriesKind.income,
        );
        final aside = await store.accounts.save(
          Account(
            name: 'Livret',
            type: AccountType.savings,
            country: 'FR',
            opening: _euros(500000),
            openingDay: Day(2026, 1, 1),
            isOnBudget: false,
          ),
          testChange(),
        );
        await store.entries.save([
          Transfer(
            fromId: aside,
            toId: account,
            day: testDay.addDays(4),
            sent: _euros(30000),
            received: _euros(30000),
          ),
        ], testChange());
      },
    );
    expect(figure(tester)[1], '100,00 €');
    await tapAndSettle(tester, find.byType(SafeFigure));
    final lines = linesOf(tester, find.byType(SafeScreen));
    expect(
      lines,
      containsAllInOrder([
        'Revenu dont le taux manque, non compté',
        'Client',
        'Argent attendu d’ailleurs, non compté',
      ]),
    );
  });
}
