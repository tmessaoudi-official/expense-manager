import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Android 14 and later: the larger the letter, the less it grows.
final class _Curve extends TextScaler {
  const new();

  @override
  double scale(double fontSize) => fontSize * (fontSize <= 12 ? 2 : 1.75);

  @override
  double get textScaleFactor => 2;
}

void main() {
  Future<void> show(
    WidgetTester tester,
    String title, {
    String subtitle = 'Courant',
    int minor = -38750,
    TextScaler scaler = TextScaler.noScaling,
    double width = 320,
    bool isBold = false,
    EdgeInsets notch = EdgeInsets.zero,
  }) async {
    tester.view
      ..physicalSize = Size(width, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(
            textScaler: scaler,
            boldText: isBold,
            padding: notch,
          ),
          child: Align(
            alignment: Alignment.topLeft,
            child: LedgerTile(
              leading: const SizedBox(width: 40),
              title: title,
              subtitle: subtitle,
              money: Money(minor, Currency.of('TND')),
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Whether each word of [text] holds on one line, as it is drawn.
  void expectNoWordBroken(WidgetTester tester, String text, String reason) {
    final drawn = tester.renderObject<RenderParagraph>(
      find.descendant(of: find.text(text), matching: find.byType(RichText)),
    );
    expect(
      drawn.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(drawn.size.width),
      reason: reason,
    );
  }

  double sizeOf(WidgetTester tester, String text) {
    final Text(:textScaler, :style) = tester.widget<Text>(find.text(text));
    return textScaler?.scale(10) ?? style?.fontSize ?? 10;
  }

  bool isUnder(WidgetTester tester, String title) =>
      tester.getTopLeft(find.byType(MoneyText)).dy >=
      tester.getBottomLeft(find.text(title)).dy;

  testWidgets('the amount goes under a word that needs its room', (
    tester,
  ) async {
    await show(tester, 'Remboursements de prêt');
    expect(isUnder(tester, 'Remboursements de prêt'), isTrue);
    expect(sizeOf(tester, 'Remboursements de prêt'), 10);
    await show(tester, 'Café');
    expect(isUnder(tester, 'Café'), isFalse);
    // And when it takes more than half of the line.
    await show(tester, 'Café', minor: -98765432100);
    expect(isUnder(tester, 'Café'), isTrue);
  });

  testWidgets('a long link is cut, and the rest stays readable', (
    tester,
  ) async {
    const note = 'Café · https://example.com/ticket/0123456789abcdef0123456789';
    await show(tester, 'Café', subtitle: note);
    expect(sizeOf(tester, note), 10);
  });

  testWidgets('no word is broken when the phone enlarges by a curve', (
    tester,
  ) async {
    const title = 'Remboursements de prêt';
    await show(tester, title, scaler: const _Curve());
    expectNoWordBroken(tester, title, 'enlarged by a curve');
    expect(sizeOf(tester, title), lessThan(17.5));
  });

  // At each width, as the word must be measured right where it just fits.
  for (final (name, isBold, notch) in [
    ('the phone draws every letter bold', true, EdgeInsets.zero),
    ('a notch is on the left', false, const EdgeInsets.only(left: 48)),
    ('a notch is on the right', false, const EdgeInsets.only(right: 48)),
  ]) {
    testWidgets('no word is broken when $name', (tester) async {
      const title = 'Remboursements de prêt';
      for (var width = 280.0; width <= 420; width += 2) {
        await show(
          tester,
          title,
          width: width + notch.horizontal,
          isBold: isBold,
          notch: notch,
        );
        expectNoWordBroken(tester, title, '$name, $width');
        expect(tester.takeException(), isNull);
      }
    });
  }

  // 48 in the place of a margin of 16 leaves the room of a phone 32 narrower.
  testWidgets('a notch takes the place of the margin, not more', (
    tester,
  ) async {
    const title = 'Remboursements';
    final sides = <bool>{};
    for (var width = 280.0; width <= 420; width += 2) {
      await show(tester, title, width: width);
      final isUnderIt = isUnder(tester, title);
      sides.add(isUnderIt);
      await show(
        tester,
        title,
        width: width + 32,
        notch: const EdgeInsets.only(left: 48),
      );
      expect(isUnder(tester, title), isUnderIt, reason: '$width');
    }
    expect(sides, {true, false}, reason: 'both must be seen');
  });

  testWidgets('the amount is measured in the letters it is drawn in', (
    tester,
  ) async {
    await show(tester, 'Café', isBold: true);
    final amount = find.byType(MoneyText);
    expect(
      tester.widget<MoneyText>(amount).widthIn(tester.element(amount)),
      closeTo(tester.getSize(amount).width, 0.01),
    );
  });
}
