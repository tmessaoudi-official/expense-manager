import 'package:engines/engines.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../ledger_fixture.dart';
import '../phone.dart';

void main() {
  testWidgets('an amount keeps its sign on its side among words read from '
      'right to left', (tester) async {
    await showApp(
      tester,
      language: TestLanguage.rightToLeft,
      ledger: fillLedger,
    );
    final amount = find.byType(MoneyText).first;
    final shown = tester.widget<Text>(
      find.descendant(of: amount, matching: find.byType(Text)),
    );
    expect(shown.textDirection, TextDirection.ltr);
    final sentence = tester
        .element(amount)
        .money(Money(-3215, Currency.of('EUR')));
    expect(sentence, startsWith('\u2066-'));
    expect(sentence, endsWith('\u2069'));
  });
}
