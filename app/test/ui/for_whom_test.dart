import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

const _tall = Size(412, 2400);

/// Whom an expense was paid for (`LED-016`, `SCR-035`), as the user meets it.
void main() {
  Future<List<String>> names(WidgetTester tester, Store store) async => [
    for (final one in await readLedger(tester, store.people.watch().first))
      one.name,
  ];

  String? beside(WidgetTester tester, String title) {
    final money = tester
        .widgetList<LedgerTile>(
          find.byWidgetPredicate(
            (widget) => widget is LedgerTile && widget.title == title,
          ),
        )
        .firstOrNull
        ?.money;
    return money == null ? null : '${money.minor} ${money.currency.code}';
  }

  Future<void> openPeople(WidgetTester tester) async {
    await tapAndSettle(tester, find.byIcon(Icons.bar_chart).first);
    await findAndTap(tester, find.text('Pour qui').first);
  }

  testWidgets('a name is optional, typed once, then one tap away', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    await add(tester);
    await type(tester, '12');
    await tapAndSettle(tester, find.text('Pour qui ?'.shown));
    // No name is known yet: the keyboard is already there.
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.enterText(find.byType(TextField).last, ' Léa ');
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Choisir ce nom'));
    expect(chip('Pour Léa'), findsOneWidget);
    await save(tester);
    expect((await newest<Payment>(tester, store)).splits.single.person, 'Léa');

    // The next one says nothing until it is tapped.
    await add(tester);
    await type(tester, '8');
    expect(find.text('Pour qui ?'.shown), findsOneWidget);
    await save(tester);
    expect((await newest<Payment>(tester, store)).splits.single.person, isNull);
    await add(tester);
    await type(tester, '9');
    await tapAndSettle(tester, chip('Pour Léa'));
    await save(tester);
    expect((await newest<Payment>(tester, store)).splits.single.person, 'Léa');
    // The same name in other letters is the same one.
    await add(tester);
    await type(tester, '7');
    await tapAndSettle(tester, find.text('Pour qui ?'.shown));
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.enterText(find.byType(TextField).last, 'lea');
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Choisir ce nom'));
    // It is written as it was the first time.
    expect(chip('Pour Léa'), findsOneWidget);
    await save(tester);
    expect(await names(tester, store), ['Léa']);
  });

  testWidgets('a name is taken off an expense that has one', (tester) async {
    final store = await showApp(tester, ledger: fillPeople);
    await tapAndSettle(tester, find.text('Opérations'));
    await findAndTap(tester, find.text('Chausseur'));
    await tapAndSettle(tester, chip('Pour Sami'));
    expect(
      tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Sami')),
      isA<ChoiceChip>().having((one) => one.selected, 'chosen', isTrue),
    );
    await tapAndSettle(tester, find.text('Personne en particulier'));
    expect(find.text('Pour qui ?'.shown), findsOneWidget);
    await save(tester);
    final shoes = (await entries(
      tester,
      store,
    )).whereType<Payment>().singleWhere((one) => one.payee == 'Chausseur');
    expect(shoes.splits.single.person, isNull);
  });

  testWidgets('only an expense is for someone', (tester) async {
    await showApp(tester, ledger: fillLedger);
    await add(tester);
    await type(tester, '12');
    await tapAndSettle(tester, find.text('Revenu'));
    expect(find.text('Pour qui ?'.shown), findsNothing);
    // It is still divided, from further down.
    await tapAndSettle(tester, find.text('Plus'));
    expect(find.text('Répartir'), findsOneWidget);
    await tapAndSettle(tester, find.text('Dépense'));
    expect(find.text('Répartir'), findsOneWidget);
    await tapAndSettle(tester, find.text('Virement'));
    expect(find.text('Pour qui ?'.shown), findsNothing);
    expect(find.text('Répartir'), findsNothing);
  });

  testWidgets('a name outlives a look at another kind', (tester) async {
    final store = await showApp(tester, ledger: fillPeople, phone: _tall);
    await add(tester);
    await type(tester, '30');
    await tapAndSettle(tester, find.text('Pour qui ?'.shown));
    await tapAndSettle(tester, find.widgetWithText(ChoiceChip, 'Léa'));
    await tapAndSettle(tester, find.text('Répartir'));
    await tapAndSettle(tester, find.text('Parts égales'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'OK'));
    await tapAndSettle(tester, find.text('Revenu'));
    // Money that comes in is for nobody.
    expect(find.text('Pour Léa'), findsNothing);
    await tapAndSettle(tester, find.text('Dépense'));
    expect(find.text('Pour Léa'), findsOneWidget);
    await save(tester);
    expect(
      [
        for (final part in (await newest<Payment>(tester, store)).splits)
          part.person,
      ],
      ['Léa', null],
    );
  });

  testWidgets('a part without an amount is not saved', (tester) async {
    await showApp(tester, ledger: fillPeople, phone: _tall);
    await add(tester);
    await type(tester, '30');
    await tapAndSettle(tester, find.text('Répartir'));
    await tapAndSettle(tester, find.text('Pour qui ?'.shown).last);
    await tapAndSettle(tester, find.widgetWithText(ChoiceChip, 'Léa'));
    // Not through « OK », which waits for the amount, and says so.
    expect(find.text('Une part n’a pas de montant'), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));
    final button = find.widgetWithText(
      FilledButton,
      'Une part n’a pas de montant',
    );
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
  });

  testWidgets('a fee has no name of its own', (tester) async {
    final store = await showApp(tester, ledger: fillPeople, phone: _tall);
    await tester.runAsync(() async {
      final accounts = await store.accounts.watch().first;
      final bank = accounts.firstWhere((one) => one.name == 'Compte courant');
      Money euros(int minor) => Money(minor, bank.currency);
      await store.entries.save([
        Payment(
          accountId: bank.id!,
          day: testChange().today,
          amount: euros(-4000),
          payee: 'Distributeur',
          splits: [Split(amount: euros(-4000))],
          fees: [Fee(accountId: bank.id!, amount: euros(150))],
        ),
      ], testChange());
    });
    await letLedgerWork(tester);
    final fee = (await entries(
      tester,
      store,
    )).whereType<Payment>().singleWhere((one) => one.feeOfId != null);
    final home = tester.element(find.byType(Scaffold).first);
    unawaited(openEntry(home, fee));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.text('Pour qui ?'.shown), findsNothing);
  });

  testWidgets('a shop that got two names on one line reads each once', (
    tester,
  ) async {
    await showApp(tester, ledger: fillPeople, phone: _tall);
    await add(tester);
    await type(tester, '30');
    await tapAndSettle(tester, find.text('Répartir'));
    for (final (at, name) in ['Inès', 'ines'].indexed) {
      await tapAndSettle(
        tester,
        at == 0
            ? find.text('Pour qui ?'.shown).first
            : find.text('Pour qui ?'.shown),
      );
      await tester.enterText(find.byType(TextField).last, name);
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Choisir ce nom'));
    }
    expect(find.text('Pour Inès'), findsNWidgets(2));
    await tapAndSettle(tester, find.text('Parts égales'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'OK'));
    expect(find.text('Pour Inès'), findsOneWidget);
  });

  testWidgets('one purchase is divided between names', (tester) async {
    final store = await showApp(tester, ledger: fillPeople, phone: _tall);
    await add(tester);
    await type(tester, '30');
    await tapAndSettle(tester, find.text('Pour qui ?'.shown));
    await tapAndSettle(tester, find.widgetWithText(ChoiceChip, 'Léa'));
    await tapAndSettle(tester, find.text('Répartir'));
    // The name of the whole is the one of the first part.
    expect(find.text('Pour Léa'), findsOneWidget);
    await tapAndSettle(tester, find.text('Pour qui ?'.shown));
    // The name of the other part stays where it was.
    final lea = tester.getTopLeft(find.widgetWithText(ChoiceChip, 'Léa'));
    final sami = tester.getTopLeft(find.widgetWithText(ChoiceChip, 'Sami'));
    expect((lea.dy, lea.dx < sami.dx), (sami.dy, true));
    await tapAndSettle(tester, find.widgetWithText(ChoiceChip, 'Sami'));
    await tapAndSettle(tester, find.text('Parts égales'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'OK'));
    expect(find.text('2 parts'), findsOneWidget);
    expect(find.text('Pour Léa, Sami'), findsOneWidget);
    expect(find.text('Pour qui ?'.shown), findsNothing);
    await save(tester);
    expect(
      [
        for (final part in (await newest<Payment>(tester, store)).splits)
          (part.amount.minor, part.person),
      ],
      [(-1500, 'Léa'), (-1500, 'Sami')],
    );
  });

  testWidgets('the names used at a shop are offered first there', (
    tester,
  ) async {
    await showApp(tester, ledger: fillPeople);
    await add(tester);
    await type(tester, '6');
    await tester.enterText(find.byType(TextField).first, 'Chausseur');
    await tester.pumpAndSettle();
    final sami = tester.getTopLeft(find.text('Pour Sami')).dx;
    expect(sami, lessThan(tester.getTopLeft(find.text('Pour Léa')).dx));
  });

  testWidgets('a month tells what was noted for each', (tester) async {
    await showApp(tester, ledger: fillPeople, phone: _tall);
    await openPeople(tester);
    expect(beside(tester, 'Léa'), '9200 EUR');
    expect(beside(tester, 'Sami'), '6500 EUR');
    expect(beside(tester, 'Sans nom'), isNotNull);
    expect(says('Qui doit de l’argent à qui est dans'), findsOneWidget);
    // Each opens the parts it is made of.
    await tapAndSettle(tester, find.text('Sami'));
    expect(find.text('Chausseur'), findsOneWidget);
    expect(find.text('Bazar'), findsOneWidget);
    expect(find.text('Cantine'), findsNothing);
    // The one that is divided shows its whole amount.
    expect(says('ne compte ici que pour sa part'), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, find.byTooltip('Mois précédent'));
    // Nothing that month: the names stay, to be changed or removed.
    expect(beside(tester, 'Léa'), '0 EUR');
  });

  testWidgets('the page before any name says how to start', (tester) async {
    await showApp(tester, ledger: fillLedger, phone: _tall);
    await openPeople(tester);
    expect(says('Aucun nom pour l’instant'), findsOneWidget);
    expect(find.text('Sans nom'), findsNothing);
  });

  testWidgets('a name is changed, joined to another, and removed', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillPeople, phone: _tall);
    await openPeople(tester);
    await tapAndSettle(tester, find.byTooltip('Modifier Sami'));
    await tester.enterText(find.byType(TextField), 'Samy');
    await tester.pumpAndSettle();
    await save(tester);
    expect(beside(tester, 'Samy'), '6500 EUR');

    // A name that is there already: they become one, after a question.
    await tapAndSettle(tester, find.byTooltip('Modifier Samy'));
    await tester.enterText(find.byType(TextField), 'léa');
    await tester.pumpAndSettle();
    await save(tester);
    expect(says('Fusionner Samy avec Léa ?'), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    expect(await names(tester, store), ['Léa', 'Samy']);
    await save(tester);
    await tapAndSettle(tester, find.text('Fusionner'));
    expect(beside(tester, 'Léa'), '15700 EUR');
    expect(await names(tester, store), ['Léa']);

    final before = (await entries(tester, store)).length;
    await tapAndSettle(tester, find.byTooltip('Modifier Léa'));
    await tapAndSettle(tester, find.text('Retirer ce nom'));
    // The one that held both is counted once.
    expect(says('4 opérations ne porteront plus ce nom'), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    expect(await names(tester, store), ['Léa']);
    await tapAndSettle(tester, find.text('Retirer ce nom'));
    await tapAndSettle(tester, find.text('Retirer'));
    expect(await names(tester, store), isEmpty);
    expect(await entries(tester, store), hasLength(before));
    expect(says('Aucun nom pour l’instant'), findsOneWidget);
  });

  testWidgets('the list is filtered by a name', (tester) async {
    await showApp(tester, ledger: fillPeople, phone: _tall);
    await tapAndSettle(tester, find.text('Opérations'));
    await tapAndSettle(tester, find.byTooltip('Filtrer'));
    await findAndTap(tester, chip('Sami'));
    await tapAndSettle(tester, find.byType(FilledButton).last);
    expect(find.text('Chausseur'), findsOneWidget);
    expect(find.text('Cantine'), findsNothing);
    expect(says('Pour Sami'), findsOneWidget);
  });

  testWidgets('a name that is gone is no filter any more', (tester) async {
    final store = await showApp(tester, ledger: fillPeople, phone: _tall);
    await tapAndSettle(tester, find.text('Opérations'));
    await tapAndSettle(tester, find.byTooltip('Filtrer'));
    await findAndTap(tester, chip('Sami'));
    await tapAndSettle(tester, find.byType(FilledButton).last);
    expect(find.text('Cantine'), findsNothing);
    final sami = (await readLedger(
      tester,
      store.people.watch().first,
    )).singleWhere((one) => one.name == 'Sami');
    await tester.runAsync(() => store.people.remove(sami.id, testChange()));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.byType(InputChip), findsNothing);
    expect(find.text('Cantine'), findsWidgets);
  });
}

extension on String {
  /// With the spaces of a French sentence that do not break.
  String get shown => replaceAll(' ?', '\u00a0?');
}
