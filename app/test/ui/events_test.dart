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
const _trip = 'Tunis en famille';
const _proposed = 'Proposé car la date est dans l’événement';

/// Trips, parties and moves (`LED-021`, `SCR-037`), as the user meets them.
/// Today is Tuesday 22 December 2026.
void main() {
  Future<void> openEvents(WidgetTester tester) async {
    await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
    await tapAndSettle(tester, find.text('Événements'));
  }

  Future<void> openOne(WidgetTester tester, String name) async {
    await openEvents(tester);
    await findAndTap(tester, find.text(name));
  }

  /// The one of 9,00 that was typed: that of the 28th is newer.
  Future<Payment> nine(WidgetTester tester, Store store) async =>
      (await entries(tester, store)).whereType<Payment>().singleWhere(
        (one) => one.amount.minor.abs() == 900,
      );

  Future<List<Event>> events(WidgetTester tester, Store store) =>
      readLedger(tester, store.events.watch().first);

  Future<void> writeSeries(Store store, String payee) async {
    await fillEvents(store);
    final account = (await store.accounts.watch().first).singleWhere(
      (one) => one.name == 'Compte courant',
    );
    await comesBack(
      store,
      accountId: account.id!,
      price: Money(4200, account.currency),
      first: Day(2026, 12, 23),
      kind: .bill,
      payee: payee,
    );
  }

  testWidgets('one is written, and its dates are asked for', (tester) async {
    final store = await showApp(tester, ledger: fillLedger, phone: _tall);
    await openEvents(tester);
    expect(find.text('Aucun événement'), findsOneWidget);
    await tapAndSettle(tester, find.text('Nouvel événement').last);
    expect(find.text('Donnez un nom à l’événement'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Djerba');
    await tester.pumpAndSettle();
    expect(find.text('Choisissez le premier jour'), findsOneWidget);
    await tapAndSettle(tester, find.text('Premier jour'));
    await tapAndSettle(tester, find.text('20'));
    await tapAndSettle(tester, find.text('OK'));
    expect(find.text('Choisissez le dernier jour'), findsOneWidget);
    await tapAndSettle(tester, find.text('Dernier jour'));
    await tapAndSettle(tester, find.text('30'));
    await tapAndSettle(tester, find.text('OK'));
    // What is planned is told for what it is.
    expect(says('Il n’est pas mis de côté'), findsOneWidget);
    await tapAndSettle(tester, find.text('Montant prévu'));
    await answer(tester, '900');
    await tapAndSettle(tester, chip('Fête'));
    await save(tester);
    final event = (await events(tester, store)).single;
    expect(
      (
        event.facts.name,
        event.facts.kind,
        event.facts.first,
        event.facts.last,
        event.facts.planned!.minor,
      ),
      ('Djerba', EventKind.party, Day(2026, 12, 20), Day(2026, 12, 30), 90000),
    );
    // Its page is next: what was paid already is added from there.
    expect(says('Jour 3 sur 11'), findsOneWidget);
    expect(
      says('dépenses de ces dates ne sont dans aucun événement'),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.text('Annuler'));
    expect(await events(tester, store), isEmpty);
    expect(find.text('Cet événement n’est plus là'), findsOneWidget);
  });

  testWidgets('a new expense of its dates is proposed for it', (tester) async {
    final store = await showApp(tester, ledger: fillEvents);
    await add(tester);
    await type(tester, '9');
    expect(chip(_trip), findsOneWidget);
    expect(says(_proposed), findsOneWidget);
    // With large text the event is out of sight when this is touched.
    final button = find.ancestor(
      of: find.text('Enregistrer'),
      matching: find.byType(FilledButton),
    );
    expect(linesOf(tester, button), contains('dans « $_trip »'));
    await save(tester);
    expect((await nine(tester, store)).event?.name, _trip);
  });

  testWidgets('the proposal follows the day, and a no is kept', (tester) async {
    final store = await showApp(tester, ledger: fillEvents, phone: _tall);
    await add(tester);
    await type(tester, '9');
    await tapAndSettle(tester, find.byIcon(Icons.event_outlined));
    await tapAndSettle(tester, find.text('10'));
    await tapAndSettle(tester, find.text('OK'));
    expect(chip(_trip), findsNothing);
    await tapAndSettle(tester, find.byIcon(Icons.event_outlined));
    await tapAndSettle(tester, find.text('20'));
    await tapAndSettle(tester, find.text('OK'));
    expect(chip(_trip), findsOneWidget);
    await tapAndSettle(tester, find.byTooltip('Retirer $_trip'));
    expect(chip(_trip), findsNothing);
    expect(says('dans « $_trip »'), findsNothing);
    // It is not proposed again, and can be put back by hand.
    await tapAndSettle(tester, find.text('Plus'));
    await tapAndSettle(tester, chip('Événement'));
    await tapAndSettle(tester, find.text('Déménagement').last);
    expect(chip('Déménagement'), findsOneWidget);
    expect(says(_proposed), findsNothing);
    await save(tester);
    expect((await nine(tester, store)).event?.name, 'Déménagement');
  });

  testWidgets('a draft keeps that it was removed', (tester) async {
    final store = await showApp(tester, ledger: fillEvents);
    await add(tester);
    await type(tester, '9');
    await tapAndSettle(tester, find.byTooltip('Retirer $_trip'));
    await tapAndSettle(tester, find.byType(CloseButton));
    await add(tester);
    expect(chip(_trip), findsNothing);
    await save(tester);
    expect((await nine(tester, store)).event, isNull);
  });

  testWidgets('an income is in none', (tester) async {
    final store = await showApp(tester, ledger: fillEvents);
    await add(tester);
    await type(tester, '9');
    await tapAndSettle(tester, find.text('Revenu'));
    expect(chip(_trip), findsNothing);
    await save(tester);
    expect((await nine(tester, store)).event, isNull);
  });

  testWidgets('what may pay a bill is proposed for none', (tester) async {
    await showApp(
      tester,
      ledger: (store) => writeSeries(store, 'Volta'),
      phone: _tall,
    );
    await add(tester);
    await type(tester, '42');
    expect(chip(_trip), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Volta');
    await tester.pumpAndSettle();
    expect(chip(_trip), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'Volt');
    await tester.pumpAndSettle();
    expect(chip(_trip), findsOneWidget);
  });

  testWidgets('one that is there takes another event, and nothing else', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillEvents, phone: _tall);
    await tapAndSettle(tester, find.text('Opérations'));
    // The list says what each is of.
    expect(find.textContaining(_trip), findsWidgets);
    await tapAndSettle(tester, find.text('Hôtel Carthage'));
    expect(chip(_trip), findsOneWidget);
    expect(says(_proposed), findsNothing);
    await tapAndSettle(tester, chip(_trip));
    await tapAndSettle(tester, find.text('Mariage de Leïla'));
    await save(tester);
    Future<Payment> hotel() async => (await entries(
      tester,
      store,
    )).whereType<Payment>().singleWhere((one) => one.payee == 'Hôtel Carthage');
    expect((await hotel()).event?.name, 'Mariage de Leïla');
    await tapAndSettle(tester, find.text('Hôtel Carthage'));
    await tapAndSettle(tester, find.byTooltip('Retirer Mariage de Leïla'));
    await save(tester);
    expect((await hotel()).event, isNull);
  });

  testWidgets('its page says what it cost', (tester) async {
    final store = await showApp(tester, ledger: fillEvents, phone: _tall);
    await openOne(tester, _trip);
    final cost = (await readLedger(
      tester,
      store.events.watchSpent(testDay).first,
    )).singleWhere((one) => one.event.facts.name == _trip).cost;
    // 212,00, and 335,500 DT at 3,3353.
    expect((cost.spent.minor, cost.coming.minor), (31260, 1169));
    expect(says('Jour 4 sur 16'), findsOneWidget);
    expect(find.text('Dépensé, environ'), findsOneWidget);
    expect(amount('312,60 €'), findsOneWidget);
    expect(says('sur 900,00 € prévus'), findsOneWidget);
    // Today is one of the days that are left.
    expect(
      says('Reste 575,71 €, soit 44,28 € par jour pendant 13 jours'),
      findsOneWidget,
    );
    expect(says('À venir : 11,69 €'), findsOneWidget);
    expect(says('à 1 € = 3,3353 TND'), findsOneWidget);
    expect(find.text('Où c’est parti'), findsOneWidget);
    expect(find.text('4 opérations'), findsOneWidget);
  });

  testWidgets('one above its plan says by how much', (tester) async {
    await showApp(tester, ledger: fillEvents, phone: _tall);
    await openOne(tester, 'Déménagement');
    expect(says('54,00 € de plus que prévu'), findsOneWidget);
    expect(says('Reste'), findsNothing);
  });

  testWidgets('the expenses of its dates are added, and taken back', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillEvents, phone: _tall);
    await openOne(tester, _trip);
    await tapAndSettle(
      tester,
      says('4 dépenses de ces dates ne sont dans aucun événement'),
    );
    // It has some: none is ticked.
    expect(find.text('Cochez au moins une dépense'), findsOneWidget);
    await tapAndSettle(tester, find.text('Tout cocher'));
    await tapAndSettle(tester, find.text('Dar El Marsa'));
    await tapAndSettle(tester, find.text('Ajouter 3 dépenses'));
    expect(find.text('7 opérations'), findsOneWidget);
    expect(says('1 dépense de ces dates'), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    expect(find.text('4 opérations'), findsOneWidget);
    expect(
      (await entries(
        tester,
        store,
      )).whereType<Payment>().where((one) => one.event?.name == _trip).length,
      4,
    );
  });

  testWidgets('one is left out of what is usual, or not', (tester) async {
    final store = await showApp(tester, ledger: fillEvents, phone: _tall);
    await openOne(tester, _trip);
    await tapAndSettle(
      tester,
      find.text('Laisser hors des dépenses habituelles'),
    );
    expect(
      (await events(
        tester,
        store,
      )).singleWhere((one) => one.facts.name == _trip).facts.isOutOfUsual,
      isFalse,
    );
  });

  testWidgets('the undo of a change leaves what was turned since', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillEvents, phone: _tall);
    await openOne(tester, _trip);
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    await tester.enterText(find.byType(TextField), 'Sousse');
    await tester.pumpAndSettle();
    await save(tester);
    await tapAndSettle(
      tester,
      find.text('Laisser hors des dépenses habituelles'),
    );
    await tapAndSettle(tester, find.text('Annuler'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    final all = await events(tester, store);
    expect([for (final one in all) one.facts.name], isNot(contains('Sousse')));
    expect(
      all.singleWhere((one) => one.facts.name == _trip).facts.isOutOfUsual,
      isFalse,
    );
  });

  testWidgets('one is deleted without its expenses, and comes back', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillEvents, phone: _tall);
    final before = (await entries(tester, store)).length;
    await openOne(tester, _trip);
    await tapAndSettle(tester, find.byTooltip('Supprimer l’événement'));
    expect(find.text(_trip), findsNothing);
    expect(await events(tester, store), hasLength(2));
    final left = await entries(tester, store);
    expect(left.length, before);
    expect(
      left.whereType<Payment>().where((one) => one.event?.name == _trip),
      isEmpty,
    );
    await tapAndSettle(tester, find.text('Annuler'));
    expect(find.text(_trip), findsOneWidget);
    expect(
      (await entries(
        tester,
        store,
      )).whereType<Payment>().where((one) => one.event?.name == _trip).length,
      4,
    );
  });

  testWidgets('a similar one starts without dates', (tester) async {
    await showApp(tester, ledger: fillEvents, phone: _tall);
    await openOne(tester, _trip);
    await tapAndSettle(tester, find.text('Refaire un événement semblable'));
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      _trip,
    );
    expect(says('900,00 €'), findsOneWidget);
    expect(find.text('À compléter'), findsNWidgets(2));
  });

  testWidgets('the first page shows the one that goes on', (tester) async {
    await showApp(tester, ledger: fillEvents, phone: _tall);
    final tile = find.ancestor(
      of: find.text(_trip),
      matching: find.byType(LedgerTile),
    );
    expect(tile, findsOneWidget);
    final lines = linesOf(tester, tile).join(' ');
    expect(lines, contains('Jour 4 sur 16'));
    expect(lines, contains('sur 900,00 € prévus'));
    expect(says('Reste 575,71 €, soit 44,28 € par jour'), findsOneWidget);
    expect(find.text('Mariage de Leïla'), findsNothing);
    await tapAndSettle(tester, tile);
    expect(find.text('Payé en'), findsOneWidget);
  });

  testWidgets('a stay that is noticed becomes an event', (tester) async {
    final store = await showApp(tester, ledger: fillStay, phone: _tall);
    await tapAndSettle(tester, find.byIcon(Icons.lightbulb_outline));
    expect(
      says(
        'Vous payez en dinar tunisien depuis le 17 déc. : 5 dépenses. '
        'Les réunir dans un événement ?',
      ),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.text('Créer l’événement'));
    await tester.enterText(find.byType(TextField), 'Tunis');
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Dernier jour'));
    await tapAndSettle(tester, find.text('31'));
    await tapAndSettle(tester, find.text('OK'));
    await save(tester);
    final facts = (await events(tester, store)).single.facts;
    expect(
      (facts.kind, facts.first, facts.last, facts.currency.code),
      (EventKind.trip, Day(2026, 12, 17), Day(2026, 12, 31), 'EUR'),
    );
    // All of them are ticked: it has none yet.
    await tapAndSettle(tester, find.byIcon(Icons.playlist_add));
    expect(says('Ajouter '), findsWidgets);
    await tapAndSettle(tester, find.byType(CloseButton));
    await tapAndSettle(tester, find.byType(BackButton));
    expect(says('Vous payez en'), findsNothing);
  });
}
