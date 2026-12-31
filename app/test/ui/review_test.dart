import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/insights/review_screen.dart';
import 'package:expense_manager/ui/insights/suggestion_card.dart';
import 'package:expense_manager/ui/series/series_form.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// The whole page at once.
const _tall = Size(412, 5000);

const _headset = 'Casque audio';
const _tickets = 'Billets du concert';
const _films = 'Films en ligne';
const _gym = 'Salle Vauban';

/// Was it worth it, and is it used, as the user meets it (`SCR-019`). Today is
/// Tuesday 22 December 2026.
void main() {
  Future<Store> open(
    WidgetTester tester, {
    Future<void> Function(Store) ledger = fillReview,
    bool isPage = true,
  }) async {
    final store = await showApp(tester, ledger: ledger, phone: _tall);
    await tapAndSettle(tester, find.byIcon(Icons.lightbulb_outline));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    if (isPage) await tapAndSettle(tester, find.text('Répondre'));
    return store;
  }

  /// The question about [name], with its answers.
  Finder row(String name) => find
      .ancestor(
        of: find.text(name),
        matching: find.byWidgetPredicate((one) => one.key is ValueKey<String?>),
      )
      .first;

  Finder answers(String name, String answer) =>
      find.descendant(of: row(name), matching: find.text(answer));

  Finder tells(String name, String text) =>
      find.descendant(of: row(name), matching: says(text));

  Future<void> give(WidgetTester tester, String name, String answer) async {
    await tapAndSettle(tester, answers(name, answer));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  bool isGiven(WidgetTester tester, String name, String answer) => tester
      .widget<ChoiceChip>(
        find.ancestor(
          of: answers(name, answer),
          matching: find.byType(ChoiceChip),
        ),
      )
      .selected;

  Future<Map<String, Map<Month, Used>>> uses(
    WidgetTester tester,
    Store store,
  ) => readLedger(tester, store.ratings.watchUses().first);

  Future<String> idOf(WidgetTester tester, Store store, String payee) async =>
      (await readLedger(
        tester,
        store.series.watch(testDay).first,
      )).singleWhere((one) => one.payee == payee).id;

  testWidgets('waits among what is worth knowing, until it has its answers', (
    tester,
  ) async {
    await open(tester, isPage: false);
    expect(
      find.text('5 questions sur vos achats et vos abonnements'),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.text('Répondre'));
    for (final name in [_headset, _tickets, 'Librairie Kléber']) {
      await give(tester, name, 'Passer');
    }
    await give(tester, _films, 'Souvent');
    await give(tester, _gym, 'Parfois');
    // It stays as it is while it is open: an answer can be changed.
    expect(isGiven(tester, _films, 'Souvent'), isTrue);
    expect(isGiven(tester, _headset, 'Passer'), isTrue);
    await tapAndSettle(tester, find.byType(BackButton));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.byType(ReviewCard), findsNothing);
    // It asks no more, and can be opened again while the week lasts.
    await tapAndSettle(tester, find.text('Votre semaine'));
    await give(tester, _films, 'Jamais');
    expect(isGiven(tester, _films, 'Jamais'), isTrue);
  });

  testWidgets('asks about purchases of choice only, the largest first', (
    tester,
  ) async {
    final store = await open(tester);
    expect(find.text('Pharmacie du Port'), findsNothing);
    expect(find.text('Café du Théâtre'), findsNothing);
    expect(
      find.text('Vos plus gros achats, du 14 déc. au 20 déc.'),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(find.text(_headset)).dy,
      lessThan(tester.getTopLeft(find.text(_tickets)).dy),
    );
    await give(tester, _headset, 'Je regrette');
    expect(isGiven(tester, _headset, 'Je regrette'), isTrue);
    await give(tester, _headset, 'Oui');
    expect(isGiven(tester, _headset, 'Je regrette'), isFalse);
    expect(isGiven(tester, _headset, 'Oui'), isTrue);
    final id = (await entries(
      tester,
      store,
    )).whereType<Payment>().singleWhere((one) => one.payee == _headset).id!;
    expect(await readLedger(tester, store.ratings.watchJudged(id).first), (
      judgement: Judgement.worthIt,
    ));
    // What it cost is not known any more: no amount is said of it.
    expect(tells(_headset, 'taux'), findsNothing);
    final kept = (await entries(
      tester,
      store,
    )).whereType<Payment>().singleWhere((one) => one.payee == _headset);
    await tester.runAsync(
      () => store.entries.save([
        Payment(
          id: id,
          accountId: kept.accountId,
          day: kept.day,
          amount: Money.zero(kept.amount.currency),
          splits: [
            Split(
              amount: Money.zero(kept.amount.currency),
              categoryId: kept.splits.single.categoryId,
            ),
          ],
          payee: _headset,
          foreign: ForeignAmount(
            original: Money(-9000, Currency.of('CHF')),
            status: FxStatus.unconverted,
          ),
        ),
      ], testChange()),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(tells(_headset, 'coût pas encore connu'), findsOneWidget);
    expect(tells(_headset, '€'), findsNothing);
    // The purchase itself is one touch away.
    await tapAndSettle(tester, find.text(_headset));
    expect(find.byType(EntryScreen), findsOneWidget);
  });

  testWidgets('names what each answer is about to a screen reader', (
    tester,
  ) async {
    await open(tester);
    for (final name in [_headset, _tickets]) {
      expect(find.bySemanticsLabel('$name\u00a0: Oui'), findsOneWidget);
    }
    for (final name in [_films, _gym]) {
      expect(find.bySemanticsLabel('$name\u00a0: Souvent'), findsOneWidget);
      expect(
        find.bySemanticsLabel('$name\u00a0: Ne plus demander'),
        findsOneWidget,
      );
    }
  });

  testWidgets('says what one use cost, once a number is typed', (tester) async {
    final store = await open(tester);
    expect(tells(_films, '13,49 € par mois'), findsOneWidget);
    await give(tester, _films, 'Un nombre de fois');
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).enabled,
      isFalse,
    );
    await tester.enterText(find.byType(TextField), '4');
    await tester.pump();
    await tapAndSettle(tester, find.byType(FilledButton));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(
      tells(_films, '13,49 € par mois\n4 fois : 3,37 € à chaque fois'),
      findsOneWidget,
    );
    expect(isGiven(tester, _films, '4 fois'), isTrue);
    final id = await idOf(tester, store, _films);
    expect(
      (await uses(tester, store))[id]![const Month(2026, 11)]!.use!.times,
      4,
    );
    // None at all is no division.
    await give(tester, _films, '4 fois');
    await tester.enterText(find.byType(TextField), '0');
    await tester.pump();
    await tapAndSettle(tester, find.byType(FilledButton));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(tells(_films, 'à chaque fois'), findsNothing);
    expect(isGiven(tester, _films, 'Aucune fois'), isTrue);
  });

  testWidgets('stops asking about one subscription, and can be taken back', (
    tester,
  ) async {
    final store = await open(tester);
    await give(tester, _gym, 'Ne plus demander');
    expect(find.text(_gym), findsNothing);
    expect(find.text(_films), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.text(_gym), findsOneWidget);
    expect(await uses(tester, store), hasLength(1));
  });

  testWidgets('is not there once its switch is off', (tester) async {
    await open(tester, isPage: false);
    await tapAndSettle(tester, find.byIcon(Icons.tune));
    await findAndTap(
      tester,
      find.widgetWithText(SwitchListTile, 'Votre semaine'),
    );
    await tapAndSettle(tester, find.byType(BackButton));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.byType(ReviewCard), findsNothing);
  });

  testWidgets('leads to what can be done of a subscription nobody uses', (
    tester,
  ) async {
    final store = await open(tester, ledger: fillUnused, isPage: false);
    final card = find.ancestor(
      of: find.text(_films),
      matching: find.byType(SuggestionCard),
    );
    expect(card, findsOneWidget);
    expect(
      find.descendant(
        of: card,
        matching: find.textContaining(
          'ne pas l’avoir utilisé en octobre 2026 ni en novembre 2026',
        ),
      ),
      findsOneWidget,
    );
    await tapAndSettle(
      tester,
      find.descendant(of: card, matching: find.text('C’est résilié')),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(card, findsNothing);
    final films = (await readLedger(
      tester,
      store.series.watch(testDay).first,
    )).singleWhere((one) => one.payee == _films);
    expect(films.endedOn, testDay);
  });

  testWidgets('goes on while what it leads to is quiet', (tester) async {
    await open(
      tester,
      isPage: false,
      ledger: (store) async {
        await fillUnused(store);
        final current = (await store.accounts.watch().first).first.id!;
        for (final name in ['Un', 'Deux']) {
          final id = await comesBack(
            store,
            accountId: current,
            payee: name,
            price: Money(500, Currency.of('EUR')),
            first: Day(2026, 10, 5),
          );
          for (final month in const [Month(2026, 10), Month(2026, 11)]) {
            await store.ratings.tellUse(
              id,
              month,
              const Use.level(UseLevel.never),
              testChange(),
            );
          }
        }
      },
    );
    for (final name in [_films, 'Un', 'Deux']) {
      await findAndTap(
        tester,
        find.descendant(
          of: find.ancestor(
            of: find.text(name),
            matching: find.byType(SuggestionCard),
          ),
          matching: find.text('Pas maintenant'),
        ),
      );
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
    }
    expect(find.byType(ReviewCard), findsOneWidget);
    await findAndTap(tester, find.text('Ce qui est signalé'));
    expect(
      says('Abonnements non utilisés : en pause jusqu’au 22 mars 2027'),
      findsOneWidget,
    );
  });

  testWidgets('has its switch in the form of a subscription, and of no bill', (
    tester,
  ) async {
    await open(tester);
    await tapAndSettle(tester, find.text(_films));
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined).first);
    expect(find.byType(SeriesForm), findsOneWidget);
    final asks = find.widgetWithText(
      SwitchListTile,
      'Demander si vous l’utilisez',
    );
    await findAndTap(tester, asks);
    expect(tester.widget<SwitchListTile>(asks).value, isFalse);
    await save(tester);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.text(_gym), findsOneWidget);
    expect(find.text(_films), findsNothing);
  });
}
