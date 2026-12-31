import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ui/rates/rate_words.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final Currency eur = Currency.of('EUR');
final Currency tnd = Currency.of('TND');
final Currency usd = Currency.of('USD');
final today = Day(2026, 12, 22);

/// What the screens say of rates and costs, word for word: it is the only thing
/// the user has to judge a figure by.
void main() {
  Future<BuildContext> french(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SizedBox(),
      ),
    );
    return tester.element(find.byType(SizedBox).first);
  }

  FxRate rate(
    Currency quote,
    String value,
    int day, [
    FxProvider provider = FxProvider.bct,
  ]) => FxRate(
    base: eur,
    quote: quote,
    value: Decimal.parse(value),
    day: Day(2026, 12, day),
    provider: provider,
  );
  AppliedRate applied(Currency to, List<FxRate> rates, {Currency? from}) =>
      selectRate(from: from ?? eur, to: to, rates: rates, day: today)!;

  testWidgets('a rate is dated once, in one way', (tester) async {
    final context = await french(tester);
    String said(int day) => context.sourceAndDay(
      applied(tnd, [rate(tnd, '3.35', day)]),
      today: today,
    );
    expect(said(22), 'Banque centrale de Tunisie, aujourd’hui');
    expect(said(21), 'Banque centrale de Tunisie, hier');
    expect(said(18), 'Banque centrale de Tunisie, 18 déc., 4 jours avant');
    // The table of yesterday, for something of tomorrow.
    expect(
      context.sourceAndDay(
        selectRate(
          from: eur,
          to: tnd,
          rates: [rate(tnd, '3.35', 21)],
          day: today.addDays(1),
        )!,
        today: today,
      ),
      'Banque centrale de Tunisie, hier, 2 jours avant',
    );
  });

  testWidgets('a cost beside a reference of nothing has no share', (
    tester,
  ) async {
    final context = await french(tester);
    final dong = Currency.of('VND');
    String said(int taken) => context
        .cost(
          costOfPayment(
            amount: Money(taken, eur),
            original: Money(taken.sign * 100, dong),
            reference: rate(dong, '30500', 22, FxProvider.blend),
            day: today,
          ),
          from: dong,
          to: eur,
          today: today,
        )
        .first
        .replaceAll('\u00a0', ' ');
    expect(said(-50), 'Coût : 0,50 €');
    expect(said(50), 'Gain : 0,50 €');
  });

  testWidgets('a rate made of two names both banks or none', (tester) async {
    final context = await french(tester);
    final bank = rate(usd, '1.1', 22, FxProvider.ecb);
    expect(
      context.source(applied(tnd, [bank, rate(tnd, '3.35', 22)], from: usd)),
      'Taux indicatif, calculé à partir de deux autres',
    );
    final yen = Currency.of('JPY');
    expect(
      context.source(
        applied(yen, [bank, rate(yen, '180', 22, FxProvider.ecb)], from: usd),
      ),
      'Banque centrale européenne, par une autre devise',
    );
    expect(
      context.source(
        applied(Currency.of('XAF'), [
          rate(Currency.of('XAF'), '655.957', 22, FxProvider.blend),
        ]),
      ),
      'Moyenne indicative de plusieurs sources',
    );
  });

  testWidgets('a large rate has its thousands apart', (tester) async {
    final context = await french(tester);
    String said(String value) => context.rateOf(
      eur,
      Currency.of('IDR'),
      value: Decimal.parse(value),
      opposite: Decimal.one,
    );
    expect(said('19235.4'), '1\u00a0€ = 19\u202f235\u00a0IDR');
    expect(said('1000'), '1\u00a0€ = 1\u202f000\u00a0IDR');
    expect(said('999.5'), '1\u00a0€ = 999,5000\u00a0IDR');
    expect(
      context.turnedRate(eur, Currency.of('IDR'), Decimal.parse('19235')),
      '1\u00a0IDR = 0,00005199\u00a0€',
    );
    expect(
      context.turnedRate(tnd, eur, Decimal.parse('3.35')),
      '1\u00a0€ = 0,2985\u00a0TND',
    );
  });

  testWidgets('a cost says which way it goes, fees included', (tester) async {
    final context = await french(tester);
    List<String> said(int received, {int fee = 0}) => context
        .cost(
          costOfTransfer(
            sent: Money(10000, tnd),
            received: Money(received, eur),
            reference: rate(tnd, '3.35', 22),
            day: today,
            fees: [if (fee > 0) Money(fee, eur)],
          ),
          from: tnd,
          to: eur,
          today: today,
        )
        .map((line) => line.replaceAll(RegExp('[\u00a0\u202f]'), ' '))
        .take(fee == 0 ? 1 : 2)
        .toList();
    // 2,99 € at the reference rate.
    expect(said(299), ['Au taux de référence : aucun coût']);
    expect(said(250), ['Coût : 0,49 € (16,39 %)']);
    expect(said(250, fee: 10).last, 'Avec les frais : 0,59 €');
    expect(said(400).single, startsWith('Gain : 1,01 €'));
    expect(said(400, fee: 10).last, 'Avec les frais, gain : 0,91 €');
    expect(said(400, fee: 101).last, 'Avec les frais : aucun coût');
    expect(said(400, fee: 111).last, 'Avec les frais, coût : 0,10 €');
  });

  testWidgets('a fee that was worked out says so', (tester) async {
    final context = await french(tester);
    final fee = Money(250, eur);
    String plain(String said) => said.replaceAll('\u00a0', ' ');
    expect(plain(context.feesSaid(fee)), 'Frais : 2,50 €');
    final lines = context.cost(
      costOfTransfer(
        sent: Money(10000, eur),
        received: Money(33000, tnd),
        reference: null,
        day: today,
        fees: [fee],
      ),
      from: eur,
      to: tnd,
      today: today,
      areFeesEstimated: true,
    );
    expect(plain(lines.last), 'Frais : 2,50 €, estimé');
  });

  test('a rate is asked for the way round people say it', () {
    for (final (a, b, said) in [
      (tnd, eur, 'EUR TND'),
      (eur, tnd, 'EUR TND'),
      (tnd, usd, 'USD TND'),
      (usd, eur, 'EUR USD'),
      (eur, usd, 'EUR USD'),
      (usd, Currency.of('JPY'), 'USD JPY'),
    ]) {
      final (:base, :quote) = asSaid(a, b);
      expect('$base $quote', said);
    }
  });
}
