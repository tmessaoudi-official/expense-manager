import 'package:engines/engines.dart';
import 'package:expense_manager/platform/network.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import '../rates/network.dart';
import 'screens.dart';
import 'steps.dart';

final Currency eur = Currency.of('EUR');
final Currency tnd = Currency.of('TND');
final Currency usd = Currency.of('USD');

void main() {
  testWidgets('dinars that arrive are typed, and the cost is told', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillTravels);
    await add(tester);
    await type(tester, '100');
    await tapAndSettle(tester, find.text('Virement'));
    await tapAndSettle(tester, find.textContaining('Vers quel compte'));
    await tapAndSettle(tester, find.text('Compte à Tunis').last);
    expect(find.text('Entrez le montant arrivé'), findsOneWidget);
    await tapAndSettle(tester, find.text('À compléter'));
    await answer(tester, '330');
    expect(says('Taux obtenu : 1 € = 3,3000 TND'), findsOneWidget);
    // 333,530 at the reference rate.
    expect(says('Coût : 3,530 TND (1,06'), findsOneWidget);
    expect(
      says('1 € = 3,3353 TND, Banque centrale de Tunisie, 18'),
      findsOneWidget,
    );
    await save(tester);
    final moved = await newest<Transfer>(tester, store);
    expect(
      (moved.sent, moved.received),
      (Money(10000, eur), Money(330000, tnd)),
    );
    expect(moved.reference, isNotNull);
  });

  testWidgets('a rate only fills the amount that arrives', (tester) async {
    final store = await showApp(tester, ledger: fillTravels);
    await add(tester);
    await type(tester, '100');
    await tapAndSettle(tester, find.text('Virement'));
    await tapAndSettle(tester, find.textContaining('Vers quel compte'));
    await tapAndSettle(tester, find.text('Compte à Tunis').last);
    await tapAndSettle(tester, find.text('Calculer avec un taux'));
    expect(find.text('Pour 1 EUR, en TND'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'abc');
    await tester.pump();
    expect(find.text('Un nombre, avec ou sans virgule'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '3,31');
    await tester.pump();
    await tapAndSettle(tester, find.text('OK'));
    await save(tester);
    expect(
      (await newest<Transfer>(tester, store)).received,
      Money(331000, tnd),
    );
    // The other way round.
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.swap_horiz).first);
    await tapAndSettle(tester, find.text('Calculer avec un taux'));
    await tapAndSettle(tester, find.byTooltip('Inverser les devises'));
    await tester.enterText(find.byType(TextField).last, '0,25');
    await tester.pump();
    await tapAndSettle(tester, find.text('OK'));
    await save(tester);
    expect(
      (await newest<Transfer>(tester, store)).received,
      Money(400000, tnd),
    );
  });

  testWidgets('a purchase says in which country it was made', (tester) async {
    final store = await showApp(tester, ledger: fillTravels);
    await add(tester);
    await type(tester, '12');
    await tapAndSettle(tester, find.text('Plus'));
    // The one of the account until the user says otherwise.
    await tapAndSettle(tester, chip('Pays\u00a0: France'));
    await tapAndSettle(tester, find.text('Tunisie'));
    expect(chip('Pays\u00a0: Tunisie'), findsOneWidget);
    await save(tester);
    expect((await newest<Payment>(tester, store)).country, 'TN');
  });

  testWidgets('without a rate the cost is unknown, never zero', (tester) async {
    await showApp(tester, ledger: fillLedger);
    await add(tester);
    await type(tester, '100');
    await tapAndSettle(tester, find.text('Virement'));
    await tapAndSettle(tester, find.textContaining('Vers quel compte'));
    await tapAndSettle(tester, find.text('Compte à Tunis').last);
    await tapAndSettle(tester, find.text('À compléter'));
    await answer(tester, '330');
    expect(says('Coût inconnu'), findsOneWidget);
    expect(says('aucun coût'), findsNothing);
  });

  testWidgets('a purchase abroad is estimated until the statement is typed', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillTravels);
    await add(tester);
    await pick(tester, 'Dollar des États-Unis');
    await type(tester, '11');
    expect(find.text('Débité de Compte courant'), findsOneWidget);
    expect(amount('10,00 €'), findsOneWidget);
    expect(says('Estimé à 1 € = 1,1000 '), findsOneWidget);
    await save(tester);
    var paid = await newest<Payment>(tester, store);
    expect(paid.amount, Money(-1000, eur));
    expect(paid.foreign!.original, Money(-1100, usd));
    expect(paid.foreign!.status, FxStatus.estimated);

    // The mark is where the amount is.
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    expect(says('estimé'), findsWidgets);

    // The next one starts in the same currency (CAP-001).
    await add(tester);
    expect(find.text('USD'), findsOneWidget);
    await tapAndSettle(tester, find.byType(CloseButton));

    await tapAndSettle(tester, find.text('Sans catégorie').first);
    await tapAndSettle(tester, find.text('Débité de Compte courant'));
    await answer(tester, '10,37');
    await save(tester);
    paid = await newest<Payment>(tester, store);
    expect(paid.amount, Money(-1037, eur));
    expect(paid.foreign!.status, FxStatus.realised);
  });

  testWidgets('without a connection it waits, then is settled', (tester) async {
    final network = RecordingNetwork();
    final store = await showApp(tester, ledger: fillLedger, network: network);
    await add(tester);
    await pick(tester, 'Dollar des États-Unis');
    await type(tester, '11');
    expect(says('Aucun taux connu'), findsOneWidget);
    await save(tester);
    expect(
      (await newest<Payment>(tester, store)).foreign!.status,
      FxStatus.unconverted,
    );
    // The account does not hide what it does not count.
    expect(
      find.text('Une opération sans taux n’est pas comptée'),
      findsWidgets,
    );
    network.answer = ratesOf(
      {'EURUSD': '1.1', 'USDTND': '3', 'EURTND': '3.3'},
      ['2026-12-18'],
    );
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await letLedgerWork(tester);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect((await newest<Payment>(tester, store)).amount, Money(-1000, eur));
    expect(find.text('Contient un montant estimé'), findsWidgets);
    expect(
      {for (final asked in network.asked) asked.host},
      {AppHost.rates.address},
    );
  });

  testWidgets('accounts are put together only when asked, with the rate', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillTravels);
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.account_balance_outlined));
    expect(says('Ensemble'), findsNothing);
    await tapAndSettle(tester, find.byType(SwitchListTile));
    expect(
      says('Ensemble, à 1 € = 3,3353 TND (Banque centrale de Tunisie, 18'),
      findsOneWidget,
    );
    expect(says('4 jours avant'), findsOneWidget);
    expect(says('soit '), findsOneWidget);
    // It stays on.
    await tester.pumpWidget(const SizedBox.shrink());
    await showApp(tester, store: store);
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.account_balance_outlined));
    expect(says('Ensemble'), findsOneWidget);
  });

  testWidgets('money of one place is told beside what is put together', (
    tester,
  ) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillTravels(store);
        final tnd = Currency.of('TND');
        await store.accounts.save(
          Account(
            name: 'Bons',
            type: AccountType.wallet,
            country: 'TN',
            opening: Money(33353, tnd),
            openingDay: Day(2026, 12, 1),
            isOnBudget: false,
            limits: const AccountLimits(
              beyond: BeyondLimit.stop,
              onlyAt: 'Boutique',
            ),
          ),
          testChange(),
        );
      },
    );
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.account_balance_outlined));
    await tapAndSettle(tester, find.byType(SwitchListTile));
    expect(
      says('À part : 10,00 € utilisables à certains endroits'),
      findsOneWidget,
    );
    expect(says('À part : 33,353 TND utilisables'), findsOneWidget);
  });

  testWidgets('a balance without a rate is left out, and it says so', (
    tester,
  ) async {
    await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.account_balance_outlined));
    await tapAndSettle(tester, find.byType(SwitchListTile));
    expect(says('Un solde n’est pas compté'), findsOneWidget);
    expect(says('non converti'), findsOneWidget);
    expect(says('Ensemble'), findsNothing);
  });

  testWidgets('a typed rate fills a gap, from the day of the oldest that '
      'waits', (tester) async {
    final store = await showApp(tester, ledger: fillTravels);
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.currency_exchange));
    expect(says('Votre banque en applique un autre'), findsOneWidget);
    for (final source in [
      'Banque centrale de Tunisie',
      'Banque centrale européenne',
    ]) {
      expect(find.text(source), findsOneWidget);
    }
    await tapAndSettle(tester, find.text('Aucun taux connu'));
    // The ride was yesterday.
    expect(
      says('Hier\nCelui de la plus ancienne opération qui attend ce taux'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), '655,957');
    await tester.pump();
    await save(tester);
    expect(says('Saisi par vous'), findsOneWidget);
    final taxi = (await entries(
      tester,
      store,
    )).whereType<Payment>().firstWhere((entry) => entry.payee == 'Taxi Yoff');
    expect(taxi.foreign!.status, FxStatus.estimated);
  });

  testWidgets('the common currency can change, and no amount does', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillTravels);
    final before = [
      for (final entry in await entries(tester, store))
        if (entry is Payment) entry.amount,
    ];
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.currency_exchange));
    await tapAndSettle(tester, find.text('Devise commune'));
    await tapAndSettle(tester, find.text('Dinar tunisien'));
    expect(
      (await readLedger(
        tester,
        store.identity.watchOwner().first,
      ))!.reportingCurrency,
      tnd,
    );
    expect([
      for (final entry in await entries(tester, store))
        if (entry is Payment) entry.amount,
    ], before);
  });

  testWidgets('each conversion has its cost, and none is ranked', (
    tester,
  ) async {
    await showApp(tester, ledger: fillTravels);
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.sync_alt));
    expect(says('200,00 € contre 655,000 TND'), findsOneWidget);
    // 667,060 at the reference rate, and the fee is in another currency.
    expect(says('Coût : 12,060 TND (1,81'), findsOneWidget);
    expect(says('Frais : 3,00 €'), findsOneWidget);
    expect(says('Au guichet'), findsOneWidget);
    // An estimate has no cost, and what has no rate is not free.
    expect(says('aucun coût'), findsNothing);
    await tapAndSettle(tester, find.text('Dar Zarrouk'));
    expect(find.byType(EntryScreen), findsOneWidget);
  });

  testWidgets('every address the app contacts is on its screen', (
    tester,
  ) async {
    await showApp(tester);
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.public));
    for (final host in AppHost.values) {
      expect(find.text(host.address), findsOneWidget);
    }
  });

  group('someone who counts in dinars', () {
    testWidgets('is asked for a rate the way it is said', (tester) async {
      final store = await showApp(tester, ledger: fillTunis);
      await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
      await tapAndSettle(tester, find.byIcon(Icons.currency_exchange));
      await tapAndSettle(tester, find.text('Aucun taux connu'));
      expect(find.text('Pour 1 EUR, en TND'), findsOneWidget);
      expect(find.text('Aujourd’hui'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '3,35');
      await tester.pumpAndSettle();
      expect(says('soit 1 TND = 0,2985 €'), findsOneWidget);
      await save(tester);
      expect(says('1 € = 3,3500 TND'), findsOneWidget);
      final held = await readLedger(tester, store.rates.on(testDay));
      expect(
        convert(Money(100000, tnd), eur, rates: held, day: testDay),
        isA<Converted>().having((it) => it.money, 'money', Money(2985, eur)),
      );
    });

    testWidgets('never gets a rate of a currency in itself', (tester) async {
      await showApp(tester, ledger: fillTunis);
      await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
      await tapAndSettle(tester, find.byIcon(Icons.currency_exchange));
      await tapAndSettle(tester, find.text('Saisir un taux'));
      await tapAndSettle(tester, find.text('En'));
      await tapAndSettle(tester, find.text('Euro').last);
      expect(find.text('Pour 1 TND, en EUR'), findsOneWidget);
      await tapAndSettle(tester, find.text('Pour une unité de'));
      await tapAndSettle(tester, find.text('Euro').last);
      expect(find.text('Pour 1 EUR, en TND'), findsOneWidget);
    });

    testWidgets('sends dinars at the rate of the euro', (tester) async {
      final store = await showApp(tester, ledger: fillTunis);
      await add(tester);
      await type(tester, '335');
      await tapAndSettle(tester, find.text('Virement'));
      await tapAndSettle(tester, find.textContaining('Vers quel compte'));
      await tapAndSettle(tester, find.text('Euros').last);
      await tapAndSettle(tester, find.text('Calculer avec un taux'));
      expect(find.text('Pour 1 EUR, en TND'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '3,35');
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('OK'));
      await save(tester);
      expect(
        (await newest<Transfer>(tester, store)).received,
        Money(10000, eur),
      );
    });

    testWidgets('reads where the money is', (tester) async {
      await showApp(tester, ledger: fillTunis);
      expect(find.text('Tout reste en Tunisie'), findsOneWidget);
      expect(
        says('1 500,000 TND en tout, épargne et dettes comprises'),
        findsOneWidget,
      );
    });

    testWidgets('is told when some of it is blocked', (tester) async {
      await showApp(
        tester,
        ledger: (store) async {
          await fillTunis(store);
          await store.accounts.save(
            Account(
              name: 'Compte bloqué',
              type: AccountType.current,
              country: 'TN',
              opening: Money(200000, tnd),
              openingDay: Day(2026, 12, 1),
              convertibility: Convertibility.blocked,
            ),
            testChange(),
          );
        },
      );
      expect(
        says('1 700,000 TND en tout, épargne, dettes et argent bloqué compris'),
        findsOneWidget,
      );
      expect(says('épargne et dettes comprises'), findsNothing);
    });
  });

  testWidgets('an income abroad is paid in, not taken', (tester) async {
    await showApp(tester, ledger: fillTravels);
    await add(tester);
    await tapAndSettle(tester, find.text('Revenu'));
    await pick(tester, 'Dinar tunisien');
    // Less than a cent: only the bank can say what it made of it.
    await type(tester, '0,001');
    expect(find.text('Entrez le montant versé'), findsOneWidget);
    await tapAndSettle(tester, find.text('Dépense'));
    expect(find.text('Entrez le montant débité'), findsOneWidget);
  });
}
