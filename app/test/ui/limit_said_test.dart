import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations_fr.dart';
import 'package:expense_manager/ui/budget/budget_screen.dart';
import 'package:expense_manager/ui/budget/limit_said.dart';
import 'package:expense_manager/ui/budget/limits_card.dart';
import 'package:expense_manager/ui/budget/past_screen.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// The whole page at once.
const _tall = Size(412, 4000);

/// What an expense says of its limits (`BUD-009`), and what the first page and
/// the budget say of what is over (`BUD-010`).
void main() {
  /// Everything that is written inside [finder], with spaces as typed.
  String said(WidgetTester tester, Finder finder) => tester
      .widgetList<Text>(
        find.descendant(of: finder, matching: find.byType(Text)),
      )
      .map((text) => text.data ?? '')
      .join(' | ')
      .replaceAll(RegExp('[\u00a0\u202f]'), ' ');

  Future<Store> addAt(
    WidgetTester tester,
    String amount, {
    String category = 'Café',
    Future<void> Function(Store) ledger = fillBudget,
  }) async {
    final store = await showApp(tester, ledger: ledger, phone: _tall);
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    await type(tester, amount);
    await tapAndSettle(tester, chip(category));
    return store;
  }

  group('while an expense is written', () {
    testWidgets('one line follows each key', (tester) async {
      await addAt(tester, '2,4');
      // 26,50 of 30,00 are spent.
      expect(
        said(tester, find.byType(LimitSaidView)),
        'Café, décembre 2026 : il restera 1,10 €',
      );
      await type(tester, '5');
      expect(
        said(tester, find.byType(LimitSaidView)),
        'Café, décembre 2026 : il restera 1,05 €',
      );
    });

    /// The coffee of 24,00 €, and 10,00 € that came back for it [on] a day.
    Future<void> openRepaid(WidgetTester tester, {required Day on}) async {
      await showApp(
        tester,
        ledger: (store) async {
          await fillBudget(store);
          final eur = Currency.of('EUR');
          final found = await store.entries
              .watchFound(const EntryFilter(), limit: 99)
              .first;
          final coffee = found.entries.whereType<Payment>().singleWhere(
            (one) => one.amount.minor == -2400,
          );
          final [back] = await store.entries.save([
            Payment(
              accountId: coffee.accountId,
              day: on,
              amount: Money(1000, eur),
              splits: [
                Split(
                  amount: Money(1000, eur),
                  categoryId: coffee.splits.single.categoryId,
                ),
              ],
              payee: 'Rendu',
            ),
          ], testChange());
          await store.repayments.link(coffee.id!, back, testChange());
        },
        phone: _tall,
      );
      await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
      await tapAndSettle(tester, amount('-24,00 €'));
    }

    testWidgets('what came back counts once, linked or not', (tester) async {
      await openRepaid(tester, on: Day(2026, 12, 12));
      final line = find.byType(LimitSaidView);
      expect(said(tester, line), endsWith('il restera 13,50 €'));
      await tapAndSettle(
        tester,
        find.byTooltip(RegExp('^Ce n’est pas son remboursement')),
      );
      expect(said(tester, line), endsWith('il restera 13,50 €'));
    });

    testWidgets('what comes back later does not count yet', (tester) async {
      await openRepaid(tester, on: Day(2026, 12, 28));
      expect(
        said(tester, find.byType(LimitSaidView)),
        endsWith('il restera 3,50 €'),
      );
    });

    testWidgets('what goes over is a warning, and is heard', (tester) async {
      final semantics = tester.ensureSemantics();
      await addAt(tester, '10');
      final line = find.byType(LimitSaidView);
      expect(
        said(tester, line),
        'Café, décembre 2026 : 6,50 € au-dessus de la limite',
      );
      final icon = tester.widget<Icon>(
        find.descendant(of: line, matching: find.byType(Icon)),
      );
      expect(icon.icon, Icons.error_outline);
      expect(icon.color, Theme.of(tester.element(line)).colorScheme.error);
      expect(
        tester
            .getSemantics(says('au-dessus de la limite'))
            .flagsCollection
            .isLiveRegion,
        isTrue,
      );
      semantics.dispose();
    });

    testWidgets('the others that are over are counted', (tester) async {
      // Over by the month and by the year already.
      await addAt(tester, '10', ledger: _repairsAtTheTop, category: _repairs);
      expect(
        said(tester, find.byType(LimitSaidView)),
        contains(' | Une autre limite est dépassée'),
      );
    });

    testWidgets('an income, a category without a limit: nothing', (
      tester,
    ) async {
      await addAt(tester, '10', ledger: fillLedger);
      expect(said(tester, find.byType(LimitSaidView)), '');
    });
  });

  group('after the save', () {
    testWidgets('a limit that is crossed has a message of its own', (
      tester,
    ) async {
      final store = await addAt(tester, '10');
      final before = (await entries(tester, store)).length;
      await save(tester);
      expect(find.byType(EntryScreen), findsNothing);
      final bar = find.byType(SnackBar);
      expect(
        said(tester, bar),
        contains(
          'Enregistré · Café, décembre 2026 : 6,50 € au-dessus de la limite',
        ),
      );
      expect(
        tester.widget<SnackBar>(bar).backgroundColor,
        Theme.of(tester.element(bar)).colorScheme.errorContainer,
      );
      expect(await entries(tester, store), hasLength(before + 1));
      await tapAndSettle(tester, find.text('Annuler'));
      expect(await entries(tester, store), hasLength(before));
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('and the way to the budget', (tester) async {
      await addAt(tester, '10');
      await save(tester);
      await tapAndSettle(
        tester,
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.text('Voir le budget'),
        ),
      );
      expect(find.byType(BudgetScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('one that was over already is said in the usual message', (
      tester,
    ) async {
      await addAt(tester, '10');
      await save(tester);
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await type(tester, '1');
      await tapAndSettle(tester, chip('Café'));
      await save(tester);
      final bar = find.byType(SnackBar);
      expect(
        said(tester, bar),
        contains(
          'Enregistré · Café, décembre 2026 : 7,50 € au-dessus de la limite',
        ),
      );
      expect(tester.widget<SnackBar>(bar).backgroundColor, isNull);
      expect(find.text('Annuler'), findsOneWidget);
      expect(
        find.descendant(of: bar, matching: find.text('Voir le budget')),
        findsNothing,
      );
    });

    testWidgets('a second touch of the undo does nothing more', (tester) async {
      await showApp(tester, ledger: fillBudget, phone: _tall);
      var undone = 0;
      offerUndo(
        undoMessenger(tester.element(find.byType(LimitsCard))),
        AppLocalizationsFr(),
        done: (_) => 'Café',
        onUndo: () async => undone++,
        onSeeBudget: () {},
      );
      await tester.pumpAndSettle();
      final undo = find.text('Annuler');
      await tester.tap(undo);
      await tester.pump(const Duration(milliseconds: 20));
      expect(undo, findsOneWidget);
      await tester.tap(undo);
      await tester.pumpAndSettle();
      expect(undone, 1);
    });

    testWidgets('what is left is not said again', (tester) async {
      await addAt(tester, '2,4');
      await save(tester);
      expect(find.text('Enregistré'), findsOneWidget);
    });

    testWidgets('a correction that crosses says it, without an undo', (
      tester,
    ) async {
      await addAt(tester, '1');
      await save(tester);
      ScaffoldMessenger.of(tester.element(find.byType(LimitsCard)))
          .clearSnackBars();
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
      await tapAndSettle(tester, amount('-1,00 €'));
      for (var i = 0; i < 4; i++) {
        await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
      }
      await type(tester, '10');
      expect(
        said(tester, find.byType(LimitSaidView)),
        contains('6,50 € au-dessus de la limite'),
      );
      await save(tester);
      expect(
        said(tester, find.byType(SnackBar)),
        startsWith('Café, décembre 2026 : 6,50 € au-dessus'),
      );
      expect(find.text('Annuler'), findsNothing);
      expect(find.text('Voir le budget'), findsWidgets);
    });
  });

  group('the first page', () {
    testWidgets('has the limits that matter most, the worst first', (
      tester,
    ) async {
      await showApp(tester, ledger: fillBudget, phone: _tall);
      final card = said(tester, find.byType(LimitsCard));
      expect(card, startsWith('Limites à surveiller | Réparations | '));
      expect(card, contains('224,00 € au-dessus de la limite'));
      expect(card, contains('2026 · '));
      expect(card, contains('Café | Au rythme de ce mois, épuisée le 26 déc.'));
      expect(card, endsWith('Voir le budget'));

      await tapAndSettle(
        tester,
        find.descendant(
          of: find.byType(LimitsCard),
          matching: find.text('Café'),
        ),
      );
      expect(find.byType(LimitScreen), findsOneWidget);
    });

    testWidgets('has no card when all goes well', (tester) async {
      await showApp(tester, ledger: fillLedger, phone: _tall);
      expect(said(tester, find.byType(LimitsCard)), '');
      expect(find.text('Limites à surveiller'), findsNothing);
    });
  });

  group('the budget', () {
    Future<void> open(WidgetTester tester) async {
      await showApp(tester, ledger: fillBudget, phone: _tall);
      await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
      await tapAndSettle(tester, find.byIcon(Icons.speed));
    }

    testWidgets('adds up what is over, and says what is left beside', (
      tester,
    ) async {
      await open(tester);
      expect(says('224,00 € au-dessus des limites'), findsOneWidget);
      // 100,45 of the groceries and 3,50 of the coffee.
      expect(says('Reste 103,95 € dans les autres'), findsOneWidget);
    });

    testWidgets('does not call kept what nobody could count', (tester) async {
      await showApp(
        tester,
        phone: _tall,
        ledger: (store) async {
          await fillBudget(store);
          final eur = Currency.of('EUR');
          final food = (await store.categories.watch().first).firstWhere(
            (one) => one.nameKey == 'food.groceries',
          );
          final current = (await store.accounts.watch().first).firstWhere(
            (one) => one.name == 'Compte courant',
          );
          await store.entries.save([
            Payment(
              accountId: current.id!,
              day: Day(2026, 11, 20),
              amount: Money.zero(eur),
              splits: [Split(amount: Money.zero(eur), categoryId: food.id)],
              foreign: ForeignAmount(
                original: Money(-15000, Currency.of('XOF')),
                status: FxStatus.unconverted,
              ),
            ),
          ], testChange());
        },
      );
      await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
      await tapAndSettle(tester, find.byIcon(Icons.speed));
      await tapAndSettle(tester, find.text('Les périodes d’avant'));
      final page = said(tester, find.byType(PastBudgetsScreen));
      expect(page, contains('Une opération sans taux n’est pas comptée'));
      expect(page, contains('Limites tenues pour ce qui est compté'));
      expect(page, isNot(contains('Toutes les limites tenues')));
    });

    testWidgets('shows the periods before, and the limits of then', (
      tester,
    ) async {
      await open(tester);
      await tapAndSettle(tester, find.text('Les périodes d’avant'));
      final page = said(tester, find.byType(PastBudgetsScreen));
      expect(page, contains('Novembre 2026 | Toutes les limites tenues'));
      expect(page, contains('Dépensé 215,00 €, limite 250,00 €'));
      expect(page, isNot(contains('Décembre 2026')));
      // Only limits of the year ran then.
      expect(page, isNot(contains('Octobre 2026')));
      await tapAndSettle(tester, find.text('Courses'));
      expect(find.byType(LimitScreen), findsOneWidget);
      expect(find.text('Novembre 2026'), findsWidgets);
    });
  });
}

const _repairs = 'Réparations';

/// Repairs are used often enough for the form to offer them.
Future<void> _repairsAtTheTop(Store store) async {
  await fillBudget(store);
  final repairs = (await store.categories.watch().first).singleWhere(
    (category) => category.nameKey == 'housing.repairs',
  );
  final account = (await store.accounts.watch().first).singleWhere(
    (account) => account.name == 'Compte courant',
  );
  final eur = Currency.of('EUR');
  await store.entries.save([
    for (final day in [18, 19, 20, 21])
      Payment(
        accountId: account.id!,
        day: Day(2026, 12, day),
        amount: Money(-100, eur),
        splits: [Split(amount: Money(-100, eur), categoryId: repairs.id)],
        payee: 'Bricolage',
      ),
  ], testChange());
}
