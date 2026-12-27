import 'package:engines/engines.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// Counting cash (`LED-010` acceptance 2), as the user meets it. The purse
/// holds 157,50 €.
void main() {
  Future<Store> open(
    WidgetTester tester, {
    String account = 'Espèces',
    Future<void> Function(Store) ledger = fillLedger,
  }) async {
    final store = await showApp(tester, ledger: ledger);
    await tapAndSettle(tester, find.text(account).first);
    await tapAndSettle(tester, find.text('Compter'));
    return store;
  }

  Future<void> count(WidgetTester tester, String found) async {
    await tapAndSettle(tester, find.text('Ce que vous avez'));
    await answer(tester, found);
  }

  Finder button(String text) =>
      find.ancestor(of: says(text), matching: find.byType(FilledButton));

  Future<AccountBalance> held(
    WidgetTester tester,
    Store store, [
    String name = 'Espèces',
  ]) async => (await readLedger(
    tester,
    store.accounts.watchBalances(testDay).first,
  )).firstWhere((held) => held.account.name == name);

  Payment paid(String account, int minor) => Payment(
    accountId: account,
    day: testDay,
    amount: Money(minor, Currency.of('EUR')),
    splits: [Split(amount: Money(minor, Currency.of('EUR')))],
  );

  testWidgets('what is missing goes to untracked cash', (tester) async {
    final store = await open(tester);
    expect(says('157,50 €'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(button('Entrez ce que vous avez')).onPressed,
      isNull,
    );
    await count(tester, '150');
    expect(says('Il manque 7,50 €.'), findsOneWidget);
    expect(
      says('dans la catégorie « Espèces non suivies »'.replaceAll(' ', ' ')),
      findsOneWidget,
    );
    await tapAndSettle(tester, button('Enregistrer cet écart'));

    // Back on the account, which says when it was counted.
    expect(says('Compté le 22 déc. : 150,00 €'), findsOneWidget);
    final now = await held(tester, store);
    expect(now.balance, Money(15000, Currency.of('EUR')));
    final made = await newest<Payment>(tester, store);
    expect(made.amount, Money(-750, Currency.of('EUR')));
    await tapAndSettle(tester, find.byType(BackButton));
    await openSetting(tester, Icons.account_balance_outlined);
    expect(says('compté le 22 déc.'), findsOneWidget);
  });

  testWidgets('what is too much is said the other way round', (tester) async {
    final store = await open(tester);
    await count(tester, '160');
    expect(says('Il y a 2,50 € de trop.'), findsOneWidget);
    await tapAndSettle(tester, button('Enregistrer cet écart'));
    expect(
      (await newest<Payment>(tester, store)).amount,
      Money(250, Currency.of('EUR')),
    );
  });

  testWidgets('what was too much stays money that came in once edited', (
    tester,
  ) async {
    final store = await open(tester);
    await count(tester, '160');
    await tapAndSettle(tester, button('Enregistrer cet écart'));
    final before = await newest<Payment>(tester, store);
    await tapAndSettle(tester, find.text('Espèces non suivies'));
    await findAndTap(tester, find.text('Plus'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Note'),
      'Poche du manteau',
    );
    await tester.pumpAndSettle();
    await save(tester);
    final after = await newest<Payment>(tester, store);
    expect(after.note, 'Poche du manteau');
    expect(after.amount, before.amount);
    expect(after.splits.single.categoryId, before.splits.single.categoryId);
  });

  testWidgets('a count that agrees is kept without an operation', (
    tester,
  ) async {
    final store = await open(tester);
    final before = await entries(tester, store);
    await count(tester, '157,5');
    expect(find.text('Le compte est bon.'), findsOneWidget);
    expect(says('Espèces non suivies'), findsNothing);
    await tapAndSettle(tester, button('Enregistrer ce comptage'));
    expect(says('Compté le 22 déc. : 157,50 €'), findsOneWidget);
    expect(await entries(tester, store), hasLength(before.length));
  });

  testWidgets('an empty purse is counted too', (tester) async {
    final store = await open(tester);
    await count(tester, '0');
    expect(says('Il manque 157,50 €.'), findsOneWidget);
    await tapAndSettle(tester, button('Enregistrer cet écart'));
    expect((await held(tester, store)).balance.isZero, isTrue);
  });

  testWidgets('a sheet closed on nothing is not a count of nothing', (
    tester,
  ) async {
    await open(tester);
    await tapAndSettle(tester, find.text('Ce que vous avez'));
    await tapAndSettle(tester, find.text('OK'));
    expect(says('Il manque'), findsNothing);
    expect(button('Entrez ce que vous avez'), findsOneWidget);
  });

  testWidgets('a purse never given an opening balance gets it instead', (
    tester,
  ) async {
    final store = await open(tester, account: 'Tirelire', ledger: fillPurse);
    await count(tester, '40');
    await tapAndSettle(tester, says('Mettre le solde de départ à 50,00 €'));
    expect(find.text('Le compte est bon.'), findsOneWidget);
    await tapAndSettle(tester, button('Enregistrer ce comptage'));
    final now = await held(tester, store, 'Tirelire');
    expect(now.account.opening, Money(5000, Currency.of('EUR')));
    expect(now.balance, Money(4000, Currency.of('EUR')));
    expect(now.count?.counted, Money(4000, Currency.of('EUR')));
  });

  testWidgets('a purchase without a rate is said not to be in it', (
    tester,
  ) async {
    await open(tester, account: 'Tirelire', ledger: fillPurse);
    expect(says('sans taux'), findsOneWidget);
  });

  testWidgets('the difference comes into view, however large the text', (
    tester,
  ) async {
    await showApp(tester, ledger: fillPurse, phone: smallPhone, textScale: 2);
    await findAndTap(tester, find.text('Tirelire').first);
    await findAndTap(tester, find.text('Compter'));
    await count(tester, '40');
    expect(says('Il y a 50,00 € de trop.').hitTestable(), findsOneWidget);
  });

  testWidgets('what the app was not told of is not counted', (tester) async {
    final store = await open(tester);
    await count(tester, '150');
    final purse = (await held(tester, store)).account.id!;
    await tester.runAsync(
      () => store.entries.save([paid(purse, -100)], testChange()),
    );
    // No frame came: the page still shows the old balance.
    await tester.tap(button('Enregistrer cet écart'));
    await letLedgerWork(tester);
    await tester.pump();
    expect(says('Le solde vient de changer'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(says('Il manque 6,50 €.'), findsOneWidget);
    expect((await held(tester, store)).count, isNull);
  });

  testWidgets('only cash is counted, and only a bank has statements', (
    tester,
  ) async {
    await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.text('Compte courant'));
    expect(find.text('Compter'), findsNothing);
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, find.text('Espèces').first);
    expect(find.text('Rapprocher d’un relevé'), findsNothing);
    expect(find.text('Compter'), findsOneWidget);
  });

  testWidgets('leaving asks once something was typed', (tester) async {
    await open(tester);
    await count(tester, '150');
    await tapAndSettle(tester, find.byType(CloseButton));
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  group('an entry of a day that was counted', () {
    /// The purse was counted: 7,50 € were missing. Then something is bought
    /// with it.
    Future<Store> bought(
      WidgetTester tester,
      String amount, {
      bool isSaved = true,
    }) async {
      final store = await open(tester);
      await count(tester, '150');
      await tapAndSettle(tester, button('Enregistrer cet écart'));
      await tapAndSettle(tester, find.byType(BackButton));
      await add(tester);
      await type(tester, amount);
      await tapAndSettle(tester, chip('Compte courant'));
      await tapAndSettle(tester, find.text('Espèces').last);
      await tapAndSettle(tester, chip('Café'));
      if (isSaved) await save(tester);
      return store;
    }

    /// What the counts booked, without the purchase.
    Future<List<int>> gaps(WidgetTester tester, Store store) async {
      final untracked = (await readLedger(
        tester,
        store.categories.watch().first,
      )).firstWhere((one) => one.system == SystemCategory.untrackedCash);
      return [
        for (final entry in await entries(tester, store))
          if (entry
              case Payment(splits: [Split(:final categoryId)], :final amount)
              when categoryId == untracked.id)
            amount.minor,
      ];
    }

    testWidgets('asks whether the count held it', (tester) async {
      final store = await bought(tester, '2');
      expect(
        says('Espèces : le comptage du 22 déc. en tenait-il déjà compte ?'),
        findsOneWidget,
      );
      expect(says('un écart de 7,50 €.'), findsOneWidget);
      expect(says('cet écart devient 5,50 €.'), findsOneWidget);
      expect((await held(tester, store)).balance.minor, 15000);
      await tapAndSettle(tester, find.text('Oui, déjà compté'));
      expect(find.text('Enregistré'), findsOneWidget);
      expect((await held(tester, store)).balance.minor, 15000);
      expect(await gaps(tester, store), [-550]);

      await tapAndSettle(tester, find.text('Annuler'));
      expect((await held(tester, store)).balance.minor, 15000);
      expect(await gaps(tester, store), [-750]);
    });

    testWidgets('a no leaves the count as it is', (tester) async {
      final store = await bought(tester, '2');
      await tapAndSettle(tester, find.text('Non'));
      expect((await held(tester, store)).balance.minor, 14800);
      expect(await gaps(tester, store), [-750]);
    });

    testWidgets('closing the question saves nothing', (tester) async {
      final store = await bought(tester, '2');
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.byType(EntryScreen), findsOneWidget);
      expect((await held(tester, store)).balance.minor, 15000);
      await save(tester);
      await tapAndSettle(tester, find.text('Oui, déjà compté'));
      expect(await gaps(tester, store), [-550]);
    });

    testWidgets('saves nothing when the question cannot be asked', (
      tester,
    ) async {
      final store = await bought(tester, '2', isSaved: false);
      Future<void> rename(String from, String to) => tester.runAsync(
        () => breakLedger(store, 'ALTER TABLE $from RENAME TO $to'),
      );
      await rename('cash_count', 'elsewhere');
      await save(tester);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byType(EntryScreen), findsOneWidget);
      await rename('elsewhere', 'cash_count');
      expect((await held(tester, store)).balance.minor, 15000);

      await save(tester);
      await tapAndSettle(tester, find.text('Oui, déjà compté'));
      expect(await gaps(tester, store), [-550]);
    });

    testWidgets('a change asks nothing', (tester) async {
      final store = await bought(tester, '2');
      await tapAndSettle(tester, find.text('Oui, déjà compté'));
      await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
      await tapAndSettle(tester, amount('-2,00 €').first);
      await tester.longPress(find.byIcon(Icons.backspace_outlined));
      await type(tester, '3');
      await save(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(await gaps(tester, store), [-550]);
      expect((await held(tester, store)).balance.minor, 14900);
    });
  });
}
