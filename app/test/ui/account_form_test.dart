import 'package:engines/engines.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

void main() {
  testWidgets('a balance typed in dinars is no balance in yen', (tester) async {
    final store = await showApp(tester, ledger: fillLedger);
    await openSetting(tester, Icons.account_balance_outlined);
    await tapAndSettle(tester, find.byIcon(Icons.add));
    await tester.enterText(find.byType(TextField), 'Voyage');
    Future<void> pickMoney(String name) async {
      await tapAndSettle(tester, find.text('Devise'));
      await pickInList(tester, name);
    }

    await pickMoney('Dinar tunisien');
    await tapAndSettle(tester, find.text('Solde actuel'));
    await answer(tester, '14,5');
    expect(amount('14,500 TND'), findsOneWidget);
    await pickMoney('Yen japonais');
    expect(says('Non renseigné : compté comme zéro'), findsOneWidget);
    await save(tester);
    final made = (await accounts(
      tester,
      store,
    )).firstWhere((account) => account.name == 'Voyage');
    expect(made.opening, Money.zero(Currency.of('JPY')));
    expect(made.isOpeningKnown, isFalse);
  });
}
