import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/series/upcoming_view.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

void main() {
  const tall = Size(412, 2400);

  Finder tile(String title) => find.byWidgetPredicate(
    (widget) => widget is LedgerTile && widget.title == title,
  );

  Future<Budget> read(WidgetTester tester, Store store, {Day? on}) =>
      readLedger(
        tester,
        store.budgets.watch(on: on ?? testDay, today: testDay).first,
      );

  Future<String> income(
    Store store,
    String payee,
    Day first, {
    Recurrence? recurrence,
  }) async {
    final accounts = await store.accounts.watch().first;
    return (await store.series.create(
      (
        kind: SeriesKind.income,
        name: null,
        categoryId: null,
        isAutopay: false,
        noticeDays: null,
        commitmentEndsOn: null,
        plannedEndOn: null,
        isReminderOn: true,
        leadDays: 3,
        isCountedOn: true,
        isEstimateCounted: true,
        isUseAsked: true,
      ),
      (
        first: first,
        recurrence: recurrence ?? Monthly(day: first.day),
        price: Money(231400, Currency.of('EUR')),
        accountId: accounts.first.id!,
        toAccountId: null,
        payee: payee,
        isAmountVariable: false,
        careful: null,
        isChargeUnknown: false,
        trial: null,
      ),
      testChange(),
    )).id;
  }

  /// The page of the budgets, of a ledger with these incomes.
  Future<Store> open(
    WidgetTester tester, {
    Future<void> Function(Store) ledger = fillBudget,
    Future<void> Function(Store)? incomes,
    List<Override> overrides = const [],
  }) async {
    final store = await showApp(
      tester,
      ledger: (store) async {
        await ledger(store);
        await incomes?.call(store);
      },
      phone: tall,
      overrides: overrides,
    );
    await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.speed));
    return store;
  }

  Future<void> choose(WidgetTester tester) async {
    await tapAndSettle(tester, tile('Périodes'));
    await tapAndSettle(tester, chip('De paie en paie'));
  }

  bool isChosen(WidgetTester tester, String name) =>
      tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, name)).selected;

  Finder button() => find.byType(FilledButton);
  bool canSave(WidgetTester tester) =>
      tester.widget<FilledButton>(button()).onPressed != null;

  testWidgets('without an income, one is added on the way', (tester) async {
    final store = await open(tester, ledger: fillLedger);
    await choose(tester);
    expect(says('aucun n’est noté'), findsOneWidget);
    expect(find.text('Premier jour'), findsNothing);
    expect(find.text('Indiquer un revenu'), findsOneWidget);
    expect(canSave(tester), isFalse);
    await tapAndSettle(tester, find.text('Ajouter un revenu'));
    expect(isChosen(tester, 'Revenu'), isTrue);
    await tester.enterText(find.byType(TextField).first, 'Atelier Moreau');
    await tapAndSettle(tester, find.text('Montant'));
    await answer(tester, '2314');
    await tapAndSettle(tester, find.text('Prochain versement'));
    await tapAndSettle(tester, find.text('28'));
    await tapAndSettle(tester, find.text('OK'));
    await save(tester);
    expect(find.text('Atelier Moreau\nChaque mois, le 28'), findsOneWidget);
    expect(says('chaque jour où ce revenu est attendu'), findsOneWidget);
    await save(tester);
    expect(
      find.descendant(
        of: tile('Périodes'),
        matching: find.text('De paie en paie'),
      ),
      findsOneWidget,
    );
    expect(
      (await read(tester, store)).period,
      Period(Day(2026, 11, 28), Day(2026, 12, 27)),
    );
    // What a limit is for.
    await tapAndSettle(tester, find.byIcon(Icons.add));
    expect(chip('Chaque période'), findsOneWidget);
    expect(says('De paie en paie. Les périodes se changent'), findsOneWidget);
  });

  testWidgets('with limits it begins on the next one, and another can be '
      'followed', (tester) async {
    final store = await open(
      tester,
      incomes: (store) async {
        await income(store, 'Atelier Moreau', Day(2026, 12, 28));
        await income(
          store,
          'Cours du soir',
          Day(2026, 12, 25),
          recurrence: Weekly(every: 2, weekdays: const [5]),
        );
        final over = await income(store, 'Ancien poste', Day(2026, 12, 9));
        await store.series.end(over, Day(2026, 12, 10), testChange());
      },
    );
    await choose(tester);
    expect(find.text('Commence le 28 déc.'), findsOneWidget);
    expect(says('au lieu de'), findsNothing);
    await tapAndSettle(tester, find.text('Revenu'));
    expect(find.text('Ancien poste'), findsNothing);
    await tapAndSettle(tester, find.text('Cours du soir'));
    expect(says('Cours du soir'), findsOneWidget);
    expect(find.text('Commence le 25 déc.'), findsOneWidget);
    // 14 of the 365 days.
    expect(says('138,00 € au lieu de 300,00 €'), findsOneWidget);
    await save(tester);
    expect(
      find.descendant(
        of: tile('Périodes'),
        matching: says('Dès le 25 déc. : de paie en paie'),
      ),
      findsOneWidget,
    );
    final then = await read(tester, store, on: Day(2026, 12, 30));
    expect(then.period, Period(Day(2026, 12, 25), Day(2027, 1, 7)));
    // It is the one chosen when the page opens again, and can be given up.
    await tapAndSettle(tester, tile('Périodes'));
    expect(isChosen(tester, 'De paie en paie'), isTrue);
    expect(says('Cours du soir'), findsOneWidget);
    expect(find.text('Prévu dès le 25 déc.'), findsOneWidget);
    await tapAndSettle(tester, find.text('Garder les périodes actuelles'));
    expect(isChosen(tester, 'Chaque mois'), isTrue);
    await save(tester);
    expect(
      (await read(tester, store, on: Day(2026, 12, 30))).period,
      Period(Day(2026, 12, 1), Day(2026, 12, 31)),
    );
  });

  testWidgets('an income of each quarter says so', (tester) async {
    await open(
      tester,
      incomes: (store) => income(
        store,
        'Loyers',
        Day(2027, 1, 15),
        recurrence: const Monthly(day: 15, every: 3),
      ),
    );
    await choose(tester);
    expect(says('ne revient pas chaque mois'), findsOneWidget);
    expect(find.text('Commence le 15 janv. 2027'), findsOneWidget);
  });

  testWidgets('a deleted income still begins the periods', (tester) async {
    final store = await open(
      tester,
      ledger: fillLedger,
      incomes: (store) async {
        final id = await income(store, 'Atelier Moreau', Day(2026, 12, 28));
        final of = (await store.series.watch(testDay).first).single;
        await store.budgets.chooseCycle(
          .payday(Paydays(incomeId: id, terms: of.series.terms)),
          testChange(),
        );
        await store.series.delete(id, testChange());
        await income(store, 'Cours du soir', Day(2026, 12, 25));
      },
    );
    await tapAndSettle(tester, tile('Périodes'));
    expect(says('Supprimé : ses dates continuent'), findsOneWidget);
    expect(canSave(tester), isTrue);
    await tapAndSettle(tester, find.text('Revenu'));
    await tapAndSettle(tester, find.text('Cours du soir'));
    expect(says('Cours du soir'), findsOneWidget);
    await save(tester);
    expect(
      (await read(tester, store)).period,
      Period(Day(2026, 11, 25), Day(2026, 12, 24)),
    );
  });

  testWidgets('the income that is followed comes back after another kind', (
    tester,
  ) async {
    late String chosen;
    final store = await open(
      tester,
      ledger: fillLedger,
      incomes: (store) async {
        await income(store, 'Cours du soir', Day(2026, 12, 25));
        chosen = await income(store, 'Atelier Moreau', Day(2026, 12, 28));
        final of = (await store.series.watch(testDay).first).firstWhere(
          (of) => of.id == chosen,
        );
        await store.budgets.chooseCycle(
          .payday(Paydays(incomeId: chosen, terms: of.series.terms)),
          testChange(),
        );
      },
    );
    await tapAndSettle(tester, tile('Périodes'));
    await tapAndSettle(tester, chip('Chaque mois'));
    await tapAndSettle(tester, chip('De paie en paie'));
    expect(says('Atelier Moreau'), findsOneWidget);
    await tapAndSettle(tester, find.byType(CloseButton));
    await tapAndSettle(tester, find.text('Quitter'));

    // It ends today, or is deleted: it is still the one that is followed.
    Future<void> comesBack(String words) async {
      await tapAndSettle(tester, tile('Périodes'));
      await tapAndSettle(tester, chip('Chaque mois'));
      await tapAndSettle(tester, chip('De paie en paie'));
      expect(says(words), findsOneWidget);
      await tapAndSettle(tester, find.text('Revenu'));
      await tapAndSettle(tester, find.text('Cours du soir'));
      await tapAndSettle(tester, find.text('Revenu'));
      await tapAndSettle(tester, says(words));
      expect(says(words), findsOneWidget);
      expect(canSave(tester), isTrue);
      await tapAndSettle(tester, find.byType(CloseButton));
      await tapAndSettle(tester, find.text('Quitter'));
    }

    await readLedger(tester, store.series.end(chosen, testDay, testChange()));
    await comesBack('Atelier Moreau');
    await readLedger(tester, store.series.delete(chosen, testChange()));
    await comesBack('Supprimé : ses dates continuent');
  });

  testWidgets('it is there again when months are to come', (tester) async {
    await open(
      tester,
      incomes: (store) async {
        await income(store, 'Cours du soir', Day(2026, 12, 25));
        final chosen = await income(store, 'Atelier Moreau', Day(2026, 12, 20));
        Future<void> goTo(BudgetCycle cycle, Change change) async =>
            await store.budgets.changeCycle(
              await store.budgets.planCycle(cycle, today: change.today),
              cycle,
              change,
            );
        final of = (await store.series.watch(testDay).first).firstWhere(
          (of) => of.id == chosen,
        );
        await goTo(
          .payday(Paydays(incomeId: chosen, terms: of.series.terms)),
          Change(
            at: DateTime.utc(2026, 12, 10, 12),
            today: Day(2026, 12, 10),
            newId: testChange().newId,
          ),
        );
        await goTo(const .monthly(), testChange());
      },
    );
    await tapAndSettle(tester, tile('Périodes'));
    await tapAndSettle(tester, chip('De paie en paie'));
    expect(says('Atelier Moreau'), findsOneWidget);
    expect(says('Cours du soir'), findsNothing);
  });

  testWidgets('one that does not come any more is not offered', (tester) async {
    await open(
      tester,
      ledger: fillLedger,
      incomes: (store) async {
        final old = await income(store, 'Ancien poste', Day(2026, 12, 20));
        // Nor does one with a day ahead that was skipped.
        await store.series.skip(old, Day(2027, 1, 20), testChange());
        await store.series.end(old, testDay, testChange());
        await income(
          store,
          'Prime',
          Day(2026, 12, 21),
          recurrence: const Once(),
        );
        await income(store, 'Atelier Moreau', Day(2026, 12, 28));
      },
    );
    await choose(tester);
    expect(says('Atelier Moreau'), findsOneWidget);
    await tapAndSettle(tester, find.text('Revenu'));
    expect(find.text('Ancien poste'), findsNothing);
    expect(find.text('Prime'), findsNothing);
    // One more can be said here.
    expect(find.text('Ajouter un revenu'), findsOneWidget);
  });

  testWidgets('the form of the income tells what moves with it', (
    tester,
  ) async {
    await open(
      tester,
      ledger: fillLedger,
      incomes: (store) async {
        final id = await income(store, 'Atelier Moreau', Day(2026, 12, 28));
        await income(store, 'Cours du soir', Day(2026, 12, 25));
        final of = (await store.series.watch(testDay).first).firstWhere(
          (of) => of.id == id,
        );
        await store.budgets.chooseCycle(
          .payday(Paydays(incomeId: id, terms: of.series.terms)),
          testChange(),
        );
      },
    );
    await tapAndSettle(tester, find.byType(BackButton));
    Future<void> edit(String name) async {
      await tapAndSettle(tester, find.widgetWithText(SeriesTile, name));
      await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    }

    await edit('Atelier Moreau');
    expect(
      find.text('Les périodes du budget suivent ce revenu.'),
      findsOneWidget,
    );
    await tapAndSettle(tester, chip('Une semaine sur deux'));
    expect(says('changent de durée'), findsOneWidget);
    await tapAndSettle(tester, chip('Tous les 3 mois'));
    expect(says('changent de durée'), findsNothing);
    await tapAndSettle(tester, chip('Chaque mois'));
    await tapAndSettle(tester, find.byType(CloseButton));
    await tapAndSettle(tester, find.text('Quitter'));
    await tapAndSettle(tester, find.byType(BackButton));
    await edit('Cours du soir');
    expect(says('périodes du budget'), findsNothing);
  });

  testWidgets('incomes that cannot be read are not said to be none', (
    tester,
  ) async {
    await open(
      tester,
      ledger: fillLedger,
      overrides: [
        seriesProvider.overrideWith((ref) => Stream.error(StateError('gone'))),
      ],
    );
    await choose(tester);
    expect(says('aucun n’est noté'), findsNothing);
    expect(find.text('Ajouter un revenu'), findsNothing);
    expect(says('pas pu être lues'), findsOneWidget);
    expect(canSave(tester), isFalse);
  });

  testWidgets('an income that is to begin the periods says so too', (
    tester,
  ) async {
    final store = await open(
      tester,
      incomes: (store) => income(store, 'Atelier Moreau', Day(2026, 12, 28)),
    );
    await choose(tester);
    await save(tester);
    expect((await read(tester, store)).calendar.changes, hasLength(1));
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(
      tester,
      find.widgetWithText(SeriesTile, 'Atelier Moreau'),
    );
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    expect(
      find.text('Les périodes du budget suivent ce revenu.'),
      findsOneWidget,
    );
  });
}
