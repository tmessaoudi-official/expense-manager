import 'dart:ui' show SemanticsAction, Tristate;

import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../phone.dart';
import 'screens.dart';

/// A button a finger can press, and a switch or a screen reader cannot.
final FinderBase<SemanticsNode> _deafButtons = find.semantics.byPredicate((
  node,
) {
  final data = node.getSemanticsData();
  return data.flagsCollection.isButton &&
      data.flagsCollection.isEnabled != Tristate.isFalse &&
      !data.hasAction(SemanticsAction.tap);
}, describeMatch: (_) => 'buttons that cannot be pressed');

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

      // A list builds what is near only: this shows all of it at once.
      for (final (language, scale) in [
        (TestLanguage.french, 1.3),
        (TestLanguage.french, 2.0),
        (TestLanguage.english, 2.0),
      ]) {
        testWidgets('$language, text at $scale, down to its end', (
          tester,
        ) async {
          await showScreen(
            tester,
            screen,
            language: language,
            phone: longPhone,
            textScale: scale,
          );
          expectNothingCut(tester);
        });
      }

      testWidgets('every letter bold, on a small phone', (tester) async {
        await showScreen(
          tester,
          screen,
          phone: smallPhone,
          textScale: 1.3,
          isBold: true,
        );
        expectNothingCut(tester);
      });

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
          expect(_deafButtons, findsNothing);
          handle.dispose();
        });
      }
    });
  }
}
