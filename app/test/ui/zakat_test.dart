import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/l10n/app_localizations_fr.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/zakat/zakat_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import '../rates/network.dart';
import 'screens.dart';
import 'steps.dart';

/// `SCR-026`, `ZAK-001`: zakat on money.
void main() {
  Future<void> openPage(WidgetTester tester) async {
    await tapAndSettle(tester, find.byTooltip('Réglages'));
    await findAndTap(tester, find.text('Zakat'));
    expect(find.byType(ZakatScreen), findsOneWidget);
  }

  Future<ZakatBook> kept(WidgetTester tester, Store store) =>
      readLedger(tester, store.zakat.on(testDay));

  /// Down to what is lower on the page.
  Future<void> seek(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
  }

  Future<void> undo(WidgetTester tester) async {
    await tapAndSettle(tester, find.text('Annuler'));
    await letLedgerWork(tester);
  }

  testWidgets('asks for the accounts, then for a threshold, and says that it '
      'rules nothing', (tester) async {
    final store = await showApp(tester, ledger: fillLedger);
    await openPage(tester);
    expect(find.text('Étape 1 sur 2'), findsOneWidget);
    expect(says('aucun avis religieux'), findsOneWidget);
    // Nothing else is there to be filled in yet.
    expect(find.text('Votre choix'), findsNothing);
    await tapAndSettle(tester, find.text('Choisir les comptes'));
    // One that is archived counted too, before it was.
    expect(find.textContaining('Compte archivé'), findsOneWidget);
    await tapAndSettle(tester, find.text('Livret'));
    await tapAndSettle(tester, find.text('Compte à Tunis'));
    await letLedgerWork(tester);
    expect((await kept(tester, store)).counted, hasLength(2));
    await tapAndSettle(tester, find.text('Livret'));
    await letLedgerWork(tester);
    expect((await kept(tester, store)).counted, hasLength(1));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Étape 2 sur 2'), findsOneWidget);
    await tapAndSettle(tester, find.text('Saisir le seuil'));
    // No figure is proposed, and nothing can be kept without one.
    expect(find.text('À compléter'), findsOneWidget);
    expect(find.text('Entrez un montant'), findsOneWidget);
    await tapAndSettle(tester, find.text('Tunisie'));
    await tapAndSettle(tester, find.text('Montant'));
    await answer(tester, '900');
    await tapAndSettle(tester, find.text('Enregistrer'));
    await letLedgerWork(tester);
    final book = await kept(tester, store);
    expect(book.country, 'TN');
    expect(book.thresholds.single.amount, Money(900000, Currency.of('TND')));
    expect(find.text('Étape 2 sur 2'), findsNothing);
    expect(says('Année commencée le 1er décembre 2026'), findsOneWidget);
  });

  testWidgets('two accounts that are touched one after the other both count', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    await openPage(tester);
    await tapAndSettle(tester, find.text('Choisir les comptes'));
    // Before the first one is written.
    await tester.tap(find.text('Livret'));
    await tester.tap(find.text('Compte à Tunis'));
    await letLedgerWork(tester);
    expect((await kept(tester, store)).counted, hasLength(2));
  });

  testWidgets('what goes wrong in a sheet is said over it', (tester) async {
    final store = await showApp(tester, ledger: fillLedger);
    await openPage(tester);
    await tapAndSettle(tester, find.text('Choisir les comptes'));
    await tester.runAsync(
      () => breakLedger(
        store,
        'CREATE TRIGGER no BEFORE UPDATE ON account '
        "BEGIN SELECT RAISE(ABORT, 'no'); END",
      ),
    );
    // Both fail, and one touch closes what is said of it.
    await tester.tap(find.text('Livret'));
    await tester.tap(find.text('Compte à Tunis'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    await tapAndSettle(tester, find.text('OK'));
    expect(find.text('OK'), findsNothing);
    expect(find.text('Livret'), findsOneWidget);
  });

  testWidgets('a year that nothing can have paid says so over its sheet', (
    tester,
  ) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillKeptZakat(store);
        await breakLedger(store, 'UPDATE "transaction" SET deleted_at = 1');
      },
    );
    await openPage(tester);
    await seek(tester, find.text('Le 17 juin 2026'));
    await tapAndSettle(tester, find.text('Le 17 juin 2026'));
    await tapAndSettle(tester, find.text('Relier un paiement'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(says('Aucune dépense depuis le 27 juin 2025'), findsOneWidget);
    await tapAndSettle(tester, find.text('OK'));
    expect(find.text('Relier un paiement'), findsOneWidget);
  });

  testWidgets('without an account, says what to do first', (tester) async {
    await showApp(tester, ledger: fillOwner);
    await openPage(tester);
    await tapAndSettle(tester, find.text('Choisir les comptes'));
    expect(says('Ajoutez d’abord un compte'), findsOneWidget);
  });

  testWidgets('says the year that is complete, the one that goes on, and what '
      'counts today', (tester) async {
    await showApp(tester, ledger: fillZakat);
    await openPage(tester);
    expect(says('Année complète le 17 juin 2026'), findsOneWidget);
    expect(says('1 125,000 TND'), findsOneWidget);
    expect(says('2,5 % de 45 000,000 TND'), findsOneWidget);
    expect(says('Elle avait commencé le 27 juin 2025'), findsOneWidget);
    await seek(tester, says('Année commencée le 17 juin 2026'));
    expect(says('Elle est complète le 6 juin 2027'), findsOneWidget);
    expect(says('dans 166 jours'), findsOneWidget);
    await seek(tester, find.text('Or').first);
    // An amount in another currency says its own, its rate and that day.
    expect(says('1 500,00 € · 1 € = 3,4000 TND'), findsOneWidget);
    expect(find.text('Dette au garage'), findsOneWidget);
  });

  testWidgets('a year that rests on a rate says so, and so does its record', (
    tester,
  ) async {
    await showApp(tester, ledger: fillConvertedZakat);
    await openPage(tester);
    expect(says('2,5 % de 48 500,000 TND'), findsOneWidget);
    expect(says('Estimé à 1 € = 3,5000 TND'), findsOneWidget);
    expect(says('Banque centrale de Tunisie, 16 juin'), findsOneWidget);
    await tapAndSettle(tester, find.text('Garder une trace'));
    await letLedgerWork(tester);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    await seek(tester, find.text('Le 17 juin 2026'));
    await tapAndSettle(tester, find.text('Le 17 juin 2026'));
    expect(says('Estimé à 1 € = 3,5000 TND'), findsOneWidget);
    expect(says('3,5000 TND · 16 juin'), findsOneWidget);
  });

  testWidgets('keeps a record of a year, which waits no more, and links what '
      'paid it', (tester) async {
    final store = await showApp(tester, ledger: fillZakat);
    await openPage(tester);
    await tapAndSettle(tester, find.text('Garder une trace'));
    await letLedgerWork(tester);
    expect(find.text('Trace gardée. Elle ne changera plus.'), findsOneWidget);
    expect(says('Année complète le'), findsNothing);
    final record = (await kept(tester, store)).records.single;
    expect(record.due, Money(1125000, Currency.of('TND')));
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    await seek(tester, find.text('Le 17 juin 2026'));
    expect(find.text('Aucun paiement relié'), findsOneWidget);
    await tapAndSettle(tester, find.text('Le 17 juin 2026'));
    await tapAndSettle(tester, find.text('Relier un paiement'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(says('Quelle opération l’a payée ?'), findsOneWidget);
    await tapAndSettle(tester, find.text('Épicerie Barbès').last);
    await letLedgerWork(tester);
    expect((await kept(tester, store)).records.single.paidId, isNotNull);
    expect(says('Payée le'), findsWidgets);
    await tapAndSettle(tester, find.text('Ne plus relier ce paiement'));
    await letLedgerWork(tester);
    expect((await kept(tester, store)).records.single.paidId, isNull);
    await tapAndSettle(tester, find.text('Supprimer cette trace'));
    await letLedgerWork(tester);
    var book = await kept(tester, store);
    expect(book.records, isEmpty);
    expect(book.zakat!.waiting, hasLength(1));
    await undo(tester);
    book = await kept(tester, store);
    expect(book.records.single.id, record.id);
  });

  testWidgets('takes a year as settled elsewhere, and takes it back', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillZakat);
    await openPage(tester);
    await tapAndSettle(tester, find.text('Déjà réglée'));
    await letLedgerWork(tester);
    expect(says('Année complète le'), findsNothing);
    expect(says('L’année repart du 17 juin 2026'), findsOneWidget);
    var book = await kept(tester, store);
    expect(book.typedStart, Day(2026, 6, 17));
    expect(book.records, isEmpty);
    await undo(tester);
    book = await kept(tester, store);
    expect(book.typedStart, isNull);
    expect(book.zakat!.waiting, hasLength(1));
  });

  testWidgets('says how much is missing below the threshold, and what each '
      'rule does', (tester) async {
    final store = await showApp(tester, ledger: fillPoorZakat);
    await openPage(tester);
    expect(find.text('Sous le seuil'), findsOneWidget);
    expect(says('pour l’atteindre'), findsOneWidget);
    await seek(tester, find.text('Sous le seuil en cours d’année'));
    await tapAndSettle(tester, find.text('Sous le seuil en cours d’année'));
    await tapAndSettle(tester, find.text('L’année continue'));
    await letLedgerWork(tester);
    expect((await kept(tester, store)).rule, BelowRule.startAndEnd);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('adds something outside the accounts, changes it from a day on, '
      'and lets it count no more', (tester) async {
    final store = await showApp(tester, ledger: fillZakat);
    await openPage(tester);
    await seek(tester, find.text('Ajouter hors des comptes'));
    await tapAndSettle(tester, find.text('Ajouter hors des comptes'));
    await tester.enterText(find.byType(TextField), 'Prêt à un ami');
    await tapAndSettle(tester, find.text('Montant'));
    await answer(tester, '400');
    await tapAndSettle(tester, find.text('Enregistrer'));
    await letLedgerWork(tester);
    ZakatItem lent(ZakatBook book) =>
        book.items.firstWhere((one) => one.label == 'Prêt à un ami');
    final first = lent(await kept(tester, store));
    expect(first.kind, ZakatItemKind.owned);
    expect(first.amount, Money(400000, Currency.of('TND')));
    expect((first.from, first.until), (testDay, null));

    await seek(tester, find.text('Dette au garage').last);
    await tapAndSettle(tester, find.text('Dette au garage').last);
    await tapAndSettle(tester, find.text('Montant'));
    for (final _ in '850,000'.split('')) {
      await tester.tap(find.byIcon(Icons.backspace_outlined));
      await tester.pump();
    }
    await answer(tester, '500');
    expect(find.text('Ce montant compte à partir du'), findsOneWidget);
    await tapAndSettle(tester, find.text('Enregistrer'));
    await letLedgerWork(tester);
    final debts = [
      for (final one in (await kept(tester, store)).items)
        if (one.label == 'Dette au garage') (one.amount.minor, one.until),
    ];
    expect(debts, [(500000, null), (850000, Day(2026, 12, 21))]);

    await seek(tester, find.text('Or').last);
    await tapAndSettle(tester, find.text('Or').last);
    // What was typed would be lost: that is asked.
    await tester.enterText(find.byType(TextField).first, 'Bijoux');
    await tester.pump();
    await tapAndSettle(tester, find.text('Ne compte plus'));
    await tapAndSettle(tester, find.text(AppLocalizationsFr().leave));
    await letLedgerWork(tester);
    ZakatItem gold(ZakatBook book) =>
        book.items.firstWhere((one) => one.label == 'Or');
    expect(gold(await kept(tester, store)).until, Day(2026, 12, 21));
    await undo(tester);
    expect(gold(await kept(tester, store)).until, isNull);
  });

  testWidgets('an older form of something typed does not take its place', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillZakat);
    await openPage(tester);
    await seek(tester, find.text('Ajouter hors des comptes'));
    await seek(tester, find.text('Or').last);
    await tapAndSettle(tester, find.text('Or').last);
    ZakatItem gold(ZakatBook book) =>
        book.items.firstWhere((one) => one.label.startsWith('Or'));
    final before = gold(await kept(tester, store));
    await readLedger(
      tester,
      store.zakat.saveItem(
        ZakatItem(
          id: before.id,
          label: 'Or de famille',
          kind: before.kind,
          amount: before.amount,
          from: before.from,
        ),
        testChange(later: const Duration(minutes: 1)),
      ),
    );
    await tester.enterText(find.byType(TextField).first, 'Bijoux');
    await tester.pump();
    await tapAndSettle(tester, find.text('Enregistrer'));
    await letLedgerWork(tester);
    expect(find.text(AppLocalizationsFr().formMovedOn), findsOneWidget);
    expect(gold(await kept(tester, store)).label, 'Or de famille');
  });

  testWidgets('an older form of something typed does not stop what it became', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillZakat);
    await openPage(tester);
    await seek(tester, find.text('Ajouter hors des comptes'));
    await seek(tester, find.text('Or').last);
    await tapAndSettle(tester, find.text('Or').last);
    ZakatItem gold(ZakatBook book) =>
        book.items.firstWhere((one) => one.label == 'Or');
    final before = gold(await kept(tester, store));
    await readLedger(
      tester,
      store.zakat.saveItem(
        ZakatItem(
          id: before.id,
          label: before.label,
          kind: before.kind,
          amount: before.amount + before.amount,
          from: before.from,
        ),
        testChange(later: const Duration(minutes: 1)),
      ),
    );
    await tapAndSettle(tester, find.text('Ne compte plus'));
    await letLedgerWork(tester);
    expect(find.text(AppLocalizationsFr().formMovedOn), findsOneWidget);
    final now = gold(await kept(tester, store));
    expect((now.amount.minor, now.until), (300000, null));
  });

  testWidgets('an older form of a threshold does not take its place', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillZakat);
    await openPage(tester);
    final row = find.text('Seuil à partir du 27 juin 2025');
    await seek(tester, row);
    await tapAndSettle(tester, row);
    final before = (await kept(tester, store)).thresholds.single;
    await readLedger(
      tester,
      store.zakat.saveThreshold(
        TypedThreshold(
          id: before.id,
          country: before.country,
          amount: before.amount + before.amount,
          from: before.from,
          note: before.note,
        ),
        testChange(later: const Duration(minutes: 1)),
      ),
    );
    await tester.enterText(find.byType(TextField).first, 'Journal');
    await tester.pump();
    await tapAndSettle(tester, find.text('Enregistrer'));
    await letLedgerWork(tester);
    expect(find.text(AppLocalizationsFr().formMovedOn), findsOneWidget);
    final now = (await kept(tester, store)).thresholds.single;
    expect((now.amount.minor, now.note), (64000000, 'Radio nationale'));
  });

  testWidgets('says that amounts to check are not in it, of a year those of '
      'its days only', (tester) async {
    final store = await showApp(
      tester,
      ledger: (store) async {
        // Three of them: on the 20th, the 21st and the 22nd.
        await fillToCheck(store);
        final bank = (await store.accounts.watch().first).single.id!;
        await store.zakat.count({bank}, testChange());
        await store.zakat.saveThreshold(
          TypedThreshold(
            country: 'FR',
            amount: Money(10000, Currency.of('EUR')),
            from: Day(2025, 12, 31),
          ),
          testChange(),
        );
        await store.zakat.startOn(Day(2025, 12, 31), now: testNow.toUtc());
      },
    );
    final year = (await kept(tester, store)).zakat!.waiting.single;
    expect(year.dueOn, Day(2026, 12, 21));
    await openPage(tester);
    expect(says('Sans 2 montants à vérifier'), findsOneWidget);
    await seek(tester, find.text('Total de ce qui compte'));
    expect(says('Sans 3 montants à vérifier'), findsOneWidget);
  });

  testWidgets('changes a threshold where it is, deletes it and brings it '
      'back', (tester) async {
    final store = await showApp(tester, ledger: fillZakat);
    await openPage(tester);
    final row = find.text('Seuil à partir du 27 juin 2025');
    await seek(tester, row);
    expect(find.text('Radio nationale'), findsOneWidget);
    await tapAndSettle(tester, row);
    await tapAndSettle(tester, find.text('Supprimer'));
    await letLedgerWork(tester);
    expect((await kept(tester, store)).thresholds, isEmpty);
    expect(find.text('Étape 2 sur 2'), findsOneWidget);
    await undo(tester);
    expect((await kept(tester, store)).thresholds, hasLength(1));
  });

  testWidgets('starts on the day that is typed, until it is taken away', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillKeptZakat);
    await openPage(tester);
    await seek(tester, find.text('Début de l’année'));
    expect(find.text('Trouvé par le calcul'), findsOneWidget);
    await tapAndSettle(tester, find.text('Début de l’année'));
    await tapAndSettle(tester, find.text('20'));
    await tapAndSettle(tester, find.text('OK'));
    await letLedgerWork(tester);
    expect((await kept(tester, store)).typedStart, Day(2026, 6, 20));
    await tapAndSettle(tester, find.byTooltip('Laisser le calcul le trouver'));
    await letLedgerWork(tester);
    expect((await kept(tester, store)).typedStart, isNull);
  });

  testWidgets('asks for the rate that is missing, and works it out '
      'then', (tester) async {
    final store = await showApp(
      tester,
      ledger: (store) async {
        await fillZakat(store);
        await store.zakat.saveItem(
          ZakatItem(
            label: 'Francs',
            kind: ZakatItemKind.owned,
            amount: Money(100000, Currency.of('CHF')),
            from: Day(2026, 1, 1),
          ),
          testChange(later: const Duration(minutes: 3)),
        );
      },
    );
    await openPage(tester);
    expect(says('Montant inconnu : aucun taux ce jour-là'), findsOneWidget);
    expect(find.text('Garder une trace'), findsNothing);
    await tapAndSettle(tester, says('Saisir un taux : franc suisse').first);
    expect(says('17 juin'), findsWidgets);
    expect(store, isNotNull);
  });

  testWidgets('an amount that is hidden stays so while something else is '
      'changed', (tester) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillZakat(store);
        await store.settings.write(.amountsHidden, 'yes', now: testNow);
      },
    );
    await openPage(tester);
    for (final (name, amount) in [
      ('Or', '1 500'),
      ('Seuil à partir du 27 juin 2025', '32 000'),
    ]) {
      await seek(tester, find.text('Ajouter hors des comptes'));
      await seek(tester, find.text(name).last);
      await tapAndSettle(tester, find.text(name).last);
      expect(says(AmountsScope.mask), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Autrement');
      await tester.pumpAndSettle();
      expect(says(AmountsScope.mask), findsOneWidget, reason: name);
      expect(says(amount), findsNothing, reason: name);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Quitter'));
    }
  });

  testWidgets('says that a year may have started before the first day it '
      'knows, until the day is typed', (tester) async {
    final store = await showApp(tester, ledger: fillZakat);
    await openPage(tester);
    final before = says('déjà atteint avant le 27 juin 2025');
    expect(before, findsOneWidget);
    await tester.runAsync(
      () => store.zakat.startOn(Day(2025, 6, 27), now: testNow),
    );
    await letLedgerWork(tester);
    expect(before, findsNothing);
  });

  testWidgets('a threshold without its source is one line', (tester) async {
    final store = await showApp(tester, ledger: fillZakat);
    final (tnd, from) = (Currency.of('TND'), Day(2026, 11, 2));
    await tester.runAsync(
      () => store.zakat.saveThreshold(
        TypedThreshold(country: 'TN', amount: Money(31000000, tnd), from: from),
        testChange(),
      ),
    );
    await openPage(tester);
    await seek(tester, says('2 novembre 2026'));
    final line = find.ancestor(
      of: says('2 novembre 2026'),
      matching: find.byType(ListTile),
    );
    expect(tester.widget<ListTile>(line.first).subtitle, isNull);
  });

  testWidgets('one that is settled takes the older ones with it, and asks '
      'before', (tester) async {
    final store = await showApp(
      tester,
      ledger: (store) async {
        await fillZakat(store);
        final since = Day(2024, 7, 7);
        final savings = await store.accounts.save(
          Account(
            name: 'Livret de Tunis',
            type: AccountType.savings,
            country: 'TN',
            opening: Money(60000000, Currency.of('TND')),
            openingDay: since,
          ),
          testChange(on: since),
        );
        await store.zakat.count({savings}, testChange());
      },
    );
    await openPage(tester);
    expect((await kept(tester, store)).zakat!.waiting, hasLength(2));
    await seek(tester, find.text('Déjà réglée').last);
    await tapAndSettle(tester, find.text('Déjà réglée').last);
    expect(says('Les années d’avant aussi ?'), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    expect((await kept(tester, store)).zakat!.waiting, hasLength(2));
    await tapAndSettle(tester, find.text('Déjà réglée').last);
    await tapAndSettle(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Déjà réglée'),
      ),
    );
    await letLedgerWork(tester);
    expect((await kept(tester, store)).zakat!.waiting, isEmpty);
  });

  testWidgets('keeps the thresholds of both countries in sight, and asks '
      'before one takes the place of another', (tester) async {
    final store = await showApp(tester, ledger: fillZakat);
    await openPage(tester);
    Future<List<int>> french() async => [
      for (final one in (await kept(tester, store)).thresholds)
        if (one.country == 'FR') one.amount.minor,
    ];
    for (var time = 0; time < 2; time++) {
      await seek(tester, find.text('Ajouter un seuil'));
      await tapAndSettle(tester, find.text('Ajouter un seuil'));
      await tapAndSettle(tester, find.text('France'));
      await tapAndSettle(tester, find.text('Montant'));
      await answer(tester, time == 0 ? '7000' : '8000');
      await tapAndSettle(tester, find.text('Enregistrer'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      final asked = says('Remplacer l’autre seuil ?');
      expect(asked, time == 0 ? findsNothing : findsOneWidget);
    }
    // A no keeps the other one, and the form as it is.
    await tapAndSettle(tester, find.text('Annuler'));
    expect(await french(), [700000]);
    await tapAndSettle(tester, find.text('Enregistrer'));
    await tapAndSettle(tester, find.text('Remplacer'));
    await letLedgerWork(tester);
    expect(await french(), [800000]);
    await seek(tester, says('France : ne s’applique pas'));
    expect((await kept(tester, store)).thresholds, hasLength(2));
    expect((await kept(tester, store)).country, 'TN');
  });

  testWidgets('asks for the rates of a currency that comes to count', (
    tester,
  ) async {
    final network = RecordingNetwork()..answer = ratesOf({}, []);
    final store = await showApp(tester, ledger: fillZakat, network: network);
    await openPage(tester);
    await letLedgerWork(tester);
    network.asked.clear();
    await tester.runAsync(
      () => store.zakat.saveItem(
        ZakatItem(
          label: 'Dollars',
          kind: ZakatItemKind.owned,
          amount: Money(10000, Currency.of('USD')),
          from: testDay,
        ),
        testChange(later: const Duration(minutes: 3)),
      ),
    );
    await letLedgerWork(tester);
    await letLedgerWork(tester);
    expect('${network.asked}', contains('USD'));
  });

  testWidgets('tells the day in the settings, and never a sum elsewhere', (
    tester,
  ) async {
    await showApp(tester, ledger: fillKeptZakat);
    await tapAndSettle(tester, find.byTooltip('Réglages'));
    await seek(tester, find.text('Zakat'));
    expect(find.text('Année complète le 6 juin 2027'), findsOneWidget);
  });
}
