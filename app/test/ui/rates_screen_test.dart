import 'package:engines/engines.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import '../rates/network.dart';
import 'screens.dart';
import 'steps.dart';

final Currency eur = Currency.of('EUR');

/// The page of the rates, and when the phone asks for one.
void main() {
  Future<void> typeRate(WidgetTester tester, String rate) async {
    await tester.enterText(find.byType(TextField), rate);
    await tester.pumpAndSettle();
  }

  testWidgets('each rate has its day and its source, each source its use', (
    tester,
  ) async {
    await showApp(tester, ledger: fillTravels, phone: const Size(412, 2400));
    await openSetting(tester, Icons.currency_exchange);
    final tiles = find.byType(ListTile);
    expect(
      [
        for (var i = 0; i < tiles.evaluate().length; i++)
          linesOf(tester, tiles.at(i)),
      ],
      [
        [
          'Devise commune',
          'Euro',
          'Pour voir le tout ensemble. Vos montants ne changent pas.',
        ],
        [
          '1 € = 3,3353 TND',
          'Dinar tunisien',
          'Banque centrale de Tunisie, 18 déc., 4 jours avant',
        ],
        [
          r'1 € = 1,1000 $US',
          'Dollar des États-Unis',
          'Banque centrale européenne, 18 déc., 4 jours avant',
        ],
        ['Franc CFA (BCEAO)', 'Aucun taux connu'],
        ['Banque centrale de Tunisie', 'Tout ce qui touche au dinar.'],
        ['Banque centrale européenne', 'Les autres devises qu’elle publie.'],
        [
          'Moyenne indicative de plusieurs sources',
          'Les devises qu’aucune des deux ne publie.',
        ],
      ],
    );
  });

  testWidgets('a rate typed for today converts what waits for it', (
    tester,
  ) async {
    final store = await showApp(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        final held = await store.accounts.watchBalances(testDay).first;
        await store.entries.save([
          Payment(
            accountId: held.first.account.id!,
            day: testDay,
            amount: Money.zero(eur),
            splits: [Split(amount: Money.zero(eur))],
            foreign: ForeignAmount(
              original: Money(-15000, Currency.of('XOF')),
              status: FxStatus.unconverted,
            ),
          ),
        ], testChange());
      },
    );
    expect(says('Une opération sans taux n’est pas comptée'), findsWidgets);
    await openSetting(tester, Icons.currency_exchange);
    await tapAndSettle(tester, find.text('Franc CFA (BCEAO)'));
    await typeRate(tester, '655,957');
    await save(tester);
    final ride = (await entries(
      tester,
      store,
    )).whereType<Payment>().firstWhere((entry) => entry.foreign != null);
    expect(ride.amount, Money(-2287, eur));
    expect(ride.foreign!.status, FxStatus.estimated);
  });

  testWidgets('a rate far from the known one is told, and still taken', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillTravels);
    await openSetting(tester, Icons.currency_exchange);
    await tapAndSettle(tester, find.byIcon(Icons.add));
    expect(find.text('Pour 1 EUR, en TND'), findsOneWidget);
    await typeRate(tester, '150');
    expect(
      says('Loin du taux connu : 1 € = 3,3353 TND. Vérifiez-le.'),
      findsOneWidget,
    );
    await typeRate(tester, '3,4');
    expect(says('Loin du taux connu'), findsNothing);
    await typeRate(tester, '0,3');
    expect(says('Loin du taux connu'), findsOneWidget);
    await save(tester);
    final typed = (await readLedger(
      tester,
      store.rates.on(testDay),
    )).firstWhere((rate) => rate.provider == FxProvider.user);
    expect('${typed.value}', '0.3');
  });

  testWidgets('no rate can be typed for a day to come', (tester) async {
    final store = await showApp(tester, ledger: fillTravels);
    await openSetting(tester, Icons.currency_exchange);
    await tapAndSettle(tester, find.text('Aucun taux connu'));
    await typeRate(tester, '655,957');
    Future<void> pickDay(String day) async {
      await tapAndSettle(tester, find.text('Jour'));
      await tapAndSettle(tester, find.text(day));
      await tapAndSettle(tester, find.text('OK'));
    }

    // Tomorrow cannot be touched: the day proposed stays.
    await pickDay('23');
    expect(find.text('Hier'), findsOneWidget);
    await pickDay('20');
    expect(find.text('Dimanche 20 décembre'), findsOneWidget);
    await save(tester);
    final typed = (await readLedger(
      tester,
      store.rates.on(testDay),
    )).firstWhere((rate) => rate.provider == FxProvider.user);
    expect(typed.day, Day(2026, 12, 20));
  });

  group('the phone asks for rates', () {
    late RecordingNetwork network;

    /// The questions since the last call: "EUR>TND since 2026-12-12".
    Set<String> asked() {
      final questions = {
        for (final Uri(queryParameters: asked) in network.asked)
          '${asked['base']}>${asked['quotes']} since ${asked['from']}',
      };
      network.asked.clear();
      return questions;
    }

    /// Answers, but holds a rate for none of the days: each question is then
    /// asked once.
    setUp(() => network = RecordingNetwork()..answer = ratesOf({}, []));

    Future<Store> start(
      WidgetTester tester, {
      Future<void> Function(Store) ledger = fillLedger,
      Size phone = ordinaryPhone,
    }) async {
      final store = await showApp(
        tester,
        ledger: ledger,
        network: network,
        phone: phone,
      );
      expect(asked(), {'EUR>TND since 2026-12-12'});
      return store;
    }

    testWidgets('of a currency as soon as it is picked, for the day that is '
        'picked', (tester) async {
      await start(tester);
      await add(tester);
      await pick(tester, 'Dirham marocain');
      expect(asked(), {'EUR>MAD since 2026-12-12', 'MAD>TND since 2026-12-12'});
      await tapAndSettle(
        tester,
        find.ancestor(
          of: find.textContaining('Aujourd’hui'),
          matching: find.byType(RawChip),
        ),
      );
      await tapAndSettle(tester, find.text('14'));
      await tapAndSettle(tester, find.text('OK'));
      expect(asked(), {
        'EUR>TND since 2026-12-04',
        'EUR>MAD since 2026-12-04',
        'MAD>TND since 2026-12-04',
      });
    });

    testWidgets('of the day of an old repayment, once it is picked', (
      tester,
    ) async {
      // High enough for the whole list.
      final store = await start(tester, phone: const Size(360, 2400));
      final ids = {
        for (final account in await accounts(tester, store))
          account.name: account.id!,
      };
      await readLedger(
        tester,
        store.entries.save([
          for (final (payee, account, minor, code, day) in [
            ('Hôtel', 'Compte courant', -4500, 'EUR', 2),
            ('Samir', 'Compte à Tunis', 34000, 'TND', 3),
            ('Paul', 'Compte courant', 500, 'EUR', 4),
          ])
            Payment(
              accountId: ids[account]!,
              day: Day(2026, 11, day),
              amount: Money(minor, Currency.of(code)),
              splits: [Split(amount: Money(minor, Currency.of(code)))],
              payee: payee,
              isExpectedBack: minor < 0,
            ),
        ], testChange()),
      );
      await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
      await tapAndSettle(tester, find.text('Hôtel'));
      asked();
      await tapAndSettle(tester, find.text('Pas encore remboursé'));
      await tapAndSettle(tester, find.text('Paul'));
      expect(asked(), isEmpty);
      await tapAndSettle(tester, find.text('Ajouter un remboursement'));
      await tapAndSettle(tester, find.text('Samir'));
      expect(asked(), {'EUR>TND since 2026-10-24'});
    });

    testWidgets('of the common currency that is picked', (tester) async {
      await start(tester);
      await openSetting(tester, Icons.currency_exchange);
      await tapAndSettle(tester, find.text('Devise commune'));
      await pickInList(tester, 'Dollar des États-Unis');
      expect(asked(), {'EUR>USD since 2026-12-12', 'USD>TND since 2026-12-12'});
    });

    testWidgets('of a new account', (tester) async {
      await start(tester);
      await openSetting(tester, Icons.account_balance_outlined);
      await tapAndSettle(tester, find.byIcon(Icons.add));
      await tester.enterText(find.byType(TextField).first, 'New York');
      await tapAndSettle(tester, find.text('Devise'));
      await pickInList(tester, 'Dollar des États-Unis');
      await save(tester);
      expect(asked(), {'EUR>USD since 2026-12-12', 'USD>TND since 2026-12-12'});
    });
  });

  testWidgets('what is sent is said where the address is', (tester) async {
    await showApp(tester);
    await openSetting(tester, Icons.public);
    expect(
      says('Ce qui est envoyé : les codes de vos devises'),
      findsOneWidget,
    );
    // The daily task asks too, see start/daily.dart.
    expect(
      says(
        'parfois plusieurs fois par jour, même quand l’application est fermée',
      ),
      findsOneWidget,
    );
    expect(
      says('ce service voit l’adresse de votre connexion'),
      findsOneWidget,
    );
  });
}
