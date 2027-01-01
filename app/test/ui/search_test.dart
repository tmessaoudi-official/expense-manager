import 'package:engines/engines.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

const _ofTheBounds = {
  '2027', '31 déc.', '1er déc.', '30 nov.', 'Pharmacie', '1er janv.', '2025', //
};

/// `SCR-006` and `LED-009`, as the user meets them.
void main() {
  Future<Store> open(
    WidgetTester tester, [
    Future<void> Function(Store) ledger = fillLedger,
    Size phone = ordinaryPhone,
  ]) async {
    final store = await showApp(tester, ledger: ledger, phone: phone);
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    return store;
  }

  final field = find.byType(TextField);

  Future<void> look(WidgetTester tester, String text) async {
    await tester.enterText(field, text);
    await tester.pump(const Duration(milliseconds: 300));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  /// The titles of the entries that are shown.
  List<String?> shown(WidgetTester tester) => [
    for (final tile in tester.widgetList<ListTile>(
      find.descendant(
        of: find.byType(EntryTile),
        matching: find.byType(ListTile),
      ),
    ))
      (tile.title! as Text).data,
  ];

  /// What is told above them.
  List<String> summary(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(
        of: find.byType(FoundSummary),
        matching: find.byType(Text),
      ),
    ))
      text.data!.replaceAll(RegExp('[\u00a0\u202f]'), ' '),
  ];

  Future<void> filter(WidgetTester tester) =>
      tapAndSettle(tester, find.byTooltip('Filtrer'));
  Future<void> apply(WidgetTester tester) =>
      tapAndSettle(tester, find.text('Voir les opérations'));

  testWidgets('typing looks through the entries, and the cross brings them '
      'all back', (tester) async {
    await open(tester);
    final all = shown(tester);
    expect(find.byType(FoundSummary), findsNothing);
    await look(tester, 'epicerie');
    expect(shown(tester), ['Épicerie Barbès']);
    expect(find.text('Une opération'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(FoundSummary),
        matching: amount('-32,15 €'),
      ),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.byTooltip('Effacer la recherche'));
    expect(shown(tester), all);
    expect(find.byType(FoundSummary), findsNothing);
    expect(find.byTooltip('Effacer la recherche'), findsNothing);
  });

  testWidgets('the ledger is asked once the user stops typing', (tester) //
  async {
    await open(tester);
    final all = shown(tester);
    for (final text in ['e', 'ep', 'epi']) {
      await tester.enterText(field, text);
      await tester.pump(const Duration(milliseconds: 100));
      await letLedgerWork(tester);
    }
    expect(shown(tester), all);
    await tester.pump(const Duration(milliseconds: 300));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(shown(tester), ['Épicerie Barbès']);
  });

  testWidgets('the field keeps the keyboard when nothing is found', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(field);
    for (final text in ['zzz', 'zzzz', '', 'dar']) {
      await look(tester, text);
      expect(
        tester
            .state<EditableTextState>(find.byType(EditableText))
            .widget
            .focusNode
            .hasFocus,
        isTrue,
        reason: 'after "$text"',
      );
    }
    expect(shown(tester), ['Dar El Marsa']);
  });

  testWidgets('nothing found says what was looked for, and one button clears '
      'it', (tester) async {
    await open(tester);
    await filter(tester);
    await tapAndSettle(tester, find.text('Le mois dernier'));
    await apply(tester);
    await look(tester, 'zzz');
    expect(
      find.text('Aucune opération pour\u00a0: zzz · Du 1er nov. au 30 nov.'),
      findsOneWidget,
    );
    await tapAndSettle(
      tester,
      find.widgetWithText(FilledButton, 'Effacer la recherche'),
    );
    expect(shown(tester), hasLength(greaterThan(3)));
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(find.byType(InputChip), findsNothing);
  });

  testWidgets('totals are given for each currency, with what is uncertain in '
      'them', (tester) async {
    await open(tester, fillTravels);
    await filter(tester);
    await tapAndSettle(tester, find.text('Ce mois-ci'));
    await apply(tester);
    // 2,314.00 of salary, less 32.15, 2.50, 86.40, 200.00, 3.00, 50.00 and
    // 30.50. What went from one account to another in euros is not in it.
    expect(summary(tester), [
      '11 opérations',
      '+1 909,45 €',
      '+616,250 TND',
      'Contient un montant estimé',
      'Une opération sans taux n’est pas comptée',
    ]);
  });

  testWidgets('what was paid back is told under the total', (tester) async {
    await open(tester, fillPaidBack);
    await look(tester, 'nadia');
    // The dinner of 45.00, and the 31.50 that came back for it. So did 10.00
    // from somebody else.
    expect(summary(tester), [
      '2 opérations',
      '-13,50 €',
      'Remboursé sur ces dépenses : 41,50 €',
    ]);
    await look(tester, 'train');
    expect(says('Remboursé sur'), findsNothing);
  });

  testWidgets('each filter is a chip that takes itself away', (tester) async {
    await open(tester);
    await filter(tester);
    await tester.enterText(field.at(0), '2');
    await tester.enterText(field.at(1), '1 000,50');
    await tester.pump();
    await tapAndSettle(tester, find.text('Compte courant'));
    await findAndTap(tester, find.text('Toutes les catégories'));
    await pickInList(tester, 'Alimentation');
    await apply(tester);
    expect(shown(tester), ['Épicerie Barbès', 'Le Marché du coin']);
    for (final words in ['De 2 à 1000,5', 'Compte courant', 'Alimentation']) {
      expect(chip(words), findsOneWidget);
    }
    // Only the groceries of the divided purchase.
    expect(
      find.descendant(
        of: find.byType(FoundSummary),
        matching: amount('-94,55 €'),
      ),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.byTooltip('Retirer\u00a0: Alimentation'));
    expect(chip('Alimentation'), findsNothing);
    expect(chip('Compte courant'), findsOneWidget);
    expect(shown(tester), contains('Virement'));
  });

  testWidgets('days and amounts given the wrong way round are put right', (
    tester,
  ) async {
    await open(tester);
    await filter(tester);
    await tester.enterText(field.at(0), '100');
    await tester.enterText(field.at(1), '30');
    await tester.pump();
    await apply(tester);
    expect(chip('De 30 à 100'), findsOneWidget);
    expect(shown(tester), contains('Le Marché du coin'));
    await tapAndSettle(tester, find.byTooltip('Retirer\u00a0: De 30 à 100'));
    await filter(tester);
    for (final (field, day) in [
      ('Premier jour', '21'),
      ('Dernier jour', '20'),
    ]) {
      await tapAndSettle(tester, find.text(field));
      await tapAndSettle(tester, find.text(day));
      await tapAndSettle(tester, find.text('OK'));
    }
    await apply(tester);
    expect(chip('Du 20 déc. au 21 déc.'), findsOneWidget);
    expect(shown(tester), contains('Dar El Marsa'));
  });

  testWidgets('an amount that is none is said, and nothing is applied', (
    tester,
  ) async {
    await open(tester);
    await filter(tester);
    await tester.enterText(field.at(0), 'trente');
    await tester.pump();
    expect(find.text('Un nombre, par exemple 12,50'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    expect(find.text('Corrigez le montant'), findsOneWidget);
  });

  testWidgets('what is typed stays when a filter is added at once', (
    tester,
  ) async {
    await open(tester);
    await tester.enterText(field, 'dar');
    // At once: before the pause that follows the typing is over.
    await tester.tap(find.byTooltip('Filtrer'));
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Ce mois-ci'));
    await apply(tester);
    expect(shown(tester), ['Dar El Marsa']);
  });

  testWidgets('a deleted entry leaves the list and the totals, and comes '
      'back', (tester) async {
    final store = await open(tester);
    await look(tester, 'marsa');
    await tester.drag(find.byType(EntryTile), const Offset(-400, 0));
    await tester.pumpAndSettle();
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.text('Aucune opération pour\u00a0: marsa'), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    expect(shown(tester), ['Dar El Marsa']);
    expect(await entries(tester, store), hasLength(6));
  });

  testWidgets('a long search reads more as the user goes down', (tester) //
  async {
    await open(tester, (store) async {
      await fillLedger(store);
      final account = (await store.accounts.watch().first).first;
      final cent = Money(-100, account.currency);
      await store.entries.save([
        for (var i = 1; i <= 230; i++)
          Payment(
            accountId: account.id!,
            day: Day(2026, 11, 30).addDays(-i),
            amount: cent,
            splits: [Split(amount: cent)],
            payee: 'Pain $i',
          ),
      ], testChange());
    });
    await look(tester, 'pain');
    expect(find.text('230 opérations'), findsOneWidget);
    for (var i = 0; i < 60 && find.text('Pain 230').evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -700));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
    }
    expect(find.text('Pain 230'), findsOneWidget);
  });

  group('each way to filter', () {
    for (final (choice, words, found) in [
      ('voyage', 'voyage', ['Dar El Marsa']),
      ('Confirmée', 'Confirmée', ['Pharmacie']),
      ('Dinar tunisien', 'Dinar tunisien', ['Dar El Marsa']),
      ('Ce mois-ci', 'Du 1er déc. au 31 déc.', ['31 déc.', '1er déc.']),
      ('Le mois dernier', 'Du 1er nov. au 30 nov.', ['30 nov.', 'Pharmacie']),
      (
        'Cette année',
        'Du 1er janv. au 31 déc.',
        ['31 déc.', '1er déc.', '30 nov.', 'Pharmacie', '1er janv.'],
      ),
    ]) {
      testWidgets('"$choice" finds what it says, and a second tap takes it '
          'back', (tester) async {
        await open(tester, (store) async {
          await fillLedger(store);
          final account = (await store.accounts.watch().first).first;
          final cent = Money(-100, account.currency);
          await store.entries.save([
            for (final (day, payee, status) in [
              (Day(2027, 1, 1), '2027', EntryStatus.pending),
              (Day(2026, 12, 31), '31 déc.', EntryStatus.pending),
              (Day(2026, 12, 1), '1er déc.', EntryStatus.pending),
              (Day(2026, 11, 30), '30 nov.', EntryStatus.pending),
              (Day(2026, 11, 1), 'Pharmacie', EntryStatus.cleared),
              (Day(2026, 1, 1), '1er janv.', EntryStatus.pending),
              (Day(2025, 12, 31), '2025', EntryStatus.pending),
            ])
              Payment(
                accountId: account.id!,
                day: day,
                amount: cent,
                splits: [Split(amount: cent)],
                payee: payee,
                status: status,
              ),
          ], testChange());
        }, longPhone);
        // Those of the fixture are all of December.
        final others = {
          for (final title in shown(tester))
            if (title != 'Dar El Marsa' && !_ofTheBounds.contains(title)) title,
        };
        await filter(tester);
        await findAndTap(tester, chip(choice));
        await apply(tester);
        expect(chip(words), findsOneWidget);
        expect([
          for (final title in shown(tester))
            if (!others.contains(title) &&
                (title != 'Dar El Marsa' || found.contains(title)))
              title,
        ], found);

        // The chip leads back to the page, where it is still chosen.
        await tapAndSettle(tester, chip(words));
        await findAndTap(tester, chip(choice));
        await apply(tester);
        expect(find.byType(InputChip), findsNothing);
        expect(find.byType(FoundSummary), findsNothing);
      });
    }

    testWidgets('one day, or one amount, is said once', (tester) async {
      await open(tester);
      await filter(tester);
      await tester.enterText(field.at(0), '38,75');
      await tester.enterText(field.at(1), '38,75');
      for (final field in ['Premier jour', 'Dernier jour']) {
        await tapAndSettle(tester, find.text(field));
        await tapAndSettle(tester, find.text('20'));
        await tapAndSettle(tester, find.text('OK'));
      }
      await apply(tester);
      expect(shown(tester), ['Dar El Marsa']);
      expect(chip('20 déc.'), findsOneWidget);
      expect(chip('38,75'), findsOneWidget);
      // What was typed is there again.
      await filter(tester);
      expect(
        [
          for (final one in tester.widgetList<TextField>(field))
            one.controller!.text,
        ],
        ['38,75', '38,75'],
      );
    });

    testWidgets('a category of income, or one archived since', (tester) async {
      await open(tester, (store) async {
        await fillLedger(store);
        final categories = await store.categories.watch().first;
        await store.categories.archive(
          categories.singleWhere((one) => one.nameKey == 'food.coffee').id!,
          testChange(),
        );
      });
      for (final (before, category, found) in [
        ('Toutes les catégories', 'Salaire', 'Salaire'),
        ('Salaire', 'Café', 'Café'),
      ]) {
        await filter(tester);
        await findAndTap(tester, chip(before));
        await pickInList(tester, category);
        await apply(tester);
        expect(shown(tester), [found]);
      }
    });
  });

  testWidgets('a currency nothing is in any more is still offered while it is '
      'chosen', (tester) async {
    final store = await open(tester, fillTravels);
    await filter(tester);
    await findAndTap(tester, chip('Franc CFA (BCEAO)'));
    await apply(tester);
    expect(shown(tester), ['Taxi Yoff']);
    final ride = (await entries(
      tester,
      store,
    )).whereType<Payment>().firstWhere((entry) => entry.payee == 'Taxi Yoff');
    await tester.runAsync(() => store.entries.delete(ride.id!, testChange()));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    await filter(tester);
    expect(chip('Franc CFA (BCEAO)'), findsOneWidget);
  });

  testWidgets('a category merged into another is no filter any more', (
    tester,
  ) async {
    final store = await open(tester);
    await filter(tester);
    await findAndTap(tester, chip('Toutes les catégories'));
    await pickInList(tester, 'Restaurants');
    await apply(tester);
    expect(shown(tester), ['Dar El Marsa']);
    await tester.runAsync(() async {
      final categories = await store.categories.watch().first;
      String of(String key) =>
          categories.singleWhere((one) => one.nameKey == key).id!;
      await store.categories.merge(
        from: of('food.restaurants'),
        into: of('food.coffee'),
        change: testChange(),
      );
    });
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.byType(InputChip), findsNothing);
    expect(shown(tester), hasLength(6));
  });

  testWidgets('what was typed a moment ago outlives a filter taken away', (
    tester,
  ) async {
    await open(tester);
    await filter(tester);
    await tapAndSettle(tester, find.text('Ce mois-ci'));
    await apply(tester);
    await tester.enterText(field, 'dar');
    // At once: before the pause that follows the typing is over.
    await tester.tap(find.byTooltip('Retirer\u00a0: Du 1er déc. au 31 déc.'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.byType(InputChip), findsNothing);
    expect(shown(tester), ['Dar El Marsa']);
  });

  testWidgets('the cross of the text leaves the filters, and the key of the '
      'keyboard does not wait', (tester) async {
    // High enough for every entry: a row out of sight is not built.
    await open(tester, fillLedger, const Size(412, 1200));
    await filter(tester);
    await tapAndSettle(tester, find.text('Ce mois-ci'));
    await apply(tester);
    await tester.enterText(field, 'dar');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await letLedgerWork(tester);
    expect(shown(tester), ['Dar El Marsa']);
    await tapAndSettle(tester, find.byTooltip('Effacer la recherche'));
    expect(shown(tester), hasLength(6));
    expect(chip('Du 1er déc. au 31 déc.'), findsOneWidget);
  });

  testWidgets('the keyboard does not come back over what was found', (
    tester,
  ) async {
    await open(tester);
    await tester.showKeyboard(field);
    await look(tester, 'dar');
    expect(tester.testTextInput.isVisible, isTrue);
    await filter(tester);
    await tapAndSettle(tester, find.text('Ce mois-ci'));
    await apply(tester);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('a screen reader is told what was found, and when nothing '
      'was', (tester) async {
    await open(tester);
    await look(tester, 'dar');
    bool isSaid(Finder finder) =>
        tester.getSemantics(finder).flagsCollection.isLiveRegion;
    expect(isSaid(find.text('Une opération')), isTrue);
    await look(tester, 'zzz');
    expect(isSaid(find.textContaining('Aucune opération pour')), isTrue);
  });

  testWidgets('an amount is read as the language writes it', (tester) async {
    await showApp(tester, ledger: fillLedger, language: TestLanguage.english);
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    for (final (typed, words) in [
      ('1,000', '1000 or more'),
      ('1,234.50', '1234.5 or more'),
      ('12,5', '12.5 or more'),
    ]) {
      await tapAndSettle(tester, find.byTooltip('Filter'));
      await tester.enterText(field.at(0), typed);
      await tester.pump();
      await tapAndSettle(tester, find.text('Show the transactions'));
      expect(chip(words), findsOneWidget, reason: typed);
    }
  });

  testWidgets('an empty ledger has nothing to look for', (tester) async {
    await showApp(tester);
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    expect(field, findsNothing);
    expect(find.text('Rien d’enregistré pour l’instant.'), findsOneWidget);
  });
}
