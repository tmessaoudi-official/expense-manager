import 'package:engines/engines.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'steps.dart';

final Currency eur = Currency.of('EUR');
final Currency tnd = Currency.of('TND');
final Currency usd = Currency.of('USD');

/// One conversion a day from 14 to 20 December, each in another state. The only
/// tables are of the 15th. They are written neither by day nor by cost.
Future<void> _fillConversions(Store store) async {
  await fillLedger(store);
  final day = Day(2026, 12, 15);
  await store.rates.keep([
    for (final (quote, value, provider) in [
      (tnd, '3.3353', FxProvider.bct),
      (usd, '1.1', FxProvider.ecb),
    ])
      DatedRate(
        day: day,
        rate: FxRate(
          base: eur,
          quote: quote,
          value: Decimal.parse(value),
          day: day,
          provider: provider,
        ),
      ),
  ], testChange());
  final accounts = {
    for (final held in await store.accounts.watchBalances(testDay).first)
      held.account.name: held.account.id!,
  };
  final (paris, tunis) = (
    accounts['Compte courant']!,
    accounts['Compte à Tunis']!,
  );
  Transfer change(int day, int dinars, {required Fee fee, String? method}) =>
      Transfer(
        fromId: paris,
        toId: tunis,
        day: Day(2026, 12, day),
        sent: Money(10000, eur),
        received: Money(dinars, tnd),
        method: method,
        fees: [fee],
      );
  Payment buy(
    String payee,
    int day,
    Money amount,
    Money original, {
    FxStatus status = FxStatus.realised,
    int fee = 0,
  }) {
    final account = amount.currency.code == 'EUR' ? paris : tunis;
    return Payment(
      accountId: account,
      day: Day(2026, 12, day),
      amount: amount,
      splits: [Split(amount: amount)],
      payee: payee,
      foreign: ForeignAmount(original: original, status: status),
      fees: [
        if (fee > 0)
          Fee(accountId: account, amount: Money(fee, amount.currency)),
      ],
    );
  }

  await store.entries.save([
    buy('Hôtel', 17, Money(-3050, eur), Money(-100000, tnd), fee: 50),
    change(
      15,
      340000,
      fee: Fee(accountId: tunis, amount: Money(1000, tnd)),
    ),
    buy(
      'Taxi Yoff',
      20,
      Money.zero(eur),
      Money(-15000, Currency.of('XOF')),
      status: FxStatus.unconverted,
      fee: 20,
    ),
    buy('Librairie', 18, Money(-33000, tnd), Money(-1000, usd)),
    buy('Grand Bazar', 14, Money(-3000, eur), Money(-100000, tnd)),
    buy(
      'Musée',
      19,
      Money(-5000, eur),
      Money(-5500, usd),
      status: FxStatus.estimated,
      fee: 30,
    ),
    change(
      16,
      330000,
      fee: Fee(accountId: paris, amount: Money(300, eur)),
      method: 'Au guichet',
    ),
  ], testChange());
}

void main() {
  testWidgets('a fee without a rate is said to be left out of the cost', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: const Size(412, 1600),
      ledger: (store) async {
        await _fillConversions(store);
        final exchange = (await store.entries.watchLatest(limit: 99).first)
            .whereType<Transfer>()
            .firstWhere((entry) => entry.method == 'Au guichet');
        final fee =
            (await store.entries.read(exchange.fees.single.id!))! as Payment;
        await store.entries.save([
          Payment(
            id: fee.id,
            accountId: fee.accountId,
            day: fee.day,
            amount: Money.zero(eur),
            splits: [Split(amount: Money.zero(eur))],
            foreign: ForeignAmount(
              original: Money(-2000, Currency.of('XOF')),
              status: FxStatus.unconverted,
            ),
          ),
        ], testChange());
      },
    );
    await openSetting(tester, Icons.sync_alt);
    expect(says('Des frais sans taux ne sont pas comptés'), findsOneWidget);
  });

  // CUR-005: each one against a rate of its own day, never against another.
  testWidgets('every conversion says what it cost, the latest first', (
    tester,
  ) async {
    await showApp(
      tester,
      ledger: _fillConversions,
      phone: const Size(412, 2400),
    );
    await openSetting(tester, Icons.sync_alt);
    expect(find.text('Comparé au taux de référence du jour.'), findsOneWidget);
    const inDinars =
        'Référence : 1 € = 3,3353 TND, Banque centrale de Tunisie, 15 déc.';
    const ofTwo =
        r'Référence : 1 $US = 3,0321 TND, Taux indicatif, calculé à partir de '
        'deux autres, 15 déc., 3 jours avant';
    final tiles = find.byType(ListTile);
    expect(
      [
        for (var i = 0; i < tiles.evaluate().length; i++)
          linesOf(tester, tiles.at(i)),
      ],
      [
        [
          'Taxi Yoff',
          'Dimanche 20 décembre',
          '15 000 F CFA',
          'non converti',
          'Frais : 0,20 €',
        ],
        [
          'Musée',
          'Samedi 19 décembre',
          r'55,00 $US contre 50,00 €',
          'estimé',
          'Frais : 0,30 €',
        ],
        [
          'Librairie',
          'Vendredi 18 décembre',
          r'10,00 $US contre 33,000 TND',
          'Coût : 2,679 TND (8,84 %)',
          ofTwo,
        ],
        [
          'Hôtel',
          'Jeudi 17 décembre',
          '100,000 TND contre 30,50 €',
          'Coût : 0,52 € (1,73 %)',
          'Avec les frais : 1,02 €',
          '$inDinars, 2 jours avant',
        ],
        [
          '100,00 € contre 330,000 TND',
          'Mercredi 16 décembre',
          'Au guichet',
          'Taux obtenu : 1 € = 3,3000 TND',
          'Coût : 3,530 TND (1,06 %)',
          '$inDinars, la veille',
          'Frais : 3,00 €',
        ],
        [
          '100,00 € contre 340,000 TND',
          'Mardi 15 décembre',
          'Taux obtenu : 1 € = 3,4000 TND',
          '6,470 TND de moins qu’au taux de référence (1,94 %)',
          'Avec les frais : 5,470 TND de moins',
          inDinars,
        ],
        [
          'Grand Bazar',
          'Lundi 14 décembre',
          '100,000 TND contre 30,00 €',
          'Coût inconnu : aucun taux de référence',
        ],
      ],
    );
  });
}
