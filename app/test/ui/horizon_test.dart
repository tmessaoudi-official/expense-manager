import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ui/foresight/horizon_chart.dart';
import 'package:expense_manager/ui/foresight/horizon_screen.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// The 45 days ahead of a pocket (`FOR-002`, `FOR-003`). Today is Tuesday 22
/// December 2026.
void main() {
  const tall = Size(412, 2400);
  final glance = find.byType(HorizonGlance);
  final page = find.byType(HorizonScreen);
  final chart = find.byType(HorizonChart);

  Future<void> bank(Store store, [int minor = 100000]) async {
    await fillOwner(store);
    final eur = Currency.of('EUR');
    await store.accounts.save(
      Account(
        name: 'Compte courant',
        type: AccountType.current,
        country: 'FR',
        opening: Money(minor, eur),
        openingDay: Day(2026, 1, 1),
      ),
      testChange(),
    );
  }

  LineChartData drawn(WidgetTester tester) =>
      tester.widget<LineChart>(find.byType(LineChart)).data;

  /// The middle of the day that is [ahead] days after today.
  Offset dayOnChart(WidgetTester tester, int ahead) {
    final box = tester.getRect(find.byType(LineChart));
    final labels = drawn(tester).titlesData.leftTitles.sideTitles.reservedSize;
    final wide = box.width - labels;
    return Offset(box.left + labels + wide * ahead / 45, box.center.dy);
  }

  testWidgets('without anything planned the line is flat, and says so', (
    tester,
  ) async {
    await showApp(tester, phone: tall, ledger: bank);
    expect(linesOf(tester, glance), [
      'Aujourd’hui',
      '5 févr. 2027',
      'Au plus bas : 1 000,00 € aujourd’hui',
    ]);
    await tapAndSettle(tester, glance);
    final lines = linesOf(tester, page);
    expect(lines, contains('Assez pour tout ce qui est prévu'));
    expect(lines, contains('Rien de prévu dans les 45 prochains jours'));
    expect(
      lines,
      contains(
        'Seulement ce qui est prévu : l’application apprend vos dépenses '
        'habituelles (0 semaines sur 4, 0 achats sur 20)',
      ),
    );
    // Nothing to tell apart: no key.
    expect(lines, isNot(contains('Fourchette habituelle')));
  });

  testWidgets('the lowest point is told between a bill and an income', (
    tester,
  ) async {
    await showApp(tester, phone: tall, ledger: fillAhead);
    final sentence = linesOf(tester, glance).last;
    expect(
      sentence,
      // 1 030,60 € less 472,00 € of bills and 23 days of a week of 99,40 €.
      'Au plus bas : 232,00 € le 14 janv. 2027, '
      'après Loyer et avant Employeur',
    );
    await tapAndSettle(tester, glance);
    final lines = linesOf(tester, page);
    expect(lines, contains(sentence));
    expect(
      lines,
      containsAllInOrder([
        'Fourchette habituelle',
        'Réserve · 100,00 €',
        'Revenu possible, non compté',
      ]),
    );
    expect(lines, containsAllInOrder(['Loyer', 'Assurance', 'Employeur']));
    expect(lines, containsAllInOrder(['Cours particuliers', 'non compté']));
    final data = drawn(tester);
    expect(data.betweenBarsData, hasLength(1));
    // The reserve, the zero, and the income that is not in the figures.
    expect(data.extraLinesData.horizontalLines, hasLength(2));
    expect(data.extraLinesData.verticalLines, hasLength(1));
    expect(data.minY, lessThanOrEqualTo(0));
  });

  testWidgets('a day that is touched is shown alone, until all are asked for', (
    tester,
  ) async {
    await showApp(tester, phone: tall, ledger: fillAhead);
    await tapAndSettle(tester, glance);
    // 3 January, the day of the rent.
    await tester.tapAt(dayOnChart(tester, 12));
    await tester.pumpAndSettle();
    expect(find.text('3 janv. 2027'), findsOneWidget);
    expect(find.text('Loyer'), findsOneWidget);
    expect(find.text('Assurance'), findsNothing);
    expect(
      find.textContaining(RegExp('attendus en fin de journée, entre .* et ')),
      findsOneWidget,
    );
    await tester.tapAt(dayOnChart(tester, 14));
    await tester.pumpAndSettle();
    expect(find.text('Rien de prévu ce jour-là'), findsOneWidget);
    await tapAndSettle(tester, find.text('Voir tous les jours'));
    expect(find.text('Assurance'), findsOneWidget);
    // And a payment opens what can be done about it.
    await tapAndSettle(tester, find.text('Assurance'));
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('money that will be missing is told with its day', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) => fillAhead(store, bank: 145000),
    );
    await tapAndSettle(tester, glance);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(says('Il manquerait 218,00 € ce jour-là'), findsOneWidget);
  });

  testWidgets('hidden amounts leave the line without its scale', (
    tester,
  ) async {
    final store = await showApp(tester, phone: tall, ledger: fillAhead);
    await tapAndSettle(tester, glance);
    final scale = find.descendant(
      of: find.byType(LineChart),
      matching: find.byType(Text),
    );
    expect(scale, findsWidgets);
    await tester.runAsync(
      () => store.settings.write(.amountsHidden, 'yes', now: testNow),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(scale, findsNothing);
    expect(chart, findsOneWidget);
  });
}
