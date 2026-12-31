import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/foresight/shortfall_screen.dart';
import 'package:expense_manager/ui/insights/insights_card.dart';
import 'package:expense_manager/ui/insights/savings_screen.dart';
import 'package:expense_manager/ui/insights/suggestion_card.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/series/series_form.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// The whole page at once.
const _tall = Size(412, 5000);

const _trial = 'Dessins en ligne';
const _gym = 'Salle Vauban';
const _saving = 'Vers\u00a0: Livret';
const _cinema = 'Ciné+';
const _parking = 'Parking Gambetta';
const _tickets = 'Billets du concert';
const _insurance = 'Assurance auto';

/// What could be done, as the user meets it (`SCR-016`). Today is Tuesday 22
/// December 2026.
void main() {
  Future<Store> open(
    WidgetTester tester, {
    Future<void> Function(Store) ledger = fillSuggestions,
    bool isTab = true,
  }) async {
    final store = await showApp(tester, ledger: ledger, phone: _tall);
    if (isTab) {
      await tapAndSettle(tester, find.byIcon(Icons.lightbulb_outline));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
    }
    return store;
  }

  String plain(String text) => text.replaceAll(RegExp('[\u00a0\u202f]'), ' ');

  /// The card that is about [name].
  Finder card(String name) =>
      find.ancestor(of: find.text(name), matching: find.byType(SuggestionCard));

  String said(WidgetTester tester, String name) => plain(
    tester
        .widgetList<Text>(
          find.descendant(of: card(name), matching: find.byType(Text)),
        )
        .map((text) => text.data ?? '')
        .join(' | '),
  );

  List<String> names(WidgetTester tester) => [
    for (final one in tester.widgetList<SuggestionCard>(
      find.byType(SuggestionCard),
    ))
      (tester
              .widgetList<Text>(
                find.descendant(
                  of: find.byWidget(one),
                  matching: find.byType(Text),
                ),
              )
              .first
              .data ??
          ''),
  ];

  Future<void> touch(WidgetTester tester, String name, String button) async {
    await findAndTap(
      tester,
      find.descendant(of: card(name), matching: find.text(button)),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  Future<void> more(WidgetTester tester, String name, String choice) async {
    await findAndTap(
      tester,
      find.descendant(of: card(name), matching: find.byTooltip('Autres choix')),
    );
    await tapAndSettle(tester, find.text(choice));
  }

  Future<void> undo(WidgetTester tester) async {
    await tapAndSettle(tester, find.text('Annuler'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  Future<List<KeptSuggestion>> kept(WidgetTester tester, Store store) =>
      readLedger(tester, store.suggestions.watch().first);

  Future<Followed> series(WidgetTester tester, Store store, String payee) =>
      readLedger(
        tester,
        store.series
            .watch(testDay)
            .first
            .then((all) => all.firstWhere((one) => one.payee == payee)),
      );

  testWidgets('says each thing, those with a near date first', (tester) async {
    final store = await open(tester);
    expect(names(tester), [_trial, _saving, _gym, _cinema, _parking, _tickets]);
    expect(
      said(tester, _trial),
      contains(
        'L’essai se termine le 24 déc., puis coûte 9,99 €.\n'
        'Chaque mois, le 25\nEnviron 119,88 € sur un an.',
      ),
    );
    expect(
      said(tester, _gym),
      contains(
        'Le 28 déc. est le dernier jour pour résilier avant le '
        'renouvellement à 29,90 €.\nEnviron 358,80 € sur un an.',
      ),
    );
    expect(
      said(tester, _cinema),
      contains('Sur un an, environ 24,00 € de plus.'),
    );
    expect(said(tester, _parking), contains('2 paiements de 12,00 €'));
    expect(
      said(tester, _tickets),
      contains('84,00 € du 12 nov. : ce n’est pas encore revenu.'),
    );
    // Each of them is kept as shown.
    final all = await kept(tester, store);
    expect(all, hasLength(6));
    expect(all.map((one) => one.state).toSet(), {SuggestionState.shown});
  });

  for (final (start, isFull) in [
    (DateTime.monday, false),
    (DateTime.sunday, true),
  ]) {
    testWidgets('three were shown on Sunday, a week begins on $start', (
      tester,
    ) async {
      await open(
        tester,
        ledger: (store) async {
          await fillSuggestions(store);
          final sunday = testChange(on: Day(2026, 12, 20));
          await store.suggestions.settle(
            shown: [
              for (final of in (await store.series.watch(testDay).first).take(
                3,
              ))
                Candidate(
                  kind: .unused,
                  target: of.id,
                  pocket: Currency.of('EUR'),
                ),
            ],
            over: const [],
            change: sunday,
          );
          await store.identity.startWeeksOn(start, sunday);
        },
      );
      // Those with a near date are not counted.
      expect(names(tester), contains(_trial));
      expect(card(_tickets), isFull ? findsNothing : findsOneWidget);
    });
  }

  testWidgets('the first page shows three of them, and keeps none', (
    tester,
  ) async {
    final store = await open(tester, isTab: false);
    final lines = find.descendant(
      of: find.byType(InsightsCard),
      matching: find.byType(LedgerTile),
    );
    expect(
      [for (final tile in tester.widgetList<LedgerTile>(lines)) tile.title],
      [_trial, _saving, _gym],
    );
    expect(await kept(tester, store), isEmpty);
    await findAndTap(tester, lines.first);
    expect(card(_trial), findsOneWidget);
  });

  group('one touch, and it is undone', () {
    testWidgets('a trial that was cancelled ends', (tester) async {
      final store = await open(tester);
      await touch(tester, _trial, 'C’est résilié');
      expect(card(_trial), findsNothing);
      expect((await series(tester, store, _trial)).endedOn, Day(2026, 12, 22));
      await undo(tester);
      expect((await series(tester, store, _trial)).endedOn, isNull);
      expect(card(_trial), findsOneWidget);
    });

    testWidgets('a trial that is kept changes nothing', (tester) async {
      final store = await open(tester);
      await touch(tester, _trial, 'Je le garde');
      expect(card(_trial), findsNothing);
      expect((await series(tester, store, _trial)).endedOn, isNull);
    });

    testWidgets('a subscription is over on the last day of what was agreed', (
      tester,
    ) async {
      final store = await open(tester);
      await touch(tester, _gym, 'C’est résilié');
      expect((await series(tester, store, _gym)).endedOn, Day(2027, 1, 6));
      await undo(tester);
      expect((await series(tester, store, _gym)).endedOn, isNull);
    });

    testWidgets('it comes back on the last day to cancel', (tester) async {
      final store = await open(tester);
      await touch(tester, _gym, 'Me le redire le 28 déc.');
      expect(card(_gym), findsNothing);
      final one = (await kept(
        tester,
        store,
      )).singleWhere((one) => one.kind == .cancelBy);
      expect(one.state, SuggestionState.snoozed);
      expect(one.until, Day(2026, 12, 28));
      await undo(tester);
      expect(card(_gym), findsOneWidget);
    });

    testWidgets('savings are skipped once', (tester) async {
      final store = await open(tester);
      await touch(tester, _saving, 'Sauter cette fois');
      final next = await readLedger(
        tester,
        store.series
            .watch(testDay)
            .first
            .then(
              (all) => all
                  .firstWhere((one) => one.facts.kind == .transfer)
                  .next!
                  .day,
            ),
      );
      expect(next, Day(2027, 1, 27));
      await undo(tester);
      expect(card(_saving), findsOneWidget);
    });

    testWidgets('a new price is kept', (tester) async {
      final store = await open(tester);
      await touch(tester, _cinema, 'Garder ce prix');
      final eur = Currency.of('EUR');
      expect(
        (await series(tester, store, _cinema)).terms.price,
        Money(1799, eur),
      );
      await undo(tester);
      expect(
        (await series(tester, store, _cinema)).terms.price,
        Money(1599, eur),
      );
      expect(card(_cinema), findsOneWidget);
    });

    testWidgets('a subscription is to be left', (tester) async {
      final store = await open(tester);
      await touch(tester, _cinema, 'Je compte résilier');
      await tapAndSettle(tester, find.text('OK'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(
        (await series(tester, store, _cinema)).facts.plannedEndOn,
        isNotNull,
      );
      expect(card(_cinema), findsNothing);
      await undo(tester);
      expect((await series(tester, store, _cinema)).facts.plannedEndOn, isNull);
    });

    testWidgets('closing the calendar answers nothing', (tester) async {
      await open(tester);
      await touch(tester, _cinema, 'Je compte résilier');
      await tapAndSettle(tester, find.text('Annuler'));
      expect(card(_cinema), findsOneWidget);
      // The button still works.
      await touch(tester, _cinema, 'Garder ce prix');
      expect(card(_cinema), findsNothing);
    });

    testWidgets('a payment made twice is expected back', (tester) async {
      final store = await open(tester);
      await touch(tester, _parking, 'C’est une erreur');
      expect(card(_parking), findsNothing);
      Future<int> expected() => readLedger(
        tester,
        store.entries
            .watchLatest(limit: 99)
            .first
            .then(
              (all) => all
                  .whereType<Payment>()
                  .where((one) => one.payee == _parking && one.isExpectedBack)
                  .length,
            ),
      );
      expect(await expected(), 1);
      await undo(tester);
      expect(await expected(), 0);
      expect(card(_parking), findsOneWidget);
    });

    testWidgets('a mark that was there stays when the answer is taken back', (
      tester,
    ) async {
      final store = await open(tester);
      Future<List<Payment>> twice() => readLedger(
        tester,
        store.entries
            .watchLatest(limit: 99)
            .first
            .then(
              (all) => [
                for (final one in all)
                  if (one case Payment(payee: _parking)) one,
              ],
            ),
      );
      for (final one in await twice()) {
        await readLedger(
          tester,
          store.repayments.expect(one.id!, testChange(), isExpected: true),
        );
      }
      await tester.pumpAndSettle();
      await touch(tester, _parking, 'C’est une erreur');
      await undo(tester);
      expect((await twice()).every((one) => one.isExpectedBack), isTrue);
    });

    testWidgets('a payment that is right is not asked about again', (
      tester,
    ) async {
      final store = await open(tester);
      await touch(tester, _parking, 'Tout est juste');
      expect(card(_parking), findsNothing);
      await undo(tester);
      expect(card(_parking), findsOneWidget);
      expect((await kept(tester, store)).map((one) => one.state).toSet(), {
        SuggestionState.shown,
      });
    });

    testWidgets('money that is awaited is asked about in two weeks', (
      tester,
    ) async {
      final store = await open(tester);
      await touch(tester, _tickets, 'Dans deux semaines');
      final one = (await kept(
        tester,
        store,
      )).singleWhere((one) => one.kind == .awaited);
      expect(one.until, Day(2027, 1, 5));
    });
  });

  testWidgets('two touches are one answer', (tester) async {
    final store = await open(tester);
    final button = find.descendant(
      of: card(_trial),
      matching: find.text('C’est résilié'),
    );
    await tester.tap(button);
    await tester.tap(button);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      (await kept(tester, store)).where((one) => one.kind == .trial),
      hasLength(1),
    );
  });

  testWidgets('money that came back is chosen in the purchase', (tester) async {
    await open(tester);
    await touch(tester, _tickets, 'C’est revenu');
    expect(find.byType(EntryScreen), findsOneWidget);
  });

  group('not now', () {
    testWidgets('it is quiet for ninety days', (tester) async {
      final store = await open(tester);
      await touch(tester, _cinema, 'Pas maintenant');
      expect(card(_cinema), findsNothing);
      final one = (await kept(
        tester,
        store,
      )).singleWhere((one) => one.kind == .price);
      expect(one.state, SuggestionState.dismissed);
      expect(one.impact, Money(2400, Currency.of('EUR')));
      expect(find.textContaining('22 mars 2027'), findsOneWidget);
    });

    testWidgets('three times in a row pauses the kind, which can come back', (
      tester,
    ) async {
      final store = await open(
        tester,
        ledger: (store) async {
          await fillSuggestions(store);
          final account = (await store.accounts.watch().first).first.id!;
          for (final name in ['Un', 'Deux']) {
            final one = await comesBack(
              store,
              accountId: account,
              payee: name,
              price: Money(500, Currency.of('EUR')),
              first: Day(2026, 11, 25),
              trial: (
                endsOn: Day(2026, 12, 24),
                price: Money(0, Currency.of('EUR')),
              ),
            );
            expect(one, isNotEmpty);
          }
        },
      );
      await touch(tester, 'Un', 'Pas maintenant');
      await touch(tester, 'Deux', 'Pas maintenant');
      expect(card(_trial), findsOneWidget);
      await touch(tester, _trial, 'Pas maintenant');
      expect(
        tester
            .widgetList<Text>(find.byType(Text))
            .map((text) => plain(text.data ?? ''))
            .where((text) => text.contains('22 mars 2027'))
            .single,
        contains('Trois'),
      );
      await findAndTap(tester, find.text('Ce qui est signalé'));
      final paused = find.textContaining('En pause');
      expect(paused, findsOneWidget);
      await findAndTap(tester, find.text('Reprendre'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(paused, findsNothing);
      await undo(tester);
      expect(paused, findsOneWidget);
      expect(await kept(tester, store), isNotEmpty);
    });
  });

  group('the menu', () {
    testWidgets('says why, and leads to what it rests on', (tester) async {
      await open(tester);
      for (final (name, button, page) in [
        (_trial, 'Voir l’échéance', SeriesScreen),
        (_saving, 'Voir ce qui manquerait', ShortfallScreen),
      ]) {
        await more(tester, name, 'Pourquoi cette suggestion\u00a0?');
        await tapAndSettle(tester, find.text(button));
        expect(find.byType(page), findsOneWidget);
        await tapAndSettle(tester, find.byType(BackButton));
      }
    });

    testWidgets('a kind that is not wanted goes, until it is', (tester) async {
      await open(tester);
      await more(tester, _trial, 'Ne plus proposer ce type');
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(card(_trial), findsNothing);
      expect(card(_gym), findsOneWidget);
      await undo(tester);
      expect(card(_trial), findsOneWidget);
    });
  });

  group('the charge of a year', () {
    testWidgets('is set aside with a transfer that ends', (tester) async {
      final store = await open(tester, ledger: fillYearly);
      expect(names(tester), [_insurance]);
      expect(
        said(tester, _insurance),
        contains(
          '480,00 € à payer le 15 avr. 2027 : mettre 160,00 € de côté chaque '
          'mois, 3 fois, couvre cette somme.',
        ),
      );
      await touch(tester, _insurance, 'Mettre de côté');
      expect(find.byType(SeriesForm), findsOneWidget);
      await save(tester);
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      final made = await readLedger(
        tester,
        store.series
            .watch(testDay)
            .first
            .then((all) => all.firstWhere((o) => o.facts.kind == .transfer)),
      );
      expect(made.facts.name, 'De côté pour $_insurance');
      expect(made.terms.price, Money(16000, Currency.of('EUR')));
      expect(made.agreed.first, Day(2027, 1, 15));
      expect(made.endedOn, Day(2027, 4, 14));
      expect(card(_insurance), findsNothing);
      await undo(tester);
      expect(card(_insurance), findsOneWidget);
    });

    testWidgets('leaving the form answers nothing', (tester) async {
      await open(tester, ledger: fillYearly);
      await touch(tester, _insurance, 'Mettre de côté');
      await tapAndSettle(tester, find.byType(CloseButton));
      expect(card(_insurance), findsOneWidget);
    });
  });

  testWidgets('a trial of a year ends each sentence once', (tester) async {
    await open(
      tester,
      ledger: (store) async {
        await fillAhead(store);
        final eur = Currency.of('EUR');
        await comesBack(
          store,
          accountId: (await store.accounts.watch().first).single.id!,
          payee: 'Cartes du monde',
          price: Money(4900, eur),
          first: Day(2026, 12, 25),
          recurrence: const Yearly(month: 12, day: 25),
          trial: (endsOn: Day(2026, 12, 24), price: Money(0, eur)),
        );
      },
    );
    expect(
      said(tester, 'Cartes du monde'),
      contains('Chaque année, le 25 déc.\nEnviron 49,00 € sur un an.'),
    );
  });

  group('what came of it', () {
    testWidgets('a lower price that is not charged says so', (tester) async {
      await open(
        tester,
        ledger: (store) async {
          await fillAhead(store);
          final eur = Currency.of('EUR');
          final id = (await store.accounts.watch().first).single.id!;
          Future<void> paid(Day day) => store.entries.save([
            Payment(
              accountId: id,
              day: day,
              amount: Money(-1099, eur),
              splits: [Split(amount: Money(-1099, eur))],
              payee: 'Musique en ligne',
            ),
          ], testChange());
          await paid(Day(2026, 11, 20));
          final series = await comesBack(
            store,
            accountId: id,
            payee: 'Musique en ligne',
            price: Money(1099, eur),
            first: Day(2026, 11, 20),
          );
          final of = (await store.series.watch(testDay).first).firstWhere(
            (one) => one.id == series,
          );
          await store.series.change(
            series,
            of.facts,
            testChange(),
            agreed: (
              first: Day(2026, 12, 20),
              recurrence: const Monthly(day: 20),
              price: Money(899, eur),
              accountId: id,
              toAccountId: null,
              payee: of.payee,
              isAmountVariable: false,
              careful: null,
              isChargeUnknown: false,
              trial: null,
            ),
          );
          await paid(Day(2026, 12, 20));
        },
      );
      await findAndTap(tester, find.text('Résultat de vos choix'));
      expect(
        says('Pas confirmé : aucun paiement n’est encore arrivé à ce prix.'),
        findsOneWidget,
      );
    });

    testWidgets('nothing is said before something was done', (tester) async {
      await open(tester);
      await findAndTap(tester, find.text('Résultat de vos choix'));
      expect(find.byType(SavingsScreen), findsOneWidget);
      expect(find.byType(LedgerTile), findsNothing);
    });

    testWidgets('it is said with what the payments show', (tester) async {
      await open(tester, ledger: fillSavings);
      await findAndTap(tester, find.text('Résultat de vos choix'));
      final lines = {
        for (final tile in tester.widgetList<LedgerTile>(
          find.byType(LedgerTile),
        ))
          plain(tile.title): plain(tile.subtitle ?? ''),
      };
      expect(lines, {
        'Euro': '',
        'Presse du soir':
            'Terminé le 15 déc.\n'
            'À vérifier : jusqu’au 3 janv. 2027, aucun paiement ne doit '
            'arriver.',
        'Club Azur':
            'Terminé le 10 nov.\nPas confirmé : un paiement est encore arrivé.',
        'Musique en ligne': 'Terminé le 30 oct.\n21,98 € économisés à ce jour.',
        'Revue Lune':
            'Terminé le 25 oct.\n'
            'Débité de nouveau le 20 déc., après 12,90 € comptés.',
      });
      // Only what still holds is added up.
      final total = tester.widget<LedgerTile>(find.byType(LedgerTile).first);
      expect(total.money, Money(2198, Currency.of('EUR')));
    });
  });

  testWidgets('a subscription that is charged again is said once', (
    tester,
  ) async {
    await open(tester, ledger: fillSavings);
    expect(find.text('Revue Lune'), findsOneWidget);
    await findAndTap(
      tester,
      find.descendant(
        of: find.ancestor(
          of: find.text('Revue Lune'),
          matching: find.byType(Card),
        ),
        matching: find.text('Masquer'),
      ),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.text('Revue Lune'), findsNothing);
  });

  testWidgets('the link to leave is copied, and nothing is opened', (
    tester,
  ) async {
    final copied = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') copied.add(call.arguments);
        return null;
      },
    );
    await open(
      tester,
      ledger: (store) async {
        await fillSuggestions(store);
        await store.payees.setCancelling(
          (await store.payees.watch().first)
              .singleWhere((one) => one.name == _gym)
              .id,
          url: 'https://example.org/bye',
          notes: null,
          change: testChange(),
        );
      },
    );
    await more(tester, _gym, 'Copier le lien pour résilier');
    expect(copied, hasLength(1));
  });
}
