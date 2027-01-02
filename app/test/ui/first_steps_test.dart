import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ui/series/first_steps_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../moving/former.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// The first steps of a new ledger (`SET-001`).
void main() {
  const tall = Size(412, 3000);

  Finder inCard(String text) =>
      find.descendant(of: find.byType(FirstStepsCard), matching: says(text));

  Future<void> fill(WidgetTester tester, String who, String amount) async {
    await tester.enterText(find.byType(TextField).first, who);
    await tapAndSettle(tester, find.text('Montant'));
    await answer(tester, amount);
    await tapAndSettle(
      tester,
      find.textContaining(RegExp('^Prochain(e échéance| versement)')),
    );
    await tapAndSettle(tester, find.text('OK'));
    await save(tester);
  }

  testWidgets('an income and three bills, then the card is gone', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger, phone: tall);
    expect(inCard('Votre prochain revenu'), findsOneWidget);
    expect(inCard('trois suffisent'), findsOneWidget);
    await tapAndSettle(tester, inCard('Votre prochain revenu'));
    await fill(tester, 'Atelier Moreau', '2314');
    expect(inCard('Votre prochain revenu'), findsNothing);
    for (final (index, who) in ['Loyer', 'Mobile', 'Énergie'].indexed) {
      expect(
        inCard(['trois suffisent', '1 notée sur 3', '2 notées sur 3'][index]),
        findsOneWidget,
      );
      await tapAndSettle(tester, inCard('Vos premières factures'));
      await fill(tester, who, '30');
    }
    expect(find.text('Pour voir ce qui vient'), findsNothing);
    final kinds = [
      for (final of in await readLedger(
        tester,
        store.series.watch(testDay).first,
      ))
        of.facts.kind,
    ];
    expect(kinds, [
      SeriesKind.income, SeriesKind.bill, SeriesKind.bill, SeriesKind.bill, //
    ]);
  });

  testWidgets('whoever comes from another app is led there, once', (
    tester,
  ) async {
    await showApp(tester, ledger: fillLedger, phone: tall);
    await tapAndSettle(tester, inCard('Venir d’une autre application'));
    expect(find.text('Choisir le fichier'), findsOneWidget);
  });

  testWidgets('nor once the other app is here', (tester) async {
    await showApp(tester, ledger: fillMoved, phone: tall);
    expect(inCard('Venir d’une autre application'), findsNothing);
  });

  testWidgets('it is hidden for good', (tester) async {
    final store = await showApp(tester, ledger: fillLedger, phone: tall);
    await tapAndSettle(tester, inCard('Masquer'));
    expect(find.text('Pour voir ce qui vient'), findsNothing);
    expect(
      await readLedger(tester, store.settings.read(.firstStepsPutAway)),
      'yes',
    );
    await tapAndSettle(tester, find.text('Annuler'));
    expect(find.text('Pour voir ce qui vient'), findsOneWidget);
  });

  testWidgets('nothing is said without an account', (tester) async {
    await showApp(tester, phone: tall);
    expect(find.text('Pour voir ce qui vient'), findsNothing);
  });

  testWidgets('nor when nobody knows what is there', (tester) async {
    await showApp(
      tester,
      ledger: fillLedger,
      phone: tall,
      overrides: [
        seriesProvider.overrideWith((ref) => Stream.error(StateError('gone'))),
      ],
    );
    expect(find.text('Pour voir ce qui vient'), findsNothing);
  });
}
