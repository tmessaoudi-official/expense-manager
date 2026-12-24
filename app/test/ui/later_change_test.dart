import 'package:engines/engines.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// What a screen offers must still be true once the ledger has changed.
void main() {
  for (final hasReader in [true, false]) {
    testWidgets('the undo of a new entry is gone once that entry was changed, '
        '${hasReader ? 'with' : 'without'} a screen reader', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(accessibleNavigation: hasReader);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final store = await showApp(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.text('Opérations'));
      await add(tester);
      await type(tester, '9');
      await tester.enterText(find.byType(TextField), 'Zorro');
      await tester.pumpAndSettle();
      await save(tester);
      expect(find.text('Annuler'), findsOneWidget);
      await tapAndSettle(tester, find.text('Zorro'));
      await type(tester, '5');
      await save(tester);
      expect(find.text('Annuler'), findsNothing);
      final saved = await newest<Payment>(tester, store);
      expect((saved.payee, saved.amount.minor), ('Zorro', -9500));
    });
  }

  testWidgets('the undo of a new transfer is gone once it was turned round', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.text('Opérations'));
    await add(tester);
    await tapAndSettle(tester, find.text('Virement').last);
    await type(tester, '77');
    await tapAndSettle(tester, find.textContaining('Vers quel compte'));
    await tapAndSettle(tester, find.text('Espèces').last);
    await save(tester);
    expect(find.text('Annuler'), findsOneWidget);
    // The wrong way round. The ledger then knows it by its other row.
    await tapAndSettle(tester, says('Compte courant vers Espèces').first);
    await tapAndSettle(tester, says('De : Compte courant'));
    await tapAndSettle(tester, find.text('Espèces').last);
    await tapAndSettle(tester, find.byType(ActionChip).at(1));
    await tapAndSettle(tester, find.text('Compte courant').last);
    await save(tester);
    expect(says('Espèces vers Compte courant'), findsOneWidget);
    expect(find.text('Annuler'), findsNothing);
    expect((await newest<Transfer>(tester, store)).sent.minor, 7700);
  });

  testWidgets('an undo that is over is not taken back a second time', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.text('Opérations'));
    await add(tester);
    await type(tester, '9');
    await tester.enterText(find.byType(TextField), 'Zorro');
    await tester.pumpAndSettle();
    await save(tester);
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(find.text('Annuler'), findsNothing);
    await tapAndSettle(tester, find.text('Zorro'));
    await type(tester, '5');
    await save(tester);
    expect(find.text('Enregistrer'), findsNothing);
    expect((await newest<Payment>(tester, store)).amount.minor, -9500);
  });

  testWidgets('an exchange cannot be opened over itself', (tester) async {
    await showApp(tester, ledger: fillTravels, phone: const Size(412, 1600));
    await tapAndSettle(tester, find.text('Opérations'));
    await tapAndSettle(tester, says('Compte courant vers Compte à Tunis'));
    await tapAndSettle(tester, find.text('Coût des conversions'));
    final line = find.widgetWithText(ListTile, 'Libreria');
    expect(line, findsOneWidget);
    expect(tester.widget<ListTile>(line).onTap, isNull);
    expect(find.byIcon(Icons.chevron_right).hitTestable(), findsNothing);
  });

  testWidgets('from the settings a conversion is opened', (tester) async {
    await showApp(tester, ledger: fillTravels, phone: const Size(412, 1600));
    await openSetting(tester, Icons.sync_alt);
    await tapAndSettle(tester, find.text('Libreria'));
    expect(find.text('Enregistrer'), findsOneWidget);
  });
}
