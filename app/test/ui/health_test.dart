import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// Whether the ledger holds together (`TRU-007`, `SCR-022`).
const _losesALeg =
    'UPDATE "transaction" SET deleted_at = 1 '
    'WHERE transfer_peer_id IS NOT NULL AND amount_minor > 0';
const _losesParts = 'UPDATE transaction_split SET deleted_at = 1';

Future<Store> _show(WidgetTester tester, String? sql) => showApp(
  tester,
  ledger: (store) async {
    await fillLedger(store);
    if (sql != null) await breakLedger(store, sql);
  },
);

Future<void> _openSettings(WidgetTester tester) async {
  await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
  await letLedgerWork(tester);
}

Future<void> _openHealth(WidgetTester tester) async {
  await _openSettings(tester);
  await findAndTap(tester, find.text('État des données'));
  await letLedgerWork(tester);
  await tester.pumpAndSettle();
}

final Finder _line = find.textContaining('dans vos données');

void main() {
  testWidgets('a whole ledger says so, and only on its page', (tester) async {
    await _show(tester, null);
    await _openSettings(tester);
    expect(_line, findsNothing);
    await findAndTap(tester, find.text('État des données'));
    await letLedgerWork(tester);
    expect(
      says('Vos comptes et vos opérations sont cohérents.'),
      findsOneWidget,
    );
  });

  testWidgets('what is wrong is at the top of the settings, until the user '
      'mends it', (tester) async {
    await _show(tester, _losesALeg);
    await _openSettings(tester);
    expect(find.text('Une anomalie dans vos données'), findsOneWidget);
    expect(
      tester.getTopLeft(_line).dy,
      lessThan(tester.getTopLeft(find.text('Comptes')).dy),
    );
    await tapAndSettle(tester, _line);
    await letLedgerWork(tester);
    expect(says('Un virement n’a pas ses deux côtés'), findsOneWidget);
    // The user deletes what is left of it.
    await tapAndSettle(tester, find.text('Sans catégorie'));
    await findAndTap(tester, find.byIcon(Icons.delete_outline));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(
      says('Vos comptes et vos opérations sont cohérents.'),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.byType(BackButton));
    await letLedgerWork(tester);
    expect(_line, findsNothing);
  });

  testWidgets('a broken row leaves the other transactions in sight', (
    tester,
  ) async {
    await _show(tester, _losesALeg);
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await letLedgerWork(tester);
    expect(find.text('Dar El Marsa'), findsOneWidget);
  });

  for (final (what, sql) in [
    ('La répartition ne donne pas le total', _losesParts),
    ('Un virement n’a pas ses deux côtés', _losesALeg),
    (
      'La devise n’est pas celle du compte',
      'UPDATE "transaction" SET currency = \'CHF\' '
          'WHERE transfer_peer_id IS NULL AND amount_minor < 0',
    ),
    (
      'Un montant est converti sans taux',
      'UPDATE "transaction" SET fx_status = \'estimated\', fx_rate = NULL, '
          "original_currency = 'TND', original_amount_minor = -9000 "
          'WHERE transfer_peer_id IS NULL AND amount_minor < 0',
    ),
    (
      'Une devise ne peut pas être comptée',
      'UPDATE "transaction" SET fx_status = \'realised\', '
          "original_currency = 'XAU', original_amount_minor = -9000 "
          'WHERE transfer_peer_id IS NULL AND amount_minor < 0',
    ),
  ]) {
    testWidgets('opens what is wrong: $what', (tester) async {
      await _show(tester, sql);
      await _openHealth(tester);
      expect(says(what), findsOneWidget);
      final tile = find.byType(ListTile).first;
      await tapAndSettle(tester, tile);
      await letLedgerWork(tester);
      expect(find.byType(EntryScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('an account in a currency that cannot be counted is named', (
    tester,
  ) async {
    await _show(
      tester,
      "UPDATE account SET currency = 'XAU' WHERE name = 'Livret'",
    );
    await _openHealth(tester);
    expect(says('Une devise ne peut pas être comptée'), findsOneWidget);
    expect(find.text('Livret'), findsOneWidget);
  });
}
