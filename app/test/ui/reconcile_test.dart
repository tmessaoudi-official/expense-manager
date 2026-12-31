import 'package:engines/engines.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// `LED-010`, as the user meets it. The account holds 3 937,75 €.
void main() {
  Future<Store> open(
    WidgetTester tester, {
    String account = 'Compte courant',
    Future<void> Function(Store) ledger = fillLedger,
  }) async {
    final store = await showApp(
      tester,
      ledger: ledger,
      phone: const Size(412, 1600),
    );
    await tapAndSettle(tester, find.text(account));
    await tapAndSettle(tester, find.text('Rapprocher d’un relevé'));
    return store;
  }

  Future<void> state(WidgetTester tester, String balance) async {
    await tapAndSettle(tester, find.text('Solde écrit sur le relevé'));
    await answer(tester, balance);
  }

  Finder button(String text) =>
      find.ancestor(of: says(text), matching: find.byType(FilledButton));
  Finder lineOf(String payee) => find.widgetWithText(EntryTile, payee);
  Future<void> toggle(WidgetTester tester, String payee) => tapAndSettle(
    tester,
    find.descendant(of: lineOf(payee), matching: find.byType(Checkbox)),
  );

  Future<Map<String?, EntryStatus>> statuses(
    WidgetTester tester,
    Store store,
  ) async => {
    for (final entry in await entries(tester, store))
      if (entry case Payment(:final payee?, :final status)) payee: status,
  };

  Future<AccountBalance> held(WidgetTester tester, Store store) async =>
      (await readLedger(
        tester,
        store.accounts.watchBalances(testDay).first,
      )).firstWhere((held) => held.account.name == 'Compte courant');

  testWidgets('a balance that agrees confirms the account', (tester) async {
    final store = await open(tester);
    expect(
      tester
          .widget<FilledButton>(button('Entrez le solde du relevé'))
          .onPressed,
      isNull,
    );
    await state(tester, '3937,75');
    expect(find.text('Tout correspond.'), findsOneWidget);
    await tapAndSettle(tester, button('Confirmer 4 opérations'));
    expect(says('Relevé du 22 déc. : 3 937,75 €'), findsOneWidget);
    expect((await held(tester, store)).statement?.day, testDay);
    expect(await statuses(tester, store), {
      'Épicerie Barbès': EntryStatus.reconciled,
      'Le Marché du coin': EntryStatus.reconciled,
      'Dar El Marsa': EntryStatus.pending,
    });
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.account_balance_outlined));
    expect(says('relevé du 22 déc.'), findsOneWidget);
  });

  testWidgets('what is not on the statement is found, left out, and stays '
      'open', (tester) async {
    final store = await open(tester);
    await state(tester, '3969,90');
    expect(
      says('Le relevé a 32,15 € de plus que l’application.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(button('Il reste un écart de 32,15 €'))
          .onPressed,
      isNull,
    );
    expect(says('Mettre le solde de départ'), findsNothing);
    expect(
      find.descendant(
        of: lineOf('Épicerie Barbès'),
        matching: says('pas encore sur le relevé ?'),
      ),
      findsOneWidget,
    );
    expect(says('pas encore sur le relevé ?'), findsOneWidget);
    await toggle(tester, 'Épicerie Barbès');
    expect(find.text('Tout correspond.'), findsOneWidget);
    expect(find.text('Ce qui peut l’expliquer'), findsNothing);
    // Back, and out again.
    await toggle(tester, 'Épicerie Barbès');
    expect(find.text('Tout correspond.'), findsNothing);
    await toggle(tester, 'Épicerie Barbès');
    await tapAndSettle(tester, button('Confirmer 3 opérations'));
    expect(await statuses(tester, store), {
      'Épicerie Barbès': EntryStatus.pending,
      'Le Marché du coin': EntryStatus.reconciled,
      'Dar El Marsa': EntryStatus.pending,
    });
    expect(
      (await held(tester, store)).statement?.balance,
      Money(396990, Currency.of('EUR')),
    );
    expect((await held(tester, store)).agrees, isTrue);
  });

  testWidgets('a balance below zero is one', (tester) async {
    await open(tester);
    await state(tester, '100');
    expect(says('Le relevé a 3 837,75 € de moins'), findsOneWidget);
    await tapAndSettle(tester, find.text('Ce solde est négatif'));
    expect(says('Le relevé a 4 037,75 € de moins'), findsOneWidget);
  });

  testWidgets('an account that owes is taken for one that still does', (
    tester,
  ) async {
    await open(
      tester,
      account: 'Visa',
      ledger: (store) async {
        await fillLedger(store);
        await store.accounts.save(
          Account(
            name: 'Visa',
            type: AccountType.card,
            country: 'FR',
            opening: Money(-5000, Currency.of('EUR')),
            openingDay: Day(2026, 12, 1),
          ),
          testChange(),
        );
      },
    );
    await state(tester, '50');
    expect(find.text('Tout correspond.'), findsOneWidget);
    expect(button('Enregistrer ce relevé'), findsOneWidget);
  });

  testWidgets('without an opening balance, nobody is said to owe', (
    tester,
  ) async {
    await open(
      tester,
      account: 'Nouveau',
      ledger: (store) async {
        await fillLedger(store);
        final eur = Currency.of('EUR');
        final id = await store.accounts.save(
          Account(
            name: 'Nouveau',
            type: AccountType.current,
            country: 'FR',
            opening: Money.zero(eur),
            openingDay: Day(2026, 11, 1),
            isOpeningKnown: false,
          ),
          testChange(),
        );
        await store.entries.save([
          Payment(
            accountId: id,
            day: Day(2026, 11, 28),
            amount: Money(-30000, eur),
            splits: [Split(amount: Money(-30000, eur))],
          ),
        ], testChange());
      },
    );
    await state(tester, '1000');
    expect(says('Mettre le solde de départ à 1 300,00 €'), findsOneWidget);
  });

  testWidgets('the sign of a balance stays when lines are ticked', (
    tester,
  ) async {
    await open(
      tester,
      account: 'Visa',
      ledger: (store) async {
        await fillLedger(store);
        final eur = Currency.of('EUR');
        final id = await store.accounts.save(
          Account(
            name: 'Visa',
            type: AccountType.card,
            country: 'FR',
            opening: Money(1000, eur),
            openingDay: Day(2026, 11, 1),
          ),
          testChange(),
        );
        await store.entries.save([
          Payment(
            accountId: id,
            day: Day(2026, 11, 28),
            amount: Money(-5000, eur),
            splits: [Split(amount: Money(-5000, eur))],
            payee: 'Garage',
          ),
        ], testChange());
      },
    );
    await state(tester, '40');
    expect(find.text('Tout correspond.'), findsOneWidget);
    await toggle(tester, 'Garage');
    // Still 40,00 below zero, and not above it.
    expect(says('Le relevé a 50,00 € de moins'), findsOneWidget);
  });

  testWidgets('dated after the closing day, it is a clue without a box', (
    tester,
  ) async {
    await open(tester);
    await tapAndSettle(tester, find.text('Date du relevé'));
    await tapAndSettle(tester, find.text('21'));
    await tapAndSettle(tester, find.text('OK'));
    expect(find.text('Épicerie Barbès'), findsNothing);
    await state(tester, '3937,75');
    expect(says('datée après le relevé'), findsOneWidget);
    expect(
      find.descendant(
        of: lineOf('Épicerie Barbès'),
        matching: find.byType(Checkbox),
      ),
      findsNothing,
    );
  });

  testWidgets('a purchase without a rate cannot be ticked', (tester) async {
    await open(tester, ledger: fillTravels);
    expect(
      find.descendant(of: lineOf('Taxi Yoff'), matching: find.byType(Checkbox)),
      findsNothing,
    );
    expect(
      find.descendant(of: lineOf('Libreria'), matching: find.byType(Checkbox)),
      findsOneWidget,
    );
    // Nor is it counted among those the button confirms.
    final boxes = tester.widgetList(find.byType(Checkbox)).length;
    await state(tester, '3654,25');
    expect(button('Confirmer $boxes opérations'), findsOneWidget);
  });

  testWidgets('an opening balance never given is found from the statement', (
    tester,
  ) async {
    await open(
      tester,
      account: 'Nouveau',
      ledger: (store) async {
        await fillLedger(store);
        final id = await store.accounts.save(
          Account(
            name: 'Nouveau',
            type: AccountType.current,
            country: 'FR',
            opening: Money.zero(Currency.of('EUR')),
            openingDay: Day(2026, 12, 1),
            isOpeningKnown: false,
          ),
          testChange(),
        );
        // Older than the account, and on the statement all the same.
        await store.entries.save([
          Payment(
            accountId: id,
            day: Day(2026, 11, 28),
            amount: Money(1000, Currency.of('EUR')),
            splits: [Split(amount: Money(1000, Currency.of('EUR')))],
          ),
        ], testChange());
      },
    );
    await state(tester, '250');
    await tapAndSettle(tester, says('Mettre le solde de départ à 240,00 €'));
    expect(find.text('Tout correspond.'), findsOneWidget);
    expect(says('Mettre le solde de départ'), findsNothing);
  });

  testWidgets('what the app was not told of cannot be confirmed', (
    tester,
  ) async {
    final store = await open(tester);
    await state(tester, '3937,75');
    // The daily task, or anything else, writes while the page is open. The
    // page is not told yet: no frame came.
    final other = (await held(tester, store)).account.id!;
    await tester.runAsync(
      () => store.entries.save([
        Payment(
          accountId: other,
          day: testDay,
          amount: Money(-100, Currency.of('EUR')),
          splits: [Split(amount: Money(-100, Currency.of('EUR')))],
        ),
      ], testChange()),
    );
    // The page confirms what it still shows, and is told no.
    await tester.tap(button('Confirmer 4 opérations'));
    await letLedgerWork(tester);
    await tester.pump();
    expect(says('Le solde vient de changer'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(says('Le relevé a 1,00 € de plus'), findsOneWidget);
    expect((await held(tester, store)).statement, isNull);
  });

  group('on a statement', () {
    Future<Store> confirmed(WidgetTester tester) async {
      final store = await open(tester);
      await state(tester, '3937,75');
      await tapAndSettle(tester, button('Confirmer 4 opérations'));
      return store;
    }

    testWidgets('an entry says so, and asks before it changes', (tester) async {
      final store = await confirmed(tester);
      await tapAndSettle(tester, find.text('Épicerie Barbès'));
      expect(find.text('Confirmée par un relevé'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.backspace_outlined));
      await tester.pump();
      await save(tester);
      expect(
        find.text('Changer ce que le relevé confirme\u00a0?'), //
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('Annuler'));
      expect(find.text('Confirmée par un relevé'), findsOneWidget);
      expect((await held(tester, store)).agrees, isTrue);

      await save(tester);
      await tapAndSettle(tester, find.text('Changer'));
      expect(find.text('Confirmée par un relevé'), findsNothing);
      expect((await held(tester, store)).agrees, isFalse);
      expect(says('ne correspond plus à ce relevé'), findsOneWidget);
    });

    testWidgets('its bin asks too', (tester) async {
      final store = await confirmed(tester);
      await tapAndSettle(tester, find.text('Épicerie Barbès'));
      await tapAndSettle(tester, find.byTooltip('Supprimer'));
      await tapAndSettle(tester, find.text('Annuler'));
      expect((await statuses(tester, store)).keys, contains('Épicerie Barbès'));
      await tapAndSettle(tester, find.byTooltip('Supprimer'));
      await tapAndSettle(tester, find.text('Changer'));
      expect(
        (await statuses(tester, store)).keys,
        isNot(contains('Épicerie Barbès')),
      );
      await tapAndSettle(tester, find.text('Annuler'));
      expect((await held(tester, store)).agrees, isTrue);
    });

    testWidgets('a line swept away comes back with a no', (tester) async {
      await confirmed(tester);
      final line = find.widgetWithText(EntryTile, 'Épicerie Barbès');
      for (final (answer, left) in [
        ('Annuler', findsOneWidget),
        ('Changer', findsNothing),
      ]) {
        await tester.drag(line, const Offset(-500, 0));
        await tester.pumpAndSettle();
        await letLedgerWork(tester);
        await tester.pumpAndSettle();
        await tapAndSettle(tester, find.text(answer));
        expect(line, left, reason: answer);
      }
    });

    testWidgets('an entry on none is changed without a word', (tester) async {
      await confirmed(tester);
      await tapAndSettle(tester, find.byType(BackButton));
      await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
      await tapAndSettle(tester, find.text('Dar El Marsa'));
      expect(find.text('Confirmée par un relevé'), findsNothing);
      await type(tester, '9');
      await save(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Enregistrer'), findsNothing);
    });
  });
}
