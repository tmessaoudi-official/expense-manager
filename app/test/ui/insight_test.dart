import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ui/budget/budget_screen.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/insights/insight_open.dart';
import 'package:expense_manager/ui/insights/insights_card.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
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
    // The limits first, then the payments, the newest first.
    double top(String name) => tester.getTopLeft(find.text(name).first).dy;
    expect(top('Réparations'), lessThan(top(_parking)));
    expect(top(_parking), lessThan(top(_market)));
    expect(top(_market), lessThan(top(_cakes)));
  });

  testWidgets('an empty ledger is told that it learns', (tester) async {
    await open(tester, ledger: fillLedger);
    expect(says('Rien à signaler pour l’instant'), findsOneWidget);
    expect(find.text('Ce qui est signalé'), findsOneWidget);
    await tapAndSettle(tester, find.text('Ajouter une dépense'));
    expect(find.byType(EntryScreen), findsOneWidget);
  });

  testWidgets('opens the payments it is about', (tester) async {
    await open(tester);
    await tapAndSettle(tester, inCard(_market, 'Voir les paiements'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.byType(InsightEntriesScreen), findsOneWidget);
    expect(says('contre environ 29,98'), findsOneWidget);
    expect(find.byType(EntryTile), findsNWidgets(7));
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, inCard(_parking, 'Voir les paiements'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.byType(EntryTile), findsNWidgets(2));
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
    for (final name in [_market, _parking]) {
      await tapAndSettle(tester, inCard(name, 'C’est normal'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
    }
    await tapAndSettle(tester, inCard('Réparations', 'Masquer'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    await findAndTap(tester, find.text('Ce qui est signalé'));
    expect(says('3 conseils sont masqués'), findsOneWidget);
    await tapAndSettle(tester, find.text('Les signaler de nouveau'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(says('masqués'), findsNothing);
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.text(_market), findsOneWidget);
    expect(find.text(_parking), findsOneWidget);
  });

  testWidgets('one that was put away is told when it says something else', (
    tester,
  ) async {
    final store = await open(tester);
    await tapAndSettle(tester, inCard(_market, 'C’est normal'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.text(_market), findsNothing);
    final dear = await newestAt(tester, store, _market);
    await tester.runAsync(
      () => store.entries.save([
        Payment(
          id: dear.id,
          accountId: dear.accountId,
          day: dear.day,
          amount: Money(-18000, dear.amount.currency),
          splits: [Split(amount: Money(-18000, dear.amount.currency))],
          payee: _market,
        ),
      ], testChange()),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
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
    expect(says('Rien à signaler'), findsOneWidget);
    await tapAndSettle(tester, find.text('Ce qui est signalé'));
    await tapAndSettle(tester, find.text('Montants inhabituels'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.text(_market), findsOneWidget);
    expect(find.text(_cakes), findsNothing);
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
      [_parking, _market, _cakes],
      reason: 'the limits have their own card',
    );
    await findAndTap(tester, find.text('Voir les conseils'));
    expect(inCard(_market, 'C’est normal'), findsOneWidget);
    await tapAndSettle(tester, find.byIcon(Icons.home_outlined));
    await findAndTap(tester, odd.first);
    expect(find.byType(InsightEntriesScreen), findsOneWidget);
  });

  testWidgets('the first page has no card when there is nothing', (
    tester,
  ) async {
    await open(tester, ledger: fillBudget, isTab: false);
    expect(find.text('À vérifier'), findsNothing);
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
}

Future<Payment> newestAt(
  WidgetTester tester,
  Store store,
  String payee,
) async => (await entries(
  tester,
  store,
)).whereType<Payment>().firstWhere((entry) => entry.payee == payee);
