import 'package:engines/engines.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// Two entries that may be one transfer (`SCR-008`), and a transfer that is two
/// entries after all (`SCR-007` state 3).
void main() {
  Future<Store> open(
    WidgetTester tester, {
    bool withGuesses = false,
    String banner = '2 virements possibles à confirmer',
  }) async {
    final store = await showApp(
      tester,
      ledger: (store) => fillPairs(store, withGuesses: withGuesses),
    );
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await tapAndSettle(tester, says(banner));
    return store;
  }

  Finder block(String name) =>
      find.ancestor(of: find.text(name), matching: find.byType(Card));

  Finder inBlock(String name, String words) =>
      find.descendant(of: block(name), matching: find.text(words));

  Future<int> waiting(WidgetTester tester, Store store) =>
      readLedger(tester, store.transfers.count().first);

  Future<List<Entry>> of(WidgetTester tester, Store store, int minor) async => [
    for (final entry in await entries(tester, store))
      if (switch (entry) {
            Payment(:final amount) => amount,
            Transfer(:final sent) => sent,
          }.minor.abs() ==
          minor)
        entry,
  ];

  testWidgets('both sides are shown, the newest pair first', (tester) async {
    await open(tester);
    expect(says('Un seul virement ?'), findsOneWidget);
    expect(find.text('Catégories'), findsNothing);
    final first = block('Épargne du mois');
    for (final words in [
      '20 déc. · Courses · Compte courant · Comme prévu',
      'Hier · Sans catégorie · Livret',
      'Versement',
    ]) {
      expect(
        find.descendant(of: first, matching: says(words)),
        findsOneWidget,
        reason: words,
      );
    }
    expect(
      tester.getTopLeft(first).dy,
      lessThan(tester.getTopLeft(block('Retrait')).dy),
    );
  });

  testWidgets('a yes makes one transfer, and undo gives both back', (
    tester,
  ) async {
    final store = await open(tester);
    await tapAndSettle(tester, inBlock('Épargne du mois', 'C’est un virement'));
    expect(block('Épargne du mois'), findsNothing);
    expect(find.text('Un seul virement maintenant'), findsOneWidget);
    expect(await waiting(tester, store), 1);
    final made = (await of(tester, store, 25000)).single as Transfer;
    expect(made.note, 'Comme prévu');
    await tapAndSettle(tester, find.text('Annuler'));
    expect(block('Épargne du mois'), findsOneWidget);
    expect(await of(tester, store, 25000), hasLength(2));
    expect(await waiting(tester, store), 2);
  });

  testWidgets('a no is for good, unless it is undone', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, inBlock('Retrait', 'Deux opérations'));
    expect(block('Retrait'), findsNothing);
    expect(await waiting(tester, store), 1);
    expect(await of(tester, store, 4000), hasLength(2));
    await tapAndSettle(tester, find.text('Annuler'));
    expect(await waiting(tester, store), 2);
    await tapAndSettle(tester, inBlock('Retrait', 'Deux opérations'));
    await tester.pump(const Duration(seconds: 1));
    await tapAndSettle(tester, inBlock('Épargne du mois', 'Deux opérations'));
    expect(find.text('Tout est confirmé.'), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));
    expect(says('possible'), findsNothing);
  });

  testWidgets('a second tap at once leaves the undo of the first', (
    tester,
  ) async {
    final store = await open(tester);
    final button = inBlock('Retrait', 'C’est un virement');
    await tester.tap(button);
    await tester.tap(button);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.text('Un seul virement maintenant'), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    expect(await waiting(tester, store), 2);
  });

  testWidgets('a second tap that comes late does not answer the next pair', (
    tester,
  ) async {
    final store = await open(tester);
    final place = tester.getCenter(
      inBlock('Épargne du mois', 'C’est un virement'),
    );
    await tester.tapAt(place);
    await letLedgerWork(tester);
    await tester.pump();
    // The next pair has taken the place of the first.
    expect(block('Épargne du mois'), findsNothing);
    final next = tester.getCenter(inBlock('Retrait', 'C’est un virement'));
    await tester.tapAt(next);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(block('Retrait'), findsOneWidget);
    expect(await waiting(tester, store), 1);
    // A moment later it is an answer.
    await tester.pump(const Duration(seconds: 1));
    await tapAndSettle(tester, inBlock('Retrait', 'C’est un virement'));
    expect(await waiting(tester, store), 0);
  });

  testWidgets('it is too late once the transfer was changed', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, inBlock('Épargne du mois', 'C’est un virement'));
    final made = (await of(tester, store, 25000)).single as Transfer;
    await tester.runAsync(
      () => store.entries.save([
        Transfer(
          id: made.id,
          fromId: made.fromId,
          toId: made.toId,
          day: made.day,
          sent: Money(20000, made.sent.currency),
          received: Money(20000, made.sent.currency),
        ),
      ], testChange(later: const Duration(seconds: 5))),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Annuler'));
    expect(says('Trop tard pour annuler'), findsOneWidget);
    expect(await of(tester, store, 20000), hasLength(1));
  });

  testWidgets('a change of the transfer takes the undo away', (tester) async {
    await open(tester);
    await tapAndSettle(tester, inBlock('Épargne du mois', 'C’est un virement'));
    await tapAndSettle(tester, find.byType(BackButton));
    await findAndTap(tester, says('Compte courant vers Livret'));
    await type(tester, '9');
    await save(tester);
    expect(find.text('Annuler'), findsNothing);
  });

  testWidgets('a no can not be undone once the two do not fit', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, inBlock('Retrait', 'Deux opérations'));
    final one = (await of(tester, store, 4000)).first;
    await tester.runAsync(() => store.entries.delete(one.id!, testChange()));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Annuler'));
    expect(says('Trop tard pour annuler'), findsOneWidget);
  });

  testWidgets('what a statement confirmed is asked about first', (
    tester,
  ) async {
    final store = await open(tester);
    final livret = (await readLedger(
      tester,
      store.accounts.watchBalances(testDay).first,
    )).singleWhere((held) => held.account.name == 'Livret');
    await tester.runAsync(
      () => store.accounts.reconcile(
        livret.account.id!,
        day: testDay,
        stated: livret.balance,
        change: testChange(),
      ),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    final yes = inBlock('Épargne du mois', 'C’est un virement');
    // Two taps are one question.
    await tester.tap(yes);
    await tapAndSettle(tester, yes);
    expect(find.text('Changer ce que le relevé confirme ?'), findsNothing);
    expect(says('Changer ce que le relevé confirme'), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    expect(await waiting(tester, store), 2);
    await tester.pump(const Duration(seconds: 1));
    await tapAndSettle(tester, yes);
    await tapAndSettle(tester, find.text('Changer'));
    expect(await waiting(tester, store), 1);

    await tapAndSettle(tester, find.byType(BackButton));
    await findAndTap(tester, says('Compte courant vers Livret'));
    final part = find.text('Ce sont deux opérations séparées');
    await tester.scrollUntilVisible(
      part,
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tapAndSettle(tester, part);
    expect(says('Changer ce que le relevé confirme'), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    expect(await of(tester, store, 25000), hasLength(1));
    await tapAndSettle(tester, part);
    await tapAndSettle(tester, find.text('Changer'));
    expect(await of(tester, store, 25000), hasLength(2));
  });

  testWidgets('the categories come after, under a title', (tester) async {
    final store = await open(
      tester,
      withGuesses: true,
      banner: '6 catégories à confirmer',
    );
    await tester.scrollUntilVisible(
      find.text('Catégories'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(await waiting(tester, store), 2);
    await tester.scrollUntilVisible(
      find.text('Chez Nadia'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapAndSettle(tester, find.byType(BackButton));
    // Both are said by the one line.
    expect(says('2 virements possibles à confirmer'), findsOneWidget);
  });

  testWidgets('a screen reader hears which pair a button is about', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await open(tester);
    for (final words in [
      'C’est un virement : 250,00 €, de Compte courant vers Livret',
      'Deux opérations séparées : 40,00 €, Livret et Espèces',
    ]) {
      expect(
        find.bySemanticsLabel(RegExp(words.replaceAll(' ', r'\s'))),
        findsOneWidget,
      );
    }
    handle.dispose();
  });

  group('a transfer of two entries', () {
    final part = find.text('Ce sont deux opérations séparées');

    Future<Store> openTransfer(WidgetTester tester) async {
      final store = await open(tester);
      await tapAndSettle(
        tester,
        inBlock('Épargne du mois', 'C’est un virement'),
      );
      await tapAndSettle(tester, find.byType(BackButton));
      await findAndTap(tester, says('Compte courant vers Livret'));
      await tester.scrollUntilVisible(
        part,
        100,
        scrollable: find.byType(Scrollable).last,
      );
      return store;
    }

    testWidgets('can be two again, and undone', (tester) async {
      final store = await openTransfer(tester);
      await tapAndSettle(tester, part);
      expect(find.text('Deux opérations séparées maintenant'), findsOneWidget);
      final two = await of(tester, store, 25000);
      expect(two, hasLength(2));
      expect(
        {for (final one in two) (one as Payment).payee},
        {'Épargne du mois', 'Versement'},
      );
      // Not asked again.
      expect(await waiting(tester, store), 1);
      await tapAndSettle(tester, find.text('Annuler'));
      expect(await of(tester, store, 25000), hasLength(1));
    });

    testWidgets('asks before it drops what was typed', (tester) async {
      final store = await openTransfer(tester);
      await type(tester, '9');
      await tapAndSettle(tester, part);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(await of(tester, store, 25000), hasLength(1));
    });

    testWidgets('says so when it is too late to undo', (tester) async {
      final store = await openTransfer(tester);
      await tapAndSettle(tester, part);
      final one = (await of(tester, store, 25000)).first;
      await tester.runAsync(() => store.entries.delete(one.id!, testChange()));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Annuler'));
      expect(says('Trop tard pour annuler'), findsOneWidget);
    });
  });

  testWidgets('a transfer written as one has no such button', (tester) async {
    await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await tapAndSettle(tester, says('Compte courant vers Espèces'));
    expect(find.text('Ce sont deux opérations séparées'), findsNothing);
  });
}
