import 'dart:async';
import 'dart:ui' show SemanticsAction;

import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations_fr.dart';
import 'package:expense_manager/ledger/budgets.dart';
import 'package:expense_manager/ui/budget/budget_screen.dart';
import 'package:expense_manager/ui/budget/limit_form.dart';
import 'package:expense_manager/ui/budget/limit_view.dart';
import 'package:expense_manager/ui/categories/merge_limits.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

extension on Budget {
  /// The groceries of the period.
  BudgetLine get groceries => lines.singleWhere(
    (line) => line.limits.all.last.carry == CarryOver.carrySurplus,
  );
}

/// The whole page at once.
const _tall = Size(412, 4000);

/// The budget as the user meets it (`SCR-013`).
void main() {
  Future<Store> open(
    WidgetTester tester, {
    Future<void> Function(Store) ledger = fillBudget,
    DateTime Function()? clock,
  }) async {
    final store = await showApp(
      tester,
      ledger: ledger,
      phone: _tall,
      clock: clock,
    );
    await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.speed));
    return store;
  }

  /// The [nth] limit that says [name].
  Finder limit(String name, {int nth = 0}) => find
      .ancestor(of: find.text(name), matching: find.byType(LimitView))
      .at(nth);

  /// Everything a limit says, with spaces as they are typed.
  String said(WidgetTester tester, Finder limit) => tester
      .widgetList<Text>(find.descendant(of: limit, matching: find.byType(Text)))
      .map((text) => text.data ?? '')
      .join(' | ')
      .replaceAll(RegExp('[\u00a0\u202f]'), ' ');

  Future<Budget> read(WidgetTester tester, Store store, {Day? on}) =>
      readLedger(
        tester,
        store.budgets.watch(on: on ?? testDay, today: testDay).first,
      );

  Finder tile(String title) => find.byWidgetPredicate(
    (widget) => widget is LedgerTile && widget.title == title,
  );

  testWidgets('each limit says what is left, and where it is going', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Décembre 2026'), findsOneWidget);
    // 300,00 and 35,00 from November, less 140,00, 62,40 and 32,15.
    final groceries = said(tester, limit('Courses'));
    expect(groceries, contains('Reste 100,45 €'));
    expect(groceries, contains('Dépensé 234,55 €, limite 300,00 €'));
    expect(groceries, contains('Reporté d’avant : 35,00 €'));
    expect(groceries, contains('Dans le rythme'));
    final over = find.byIcon(Icons.error_outline).first;
    expect(
      tester.widget<Icon>(over).color,
      Theme.of(tester.element(over)).colorScheme.error,
    );
    final coffee = said(tester, limit('Café'));
    expect(coffee, contains('Au rythme de ce mois, épuisée le 26 déc.'));
    final repairs = said(tester, limit('Réparations'));
    expect(repairs, contains('224,00 € de trop'));
    expect(repairs, contains('Limite dépassée'));
  });

  // Said only of a limit that has such a day.
  testWidgets('eng_017_v_1', (tester) async {
    final store = await open(tester);
    final names = {
      for (final one in await readLedger(
        tester,
        store.categories.watch().first,
      ))
        one.id: one.nameKey,
    };
    final short = {
      for (final line in (await read(tester, store)).lines)
        if (line.key.currency.code == 'EUR' && line.key.span == .period)
          names[line.key.categoryId]: line.state.pace.state,
    };
    expect(short, {
      'food.groceries': PaceState.onTrack,
      'food.coffee': PaceState.runsOut,
      'housing.repairs': PaceState.over,
    });
    for (final (name, hasDay) in [
      ('Courses', false), ('Café', true), ('Réparations', false), //
    ]) {
      expect(
        said(tester, limit(name)),
        hasDay ? contains('épuisée le') : isNot(contains('épuisée')),
        reason: name,
      );
    }
  });

  testWidgets('the year is beside, and dinars stay dinars', (tester) async {
    await open(tester);
    expect(find.text('Limites de l’année 2026'), findsOneWidget);
    expect(said(tester, limit('Réparations', nth: 1)), contains('de trop'));
    expect(said(tester, limit('Restaurants')), contains('38,750'));
    expect(find.text('Euro'), findsOneWidget);
    expect(find.text('Dinar tunisien'), findsOneWidget);
  });

  testWidgets('the plan tab says that a limit is exceeded', (tester) async {
    await showApp(tester, ledger: fillBudget, phone: _tall);
    await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
    expect(find.text('2 limites sont dépassées'), findsOneWidget);
  });

  testWidgets('without the occasional expenses, and how much that leaves', (
    tester,
  ) async {
    await open(tester);
    await tapAndSettle(tester, find.text('Sans l’occasionnel'));
    final repairs = said(tester, limit('Réparations'));
    expect(repairs, contains('Reste 76,00 €'));
    expect(repairs, contains('laissées de côté : 300,00 €'));
    // The page of the limit is seen the same way.
    await tapAndSettle(tester, limit('Réparations'));
    expect(says('Reste 76,00 €'), findsOneWidget);
    expect(find.byType(EntryTile), findsOneWidget);
  });

  testWidgets('what was carried says that it leaves some out', (tester) async {
    await open(
      tester,
      ledger: (store) async {
        await fillBudget(store);
        final accounts = await store.accounts.watch().first;
        final categories = await store.categories.watch().first;
        final eur = Currency.of('EUR');
        await store.entries.save([
          Payment(
            accountId: accounts
                .singleWhere((one) => one.name == 'Compte courant')
                .id!,
            day: Day(2026, 11, 20),
            amount: Money(-2000, eur),
            splits: [
              Split(
                amount: Money(-2000, eur),
                categoryId: categories
                    .singleWhere((one) => one.nameKey == 'food.groceries')
                    .id,
              ),
            ],
            isOccasional: true,
          ),
        ], testChange());
      },
    );
    expect(said(tester, limit('Courses')), contains('Reporté d’avant : 15,00'));
    await tapAndSettle(tester, find.text('Sans l’occasionnel'));
    expect(
      said(tester, limit('Courses')),
      allOf(
        contains('Reporté d’avant : 35,00 €'),
        contains('Report calculé sans 20,00 € de dépenses occasionnelles'),
      ),
    );
  });

  testWidgets('without an occasional expense nothing is asked about them', (
    tester,
  ) async {
    await open(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        final categories = await store.categories.watch().first;
        await store.budgets.save(
          (
            categoryId: categories
                .singleWhere((one) => one.nameKey == 'food.groceries')
                .id!,
            currency: Currency.of('EUR'),
            span: LimitSpan.period,
          ),
          amount: Money(20000, Currency.of('EUR')),
          from: Day(2026, 12, 1),
          change: testChange(),
        );
      },
    );
    expect(find.byType(LimitView), findsOneWidget);
    expect(find.byType(SwitchListTile), findsNothing);
    // It is the first period with a limit.
    expect(find.byTooltip('Période précédente'), findsNothing);
  });

  testWidgets('the settings choose how the budget starts', (tester) async {
    await showApp(tester, ledger: fillBudget, phone: _tall);
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await tapAndSettle(tester, find.text('Les laisser hors des budgets'));
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
    expect(says('dépassée'), findsNothing);
    await tapAndSettle(tester, find.byIcon(Icons.speed));
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile).first).value,
      isTrue,
    );
    expect(said(tester, limit('Réparations')), contains('Reste 76,00 €'));
  });

  testWidgets('a limit opens the expenses it counts', (tester) async {
    await open(tester);
    await tapAndSettle(tester, limit('Courses'));
    expect(find.byType(LimitScreen), findsOneWidget);
    expect(find.byType(EntryTile), findsNWidgets(3));
    expect(said(tester, find.byType(LimitView)), contains('Reste 100,45 €'));
  });

  testWidgets('a month that is over is told, and cannot be changed', (
    tester,
  ) async {
    await open(tester);
    await tapAndSettle(tester, find.byTooltip('Période précédente'));
    expect(find.text('Novembre 2026'), findsOneWidget);
    final november = said(tester, limit('Courses'));
    expect(november, contains('Dépensé 215,00 €, limite 250,00 €'));
    expect(november, contains('Limite tenue'));
    expect(november, isNot(contains('À partir du')));
    expect(find.text('Plus tard'), findsNothing);
    await tapAndSettle(tester, limit('Courses'));
    expect(find.byType(EntryTile), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, find.byTooltip('Période suivante'));
    expect(find.text('Décembre 2026'), findsOneWidget);
    expect(find.byTooltip('Période suivante'), findsNothing);
  });

  testWidgets('both currencies are seen in one, at a rate that is told', (
    tester,
  ) async {
    final store = await open(tester);
    await tapAndSettle(tester, find.text('Limites de la période en euro'));
    // The mean of the days so far: 0,375 € for a dinar.
    expect(says('1 € = 2,6667 TND'), findsOneWidget);
    expect(says('moyenne de la période, Banque centrale'), findsOneWidget);
    final joint = find.byType(JointView);
    expect(joint, findsNWidgets(4));
    Finder together(String name) =>
        find.ancestor(of: find.text(name), matching: joint);
    expect(
      said(tester, together('Restaurants')),
      contains('Dépensé 14,53 €, limite 75,00 €'),
    );
    // What is over in its own currency is over whatever the rate.
    expect(said(tester, together('Réparations')), contains('Limite dépassée'));
    // The year stays as it is.
    expect(find.byType(LimitView), findsNWidgets(2));

    await tapAndSettle(tester, find.text('Choisir un taux'));
    await tester.enterText(find.byType(TextField), '4');
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('OK'));
    expect(says('1 € = 4,0000 TND (votre taux)'), findsOneWidget);
    expect(
      said(tester, together('Restaurants')),
      contains('Dépensé 9,69 €, limite 50,00 €'),
    );
    expect(said(tester, together('Réparations')), contains('Limite dépassée'));
    expect((await read(tester, store)).lines, hasLength(6));
    await tapAndSettle(tester, find.text('Revenir à la moyenne'));
    expect(says('1 € = 2,6667 TND'), findsOneWidget);
  });

  testWidgets('of two currencies, the one that is over is named', (
    tester,
  ) async {
    await open(
      tester,
      ledger: (store) async {
        await fillBudget(store);
        final categories = await store.categories.watch().first;
        // Next to it, a limit in dinars that is far from spent.
        await store.budgets.save(
          (
            categoryId: categories
                .singleWhere((one) => one.nameKey == 'housing.repairs')
                .id!,
            currency: Currency.of('TND'),
            span: LimitSpan.period,
          ),
          amount: Money(5000000, Currency.of('TND')),
          from: Day(2026, 12, 1),
          change: testChange(),
        );
      },
    );
    await tapAndSettle(tester, find.text('Limites de la période en euro'));
    final repairs = said(
      tester,
      find.ancestor(
        of: find.text('Réparations'),
        matching: find.byType(JointView),
      ),
    );
    // Over in euros, although much is left once the two are together.
    expect(repairs, contains('Reste'));
    expect(repairs, contains('En euro : Limite dépassée'));
    expect(repairs, isNot(contains('En dinar')));
  });

  testWidgets('seen in one currency, a limit says what it leaves out', (
    tester,
  ) async {
    await open(tester);
    await tapAndSettle(tester, find.text('Limites de la période en euro'));
    await tapAndSettle(tester, find.text('Sans l’occasionnel'));
    final joint = find.byType(JointView);
    final repairs = said(
      tester,
      find.ancestor(of: find.text('Réparations'), matching: joint),
    );
    expect(repairs, contains('Reste 76,00 €'));
    expect(repairs, contains('laissées de côté : 300,00 €'));
  });

  testWidgets('one currency at a time can have the rate of the user', (
    tester,
  ) async {
    await open(
      tester,
      ledger: (store) async {
        await fillBudget(store);
        final categories = await store.categories.watch().first;
        final usd = Currency.of('USD');
        await store.budgets.save(
          (
            categoryId: categories
                .singleWhere((one) => one.nameKey == 'food.groceries')
                .id!,
            currency: usd,
            span: LimitSpan.period,
          ),
          amount: Money(5000, usd),
          from: Day(2026, 12, 1),
          change: testChange(),
        );
      },
    );
    await tapAndSettle(tester, find.text('Limites de la période en euro'));
    expect(says('Une seule devise peut avoir votre taux'), findsNothing);
    await tapAndSettle(tester, find.text('Choisir un taux').first);
    await tester.enterText(find.byType(TextField), '4');
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('OK'));
    expect(says('Une seule devise peut avoir votre taux'), findsOneWidget);
  });

  testWidgets('a rate converts as it was typed, not turned round', (
    tester,
  ) async {
    final store = await open(tester);
    await tapAndSettle(tester, find.text('Limites de la période en euro'));
    await tapAndSettle(tester, find.text('Choisir un taux').first);
    await tester.enterText(find.byType(TextField), '3,4');
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('OK'));
    final eur = Currency.of('EUR');
    final budget = await tester.runAsync(
      () => store.budgets.watch(on: testDay, today: testDay, into: eur).first,
    );
    // Exactly half a cent: of 1 ÷ 3,4 cut short, it would be more.
    expect(
      budget!.together!.rates['TND']!.rate.apply(
        Money(17, Currency.of('TND')),
        eur,
      ),
      Money(0, eur),
    );
  });

  testWidgets('a month with one currency has nothing to put together', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Limites de la période en euro'));
    // The page stays while the figures come.
    await tester.pump();
    expect(find.text('Limites de la période en euro'), findsOneWidget);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.byTooltip('Période précédente'));
    expect(find.text('Novembre 2026'), findsOneWidget);
    expect(find.text('Limites de la période en euro'), findsNothing);
    expect(find.byType(JointView), findsNothing);
    expect(said(tester, limit('Courses')), contains('Limite tenue'));
    await tapAndSettle(tester, find.byTooltip('Période suivante'));
    expect(find.byType(JointView), findsNWidgets(4));
  });

  testWidgets('a currency without a rate is said to be left out', (
    tester,
  ) async {
    await open(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        final categories = await store.categories.watch().first;
        for (final (key, code) in [
          ('food.restaurants', 'TND'),
          ('food.groceries', 'EUR'),
        ]) {
          await store.budgets.save(
            (
              categoryId: categories
                  .singleWhere((one) => one.nameKey == key)
                  .id!,
              currency: Currency.of(code),
              span: LimitSpan.period,
            ),
            amount: Money(200000, Currency.of(code)),
            from: Day(2026, 12, 1),
            change: testChange(),
          );
        }
      },
    );
    await tapAndSettle(tester, find.text('Limites de la période en euro'));
    expect(
      find.text(
        'Aucun taux connu : les limites en dinar tunisien ne sont pas '
        'comptées.',
      ),
      findsOneWidget,
    );
    expect(find.byType(JointView), findsOneWidget);
  });

  testWidgets('without a limit, what costs the most is one touch away', (
    tester,
  ) async {
    final store = await open(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        final accounts = await store.accounts.watch().first;
        final categories = await store.categories.watch().first;
        await store.entries.save([
          for (final (key, minor) in [
            ('food.groceries', -41200),
            ('transport', -9000),
          ])
            Payment(
              accountId: accounts.first.id!,
              day: Day(2026, 11, 12),
              amount: Money(minor, Currency.of('EUR')),
              splits: [
                Split(
                  amount: Money(minor, Currency.of('EUR')),
                  categoryId: categories
                      .singleWhere((one) => one.nameKey == key)
                      .id,
                ),
              ],
            ),
        ], testChange());
      },
    );
    expect(
      find.text('Fixez une limite à une catégorie, pour commencer.'),
      findsOneWidget,
    );
    await tapAndSettle(tester, tile('Courses'));
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Indiquer un montant'),
          )
          .onPressed,
      isNull,
    );
    await tapAndSettle(tester, find.text('Montant'));
    await type(tester, '400');
    await tapAndSettle(tester, find.text('OK'));
    await save(tester);
    final line = (await read(tester, store)).lines.single;
    expect(line.state.limit, Money(40000, Currency.of('EUR')));
    expect(line.limits.all.single.from, Day(2026, 12, 1));
    expect(said(tester, limit('Courses')), contains('limite 400,00 €'));
  });

  testWidgets('a new amount starts where the user says', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, limit('Courses'));
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    await tapAndSettle(tester, find.text('Janvier 2027'));
    await tapAndSettle(tester, find.text('Montant'));
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byIcon(Icons.backspace_outlined));
      await tester.pump();
    }
    await type(tester, '275');
    await tapAndSettle(tester, find.text('OK'));
    await save(tester);
    expect(
      said(tester, find.byType(LimitView).last),
      allOf(
        contains('limite 300,00 €'),
        contains('À partir du 1er janv. 2027 : 275,00 €'),
      ),
    );
    final limits = (await read(tester, store)).groceries.limits;
    expect(
      [for (final one in limits.all) one.amount!.minor],
      [25000, 30000, 27500],
    );

    // Another choice for December leaves the amount of January alone.
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    await tapAndSettle(tester, find.text('La suivante repart de zéro'));
    expect(says('Remplace aussi'), findsNothing);
    await save(tester);
    List<int> amounts(Budget budget) => [
      for (final one
          in budget.lines
              .singleWhere((line) => line.limits.all.length == 3)
              .limits
              .all)
        one.amount!.minor,
    ];
    expect(amounts(await read(tester, store)), [25000, 30000, 27500]);

    // Another amount does not, and says so.
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    await tapAndSettle(tester, find.text('Montant'));
    await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
    await tapAndSettle(tester, find.text('OK'));
    expect(says('Remplace aussi ce qui était prévu ensuite'), findsOneWidget);
  });

  testWidgets('the form shows what is carried at the end of the month that is '
      'chosen', (tester) async {
    final store = await open(tester);
    final key = (await read(tester, store)).groceries.key;
    final money = Money(30000, Currency.of('EUR'));
    await tester.runAsync(() async {
      await store.budgets.save(
        key,
        from: Day(2026, 12, 1),
        amount: money,
        carry: .none,
        change: testChange(),
      );
      await store.budgets.save(
        key,
        from: Day(2027, 1, 1),
        carry: .carryBoth,
        change: testChange(),
      );
    });
    await tester.pumpAndSettle();
    await tapAndSettle(tester, limit('Courses'));
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    CarryOver? shown() => tester
        .widget<RadioGroup<CarryOver>>(find.byType(RadioGroup<CarryOver>))
        .groupValue;
    expect(shown(), CarryOver.none);
    const later = 'Un autre choix est prévu plus tard.';
    const replaces = 'Remplace aussi ce qui était prévu ensuite.';
    expect(says(later), findsOneWidget);
    expect(says(replaces), findsNothing);
    await tapAndSettle(
      tester,
      find.text('Ce qui reste s’ajoute à la suivante'),
    );
    expect(says(later), findsNothing);
    expect(says(replaces), findsOneWidget);
    await tapAndSettle(tester, find.text('Janvier 2027'));
    expect(shown(), CarryOver.carrySurplus);
  });

  testWidgets('the form follows the month for what is carried', (tester) async {
    final store = await open(tester);
    final key = (await read(tester, store)).groceries.key;
    await tester.runAsync(() async {
      for (final (day, carry) in [
        (Day(2026, 12, 1), CarryOver.none),
        (Day(2027, 1, 1), CarryOver.carryBoth),
      ]) {
        await store.budgets.save(
          key,
          from: day,
          carry: carry,
          change: testChange(),
        );
      }
      // Another amount later, and the same choice.
      await store.budgets.save(
        key,
        from: Day(2027, 4, 1),
        amount: Money(20000, Currency.of('EUR')),
        change: testChange(),
      );
    });
    await tester.pumpAndSettle();
    await tapAndSettle(tester, limit('Courses'));
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    await tapAndSettle(tester, find.text('Janvier 2027'));
    expect(
      tester
          .widget<RadioGroup<CarryOver>>(find.byType(RadioGroup<CarryOver>))
          .groupValue,
      CarryOver.carryBoth,
    );
    expect(says('Un autre choix est prévu plus tard.'), findsNothing);
  });

  testWidgets('the same amount typed again holds for later too', (
    tester,
  ) async {
    final store = await open(tester);
    final key = (await read(tester, store)).groceries.key;
    await tester.runAsync(
      () => store.budgets.end(key, from: Day(2027, 1, 1), change: testChange()),
    );
    await tester.pumpAndSettle();
    await tapAndSettle(tester, limit('Courses'));
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    await tapAndSettle(tester, find.text('Montant'));
    await tapAndSettle(tester, find.text('OK'));
    expect(says('Remplace aussi ce qui était prévu ensuite'), findsOneWidget);
    await save(tester);
    final limits = (await read(tester, store)).groceries.limits;
    expect(
      limits.on(Day(2027, 1, 1))!.amount,
      Money(30000, Currency.of('EUR')),
    );
  });

  testWidgets('a limit that comes back under a form keeps what it carries', (
    tester,
  ) async {
    final store = await open(tester);
    final key = (await read(tester, store)).groceries.key;
    final before = (await read(tester, store)).groceries.limits;
    final left = await tester.runAsync(
      () =>
          store.budgets.end(key, from: Day(2026, 12, 1), change: testChange()),
    );
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.byIcon(Icons.add));
    await tapAndSettle(tester, find.text('Catégorie'));
    await tapAndSettle(tester, find.text('Courses').last);
    await tester.runAsync(
      () => store.budgets.putBack(key, before, testChange(), left: left!),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(says('300,00 €'), findsOneWidget);
    await tapAndSettle(tester, find.text('Montant'));
    await type(tester, '1');
    await tapAndSettle(tester, find.text('OK'));
    await save(tester);
    expect(
      (await read(tester, store)).groceries.limits.all.last.amount,
      Money(300100, Currency.of('EUR')),
      reason: 'the line that carries what is left',
    );
  });

  testWidgets('a limit is taken away, and comes back', (tester) async {
    final store = await open(tester);
    final before = (await read(tester, store)).groceries.limits.all;
    await tapAndSettle(tester, limit('Courses'));
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    await tapAndSettle(tester, find.text('Retirer cette limite'));
    expect(find.byType(LimitView), findsNothing);
    expect((await read(tester, store)).lines, hasLength(5));
    // November keeps its own.
    expect(
      (await read(tester, store, on: Day(2026, 11, 3))).groceries.state.limit,
      Money(25000, Currency.of('EUR')),
    );
    await tapAndSettle(tester, find.text('Annuler'));
    expect((await read(tester, store)).groceries.limits.all, before);
  });

  testWidgets('a limit does not come back over a newer one', (tester) async {
    final store = await open(tester);
    final key = (await read(tester, store)).groceries.key;
    await tapAndSettle(tester, limit('Courses'));
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    await tapAndSettle(tester, find.text('Retirer cette limite'));
    await tester.runAsync(
      () => store.budgets.save(
        key,
        amount: Money(12300, Currency.of('EUR')),
        from: Day(2026, 12, 1),
        change: testChange(),
      ),
    );
    await tapAndSettle(tester, find.text('Annuler'));
    expect(find.text(AppLocalizationsFr().notSaved), findsOneWidget);
    expect(
      (await read(
        tester,
        store,
      )).lines.singleWhere((line) => line.key == key).state.limit,
      Money(12300, Currency.of('EUR')),
    );
  });

  testWidgets('a merge says what becomes of a limit', (tester) async {
    await showApp(tester, ledger: fillBudget, phone: _tall);
    Future<void> merge(String from, String into) async {
      await tapAndSettle(tester, find.text(from));
      await tapAndSettle(tester, find.text('Fusionner avec…'));
      await tester.enterText(find.byType(TextField).last, into);
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text(into).last);
    }

    await tapAndSettle(tester, find.byTooltip('Réglages'));
    await tapAndSettle(tester, find.text('Catégories'));
    await tapAndSettle(tester, find.text('Alimentation'));
    await merge('Café', 'Boulangerie');
    expect(
      says('Là où seule Café a une limite, Boulangerie la reprend'),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.text('Annuler'));
    await tapAndSettle(tester, find.byType(CloseButton));
    // It has none: nothing becomes of it.
    await merge('Boulangerie', 'Courses');
    expect(says('Là où seule'), findsNothing);
    await tapAndSettle(tester, find.text('Annuler'));
    await tapAndSettle(tester, find.byType(CloseButton));
    // Its own group counted it already.
    await merge('Café', 'Alimentation');
    expect(says('La limite de Café s’arrête.'), findsOneWidget);
    expect(says('Là où seule'), findsNothing);
  });

  group('two categories with a limit each', () {
    // Coffee has 30 €, and groceries 300 €.
    Future<Store> merging(WidgetTester tester) async {
      final store = await showApp(tester, ledger: fillBudget, phone: _tall);
      await tapAndSettle(tester, find.byTooltip('Réglages'));
      await tapAndSettle(tester, find.text('Catégories'));
      await tapAndSettle(tester, find.text('Alimentation'));
      await tapAndSettle(tester, find.text('Café'));
      await tapAndSettle(tester, find.text('Fusionner avec…'));
      await tester.enterText(find.byType(TextField).last, 'Courses');
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Courses').last);
      return store;
    }

    Future<List<Money>> limits(WidgetTester tester, Store store) async => [
      for (final line in (await read(tester, store)).lines)
        if (line.key.span == LimitSpan.period &&
            line.key.currency.code == 'EUR')
          line.state.limit,
    ];
    final eur = Currency.of('EUR');

    testWidgets('are asked for the limit, the sum first', (tester) async {
      final store = await merging(tester);
      expect(says('Les deux ont une limite.'), findsOneWidget);
      expect(find.text('Euro, à chaque période'), findsOneWidget);
      expect(says('330,00'), findsOneWidget);
      expect(says('300,00'), findsOneWidget);
      await tapAndSettle(tester, find.text('Fusionner'));
      expect(await limits(tester, store), contains(Money(33000, eur)));
      expect(await limits(tester, store), isNot(contains(Money(3000, eur))));
    });

    testWidgets('may keep the one of the category that stays', (tester) async {
      final store = await merging(tester);
      await tapAndSettle(tester, find.text('Celle de Courses'));
      await tapAndSettle(tester, find.text('Fusionner'));
      expect(await limits(tester, store), contains(Money(30000, eur)));
    });

    testWidgets('or take another amount, which has to be given', (
      tester,
    ) async {
      final store = await merging(tester);
      await tapAndSettle(tester, find.text('Un autre montant'));
      for (final key in ['3', '1', '0']) {
        await tapAndSettle(tester, find.text(key).last);
      }
      await tapAndSettle(tester, find.text('OK'));
      expect(says('310,00'), findsOneWidget);
      await tapAndSettle(tester, find.text('Fusionner'));
      expect(await limits(tester, store), contains(Money(31000, eur)));
    });

    testWidgets('each time with what else the answer decides', (tester) async {
      await merging(tester);
      final rules = says('Ce qui est compté et ce qui est reporté');
      final replaces = find.text('Remplace aussi ce qui était prévu ensuite.');
      // Groceries carry over, and coffee does not.
      expect(rules, findsOneWidget);
      expect(replaces, findsNothing);
      LimitClash clash(
        LimitSpan span, {
        bool hasOtherRules = false,
        bool changesLater = false,
      }) => (
        key: (categoryId: 'x', currency: eur, span: span),
        from: Day(2027, 1, 1),
        stays: Money(30000, eur),
        goes: Money(3000, eur),
        hasOtherRules: hasOtherRules,
        changesLater: changesLater,
      );
      unawaited(
        askJoinedLimits(
          tester.element(find.byType(MergeLimitsForm)),
          from: 'Café',
          into: 'Courses',
          clashes: [
            clash(LimitSpan.period, hasOtherRules: true),
            clash(LimitSpan.year, changesLater: true),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(says('Euro, à chaque période à partir du'), findsOneWidget);
      expect(find.text('Euro, pour l’année 2027'), findsOneWidget);
      expect(rules, findsOneWidget);
      expect(replaces, findsNothing);
      await tapAndSettle(tester, find.text('Un autre montant').last);
      await tapAndSettle(tester, find.text('5').last);
      await tapAndSettle(tester, find.text('OK'));
      expect(replaces, findsOneWidget);
    });

    testWidgets('and stay two when the page is closed', (tester) async {
      final store = await merging(tester);
      await tapAndSettle(tester, find.byType(CloseButton).last);
      expect(
        await limits(tester, store),
        containsAll([Money(30000, eur), Money(3000, eur)]),
      );
    });
  });

  testWidgets('a ledger that cannot be read is said on each page', (
    tester,
  ) async {
    final gone = StateError('gone');
    final notRead = find.text(AppLocalizationsFr().notRead);
    await showApp(
      tester,
      ledger: fillBudget,
      phone: _tall,
      overrides: [
        budgetProvider.overrideWith((ref, view) => Stream.error(gone)),
      ],
    );
    final context = tester.element(find.byType(Scaffold).first);
    for (final page in [
      const BudgetScreen(),
      const LimitForm(),
      LimitScreen(
        line: (
          categoryId: 'x',
          currency: Currency.of('EUR'),
          span: LimitSpan.period,
        ),
        on: null,
        isWithoutOccasional: false,
      ),
    ]) {
      unawaited(openPage(context, page));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(notRead, findsOneWidget, reason: '$page');
      Navigator.of(context).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a limit for the year, in another currency', (tester) async {
    final store = await open(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.byIcon(Icons.add));
    expect(find.text('Choisir une catégorie'), findsNWidgets(2));
    await tapAndSettle(tester, find.text('Catégorie'));
    await tapAndSettle(tester, find.text('Restaurants'));
    await tapAndSettle(tester, find.text('Devise'));
    await pickInList(tester, 'Dinar tunisien');
    await tapAndSettle(tester, find.text('L’année'));
    expect(find.text('À la fin de la période'), findsNothing);
    await tapAndSettle(tester, find.text('Montant'));
    await type(tester, '90,5');
    await tapAndSettle(tester, find.text('OK'));
    await save(tester);
    final line = (await read(tester, store)).lines.single;
    expect(line.key.span, LimitSpan.year);
    expect(line.state.limit, Money(90500, Currency.of('TND')));
    expect(line.limits.all.single.from, Day(2026, 1, 1));
    // Nothing rests on the periods yet: the next form still says so.
    await tapAndSettle(tester, find.byIcon(Icons.add));
    expect(
      says(
        'Chaque mois, à partir du 1er. Les périodes se changent sur la page '
        'Budgets.',
      ),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.byType(CloseButton));
    await tapAndSettle(tester, tile('Périodes'));
    await tapAndSettle(tester, find.text('Chaque semaine'));
    await tapAndSettle(tester, find.text('Premier jour'));
    await tapAndSettle(tester, find.text('Dimanche'));
    await save(tester);
    expect(find.text('Du 20 déc. au 26 déc.'), findsOneWidget);
    expect(
      (await read(tester, store)).cycle,
      const BudgetCycle.weekly(startDay: 7),
    );
  });

  testWidgets('what is chosen for later is told, and opens', (tester) async {
    await open(tester);
    expect(find.text('Plus tard'), findsOneWidget);
    await tapAndSettle(tester, tile('Transports'));
    expect(find.text('Modifier la limite'), findsOneWidget);
    expect(says('60,00 €'), findsOneWidget);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Janvier 2027'))
          .selected,
      isTrue,
    );
    expect(find.text('Retirer cette limite'), findsOneWidget);
    // It has none before: there is nothing to take away.
    await tapAndSettle(
      tester,
      find.widgetWithText(ChoiceChip, 'Décembre 2026'),
    );
    expect(find.text('Retirer cette limite'), findsNothing);
    await tapAndSettle(tester, find.text('Montant'));
    await type(tester, '50');
    await tapAndSettle(tester, find.text('OK'));
    expect(says('Remplace aussi ce qui était prévu ensuite'), findsOneWidget);
  });

  testWidgets('the periods are chosen before the first limit', (tester) async {
    final store = await open(tester, ledger: fillLedger);
    await tapAndSettle(tester, tile('Périodes'));
    await tapAndSettle(tester, find.text('Premier jour'));
    await tapAndSettle(tester, find.text('25'));
    expect(find.text('Chaque mois, à partir du 25'), findsOneWidget);
    // The 25th is not a day of the week.
    await tapAndSettle(
      tester,
      find.widgetWithText(ChoiceChip, 'Chaque semaine'),
    );
    expect(find.text('Chaque semaine, à partir du lundi'), findsOneWidget);
    await save(tester);
    expect((await read(tester, store)).cycle, const BudgetCycle.weekly());
    expect(tile('Périodes'), findsOneWidget);
    expect(find.text('Chaque semaine, à partir du lundi'), findsOneWidget);
  });

  /// The amount that is proposed for a category.
  Finder proposed(String name) => find.widgetWithText(ListTile, name);

  Future<void> erase(WidgetTester tester, int digits) async {
    for (var left = digits; left > 0; left--) {
      await tester.tap(find.byIcon(Icons.backspace_outlined));
      await tester.pump();
    }
  }

  Future<void> choose(WidgetTester tester, String kind) async {
    await tapAndSettle(tester, tile('Périodes'));
    await tapAndSettle(tester, find.widgetWithText(ChoiceChip, kind));
  }

  testWidgets('other periods come with an amount for each limit', (
    tester,
  ) async {
    final store = await open(tester);
    await choose(tester, 'Chaque semaine');
    expect(find.text('Commence le 28 déc.'), findsOneWidget);
    expect(says('Les périodes d’avant gardent leurs limites'), findsOneWidget);
    expect(
      find.descendant(
        of: proposed('Courses'),
        matching: says('69,00 € au lieu de 300,00 €'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: proposed('Restaurants'), matching: says('46,000')),
      findsOneWidget,
    );
    // It was to begin in January: with the first of the weeks then.
    expect(
      find.descendant(of: proposed('Transports'), matching: says('14,00 €')),
      findsOneWidget,
    );
    await tapAndSettle(tester, proposed('Courses'));
    await erase(tester, 2);
    await type(tester, '75');
    await tapAndSettle(tester, find.text('OK'));
    expect(says('75,00 € au lieu de 300,00 €'), findsOneWidget);
    await save(tester);
    expect(
      find.descendant(
        of: tile('Périodes'),
        matching: says(
          'Chaque mois, à partir du 1er\n'
          'Dès le 28 déc. : chaque semaine, à partir du lundi',
        ),
      ),
      findsOneWidget,
    );
    expect(find.text('Du 1er déc. au 27 déc.'), findsOneWidget);
    expect(said(tester, limit('Courses')), contains('limite 300,00 €'));
    final then = await read(tester, store, on: Day(2026, 12, 30));
    expect(then.period, Period(Day(2026, 12, 28), Day(2027, 1, 3)));
    expect(then.groceries.state.limit.minor, 7500);
  });

  testWidgets('a proposed amount of nothing is not saved', (tester) async {
    await open(tester);
    await choose(tester, 'Chaque semaine');
    await tapAndSettle(tester, proposed('Courses'));
    await erase(tester, 2);
    await type(tester, '0');
    await tapAndSettle(tester, find.text('OK'));
    expect(find.text('Indiquer un montant'), findsNWidgets(2));
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    // Another kind asks for its own amounts.
    await tapAndSettle(tester, find.widgetWithText(ChoiceChip, 'Chaque mois'));
    expect(find.text('Indiquer un montant'), findsNothing);
  });

  testWidgets('another first day keeps the amounts', (tester) async {
    final store = await open(tester);
    // Transport begins in January: it would be told its new first day.
    final transport = (await read(tester, store)).coming.single.key;
    await tester.runAsync(
      () => store.budgets.end(
        transport,
        from: Day(2027, 1, 1),
        change: testChange(),
      ),
    );
    await tester.pumpAndSettle();
    await tapAndSettle(tester, tile('Périodes'));
    await tapAndSettle(tester, find.text('Premier jour'));
    await tapAndSettle(tester, find.text('25'));
    expect(find.text('Commence le 25 déc.'), findsOneWidget);
    expect(
      find.text('Les montants proposés'),
      findsNothing,
      reason: 'each limit keeps its own',
    );
    expect(find.text('Chaque limite garde son montant.'), findsOneWidget);
    await save(tester);
    final then = await read(tester, store, on: Day(2026, 12, 30));
    expect(then.period, Period(Day(2026, 12, 25), Day(2027, 1, 24)));
    expect(then.groceries.state.limit.minor, 30000);
  });

  testWidgets('a change of the periods is taken back before it begins', (
    tester,
  ) async {
    final store = await open(tester);
    await choose(tester, 'Chaque semaine');
    expect(find.text('Garder les périodes actuelles'), findsNothing);
    await save(tester);
    await tapAndSettle(tester, tile('Périodes'));
    expect(says('Prévu dès le 28 déc.'), findsOneWidget);
    await tapAndSettle(tester, find.text('Garder les périodes actuelles'));
    expect(find.text('Chaque mois, à partir du 1er'), findsOneWidget);
    expect(find.text('Le changement prévu n’aura pas lieu.'), findsOneWidget);
    // Those that ran before are as they were. The one that did not is asked.
    expect(proposed('Courses'), findsNothing);
    expect(proposed('Transports'), findsOneWidget);
    await save(tester);
    expect(find.text('Décembre 2026'), findsOneWidget);
    expect(says('Dès le 28 déc.'), findsNothing);
    final then = await read(tester, store, on: Day(2027, 1, 4));
    expect(then.period, Period(Day(2027, 1, 1), Day(2027, 1, 31)));
    expect(then.groceries.state.limit.minor, 30000);
  });

  testWidgets('an amount says what it is once the periods change', (
    tester,
  ) async {
    await open(tester);
    await choose(tester, 'Chaque semaine');
    await save(tester);
    await tapAndSettle(tester, limit('Courses'));
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    for (final name in [
      'Du 1er déc. au 27 déc.',
      'Du 28 déc. au 3 janv. 2027',
      'Du 4 janv. 2027 au 10 janv. 2027',
    ]) {
      expect(find.widgetWithText(ChoiceChip, name), findsOneWidget);
    }
    await tapAndSettle(tester, find.text('Montant'));
    await erase(tester, 3);
    await type(tester, '400');
    await tapAndSettle(tester, find.text('OK'));
    expect(says('En proportion dès le 28 déc. : 92,00 €'), findsOneWidget);
    // What was there only followed the amount of before.
    expect(
      find.text('Remplace aussi ce qui était prévu ensuite.'),
      findsNothing,
    );
    await tapAndSettle(
      tester,
      find.widgetWithText(ChoiceChip, 'Du 28 déc. au 3 janv. 2027'),
    );
    expect(says('En proportion'), findsNothing);
  });

  testWidgets('the share of a hidden amount is read once it is typed', (
    tester,
  ) async {
    await open(
      tester,
      ledger: (store) async {
        await fillBudget(store);
        await store.settings.write(.amountsHidden, 'yes', now: testNow);
      },
    );
    await choose(tester, 'Chaque semaine');
    await save(tester);
    await tapAndSettle(tester, limit('Courses'));
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    await tapAndSettle(tester, find.text('Montant'));
    await tapAndSettle(tester, find.text('OK'));
    expect(says('En proportion dès le 28 déc. : •••'), findsOneWidget);
    await tapAndSettle(tester, find.text('Montant'));
    await erase(tester, 3);
    await type(tester, '400');
    await tapAndSettle(tester, find.text('OK'));
    expect(says('En proportion dès le 28 déc. : 92,00 €'), findsOneWidget);
  });

  testWidgets('nothing is said of the pace on the first days', (tester) async {
    await open(tester, clock: () => DateTime(2027, 1, 3, 9));
    final transport = said(tester, limit('Transports'));
    expect(transport, contains('Reste 60,00 €'));
    expect(transport, isNot(contains('rythme')));
  });

  testWidgets('a screen reader hears a limit in one go, and opens it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    final node = tester.getSemantics(limit('Courses'));
    expect(
      node.label.replaceAll(RegExp('[\u00a0\u202f]'), ' '),
      startsWith('Courses. Reste 100,45 €. Dépensé 234,55 €'),
    );
    expect(node.flagsCollection.isButton, isTrue);
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    tester.semantics.tap(find.semantics.byLabel(RegExp('^Courses')).first);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.byType(LimitScreen), findsOneWidget);
    semantics.dispose();
  });
}
