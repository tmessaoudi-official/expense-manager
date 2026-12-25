import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// Money expected back (`LED-011`), as the user meets it.
void main() {
  Future<Store> open(WidgetTester tester) async {
    final store = await showApp(tester, ledger: fillLent, phone: _tall);
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    return store;
  }

  Future<Payment> named(WidgetTester tester, Store store, String payee) async =>
      (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((entry) => entry.payee == payee);

  /// Who still owes, by name.
  Future<List<String?>> owed(WidgetTester tester, Store store) async => [
    for (final entry in (await readLedger(
      tester,
      store.entries
          .watchFound(const EntryFilter(isAwaited: true), limit: 99)
          .first,
    )).entries)
      if (entry is Payment) entry.payee,
  ];

  Future<String?> linkOf(WidgetTester tester, Store store, String payee) async {
    final entry = await named(tester, store, payee);
    final other = await readLedger(
      tester,
      store.repayments.watchLink(entry.id!).first,
    );
    return other?.payee ?? other?.amount.minor.toString();
  }

  Future<void> income(WidgetTester tester, String amount) async {
    await add(tester);
    await tapAndSettle(tester, chip('Revenu'));
    await type(tester, amount);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  Finder box(String purchase) => find.ancestor(
    of: says('Rembourse : $purchase'),
    matching: find.byType(CheckboxListTile),
  );
  bool? isTicked(WidgetTester tester, String purchase) =>
      tester.widget<CheckboxListTile>(box(purchase)).value;

  testWidgets('a purchase is marked, and the mark can be taken off', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger, phone: _tall);
    await add(tester);
    await type(tester, '20');
    await tester.enterText(find.byType(TextField), 'Samir');
    await tapAndSettle(tester, find.text('Plus'));
    await tapAndSettle(tester, chip('On doit me rembourser'));
    // Nothing can have come back for what is not saved yet.
    expect(says('remboursé'), findsNothing);
    await save(tester);
    expect(await owed(tester, store), ['Samir']);

    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await tapAndSettle(tester, find.text('Samir'));
    expect(find.text('Pas encore remboursé'), findsOneWidget);
    expect(find.text('Rien n’est arrivé depuis cet achat'), findsOneWidget);
    await tapAndSettle(tester, chip('On doit me rembourser'));
    expect(find.text('Pas encore remboursé'), findsNothing);
    await save(tester);
    expect(await owed(tester, store), isEmpty);
  });

  testWidgets('an equal amount is proposed, and nothing is linked without a '
      'tick', (tester) async {
    final store = await open(tester);
    await income(tester, '4');
    expect(find.byType(CheckboxListTile), findsNothing);
    await type(tester, '5');
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxListTile), findsOneWidget);
    expect(isTicked(tester, 'Chez Nadia'), isFalse);
    expect(says('45,00 € · 20 déc.'), findsOneWidget);
    await save(tester);
    expect(await owed(tester, store), hasLength(2));

    // It can still be said later.
    await tapAndSettle(tester, find.byType(EntryTile).first);
    await tapAndSettle(tester, box('Chez Nadia'));
    await save(tester);
    expect(await owed(tester, store), ['Billets de train']);
  });

  for (final (size, scale) in [(smallPhone, 1.3), (smallPhone, 2.0)]) {
    testWidgets('what is offered comes into view at text size $scale', (
      tester,
    ) async {
      await showApp(tester, ledger: fillLent, phone: size, textScale: scale);
      await income(tester, '45');
      final keypad = tester.getRect(find.byType(Keypad));
      final offer = tester.getRect(find.byType(CheckboxListTile));
      expect(offer.bottom, lessThanOrEqualTo(keypad.top));
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(CheckboxListTile)), offer);
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      // Another digit, and it is gone: the amount is what counts again.
      await type(tester, '0');
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(find.byType(CheckboxListTile), findsNothing);
      final bar = tester.getRect(find.byType(AppBar));
      final typed = tester.getRect(find.byType(TypedAmountText));
      expect(typed.top, greaterThanOrEqualTo(bar.bottom));
      expect(typed.bottom, lessThanOrEqualTo(keypad.top));
    });
  }

  testWidgets('a tick links what comes in, with the save', (tester) async {
    final store = await open(tester);
    await income(tester, '45');
    await tapAndSettle(tester, box('Chez Nadia'));
    expect(isTicked(tester, 'Chez Nadia'), isTrue);
    expect(await owed(tester, store), hasLength(2));
    await save(tester);
    expect(await owed(tester, store), ['Billets de train']);
    expect(await linkOf(tester, store, 'Chez Nadia'), '4500');

    await tapAndSettle(tester, find.text('Annuler'));
    expect(await owed(tester, store), hasLength(2));
  });

  testWidgets('the tick stays when the amount changes, and says by how much', (
    tester,
  ) async {
    final store = await open(tester);
    await income(tester, '45');
    await tapAndSettle(tester, box('Chez Nadia'));
    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(isTicked(tester, 'Chez Nadia'), isTrue);
    expect(says('41,00 € de moins que l’achat'), findsOneWidget);
    await type(tester, '8');
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(says('3,00 € de plus que l’achat'), findsOneWidget);
    await save(tester);
    expect(await linkOf(tester, store, 'Chez Nadia'), '4800');
  });

  testWidgets(
    'an income that repaid a purchase is taken off it, and put back',
    (tester) async {
      final store = await open(tester);
      await income(tester, '45');
      await tapAndSettle(tester, box('Chez Nadia'));
      await save(tester);
      Future<void> reopen() =>
          tapAndSettle(tester, find.byType(EntryTile).first);

      await reopen();
      expect(isTicked(tester, 'Chez Nadia'), isTrue);
      // Ticked again, it is as it was.
      await tapAndSettle(tester, box('Chez Nadia'));
      expect(isTicked(tester, 'Chez Nadia'), isFalse);
      await tapAndSettle(tester, box('Chez Nadia'));
      await save(tester);
      expect(await owed(tester, store), ['Billets de train']);

      await reopen();
      await tapAndSettle(tester, box('Chez Nadia'));
      await save(tester);
      expect(await owed(tester, store), hasLength(2));
    },
  );

  testWidgets('money that came in is picked by hand, whatever its amount', (
    tester,
  ) async {
    final store = await open(tester);
    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(tester, find.text('Pas encore remboursé'));
    expect(find.text('Quel argent vous a remboursé\u00a0?'), findsOneWidget);
    await tapAndSettle(tester, find.text('Nadia'));
    expect(find.text('Remboursé'), findsOneWidget);
    expect(says('Nadia · 31,50 € · Hier'), findsOneWidget);
    expect(says('13,50 € de moins que l’achat'), findsOneWidget);
    // Only with the save.
    expect(await owed(tester, store), hasLength(2));
    await save(tester);
    expect(await linkOf(tester, store, 'Chez Nadia'), 'Nadia');
    expect(await owed(tester, store), ['Billets de train']);

    // The other side says so, and it is offered to nobody else.
    await tapAndSettle(tester, find.text('Nadia'));
    expect(isTicked(tester, 'Chez Nadia'), isTrue);
    await tapAndSettle(tester, find.byType(CloseButton));
    await tapAndSettle(tester, find.text('Billets de train'));
    expect(find.text('Rien n’est arrivé depuis cet achat'), findsOneWidget);
    await tapAndSettle(tester, find.byType(CloseButton));

    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(
      tester,
      find.byTooltip('Ce n’est pas son remboursement'),
    );
    expect(find.text('Pas encore remboursé'), findsOneWidget);
    await save(tester);
    expect(await owed(tester, store), hasLength(2));
  });

  testWidgets('what is not touched stays linked', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(tester, find.text('Pas encore remboursé'));
    await tapAndSettle(tester, find.text('Nadia'));
    await save(tester);
    for (final payee in ['Chez Nadia', 'Nadia']) {
      await tapAndSettle(tester, find.text(payee));
      await tester.enterText(find.byType(TextField).first, payee);
      await tester.pumpAndSettle();
      await save(tester);
      expect(await linkOf(tester, store, 'Chez Nadia'), 'Nadia');
    }
  });

  testWidgets('a link that was not read yet is left alone', (tester) async {
    final store = await open(tester);
    final (nadia, purchase) = (
      await named(tester, store, 'Nadia'),
      await named(tester, store, 'Chez Nadia'),
    );
    await readLedger(
      tester,
      store.repayments
          .link(purchase.id!, nadia.id!, testChange())
          .then((_) => 0),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await showApp(
      tester,
      store: store,
      phone: _tall,
      overrides: [
        repaymentLinkProvider.overrideWith((ref, id) => const Stream.empty()),
      ],
    );
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    for (final payee in ['Chez Nadia', 'Nadia']) {
      await tapAndSettle(tester, find.text(payee));
      expect(find.text('Remboursé'), findsNothing);
      await save(tester);
      expect(await linkOf(tester, store, 'Chez Nadia'), 'Nadia');
    }
  });

  testWidgets('each kind of entry has its own side', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(tester, find.text('Pas encore remboursé'));
    await tapAndSettle(tester, find.text('Nadia'));
    await save(tester);

    // What repaid a purchase is not what the purchase, once an income, repays.
    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(tester, chip('Revenu'));
    expect(find.byType(CheckboxListTile), findsNothing);
    await tapAndSettle(tester, chip('Dépense'));
    expect(find.text('Remboursé'), findsNothing);
    await tapAndSettle(tester, find.byType(CloseButton));
    await tapAndSettle(tester, find.text('Quitter'));

    // What it repaid is not what would repay it.
    await tapAndSettle(tester, find.text('Nadia'));
    await tapAndSettle(tester, chip('Dépense'));
    expect(find.byType(CheckboxListTile), findsNothing);
    await tapAndSettle(tester, find.text('Plus'));
    await tapAndSettle(tester, chip('On doit me rembourser'));
    expect(find.text('Pas encore remboursé'), findsOneWidget);
    await save(tester);
    expect(await owed(tester, store), hasLength(3));

    // Nor is a purchase repaid by what repaid it once it is an income.
    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(tester, chip('Revenu'));
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(says('remboursé'), findsNothing);
  });

  testWidgets('a fee is not expected back by itself', (tester) async {
    await showApp(tester, ledger: fillTravels, phone: _tall);
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await tapAndSettle(tester, amount('-3,00 €'));
    await tapAndSettle(tester, find.text('Plus'));
    expect(chip('On doit me rembourser'), findsNothing);
  });

  testWidgets('money in another currency is compared with nothing', (
    tester,
  ) async {
    final store = await open(tester);
    final tunis = (await accounts(
      tester,
      store,
    )).firstWhere((account) => account.name == 'Compte à Tunis');
    final dinars = Money(150000, Currency.of('TND'));
    await readLedger(
      tester,
      store.entries.save([
        Payment(
          accountId: tunis.id!,
          day: testDay,
          amount: dinars,
          splits: [Split(amount: dinars)],
          payee: 'Samir',
        ),
      ], testChange()),
    );
    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(tester, find.text('Pas encore remboursé'));
    await tapAndSettle(tester, find.text('Samir'));
    expect(says('Samir · 150,000 TND · Aujourd’hui'), findsOneWidget);
    expect(says('l’achat'), findsNothing);
    await save(tester);
    expect(await linkOf(tester, store, 'Chez Nadia'), 'Samir');
  });

  testWidgets('a copy is neither marked nor linked', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(tester, find.byTooltip('Dupliquer'));
    expect(find.text('Pas encore remboursé'), findsNothing);
    await save(tester);
    expect(await owed(tester, store), hasLength(2));
  });

  testWidgets('a draft keeps the mark and the tick', (tester) async {
    final store = await open(tester);
    await income(tester, '45');
    await tapAndSettle(tester, box('Chez Nadia'));
    await tester.pumpWidget(const SizedBox.shrink());
    await showApp(tester, store: store, phone: _tall);
    await add(tester);
    expect(isTicked(tester, 'Chez Nadia'), isTrue);
    await save(tester);
    expect(await owed(tester, store), ['Billets de train']);
  });

  testWidgets('a purchase that was repaid meanwhile is not linked twice', (
    tester,
  ) async {
    final store = await open(tester);
    final (nadia, purchase) = (
      await named(tester, store, 'Nadia'),
      await named(tester, store, 'Chez Nadia'),
    );
    await income(tester, '45');
    await tapAndSettle(tester, box('Chez Nadia'));
    await readLedger(
      tester,
      store.repayments
          .link(purchase.id!, nadia.id!, testChange())
          .then((_) => 0),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxListTile), findsNothing);
    await save(tester);
    expect(find.byType(EntryScreen), findsNothing);
    expect(await linkOf(tester, store, 'Chez Nadia'), 'Nadia');
  });

  testWidgets('what is still owed is a filter, with what it comes to', (
    tester,
  ) async {
    await open(tester);
    await tapAndSettle(tester, find.byTooltip('Filtrer'));
    await tapAndSettle(tester, chip('En attente de remboursement'));
    await tapAndSettle(tester, find.text('Voir les opérations'));
    expect(find.byType(EntryTile), findsNWidgets(2));
    expect(says('105,00 €'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.byTooltip('Retirer\u00a0: En attente de remboursement'),
    );
    expect(find.byType(FoundSummary), findsNothing);
  });
}

const _tall = Size(412, 1600);
