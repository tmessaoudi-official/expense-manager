import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// The category that the app proposes while an entry is typed (`CAP-001`,
/// `RUL-004`).
void main() {
  /// Types 9 euros at [payee], and waits for the pause that asks.
  Future<void> typePayee(WidgetTester tester, String payee) async {
    await tester.enterText(find.byType(TextField), payee);
    await tester.pump(const Duration(milliseconds: 300));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  Future<void> start(WidgetTester tester) async {
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    await type(tester, '9');
  }

  Future<Split> saved(WidgetTester tester, Store store) async =>
      ((await entries(tester, store)).first as Payment).splits.single;

  bool isOn(WidgetTester tester, String words) =>
      tester.widget<RawChip>(chip(words)).selected;

  testWidgets('a name never seen is given one, that Save confirms', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    await start(tester);
    await typePayee(tester, 'Pharmacie du port');
    expect(isOn(tester, 'Pharmacie, proposée'), isTrue);
    await save(tester);
    final part = await saved(tester, store);
    expect(part.source, CategorySource.starter);
    expect(part.evidence, {'PHARMACIE'});
    expect(part.isConfirmed, isTrue);
    // It was agreed to, not picked: nothing is asked for the next ones.
    expect(find.text('Toujours'), findsNothing);
  });

  testWidgets('a tap on it confirms it', (tester) async {
    final store = await showApp(tester, ledger: fillLedger);
    await start(tester);
    await typePayee(tester, 'Pharmacie du port');
    await tapAndSettle(tester, chip('Pharmacie, proposée'));
    expect(isOn(tester, 'Pharmacie'), isTrue);
    await save(tester);
    final part = await saved(tester, store);
    expect(part.source, CategorySource.starter);
    expect(part.isConfirmed, isTrue);
  });

  testWidgets('money back is offered the category of the purchase', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    await start(tester);
    await typePayee(tester, 'Zorglub');
    await tapAndSettle(tester, chip('Courses'));
    await save(tester);
    await start(tester);
    await typePayee(tester, 'Zorglub');
    // Another purchase is none.
    expect(find.textContaining('remboursement'), findsNothing);
    await tapAndSettle(tester, chip('Revenu'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(isOn(tester, 'Courses, remboursement'), isFalse);
    await save(tester);
    expect((await saved(tester, store)).categoryId, isNull);
    await start(tester);
    await tapAndSettle(tester, chip('Revenu'));
    await typePayee(tester, 'Zorglub');
    await tapAndSettle(tester, chip('Courses, remboursement'));
    expect(isOn(tester, 'Courses, remboursement'), isTrue);
    await save(tester);
    final entry = (await entries(tester, store)).first as Payment;
    expect(entry.amount.isNegative, isFalse);
    expect(entry.splits.single.source, CategorySource.user);
    expect(entry.splits.single.categoryId, isNotNull);
  });

  testWidgets('the refund never hides the category that is picked', (
    tester,
  ) async {
    final store = await showApp(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        final account = (await store.accounts.watch().first).first;
        final amount = Money(1000, account.currency);
        // Each kind of income was used.
        await store.entries.save([
          for (final one in await store.categories.watch().first)
            if (one.kind == CategoryKind.income)
              Payment(
                accountId: account.id!,
                day: testDay,
                amount: amount,
                splits: [Split(amount: amount, categoryId: one.id)],
              ),
        ], testChange());
      },
    );
    await start(tester);
    await typePayee(tester, 'Zorglub');
    await tapAndSettle(tester, chip('Courses'));
    await save(tester);
    await start(tester);
    await tapAndSettle(tester, chip('Revenu'));
    final names = [
      for (final chip in tester.widgetList<ChoiceChip>(
        find.descendant(
          of: find.ancestor(
            of: find.text('Toutes les catégories'),
            matching: find.byType(Chips),
          ),
          matching: find.byType(ChoiceChip),
        ),
      ))
        (chip.label as ChipText).text,
    ];
    expect(names, hasLength(3));
    await tapAndSettle(tester, chip(names.last));
    await typePayee(tester, 'Zorglub');
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(chip('Courses, remboursement'), findsOneWidget);
    expect(isOn(tester, names.last), isTrue);
    await save(tester);
    expect((await saved(tester, store)).source, CategorySource.user);
  });

  testWidgets('what is not sure is only offered', (tester) async {
    final store = await showApp(tester, ledger: fillLedger);
    await start(tester);
    await typePayee(tester, 'Boulangerie pharmacie');
    expect(isOn(tester, 'Boulangerie, proposée'), isFalse);
    expect(isOn(tester, 'Pharmacie, proposée'), isFalse);
    await tapAndSettle(tester, chip('Pharmacie, proposée'));
    expect(isOn(tester, 'Pharmacie'), isTrue);
    await save(tester);
    expect((await saved(tester, store)).source, CategorySource.user);
  });

  testWidgets('it does not follow money that turns out to come in', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    await start(tester);
    await typePayee(tester, 'Pharmacie du port');
    await tapAndSettle(tester, chip('Revenu'));
    await tester.pump(const Duration(milliseconds: 300));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.textContaining('Pharmacie,'), findsNothing);
    await save(tester);
    expect((await saved(tester, store)).source, CategorySource.none);
    // What the user picked is a refund's.
    await start(tester);
    await typePayee(tester, 'Boulangerie du port');
    await tapAndSettle(tester, chip('Boulangerie, proposée'));
    await tapAndSettle(tester, chip('Revenu'));
    expect(isOn(tester, 'Boulangerie'), isTrue);
  });

  testWidgets('nothing moves from one letter to the next', (tester) async {
    final store = await showApp(tester, ledger: fillLedger);
    await start(tester);
    final field = find.byType(TextField);
    for (final (name, seen) in [
      ('Boulangerie pharmacie', false),
      ('Pharmacie du por', true),
    ]) {
      await typePayee(tester, name);
      final place = tester.getRect(field);
      await tester.enterText(field, '${name}t');
      await tester.pump();
      expect(isOn(tester, 'Pharmacie, proposée'), seen, reason: name);
      expect(tester.getRect(field), place, reason: name);
    }
    // What is on the screen is what is saved.
    await save(tester);
    expect((await saved(tester, store)).source, CategorySource.starter);
  });

  testWidgets('it goes with the name that said it', (tester) async {
    await showApp(tester, ledger: fillLedger);
    await start(tester);
    for (final name in ['Chez Zxqv', '']) {
      for (final said in ['Pharmacie', 'Boulangerie pharmacie']) {
        await typePayee(tester, said);
        expect(chip('Pharmacie, proposée'), findsOneWidget);
        await typePayee(tester, name);
        expect(chip('Pharmacie, proposée'), findsNothing, reason: name);
      }
    }
    // One that is sure takes the place of those that were not.
    await typePayee(tester, 'Boulangerie pharmacie');
    await typePayee(tester, 'Pharmacie du port');
    expect(chip('Boulangerie, proposée'), findsNothing);
  });

  testWidgets('the field being typed in stays in view', (tester) async {
    await showApp(tester, ledger: fillLedger, phone: smallPhone, textScale: 2);
    await start(tester);
    final field = find.byType(TextField);
    for (final name in ['Pharmacie du port', 'Boulangerie pharmacie']) {
      // At the lower edge, where a first look down leaves it.
      await tester.scrollUntilVisible(
        field,
        100,
        scrollable: find.byType(Scrollable).hitTestable().last,
      );
      Scrollable.ensureVisible(tester.element(field), alignment: 1).ignore();
      await tester.pumpAndSettle();
      // The frames that pass while someone types.
      await tester.enterText(field, name);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      await typePayee(tester, name);
      final list = tester.getRect(
        find.ancestor(of: field, matching: find.byType(ListView)).first,
      );
      final place = tester.getRect(field);
      expect(place.top, greaterThanOrEqualTo(list.top), reason: name);
      expect(place.bottom, lessThanOrEqualTo(list.bottom), reason: name);
    }
  });

  group('an answer that comes late', () {
    late Map<String, Completer<Categorised>> asked;

    Future<Store> open(WidgetTester tester) async {
      asked = {};
      final store = await showApp(
        tester,
        ledger: fillLedger,
        overrides: [
          suggestProvider.overrideWithValue(
            (entry, {required kind, required today}) =>
                (asked['${entry.payee} ${kind.name}'] = Completer()).future,
          ),
        ],
      );
      await start(tester);
      return store;
    }

    Future<Categorised> found(
      WidgetTester tester,
      Store store,
      String category,
    ) async {
      final all = await readLedger(tester, store.categories.watch().first);
      return Categorised(
        source: CategorySource.starter,
        categoryId: all.firstWhere((one) => one.nameKey == category).id,
        confidence: 5000,
        words: const {'X'},
        rules: const RuleOutcome(),
      );
    }

    Future<void> answer(
      WidgetTester tester,
      Store store,
      String payee,
      String category,
    ) async {
      asked['$payee expense']!.complete(await found(tester, store, category));
      await tester.pumpAndSettle();
    }

    testWidgets('is for the name that is there, or for none', (tester) async {
      final store = await open(tester);
      await typePayee(tester, 'Un');
      await typePayee(tester, 'Deux');
      await answer(tester, store, 'Deux', 'health.pharmacy');
      await answer(tester, store, 'Un', 'food.bakery');
      expect(isOn(tester, 'Pharmacie, proposée'), isTrue);
      expect(chip('Boulangerie, proposée'), findsNothing);
    });

    testWidgets('never replaces what the user picked', (tester) async {
      final store = await open(tester);
      await typePayee(tester, 'Un');
      await tapAndSettle(tester, chip('Courses'));
      await answer(tester, store, 'Un', 'health.pharmacy');
      expect(isOn(tester, 'Courses'), isTrue);
      expect(chip('Pharmacie, proposée'), findsNothing);
      // Nor what they took away.
      await tapAndSettle(tester, chip('Courses'));
      expect(isOn(tester, 'Courses'), isFalse);
      await save(tester);
      expect((await saved(tester, store)).source, CategorySource.none);
    });

    testWidgets('is not for the other direction', (tester) async {
      final store = await open(tester);
      final late = await found(tester, store, 'health.pharmacy');
      await typePayee(tester, 'Un');
      await tester.tap(chip('Revenu'));
      await tester.pump();
      asked['Un expense']!.complete(late);
      await tester.pump();
      await tester.pump();
      expect(chip('Pharmacie, proposée'), findsNothing);
      // It is asked again, for money that comes in.
      await tester.pump(const Duration(milliseconds: 300));
      expect(asked.keys, ['Un expense', 'Un income']);
    });

    testWidgets('is not asked for a refund of what was picked', (tester) async {
      await open(tester);
      await typePayee(tester, 'Un');
      await tapAndSettle(tester, chip('Courses'));
      await tapAndSettle(tester, chip('Revenu'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(asked.keys, ['Un expense']);
      expect(isOn(tester, 'Courses'), isTrue);
    });

    testWidgets('finds the screen closed, and says nothing', (tester) async {
      final store = await open(tester);
      final late = await found(tester, store, 'health.pharmacy');
      await typePayee(tester, 'Un');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(chip('Revenu'), findsNothing);
      asked['Un expense']!.complete(late);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    /// Saves, and gives the answer only then.
    Future<Split> saveBefore(
      WidgetTester tester,
      Store store,
      String category,
    ) async {
      final late = await found(tester, store, category);
      await tester.tap(find.text('Enregistrer'));
      await tester.pump();
      expect(find.text('Enregistrer'), findsOneWidget);
      asked.values.last.complete(late);
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(find.text('Enregistrer'), findsNothing);
      return await saved(tester, store);
    }

    testWidgets('that Save waited for was not seen: it waits', (tester) async {
      final store = await open(tester);
      await typePayee(tester, 'Un');
      final part = await saveBefore(tester, store, 'health.pharmacy');
      expect(asked.keys, ['Un expense']);
      expect(part.source, CategorySource.starter);
      expect(part.isConfirmed, isFalse);
      // Opened again, it says so. Another name is no reason to lose it, and
      // the user who saves it has seen it.
      await tapAndSettle(tester, find.text('Opérations'));
      await tapAndSettle(tester, find.text('Un'));
      expect(isOn(tester, 'Pharmacie, proposée'), isTrue);
      await typePayee(tester, 'Deux');
      asked['Deux expense']!.complete(
        const Categorised(source: CategorySource.none, rules: RuleOutcome()),
      );
      await tester.pumpAndSettle();
      expect(isOn(tester, 'Pharmacie, proposée'), isTrue);
      await save(tester);
      expect((await saved(tester, store)).isConfirmed, isTrue);
    });

    testWidgets('is asked for by Save when the typing had not stopped', (
      tester,
    ) async {
      final store = await open(tester);
      await tester.enterText(find.byType(TextField), 'Un');
      await tester.pump();
      expect(asked, isEmpty);
      final part = await saveBefore(tester, store, 'health.pharmacy');
      expect(asked.keys, ['Un expense']);
      expect(part.source, CategorySource.starter);
      expect(part.isConfirmed, isFalse);
    });

    testWidgets('and says what was there was seen', (tester) async {
      final store = await open(tester);
      await typePayee(tester, 'Un');
      await answer(tester, store, 'Un', 'health.pharmacy');
      await tester.enterText(find.byType(TextField), 'Un d');
      await tester.pump();
      final part = await saveBefore(tester, store, 'health.pharmacy');
      expect(part.isConfirmed, isTrue);
    });

    testWidgets('and says something else was not', (tester) async {
      final store = await open(tester);
      await typePayee(tester, 'Un');
      await answer(tester, store, 'Un', 'health.pharmacy');
      await tester.enterText(find.byType(TextField), 'Un d');
      await tester.pump();
      final part = await saveBefore(tester, store, 'food.bakery');
      final all = await readLedger(tester, store.categories.watch().first);
      expect(
        all.firstWhere((one) => one.id == part.categoryId).nameKey,
        'food.bakery',
      );
      expect(part.isConfirmed, isFalse);
    });

    testWidgets('is not looked for when the user picked', (tester) async {
      final store = await open(tester);
      await tester.enterText(find.byType(TextField), 'Un');
      await tester.pump();
      await tapAndSettle(tester, chip('Courses'));
      await save(tester);
      expect(asked, isEmpty);
      expect((await saved(tester, store)).source, CategorySource.user);
    });

    testWidgets('holds the form as it is until it is saved', (tester) async {
      final store = await open(tester);
      await typePayee(tester, 'Un');
      await tester.tap(find.text('Enregistrer'));
      await tester.pump();
      await tester.tap(chip('Courses'), warnIfMissed: false);
      await tester.pump();
      // It would not be saved: it does not look as if it were.
      expect(isOn(tester, 'Courses'), isFalse);
      expect(tester.testTextInput.hasAnyClients, isFalse);
      await answer(tester, store, 'Un', 'health.pharmacy');
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect((await saved(tester, store)).source, CategorySource.starter);
    });

    testWidgets('and is an error does not stop Save', (tester) async {
      final store = await open(tester);
      await typePayee(tester, 'Un');
      await tester.tap(find.text('Enregistrer'));
      await tester.pump();
      asked['Un expense']!.completeError(const StoreFailure(5));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect((await saved(tester, store)).source, CategorySource.none);
    });

    testWidgets('that is an error is as good as none', (tester) async {
      await open(tester);
      await typePayee(tester, 'Un');
      asked['Un expense']!.completeError(const StoreFailure(5));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Enregistrer'), findsOneWidget);
    });

    testWidgets('is asked for once the typing stops', (tester) async {
      await open(tester);
      for (final name in ['U', 'Un', 'Un d']) {
        await tester.enterText(find.byType(TextField), name);
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(asked, isEmpty);
      await typePayee(tester, 'Un d');
      expect(asked.keys, ['Un d expense']);
    });
  });
}
