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

  /// What repays a purchase, by name or by amount.
  Future<List<String>> repaying(
    WidgetTester tester,
    Store store,
    String payee,
  ) async {
    final entry = await named(tester, store, payee);
    return [
      for (final one in await readLedger(
        tester,
        store.repayments.watchCameIn(entry.id!).first,
      ))
        if (one.isLinked) one.payment.payee ?? '${one.payment.amount.minor}',
    ];
  }

  /// 1 EUR is 3,4 TND.
  Future<void> keepRate(WidgetTester tester, Store store) {
    // Before all that is bought here.
    final day = Day(2026, 12, 18);
    return readLedger(
      tester,
      store.rates.keep([
        DatedRate(
          day: day,
          rate: FxRate(
            base: Currency.of('EUR'),
            quote: Currency.of('TND'),
            value: Decimal.parse('3.4'),
            day: day,
            provider: FxProvider.bct,
          ),
        ),
      ], testChange()),
    );
  }

  Future<void> comeIn(
    WidgetTester tester,
    Store store,
    int minor, {
    required String payee,
    String account = 'Compte courant',
    String currency = 'EUR',
  }) async {
    final into = (await accounts(
      tester,
      store,
    )).firstWhere((one) => one.name == account);
    final money = Money(minor, Currency.of(currency));
    await readLedger(
      tester,
      store.entries.save([
        Payment(
          accountId: into.id!,
          day: testDay,
          amount: money,
          splits: [Split(amount: money)],
          payee: payee,
        ),
      ], testChange()),
    );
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
    expect(await repaying(tester, store, 'Chez Nadia'), ['4500']);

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
    expect(says('il manquera 41,00 €'), findsOneWidget);
    await type(tester, '8');
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(says('3,00 € de plus que l’achat'), findsOneWidget);
    await save(tester);
    expect(await repaying(tester, store, 'Chez Nadia'), ['4800']);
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
    expect(find.text('Remboursé en partie'), findsOneWidget);
    expect(find.text('Nadia'), findsOneWidget);
    expect(says('31,50 € · Hier'), findsOneWidget);
    expect(find.text('Il manque 13,50\u00a0€'), findsOneWidget);
    // Only with the save.
    expect(await owed(tester, store), hasLength(2));
    await save(tester);
    expect(await repaying(tester, store, 'Chez Nadia'), ['Nadia']);
    expect(await owed(tester, store), hasLength(2));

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
      find.byTooltip(RegExp('^Ce n’est pas son remboursement')),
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
      expect(await repaying(tester, store, 'Chez Nadia'), ['Nadia']);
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
        repaidProvider.overrideWith((ref, id) => const Stream.empty()),
        cameInProvider.overrideWith((ref, id) => const Stream.empty()),
      ],
    );
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    for (final payee in ['Chez Nadia', 'Nadia']) {
      await tapAndSettle(tester, find.text(payee));
      expect(says('Remboursé en partie'), findsNothing);
      await save(tester);
      expect(await repaying(tester, store, 'Chez Nadia'), ['Nadia']);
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
    // The mark went with the change. What came back is still there.
    expect(find.text('Remboursé en partie'), findsOneWidget);
    expect(says('13,50 € à votre charge'), findsOneWidget);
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
    await comeIn(
      tester,
      store,
      150000,
      payee: 'Samir',
      account: 'Compte à Tunis',
      currency: 'TND',
    );
    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(tester, find.text('Pas encore remboursé'));
    await tapAndSettle(tester, find.text('Samir'));
    expect(says('150,000 TND · Aujourd’hui'), findsOneWidget);
    expect(says('sans taux connu, ne compte pas encore'), findsOneWidget);
    expect(find.text('Pas encore remboursé'), findsOneWidget);
    expect(find.text('Il manque 45,00\u00a0€'), findsOneWidget);
    await save(tester);
    expect(await repaying(tester, store, 'Chez Nadia'), ['Samir']);
  });

  testWidgets('another currency counts at its rate, and says so', (
    tester,
  ) async {
    final store = await open(tester);
    await keepRate(tester, store);
    await comeIn(
      tester,
      store,
      136000,
      payee: 'Samir',
      account: 'Compte à Tunis',
      currency: 'TND',
    );
    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(tester, find.text('Pas encore remboursé'));
    await tapAndSettle(tester, find.text('Samir'));
    expect(says('136,000 TND · Aujourd’hui · environ 40,00 €'), findsOneWidget);
    expect(says('Il manque 5,00 € · estimé'), findsOneWidget);
    // On an account in dinars, nothing says what is missing.
    await tapAndSettle(tester, chip('Compte courant'));
    await tapAndSettle(tester, find.text('Compte à Tunis').last);
    expect(says('Il manque'), findsNothing);
    expect(find.text('Déjà reçu'), findsOneWidget);
    expect(says('Pas encore'), findsNothing);
    expect(find.text('Samir'), findsOneWidget);
  });

  testWidgets('two repayments make a purchase whole, and each can be taken '
      'off', (tester) async {
    final store = await open(tester);
    await comeIn(tester, store, 1350, payee: 'Samir');
    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(tester, find.text('Pas encore remboursé'));
    await tapAndSettle(tester, find.text('Nadia'));
    await tapAndSettle(tester, find.text('Ajouter un remboursement'));
    await tapAndSettle(tester, find.text('Samir'));
    expect(find.text('Remboursé'), findsOneWidget);
    expect(says('Il manque'), findsNothing);
    expect(find.text('Ajouter un remboursement'), findsNothing);
    await save(tester);
    expect(await owed(tester, store), ['Billets de train']);
    expect(await repaying(tester, store, 'Chez Nadia'), ['Nadia', 'Samir']);

    // From the other side: what was there before it.
    await tapAndSettle(tester, find.text('Samir'));
    expect(isTicked(tester, 'Chez Nadia'), isTrue);
    expect(
      says('45,00 € · 20 déc. · déjà remboursé : 31,50 €'),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.byType(CloseButton));

    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(
      tester,
      find.byTooltip(RegExp('^Ce n’est pas son remboursement')).first,
    );
    expect(says('Il manque 31,50 €'), findsOneWidget);
    await save(tester);
    expect(await repaying(tester, store, 'Chez Nadia'), ['Samir']);
    expect(await owed(tester, store), hasLength(2));
  });

  testWidgets('what is missing is proposed, once a part came back', (
    tester,
  ) async {
    final store = await open(tester);
    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(tester, find.text('Pas encore remboursé'));
    await tapAndSettle(tester, find.text('Nadia'));
    await save(tester);
    await income(tester, '13,5');
    expect(isTicked(tester, 'Chez Nadia'), isFalse);
    await tapAndSettle(tester, box('Chez Nadia'));
    await save(tester);
    expect(await owed(tester, store), ['Billets de train']);
  });

  testWidgets('taking the mark off keeps what came back', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(tester, find.text('Pas encore remboursé'));
    await tapAndSettle(tester, find.text('Nadia'));
    await tapAndSettle(tester, chip('On doit me rembourser'));
    expect(find.text('Remboursé en partie'), findsOneWidget);
    expect(says('13,50 € à votre charge'), findsOneWidget);
    await save(tester);
    expect(await repaying(tester, store, 'Chez Nadia'), ['Nadia']);
    expect(await owed(tester, store), ['Billets de train']);
  });

  testWidgets('the last repayment of a purchase nobody waits for is taken '
      'off', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(tester, find.text('Pas encore remboursé'));
    await tapAndSettle(tester, find.text('Nadia'));
    await tapAndSettle(tester, chip('On doit me rembourser'));
    await save(tester);
    expect(await repaying(tester, store, 'Chez Nadia'), ['Nadia']);

    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(
      tester,
      find.byTooltip(RegExp('^Ce n’est pas son remboursement')),
    );
    // It can be put back until it is saved.
    expect(find.text('Pas encore remboursé'), findsOneWidget);
    await save(tester);
    expect(await repaying(tester, store, 'Chez Nadia'), isEmpty);
    await tapAndSettle(tester, find.text('Chez Nadia'));
    expect(says('emboursé'), findsNothing);
  });

  testWidgets('a repayment is taken off with the mark', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(tester, find.text('Pas encore remboursé'));
    await tapAndSettle(tester, find.text('Nadia'));
    await save(tester);
    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(
      tester,
      find.byTooltip(RegExp('^Ce n’est pas son remboursement')),
    );
    await tapAndSettle(tester, chip('On doit me rembourser'));
    await save(tester);
    expect(await repaying(tester, store, 'Chez Nadia'), isEmpty);
    expect(await owed(tester, store), ['Billets de train']);
  });

  testWidgets('a link that sleeps is shown before it is woken', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(tester, find.text('Pas encore remboursé'));
    await tapAndSettle(tester, find.text('Nadia'));
    await save(tester);
    await tapAndSettle(tester, find.text('Nadia'));
    await tapAndSettle(tester, chip('Dépense'));
    await save(tester);
    expect(await repaying(tester, store, 'Chez Nadia'), isEmpty);
    // An income again: what the form shows is what is saved.
    await tapAndSettle(tester, find.text('Nadia'));
    await tapAndSettle(tester, chip('Revenu'));
    expect(isTicked(tester, 'Chez Nadia'), isTrue);
    await tapAndSettle(tester, box('Chez Nadia'));
    await save(tester);
    expect(await repaying(tester, store, 'Chez Nadia'), isEmpty);
  });

  testWidgets('a tick that was not read yet is saved', (tester) async {
    final store = await open(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    await showApp(
      tester,
      store: store,
      phone: _tall,
      overrides: [
        awaitedProvider.overrideWith((ref, id) => const Stream.empty()),
      ],
    );
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await income(tester, '45');
    await tapAndSettle(tester, box('Chez Nadia'));
    // Another amount: the purchase is no more among the equal ones.
    await type(tester, '0');
    expect(find.byType(CheckboxListTile), findsNothing);
    await save(tester);
    expect(await repaying(tester, store, 'Chez Nadia'), ['45000']);
  });

  testWidgets('an income in another currency says what it counts for', (
    tester,
  ) async {
    final store = await open(tester);
    await comeIn(
      tester,
      store,
      136000,
      payee: 'Samir',
      account: 'Compte à Tunis',
      currency: 'TND',
    );
    final (samir, purchase) = (
      await named(tester, store, 'Samir'),
      await named(tester, store, 'Chez Nadia'),
    );
    await readLedger(
      tester,
      store.repayments
          .link(purchase.id!, samir.id!, testChange())
          .then((_) => 0),
    );
    await tapAndSettle(tester, find.text('Samir'));
    expect(
      says('ce revenu ne compte pas encore, faute de taux'),
      findsOneWidget,
    );
    expect(says('il manquera'), findsNothing);
    await keepRate(tester, store);
    await tester.pumpAndSettle();
    expect(
      says('compte pour 40,00 € · il manquera 5,00 € · estimé'),
      findsOneWidget,
    );
    // Hidden, only what was typed now is read: what is missing tells the price.
    await readLedger(
      tester,
      store.settings.write(.amountsHidden, 'yes', now: testNow).then((_) => 0),
    );
    await tester.pumpAndSettle();
    expect(says('compte pour •••'), findsOneWidget);
    await type(tester, '136');
    await tester.pumpAndSettle();
    expect(says('compte pour 40,00 € · il manquera •••'), findsOneWidget);
  });

  testWidgets('what rests on the rate of the entry itself is estimated', (
    tester,
  ) async {
    final store = await open(tester);
    await keepRate(tester, store);
    await tapAndSettle(tester, find.text('Chez Nadia'));
    await tapAndSettle(tester, find.text('Pas encore remboursé'));
    await tapAndSettle(tester, find.text('Nadia'));
    await pick(tester, 'TND');
    expect(says('estimé'), findsWidgets);
    expect(says('de plus que l’achat · estimé'), findsOneWidget);
  });

  testWidgets('a purchase whose cost is an estimate says so, even when the '
      'income is just as much', (tester) async {
    final store = await open(tester);
    final account = (await accounts(
      tester,
      store,
    )).firstWhere((one) => one.name == 'Compte courant');
    final (eur, tnd) = (Currency.of('EUR'), Currency.of('TND'));
    await readLedger(
      tester,
      store.entries.save([
        Payment(
          accountId: account.id!,
          day: Day(2026, 12, 19),
          amount: Money.zero(eur),
          splits: [Split(amount: Money.zero(eur))],
          payee: 'Riad',
          isExpectedBack: true,
          foreign: ForeignAmount(
            original: Money(-170000, tnd),
            status: FxStatus.unconverted,
          ),
        ),
      ], testChange()),
    );
    // An income that repaid it before anyone knew what it cost.
    final (riad, nadia) = (
      await named(tester, store, 'Riad'),
      await named(tester, store, 'Nadia'),
    );
    Future<void> link(String? purchase) => readLedger(
      tester,
      store.repayments.assign(nadia.id!, purchase, testChange()).then((_) => 0),
    );
    await link(riad.id);
    await tapAndSettle(tester, find.text('Nadia'));
    expect(
      says(
        '170,000 TND · 19 déc. · on ne sait pas encore ce qui manquera, '
        'faute de taux',
      ),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.byType(CloseButton));
    await link(null);
    await keepRate(tester, store);
    await income(tester, '50');
    expect(says('50,00 € · 19 déc. · estimé'), findsOneWidget);
    await tapAndSettle(tester, box('Riad'));
    expect(says('50,00 € · 19 déc. · estimé'), findsOneWidget);
    await save(tester);
    expect(await repaying(tester, store, 'Riad'), ['5000']);
  });

  testWidgets('each repayment has a button of its own name', (tester) async {
    final store = await showApp(tester, ledger: fillPaidBack, phone: _tall);
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await tapAndSettle(tester, find.text('Chez Nadia'));
    for (final what in ['Nadia, 31,50\u00a0€', 'Samir, 34,000\u00a0TND']) {
      expect(
        find.byTooltip('Ce n’est pas son remboursement\u00a0: $what'),
        findsOneWidget,
      );
    }
    await tapAndSettle(
      tester,
      find.byTooltip(RegExp('^Ce n’est pas son remboursement\u00a0: Samir')),
    );
    await save(tester);
    expect(await repaying(tester, store, 'Chez Nadia'), ['Nadia']);
  });

  testWidgets('a repayment that is itself an estimate says so on both sides', (
    tester,
  ) async {
    final store = await open(tester);
    await keepRate(tester, store);
    final (eur, tnd) = (Currency.of('EUR'), Currency.of('TND'));
    final purchase = await named(tester, store, 'Chez Nadia');
    await readLedger(
      tester,
      store.together(() async {
        final [samir] = await store.entries.save([
          Payment(
            accountId: purchase.accountId,
            day: testDay,
            amount: Money.zero(eur),
            splits: [Split(amount: Money.zero(eur))],
            payee: 'Samir',
            foreign: ForeignAmount(
              original: Money(34000, tnd),
              status: FxStatus.unconverted,
            ),
          ),
        ], testChange());
        await store.repayments.link(purchase.id!, samir, testChange());
        return samir;
      }),
    );
    await tapAndSettle(tester, find.text('Samir'));
    expect(says('il manquera 35,00 € · estimé'), findsOneWidget);
    await tapAndSettle(tester, find.byType(CloseButton));
    await tapAndSettle(tester, find.text('Chez Nadia'));
    expect(says('10,00 € · Aujourd’hui · estimé'), findsOneWidget);
  });

  testWidgets('a repayment without a rate is told on the other one, and by '
      'what was typed', (tester) async {
    final store = await open(tester);
    final (eur, tnd) = (Currency.of('EUR'), Currency.of('TND'));
    final (nadia, purchase) = (
      await named(tester, store, 'Nadia'),
      await named(tester, store, 'Chez Nadia'),
    );
    await readLedger(
      tester,
      store.together(() async {
        final [samir] = await store.entries.save([
          Payment(
            accountId: nadia.accountId,
            day: testDay,
            amount: Money.zero(eur),
            splits: [Split(amount: Money.zero(eur))],
            payee: 'Samir',
            foreign: ForeignAmount(
              original: Money(34000, tnd),
              status: FxStatus.unconverted,
            ),
          ),
        ], testChange());
        for (final id in [nadia.id!, samir]) {
          await store.repayments.link(purchase.id!, id, testChange());
        }
        return samir;
      }),
    );
    await tapAndSettle(tester, find.text('Nadia'));
    expect(
      says(
        'il manquera 13,50 € · un autre remboursement ne compte pas encore, '
        'faute de taux',
      ),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.byType(CloseButton));
    await tapAndSettle(tester, find.text('Chez Nadia'));
    expect(
      find.byTooltip(
        'Ce n’est pas son remboursement\u00a0: Samir, 34,000\u00a0TND',
      ),
      findsOneWidget,
    );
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
    await comeIn(tester, store, 4500, payee: 'Samir');
    final (samir, purchase) = (
      await named(tester, store, 'Samir'),
      await named(tester, store, 'Chez Nadia'),
    );
    await income(tester, '45');
    await tapAndSettle(tester, box('Chez Nadia'));
    await readLedger(
      tester,
      store.repayments
          .link(purchase.id!, samir.id!, testChange())
          .then((_) => 0),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxListTile), findsNothing);
    await save(tester);
    expect(find.byType(EntryScreen), findsNothing);
    expect(await repaying(tester, store, 'Chez Nadia'), ['Samir']);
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
