import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../phone.dart';
import 'screens.dart';

void main() {
  for (final screen in screens) {
    group(screen.name, () {
      for (final language in TestLanguage.values) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('$language, text at $scale, on a small phone', (
            tester,
          ) async {
            await showScreen(
              tester,
              screen,
              language: language,
              phone: smallPhone,
              textScale: scale,
            );
            final direction = Directionality.of(
              tester.element(find.byType(Scaffold).last),
            );
            expect(
              direction,
              language == TestLanguage.rightToLeft
                  ? TextDirection.rtl
                  : TextDirection.ltr,
            );
            expectNothingCut(tester);
          });
        }
      }

      testWidgets('held sideways', (tester) async {
        await showScreen(tester, screen, phone: sidewaysPhone);
        expectNothingCut(tester);
      });

      for (final brightness in Brightness.values) {
        testWidgets('$brightness: contrast, sizes and names', (tester) async {
          final handle = tester.ensureSemantics();
          await showScreen(tester, screen, brightness: brightness);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          handle.dispose();
        });
      }
    });
  }
}
