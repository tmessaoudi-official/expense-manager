import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/worth.dart';
import 'package:expense_manager/ui/calendar.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// The page of the settings (`SCR-022`, `SET-002`).
void main() {
  const tall = Size(412, 6000);
  const first = 'Premier jour de la semaine';

  Future<void> open(WidgetTester tester) =>
      tapAndSettle(tester, find.byTooltip('Réglages'));

  Future<void> choose(WidgetTester tester, String day) async {
    await tapAndSettle(tester, find.text(first));
    await tapAndSettle(
      tester,
      find.descendant(of: find.byType(BottomSheet), matching: find.text(day)),
    );
  }

  testWidgets('each section has its name, in the order of use', (tester) async {
    await showApp(tester, ledger: fillLedger, phone: tall);
    await open(tester);
    expect(
      [
        for (final title in tester.widgetList<FormTitle>(
          find.byType(FormTitle),
        ))
          title.text,
      ],
      [
        'Votre argent', 'Devises', 'Rappels et dates', //
        'Dépenses occasionnelles', 'Ce que l’application apprend',
        'Confidentialité', 'Vos données', 'Langue', 'Repartir de zéro',
      ],
    );
  });

  testWidgets('a week begins on the day the user says, at once', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillSeries, phone: tall);
    await tapAndSettle(tester, find.text('Prévoir').last);
    expect(find.text('Semaine du 4 janv. 2027'), findsOneWidget);
    await open(tester);
    expect(says('Lundi'), findsOneWidget);
    await choose(tester, 'Dimanche');
    expect(says('Dimanche'), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, find.text('Prévoir').last);
    // The 22nd is a Tuesday: this week began on the 20th.
    expect(find.text('Semaine du 4 janv. 2027'), findsNothing);
    expect(find.text('Semaine du 3 janv. 2027'), findsOneWidget);
    expect(find.text('Cette semaine'), findsOneWidget);
    expect(find.text('La semaine prochaine'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.text('Cette semaine')),
    );
    expect('${container.read(weekStartProvider)}', '2026-12-20');
    final owner = await readLedger(tester, store.identity.watchOwner().first);
    expect(owner!.weekStart, DateTime.sunday);
  });

  testWidgets('a budget of a week begins on that day too', (tester) async {
    await showApp(tester, ledger: fillLedger, phone: tall);
    await open(tester);
    await choose(tester, 'Samedi');
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.speed));
    await tapAndSettle(tester, find.text('Périodes'));
    await tapAndSettle(tester, find.text('Chaque semaine'));
    expect(says('à partir du samedi'), findsOneWidget);
    await tapAndSettle(tester, find.text('Chaque mois'));
    expect(says('samedi'), findsNothing);
  });

  testWidgets('a budget of a week finds its own day again', (tester) async {
    await showApp(tester, ledger: fillWeeks, phone: tall);
    await open(tester);
    await choose(tester, 'Dimanche');
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.speed));
    await tapAndSettle(tester, find.text('Périodes'));
    expect(says('à partir du lundi'), findsOneWidget);
    await tapAndSettle(tester, find.text('Chaque mois'));
    await tapAndSettle(tester, find.text('Chaque semaine'));
    expect(says('à partir du lundi'), findsOneWidget);
  });

  testWidgets('a budget that runs or is to run finds its day again', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        await fillWeeks(store);
        const months = BudgetCycle.monthly(startDay: 25);
        final plan = await store.budgets.planCycle(months, today: testDay);
        await store.budgets.changeCycle(plan, months, testChange());
        await store.identity.startWeeksOn(DateTime.sunday, testChange());
      },
    );
    await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.speed));
    await tapAndSettle(tester, find.text('Périodes'));
    expect(says('à partir du 25'), findsOneWidget);
    await tapAndSettle(tester, find.text('Chaque semaine'));
    expect(says('à partir du lundi'), findsOneWidget);
    await tapAndSettle(tester, find.text('Chaque mois'));
    expect(says('à partir du 25'), findsOneWidget);
  });

  testWidgets('a date is typed as large as the phone writes', (tester) async {
    await showApp(tester, ledger: fillLedger, textScale: 2);
    await tapAndSettle(tester, find.byIcon(Icons.add));
    await tapAndSettle(tester, find.byIcon(Icons.event_outlined));
    double sizeIn(Finder part) =>
        MediaQuery.textScalerOf(tester.element(part)).scale(10);
    final dialog = find.byType(DatePickerDialog);
    expect(sizeIn(find.byType(CalendarDatePicker)), 13);
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    final field = find.descendant(of: dialog, matching: find.byType(TextField));
    expect(sizeIn(field), 20);
    await tester.enterText(field, '19/12/2026');
    await tapAndSettle(tester, find.text('OK'));
    expect(dialog, findsNothing);
    expect(says('19 déc.'), findsOneWidget);
  });

  testWidgets('a clock that went back still opens a calendar', (tester) async {
    await showApp(tester, ledger: fillLedger);
    final picked = pickDay(
      tester.element(find.byType(Scaffold).first),
      start: testDay,
      first: Day(2027, 1, 5),
      last: testDay,
    );
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('OK'));
    expect(await picked, testDay);
  });

  for (final language in [TestLanguage.french, TestLanguage.english]) {
    testWidgets('a calendar begins on that day, ${language.name}', (
      tester,
    ) async {
      final store = await showApp(
        tester,
        ledger: fillLedger,
        phone: tall,
        language: language,
      );
      Future<double> between() async {
        await tapAndSettle(tester, find.byIcon(Icons.add));
        await tapAndSettle(tester, find.byIcon(Icons.event_outlined));
        final dialog = find.byType(DatePickerDialog);
        double left(String day) => tester
            .getCenter(find.descendant(of: dialog, matching: find.text(day)))
            .dx;
        // The 20th of December 2026 is a Sunday.
        final apart = left('21') - left('20');
        Navigator.of(tester.element(dialog)).pop();
        await tester.pumpAndSettle();
        await tapAndSettle(tester, find.byType(CloseButton));
        return apart;
      }

      expect(await between(), isNegative);
      await readLedger(
        tester,
        store.identity.startWeeksOn(DateTime.sunday, testChange()),
      );
      await tester.pumpAndSettle();
      expect(await between(), isPositive);
    });
  }

  testWidgets('its last line is above the bar of the phone', (tester) async {
    const bar = FakeViewPadding(bottom: 48);
    await showApp(tester, ledger: fillLedger);
    tester.view
      ..padding = bar
      ..viewPadding = bar;
    await open(tester);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -9000));
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.byType(ListTile).last).dy,
      lessThanOrEqualTo(tester.view.physicalSize.height - 48),
    );
  });

  testWidgets('without an account there is no week to change', (tester) async {
    await showApp(tester, phone: tall);
    await open(tester);
    expect(find.text(first), findsNothing);
  });
}
