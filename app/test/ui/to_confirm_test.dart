import 'package:engines/engines.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// The categories that the app found, until the user agrees (`SCR-008`).
void main() {
  Future<Store> open(WidgetTester tester) async {
    final store = await showApp(tester, ledger: fillGuesses);
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await tapAndSettle(tester, find.text('6 catégories à confirmer'));
    return store;
  }

  bool isOn(WidgetTester tester, String words) =>
      tester.widget<RawChip>(chip(words)).selected;

  Finder block(String name) =>
      find.ancestor(of: find.text(name), matching: find.byType(Card));

  Finder inBlock(String name, String words) =>
      find.descendant(of: block(name), matching: find.text(words));

  Future<List<Split>> partsOf(
    WidgetTester tester,
    Store store,
    bool Function(Payment) isOne,
  ) async => [
    for (final entry in await entries(tester, store))
      if (entry is Payment && isOne(entry)) ...entry.splits,
  ];

  Future<List<Split>> port(WidgetTester tester, Store store) => partsOf(
    tester,
    store,
    (entry) => entry.rawText?.contains('PHARMACIE') ?? false,
  );

  Future<int> waiting(WidgetTester tester, Store store) =>
      readLedger(tester, store.guesses.count().first);

  testWidgets('the most frequent first, each with its reason', (tester) async {
    await open(tester);
    final titles = [
      for (final name in [
        'Chez Nadia',
        'PHARMACIE DU PORT',
        'BOULANGERIE ANGE',
      ])
        tester.getTopLeft(find.text(name)).dy,
    ];
    expect(titles, [...titles]..sort());
    for (final (name, what, why) in [
      (
        'Chez Nadia',
        'Restaurants · 3 opérations',
        'D’après vos opérations au même endroit',
      ),
      (
        'PHARMACIE DU PORT',
        'Pharmacie · 2 opérations',
        'D’après « PHARMACIE » dans la liste de l’application',
      ),
      (
        'BOULANGERIE ANGE',
        'Boulangerie · Une opération',
        'D’après « BOULANGERIE » dans la liste de l’application',
      ),
    ]) {
      expect(inBlock(name, what), findsOneWidget);
      expect(
        find.descendant(of: block(name), matching: says(why)),
        findsOneWidget,
      );
    }
  });

  testWidgets('one tap confirms a block, and undo asks again', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, inBlock('PHARMACIE DU PORT', 'Confirmer'));
    expect(block('PHARMACIE DU PORT'), findsNothing);
    expect(find.text('2 catégories confirmées'), findsOneWidget);
    for (final part in await port(tester, store)) {
      expect(part.isConfirmed, isTrue);
      expect(part.source, CategorySource.starter);
    }
    expect(await waiting(tester, store), 4);
    await tapAndSettle(tester, find.text('Annuler'));
    expect(block('PHARMACIE DU PORT'), findsOneWidget);
    expect(await waiting(tester, store), 6);
  });

  testWidgets('a second tap at once leaves the undo of the first', (
    tester,
  ) async {
    final store = await open(tester);
    final button = inBlock('PHARMACIE DU PORT', 'Confirmer');
    await tester.tap(button);
    await tester.tap(button);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.text('2 catégories confirmées'), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    expect(await waiting(tester, store), 6);
  });

  testWidgets('a second tap that comes late does not confirm the next', (
    tester,
  ) async {
    await open(tester);
    final places = find.text('Confirmer');
    final count = places.evaluate().length;
    final place = tester.getCenter(places.first);
    await tester.tapAt(place);
    await letLedgerWork(tester);
    await tester.pump();
    // The next block has taken the place of the first.
    expect(places, findsNWidgets(count - 1));
    await tester.tapAt(tester.getCenter(places.first));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(places, findsNWidgets(count - 1));
  });

  testWidgets('another category for all of a block', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, inBlock('PHARMACIE DU PORT', 'Changer'));
    // Money that left is not an income.
    await tester.enterText(find.byType(TextField).last, 'salaire');
    await tester.pumpAndSettle();
    expect(find.text('Salaire'), findsNothing);
    await tester.enterText(find.byType(TextField).last, '');
    await tester.pumpAndSettle();
    await findAndTap(tester, find.text('Médecin'));
    expect(find.text('2 catégories changées'), findsOneWidget);
    expect(block('PHARMACIE DU PORT'), findsNothing);
    final said = await port(tester, store);
    expect({for (final part in said) part.source}, {CategorySource.user});
    await tapAndSettle(tester, find.text('Annuler'));
    expect(inBlock('PHARMACIE DU PORT', 'Pharmacie · 2 opérations'), findsOne);
  });

  testWidgets('the same category again is a yes', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, inBlock('PHARMACIE DU PORT', 'Changer'));
    await findAndTap(tester, find.text('Pharmacie'));
    expect(find.text('2 catégories confirmées'), findsOneWidget);
    for (final part in await port(tester, store)) {
      expect((part.source, part.isConfirmed), (CategorySource.starter, true));
    }
  });

  testWidgets('what a statement holds is asked about', (tester) async {
    final store = await open(tester);
    await tester.runAsync(() async {
      final held = (await store.accounts.watchBalances(testDay).first)
          .singleWhere((held) => held.account.name == 'Compte courant');
      final gap = await store.accounts.reconcile(
        held.account.id!,
        day: testDay,
        stated: held.balance,
        change: testChange(),
      );
      expect(gap.isZero, isTrue);
    });
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    Future<void> change() async {
      await tapAndSettle(tester, inBlock('PHARMACIE DU PORT', 'Changer'));
      await findAndTap(tester, find.text('Médecin'));
      expect(says('Changer ce que le relevé confirme'), findsOneWidget);
    }

    await change();
    await tapAndSettle(tester, find.text('Annuler'));
    await tester.pump(const Duration(seconds: 1));
    expect(await waiting(tester, store), 6);
    await change();
    await tapAndSettle(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Changer'),
      ),
    );
    expect(find.text('2 catégories changées'), findsOneWidget);
    expect(await waiting(tester, store), 4);
    // To agree changes nothing that a statement holds.
    await tester.pump(const Duration(seconds: 1));
    await tapAndSettle(tester, inBlock('Chez Nadia', 'Confirmer'));
    expect(find.text('3 catégories confirmées'), findsOneWidget);
  });

  testWidgets('a screen reader hears what each button is about', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await open(tester);
    expect(
      find.bySemanticsLabel('Confirmer Restaurants pour Chez Nadia'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Changer la catégorie de Chez Nadia'),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('the banner and the marks go once all is confirmed', (
    tester,
  ) async {
    await open(tester);
    await tapAndSettle(tester, find.byType(BackButton));
    Future<void> goDown() async {
      await tester.drag(find.byType(EntryTile).first, const Offset(0, -900));
      await tester.pumpAndSettle();
    }

    await goDown();
    expect(says('Restaurants (auto)'), findsNWidgets(3));
    expect(says('Pharmacie (auto)'), findsNWidgets(2));
    await tester.drag(find.byType(EntryTile).first, const Offset(0, 2000));
    await tester.pumpAndSettle();
    // Not over what a search finds.
    await tester.enterText(find.byType(TextField), 'nadia');
    await tester.pump(const Duration(milliseconds: 300));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.byType(EntryTile), findsNWidgets(5));
    expect(find.textContaining('à confirmer'), findsNothing);
    await tester.enterText(find.byType(TextField), '');
    await tester.pump(const Duration(milliseconds: 300));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('6 catégories à confirmer'));
    for (var left = 3; left > 0; left--) {
      await tapAndSettle(tester, find.text('Confirmer').first);
    }
    expect(find.text('Tout est confirmé.'), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.textContaining('à confirmer'), findsNothing);
    await goDown();
    expect(says('Restaurants'), findsWidgets);
    expect(says('(auto)'), findsNothing);
  });

  testWidgets('a search goes on being typed when the banner goes', (
    tester,
  ) async {
    await showApp(tester, ledger: fillGuesses);
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await tapAndSettle(tester, find.byType(TextField));
    tester.testTextInput.enterText('nad');
    await tester.pump(const Duration(milliseconds: 300));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.textContaining('à confirmer'), findsNothing);
    expect(
      tester
          .state<EditableTextState>(find.byType(EditableText))
          .widget
          .focusNode
          .hasFocus,
      isTrue,
    );
  });

  testWidgets('an entry says why it has its category', (tester) async {
    await open(tester);
    await tapAndSettle(tester, find.byType(BackButton));
    await findAndTap(tester, says('Boulangerie (auto)'));
    const why = 'D’après « BOULANGERIE » dans la liste de l’application';
    expect(says(why), findsOneWidget);
    // Heard when it changes: it may be out of sight then.
    expect(
      find.ancestor(
        of: says(why),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && (widget.properties.liveRegion ?? false),
        ),
      ),
      findsOneWidget,
    );
    await tapAndSettle(tester, chip('Courses'));
    expect(says(why), findsNothing);
    expect(find.text('Catégorie choisie par vous'), findsOneWidget);
  });

  testWidgets('each part of a divided entry says why too', (tester) async {
    await open(tester);
    await tapAndSettle(tester, find.byType(BackButton));
    await findAndTap(tester, says('Boulangerie (auto)'));
    await tapAndSettle(tester, find.text('Plus'));
    await findAndTap(tester, find.byIcon(Icons.call_split));
    expect(says('D’après « BOULANGERIE »'), findsOneWidget);
    expect(find.text('Catégorie choisie par vous'), findsNothing);
  });

  testWidgets('a part that was just picked says nothing of it', (tester) async {
    await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    await type(tester, '9');
    await tapAndSettle(tester, chip('Courses'));
    await tapAndSettle(tester, find.text('Plus'));
    await findAndTap(tester, find.byIcon(Icons.call_split));
    expect(find.text('Courses'), findsWidgets);
    expect(find.text('Catégorie choisie par vous'), findsNothing);
  });

  testWidgets('a new entry says why once a name is typed', (tester) async {
    await showApp(tester, ledger: fillGuesses);
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    await type(tester, '9');
    await tester.enterText(find.byType(TextField), 'Chez Nadia');
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.text('Catégorie habituelle à cet endroit'), findsOneWidget);
    await tapAndSettle(tester, chip('Courses'));
    expect(isOn(tester, 'Courses'), isTrue);
    expect(find.text('Catégorie choisie par vous'), findsNothing);
  });
}
