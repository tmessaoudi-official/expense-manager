import 'dart:math';

import 'package:engines/engines.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

double contrast(Color a, Color b) {
  final (one, two) = (a.computeLuminance(), b.computeLuminance());
  return (max(one, two) + 0.05) / (min(one, two) + 0.05);
}

void main() {
  for (final brightness in Brightness.values) {
    // The guideline of Flutter leaves out a control that is off, and this one
    // carries the only words that say what is missing.
    testWidgets('$brightness: what is missing can be read', (tester) async {
      await showApp(tester, ledger: fillLedger, brightness: brightness);
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      final words = find.text('Entrez un montant');
      final button = find.ancestor(
        of: words,
        matching: find.byType(FilledButton),
      );
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      final ground = tester
          .widget<Material>(
            find.descendant(of: button, matching: find.byType(Material)),
          )
          .color!;
      final page = Theme.of(tester.element(button)).colorScheme.surface;
      final colour = tester.renderObject<RenderParagraph>(words).text.style!;
      expect(
        contrast(
          Color.alphaBlend(colour.color!, Color.alphaBlend(ground, page)),
          Color.alphaBlend(ground, page),
        ),
        greaterThan(4.5),
      );
    });
  }

  for (final (reader, seconds, isThere) in [
    (false, 9, true),
    (false, 11, false),
    // Ten seconds are not enough to hear it, then to find it.
    (true, 60, true),
  ]) {
    testWidgets('an undo after $seconds s, screen reader: $reader', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(accessibleNavigation: reader);
      await showApp(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
      await tapAndSettle(tester, find.text('Épicerie Barbès'));
      await tapAndSettle(tester, find.byIcon(Icons.delete_outline));
      expect(find.text('Annuler'), findsOneWidget);
      await tester.pump(Duration(seconds: seconds));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Annuler'), isThere ? findsOneWidget : findsNothing);
    });
  }

  testWidgets('chips grow with the text of the phone', (tester) async {
    await showApp(tester, ledger: fillLedger, phone: smallPhone, textScale: 2);
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    final chip = find.descendant(
      of: find.byType(Chips),
      matching: find.text('Compte courant'),
    );
    await tester.dragUntilVisible(
      chip,
      find.byType(ListView).first,
      const Offset(0, -50),
    );
    expect(
      MediaQuery.textScalerOf(tester.element(chip)).scale(10),
      moreOrLessEquals(20),
    );
    expectNothingCut(tester);
  });

  testWidgets('a chip with a long name takes a second line', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 200,
            child: Chips(
              children: [
                ActionChip(
                  label: const ChipText('Compte joint pour les travaux'),
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final words = tester.renderObject<RenderParagraph>(
      find.text('Compte joint pour les travaux'),
    );
    expect(words.size.width, lessThan(words.getMaxIntrinsicWidth(1000)));
    expectNothingCut(tester);
    expect(
      tester.getSize(find.byType(ActionChip)).height,
      greaterThan(words.size.height),
    );
  });

  testWidgets('rates that cannot be read block nothing', (tester) async {
    final store = await showApp(
      tester,
      ledger: fillLedger,
      overrides: [
        ratesProvider.overrideWith((ref, day) => Stream.error('unreadable')),
      ],
    );
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    await tapAndSettle(tester, chip('EUR'));
    await tester.enterText(find.byType(TextField).last, 'Dollar des');
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Dollar des États-Unis').last);
    await type(tester, '11');
    await save(tester);
    final paid = (await entries(tester, store)).whereType<Payment>().first;
    expect(paid.foreign!.original, Money(-1100, Currency.of('USD')));

    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.account_balance_outlined));
    await tapAndSettle(tester, find.byType(SwitchListTile));
    expect(find.textContaining('sans taux'), findsWidgets);
  });

  testWidgets('the conversions go on past the first page', (tester) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        final account = (await store.accounts.watchBalances(testDay).first)
            .firstWhere((held) => held.account.name == 'Compte courant')
            .account
            .id!;
        final eur = Currency.of('EUR');
        await store.entries.save([
          for (var i = 0; i < 130; i++)
            Payment(
              accountId: account,
              day: Day(2026, 12, 22).addDays(-i),
              amount: Money(-100, eur),
              splits: [Split(amount: Money(-100, eur))],
              payee: 'Achat ${i + 1}',
              foreign: ForeignAmount(
                original: Money(-110, Currency.of('USD')),
                status: FxStatus.realised,
              ),
            ),
        ], testChange());
      },
    );
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.sync_alt));
    final last = find.text('Achat 130');
    for (var i = 0; i < 40 && last.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await letLedgerWork(tester);
    }
    expect(last, findsOneWidget);
  });
}
