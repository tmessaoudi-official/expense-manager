import 'package:engines/engines.dart' hide Series;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// Room for the whole form.
const _tall = Size(412, 2200);

/// The limits of an account, in its form (`LED-014`).
void main() {
  Finder tile(String title) => find.ancestor(
    of: find.text(title),
    matching: find.byType(SwitchListTile),
  );
  bool isOn(WidgetTester tester, String title) =>
      tester.widget<SwitchListTile>(tile(title)).value;

  Future<Store> openForm(
    WidgetTester tester,
    String name, {
    Future<void> Function(Store) ledger = fillLedger,
  }) async {
    final store = await showApp(tester, ledger: ledger, phone: _tall);
    await openSetting(tester, Icons.account_balance_outlined);
    await tapAndSettle(tester, find.text(name));
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    return store;
  }

  Future<Account> saved(WidgetTester tester, Store store, String name) async =>
      (await accounts(tester, store)).firstWhere((one) => one.name == name);

  testWidgets('a meal card is filled in with one touch', (tester) async {
    final store = await openForm(tester, 'Compte courant');
    expect(isOn(tester, 'Compter dans ce que je peux dépenser'), isTrue);
    await tapAndSettle(tester, tile('Ce compte a des limites'));
    // Money that is limited is counted apart, and nothing limits it yet.
    expect(isOn(tester, 'Compter dans ce que je peux dépenser'), isFalse);
    expect(
      find.text('Indiquez un maximum, un jour ou un endroit'),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.text('Remplir pour un titre-restaurant'));
    expect(amount('25,00 €'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.text('Prendre le reste sur un autre compte'),
    );
    expect(find.text('Choisissez le compte du reste'), findsOneWidget);
    await tapAndSettle(tester, find.text('Compte qui paie le reste'));
    // Neither itself, nor one in another currency, nor one put away.
    expect(find.text('Compte à Tunis'), findsNothing);
    expect(find.text('Ancienne carte'), findsNothing);
    await tapAndSettle(tester, find.text('Espèces').last);
    await save(tester);
    final Account(:limits!, :isOnBudget) = await saved(
      tester,
      store,
      'Compte courant',
    );
    final cash = await saved(tester, store, 'Espèces');
    expect(
      (
        limits.dayMostMinor,
        (limits.closedWeekdays.toList()..sort()).join(' '),
        limits.holidaysOf,
        limits.beyond,
        limits.restAccountId,
        isOnBudget,
      ),
      (2500, '7', 'FR', BeyondLimit.rest, cash.id, false),
    );
  });

  testWidgets('turned off before it is saved, all is as it was', (
    tester,
  ) async {
    final store = await openForm(tester, 'Compte courant');
    await tapAndSettle(tester, tile('Ce compte a des limites'));
    await tapAndSettle(tester, tile('Ce compte a des limites'));
    await save(tester);
    final account = await saved(tester, store, 'Compte courant');
    expect((account.limits, account.isOnBudget), (null, true));
  });

  testWidgets('turned off and on, one that counts still does', (tester) async {
    final store = await openForm(tester, 'Carte resto', ledger: fillMealCard);
    await tapAndSettle(tester, tile('Compter dans ce que je peux dépenser'));
    await save(tester);
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    await tapAndSettle(tester, tile('Ce compte a des limites'));
    await tapAndSettle(tester, tile('Ce compte a des limites'));
    expect(isOn(tester, 'Compter dans ce que je peux dépenser'), isTrue);
    expect((await saved(tester, store, 'Carte resto')).isOnBudget, isTrue);
  });

  testWidgets('new, turned off and on, one the user counts still does', (
    tester,
  ) async {
    await openForm(tester, 'Compte courant');
    await tapAndSettle(tester, tile('Ce compte a des limites'));
    await tapAndSettle(tester, tile('Compter dans ce que je peux dépenser'));
    await tapAndSettle(tester, tile('Ce compte a des limites'));
    await tapAndSettle(tester, tile('Ce compte a des limites'));
    expect(isOn(tester, 'Compter dans ce que je peux dépenser'), isTrue);
  });

  testWidgets('another change keeps them, and each one can be changed', (
    tester,
  ) async {
    final store = await openForm(tester, 'Carte resto', ledger: fillMealCard);
    await tester.enterText(find.byType(TextField).first, 'Carte');
    await tester.pumpAndSettle();
    await save(tester);
    var limits = (await saved(tester, store, 'Carte')).limits!;
    expect((limits.dayMostMinor, limits.beyond), (2500, BeyondLimit.rest));
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    await tapAndSettle(tester, chip('Samedi'));
    await tapAndSettle(tester, chip('Jours fériés\u00a0: France'));
    await tapAndSettle(tester, find.text('Maximum par jour'));
    for (var key = 0; key < 2; key++) {
      await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
    }
    await answer(tester, '0');
    expect(find.text('Aucun'), findsOneWidget);
    await tapAndSettle(tester, find.text('M’arrêter avant d’enregistrer'));
    await save(tester);
    limits = (await saved(tester, store, 'Carte')).limits!;
    expect(
      (
        limits.dayMostMinor,
        (limits.closedWeekdays.toList()..sort()).join(' '),
        limits.holidaysOf,
        limits.beyond,
        limits.restAccountId,
      ),
      (null, '6 7', null, BeyondLimit.stop, null),
    );
  });

  testWidgets('says when the account of the rest cannot pay any more', (
    tester,
  ) async {
    final store = await openForm(
      tester,
      'Carte resto',
      ledger: (store) async {
        await fillMealCard(store);
        final current = (await store.accounts.watch().first).firstWhere(
          (one) => one.name == 'Compte courant',
        );
        await store.accounts.archive(current.id!, testChange());
      },
    );
    expect(says('Compte courant ne peut plus payer le reste'), findsOneWidget);
    // It is kept all the same: the user may bring it back.
    await tester.enterText(find.byType(TextField).first, 'Carte');
    await tester.pumpAndSettle();
    await save(tester);
    expect(
      (await saved(tester, store, 'Carte')).limits!.restAccountId,
      isNotNull,
    );
  });

  testWidgets('a loan has none', (tester) async {
    final store = await openForm(tester, 'Carte resto', ledger: fillMealCard);
    await tapAndSettle(tester, chip('Prêt'));
    expect(find.text('Ce compte a des limites'), findsNothing);
    await save(tester);
    expect((await saved(tester, store, 'Carte resto')).limits, isNull);
  });
}
