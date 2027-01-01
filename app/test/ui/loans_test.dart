import 'package:engines/engines.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

const _tall = Size(412, 2400);

/// Money lent and borrowed (`LED-020`, `SCR-036`), as the user meets it.
void main() {
  LedgerTile? tile(WidgetTester tester, String title) => tester
      .widgetList<LedgerTile>(
        find.byWidgetPredicate(
          (widget) => widget is LedgerTile && widget.title == title,
        ),
      )
      .firstOrNull;

  Future<void> openLoans(WidgetTester tester) async {
    await openSetting(tester, Icons.account_balance_outlined);
    await findAndTap(tester, find.text('Prêts et emprunts'));
  }

  Future<void> openPerson(WidgetTester tester, String name) async {
    await openLoans(tester);
    await findAndTap(tester, find.text(name));
  }

  Future<void> lend(Store store, String person, int minor) async {
    final current = (await store.accounts.watch().first).singleWhere(
      (account) => account.name == 'Compte courant',
    );
    final amount = Money(-minor, current.currency);
    await store.entries.save([
      Payment(
        accountId: current.id!,
        day: testDay,
        amount: amount,
        isLoan: true,
        splits: [Split(amount: amount, person: person)],
      ),
    ], testChange());
  }

  Future<Money> owes(WidgetTester tester, Store store, String name) async =>
      (await readLedger(
        tester,
        store.loans.watch(testDay).first,
      )).singleWhere((one) => one.name == name).trail.now;

  testWidgets('one is given, and comes back', (tester) async {
    final store = await showApp(tester, ledger: fillLedger);
    await add(tester);
    await type(tester, '50');
    await tapAndSettle(tester, find.text('Prêt'));
    // Nothing of a purchase is asked.
    expect(says('Pour qui ?'), findsNothing);
    expect(find.text('Commerçant'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Choisissez une personne'),
          )
          .onPressed,
      isNull,
    );
    await tapAndSettle(tester, says('À qui ?'));
    await tester.enterText(find.byType(TextField).last, 'Sami');
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Choisir ce nom'));
    expect(chip('À Sami'), findsOneWidget);
    expect(says('Avant : rien n’est dû entre vous et Sami'), findsOneWidget);
    expect(says('Après : Sami vous doit 50,00 €'), findsOneWidget);
    await save(tester);
    final given = await newest<Payment>(tester, store);
    expect((given.isLoan, given.amount.minor), (true, -5000));

    await add(tester);
    await type(tester, '20');
    await tapAndSettle(tester, find.text('Prêt'));
    await tapAndSettle(tester, find.text('Je reçois'));
    // The one who owes is one tap away.
    await tapAndSettle(tester, chip('De Sami'));
    expect(says('Avant : Sami vous doit 50,00 €'), findsOneWidget);
    expect(says('Après : Sami vous doit 30,00 €'), findsOneWidget);
    await save(tester);
    expect((await newest<Payment>(tester, store)).amount.minor, 2000);
    expect((await owes(tester, store, 'Sami')).minor, 3000);
    await tapAndSettle(tester, find.text('Opérations'));
    expect(find.textContaining('prêté ·'), findsOneWidget);
    expect(find.textContaining('vous a rendu ·'), findsOneWidget);
  });

  testWidgets('what was typed for a purchase waits behind it', (tester) async {
    final store = await showApp(tester, ledger: fillPeople);
    await add(tester);
    await type(tester, '12');
    await tapAndSettle(tester, find.text('Prêt'));
    await tapAndSettle(tester, chip('À Léa'));
    await tapAndSettle(tester, find.text('Dépense'));
    await save(tester);
    final spent = await newest<Payment>(tester, store);
    expect((spent.isLoan, spent.splits.single.person), (false, 'Léa'));
  });

  testWidgets('an expense becomes one, and is one again', (tester) async {
    final store = await showApp(tester, ledger: fillPeople, phone: _tall);
    await tapAndSettle(tester, find.text('Opérations'));
    await findAndTap(tester, find.text('Chausseur'));
    await tapAndSettle(tester, find.text('Prêt'));
    expect(says('Après : Sami vous doit 60,00 €'), findsOneWidget);
    await save(tester);
    expect(find.text('C’est un prêt'), findsOneWidget);
    expect((await owes(tester, store, 'Sami')).minor, 6000);
    await tapAndSettle(tester, find.text('Annuler'));
    final again = (await entries(
      tester,
      store,
    )).whereType<Payment>().singleWhere((one) => one.payee == 'Chausseur');
    expect((again.isLoan, again.splits.single.person), (false, 'Sami'));
  });

  testWidgets('one that is a loan no more is one again, even repaid', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLoans, phone: _tall);
    final all = (await entries(tester, store)).whereType<Payment>();
    final lent = all.singleWhere(
      (one) => one.isLoan && one.amount.minor == -5000,
    );
    final came = all.firstWhere((one) => !one.isLoan && one.amount.minor > 0);
    await tapAndSettle(tester, find.text('Opérations'));
    await findAndTap(tester, find.text('Sami').first);
    await tapAndSettle(tester, find.text('Dépense'));
    await save(tester);
    expect(find.text('Ce n’est plus un prêt'), findsOneWidget);
    await readLedger(
      tester,
      store.repayments.link(lent.id!, came.id!, testChange()),
    );
    await tapAndSettle(tester, find.text('Annuler'));
    final again = await readLedger(tester, store.entries.read(lent.id!));
    expect((again! as Payment).isLoan, isTrue);
    expect((await owes(tester, store, 'Sami')).minor, 5000);
  });

  testWidgets('one that is repaid says why it cannot', (tester) async {
    await showApp(tester, ledger: fillPaidBack, phone: _tall);
    await tapAndSettle(tester, find.text('Opérations'));
    await findAndTap(tester, find.text('Chez Nadia'));
    await tapAndSettle(tester, find.text('Prêt'));
    expect(says('un remboursement est lié'), findsOneWidget);
    expect(find.text('Je donne'), findsNothing);
  });

  testWidgets('the page says who owes what, apart from the accounts', (
    tester,
  ) async {
    await showApp(tester, ledger: fillLoans, phone: _tall);
    await openLoans(tester);
    expect(says('On vous doit 110,00 €'), findsOneWidget);
    expect(says('Vous devez 80,00 €'), findsOneWidget);
    expect(says('On vous doit 500,000 TND'), findsOneWidget);
    expect(tile(tester, 'Sami')!.money!.minor, 5000);
    expect(tile(tester, 'Léa')!.subtitle, startsWith('vous lui devez'));
    // The largest first.
    double top(String name) => tester.getTopLeft(find.text(name)).dy;
    expect(top('Léa') < top('Inès') && top('Inès') < top('Sami'), isTrue);
    expect(find.text('Nadia'), findsNothing);
    // What is planned did not come back yet.
    expect(tile(tester, 'Inès')!.subtitle, isNot(contains('reçu')));
    await tapAndSettle(tester, find.text('1 personne avec qui rien n’est dû'));
    expect(find.text('Nadia'), findsOneWidget);
  });

  testWidgets('a person has a trail, the newest first', (tester) async {
    await showApp(tester, ledger: fillLoans, phone: _tall);
    await openPerson(tester, 'Sami');
    expect(says('Sami vous doit 50,00 €'), findsOneWidget);
    final lines = tester.widgetList<LedgerTile>(find.byType(LedgerTile));
    expect(
      [for (final line in lines) line.title],
      ['Prêté', 'Vous a rendu', 'Prêté'],
    );
    final said = [for (final line in lines) line.subtitle!];
    expect(said[1], contains('solde celui du 5 nov.'));
    expect(said[1], contains('rien n’est dû'));
    expect(said[2], contains('soldé le 10 déc.'));
    expect(said[2], contains('Réparation du vélo'));
    await tapAndSettle(tester, find.text('Vous a rendu'));
    expect(chip('De Sami'), findsOneWidget);
  });

  testWidgets('all is settled, and that is taken back', (tester) async {
    final store = await showApp(tester, ledger: fillLoans, phone: _tall);
    await openPerson(tester, 'Léa');
    await tapAndSettle(tester, chip('Tout est réglé'));
    expect(says('ni une dépense ni un revenu'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.widgetWithText(FilledButton, 'Tout est réglé'),
    );
    expect(says('Rien n’est dû entre vous et Léa'), findsOneWidget);
    expect((await owes(tester, store, 'Léa')).isZero, isTrue);
    expect(chip('Tout est réglé'), findsNothing);
    await tapAndSettle(tester, find.text('Annuler'));
    expect((await owes(tester, store, 'Léa')).minor, -8000);
    // Later, from its line.
    await tapAndSettle(tester, chip('Tout est réglé'));
    await tapAndSettle(
      tester,
      find.widgetWithText(FilledButton, 'Tout est réglé'),
    );
    await tapAndSettle(tester, find.byIcon(Icons.undo));
    expect((await owes(tester, store, 'Léa')).minor, -8000);
  });

  testWidgets('nothing is settled before what is planned', (tester) async {
    await showApp(tester, ledger: fillLoans, phone: _tall);
    await openPerson(tester, 'Inès');
    expect(says('Un mouvement est prévu le 2 janv.'), findsOneWidget);
    expect(
      says('Avec ce qui est prévu, rien ne sera dû entre vous et Inès'),
      findsOneWidget,
    );
    expect(chip('Tout est réglé'), findsNothing);
    expect(chip('C’était un cadeau'), findsNothing);
  });

  testWidgets('a loan was a gift, until it is undone', (tester) async {
    final store = await showApp(tester, ledger: fillLoans, phone: _tall);
    await openPerson(tester, 'Sami');
    await tapAndSettle(tester, chip('C’était un cadeau'));
    // The only one is ticked already.
    expect(says('Ce mois change : décembre 2026'), findsOneWidget);
    await tapAndSettle(tester, find.byType(Checkbox));
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    expect(find.text('Choisissez un prêt'), findsOneWidget);
    await tapAndSettle(tester, find.byType(Checkbox));
    await save(tester);
    expect(find.text('C’est un cadeau maintenant'), findsOneWidget);
    expect(says('Rien n’est dû entre vous et Sami'), findsOneWidget);
    expect(find.text('Donné en cadeau'), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    expect((await owes(tester, store, 'Sami')).minor, 5000);
    expect(find.text('Donné en cadeau'), findsNothing);
  });

  testWidgets('the undo of a gift goes when one of them is changed', (
    tester,
  ) async {
    final store = await showApp(
      tester,
      ledger: (store) async {
        await fillLoans(store);
        await lend(store, 'Sami', 2000);
      },
      phone: _tall,
    );
    await openPerson(tester, 'Sami');
    await tapAndSettle(tester, chip('C’était un cadeau'));
    for (final box in [0, 1]) {
      await tapAndSettle(tester, find.byType(Checkbox).at(box));
    }
    expect(says('Ce seront des dépenses'), findsOneWidget);
    await save(tester);
    expect(find.text('Ce sont des cadeaux maintenant'), findsOneWidget);
    await tapAndSettle(tester, find.text('Donné en cadeau'));
    await tapAndSettle(tester, says('20,00 €').last);
    await type(tester, '21');
    await save(tester);
    expect(find.text('Annuler'), findsNothing);
    expect((await owes(tester, store, 'Sami')).minor, 0);
  });

  testWidgets('what was owed before the app is typed', (tester) async {
    final store = await showApp(tester, ledger: fillLedger, phone: _tall);
    await openLoans(tester);
    expect(find.textContaining('Notez ici l’argent'), findsOneWidget);
    await tapAndSettle(tester, find.text('Dû avant l’application'));
    await tapAndSettle(tester, find.text('Je devais'));
    await tapAndSettle(tester, find.text('Personne'));
    await tester.enterText(find.byType(TextField).last, 'Karim');
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Choisir ce nom'));
    await tapAndSettle(tester, find.text('Montant'));
    await type(tester, '300');
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'OK'));
    await save(tester);
    expect((await owes(tester, store, 'Karim')).minor, -30000);
    await tapAndSettle(tester, find.text('Annuler'));
    expect(says('Vous devez 300,00 €'), findsNothing);
    await tapAndSettle(tester, find.text('Dû avant l’application'));
    await tapAndSettle(tester, find.text('Je devais'));
    await tapAndSettle(tester, find.text('Personne'));
    expect(find.text('Karim'), findsNothing, reason: 'the undo took it too');
    await tester.enterText(find.byType(TextField).last, 'Karim');
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Choisir ce nom'));
    await tapAndSettle(tester, find.text('Montant'));
    await type(tester, '300');
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'OK'));
    await save(tester);
    expect(says('Vous devez 300,00 €'), findsOneWidget);
    await tapAndSettle(tester, find.text('Karim'));
    expect(tile(tester, 'Dû avant l’application'), isNotNull);
  });

  testWidgets('one that is deleted says what is owed now', (tester) async {
    await showApp(tester, ledger: fillLoans, phone: _tall);
    await openPerson(tester, 'Sami');
    await tapAndSettle(tester, find.text('Vous a rendu'));
    await tapAndSettle(tester, find.byTooltip('Supprimer'));
    expect(
      says('Supprimé. Sami vous doit maintenant 250,00 €'),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.text('Annuler'));
    expect(says('Sami vous doit 50,00 €'), findsOneWidget);
  });

  testWidgets('a name of one is changed, never removed', (tester) async {
    await showApp(tester, ledger: fillLoans, phone: _tall);
    await tapAndSettle(tester, find.byIcon(Icons.bar_chart).first);
    await findAndTap(tester, find.text('Pour qui').first);
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined).first);
    expect(says('ce nom ne peut pas être retiré'), findsOneWidget);
    expect(find.text('Retirer ce nom'), findsNothing);
  });

  testWidgets('hidden amounts leave the names', (tester) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillLoans(store);
        await store.settings.write(.amountsHidden, 'yes', now: testNow);
      },
      phone: _tall,
    );
    await openPerson(tester, 'Sami');
    expect(find.textContaining('50,00'), findsNothing);
    expect(find.textContaining('Sami vous doit'), findsOneWidget);
  });
}
