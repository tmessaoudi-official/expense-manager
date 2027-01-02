import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../moving/former.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// What the pages say of a history that came from another app (`ENG-043`).
void main() {
  Future<Store> open(WidgetTester tester, [String? tab]) async {
    final store = await showApp(
      tester,
      ledger: fillMoved,
      phone: const Size(412, 2400),
    );
    if (tab != null) await tapAndSettle(tester, find.text(tab));
    return store;
  }

  testWidgets('an entry is called by what was written there, until somebody is '
      'named', (tester) async {
    await open(tester, 'Opérations');
    // What was typed here is gone: the other app is the truth.
    expect(find.text('Le Marché du coin'), findsNothing);
    await tapAndSettle(tester, find.text('JARDINERIE'));
    expect(
      says('Dans l’autre application : Potager · JARDINERIE'),
      findsOneWidget,
    );
  });

  testWidgets('one that was typed here too keeps the name given here', (
    tester,
  ) async {
    await open(tester, 'Opérations');
    await tapAndSettle(tester, find.text('Épicerie Barbès'));
    expect(says('Dans l’autre application : Courses · BARBES'), findsOneWidget);
    expect(find.text('Le petit déjeuner de dimanche'), findsOneWidget);
  });

  testWidgets('what only corrected a balance is a line of the month, neither '
      'spent nor earned', (tester) async {
    final store = await open(tester);
    final month = (await readLedger(
      tester,
      store.months
          .watch(
            first: const Month(2026, 12),
            last: const Month(2026, 12),
            until: testDay,
          )
          .first,
    )).results[(const Month(2026, 12), 'EUR')]!;
    expect(month.all.moneyOut.minor, 3815);
    await tapAndSettle(tester, find.byIcon(Icons.bar_chart).first);
    await tapAndSettle(tester, find.text('Non expliqué'));
    expect(says('-7,50'), findsWidgets);
    expect(says('Corrige seulement le solde'), findsOneWidget);
    expect(find.byType(EntryTile), findsOneWidget);
  });

  testWidgets('a correction is explained once its category is known', (
    tester,
  ) async {
    final store = await open(tester, 'Opérations');
    await tapAndSettle(tester, find.text('Non expliqué'));
    expect(says('Corrige seulement le solde'), findsOneWidget);
    // Nobody was paid, and it takes no fee.
    expect(find.byIcon(Icons.toll_outlined), findsNothing);
    await tapAndSettle(tester, chip('Courses'));
    expect(says('Corrige seulement le solde'), findsNothing);
    await save(tester);
    final one = (await entries(
      tester,
      store,
    )).whereType<Payment>().firstWhere((one) => one.amount.minor == -750);
    expect(one.isUnexplained, isFalse);
    expect(one.splits.single.source, CategorySource.user);
  });

  testWidgets('a correction is neither copied nor repeated', (tester) async {
    await open(tester);
    await tapAndSettle(tester, find.byIcon(Icons.bar_chart).first);
    await tapAndSettle(tester, find.text('Non expliqué'));
    await tapAndSettle(tester, find.byType(EntryTile).first);
    expect(find.byTooltip('Supprimer'), findsOneWidget);
    expect(find.byTooltip('Dupliquer'), findsNothing);
    expect(find.byIcon(Icons.event_repeat_outlined), findsNothing);
  });

  testWidgets('a search says how many corrections its sum leaves out', (
    tester,
  ) async {
    await open(tester, 'Opérations');
    await tapAndSettle(tester, find.byTooltip('Filtrer'));
    await tapAndSettle(tester, find.text('Ce mois-ci'));
    await tapAndSettle(tester, find.text('Voir les opérations'));
    expect(says('1 correction de solde'), findsOneWidget);
  });
}
