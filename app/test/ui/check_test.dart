import 'package:engines/engines.dart';
import 'package:expense_manager/ui/accounts/accounts_screen.dart';
import 'package:expense_manager/ui/accounts/check_screen.dart';
import 'package:expense_manager/ui/accounts/count_screen.dart';
import 'package:expense_manager/ui/accounts/reconcile_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// The accounts compared with the bank once a month (`LED-022`), as the user
/// meets it. Every account was given what it held on the first of December.
void main() {
  final now = DateTime(2027, 1, 5, 9, 30);
  final today = Day(2027, 1, 5);
  const tall = Size(412, 3000);

  Finder inCard(String text) =>
      find.descendant(of: find.byType(ChecksCard), matching: says(text));

  Future<Store> open(
    WidgetTester tester, {
    Future<void> Function(Store) ledger = fillLedger,
    Store? store,
  }) async {
    final opened = await showApp(
      tester,
      ledger: store == null ? ledger : null,
      store: store,
      phone: tall,
      clock: () => now,
    );
    await openSetting(tester, Icons.account_balance_outlined);
    await tapAndSettle(tester, find.byType(ChecksTile));
    return opened;
  }

  /// Until the message of the last change is gone.
  Future<void> settled(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  }

  Future<List<AccountToCheck>> checks(WidgetTester tester, Store store) =>
      readLedger(tester, store.checks.on(today));

  Future<Map<String, CheckState>> states(
    WidgetTester tester,
    Store store,
  ) async => {
    for (final one in await checks(tester, store))
      one.held.account.name: one.state,
  };

  testWidgets('what the bank says too is confirmed by one touch', (
    tester,
  ) async {
    final store = await open(tester);
    expect(says('Comparez ce que dit l’application'), findsOneWidget);
    expect(await states(tester, store), {
      'Compte courant': CheckState.toCheck,
      'Espèces': CheckState.toCheck,
      'Livret': CheckState.still,
      'Compte à Tunis': CheckState.toCheck,
    });
    await tapAndSettle(tester, find.text('Compte courant'));
    expect(
      says('L’application dit 3 937,75 €. Et votre banque ?'),
      findsOneWidget,
    );
    expect(says('4 opérations seront confirmées.'), findsOneWidget);
    await tapAndSettle(tester, find.text('C’est pareil'));
    expect(says('Compte courant est vérifié'), findsOneWidget);
    expect(says('Vérifié le 5 janv.'), findsOneWidget);
    final [checked] = [
      for (final one in await checks(tester, store))
        if (one.state == .checked) one.held,
    ];
    expect(checked.statement?.balance, Money(393775, Currency.of('EUR')));

    await tapAndSettle(tester, find.text('Annuler'));
    expect((await states(tester, store))['Compte courant'], CheckState.toCheck);
    for (final entry in await entries(tester, store)) {
      expect(
        (entry as dynamic).runtimeType == Payment
            ? (entry as Payment).status
            : EntryStatus.pending,
        isNot(EntryStatus.reconciled),
      );
    }
  });

  testWidgets('a wallet is counted, and the page says when all is done', (
    tester,
  ) async {
    final store = await open(tester);
    await tapAndSettle(tester, find.text('Espèces'));
    expect(
      says('L’application dit 157,50 €. Et votre porte-monnaie ?'),
      findsOneWidget,
    );
    expect(says('confirmée'), findsNothing);
    await tapAndSettle(tester, find.text('C’est pareil'));
    await settled(tester);
    final purse = (await checks(
      tester,
      store,
    )).firstWhere((one) => one.held.account.type == .cash);
    expect(purse.held.count?.counted, Money(15750, Currency.of('EUR')));
    for (final name in ['Compte courant', 'Compte à Tunis']) {
      await tapAndSettle(tester, find.text(name));
      await tapAndSettle(tester, find.text('C’est pareil'));
      await settled(tester);
    }
    expect(says('Tous vos comptes sont vérifiés ce mois-ci.'), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));
    expect(says('Tous vos comptes sont vérifiés'), findsOneWidget);
  });

  testWidgets('another amount leads to the statement of today, or to a count', (
    tester,
  ) async {
    await open(tester);
    await tapAndSettle(tester, find.text('Compte courant'));
    await tapAndSettle(tester, find.text('Autre montant'));
    expect(find.byType(ReconcileScreen), findsOneWidget);
    expect(says('Aujourd’hui'), findsOneWidget);
    await tapAndSettle(tester, find.byType(CloseButton));
    await tapAndSettle(tester, find.text('Espèces'));
    await tapAndSettle(tester, find.text('Autre montant'));
    expect(find.byType(CountScreen), findsOneWidget);
  });

  testWidgets('an amount that waits for an answer comes first', (tester) async {
    await open(tester, ledger: fillToCheck);
    await tapAndSettle(tester, find.text('Banque'));
    expect(
      says('3 montants de ce compte attendent d’abord votre réponse.'),
      findsOneWidget,
    );
    expect(find.text('C’est pareil'), findsNothing);
    await tapAndSettle(tester, find.text('Ouvrir le compte'));
    expect(find.byType(AccountScreen), findsOneWidget);
  });

  testWidgets('hidden amounts are not said to be the same', (tester) async {
    await open(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        await store.settings.write(.amountsHidden, 'yes', now: testNow);
      },
    );
    await tapAndSettle(tester, find.text('Compte courant'));
    expect(find.text('C’est pareil'), findsNothing);
    expect(says('Affichez les montants pour répondre'), findsOneWidget);
    expect(find.text('Autre montant'), findsOneWidget);
  });

  testWidgets('a statement dated later gives way to one of today', (
    tester,
  ) async {
    await open(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        final bank = (await store.accounts.watch().first).firstWhere(
          (account) => account.name == 'Compte courant',
        );
        final eur = Currency.of('EUR');
        final later = Day(2027, 1, 10);
        await store.accounts.reconcile(
          bank.id!,
          day: later,
          stated: Money(393775, eur),
          change: testChange(on: later),
        );
        // It does not agree any more.
        await store.entries.save([
          Payment(
            accountId: bank.id!,
            day: testDay,
            amount: Money(-500, eur),
            splits: [Split(amount: Money(-500, eur))],
          ),
        ], testChange());
      },
    );
    await tapAndSettle(tester, find.text('Compte courant'));
    await tapAndSettle(tester, find.text('C’est pareil'));
    expect(says('Compte courant est vérifié'), findsOneWidget);
    expect(says('Vérifié le 5 janv.'), findsOneWidget);
  });

  testWidgets('a wallet whose count does not hold any more says so', (
    tester,
  ) async {
    await open(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        final purse = (await store.accounts.watch().first).firstWhere(
          (account) => account.type == .cash,
        );
        final eur = Currency.of('EUR');
        Payment bread(int minor, {String? id}) => Payment(
          id: id,
          accountId: purse.id!,
          day: testDay,
          amount: Money(minor, eur),
          splits: [Split(amount: Money(minor, eur))],
        );
        final id = (await store.entries.save([
          bread(-300),
        ], testChange())).single;
        final held = (await store.accounts.balancesOn(testDay))
            .firstWhere((one) => one.account.id == purse.id);
        await store.checks.same(
          purse.id!,
          shown: held.balance,
          change: testChange(later: const Duration(minutes: 1)),
        );
        await store.entries.save([
          bread(-900, id: id),
        ], testChange(later: const Duration(minutes: 2)));
      },
    );
    expect(says('Ne correspond plus au comptage du 22 déc.'), findsOneWidget);
  });

  testWidgets('a wallet below zero is not the same', (tester) async {
    await open(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        final purse = (await store.accounts.watch().first).firstWhere(
          (account) => account.type == .cash,
        );
        final sum = Money(-50000, Currency.of('EUR'));
        await store.entries.save([
          Payment(
            accountId: purse.id!,
            day: testDay,
            amount: sum,
            splits: [Split(amount: sum)],
          ),
        ], testChange());
      },
    );
    await tapAndSettle(tester, find.text('Espèces'));
    expect(says('Un porte-monnaie ne peut pas être sous zéro'), findsOneWidget);
    expect(find.text('C’est pareil'), findsNothing);
    await tapAndSettle(tester, find.text('Autre montant'));
    expect(find.byType(CountScreen), findsOneWidget);
  });

  group('the card of the first page', () {
    testWidgets('names the accounts, and is put off until next month', (
      tester,
    ) async {
      final store = await showApp(
        tester,
        ledger: fillLedger,
        phone: tall,
        clock: () => now,
      );
      expect(inCard('3 comptes à vérifier'), findsOneWidget);
      expect(inCard('Compte courant, Espèces, Compte à Tunis'), findsOneWidget);
      await tapAndSettle(tester, inCard('Pas ce mois-ci'));
      expect(inCard('à vérifier'), findsNothing);
      await tapAndSettle(tester, find.text('Annuler'));
      expect(inCard('3 comptes à vérifier'), findsOneWidget);
      await tapAndSettle(tester, inCard('Pas ce mois-ci'));
      await settled(tester);

      // The page is still there, and says how to take it up again.
      await openSetting(tester, Icons.account_balance_outlined);
      await tapAndSettle(tester, find.byType(ChecksTile));
      expect(
        find.descendant(
          of: find.byType(ListView),
          matching: says('C’est mis de côté jusqu’au mois prochain.'),
        ),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('Reprendre ce mois-ci'));
      expect(find.text('Pas ce mois-ci'), findsOneWidget);
      expect(
        await readLedger(tester, store.settings.read(.checkPutOff)),
        isNull,
      );
    });

    testWidgets('is there again the month after', (tester) async {
      await showApp(
        tester,
        ledger: (store) async {
          await fillLedger(store);
          await store.settings.write(.checkPutOff, '2026-12', now: testNow);
        },
        phone: tall,
        clock: () => DateTime(2027, 1, 3, 9),
      );
      expect(inCard('3 comptes à vérifier'), findsOneWidget);
    });

    testWidgets('comes on the third day of a month', (tester) async {
      await showApp(
        tester,
        ledger: fillLedger,
        phone: tall,
        clock: () => DateTime(2027, 1, 2, 9),
      );
      expect(inCard('à vérifier'), findsNothing);
    });

    testWidgets('has a switch of its own', (tester) async {
      final store = await open(tester);
      await tapAndSettle(tester, find.byType(SwitchListTile));
      expect(
        await readLedger(tester, store.settings.read(.checkCardOff)),
        'yes',
      );
      await tapAndSettle(tester, find.byType(BackButton));
      await tapAndSettle(tester, find.byType(BackButton));
      await tapAndSettle(tester, find.byType(BackButton));
      expect(inCard('à vérifier'), findsNothing);
      await openSetting(tester, Icons.account_balance_outlined);
      await tapAndSettle(tester, find.byType(ChecksTile));
      await tapAndSettle(tester, find.byType(SwitchListTile));
      expect(
        await readLedger(tester, store.settings.read(.checkCardOff)),
        isNull,
      );
    });
  });

  group('a difference nobody can explain', () {
    final eur = Currency.of('EUR');

    Future<Store> noted(WidgetTester tester) async {
      final store = await open(tester);
      await tapAndSettle(tester, find.text('Compte courant'));
      await tapAndSettle(tester, find.text('Autre montant'));
      expect(find.text('Noter l’écart comme « non expliqué »'), findsNothing);
      await tapAndSettle(tester, find.text('Solde écrit sur le relevé'));
      await answer(tester, '3925,75');
      await tapAndSettle(tester, says('Noter l’écart comme'));
      expect(says('Le relevé a 12,00 € de moins'), findsWidgets);
      expect(says('du 5 janv. sera ajoutée.'), findsOneWidget);
      await tapAndSettle(tester, find.text('Noter'));
      expect(says('L’écart est noté.'), findsOneWidget);
      return store;
    }

    Future<List<Payment>> gaps(WidgetTester tester, Store store) async => [
      for (final entry in await entries(tester, store))
        if (entry case final Payment one when one.isUnexplained) one,
    ];

    testWidgets('is noted, confirms the statement, and can be taken back', (
      tester,
    ) async {
      final store = await noted(tester);
      expect(
        [for (final one in await gaps(tester, store)) (one.day, one.amount)],
        [(today, Money(-1200, eur))],
      );
      final held = (await checks(tester, store)).first.held;
      expect(held.statement?.balance, Money(392575, eur));
      expect(held.agrees, isTrue);
      await tapAndSettle(tester, find.text('Annuler'));
      expect(await gaps(tester, store), isEmpty);
      expect((await checks(tester, store)).first.held.statement, isNull);
    });

    testWidgets('is less once what it was is written', (tester) async {
      final store = await noted(tester);
      await settled(tester);
      for (var i = 0; i < 3; i++) {
        await tapAndSettle(tester, find.byType(BackButton));
      }
      await add(tester);
      await type(tester, '5');
      await tapAndSettle(
        tester,
        chip('Autre compte').evaluate().isEmpty
            ? find.text('Enregistrer')
            : find.text('Enregistrer'),
      );
      expect(
        says(
          'Compte courant : l’écart non expliqué du 5 janv. était-il cette '
          'opération ?',
        ),
        findsOneWidget,
      );
      expect(says('Cet écart de 12,00 € deviendra 7,00 €'), findsOneWidget);
      await tapAndSettle(tester, find.text('Oui, c’était elle'));
      expect(
        [for (final one in await gaps(tester, store)) one.amount],
        [Money(-700, eur)],
      );
      expect((await checks(tester, store)).first.held.agrees, isTrue);
      await tapAndSettle(tester, find.text('Annuler'));
      expect(
        [for (final one in await gaps(tester, store)) one.amount],
        [Money(-1200, eur)],
      );
      expect((await checks(tester, store)).first.held.agrees, isTrue);
    });

    /// A purchase in yen on the account, that has a rate or not.
    Future<void> inYen(Store store, {required bool isKnown}) async {
      await fillLedger(store);
      final bank = (await store.accounts.watch().first).firstWhere(
        (account) => account.name == 'Compte courant',
      );
      final typed = Money(-300000, Currency.of('JPY'));
      final change = testChange();
      final none = Money.zero(eur);
      await store.entries.save([
        Payment(
          accountId: bank.id!,
          day: testDay,
          amount: none,
          splits: [Split(amount: none)],
          foreign: ForeignAmount(original: typed, status: .unconverted),
        ),
      ], change);
      // It is an estimate from then on.
      if (isKnown) {
        await store.rates.keep([
          DatedRate(
            day: testDay,
            rate: FxRate(
              base: eur,
              quote: typed.currency,
              value: Decimal.fromInt(160),
              day: testDay,
              provider: FxProvider.ecb,
            ),
          ),
        ], change);
      }
    }

    for (final (isKnown, why) in [
      (false, 'une fois connu le taux des opérations'),
      (true, 'une fois corrigés ou décochés les montants estimés'),
    ]) {
      testWidgets('waits for a purchase abroad, its rate known: $isKnown', (
        tester,
      ) async {
        await open(tester, ledger: (store) => inYen(store, isKnown: isKnown));
        await tapAndSettle(tester, find.text('Compte courant'));
        await tapAndSettle(tester, find.text('Autre montant'));
        await tapAndSettle(tester, find.text('Solde écrit sur le relevé'));
        await answer(tester, '500');
        expect(says(why), findsOneWidget);
        expect(says('Noter l’écart comme'), findsNothing);
      });
    }

    testWidgets('waits for the amounts that may be it', (tester) async {
      await open(tester, ledger: fillToCheck);
      await tapAndSettle(tester, find.text('Banque'));
      await tapAndSettle(tester, find.text('Autre montant'));
      await tapAndSettle(tester, find.text('Solde écrit sur le relevé'));
      await answer(tester, '500');
      expect(says('une fois donnés les montants à vérifier'), findsOneWidget);
      expect(says('Noter l’écart comme'), findsNothing);
    });
  });
}
