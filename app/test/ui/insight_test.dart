import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations_fr.dart';
import 'package:expense_manager/ledger/budgets.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ui/accounts/count_screen.dart';
import 'package:expense_manager/ui/budget/budget_screen.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/insights/advice_card.dart';
import 'package:expense_manager/ui/insights/insight_open.dart';
import 'package:expense_manager/ui/insights/insights_card.dart';
import 'package:expense_manager/ui/insights/usual_said.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/series/upcoming_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// The whole page at once.
const _tall = Size(412, 4000);

const _market = 'Marché des Capucins';
const _parking = 'Parking Gambetta';
const _cakes = 'Pâtisserie du Lac';

/// What is worth knowing, as the user meets it (`SCR-016`).
void main() {
  Future<Store> open(
    WidgetTester tester, {
    Future<void> Function(Store) ledger = fillInsights,
    bool isTab = true,
  }) async {
    final store = await showApp(tester, ledger: ledger, phone: _tall);
    if (isTab) {
      await tapAndSettle(tester, find.byIcon(Icons.lightbulb_outline));
    }
    return store;
  }

  /// The card of the page that is about [name].
  Finder card(String name) =>
      find.ancestor(of: find.text(name), matching: find.byType(Card)).first;

  Finder inCard(String name, String button) =>
      find.descendant(of: card(name), matching: find.text(button));

  String said(WidgetTester tester, String name) => tester
      .widgetList<Text>(
        find.descendant(of: card(name), matching: find.byType(Text)),
      )
      .map((text) => text.data ?? '')
      .join(' | ')
      .replaceAll(RegExp('[\u00a0\u202f]'), ' ');

  /// The dear payment of the market cost [minor] in fact.
  Future<void> correct(WidgetTester tester, Store store, int minor) async {
    final dear = await newestAt(tester, store, _market);
    final amount = Money(-minor, dear.amount.currency);
    await tester.runAsync(
      () => store.entries.save([
        Payment(
          id: dear.id,
          accountId: dear.accountId,
          day: dear.day,
          amount: amount,
          splits: [Split(amount: amount)],
          payee: _market,
        ),
      ], testChange()),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  testWidgets('says what is odd, and what it rests on', (tester) async {
    await open(tester);
    expect(
      said(tester, _market),
      contains(
        '96,40 € le 19 déc., contre environ 29,98 € d’habitude, '
        'd’après 6 paiements.',
      ),
    );
    expect(
      said(tester, _parking),
      contains('2 paiements de 12,00 € le 21 déc. : l’un a'),
    );
    expect(
      said(tester, _cakes),
      contains(
        '2 paiements de 24,500 TND entre le 16 déc. et le 18 déc. : l’un',
      ),
    );
    // What can be done first, then the limits, then the payments.
    double top(String name) => tester.getTopLeft(find.text(name).first).dy;
    expect(top(_parking), lessThan(top(_cakes)));
    expect(top(_cakes), lessThan(top('Réparations')));
    expect(top('Réparations'), lessThan(top(_market)));
  });

  testWidgets('an empty ledger is told that it learns', (tester) async {
    await open(tester, ledger: fillLedger);
    // What is missing, and how far it is (`SET-003` acceptance 2).
    expect(
      says('Rien à signaler pour l’instant. L’application apprend vos '),
      findsOneWidget,
    );
    expect(says(' sur 4, '), findsOneWidget);
    expect(says(' achat sur 20.'), findsOneWidget);
    // Euros and dinars are learned apart.
    expect(says('habituelles en euro'), findsOneWidget);
    // It still learns once a kind is left out.
    await findAndTap(tester, find.text('Ce qui est signalé'));
    await findAndTap(tester, find.byType(Switch).first);
    await letLedgerWork(tester);
    await tapAndSettle(tester, find.byType(BackButton));
    expect(
      says('Rien d’autre à signaler pour l’instant. L’application apprend '),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.text('Ajouter une dépense'));
    expect(find.byType(EntryScreen), findsOneWidget);
  });

  testWidgets('opens the payments it is about', (tester) async {
    await open(
      tester,
      ledger: (store) async {
        await fillInsights(store);
        final one = (await store.entries.watchLatest(limit: 99).first)
            .whereType<Payment>()
            .firstWhere((entry) => entry.payee == _parking);
        // Of the same payees and days, but neither usual nor twice.
        await store.entries.save([
          for (final (payee, minor) in [(_parking, 300), (_market, 700)])
            Payment(
              accountId: one.accountId,
              day: payee == _parking ? one.day : Day(2026, 12, 12),
              amount: Money(-minor, one.amount.currency),
              splits: [Split(amount: Money(-minor, one.amount.currency))],
              payee: payee,
              isOccasional: true,
            ),
        ], testChange());
      },
    );
    expect(
      said(tester, _market),
      contains('Dépenses occasionnelles laissées de côté : 7,00 €'),
    );
    await tapAndSettle(tester, inCard(_market, 'Voir les paiements'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.byType(InsightEntriesScreen), findsOneWidget);
    expect(says('contre environ 29,98'), findsOneWidget);
    expect(find.byType(EntryTile), findsNWidgets(7));
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(
      tester,
      find.descendant(
        of: card(_parking),
        matching: find.byTooltip('Autres choix'),
      ),
    );
    await tapAndSettle(tester, find.textContaining('Pourquoi cette'));
    await tapAndSettle(tester, find.text('Voir les paiements').last);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.byType(EntryTile), findsNWidgets(2));
  });

  testWidgets('the page of the payments follows them', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, inCard(_market, 'Voir les paiements'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    await correct(tester, store, 18000);
    expect(says('180,00 € le 19 déc., contre environ 29,98'), findsOneWidget);
    await correct(tester, store, 3000);
    expect(says('30,00 € le 19 déc., contre'), findsNothing);
    expect(
      find.text('Il n’y a plus rien à signaler sur ces paiements.'),
      findsOneWidget,
    );
    expect(find.byType(EntryTile), findsNWidgets(7));
  });

  testWidgets('opens the limit it is about', (tester) async {
    await open(tester);
    await tapAndSettle(tester, inCard('Réparations', 'Voir la limite'));
    expect(find.byType(LimitScreen), findsOneWidget);
  });

  testWidgets('one that is normal is not said again, unless that is undone', (
    tester,
  ) async {
    final store = await open(tester);
    await tapAndSettle(tester, inCard(_market, 'C’est normal'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.text(_market), findsNothing);
    expect(find.text(_parking), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.text(_market), findsOneWidget);
    expect(
      await readLedger(tester, store.settings.read(.insightsPutAway)),
      isNull,
    );
  });

  testWidgets('what was put away comes back, all at once', (tester) async {
    await open(tester);
    await tapAndSettle(tester, inCard(_market, 'C’est normal'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, inCard('Réparations', 'Masquer'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    await findAndTap(tester, find.text('Ce qui est signalé'));
    expect(says('2 conseils sont masqués'), findsOneWidget);
    await tapAndSettle(tester, find.text('Les signaler de nouveau'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(says('masqués'), findsNothing);
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.text(_market), findsOneWidget);
    expect(card('Réparations'), findsOneWidget);
  });

  testWidgets('only what would come back is counted', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, inCard(_market, 'C’est normal'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    await findAndTap(tester, find.text('Ce qui est signalé'));
    expect(says('1 conseil est masqué'), findsOneWidget);
    await correct(tester, store, 3000);
    expect(find.text('Les signaler de nouveau'), findsNothing);
  });

  testWidgets('a limit that was hidden is told once it is another limit', (
    tester,
  ) async {
    final store = await open(tester);
    final before = find.text('Réparations').evaluate().length;
    for (var i = before; i > 0; i--) {
      await tapAndSettle(tester, inCard('Réparations', 'Masquer'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
    }
    expect(find.text('Réparations'), findsNothing);
    await tapAndSettle(tester, find.byIcon(Icons.home_outlined));
    expect(find.text('Réparations'), findsNothing, reason: 'it was hidden');
    await tapAndSettle(tester, find.byIcon(Icons.lightbulb_outline));
    final repairs = (await readLedger(
      tester,
      store.categories.watch().first,
    )).singleWhere((one) => one.nameKey == 'housing.repairs').id!;
    final eur = Currency.of('EUR');
    await tester.runAsync(
      () => store.budgets.save(
        (categoryId: repairs, currency: eur, span: LimitSpan.period),
        amount: Money(12000, eur),
        from: Day(2026, 12, 1),
        change: testChange(),
      ),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.text('Réparations'), findsOneWidget);
    await tapAndSettle(tester, find.byIcon(Icons.home_outlined));
    expect(find.text('Réparations'), findsWidgets, reason: 'and here too');
  });

  testWidgets('one that was put away is told when it says something else', (
    tester,
  ) async {
    final store = await open(tester);
    await tapAndSettle(tester, inCard(_market, 'C’est normal'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.text(_market), findsNothing);
    await correct(tester, store, 18000);
    expect(said(tester, _market), contains('180,00 €'));
  });

  testWidgets('each kind has its switch', (tester) async {
    await open(tester);
    for (final (title, gone) in [
      ('Limites à surveiller', 'Réparations'),
      ('Montants inhabituels', _market),
      ('Paiements en double', _cakes),
    ]) {
      expect(find.text(gone), findsWidgets);
      await findAndTap(tester, find.text('Ce qui est signalé'));
      await tapAndSettle(tester, find.text(title));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.byType(BackButton));
      expect(find.text(gone), findsNothing);
    }
    expect(says('Rien d’autre à signaler'), findsOneWidget);
    await tapAndSettle(tester, find.text('Ce qui est signalé'));
    await tapAndSettle(tester, find.text('Montants inhabituels'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.text(_market), findsOneWidget);
    expect(find.text(_cakes), findsNothing);
  });

  testWidgets('a kind that is off leaves the first page too', (tester) async {
    final store = await open(tester, isTab: false);
    expect(find.text('Limites à surveiller'), findsOneWidget);
    expect(find.text('À regarder'), findsOneWidget);
    await tester.runAsync(() async {
      final memory = InsightMemory(store.settings, testNow.toUtc);
      await memory.pointOut(.limits, isOn: false);
    });
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.text('Limites à surveiller'), findsNothing);
    expect(find.text('À regarder'), findsOneWidget);
  });

  group('what comes back', () {
    Future<void> tapInCard(WidgetTester tester, String name, String button) =>
        findAndTap(tester, inCard(name, button));

    testWidgets('a price that changed is told, and is kept at a touch', (
      tester,
    ) async {
      await open(tester, ledger: fillSeries);
      expect(
        said(tester, 'Ciné+'),
        contains(
          '15,99 € avant, 17,99 € maintenant (+12,5 %). '
          'Sur un an, environ 24,00 € de plus.',
        ),
      );
      await tapInCard(tester, 'Ciné+', 'Garder ce prix');
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(find.text('Ciné+'), findsNothing);
      // What it costs is the new price.
      expect(said(tester, 'Abonnements'), contains('20,98 € par mois'));
      await tapAndSettle(tester, find.text('Annuler'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(find.text('Ciné+'), findsOneWidget);
    });

    testWidgets('a price that was old when it was written down is no news', (
      tester,
    ) async {
      final store = await open(
        tester,
        ledger: (store) async {
          await fillSeries(store);
          final entries = await store.entries.watchLatest(limit: 99).first;
          final last = entries.whereType<Payment>().firstWhere(
            (entry) => entry.payee == 'Ciné+',
          );
          await store.entries.delete(last.id!, testChange());
          final late = testChange();
          await store.entries.save(
            [
              Payment(
                accountId: last.accountId,
                day: last.day,
                amount: last.amount,
                splits: [Split(amount: last.amount)],
                payee: last.payee,
              ),
            ],
            Change(at: late.at, today: last.day.addDays(15), newId: late.newId),
          );
        },
      );
      expect(find.text('Ciné+'), findsNothing);
      // Its page still says it.
      final of = (await readLedger(
        tester,
        store.series.watch(testDay).first,
      )).firstWhere((of) => of.payee == 'Ciné+');
      expect(of.newPrice, isNotNull);
    });

    testWidgets('the subscriptions are added up, by currency', (tester) async {
      final store = await open(tester, ledger: fillSeries);
      expect(
        said(tester, 'Abonnements'),
        contains(
          '2 abonnements : 18,98 € par mois, 227,76 € par an.\n'
          r'1 abonnement : 12,00 $US par mois, 144,00 $US par an.',
        ),
      );
      await tapInCard(tester, 'Abonnements', 'Voir les abonnements');
      expect(
        [
          for (final tile in tester.widgetList<LedgerTile>(
            find.byType(LedgerTile),
          ))
            (tile.title, tile.subtitle?.replaceAll('\u00a0', ' ')),
        ],
        [
          ('Ciné+', 'Chaque mois, le 10 · 191,88 € par an'),
          ('Nuage', 'Chaque mois, le 7 · 35,88 € par an'),
          ('Dessins en ligne', r'Chaque mois, le 29 · 144,00 $US par an'),
        ],
      );
      await tapAndSettle(tester, find.byType(BackButton));
      // One alone needs no sum.
      final all = (await tester.runAsync(
        () => store.series.watch(testDay).first,
      ))!;
      for (final name in ['Ciné+', 'Nuage']) {
        await tester.runAsync(
          () => store.series.delete(
            all.firstWhere((of) => of.payee == name).id,
            testChange(),
          ),
        );
      }
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(find.text('Abonnements'), findsNothing);
    });

    testWidgets('each has its switch', (tester) async {
      await open(tester, ledger: fillSeries);
      for (final (title, gone) in [
        ('Prix qui changent', 'Ciné+'),
        ('Total des abonnements', 'Abonnements'),
      ]) {
        expect(find.text(gone), findsOneWidget);
        await findAndTap(tester, find.text('Ce qui est signalé'));
        await tapAndSettle(tester, find.text(title));
        await letLedgerWork(tester);
        await tapAndSettle(tester, find.byType(BackButton));
        expect(find.text(gone), findsNothing);
      }
    });

    testWidgets('a bill that waits is not nothing to pay', (tester) async {
      await open(tester, isTab: false, ledger: fillLate);
      final tile = find.widgetWithText(LedgerTile, 'À payer dans les 7 jours');
      expect(
        find.descendant(
          of: tile,
          matching: says('Rien d’autre ces jours-ci. Un paiement attend.'),
        ),
        findsOneWidget,
      );
      expect(says('Rien à payer ces jours-ci'), findsNothing);
      // Nothing opens, and no arrow says so.
      expect(
        find.descendant(of: tile, matching: find.byIcon(Icons.chevron_right)),
        findsNothing,
      );
    });

    testWidgets('each pocket says what it pays soon', (tester) async {
      await open(tester, ledger: fillSeries, isTab: false);
      List<(String?, Money?)> told() => [
        for (final tile in tester.widgetList<LedgerTile>(
          find.widgetWithText(LedgerTile, 'À payer dans les 7 jours'),
        ))
          (tile.subtitle?.replaceAll('\u00a0', ' '), tile.money),
      ];
      expect(told(), [
        ('Énergie du Port, 23 déc.', Money(8500, Currency.of('EUR'))),
        ('Réseau Carthage, 26 déc.', Money(45000, Currency.of('TND'))),
      ]);
      await findAndTap(tester, find.text('À payer dans les 7 jours').first);
      expect(says('À payer : 85,00 €'), findsOneWidget);
      expect(find.byType(ComingTile), findsOneWidget);
      // Once it is settled, the page has nothing more to show.
      await tapAndSettle(tester, find.text('Énergie du Port'));
      await tapAndSettle(tester, find.text('Sauter cette fois'));
      // One of before today still waits.
      const others = 'Rien d’autre ces jours-ci. Un paiement attend.';
      expect(says(others), findsOneWidget);
      await tapAndSettle(tester, find.byType(BackButton));
      expect(told().first, (others, null));
    });

    testWidgets('unless the user does not want it', (tester) async {
      final store = await open(tester, ledger: fillSeries, isTab: false);
      expect(find.text('À payer dans les 7 jours'), findsWidgets);
      await tester.runAsync(
        () => InsightMemory(
          store.settings,
          testNow.toUtc,
        ).pointOut(.week, isOn: false),
      );
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(find.text('À payer dans les 7 jours'), findsNothing);
    });

    testWidgets('a pocket without a bill says nothing of it', (tester) async {
      await open(tester, isTab: false);
      expect(find.text('À payer dans les 7 jours'), findsNothing);
    });

    testWidgets('several are counted, and several currencies told apart', (
      tester,
    ) async {
      await open(
        tester,
        isTab: false,
        ledger: (store) async {
          await fillSeries(store);
          final of = (await store.series.watch(testDay).first).firstWhere(
            (of) => of.payee == 'Dessins en ligne',
          );
          await store.series.change(
            of.id,
            of.facts,
            testChange(),
            agreed: (
              first: Day(2026, 12, 27),
              recurrence: const Monthly(day: 27),
              price: of.terms.price,
              accountId: of.terms.accountId,
              toAccountId: null,
              payee: of.payee,
              isAmountVariable: false,
              careful: null,
              isChargeUnknown: false,
              trial: null,
            ),
          );
        },
      );
      expect(
        says(
          '85,00 € + 12,00 \$US\n'
          '2 paiements. Prochain : Énergie du Port, 23 déc.',
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('the first page keeps to three', (tester) async {
    await open(
      tester,
      isTab: false,
      ledger: (store) async {
        await fillInsights(store);
        final one = (await store.entries.watchLatest(limit: 99).first)
            .whereType<Payment>()
            .firstWhere((entry) => entry.payee == _parking);
        await store.entries.save([
          for (final day in [19, 20])
            Payment(
              accountId: one.accountId,
              day: Day(2026, 12, day),
              amount: one.amount,
              splits: [Split(amount: one.amount)],
              payee: 'Kiosque',
            ),
        ], testChange());
      },
    );
    final odd = find.descendant(
      of: find.byType(InsightsCard),
      matching: find.byType(LedgerTile),
    );
    expect(
      [for (final tile in tester.widgetList<LedgerTile>(odd)) tile.title],
      [_parking, _cakes, 'Kiosque'],
    );
  });

  testWidgets('a payee that is renamed is named so', (tester) async {
    final store = await open(tester);
    final payees = await readLedger(tester, store.payees.watch().first);
    await tester.runAsync(
      () => store.payees.rename(
        payees.singleWhere((payee) => payee.name == _market).id,
        'Marché du port',
        testChange(),
      ),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.text(_market), findsNothing);
    expect(said(tester, 'Marché du port'), contains('96,40 €'));
  });

  testWidgets('what cannot be read is not called nothing', (tester) async {
    await showApp(
      tester,
      ledger: fillInsights,
      phone: _tall,
      overrides: [
        budgetProvider.overrideWith(
          (ref, view) => Stream.error(StateError('gone')),
        ),
      ],
    );
    await tapAndSettle(tester, find.byIcon(Icons.lightbulb_outline));
    expect(find.text(AppLocalizationsFr().notRead), findsOneWidget);
    expect(says('Rien à signaler'), findsNothing);
  });

  testWidgets('an answer that cannot be read hides nothing', (tester) async {
    for (final broken in ['x', '{"a":1}', '[1,null]', '']) {
      await open(
        tester,
        ledger: (store) async {
          await fillInsights(store);
          await store.settings.write(.insightsPutAway, broken, now: testNow);
          await store.settings.write(.insightsOff, broken, now: testNow);
        },
      );
      expect(find.text(_market), findsOneWidget, reason: broken);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('the first page shows the payments, and leads to the rest', (
    tester,
  ) async {
    await open(tester, isTab: false);
    final odd = find.descendant(
      of: find.byType(InsightsCard),
      matching: find.byType(LedgerTile),
    );
    expect(
      [for (final tile in tester.widgetList<LedgerTile>(odd)) tile.title],
      [_parking, _cakes, _market],
      reason: 'the limits have their own card',
    );
    await findAndTap(tester, find.text('Voir les conseils'));
    expect(inCard(_market, 'C’est normal'), findsOneWidget);
    await tapAndSettle(tester, find.byIcon(Icons.home_outlined));
    await findAndTap(tester, odd.last);
    expect(find.byType(InsightEntriesScreen), findsOneWidget);
  });

  testWidgets('the first page has no card when there is nothing', (
    tester,
  ) async {
    await open(tester, ledger: fillBudget, isTab: false);
    expect(find.text('À regarder'), findsNothing);
  });

  testWidgets('a slip of the finger is seen while it is typed', (tester) async {
    await open(tester, isTab: false);
    await add(tester);
    await type(tester, '300');
    await tester.enterText(find.byType(TextField).first, _market);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    final usual = says('D’habitude, vous y payez environ 30,20 €');
    expect(usual, findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Ailleurs');
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(usual, findsNothing);
  });

  testWidgets('and nothing is said of an amount like the others', (
    tester,
  ) async {
    await open(tester, isTab: false);
    await add(tester);
    await type(tester, '33');
    await tester.enterText(find.byType(TextField).first, _market);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(says('D’habitude'), findsNothing);
  });

  testWidgets('nor of what is not an ordinary expense of these days', (
    tester,
  ) async {
    final store = await open(tester, isTab: false);
    final dear = await newestAt(tester, store, _market);
    final usual = says('D’habitude, vous y payez');
    final context = tester.element(find.byType(Scaffold).first);
    Payment entry({
      int minor = -30000,
      bool isOccasional = false,
      int ago = 0,
      String currency = 'EUR',
    }) {
      final amount = Money(minor, Currency.of(currency));
      return Payment(
        accountId: dear.accountId,
        day: testDay.addDays(-ago),
        amount: amount,
        splits: [Split(amount: amount)],
        payee: _market.toUpperCase(),
        isOccasional: isOccasional,
      );
    }

    for (final (why, entry, isSaid) in [
      ('dear', entry(), true),
      ('of two weeks ago', entry(ago: 14), true),
      ('older', entry(ago: 15), false),
      ('income', entry(minor: 30000), false),
      ('occasional', entry(isOccasional: true), false),
      ('another currency', entry(currency: 'TND'), false),
      ('not whole yet', null, false),
    ]) {
      unawaited(openPage(context, Scaffold(body: UsualSaidView(entry))));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(usual, isSaid ? findsOneWidget : findsNothing, reason: why);
      if (isSaid) {
        expect(
          tester.getSemantics(usual),
          isSemantics(isLiveRegion: true),
          reason: 'heard by itself',
        );
        // The dear one of three days ago is not before one of two weeks ago.
        expect(
          says(why == 'dear' ? 'environ 30,20 €' : 'environ 29,98 €'),
          findsOneWidget,
          reason: why,
        );
      }
      Navigator.of(context).pop();
      await tester.pumpAndSettle();
    }
    await tester.runAsync(
      () => InsightMemory(
        store.settings,
        testNow.toUtc,
      ).pointOut(.unusual, isOn: false),
    );
    unawaited(openPage(context, Scaffold(body: UsualSaidView(entry()))));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(usual, findsNothing, reason: 'the switch');
  });

  testWidgets('one that is corrected is not compared with itself', (
    tester,
  ) async {
    final store = await open(tester, isTab: false);
    final dear = await newestAt(tester, store, _market);
    final context = tester.element(find.byType(Scaffold).first);
    final usual = says('D’habitude, vous y payez environ 29,98 €');
    unawaited(openPage(context, EntryScreen(form: EntryForm.of(dear))));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(usual, findsOneWidget);
    Navigator.of(context).pop();
    await tester.pumpAndSettle();
    // Most of it came back: what it cost in the end is nothing odd.
    await tester.runAsync(() async {
      final amount = Money(7000, dear.amount.currency);
      final back = (await store.entries.save([
        Payment(
          accountId: dear.accountId,
          day: testDay,
          amount: amount,
          splits: [Split(amount: amount)],
        ),
      ], testChange())).single;
      await store.repayments.link(dear.id!, back, testChange());
    });
    unawaited(openPage(context, EntryScreen(form: EntryForm.of(dear))));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.byType(EntryScreen), findsOneWidget);
    expect(usual, findsNothing);
  });

  test('an insight finds itself among those of now', () {
    final eur = Currency.of('EUR');
    Charge charge(String id, int minor) => Charge(
      id: id,
      day: testDay,
      cost: Money(minor, eur),
      payeeId: 'p',
      accountId: 'c',
    );
    final usual = Usual.of(List.filled(6, Money(100, eur))) as Typical;
    final unusual = UnusualAmount(charge('b', 900), const [], usual);
    final twice = SameAgain([charge('a', 900), charge('b', 900)]);
    final others = SameAgain([charge('x', 900), charge('y', 900)]);
    final three = SameAgain([charge('b', 900), charge('c', 900)]);
    OddCharge? found(OddCharge odd, List<OddCharge> all) =>
        OddInsight(odd).among(all)?.odd;
    expect(found(twice, [unusual, others, three]), three);
    expect(found(unusual, [twice, unusual]), unusual);
    expect(found(twice, [unusual, others]), isNull);
    expect(found(twice, []), isNull);
  });

  test('another payee, day or amount is something else', () {
    String key({String payee = 'p', int ago = 0, int minor = 5}) => OddInsight(
      SameAgain([
        Charge(
          id: 'a',
          day: testDay.addDays(-ago),
          cost: Money(minor, Currency.of('EUR')),
          payeeId: payee,
          accountId: 'c',
        ),
      ]),
    ).key;
    expect({
      key(),
      key(),
      key(payee: 'q'),
      key(ago: 1),
      key(minor: 6),
    }, hasLength(4));
  });

  test('more answers than are kept lose the oldest', () async {
    final store = memoryStore();
    addTearDown(store.close);
    final memory = InsightMemory(store.settings, testNow.toUtc);
    OddInsight insight(int minor) => OddInsight(
      SameAgain([
        Charge(
          id: 'a',
          day: testDay,
          cost: Money(minor, Currency.of('EUR')),
          payeeId: 'p',
          accountId: 'c',
        ),
      ]),
    );
    for (var i = 1; i <= 203; i++) {
      await memory.putAway(insight(i));
    }
    await memory.putAway(insight(203));
    final kept = await store.settings.read(.insightsPutAway);
    expect(kept, isNot(contains('|3"')));
    expect(kept, contains('|4"'));
    expect(kept, contains('|203"'));
    expect('again'.allMatches(kept!), hasLength(200));
    await Future.wait([
      memory.pointOut(.limits, isOn: false),
      memory.pointOut(.again, isOn: false),
    ]);
    expect(await store.settings.read(.insightsOff), 'limits,again');
  });

  group('guard_no_free_digits: each card is filled in, and opens onto what it '
      'rests on', () {
    void expectFilled(WidgetTester tester) {
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        expect(text.data ?? text.textSpan!.toPlainText(), isNot(contains('{')));
      }
    }

    for (final (name, ledger, fewest) in [
      ('what is odd', fillInsights, 3),
      ('what is missing', fillMissing, 4),
      ('what is bought again', fillSeries, 1),
    ]) {
      testWidgets(name, (tester) async {
        await open(tester, ledger: ledger);
        final cards = find.byWidgetPredicate(
          (one) => one is AdviceCard && one.menu == null,
        );
        final count = cards.evaluate().length;
        expect(count, greaterThanOrEqualTo(fewest));
        for (var i = 0; i < count; i++) {
          expectFilled(tester);
          // The last button is the one that shows.
          await tapAndSettle(
            tester,
            find
                .descendant(
                  of: cards.at(i),
                  matching: find.bySubtype<ButtonStyleButton>(),
                )
                .last,
          );
          expect(cards, findsNothing);
          expectFilled(tester);
          if (find.byType(CountScreen).evaluate().isEmpty) {
            expect(find.byType(ListTile), findsWidgets);
          }
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
      });
    }

    testWidgets('what is proposed', (tester) async {
      await open(tester, ledger: fillSuggestions);
      final cards = find.byWidgetPredicate(
        (one) => one is AdviceCard && one.menu != null,
      );
      final count = cards.evaluate().length;
      expect(count, greaterThanOrEqualTo(3));
      for (var i = 0; i < count; i++) {
        expectFilled(tester);
        await tapAndSettle(
          tester,
          find.descendant(
            of: cards.at(i),
            matching: find.bySubtype<PopupMenuButton<Object?>>(),
          ),
        );
        await tapAndSettle(tester, find.text(AppLocalizationsFr().suggestWhy));
        expectFilled(tester);
        // It names what it opens.
        await tapAndSettle(
          tester,
          find
              .descendant(
                of: find.byType(BottomSheet),
                matching: find.bySubtype<ButtonStyleButton>(),
              )
              .last,
        );
        expect(find.byType(ListTile), findsWidgets);
        expectFilled(tester);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
    });
  });

  group('what is missing', () {
    /// The cards, from the first to the last.
    Future<Store> missing(WidgetTester tester) =>
        open(tester, ledger: fillMissing);

    testWidgets('a rate is told when the price did not move, with its '
        'dates', (tester) async {
      await missing(tester);
      expect(
        said(tester, 'Serveur'),
        contains(
          r'Le prix n’a pas bougé : 10,00 $US. Le 5 déc., il a coûté 9,90 € '
          'au lieu de 9,20 €, à cause du taux de change.',
        ),
      );
      await tapAndSettle(tester, inCard('Serveur', 'Voir les dates'));
      expect(find.text('Serveur'), findsWidgets);
    });

    testWidgets('conversions are added in each currency, those of the days '
        'they are said of', (tester) async {
      final store = await missing(tester);
      const title = 'Coût des conversions';
      expect(
        said(tester, title),
        allOf(
          contains('2 conversions en 30 jours, frais compris'),
          contains('Coût : 3,52 € face au taux de référence'),
          contains('Coût : 12,060 TND face au taux de référence'),
          contains('Coût pas encore connu pour 1 autre'),
        ),
      );
      await tapAndSettle(tester, inCard(title, 'Voir les conversions'));
      expect(says('Coût : 3,52 €'), findsOneWidget);
      expect(find.textContaining('Dar Zarrouk'), findsOneWidget);
      final taken = await newestAt(tester, store, 'Dar Zarrouk');
      await tester.runAsync(
        () => store.entries.delete(taken.id!, testChange()),
      );
      await letLedgerWork(tester);
      expect(find.textContaining('Dar Zarrouk'), findsNothing);
      expect(says('1 conversion en 30 jours'), findsOneWidget);
      expect(says('Coût : 3,00 €'), findsOneWidget);
    });

    testWidgets('entries without a category are said again only once ten more '
        'came', (tester) async {
      final store = await missing(tester);
      const title = 'Sans catégorie';
      Future<void> more(int count) async {
        await tester.runAsync(
          () async => await store.entries.save([
            for (var at = 0; at < count; at++)
              Payment(
                accountId: (await store.accounts.watch().first).first.id!,
                day: testDay,
                amount: Money(-700, Currency.of('EUR')),
                splits: [Split(amount: Money(-700, Currency.of('EUR')))],
              ),
          ], testChange()),
        );
        await letLedgerWork(tester);
      }

      expect(said(tester, title), contains('n’ont pas de catégorie'));
      await tapAndSettle(tester, inCard(title, 'Masquer'));
      expect(find.text(title), findsNothing);
      await more(9);
      expect(find.text(title), findsNothing);
      await more(1);
      expect(find.text(title), findsOneWidget);
      await tapAndSettle(tester, inCard(title, 'Voir les opérations'));
      expect(says('n’ont pas de catégorie'), findsOneWidget);
    });

    for (final (left, isForgotten) in [(11, false), (10, true)]) {
      testWidgets('that $left are left ${isForgotten ? 'forgets' : 'keeps'} '
          'that they were put away', (tester) async {
        final store = await missing(tester);
        const title = 'Sans catégorie';
        await tapAndSettle(tester, inCard(title, 'Masquer'));
        await letLedgerWork(tester);
        Future<List<Entry>> waiting() async =>
            (await store.entries
                    .watchFound(
                      const EntryFilter(isUncategorised: true),
                      limit: 99,
                    )
                    .first)
                .entries;
        await tester.runAsync(() async {
          final all = await waiting();
          await store.entries.deleteAll([
            for (final one in all.skip(left)) one.id!,
          ], testChange());
        });
        await letLedgerWork(tester);
        await tester.pumpAndSettle();
        await letLedgerWork(tester);
        final kept = await readLedger(
          tester,
          store.settings.read(.insightsPutAway),
        );
        expect(kept, isForgotten ? isNull : contains('uncategorised'));
      });
    }

    testWidgets('cash that nobody counted for long leads to its count, and is '
        'not said once that is done', (tester) async {
      final store = await missing(tester);
      expect(
        said(tester, 'Tirelire'),
        contains('Aucun comptage depuis le 3 oct.'),
      );
      expect(find.text('Espèces'), findsNothing);
      await tapAndSettle(tester, inCard('Tirelire', 'Compter'));
      expect(find.byType(CountScreen), findsOneWidget);
      final purse = await tester.runAsync(
        () async => (await store.accounts.watch().first).firstWhere(
          (one) => one.name == 'Tirelire',
        ),
      );
      expect(purse!.openingDay, Day(2026, 10, 3));
    });
  });
}

Future<Payment> newestAt(
  WidgetTester tester,
  Store store,
  String payee,
) async => (await entries(
  tester,
  store,
)).whereType<Payment>().firstWhere((entry) => entry.payee == payee);
