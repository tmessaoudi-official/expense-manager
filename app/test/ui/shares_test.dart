import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ui/accounts/accounts_screen.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/entry/shares_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// Room for the whole form.
const _tall = Size(412, 1600);

/// An account that has limits, while something is paid with it (`LED-014`).
void main() {
  List<String> shares(WidgetTester tester) =>
      linesOf(tester, find.byType(SharesView));

  /// The form of a new purchase with the card, of [amount].
  Future<Store> payWithCard(
    WidgetTester tester,
    String amount, {
    Future<void> Function(Store) ledger = fillMealCard,
  }) async {
    final store = await showApp(tester, ledger: ledger, phone: _tall);
    await add(tester);
    await tapAndSettle(tester, chip('Compte courant'));
    await tapAndSettle(tester, find.text('Carte resto').last);
    await type(tester, amount);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    return store;
  }

  Future<Map<String, int>> balances(WidgetTester tester, Store store) async => {
    for (final held in await readLedger(
      tester,
      store.accounts.watchBalances(testDay).first,
    ))
      held.account.name: held.balance.minor,
  };

  group('the rest from another account', () {
    testWidgets('is shown before it is saved, and is one purchase', (
      tester,
    ) async {
      final store = await payWithCard(tester, '32');
      expect(shares(tester), [
        'Payé par deux comptes',
        'Carte resto : 10,00 €',
        'Compte courant : 22,00 €',
        'Il reste 10,00 € pour ce jour sur Carte resto.',
        'Le reste sur Compte courant',
        'Tout sur Carte resto',
      ]);
      final before = await balances(tester, store);
      await save(tester);
      final paid = await newest<Payment>(tester, store);
      expect((paid.amount.minor, paid.cover?.amount.minor), (-3200, 2200));
      final after = await balances(tester, store);
      expect(after['Carte resto']! - before['Carte resto']!, -1000);
      expect(after['Compte courant']! - before['Compte courant']!, -2200);
      expect(await entries(tester, store), hasLength(8));
    });

    testWidgets('is not asked for within the limits', (tester) async {
      final store = await payWithCard(tester, '10');
      expect(find.byType(SharesView), findsNothing);
      await save(tester);
      expect((await newest<Payment>(tester, store)).cover, isNull);
    });

    testWidgets('follows the amount, key by key', (tester) async {
      await payWithCard(tester, '11');
      expect(shares(tester), contains('Compte courant : 1,00 €'));
      await type(tester, '0');
      expect(shares(tester), contains('Compte courant : 100,00 €'));
    });

    testWidgets('waits to be seen when a key comes with the save', (
      tester,
    ) async {
      final store = await payWithCard(tester, '3');
      expect(find.byType(SharesView), findsNothing);
      await tester.tap(
        find.descendant(of: find.byType(Keypad), matching: find.text('2')),
      );
      // Before any frame.
      await save(tester);
      expect(shares(tester), contains('Compte courant : 22,00 €'));
      expect(await entries(tester, store), hasLength(7));
      await save(tester);
      final paid = await newest<Payment>(tester, store);
      expect((paid.amount.minor, paid.cover?.amount.minor), (-3200, 2200));
    });

    testWidgets('is brought into view at the largest text', (tester) async {
      await showApp(tester, ledger: fillMealCard, textScale: 2);
      await add(tester);
      await findAndTap(tester, chip('Compte courant'));
      await findAndTap(tester, find.text('Carte resto').last);
      final form = tester.state<ScrollableState>(
        find
            .ancestor(
              of: find.byType(ActionChip, skipOffstage: false).first,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      form.position.jumpTo(0);
      await tester.pumpAndSettle();
      await type(tester, '32');
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(find.textContaining('22,00').hitTestable(), findsOneWidget);
    });

    testWidgets('can be changed, given back, and left to the limits', (
      tester,
    ) async {
      final store = await payWithCard(tester, '32');
      await tapAndSettle(tester, find.text('Payé par deux comptes'));
      await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined).last);
      await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined).last);
      await answer(tester, '7');
      expect(shares(tester), [
        'Payé par deux comptes',
        'Carte resto : 25,00 €',
        'Compte courant : 7,00 €',
        'Le reste sur Compte courant',
        'Tout sur Carte resto',
        'Suivre les limites',
      ]);
      await tapAndSettle(tester, chip('Tout sur Carte resto'));
      expect(shares(tester), [
        'Payé par Carte resto',
        'Carte resto : 32,00 €',
        'Le reste sur Compte courant',
        'Suivre les limites',
      ]);
      await tapAndSettle(tester, chip('Suivre les limites'));
      expect(shares(tester), contains('Compte courant : 22,00 €'));
      await tapAndSettle(tester, chip('Tout sur Carte resto'));
      await save(tester);
      final paid = await newest<Payment>(tester, store);
      expect((paid.amount.minor, paid.cover), (-3200, null));
      expect((await balances(tester, store))['Carte resto'], 15000 - 4700);
    });

    testWidgets('can come from another one than usual', (tester) async {
      final store = await payWithCard(tester, '32');
      await tapAndSettle(tester, chip('Le reste sur Compte courant'));
      // Neither the account in dinars, nor the card itself.
      expect(find.text('Compte à Tunis'), findsNothing);
      await tapAndSettle(tester, find.text('Espèces').last);
      expect(shares(tester), contains('Espèces : 22,00 €'));
      final before = await balances(tester, store);
      await save(tester);
      final after = await balances(tester, store);
      expect(after['Espèces']! - before['Espèces']!, -2200);
      expect(after['Compte courant'], before['Compte courant']);
    });

    testWidgets('is all of it on a day the card does not work', (tester) async {
      final store = await payWithCard(
        tester,
        '32',
        ledger: (store) =>
            fillMealCard(store, closed: {DateTime.tuesday}, spent: 0),
      );
      expect(shares(tester), [
        'Payé par Compte courant',
        'Compte courant : 32,00 €',
        'Carte resto ne fonctionne pas le mardi.',
        'Le reste sur Compte courant',
        'Tout sur Carte resto',
      ]);
      await save(tester);
      final paid = await newest<Payment>(tester, store);
      final name = (await accounts(
        tester,
        store,
      )).firstWhere((one) => one.id == paid.accountId).name;
      expect(
        (name, paid.amount.minor, paid.cover),
        ('Compte courant', -3200, null),
      );
    });

    testWidgets('begins where the card is empty', (tester) async {
      await payWithCard(
        tester,
        '20',
        ledger: (store) => fillMealCard(store, spent: 0, held: 1200),
      );
      expect(
        shares(tester),
        containsAll([
          'Carte resto : 12,00 €',
          'Compte courant : 8,00 €',
          'Il reste 12,00 € sur Carte resto dans l’application.',
        ]),
      );
    });
  });

  group('a purchase beyond a limit that stops', () {
    testWidgets('says why, and is not saved before the user says so', (
      tester,
    ) async {
      final store = await payWithCard(
        tester,
        '32',
        ledger: fillMealCardStopped,
      );
      const why = 'Il reste 10,00 € pour ce jour sur Carte resto.';
      expect(shares(tester), [why]);
      await save(tester);
      expect(find.text('Carte resto ne paie pas tout'), findsOneWidget);
      await tapAndSettle(tester, find.text('Modifier'));
      expect(await entries(tester, store), hasLength(7));
      await save(tester);
      await tapAndSettle(tester, find.text('Payé quand même'));
      final paid = await newest<Payment>(tester, store);
      expect((paid.amount.minor, paid.cover), (-3200, null));
      expect((await balances(tester, store))['Carte resto'], 15000 - 4700);
    });

    testWidgets('is only told of what the card holds, and is saved', (
      tester,
    ) async {
      final store = await payWithCard(
        tester,
        '20',
        ledger: (store) =>
            fillMealCard(store, beyond: BeyondLimit.stop, spent: 0, held: 1200),
      );
      const told =
          'C’est plus que ce qu’il reste sur Carte resto dans l’application : '
          '12,00 €.';
      expect(find.byType(SharesView), findsNothing);
      expect(says(told), findsOneWidget);
      await save(tester);
      expect(find.text('Carte resto ne paie pas tout'), findsNothing);
      final paid = await newest<Payment>(tester, store);
      expect((paid.amount.minor, paid.cover), (-2000, null));
      // As it was saved, it is judged no more.
      await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
      await tapAndSettle(tester, find.byType(EntryTile).first);
      expect(find.byType(EntryScreen), findsOneWidget);
      expect(says('plus que ce qu’il reste'), findsNothing);
    });

    testWidgets('in another currency, even where another account could pay', (
      tester,
    ) async {
      final store = await payWithCard(tester, '3');
      await pick(tester, 'Dollar des États-Unis');
      await type(tester, '2');
      await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
      await answer(tester, '30');
      expect(shares(tester), [
        'Il reste 10,00 € pour ce jour sur Carte resto.',
      ]);
      await save(tester);
      await tapAndSettle(tester, find.text('Payé quand même'));
      final paid = await newest<Payment>(tester, store);
      expect((paid.amount.minor, paid.cover), (-3000, null));
    });
  });

  Future<Payment> zoubida(WidgetTester tester, Store store) async =>
      (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Zoubida');

  group('a purchase that two accounts paid', () {
    testWidgets('shows what each one paid in its own list', (tester) async {
      await showApp(tester, ledger: fillCovered, phone: _tall);
      List<String> tile() => linesOf(
        tester,
        find.ancestor(
          of: find.text('Chez Zoubida'),
          matching: find.byType(EntryTile),
        ),
      );
      await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
      expect(tile().join(' '), contains('Carte resto + Compte courant'));
      expect(tile().join(' '), contains('-32,00 €'));
      await tapAndSettle(tester, find.byIcon(Icons.home_outlined));
      for (final (name, own) in [
        ('Carte resto', '-10,00 €'),
        ('Compte courant', '-22,00 €'),
      ]) {
        await findAndTap(tester, find.widgetWithText(AccountTile, name));
        expect(tile().join(' '), allOf(contains(own), contains('sur 32,00 €')));
        await tapAndSettle(tester, find.byType(BackButton));
      }
    });

    testWidgets('stays as it is when only its note changes', (tester) async {
      final store = await showApp(tester, ledger: fillCovered, phone: _tall);
      await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
      await tapAndSettle(tester, find.text('Chez Zoubida'));
      expect(shares(tester), [
        'Payé par deux comptes',
        'Carte resto : 10,00 €',
        'Compte courant : 22,00 €',
        'Le reste sur Compte courant',
        'Tout sur Carte resto',
      ]);
      await tapAndSettle(tester, find.text('Plus'));
      await tester.enterText(find.byType(TextField).last, 'Avec Leïla');
      await tester.pumpAndSettle();
      await save(tester);
      final paid = await zoubida(tester, store);
      expect(
        (paid.note, paid.cover?.amount.minor, paid.amount.minor),
        ('Avec Leïla', 2200, -3200),
      );
    });

    for (final (how, stream, canSave) in [
      ('unread', const Stream<List<Followed>>.empty(), false),
      ('broken', Stream<List<Followed>>.error(StateError('ill')), true),
    ]) {
      testWidgets('waits for the series, that may have it: $how', (
        tester,
      ) async {
        await showApp(
          tester,
          ledger: fillCovered,
          phone: _tall,
          overrides: [seriesProvider.overrideWith((ref) => stream)],
        );
        await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
        await tapAndSettle(tester, find.text('Chez Zoubida'));
        await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
        await type(tester, '9');
        await letLedgerWork(tester);
        await tester.pumpAndSettle();
        final button = tester.widget<ButtonStyleButton>(
          find.ancestor(
            of: find.text('Enregistrer'),
            matching: find.bySubtype<ButtonStyleButton>(),
          ),
        );
        expect(button.enabled, canSave);
      });
    }

    testWidgets('waits to be seen too on a card without limits any more', (
      tester,
    ) async {
      final store = await showApp(
        tester,
        phone: _tall,
        ledger: (store) async {
          await fillCovered(store);
          final card = (await store.accounts.watch().first).firstWhere(
            (one) => one.name == 'Carte resto',
          );
          await store.accounts.save(
            Account(
              id: card.id,
              name: card.name,
              type: card.type,
              country: card.country,
              opening: card.opening,
              openingDay: card.openingDay,
            ),
            testChange(),
          );
        },
      );
      await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
      await tapAndSettle(tester, find.text('Chez Zoubida'));
      await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
      // 3,00 €: less than what the other account paid.
      expect(find.byType(SharesView), findsNothing);
      await tester.tap(
        find.descendant(of: find.byType(Keypad), matching: find.text('9')),
      );
      // Before any frame.
      await save(tester);
      expect(shares(tester), contains('Compte courant : 22,00 €'));
      final paid = await zoubida(tester, store);
      expect((paid.amount.minor, paid.cover?.amount.minor), (-3200, 2200));
    });

    testWidgets('can move to the only account left, once the other is away', (
      tester,
    ) async {
      final store = await showApp(
        tester,
        phone: _tall,
        ledger: (store) async {
          await fillCovered(store);
          for (final one in await store.accounts.watch().first) {
            if (const ['Compte courant', 'Livret'].contains(one.name)) {
              await store.accounts.archive(one.id!, testChange());
            }
          }
        },
      );
      await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
      await tapAndSettle(tester, find.text('Chez Zoubida'));
      await tapAndSettle(tester, find.text('Le reste sur Compte courant'));
      await tapAndSettle(tester, find.text('Espèces').last);
      await save(tester);
      final cash = (await accounts(
        tester,
        store,
      )).firstWhere((one) => one.name == 'Espèces');
      expect((await zoubida(tester, store)).cover?.accountId, cash.id);
    });

    testWidgets('is shared again when its amount changes', (tester) async {
      final store = await showApp(tester, ledger: fillCovered, phone: _tall);
      await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
      await tapAndSettle(tester, find.text('Chez Zoubida'));
      await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
      await type(tester, '9');
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      // Itself is not in what was spent that day.
      expect(shares(tester), contains('Compte courant : 29,00 €'));
      await save(tester);
      final paid = await zoubida(tester, store);
      expect((paid.amount.minor, paid.cover?.amount.minor), (-3900, 2900));
      expect(await entries(tester, store), hasLength(8));
    });
  });

  group('the first page', () {
    Future<String> line(
      WidgetTester tester,
      Future<void> Function(Store) ledger,
    ) async {
      await showApp(tester, ledger: ledger, phone: _tall);
      return linesOf(
        tester,
        find.widgetWithText(AccountTile, 'Carte resto'),
      ).join(' | ');
    }

    testWidgets('says what the card still pays today', (tester) async {
      expect(
        await line(tester, fillMealCard),
        allOf(contains('compté à part'), contains('reste 10,00 € aujourd’hui')),
      );
    });

    testWidgets('says that it does not work today', (tester) async {
      expect(
        await line(
          tester,
          (store) => fillMealCard(store, closed: {DateTime.tuesday}),
        ),
        contains('ne fonctionne pas aujourd’hui'),
      );
    });
  });
}
