import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// Entries the user wants to come back to (`LED-017`).
void main() {
  Future<Store> open(
    WidgetTester tester, {
    Future<void> Function(Store) ledger = fillToReview,
  }) async {
    final store = await showApp(
      tester,
      ledger: ledger,
      phone: const Size(412, 2400),
    );
    await tapAndSettle(tester, find.text('Opérations'));
    return store;
  }

  Future<List<Entry>> marked(WidgetTester tester, Store store) async => [
    for (final one in await entries(tester, store))
      if (one.isToReview) one,
  ];

  testWidgets('a mark is put on a new one, and only then it is said', (
    tester,
  ) async {
    final store = await open(tester, ledger: fillLedger);
    expect(says('à revoir'), findsNothing);
    await add(tester);
    await type(tester, '12');
    await tapAndSettle(tester, chip('À revoir'));
    await save(tester);
    expect(find.text('Une opération à revoir'), findsOneWidget);
    expect((await marked(tester, store)).single, isA<Payment>());
  });

  testWidgets('a tap shows only them, until none is left', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, find.text('2 opérations à revoir'));
    expect(find.byType(EntryTile), findsNWidgets(2));
    // A transfer says it too.
    expect(says('vers Espèces · à revoir'), findsOneWidget);
    for (var left = 1; left >= 0; left--) {
      await tapAndSettle(tester, find.byType(EntryTile).first);
      expect(tester.widget<RawChip>(chip('À revoir')).selected, isTrue);
      await tapAndSettle(tester, chip('À revoir'));
      await save(tester);
      expect(find.byType(EntryTile), findsNWidgets(left));
      expect(await marked(tester, store), hasLength(left));
    }
    expect(find.text('Plus rien à revoir.'), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));
    expect(says('à revoir'), findsNothing);
  });

  testWidgets('the mark alone asks nothing, and agrees to no category', (
    tester,
  ) async {
    final store = await open(
      tester,
      ledger: (store) async {
        await fillOwner(store);
        final euro = Currency.of('EUR');
        final bank = await store.accounts.save(
          Account(
            name: 'Banque',
            type: AccountType.current,
            country: 'FR',
            opening: Money(10000, euro),
            openingDay: Day(2026, 12, 1),
          ),
          testChange(),
        );
        final category = (await store.categories.watch().first).firstWhere(
          (one) => one.kind == CategoryKind.expense,
        );
        final paid = Money(-1200, euro);
        await store.entries.save([
          Payment(
            accountId: bank,
            day: testDay,
            amount: paid,
            splits: [
              Split(
                amount: paid,
                categoryId: category.id,
                source: CategorySource.words,
                evidence: const {'marche'},
              ),
            ],
            payee: 'Marché',
          ),
        ], testChange());
        await store.accounts.reconcile(
          bank,
          day: testDay,
          stated: Money(8800, euro),
          change: testChange(),
        );
      },
    );
    await tapAndSettle(tester, find.byType(EntryTile).first);
    await tapAndSettle(tester, chip('À revoir'));
    await save(tester);
    final one = (await marked(tester, store)).single as Payment;
    expect(one.splits.single.isConfirmed, isFalse);
  });

  testWidgets('the calendar says how many too', (tester) async {
    await open(tester);
    await tapAndSettle(tester, find.text('Calendrier'));
    await tapAndSettle(tester, find.text('2 opérations à revoir'));
    expect(find.byType(EntryTile), findsNWidgets(2));
  });

  testWidgets('the filter finds them', (tester) async {
    await open(tester);
    await tapAndSettle(tester, find.byIcon(Icons.tune));
    await tapAndSettle(tester, chip('À revoir'));
    await tapAndSettle(tester, find.text('Voir les opérations'));
    expect(find.byType(EntryTile), findsNWidgets(2));
    expect(chip('À revoir'), findsOneWidget);
  });
}
