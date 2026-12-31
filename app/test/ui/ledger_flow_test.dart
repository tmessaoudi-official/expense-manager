import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations_fr.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// What a person does with the app, from the first account on.
void main() {
  testWidgets('a first account is made from an empty home', (tester) async {
    final store = await showApp(tester);
    await tapAndSettle(tester, find.text('Ajouter un compte'));
    // Nothing to save yet.
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.enterText(find.byType(TextField).first, 'Banque');
    await tapAndSettle(tester, find.text('Solde actuel'));
    await type(tester, '1250,5');
    await tapAndSettle(tester, find.text('OK'));
    await save(tester);
    expect(amount('1_250,50 €'), findsNWidgets(2));
    final owner = await readLedger(tester, store.identity.watchOwner().first);
    expect(owner!.homeCurrency.code, 'EUR');
  });

  testWidgets('a purchase is saved in three taps after the amount', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    final before = (await entries(tester, store)).length;
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    await type(tester, '4,2');
    await tapAndSettle(tester, chip('Café'));
    await save(tester);
    expect(find.byType(EntryScreen), findsNothing);
    final all = await entries(tester, store);
    expect(all, hasLength(before + 1));
    final saved = all.first as Payment;
    expect(saved.amount.minor, -420);
    expect(saved.day, Day(2026, 12, 22));
    expect(saved.splits.single.source, CategorySource.user);
    expect(find.text('Enregistré'), findsOneWidget);

    await tapAndSettle(tester, find.text('Annuler'));
    expect(await entries(tester, store), hasLength(before));
  });

  testWidgets('what was being typed is there after the app was killed', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    await type(tester, '12,34');
    await tester.enterText(find.byType(TextField), 'Pharmacie');
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    await showApp(tester, store: store);
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    expect(amount('12,34 €'), findsOneWidget);
    expect(find.text('Pharmacie'), findsOneWidget);
    expect(find.text('Votre saisie est revenue.'), findsOneWidget);

    await tapAndSettle(tester, find.text('Recommencer'));
    expect(amount('0 €'), findsOneWidget);
    expect(find.text('Pharmacie'), findsNothing);
    await tapAndSettle(tester, find.byType(CloseButton));
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    expect(find.text('Votre saisie est revenue.'), findsNothing);
  });

  testWidgets('a payee that is known fills its category, and lets the user '
      'change it', (tester) async {
    final store = await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    await type(tester, '9');
    await tester.enterText(find.byType(TextField), 'dar el');
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Dar El Marsa'));
    expect(find.text('Restaurants, proposée'), findsOneWidget);
    await save(tester);
    var saved = (await entries(tester, store)).first as Payment;
    expect(saved.splits.single.source, CategorySource.payeeDefault);

    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    await type(tester, '8');
    await tapAndSettle(tester, chip('Café'));
    await tester.enterText(find.byType(TextField), 'Dar El Marsa');
    await tester.pumpAndSettle();
    await save(tester);
    saved = (await entries(tester, store)).first as Payment;
    expect(saved.splits.single.source, CategorySource.user);
  });

  testWidgets('an amount follows the decimals of its account', (tester) async {
    final store = await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    await tapAndSettle(tester, chip('Compte courant'));
    await tapAndSettle(tester, find.text('Compte à Tunis'));
    await type(tester, '14,5678');
    await save(tester);
    final saved = (await entries(tester, store)).first as Payment;
    expect(saved.amount, Money(-14567, Currency.of('TND')));
    // The account is offered first the next time.
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    expect(find.text('Compte à Tunis'), findsOneWidget);
  });

  testWidgets('a purchase is divided, with what is left to assign', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    await type(tester, '10');
    await tapAndSettle(tester, find.text('Plus'));
    await tapAndSettle(tester, find.text('Répartir'));
    final done = find.widgetWithText(FilledButton, 'OK');
    expect(tester.widget<FilledButton>(done).onPressed, isNull);
    await tapAndSettle(tester, find.byTooltip('Retirer la part 2'));
    await tapAndSettle(tester, amount('10 €'));
    await tester.longPress(find.byIcon(Icons.backspace_outlined));
    await tester.pump();
    await type(tester, '7,5');
    await tapAndSettle(tester, done.last);
    expect(amount('Reste 2,50 € à répartir'), findsNothing);
    expect(find.textContaining('à répartir'), findsOneWidget);
    await tapAndSettle(tester, find.text('Ajouter une part'));
    await tapAndSettle(tester, find.text('Parts égales'));
    await tapAndSettle(tester, done);
    await save(tester);
    final saved = (await entries(tester, store)).first as Payment;
    expect(saved.splits.map((split) => split.amount.minor), [-500, -500]);
  });

  testWidgets('a transfer leaves one account and reaches another', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    await type(tester, '50');
    await tapAndSettle(tester, find.text('Virement'));
    expect(find.text('Choisissez le compte qui reçoit'), findsOneWidget);
    await tapAndSettle(tester, find.textContaining('Vers quel compte'));
    await tapAndSettle(tester, find.text('Livret'));
    await save(tester);
    final saved = (await entries(tester, store)).first as Transfer;
    expect(saved.sent.minor, 5000);
    // Savings and spendable both follow.
    expect(amount('5_250,00 €'), findsOneWidget);
    expect(amount('3_887,75 €'), findsOneWidget);
  });

  testWidgets('an entry is changed, repeated and deleted', (tester) async {
    final store = await showApp(tester, ledger: fillLedger);
    final before = (await entries(tester, store)).length;
    await tapAndSettle(tester, find.text('Opérations'));
    await tapAndSettle(tester, find.text('Épicerie Barbès'));
    await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
    await type(tester, '9');
    await save(tester);
    expect(amount('-32,19 €'), findsOneWidget);

    await tapAndSettle(tester, find.text('Épicerie Barbès'));
    await tapAndSettle(tester, find.byTooltip('Dupliquer'));
    await save(tester);
    expect(await entries(tester, store), hasLength(before + 1));

    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    await tester.fling(find.text('Dar El Marsa'), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Dar El Marsa'), findsNothing);
    expect(await entries(tester, store), hasLength(before));
    await tapAndSettle(tester, find.text('Annuler'));
    expect(find.text('Dar El Marsa'), findsOneWidget);
    expect(await entries(tester, store), hasLength(before + 1));
  });

  testWidgets('correcting one entry leaves the undo of another', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.text('Opérations'));
    await tester.fling(
      find.widgetWithText(EntryTile, 'Dar El Marsa'),
      const Offset(400, 0),
      999,
    );
    await tester.pumpAndSettle();
    await letLedgerWork(tester);
    await tapAndSettle(tester, find.text('Épicerie Barbès'));
    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pump();
    await save(tester);
    await tapAndSettle(tester, find.text('Annuler'));
    expect(await entries(tester, store), hasLength(6));
  });

  testWidgets('the undo goes away after ten seconds', (tester) async {
    await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.text('Opérations'));
    await tester.fling(find.byType(EntryTile).first, const Offset(400, 0), 999);
    await tester.pumpAndSettle();
    expect(find.text('Annuler'), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    expect(find.text('Annuler'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Annuler'), findsNothing);
  });

  testWidgets('the currency of an account in use is locked, and says why', (
    tester,
  ) async {
    await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.text('Compte à Tunis'));
    await tapAndSettle(tester, find.byTooltip('Modifier le compte'));
    expect(find.textContaining('Elle ne change plus'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
  });

  testWidgets('a form that is older than its entry does not take its place', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    final before = (await entries(tester, store)).firstWhere(
      (entry) => entry is Payment && entry.splits.length == 1,
    ) as Payment;
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await findAndTap(tester, says(before.payee!).first);
    expect(find.byType(EntryScreen), findsOneWidget);
    // A reminder leads to the same entry, over the form.
    final other = Payment(
      id: before.id,
      accountId: before.accountId,
      day: before.day,
      amount: before.amount + before.amount,
      splits: [
        Split(
          amount: before.amount + before.amount,
          categoryId: before.splits.single.categoryId,
        ),
      ],
      payee: before.payee,
    );
    await tester.runAsync(
      () => store.entries.save([
        other,
      ], testChange(later: const Duration(minutes: 1))),
    );
    await save(tester);
    expect(find.text(AppLocalizationsFr().entryMovedOn), findsOneWidget);
    expect(find.byType(EntryScreen), findsOneWidget);
    expect(
      (await entries(
        tester,
        store,
      )).firstWhere((entry) => entry.id == before.id),
      isA<Payment>().having((it) => it.amount, 'amount', other.amount),
    );
  });

  testWidgets('an archived account leaves the lists, and comes back', (
    tester,
  ) async {
    await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.text('Livret'));
    await tapAndSettle(tester, find.byTooltip('Modifier le compte'));
    final archive = find.text('Archiver');
    await tester.scrollUntilVisible(
      archive,
      200,
      // The page, not the inside of a field.
      scrollable: find
          .descendant(
            of: find.byType(ListView).hitTestable(),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tapAndSettle(tester, archive);
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.text('Livret'), findsNothing);
    await tapAndSettle(tester, find.text('Annuler'));
    expect(find.text('Livret'), findsOneWidget);
  });

  testWidgets('a category is renamed, and merged with another', (tester) async {
    final store = await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.byTooltip('Réglages'));
    await tapAndSettle(tester, find.text('Catégories'));
    await tapAndSettle(tester, find.text('Alimentation'));
    await tapAndSettle(tester, find.text('Café'));
    await tester.enterText(find.byType(TextField), 'Cafés du matin');
    await tester.pump();
    await save(tester);
    expect(find.text('Cafés du matin'), findsOneWidget);

    await tapAndSettle(tester, find.text('Cafés du matin'));
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Fusionner avec…'));
    await tester.enterText(find.byType(TextField).last, 'boul');
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Boulangerie').last);
    await tapAndSettle(tester, find.text('Fusionner'));
    expect(find.text('Cafés du matin'), findsNothing);
    final coffee = (await entries(
      tester,
      store,
    )).whereType<Payment>().firstWhere((entry) => entry.amount.minor == -250);
    final categories = await readLedger(tester, store.categories.watch().first);
    expect(
      categories
          .firstWhere((one) => one.id == coffee.splits.single.categoryId)
          .nameKey,
      'food.bakery',
    );
  });

  testWidgets('a payee given the name of another is merged with it', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.byTooltip('Réglages'));
    await tapAndSettle(tester, find.text('Commerces et personnes'));
    await tapAndSettle(tester, find.text('Épicerie Barbès'));
    await tester.enterText(find.byType(TextField), 'le marche du coin');
    await tester.pump();
    await save(tester);
    expect(find.textContaining('Fusionner Épicerie Barbès'), findsOneWidget);
    await tapAndSettle(tester, find.text('Fusionner'));
    final payees = await readLedger(tester, store.payees.watch().first);
    expect(payees.map((payee) => payee.name), [
      'Dar El Marsa',
      'Le Marché du coin',
    ]);
  });
  testWidgets('two payees are merged with the category chosen, or not at all', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.byTooltip('Réglages'));
    await tapAndSettle(tester, find.text('Commerces et personnes'));
    await tapAndSettle(tester, find.text('Épicerie Barbès'));
    await tapAndSettle(tester, find.text('Catégorie habituelle'));
    await tester.enterText(find.byType(TextField).last, 'boul');
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Boulangerie').last);
    await tester.enterText(find.byType(TextField), 'le marche du coin');
    await tester.pump();
    // The phone is full after the merge, before the category.
    await tester.runAsync(
      () => breakLedger(
        store,
        'CREATE TRIGGER full BEFORE UPDATE OF default_category_id ON payee '
        'WHEN NEW.default_category_id = '
        "(SELECT id FROM category WHERE name_key = 'food.bakery') "
        "BEGIN SELECT RAISE(ABORT, 'full'); END",
      ),
    );
    await save(tester);
    await tapAndSettle(tester, find.text('Fusionner'));
    expect(says('Rien n’a été enregistré'), findsOneWidget);
    final payees = await readLedger(tester, store.payees.watch().first);
    expect(payees, hasLength(3));
  });
}
