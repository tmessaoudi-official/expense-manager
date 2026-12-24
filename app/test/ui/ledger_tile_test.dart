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
  }) async {
    tester.view
      ..physicalSize = const Size(320, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: scaler),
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
    final drawn = tester.renderObject<RenderParagraph>(
      find.descendant(of: find.text(title), matching: find.byType(RichText)),
    );
    expect(
      drawn.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(drawn.size.width),
    );
    expect(sizeOf(tester, title), lessThan(17.5));
  });
}
