import 'package:engines/engines.dart' show Currency, Day, Money, Payment;
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/month_grid.dart';
import 'package:expense_manager/ui/entry/to_confirm_screen.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// The whole page at once.
const _tall = Size(412, 3000);

/// The transactions seen as a calendar (`FOR-008`).
void main() {
  Future<Store> open(
    WidgetTester tester, {
    Future<void> Function(Store) ledger = fillSeries,
    TestLanguage language = TestLanguage.french,
  }) async {
    final store = await showApp(
      tester,
      ledger: ledger,
      phone: _tall,
      language: language,
    );
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.calendar_month_outlined));
    return store;
  }

  /// The cell of the day whose number is [day].
  Finder cell(int day) => find.descendant(
    of: find.byType(MonthGrid),
    matching: find.ancestor(
      of: find.text('$day'),
      matching: find.byType(InkWell),
    ),
  );

  /// What is written in it.
  List<String> inCell(WidgetTester tester, int day) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(of: cell(day), matching: find.byType(Text)),
    ))
      text.data!,
  ];

  /// What a screen reader says of it, with ordinary spaces.
  String said(WidgetTester tester, int day) => tester
      .getSemantics(cell(day))
      .label
      .replaceAll(RegExp('[\u00a0\u202f]'), ' ');

  /// The amount beside [title] under the calendar.
  String? figure(WidgetTester tester, String title) {
    final tile = find.widgetWithText(LedgerTile, title);
    return tile.evaluate().isEmpty
        ? null
        : linesOf(tester, tile).last.replaceAll(RegExp('[\u00a0\u202f]'), ' ');
  }

  testWidgets('the list comes first, and what was chosen is kept', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillSeries, phone: _tall);
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    expect(find.byType(MonthGrid), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    await tapAndSettle(tester, find.text('Calendrier'));
    expect(find.byType(MonthGrid), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    final kept = await readLedger(tester, store.settings.watchAll().first);
    expect(kept[SettingKey.transactionsCalendar], 'yes');
    await tapAndSettle(tester, find.text('Liste'));
    expect(find.byType(MonthGrid), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('each day has what it cost and what is planned, never added', (
    tester,
  ) async {
    await open(tester);
    expect(inCell(tester, 3), ['3', '-750']);
    expect(inCell(tester, 4), ['4']);
    expect(inCell(tester, 18), ['18', '+2\u202f314']);
    expect(inCell(tester, 23), ['23', '-85']);
    // Paid today, and a late bill that is still to pay.
    expect(inCell(tester, 22), ['22', '-35', '-13']);
    expect(said(tester, 3), 'Jeudi 3 décembre, sorties 750,00 €');
    expect(said(tester, 4), 'Vendredi 4 décembre, rien');
    expect(said(tester, 23), contains('à payer 85,00 €'));
    expect(
      said(tester, 22),
      allOf(contains('sorties 34,65 €'), contains('à payer 12,99 €')),
    );
    // The second figure of today is told apart by its letters alone.
    expect(says('En italique : prévu'), findsOneWidget);
    // Dinars, that are not in the figures in euros.
    expect(said(tester, 26), 'Samedi 26 décembre, et autre chose');
  });

  testWidgets('the month says apart what was paid and what is to pay', (
    tester,
  ) async {
    await open(tester);
    expect(figure(tester, 'Entrées'), '2 314,00 €');
    expect(figure(tester, 'Encore attendu'), '2 314,00 €');
    expect(figure(tester, 'Encore à payer'), '97,99 €');
    // No total of the list under them: it would say it twice.
    expect(find.byType(FoundSummary), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(FoundSummary),
        matching: find.textContaining('€'),
      ),
      findsNothing,
    );
  });

  testWidgets('a day that is touched shows its entries, and gives the month '
      'back', (tester) async {
    await open(tester);
    expect(says('Le Marché du coin'), findsOneWidget);
    await tapAndSettle(tester, cell(3));
    expect(says('Agence des Lilas'), findsOneWidget);
    expect(says('Le Marché du coin'), findsNothing);
    expect(figure(tester, 'Sorties'), isNull);
    expect(tester.getSemantics(cell(3)), isSemantics(isSelected: true));
    await tapAndSettle(tester, cell(4));
    expect(says('Rien n’est noté ce jour-là'), findsOneWidget);
    await tapAndSettle(tester, cell(4));
    expect(says('Le Marché du coin'), findsOneWidget);
    expect(figure(tester, 'Sorties'), isNotNull);
  });

  testWidgets('a coming day shows what is planned, and what may be left', (
    tester,
  ) async {
    await open(tester);
    await tapAndSettle(tester, cell(23));
    expect(says('Énergie du Port'), findsOneWidget);
    expect(find.textContaining('en fin de journée'), findsOneWidget);
    expect(says('Rien n’est noté ce jour-là'), findsNothing);
    await tapAndSettle(tester, cell(24));
    expect(says('Rien de prévu ce jour-là'), findsOneWidget);
    expect(says('Rien n’est noté ce jour-là'), findsNothing);
  });

  testWidgets('an expense can be added on the day that is touched', (
    tester,
  ) async {
    final store = await open(tester);
    await tapAndSettle(tester, cell(4));
    await tapAndSettle(tester, find.text('Ajouter une dépense ce jour-là'));
    await type(tester, '12');
    await save(tester);
    final all = await entries(tester, store);
    expect(
      [
        for (final one in all.whereType<Payment>())
          if (one.day == Day(2026, 12, 4)) one.amount,
      ],
      [Money(-1200, Currency.of('EUR'))],
    );
    expect(inCell(tester, 4), ['4', '-12']);
  });

  testWidgets('one currency at a time, the one of the user first', (
    tester,
  ) async {
    await open(tester, ledger: fillLedger);
    expect(tester.widget<ChoiceChip>(_chip('Euro')).selected, isTrue);
    expect(inCell(tester, 19), ['19']);
    expect(inCell(tester, 20), ['20']);
    expect(said(tester, 20), contains('autre chose'));
    await tapAndSettle(tester, find.text('Dinar tunisien'));
    expect(inCell(tester, 20), ['20', '-39']);
    expect(inCell(tester, 21), ['21']);
    expect(find.textContaining('dinar tunisien'), findsOneWidget);
    expect(said(tester, 20), contains('sorties 38,750'));
  });

  testWidgets('goes back without an end, and on as far as what is known', (
    tester,
  ) async {
    await open(tester, ledger: fillAhead);
    await tapAndSettle(tester, find.byTooltip('Mois suivant'));
    expect(inCell(tester, 3), ['3', '-410']);
    expect(inCell(tester, 15), ['15', '+840']);
    // One that may be paid is no figure: the day has a mark.
    expect(inCell(tester, 24), ['24']);
    expect(said(tester, 24), contains('autre chose'));
    expect(figure(tester, 'Sorties'), isNull);
    expect(find.textContaining('connu jusqu’au'), findsNothing);
    await tapAndSettle(tester, find.byTooltip('Mois suivant'));
    expect(
      says('Ce qui est prévu est connu jusqu’au 5 févr. 2027.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Mois suivant'), findsNothing);
    for (var at = 0; at < 4; at++) {
      await tapAndSettle(tester, find.byTooltip('Mois précédent'));
    }
    expect(find.text('Octobre 2026'), findsOneWidget);
    expect(inCell(tester, 19), hasLength(2));
  });

  testWidgets('what waits for a word is told there too', (tester) async {
    await open(tester, ledger: fillGuesses);
    await tapAndSettle(tester, find.text('6 catégories à confirmer'));
    expect(find.byType(ToConfirmScreen), findsOneWidget);
  });

  testWidgets('no amount is seen or said when they are hidden', (tester) async {
    await open(
      tester,
      ledger: (store) async {
        await fillSeries(store);
        await store.settings.write(.amountsHidden, 'yes', now: testNow);
      },
    );
    for (final day in [3, 18, 22, 23]) {
      expect(inCell(tester, day), ['$day', '•••']);
      expect(said(tester, day), isNot(matches('[0-9]{2},[0-9]{2}')));
    }
    expect(inCell(tester, 4), ['4']);
  });

  // 7 December 2026 is a Monday, and the 13th a Sunday.
  for (final (weekday, first, last) in [(1, 7, 13), (7, 6, 12), (6, 5, 11)]) {
    testWidgets('its weeks begin on day $weekday when the user says so', (
      tester,
    ) async {
      await open(
        tester,
        ledger: (store) async {
          await fillSeries(store);
          await store.identity.startWeeksOn(weekday, testChange());
        },
      );
      final at = tester.getTopLeft(cell(first));
      expect(at.dx, lessThan(20));
      expect(tester.getTopLeft(cell(last)).dy, at.dy);
      expect(tester.getTopLeft(cell(last + 1)).dx, at.dx);
      // The letter above it is that of its day.
      expect(
        tester
            .widgetList<Text>(
              find.descendant(
                of: find.byType(MonthGrid),
                matching: find.byType(Text),
              ),
            )
            .first
            .data,
        const {1: 'L', 6: 'S', 7: 'D'}[weekday],
      );
    });
  }

  testWidgets('a month that holds nothing says so', (tester) async {
    await open(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.byTooltip('Mois précédent'));
    expect(inCell(tester, 22), ['22']);
    expect(says('En italique : prévu'), findsNothing);
    expect(says('novembre 2026'), findsOneWidget);
    await tapAndSettle(tester, cell(22));
    expect(says('Rien n’est noté ce jour-là'), findsOneWidget);
  });

  group('an amount in whole units', () {
    final (eur, tnd, jpy) = (
      Currency.of('EUR'),
      Currency.of('TND'),
      Currency.of('JPY'),
    );
    for (final (amount, isIn, shown) in [
      (Money(2649, eur), false, '-26'),
      (Money(2650, eur), false, '-27'),
      (Money(99, eur), false, '-<1'),
      (Money(1, tnd), true, '+<1'),
      (Money(231400, eur), true, '+2\u202f314'),
      (Money(1500, tnd), false, '-2'),
      (Money(80, jpy), false, '-80'),
      // More came back than went out.
      (Money(-500, eur), false, '+5'),
      (Money(-500, eur), true, '-5'),
    ]) {
      test('$amount is $shown', () {
        expect(wholeUnits(amount, 'fr', isIn: isIn), shown);
      });
    }
  });
}

Finder _chip(String text) => find.widgetWithText(ChoiceChip, text);
