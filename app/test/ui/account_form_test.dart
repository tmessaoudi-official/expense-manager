import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations_fr.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

Finder field(String label) => find.byWidgetPredicate(
  (one) => one is TextField && one.decoration?.labelText == label,
);

void main() {
  testWidgets('a balance typed in dinars is no balance in yen', (tester) async {
    final store = await showApp(tester, ledger: fillLedger);
    await openSetting(tester, Icons.account_balance_outlined);
    await tapAndSettle(tester, find.byIcon(Icons.add));
    await tester.enterText(field('Nom'), 'Voyage');
    Future<void> pickMoney(String name) async {
      await tapAndSettle(tester, find.text('Devise'));
      await pickInList(tester, name);
    }

    await pickMoney('Dinar tunisien');
    await tapAndSettle(tester, find.text('Solde actuel'));
    await answer(tester, '14,5');
    expect(amount('14,500 TND'), findsOneWidget);
    await pickMoney('Yen japonais');
    expect(says('Non renseigné : compté comme zéro'), findsOneWidget);
    await save(tester);
    final made = (await accounts(
      tester,
      store,
    )).firstWhere((account) => account.name == 'Voyage');
    expect(made.opening, Money.zero(Currency.of('JPY')));
    expect(made.isOpeningKnown, isFalse);
  });

  testWidgets('one bank holds an account of each of the family', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    await openSetting(tester, Icons.account_balance_outlined);
    Future<void> add(String owner, {bool isTyped = true}) async {
      await tapAndSettle(tester, find.byIcon(Icons.add));
      await tester.enterText(field('Nom'), 'Banque');
      if (isTyped) {
        await tester.enterText(field('Titulaire'), owner);
        await tester.pump();
      } else {
        await tapAndSettle(tester, chip(owner));
      }
      await save(tester);
    }

    // Nobody else owns one yet: there is nothing to choose from.
    await tapAndSettle(tester, find.byIcon(Icons.add));
    expect(chip('Moi'), findsNothing);
    await tapAndSettle(tester, find.byType(CloseButton));
    await add('');
    await add(' Femme ');
    await add('Femme', isTyped: false);
    await add('moi');
    // The other language of the app says it too.
    await add('me');
    final owners = [
      for (final one in await accounts(tester, store))
        if (one.name == 'Banque') (one.owner, one.title),
    ];
    expect(owners, [
      (null, 'Banque'),
      ('Femme', 'Banque · Femme'),
      ('Femme', 'Banque · Femme'),
      (null, 'Banque'),
      (null, 'Banque'),
    ]);
    // Changed later, and given back.
    await tapAndSettle(tester, find.text('Banque · Femme').first);
    expect(find.text('Banque · Femme'), findsOneWidget);
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    await tapAndSettle(tester, chip('Moi'));
    await save(tester);
    expect(find.text('Banque · Femme'), findsNothing);
    expect(
      (await accounts(tester, store)).where((one) => one.owner != null),
      hasLength(1),
    );
  });

  testWidgets('an older form of an account does not take its place', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    await openSetting(tester, Icons.account_balance_outlined);
    await tapAndSettle(tester, find.text('Compte courant').first);
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    final before = (await accounts(
      tester,
      store,
    )).firstWhere((one) => one.name == 'Compte courant');
    // A reminder leads to the same account, over the form.
    await readLedger(
      tester,
      store.accounts.save(
        Account(
          id: before.id,
          name: before.name,
          type: before.type,
          country: before.country,
          opening: before.opening,
          openingDay: before.openingDay,
          owner: 'Femme',
        ),
        testChange(later: const Duration(minutes: 1)),
      ),
    );
    await tester.enterText(field('Nom'), 'Banque');
    await save(tester);
    expect(find.text(AppLocalizationsFr().formMovedOn), findsOneWidget);
    final now = (await accounts(
      tester,
      store,
    )).firstWhere((one) => one.id == before.id);
    expect(now.title, 'Compte courant · Femme');
  });

  testWidgets('whose account it is, is said where one is picked', (
    tester,
  ) async {
    await showApp(tester, ledger: fillOwned);
    await tapAndSettle(tester, find.byIcon(Icons.add));
    await tapAndSettle(tester, find.text('Compte courant'));
    expect(find.text('Compte courant · Femme'), findsOneWidget);
    await tapAndSettle(tester, find.text('Compte courant · Femme'));
    expect(find.text('Compte courant · Femme'), findsOneWidget);
  });
}
