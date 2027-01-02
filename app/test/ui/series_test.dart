import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations_fr.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/series/series_form.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:expense_manager/ui/series/upcoming_view.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import '../rates/network.dart';
import 'screens.dart';
import 'steps.dart';

/// The whole page at once.
const _tall = Size(412, 4000);

final Currency _eur = Currency.of('EUR');

/// What comes back, as the user meets it (`SCR-014`, `OBL-001` to `OBL-006`).
void main() {
  Future<Store> open(
    WidgetTester tester, {
    Future<void> Function(Store) ledger = fillSeries,
    RecordingNetwork? network,
  }) async {
    final store = await showApp(
      tester,
      ledger: ledger,
      phone: _tall,
      network: network,
    );
    await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
    return store;
  }

  Future<List<Followed>> all(WidgetTester tester, Store store) =>
      readLedger(tester, store.series.watch(testDay).first);

  Future<Followed> one(WidgetTester tester, Store store, String name) async =>
      (await all(
        tester,
        store,
      )).singleWhere((of) => (of.facts.name ?? of.payee) == name);

  /// The date of [name] on [day].
  Future<DueDate> dateOf(
    WidgetTester tester,
    Store store,
    String name,
    Day day,
  ) async => (await one(
    tester,
    store,
    name,
  )).dates.singleWhere((date) => date.day == day);

  /// The line of [name] among what is due.
  Finder due(String name) => find.text(name).first;

  Finder series(String name) => find.widgetWithText(SeriesTile, name);

  Future<void> undo(WidgetTester tester) =>
      tapAndSettle(tester, find.text('Annuler'));

  group('what is due', () {
    testWidgets('is told by week, with a total for each currency', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('En attente'), findsOneWidget);
      // Late, and again in three weeks.
      expect(says('À payer : 12,99 €'), findsNWidgets(2));
      expect(find.text('Cette semaine'), findsOneWidget);
      expect(says('À payer : 85,00 € + 45,000 TND'), findsOneWidget);
      expect(says('À recevoir : 2 314,00 €'), findsOneWidget);
      expect(says('Non payé · Samedi 12 décembre'), findsOneWidget);
      expect(
        says('Mercredi 23 décembre · 13 rajab 1448 · montant variable'),
        findsOneWidget,
      );
    });

    testWidgets('goes to three months when the user asks', (tester) async {
      await open(tester);
      expect(says('Mercredi 3 mars 2027'), findsNothing);
      await tapAndSettle(tester, find.text('Voir trois mois'));
      expect(says('Mercredi 3 mars 2027'), findsOneWidget);
      expect(find.text('Voir trois mois'), findsNothing);
    });

    testWidgets('is nothing yet: the page says what to add', (tester) async {
      await open(tester, ledger: fillLedger);
      expect(
        find.text(
          'Ajoutez votre loyer, un abonnement ou votre salaire pour voir ce '
          'qui arrive.',
        ),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('Ajouter une échéance'));
      expect(find.byType(SeriesForm), findsOneWidget);
    });
  });

  group('a date', () {
    testWidgets('that is ahead is paid today, and that is taken back', (
      tester,
    ) async {
      final store = await open(tester);
      await tapAndSettle(tester, due('Loyer'));
      await tapAndSettle(tester, find.text('Payé'));
      final paid = await newest<Payment>(tester, store);
      expect(paid.payee, 'Agence des Lilas');
      expect(paid.amount, Money(-75000, _eur));
      expect(paid.day, testDay);
      final date = await dateOf(tester, store, 'Loyer', Day(2027, 1, 3));
      expect(date.paidBy?.id, paid.id);
      await undo(tester);
      expect(
        (await dateOf(tester, store, 'Loyer', Day(2027, 1, 3))).isOpen,
        isTrue,
      );
      expect(
        (await entries(tester, store)).where((entry) => entry.id == paid.id),
        isEmpty,
      );
    });

    testWidgets('that is over asks which day it was paid', (tester) async {
      final store = await open(tester);
      await tapAndSettle(tester, due('Mobile Nord'));
      await tapAndSettle(tester, find.text('Payé'));
      expect(says('Payé quel jour'), findsOneWidget);
      await tapAndSettle(tester, find.text('Samedi 12 décembre').last);
      final date = await dateOf(
        tester,
        store,
        'Mobile Nord',
        Day(2026, 12, 12),
      );
      expect(date.paidBy?.day, Day(2026, 12, 12));
      expect(find.text('En attente'), findsNothing);
    });

    testWidgets('whose amount changes opens the form, and is paid by what is '
        'saved', (tester) async {
      final store = await open(tester);
      await tapAndSettle(tester, due('Énergie du Port'));
      await tapAndSettle(tester, find.text('Payé'));
      expect(find.byType(EntryScreen), findsOneWidget);
      expect(find.text('Énergie du Port'), findsOneWidget);
      await save(tester);
      final date = await dateOf(
        tester,
        store,
        'Énergie du Port',
        Day(2026, 12, 23),
      );
      expect(date.paidBy?.amount, Money(8500, _eur));
      expect(date.isByHand, isTrue);
      // The entry goes, and its date is open again.
      await undo(tester);
      expect(
        (await dateOf(
          tester,
          store,
          'Énergie du Port',
          Day(2026, 12, 23),
        )).isOpen,
        isTrue,
      );
    });

    testWidgets('is skipped, and that is taken back', (tester) async {
      final store = await open(tester);
      await tapAndSettle(tester, due('Mobile Nord'));
      await tapAndSettle(tester, find.text('Sauter cette fois'));
      Future<ExpectedState> state() async =>
          (await dateOf(tester, store, 'Mobile Nord', Day(2026, 12, 12))).state;
      expect(await state(), ExpectedState.skipped);
      await undo(tester);
      expect(await state(), ExpectedState.missed);
    });

    testWidgets('is skipped, then is not, from the page of its bill', (
      tester,
    ) async {
      final store = await open(tester);
      await tapAndSettle(tester, due('Mobile Nord'));
      await tapAndSettle(tester, find.text('Sauter cette fois'));
      await tapAndSettle(tester, series('Mobile Nord'));
      await tapAndSettle(tester, find.widgetWithText(DateTile, 'Sauté'));
      await tapAndSettle(tester, find.text('Ne plus sauter'));
      expect(
        (await dateOf(tester, store, 'Mobile Nord', Day(2026, 12, 12))).state,
        ExpectedState.missed,
      );
    });

    testWidgets('takes a payment the user names, and lets it go', (
      tester,
    ) async {
      final store = await open(tester);
      final day = Day(2026, 12, 12);
      await tapAndSettle(tester, due('Mobile Nord'));
      await tapAndSettle(tester, find.text('Choisir l’opération'));
      await tapAndSettle(
        tester,
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.widgetWithText(EntryTile, 'Épicerie Barbès'),
        ),
      );
      final date = await dateOf(tester, store, 'Mobile Nord', day);
      expect(date.paidBy?.amount, Money(3215, _eur));
      await tapAndSettle(tester, series('Mobile Nord'));
      await tapAndSettle(tester, says('Samedi 12 décembre'));
      await tapAndSettle(tester, find.text('Ce n’est pas ce paiement'));
      expect((await dateOf(tester, store, 'Mobile Nord', day)).isOpen, isTrue);
    });

    testWidgets('that is swiped is paid or skipped, and stays until it is '
        'written', (tester) async {
      final store = await open(tester);
      await tester.drag(due('Loyer'), const Offset(-300, 0));
      await tester.pumpAndSettle();
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      final date = await dateOf(tester, store, 'Loyer', Day(2027, 1, 3));
      expect(date.isOpen, isFalse);
      await undo(tester);
      expect(due('Loyer'), findsOneWidget);
    });

    testWidgets('that is swiped the other way is paid, and once', (
      tester,
    ) async {
      final store = await open(tester);
      final before = await entries(tester, store);
      // Twice, before the ledger answered.
      await tester.drag(due('Loyer'), const Offset(300, 0));
      await tester.pumpAndSettle();
      await tester.drag(due('Loyer'), const Offset(300, 0));
      await tester.pumpAndSettle();
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      final date = await dateOf(tester, store, 'Loyer', Day(2027, 1, 3));
      expect(date.paidBy?.day, testDay);
      expect((await entries(tester, store)).length, before.length + 1);
      await undo(tester);
      expect((await entries(tester, store)).length, before.length);
    });

    testWidgets('is paid and skipped without a gesture too', (tester) async {
      final semantics = tester.ensureSemantics();
      final store = await open(tester);
      Future<void> act(String label) async {
        final node = tester.getSemantics(due('Loyer'));
        final id = CustomSemanticsAction.getIdentifier(
          CustomSemanticsAction(label: label),
        );
        expect(node.getSemanticsData().customSemanticsActionIds, contains(id));
        tester.binding.performSemanticsAction(
          SemanticsActionEvent(
            type: SemanticsAction.customAction,
            viewId: tester.view.viewId,
            nodeId: node.id,
            arguments: id,
          ),
        );
        await tester.pumpAndSettle();
        await letLedgerWork(tester);
        await tester.pumpAndSettle();
      }

      final day = Day(2027, 1, 3);
      await act('Sauter cette fois');
      expect(
        (await dateOf(tester, store, 'Loyer', day)).state,
        ExpectedState.skipped,
      );
      await undo(tester);
      await act('Payé');
      expect((await dateOf(tester, store, 'Loyer', day)).paidBy, isNotNull);
      semantics.dispose();
    });

    testWidgets('that is paid opens its payment', (tester) async {
      await open(tester);
      await tapAndSettle(tester, series('Loyer'));
      await tapAndSettle(tester, says('Jeudi 3 décembre'));
      await tapAndSettle(tester, find.text('Voir l’opération'));
      expect(find.byType(EntryScreen), findsOneWidget);
      // And from there, the bill it is a payment of.
      expect(find.byTooltip('Voir toutes les dates'), findsOneWidget);
    });
  });

  testWidgets('what cannot be read is not called nothing', (tester) async {
    await showApp(
      tester,
      ledger: fillSeries,
      phone: _tall,
      overrides: [
        seriesProvider.overrideWith((ref) => Stream.error(StateError('gone'))),
      ],
    );
    final notRead = find.text(AppLocalizationsFr().notRead);
    expect(notRead, findsWidgets);
    await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
    expect(notRead, findsOneWidget);
    // Nor does a payment offer what it may already be.
    await tapAndSettle(tester, find.text('Opérations'));
    await tapAndSettle(tester, find.byType(EntryTile).first);
    expect(find.byType(EntryScreen), findsOneWidget);
    expect(find.byTooltip('Se répète'), findsNothing);
  });

  group('a new one', () {
    testWidgets('says what is missing, then is there', (tester) async {
      final store = await open(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.text('Ajouter une échéance'));
      expect(find.text('Indiquez qui est payé'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Agence');
      await tester.pumpAndSettle();
      expect(find.text('Entrez un montant'), findsNWidgets(2));
      await tapAndSettle(tester, find.text('Montant'));
      await answer(tester, '640');
      expect(find.text('Choisissez la prochaine date'), findsNWidgets(2));
      await tapAndSettle(tester, find.text('Prochaine échéance'));
      await tapAndSettle(tester, find.text('31'));
      await tapAndSettle(tester, find.text('OK'));
      expect(find.text('Chaque mois, le 31'), findsOneWidget);
      await tapAndSettle(tester, says('Toujours le dernier jour'));
      expect(find.text('Chaque mois, le dernier jour'), findsOneWidget);
      await save(tester);
      final of = await one(tester, store, 'Agence');
      expect(of.agreed.price, Money(64000, _eur));
      expect(of.agreed.recurrence, const Monthly(day: lastDayOfMonth));
      expect(of.agreed.first, Day(2026, 12, 31));
      expect(find.byType(SeriesTile), findsOneWidget);
      await undo(tester);
      expect(await all(tester, store), isEmpty);
    });

    testWidgets('in a currency that is new to the phone gets its rate', (
      tester,
    ) async {
      final network = RecordingNetwork()
        ..answer = ratesOf({'EURUSD': '1.25'}, ['2026-12-21']);
      final store = await open(tester, ledger: fillLedger, network: network);
      await tapAndSettle(tester, find.text('Ajouter une échéance'));
      await tapAndSettle(tester, find.text('Facturé en'));
      await pickInList(tester, 'Dollar des États-Unis');
      await letLedgerWork(tester);
      final held = await readLedger(tester, store.rates.held(testNow));
      expect({for (final one in held) one.quote.code}, contains('USD'));
    });

    testWidgets('begins with the payment it was made from', (tester) async {
      final store = await showApp(tester, ledger: fillLedger, phone: _tall);
      await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
      await tapAndSettle(tester, find.text('Épicerie Barbès'));
      await tapAndSettle(tester, find.byTooltip('Se répète'));
      expect(find.text('Commence avec ce paiement du 22 déc.'), findsOneWidget);
      await tapAndSettle(tester, chip('Chaque semaine'));
      await save(tester);
      final of = await one(tester, store, 'Épicerie Barbès');
      expect(of.dates.first.paidBy?.day, testDay);
      expect(of.next?.day, Day(2026, 12, 29));
      expect(of.facts.categoryId, isNotNull);
    });

    testWidgets('made from an old payment begins with a date that is near', (
      tester,
    ) async {
      final store = await showApp(
        tester,
        ledger: (store) async {
          await fillLedger(store);
          final account = (await store.accounts.watch().first).first;
          await store.entries.save([
            Payment(
              accountId: account.id!,
              day: Day(2026, 11, 25),
              amount: Money(-1500, _eur),
              splits: [Split(amount: Money(-1500, _eur))],
              payee: 'Club',
            ),
          ], testChange());
        },
        phone: _tall,
      );
      await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
      await tapAndSettle(tester, find.text('Club'));
      await tapAndSettle(tester, find.byTooltip('Se répète'));
      // The next one is ahead: nothing is lost between the two.
      expect(find.text('Commence avec ce paiement du 25 nov.'), findsOneWidget);
      // Every week, the one of December 2 is long gone.
      await tapAndSettle(tester, chip('Chaque semaine'));
      expect(says('Première date attendue : 9 déc.'), findsOneWidget);
      await tapAndSettle(tester, find.byType(FilledButton));
      final of = await one(tester, store, 'Club');
      expect(of.dates.first.day, Day(2026, 12, 9));
    });

    testWidgets('of an income asks who pays, and a transfer where to', (
      tester,
    ) async {
      final store = await open(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.text('Ajouter une échéance'));
      await tapAndSettle(tester, chip('Revenu'));
      expect(find.text('Indiquez qui paie'), findsOneWidget);
      expect(says('Se paie tout seul'), findsNothing);
      await tapAndSettle(tester, chip('Virement'));
      expect(find.text('Choisissez le compte qui reçoit'), findsWidgets);
      await tapAndSettle(tester, find.text('Vers le compte'));
      await tapAndSettle(tester, find.text('Livret'));
      await tapAndSettle(tester, find.text('Montant'));
      await answer(tester, '50');
      await tapAndSettle(tester, find.text('Prochaine échéance'));
      await tapAndSettle(tester, find.text('OK'));
      await save(tester);
      final of = (await all(tester, store)).single;
      expect(of.facts.kind, SeriesKind.transfer);
      expect(of.agreed.toAccountId, isNotNull);
      expect(series('Vers\u00a0: Livret'), findsOneWidget);
    });
  });

  group('a bill', () {
    testWidgets('gets another price from its next date on', (tester) async {
      final store = await open(tester);
      await tapAndSettle(tester, series('Loyer'));
      await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
      await tapAndSettle(tester, find.text('Montant'));
      await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
      for (var i = 0; i < 5; i++) {
        if (find.byIcon(Icons.backspace_outlined).evaluate().isEmpty) break;
        await tester.tap(find.byIcon(Icons.backspace_outlined));
        await tester.pump();
      }
      await answer(tester, '780');
      await save(tester);
      final of = await one(tester, store, 'Loyer');
      expect(of.agreed.price, Money(78000, _eur));
      expect(of.dates.first.price, Money(75000, _eur));
      expect(of.agreed.recurrence, const Monthly(day: 3));
      await undo(tester);
      expect(
        (await one(tester, store, 'Loyer')).agreed.price,
        Money(75000, _eur),
      );
    });

    testWidgets('that moves names the open dates it leaves behind', (
      tester,
    ) async {
      final store = await open(tester);
      await tapAndSettle(tester, series('Mobile Nord'));
      await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
      expect(find.text('Garder les dates non réglées d’avant'), findsNothing);
      await tapAndSettle(tester, find.text('Prochaine échéance'));
      await tapAndSettle(tester, find.text('28'));
      await tapAndSettle(tester, find.text('OK'));
      final keep = find.widgetWithText(
        SwitchListTile,
        'Garder les dates non réglées d’avant',
      );
      expect(tester.widget<SwitchListTile>(keep).value, isFalse);
      expect(says('12 déc.'), findsOneWidget);
      await tapAndSettle(tester, keep);
      await save(tester);
      final of = await one(tester, store, 'Mobile Nord');
      expect(of.waiting.map((date) => date.day), [Day(2026, 12, 12)]);
      expect(of.next?.day, Day(2026, 12, 12));
    });

    testWidgets('that comes back less often says which skip it loses', (
      tester,
    ) async {
      final store = await open(tester);
      final nuage = await one(tester, store, 'Nuage');
      final skipped = nuage.dates.map((date) => date.day).elementAt(1);
      expect(skipped, Day(2027, 2, 7));
      await readLedger(
        tester,
        store.series.skip(nuage.id, skipped, testChange()),
      );
      await tester.pumpAndSettle();
      await tapAndSettle(tester, series('Nuage'));
      await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
      expect(says('alors que vous l’aviez sauté'), findsNothing);
      await tapAndSettle(tester, chip('Tous les 3 mois'));
      expect(
        says('alors que vous l’aviez sauté : 7 févr. 2027'),
        findsOneWidget,
      );
    });

    testWidgets('whose price rose says so, and keeps it', (tester) async {
      final store = await open(tester);
      await tapAndSettle(tester, series('Ciné+'));
      expect(says('15,99 € avant, 17,99 € maintenant (+12,5 %)'), findsOne);
      expect(says('Sur un an, environ 24,00 € de plus.'), findsOneWidget);
      await tapAndSettle(tester, find.text('Garder ce prix'));
      expect(find.text('Le prix a changé'), findsNothing);
      expect(
        (await one(tester, store, 'Ciné+')).agreed.price,
        Money(1799, _eur),
      );
      await undo(tester);
      expect(find.text('Le prix a changé'), findsOneWidget);
    });

    testWidgets('says what it cost through time', (tester) async {
      await open(tester);
      await tapAndSettle(tester, series('Ciné+'));
      expect(find.text('Prix payés'), findsOneWidget);
      List<String> since(String day) => linesOf(
        tester,
        find.ancestor(
          of: says('Depuis le $day'),
          matching: find.byType(LedgerTile),
        ),
      );
      expect(since('10 déc.'), [
        'Depuis le 10 déc.',
        '2,00 € de plus (+12,5 %)',
        '17,99 €',
      ]);
      expect(since('10 oct.'), ['Depuis le 10 oct.', '15,99 €']);
      // One that never changed has nothing to say.
      await tapAndSettle(tester, find.byType(BackButton));
      await tapAndSettle(tester, series('Loyer'));
      expect(find.text('Prix payés'), findsNothing);
    });

    testWidgets('that was written down late says that the days ahead may look '
        'tight', (tester) async {
      const told = 'Des paiements à Volta sont déjà dans vos dépenses';
      final store = await open(tester, ledger: fillLateBill);
      await tapAndSettle(tester, series('Volta'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(says(told), findsOneWidget);
      await tester.runAsync(() async {
        final paid = await store.entries.watchLatest(limit: 99).first;
        await store.entries.deleteAll([
          for (final one in paid)
            if (one is Payment && one.payee == 'Volta') one.id!,
        ], testChange());
      });
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(says(told), findsNothing);
    });

    testWidgets('says the last day to cancel, and keeps the link of the user', (
      tester,
    ) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      await open(tester);
      await tapAndSettle(tester, series('Ciné+'));
      expect(says('Dernier jour pour résilier : 31 déc.'), findsOneWidget);
      expect(find.text('Copier le lien'), findsNothing);
      await tapAndSettle(tester, find.text('Lien et notes'));
      await tester.enterText(
        find.byType(TextField).first,
        'https://example.org/adieu',
      );
      await tester.enterText(find.byType(TextField).last, 'Client 4012');
      await tester.pump();
      await save(tester);
      expect(find.text('Client 4012'), findsOneWidget);
      await tapAndSettle(tester, find.text('Copier le lien'));
      expect(copied, ['https://example.org/adieu']);
    });

    testWidgets('ends, begins again, and goes', (tester) async {
      final store = await open(tester);
      await tapAndSettle(tester, series('Loyer'));
      await tapAndSettle(tester, find.text('C’est terminé'));
      await tapAndSettle(tester, find.text('Aujourd’hui').last);
      expect((await one(tester, store, 'Loyer')).endedOn, testDay);
      expect(says('Terminé le 22 déc.'), findsOneWidget);
      await tapAndSettle(tester, find.text('Reprendre'));
      await tapAndSettle(tester, find.text('Prochaine échéance'));
      await tapAndSettle(tester, find.text('OK'));
      await save(tester);
      final of = await one(tester, store, 'Loyer');
      expect(of.endedOn, isNull);
      expect(of.next, isNotNull);
      await tapAndSettle(tester, find.text('Supprimer cette échéance'));
      expect(find.byType(SeriesScreen), findsNothing);
      expect(series('Loyer'), findsNothing);
      await undo(tester);
      expect(series('Loyer'), findsOneWidget);
    });

    testWidgets('ends later: it goes on until then, and the end can go', (
      tester,
    ) async {
      final store = await open(tester);
      final id = (await one(tester, store, 'Loyer')).id;
      await readLedger(
        tester,
        store.series.end(id, Day(2027, 2, 3), testChange()),
      );
      await tester.pumpAndSettle();
      await tapAndSettle(tester, series('Loyer'));
      expect(says('Se termine le 3 févr. 2027'), findsOneWidget);
      expect(find.text('Reprendre'), findsNothing);
      await tapAndSettle(tester, find.byTooltip('Modifier'));
      await save(tester);
      expect(
        (await one(tester, store, 'Loyer')).endedOn,
        Day(2027, 2, 3),
        reason: 'the form leaves the end',
      );
      await tapAndSettle(tester, find.text('Continuer après cette date'));
      expect((await one(tester, store, 'Loyer')).endedOn, isNull);
      await undo(tester);
      expect((await one(tester, store, 'Loyer')).endedOn, Day(2027, 2, 3));
    });

    testWidgets('that the user means to cancel says when', (tester) async {
      final store = await open(tester);
      await tapAndSettle(tester, series('Nuage'));
      await tapAndSettle(tester, find.text('Je compte résilier'));
      await tapAndSettle(tester, find.text('30'));
      await tapAndSettle(tester, find.text('OK'));
      expect(says('Résiliation prévue : 30 déc.'), findsOneWidget);
      expect(
        (await one(tester, store, 'Nuage')).facts.plannedEndOn,
        Day(2026, 12, 30),
      );
      await tapAndSettle(tester, find.text('Je ne compte plus résilier'));
      expect((await one(tester, store, 'Nuage')).facts.plannedEndOn, isNull);
    });
  });
}
