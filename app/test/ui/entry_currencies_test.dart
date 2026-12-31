import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

final Currency eur = Currency.of('EUR');
final Currency tnd = Currency.of('TND');
final Currency usd = Currency.of('USD');

/// What the form and the list of entries say of another currency.
void main() {
  /// The tile that holds [text].
  Finder tileOf(String text) =>
      find.ancestor(of: find.text(text), matching: find.byType(ListTile));

  testWidgets('an estimate says its rate, its source and how to correct it', (
    tester,
  ) async {
    await showApp(tester, ledger: fillTravels);
    await add(tester);
    await pick(tester, 'Dollar des États-Unis');
    await type(tester, '11');
    expect(linesOf(tester, tileOf('Débité de Compte courant')), [
      'Débité de Compte courant',
      '10,00 €',
      r'Estimé à 1 € = 1,1000 $US',
      'Banque centrale européenne, 18 déc., 4 jours avant',
      'Touchez pour entrer le montant exact du relevé.',
    ]);
  });

  testWidgets('a purchase is not saved before the rates are read', (
    tester,
  ) async {
    final rates = StreamController<List<FxRate>>();
    addTearDown(rates.close);
    final store = await showApp(
      tester,
      ledger: fillLedger,
      overrides: [ratesProvider.overrideWith((ref, day) => rates.stream)],
    );
    await add(tester);
    await pick(tester, 'Dollar des États-Unis');
    await type(tester, '11');
    final before = (await entries(tester, store)).length;
    await save(tester);
    expect(await entries(tester, store), hasLength(before));
    rates.add([
      FxRate(
        base: eur,
        quote: usd,
        value: Decimal.parse('1.1'),
        day: testDay,
        provider: FxProvider.ecb,
      ),
    ]);
    await letLedgerWork(tester);
    await save(tester);
    expect((await newest<Payment>(tester, store)).amount, Money(-1000, eur));
  });

  testWidgets('the fee of an exchange is told beside its cost', (tester) async {
    await showApp(tester, ledger: fillTravels, phone: const Size(412, 1600));
    await tapAndSettle(tester, find.text('Opérations'));
    await tapAndSettle(tester, says('Compte courant vers Compte à Tunis'));
    const reference =
        'Référence : 1 € = 3,3353 TND, Banque centrale de Tunisie, 18 déc., '
        'la veille';
    expect(linesOf(tester, tileOf('Arrivé sur Compte à Tunis')), [
      'Arrivé sur Compte à Tunis',
      '655,000 TND',
      'Taux obtenu : 1 € = 3,2750 TND',
      'Coût : 12,060 TND (1,81 %)',
      reference,
      'Frais : 3,00 €',
    ]);
  });

  testWidgets('a transfer that becomes a purchase leaves its fee and what '
      'arrived', (tester) async {
    final store = await showApp(tester, ledger: fillTravels);
    await add(tester);
    await type(tester, '100');
    await tapAndSettle(tester, find.text('Virement'));
    await tapAndSettle(tester, find.textContaining('Vers quel compte'));
    await tapAndSettle(tester, find.text('Compte à Tunis').last);
    await tapAndSettle(tester, find.text('À compléter'));
    await answer(tester, '330');
    await tapAndSettle(tester, find.text('Plus'));
    await tapAndSettle(tester, find.text('Ajouter des frais'));
    await answer(tester, '2');
    // The kind has left the top of the form.
    await tester.scrollUntilVisible(
      find.text('Dépense'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tapAndSettle(tester, find.text('Dépense'));
    await pick(tester, 'Dollar des États-Unis');
    await save(tester);
    final bought = await newest<Payment>(tester, store);
    expect(bought.fees, isEmpty);
    expect(bought.foreign!.status, FxStatus.estimated);
  });

  testWidgets('a purchase already on the statement can be corrected', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillTravels);
    await tapAndSettle(tester, find.text('Opérations'));
    await tapAndSettle(tester, find.text('Dar Zarrouk'));
    // 100 dinars become 1 000.
    await type(tester, '0');
    await save(tester);
    final corrected = (await entries(
      tester,
      store,
    )).whereType<Payment>().firstWhere((entry) => entry.payee == 'Dar Zarrouk');
    expect(corrected.foreign!.original, Money(-1000000, tnd));
    expect(corrected.amount, Money(-3050, eur));
  });

  testWidgets('without a rate nothing is said to be taken, not even '
      'zero', (tester) async {
    await showApp(tester, ledger: fillTravels, phone: const Size(412, 1600));
    await tapAndSettle(tester, find.text('Opérations'));
    await tapAndSettle(tester, find.text('Taxi Yoff'));
    expect(linesOf(tester, tileOf('Débité de Compte courant')), [
      'Débité de Compte courant',
      'Aucun taux connu : l’opération sera comptée quand il arrivera.',
    ]);
  });

  testWidgets('the currency is a button by its name for a screen '
      'reader', (tester) async {
    final handle = tester.ensureSemantics();
    await showApp(tester, ledger: fillTravels);
    await add(tester);
    final button = find.semantics.byLabel(RegExp(r'Devise payée\s: EUR'));
    expect(button, findsOne);
    tester.semantics.tap(button);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    await pickInList(tester, 'Dollar des États-Unis');
    expect(chip('USD'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('in the list money that came in has a plus, and what has no '
      'rate says so', (tester) async {
    await showApp(tester, ledger: fillTravels, phone: const Size(412, 1600));
    await tapAndSettle(tester, find.text('Opérations'));
    expect(linesOf(tester, tileOf('Salaire')), [
      'Salaire',
      'Compte courant',
      '+2 314,00 €',
    ]);
    expect(linesOf(tester, tileOf('Taxi Yoff')), [
      'Taxi Yoff',
      'Sans catégorie · Compte courant · non converti',
      '-15 000 F CFA',
    ]);
  });
}
