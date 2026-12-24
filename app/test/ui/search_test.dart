import 'package:engines/engines.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// `SCR-006` and `LED-009`, as the user meets them.
void main() {
  Future<Store> open(
    WidgetTester tester, [
    Future<void> Function(Store) ledger = fillLedger,
  ]) async {
    final store = await showApp(tester, ledger: ledger);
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
      find.text('Aucune opération pour\u00a0: zzz · Du 1 nov. au 30 nov.'),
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
    final summary = [
      for (final text in tester.widgetList<Text>(
        find.descendant(
          of: find.byType(FoundSummary),
          matching: find.byType(Text),
        ),
      ))
        text.data!.replaceAll(RegExp('[\u00a0\u202f]'), ' '),
    ];
    // 2,314.00 of salary, less 32.15, 2.50, 86.40, 200.00, 3.00, 50.00 and
    // 30.50. What went from one account to another in euros is not in it.
    expect(summary, [
      '11 opérations',
      '+1 909,45 €',
      '+616,250 TND',
      'Contient un montant estimé',
      'Une opération sans taux n’est pas comptée',
    ]);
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

  testWidgets('an empty ledger has nothing to look for', (tester) async {
    await showApp(tester);
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    expect(field, findsNothing);
    expect(find.text('Rien d’enregistré pour l’instant.'), findsOneWidget);
  });
}
