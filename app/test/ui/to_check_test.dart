import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/to_check.dart';
import 'package:expense_manager/ui/accounts/accounts_screen.dart';
import 'package:expense_manager/ui/accounts/count_screen.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/foresight/safe_figure.dart';
import 'package:expense_manager/ui/insights/suggestion_card.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/series/series_form.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:expense_manager/ui/series/to_check_card.dart';
import 'package:expense_manager/ui/series/upcoming_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// The whole page at once.
const _tall = Size(412, 4000);

final Currency _eur = Currency.of('EUR');

Money _euros(int minor) => Money(minor, _eur);

/// Amounts that nobody knows before their day, as the user meets them
/// (`OBL-009`).
void main() {
  Future<Store> open(
    WidgetTester tester, {
    Future<void> Function(Store) ledger = fillToCheck,
  }) => showApp(tester, ledger: ledger, phone: _tall);

  Finder card(String name) => find.descendant(
    of: find.byType(ToCheckCard),
    matching: find.widgetWithText(ToCheckTile, name),
  );

  Future<Followed> one(WidgetTester tester, Store store, String name) async =>
      (await readLedger(
        tester,
        store.series.watch(testDay).first,
      )).singleWhere((of) => of.payee == name);

  /// What the accounts page says of the only account.
  Future<LedgerTile> account(WidgetTester tester) async {
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.account_balance_outlined));
    return tester.widget<LedgerTile>(
      find
          .descendant(
            of: find.byType(AccountTile),
            matching: find.byType(LedgerTile),
          )
          .first,
    );
  }

  Future<void> undo(WidgetTester tester) =>
      tapAndSettle(tester, find.text('Annuler'));

  group('the first page', () {
    testWidgets('lists them, the oldest first', (tester) async {
      await open(tester);
      final tiles = tester
          .widgetList<ToCheckTile>(find.byType(ToCheckTile))
          .map((tile) => tile.asked.of.payee);
      expect(tiles, ['Eau', 'Employeur', 'Énergie']);
      expect(find.text('À vérifier'), findsOneWidget);
      // Of one of them nothing is counted.
      expect(says('Dimanche 20 décembre · non compté'), findsOneWidget);
    });

    testWidgets('counts the least of the salary and the most of the bill', (
      tester,
    ) async {
      await open(tester);
      final figure = find.byType(SafeFigure);
      // 600 + 2 100 − 160, and the water twice before the next salary.
      final safe = tester.widget<SafeFigure>(figure).ahead!.safe;
      expect(safe.safe, _euros(60000 + 210000 - 16000 - 2 * 4500));
      // What is held says the usual ones: 600 + 2 400 − 120.
      expect(
        find.descendant(
          of: figure,
          matching: says('2 880,00 € sur vos comptes'),
        ),
        findsOneWidget,
      );
      expect(says('3 montants à vérifier'), findsWidgets);
    });

    testWidgets('has nothing to say when nothing is asked', (tester) async {
      await open(tester, ledger: fillAhead);
      expect(find.text('À vérifier'), findsNothing);
      expect(find.byType(ToCheckTile), findsNothing);
    });
  });

  group('an answer', () {
    testWidgets('gives the real amount, and that is taken back', (
      tester,
    ) async {
      final store = await open(tester);
      await tapAndSettle(tester, card('Employeur'));
      await tapAndSettle(tester, find.text('Donner le montant exact'));
      expect(find.byType(EntryScreen), findsOneWidget);
      // The usual one is there, and the first key starts another.
      expect(amount('2_400 €'), findsOneWidget);
      await type(tester, '2315');
      await save(tester);
      final paid = await newest<Payment>(tester, store);
      expect((paid.amount, paid.day), (_euros(231500), Day(2026, 12, 21)));
      expect(card('Employeur'), findsNothing);
      expect((await one(tester, store, 'Employeur')).toCheck, isEmpty);
      final held = await account(tester);
      expect(held.money, _euros(60000 + 231500 - 12000));
    });

    testWidgets('says that the usual amount is right', (tester) async {
      final store = await open(tester);
      await tapAndSettle(tester, card('Employeur'));
      await tapAndSettle(tester, says('C’est bien 2 400,00 €'));
      final paid = await newest<Payment>(tester, store);
      expect((paid.amount, paid.day), (_euros(240000), Day(2026, 12, 21)));
      expect(card('Employeur'), findsNothing);
      await undo(tester);
      expect(card('Employeur'), findsOneWidget);
      expect(await entries(tester, store), isEmpty);
    });

    testWidgets('says that nothing came: asked again tomorrow', (tester) async {
      final store = await open(tester);
      await tapAndSettle(tester, card('Employeur'));
      await tapAndSettle(tester, find.text('Pas encore reçu'));
      expect(says('La question revient demain'), findsOneWidget);
      // It is in no balance until then.
      expect(card('Employeur'), findsNothing);
      expect(says('480,00 € sur vos comptes'), findsOneWidget);
      final of = (await readLedger(
        tester,
        store.series.watch(testDay.addDays(1)).first,
      )).singleWhere((of) => of.payee == 'Employeur');
      expect(of.toCheck.single.askedOn, testDay.addDays(1));
      await undo(tester);
      expect(card('Employeur'), findsOneWidget);
      expect(says('2 880,00 € sur vos comptes'), findsOneWidget);
    });

    testWidgets('of a bill says that it is not paid', (tester) async {
      await open(tester);
      await tapAndSettle(tester, card('Énergie'));
      expect(find.text('Pas encore payé'), findsOneWidget);
      expect(find.text('Pas encore reçu'), findsNothing);
      expect(says('C’est bien 120,00 €'), findsOneWidget);
    });

    testWidgets('is one of the entries', (tester) async {
      final store = await open(tester, ledger: fillMaybeIt);
      await tapAndSettle(tester, card('Employeur'));
      expect(find.text('Est-ce cette opération\u202f?'), findsWidgets);
      expect(find.text('Donner le montant exact'), findsNothing);
      await tapAndSettle(tester, find.text('Oui, c’est elle'));
      final of = await one(tester, store, 'Employeur');
      expect(of.toCheck, isEmpty);
      expect(
        of.dates.singleWhere((one) => one.day == Day(2026, 12, 21)).charged,
        _euros(231500),
      );
      expect(await entries(tester, store), hasLength(1));
    });

    testWidgets('is none of them: the amount is asked for', (tester) async {
      final store = await open(tester, ledger: fillMaybeIt);
      await tapAndSettle(tester, card('Employeur'));
      await tapAndSettle(tester, find.text('Non, c’est autre chose'));
      final asked = (await one(tester, store, 'Employeur')).toCheck.single;
      expect((asked.maybe, asked.estimate == null), (null, false));
      await tapAndSettle(tester, card('Employeur'));
      expect(find.text('Donner le montant exact'), findsOneWidget);
    });
  });

  group('an account', () {
    testWidgets('holds them, and says how many', (tester) async {
      await open(tester);
      final held = await account(tester);
      expect(held.money, _euros(60000 + 240000 - 12000));
      expect(held.subtitle, contains('3 montants à vérifier'));
      await tapAndSettle(tester, find.byType(AccountTile));
      expect(says('3 montants à vérifier'), findsOneWidget);
      expect(find.byType(ToCheckTile), findsNWidgets(3));
    });

    testWidgets('is counted without them', (tester) async {
      await open(
        tester,
        ledger: (store) => fillToCheck(store, type: AccountType.cash),
      );
      await account(tester);
      await tapAndSettle(tester, find.byType(AccountTile));
      await tapAndSettle(tester, find.byIcon(Icons.calculate_outlined));
      expect(find.byType(CountScreen), findsOneWidget);
      expect(says('600,00 € · Sans 3 montants à vérifier'), findsOneWidget);
    });
  });

  group('cash that was counted since', () {
    /// 600 are written down, and [found] are counted: the rest is in "Untracked
    /// cash". Then the user says that the usual amount of [name] is right.
    Future<Store> right(WidgetTester tester, String name, int found) async {
      final store = await open(
        tester,
        ledger: (store) async {
          await fillToCheck(store, type: AccountType.cash);
          await store.counts.save(
            (await store.accounts.watch().first).single.id!,
            counted: _euros(found),
            expected: _euros(60000),
            change: testChange(),
          );
        },
      );
      await tapAndSettle(tester, card(name));
      await tapAndSettle(tester, says('C’est bien'));
      return store;
    }

    Future<Money> held(WidgetTester tester, Store store) async =>
        (await readLedger(
          tester,
          store.accounts.watchBalances(testDay).first,
        )).single.balance;

    testWidgets('may hold it already: that is asked first', (tester) async {
      final store = await right(tester, 'Énergie', 40000);
      expect(says('en tenait-il déjà compte'), findsOneWidget);
      await tapAndSettle(tester, find.text('Oui, déjà compté'));
      expect(card('Énergie'), findsNothing);
      expect(await held(tester, store), _euros(40000));
      await undo(tester);
      expect(card('Énergie'), findsOneWidget);
      expect(await held(tester, store), _euros(40000));
    });

    testWidgets('did not hold it', (tester) async {
      final store = await right(tester, 'Employeur', 300000);
      await tapAndSettle(tester, find.text('Non'));
      expect(await held(tester, store), _euros(540000));
    });

    testWidgets('a question that is closed writes nothing', (tester) async {
      final store = await right(tester, 'Énergie', 40000);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(card('Énergie'), findsOneWidget);
      expect(await held(tester, store), _euros(40000));
    });
  });

  testWidgets('a second touch, before the first is seen, keeps the undo', (
    tester,
  ) async {
    final store = await open(tester);
    final page = tester.element(find.byType(ToCheckCard));
    final ref = page as WidgetRef;
    final Asked(:of, :check) = ref
        .read(askedProvider)
        .firstWhere((one) => one.of.payee == 'Énergie');
    final coming = (of: of, date: check.date);
    await tester.runAsync(() => sayRight(page, ref, coming));
    await tester.runAsync(() => sayRight(page, ref, coming));
    await letLedgerWork(tester);
    expect(says('Rien n’a été enregistré'), findsNothing);
    expect(card('Énergie'), findsNothing);
    await undo(tester);
    expect(card('Énergie'), findsOneWidget);
    expect((await one(tester, store, 'Énergie')).toCheck, hasLength(1));
  });

  testWidgets('a statement is compared without them, and says so', (
    tester,
  ) async {
    await open(tester);
    await account(tester);
    await tapAndSettle(tester, find.byType(AccountTile));
    await tapAndSettle(tester, find.text('Rapprocher d’un relevé'));
    expect(says('Sans 3 montants à vérifier'), findsOneWidget);
    await tapAndSettle(tester, find.text('Solde écrit sur le relevé'));
    await answer(tester, '700');
    expect(says('Sans 3 montants à vérifier'), findsOneWidget);
  });

  testWidgets('money that is apart says that some of it is to be checked', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: _tall,
      ledger: (store) async {
        await fillGiftCard(store);
        await store.series.create(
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
            first: testDay,
            recurrence: const Once(),
            price: _euros(1000),
            accountId: (await store.accounts.watch().first)
                .firstWhere((one) => one.name == 'Amazon')
                .id!,
            toAccountId: null,
            payee: 'Club Employeur',
            isAmountVariable: true,
            careful: null,
            isChargeUnknown: false,
            trial: null,
          ),
          testChange(),
        );
      },
    );
    final apart = says(
      'À part : 62,00 € utilisables à certains endroits · 1 montant à vérifier',
    );
    expect(apart, findsOneWidget);
    await openSetting(tester, Icons.account_balance_outlined);
    expect(apart, findsOneWidget);
  });

  testWidgets('what can be spent says what was added', (tester) async {
    await open(tester);
    await tapAndSettle(tester, find.byType(SafeFigure));
    expect(says('Sans 3 montants à vérifier'), findsOneWidget);
    expect(says('Ajouté, à vérifier'), findsOneWidget);
    expect(says('compté au plus bas'), findsOneWidget);
    expect(says('compté au plus haut'), findsOneWidget);
    expect(amount('+2_100,00 €'), findsOneWidget);
  });

  group('its form', () {
    Future<Store> edit(WidgetTester tester, String name) async {
      final store = await open(tester);
      await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
      await tapAndSettle(tester, find.widgetWithText(SeriesTile, name).first);
      await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
      expect(find.byType(SeriesForm), findsOneWidget);
      return store;
    }

    testWidgets('keeps what counts until the answer', (tester) async {
      final store = await edit(tester, 'Eau');
      expect(find.text('Montant habituel'), findsOneWidget);
      expect(find.text('Montant le plus haut'), findsOneWidget);
      expect(find.text('Montant le plus bas'), findsNothing);
      expect(find.text('Facultatif'), findsOneWidget);
      await tapAndSettle(tester, find.text('Compter ce montant dès sa date'));
      await tapAndSettle(tester, find.text('Montant le plus haut'));
      await answer(tester, '30');
      // A bill of 45 cannot be 30 at the most.
      expect(
        find.text('Le plus haut dépasse le montant habituel'),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('Montant le plus haut'));
      await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
      await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
      await answer(tester, '70');
      await save(tester);
      final of = await one(tester, store, 'Eau');
      expect(of.facts.isEstimateCounted, isTrue);
      expect(of.agreed.careful, _euros(7000));
    });

    testWidgets('asks nothing of an amount that is known', (tester) async {
      final store = await edit(tester, 'Employeur');
      expect(find.text('Montant le plus bas'), findsOneWidget);
      expect(says('2 100,00 €'), findsOneWidget);
      await tapAndSettle(tester, find.text('Le montant change à chaque fois'));
      expect(find.text('Montant le plus bas'), findsNothing);
      expect(find.text('Montant'), findsOneWidget);
      await save(tester);
      final of = await one(tester, store, 'Employeur');
      expect((of.agreed.careful, of.agreed.isAmountVariable), (null, false));
    });
  });

  group('the usual amount', () {
    testWidgets('that is no longer usual is proposed on its page', (
      tester,
    ) async {
      final store = await open(tester, ledger: fillUsual);
      await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
      await tapAndSettle(
        tester,
        find.widgetWithText(SeriesTile, 'Bureau').first,
      );
      expect(find.byType(SeriesScreen), findsOneWidget);
      expect(
        says(
          'Les 4 derniers montants sont autour de 2 302,50 €. Vous comptez '
          'sur 2 400,00 €.',
        ),
        findsOneWidget,
      );
      await tapAndSettle(tester, says('Compter sur 2 302,50 €'));
      expect((await one(tester, store, 'Bureau')).agreed.price, _euros(230250));
      expect(says('Un montant habituel plus juste'), findsNothing);
      await undo(tester);
      expect((await one(tester, store, 'Bureau')).agreed.price, _euros(240000));
    });

    testWidgets('that is no longer usual is among the suggestions', (
      tester,
    ) async {
      final store = await open(tester, ledger: fillUsual);
      await tapAndSettle(tester, find.byIcon(Icons.lightbulb_outline));
      final card = find.widgetWithText(SuggestionCard, 'Bureau');
      expect(card, findsOneWidget);
      await tapAndSettle(tester, says('Compter sur 2 302,50 €'));
      expect(card, findsNothing);
      expect((await one(tester, store, 'Bureau')).agreed.price, _euros(230250));
      await undo(tester);
      expect(card, findsOneWidget);
      expect((await one(tester, store, 'Bureau')).agreed.price, _euros(240000));
    });
  });
}
