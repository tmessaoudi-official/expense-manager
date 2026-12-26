import 'package:engines/engines.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// "Always this category for this payee?" (`ENG-005` rule 9, `RUL-002`), and
/// how many proposals were kept (`RUL-004`).
void main() {
  Future<Payee> payee(WidgetTester tester, Store store, String name) async =>
      (await readLedger(
        tester,
        store.payees.watch().first,
      )).singleWhere((payee) => payee.name == name);

  Future<String> category(WidgetTester tester, Store store, String key) async =>
      (await readLedger(
        tester,
        store.categories.watch().first,
      )).singleWhere((category) => category.nameKey == key).id!;

  Future<bool> stillAsks(WidgetTester tester, Store store, String name) async {
    final id = (await payee(tester, store, name)).id;
    final groceries = await category(tester, store, 'food.groceries');
    return (await tester.runAsync(
      () => store.guesses.asksAlways(id, groceries),
    ))!;
  }

  Future<int> waiting(WidgetTester tester, Store store) =>
      readLedger(tester, store.guesses.count().first);

  Future<void> work(WidgetTester tester) async {
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  /// Puts the block of [name] in the groceries.
  Future<void> correct(WidgetTester tester, String name) async {
    await tapAndSettle(
      tester,
      find.descendant(
        of: find.ancestor(of: find.text(name), matching: find.byType(Card)),
        matching: find.text('Changer'),
      ),
    );
    await findAndTap(tester, find.text('Courses'));
    await work(tester);
  }

  Future<void> openBlocks(WidgetTester tester) async {
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await tapAndSettle(tester, find.text('6 catégories à confirmer'));
  }

  /// Types a purchase at Zoé's, in the groceries by hand.
  Future<void> buyAtZoe(WidgetTester tester) async {
    await add(tester);
    await type(tester, '9');
    await tester.enterText(find.byType(TextField), 'Chez Zoé');
    await tester.pump(const Duration(milliseconds: 300));
    await work(tester);
    await tapAndSettle(
      tester,
      find.ancestor(of: says('Courses'), matching: find.byType(RawChip)).first,
    );
    await save(tester);
    await work(tester);
  }

  final question = says('Toujours « Courses »');

  group('a block that is corrected', () {
    testWidgets('yes is for all that comes, and one undo takes both back', (
      tester,
    ) async {
      final store = await showApp(tester, ledger: fillGuesses);
      await openBlocks(tester);
      await correct(tester, 'Chez Nadia');
      expect(question, findsOneWidget);
      // Its ten seconds do not run out under the question.
      expect(find.byType(SnackBar), findsNothing);
      await tapAndSettle(tester, find.text('Toujours'));
      await work(tester);
      expect(
        find.text('3 catégories changées · Toujours Courses désormais'),
        findsOneWidget,
      );
      expect(
        (await payee(tester, store, 'Chez Nadia')).usualCategoryId,
        await category(tester, store, 'food.groceries'),
      );
      await tapAndSettle(tester, find.text('Annuler'));
      await work(tester);
      expect(
        (await payee(tester, store, 'Chez Nadia')).usualCategoryId,
        isNull,
      );
      expect(await waiting(tester, store), 6);
    });

    testWidgets('no is remembered, and the correction has its undo', (
      tester,
    ) async {
      final store = await showApp(tester, ledger: fillGuesses);
      await openBlocks(tester);
      await correct(tester, 'Chez Nadia');
      await tapAndSettle(tester, find.text('Non'));
      await work(tester);
      expect(find.text('3 catégories changées'), findsOneWidget);
      expect(await stillAsks(tester, store, 'Chez Nadia'), isFalse);
      await tapAndSettle(tester, find.text('Annuler'));
      await work(tester);
      expect(await waiting(tester, store), 6);
      await correct(tester, 'Chez Nadia');
      expect(question, findsNothing);
      expect(find.text('3 catégories changées'), findsOneWidget);
    });

    testWidgets('no answer is not a no', (tester) async {
      final store = await showApp(tester, ledger: fillGuesses);
      await openBlocks(tester);
      await correct(tester, 'Chez Nadia');
      await tester.tapAt(const Offset(5, 5));
      await work(tester);
      expect(question, findsNothing);
      expect(find.text('3 catégories changées'), findsOneWidget);
      expect(await stillAsks(tester, store, 'Chez Nadia'), isTrue);
    });

    testWidgets('a text of the bank without a payee is not asked about', (
      tester,
    ) async {
      await showApp(tester, ledger: fillGuesses);
      await openBlocks(tester);
      await correct(tester, 'PHARMACIE DU PORT');
      expect(question, findsNothing);
      expect(find.text('2 catégories changées'), findsOneWidget);
    });

    testWidgets('what a statement holds is asked about for yes too', (
      tester,
    ) async {
      final store = await showApp(tester, ledger: fillGuesses);
      await tester.runAsync(() async {
        final held = (await store.accounts.watchBalances(testDay).first)
            .singleWhere((held) => held.account.name == 'Compte courant');
        final amount = Money(-700, held.balance.currency);
        // Nobody gave it a category: yes would.
        await store.entries.save([
          Payment(
            accountId: held.account.id!,
            day: testDay,
            amount: amount,
            splits: [Split(amount: amount)],
            payee: 'Chez Nadia',
          ),
        ], testChange());
        final gap = await store.accounts.reconcile(
          held.account.id!,
          day: testDay,
          stated: held.balance + amount,
          change: testChange(),
        );
        expect(gap.isZero, isTrue);
      });
      await work(tester);
      await openBlocks(tester);
      Finder inDialog(String words) => find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(words),
      );
      await correct(tester, 'Chez Nadia');
      await tapAndSettle(tester, inDialog('Changer'));
      await work(tester);
      await tapAndSettle(tester, inDialog('Toujours'));
      await work(tester);
      expect(says('Changer ce que le relevé confirme'), findsOneWidget);
      await tapAndSettle(tester, inDialog('Annuler'));
      await work(tester);
      expect(find.text('3 catégories changées'), findsOneWidget);
      expect(
        (await payee(tester, store, 'Chez Nadia')).usualCategoryId,
        isNull,
      );
      expect(await stillAsks(tester, store, 'Chez Nadia'), isTrue);
    });
  });

  group('an entry that is typed', () {
    testWidgets('asks the second time, and one undo takes both back', (
      tester,
    ) async {
      final store = await showApp(tester, ledger: fillLedger);
      final before = (await entries(tester, store)).length;
      await buyAtZoe(tester);
      expect(question, findsNothing);
      await buyAtZoe(tester);
      expect(question, findsOneWidget);
      await tapAndSettle(tester, find.text('Toujours'));
      await work(tester);
      expect(
        find.text('Enregistré · Toujours Courses désormais'),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('Annuler'));
      await work(tester);
      expect((await payee(tester, store, 'Chez Zoé')).usualCategoryId, isNull);
      expect(await entries(tester, store), hasLength(before + 1));
    });

    testWidgets('no leaves the undo of the entry', (tester) async {
      final store = await showApp(tester, ledger: fillLedger);
      await buyAtZoe(tester);
      await buyAtZoe(tester);
      await tapAndSettle(tester, find.text('Non'));
      await work(tester);
      expect(find.text('Enregistré'), findsOneWidget);
      expect(await stillAsks(tester, store, 'Chez Zoé'), isFalse);
    });

    testWidgets('one that is saved again for its note does not ask', (
      tester,
    ) async {
      await showApp(tester, ledger: fillLedger);
      await buyAtZoe(tester);
      await buyAtZoe(tester);
      await tester.tapAt(const Offset(5, 5));
      await work(tester);
      await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
      await tapAndSettle(tester, find.text('Chez Zoé').first);
      await tapAndSettle(tester, find.text('Plus'));
      await tester.enterText(find.byType(TextField).last, 'du pain');
      await save(tester);
      await work(tester);
      expect(question, findsNothing);
      // Put there by hand once more, it does.
      await tapAndSettle(tester, find.text('Chez Zoé').first);
      await tapAndSettle(tester, chip('Café'));
      await save(tester);
      await work(tester);
      expect(question, findsNothing);
      await tapAndSettle(tester, find.text('Chez Zoé').first);
      await tapAndSettle(tester, chip('Courses'));
      await save(tester);
      await work(tester);
      expect(question, findsOneWidget);
      await tapAndSettle(tester, find.text('Toujours'));
      await work(tester);
      expect(find.text('Toujours Courses désormais'), findsOneWidget);
    });
  });

  testWidgets('a category filled in and saved as it is does not ask', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    await buyAtZoe(tester);
    for (var i = 0; i < 2; i++) {
      await add(tester);
      await type(tester, '9');
      await tester.enterText(find.byType(TextField), 'Chez Zoé');
      await work(tester);
      expect(says('Courses, proposée'), findsOneWidget);
      await save(tester);
      await work(tester);
      expect(question, findsNothing);
    }
    expect(await stillAsks(tester, store, 'Chez Zoé'), isFalse);
  });

  testWidgets('the settings follow an undo', (tester) async {
    await showApp(tester, ledger: fillGuesses);
    await openBlocks(tester);
    await tapAndSettle(tester, find.text('Confirmer').first);
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await work(tester);
    expect(says('3 sur 3'), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    await work(tester);
    expect(says('Catégories proposées'), findsNothing);
  });

  testWidgets('the settings say how many proposals were kept', (tester) async {
    await showApp(tester, ledger: fillLedger);
    Future<void> buy(String name, {String? tapped}) async {
      await add(tester);
      await type(tester, '9');
      await tester.enterText(find.byType(TextField), name);
      await tester.pump(const Duration(milliseconds: 300));
      await work(tester);
      if (tapped != null) await tapAndSettle(tester, chip(tapped));
      await save(tester);
      await work(tester);
    }

    Future<void> expectKept(String? words) async {
      await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
      await work(tester);
      expect(
        says('Catégories proposées'),
        findsNWidgets(words == null ? 0 : 1),
      );
      if (words != null) expect(says(words), findsOneWidget);
      await tapAndSettle(tester, find.byType(BackButton));
    }

    await expectKept(null);
    await buy('Pharmacie A', tapped: 'Pharmacie, proposée');
    await expectKept('1 sur 1');
    // One that waits is neither.
    await buy('Pharmacie B');
    await expectKept('1 sur 1');
    await buy('Pharmacie C', tapped: 'Courses');
    await expectKept('1 sur 2');
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await tapAndSettle(tester, find.text('Une catégorie à confirmer'));
    await tapAndSettle(tester, find.text('Confirmer'));
    await tapAndSettle(tester, find.byType(BackButton));
    await expectKept('2 sur 3');
  });
}
