import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ui/foresight/horizon_screen.dart';
import 'package:expense_manager/ui/month/year_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// What the month and the year may end with (`FOR-007`). Today is Tuesday 22
/// December 2026.
void main() {
  const tall = Size(412, 3000);
  final tiles = find.byType(EstimateTiles);

  Future<Store> open(
    WidgetTester tester, {
    Future<void> Function(Store) ledger = fillYear,
    DateTime Function()? clock,
  }) async {
    final store = await showApp(
      tester,
      phone: tall,
      ledger: ledger,
      clock: clock,
    );
    await tapAndSettle(tester, find.byIcon(Icons.bar_chart).first);
    return store;
  }

  testWidgets('of a month and a year that run are estimated, with a range', (
    tester,
  ) async {
    await open(tester);
    expect(linesOf(tester, tiles), [
      'Sur vos comptes fin décembre 2026',
      // 1 742,00 today, + 1 200,00 of pay, - 650,00 of rent, - nine days of a
      // week of 75,00, and of 90,00 or 60,00.
      'Estimation, entre 2 176,29 € et 2 214,86 €',
      '2 195,57 €',
      'Résultat de 2026 au rythme habituel',
      'Estimation, entre 976,29 € et 1 014,86 €',
      '+995,57 €',
      'Résultat de 2026 si les limites sont tenues',
      'Estimation, entre 953,41 € et 966,27 €',
      '+959,82 €',
    ]);
    await tapAndSettle(tester, says('fin décembre 2026'));
    expect(find.byType(HorizonScreen), findsOneWidget);
  });

  testWidgets('the usual pace opens what it is made of', (tester) async {
    await open(tester);
    await tapAndSettle(tester, says('au rythme habituel'));
    expect(linesOf(tester, find.byType(ListView)), [
      'Euro',
      'Au rythme habituel',
      'Résultat depuis le 1er août',
      startsWith('Dont dépenses occasionnelles : 148,00 €.'),
      '+542,00 €',
      'Revenus à venir',
      '+1 200,00 €',
      'Factures et abonnements à venir',
      '-650,00 €',
      'Dépenses habituelles',
      '9 jours, une semaine habituelle entre 60,00 € et 90,00 €',
      '-96,43 €',
      'Résultat au 31 déc.',
      'Estimation, entre 976,29 € et 1 014,86 €',
      '+995,57 €',
      'Revenu possible, non compté',
      'Cours particuliers',
      '2 dates d’ici la fin de l’année',
      '+50,00 €',
      'Taux manquant, non compté',
      'Chalet Morel',
      '1 date d’ici la fin de l’année',
      '-40,00 CHF',
      'L’estimation change à chaque opération et à chaque facture.',
    ]);
    await tapAndSettle(tester, find.text('Cours particuliers'));
    expect(says('Jeudi 24 décembre'), findsOneWidget);
  });

  testWidgets('an entry of a later day without a rate is said', (tester) async {
    await open(
      tester,
      ledger: (store) async {
        await fillYear(store);
        await store.entries.save([
          Payment(
            accountId: (await store.accounts.watch().first).single.id!,
            day: Day(2026, 12, 28),
            amount: Money.zero(Currency.of('EUR')),
            splits: [Split(amount: Money.zero(Currency.of('EUR')))],
            foreign: ForeignAmount(
              original: Money(-90000, Currency.of('XOF')),
              status: FxStatus.unconverted,
            ),
          ),
        ], testChange());
      },
    );
    await tapAndSettle(tester, says('au rythme habituel'));
    expect(
      linesOf(tester, find.byType(ListView)),
      containsAllInOrder([
        '+542,00 €',
        'Déjà noté pour les jours à venir',
        'Une opération sans taux n’est pas comptée',
        '0,00 €',
        '+995,57 €',
      ]),
    );
  });

  testWidgets('kept limits take the place of what is usual', (tester) async {
    await open(tester);
    await tapAndSettle(tester, says('si les limites'));
    expect(
      linesOf(tester, find.byType(ListView)),
      containsAllInOrder([
        'Si les limites sont tenues',
        '+542,00 €',
        '+1 200,00 €',
        '-650,00 €',
        'Limites, dépensées en entier',
        // 260,00 less the 159,98 of December.
        '-100,02 €',
        'Dépenses habituelles des autres catégories',
        '-32,16 €',
        'Résultat au 31 déc.',
        'Estimation, entre 953,41 € et 966,27 €',
        '+959,82 €',
      ]),
    );
  });

  testWidgets('without a limit there is no second figure', (tester) async {
    await open(tester, ledger: (store) => fillYear(store, isLimited: false));
    expect(says('au rythme habituel'), findsOneWidget);
    expect(says('si les limites'), findsNothing);
  });

  testWidgets('a limit deleted while its page is open says so', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, says('si les limites'));
    await tester.runAsync(() async {
      final groceries = (await store.categories.watch().first).singleWhere(
        (one) => one.nameKey == 'food.groceries',
      );
      await store.budgets.end(
        (
          categoryId: groceries.id!,
          currency: Currency.of('EUR'),
          span: LimitSpan.period,
        ),
        from: Day(2026, 12, 1),
        change: testChange(),
      );
    });
    await letLedgerWork(tester);
    expect(find.text(_gone), findsOneWidget);
  });

  testWidgets('too young a ledger says how far it is, without an amount', (
    tester,
  ) async {
    await open(tester, ledger: fillAhead);
    expect(
      linesOf(tester, tiles).skipWhile((one) => one != 'Résultat de 2026'),
      ['Résultat de 2026', 'Estimé après 3 mois complets : 1 mois sur 3'],
    );
    expect(
      find.descendant(of: tiles, matching: find.byIcon(Icons.chevron_right)),
      findsNothing,
    );
  });

  testWidgets('without a usual week, the month is what is planned', (
    tester,
  ) async {
    await open(tester, ledger: fillMonths);
    final lines = linesOf(tester, tiles.first);
    expect(lines, contains('Estimation, avec seulement ce qui est prévu'));
    expect(
      lines.last,
      startsWith('L’application apprend vos dépenses habituelles : '),
    );
    expect(lines, isNot(contains(startsWith('Estimé après'))));
    // The dinars have written less than three whole months.
    expect(
      linesOf(tester, tiles.last),
      contains(startsWith('Estimé après 3 mois complets : ')),
    );
  });

  testWidgets('a month that is over is not estimated', (tester) async {
    await open(tester);
    await tapAndSettle(tester, find.byTooltip('Mois précédent'));
    expect(tiles, findsNothing);
  });

  testWidgets('on the last day there is no range, and what is late counts', (
    tester,
  ) async {
    await open(tester, clock: () => DateTime(2026, 12, 31, 20));
    expect(linesOf(tester, tiles), [
      'Sur vos comptes fin décembre 2026',
      // 1 742,00 less the rent of the 28th. The pay of the 29th is late: nobody
      // knows when it comes.
      'Estimation',
      '1 092,00 €',
      'Résultat de 2026 au rythme habituel',
      'Estimation',
      '-108,00 €',
      'Résultat de 2026 si les limites sont tenues',
      'Estimation',
      '-208,02 €',
    ]);
    await tapAndSettle(tester, says('au rythme habituel'));
    final lines = linesOf(tester, find.byType(ListView));
    expect(
      lines,
      containsAllInOrder([
        'Revenus à venir',
        'Aucun revenu compté d’ici la fin de l’année',
        'Attendu, pas encore arrivé, non compté',
        'Employeur',
        '1 date passée',
      ]),
    );
    expect(lines, isNot(contains('Dépenses habituelles')));
  });

  testWidgets('on the last day with nothing late it is what is there', (
    tester,
  ) async {
    await open(
      tester,
      ledger: fillMonths,
      clock: () => DateTime(2026, 12, 31, 20),
    );
    expect(linesOf(tester, tiles.first).take(2), [
      'Sur vos comptes fin décembre 2026',
      endsWith('€'),
    ]);
  });

  testWidgets('a month in which nothing was written yet has its own', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: fillYear,
      clock: () => DateTime(2027, 1, 2, 9),
    );
    await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
    await tapAndSettle(tester, find.text('Résultat de chaque mois'));
    expect(find.text('Rien pour l’instant en janvier 2027'), findsOneWidget);
    expect(find.text('Euro'), findsWidgets);
    expect(linesOf(tester, tiles), contains(contains('fin janvier 2027')));
    expect(
      linesOf(tester, tiles),
      contains('Résultat de 2027 au rythme habituel'),
    );
  });
}

const _gone = 'L’application n’en sait plus assez pour estimer ce résultat';
