import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:engines/engines.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:expense_manager/ui/entry/period_chips.dart';
import 'package:expense_manager/ui/lock/pin_pad.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../backup/fake_files.dart';
import '../ledger_fixture.dart';
import '../lock/fake_lock.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// The export as the user meets it (`SCR-023`, `TRU-003`).
void main() {
  late FakeFiles files;
  late TestLock lock;
  setUp(() {
    files = FakeFiles();
    lock = TestLock();
  });
  final save = find.widgetWithText(FilledButton, 'Choisir où l’enregistrer');

  Future<void> open(
    WidgetTester tester, {
    Future<void> Function(Store) ledger = fillLedger,
    Size phone = const Size(412, 1400),
    double textScale = 1,
  }) async {
    await showApp(
      tester,
      ledger: ledger,
      phone: phone,
      textScale: textScale,
      overrides: [...lock.overrides, ...withFiles(files)],
    );
    if (find.byType(PinPad).evaluate().isNotEmpty) {
      await tapPin(tester, 'Ouvrir');
      await waitFor(tester, find.byIcon(Icons.account_circle_outlined));
      await tester.pumpAndSettle();
    }
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await findAndTap(tester, find.byIcon(Icons.save_outlined));
    await findAndTap(tester, find.text('Exporter'));
  }

  /// Another isolate writes the file: that takes real time.
  Future<void> export(WidgetTester tester, Finder then) async {
    await tester.tap(save);
    await tester.pump();
    // Both pages show it while one goes.
    await waitFor(tester, then, isOnce: false);
    await tester.pumpAndSettle();
  }

  final done = find.text('Fichier enregistré');

  // The mark by which Excel knows the letters goes when they are read.
  List<String> csv(Uint8List bytes) {
    expect(bytes.take(3), [0xef, 0xbb, 0xbf]);
    return const LineSplitter().convert(utf8.decode(bytes));
  }

  testWidgets('an Excel file of everything, and says it is not protected', (
    tester,
  ) async {
    await open(tester);
    expect(says('Le fichier n’est pas protégé'), findsOneWidget);
    await export(tester, done);
    expect(files.saved.keys, ['expense-manager-2026-12-22-0930.xlsx']);
    // A zip, as each file of Excel.
    expect(files.saved.values.single.take(2), utf8.encode('PK'));
    // Back where it was opened.
    expect(save, findsNothing);
    expect(find.text('Exporter'), findsOneWidget);
  });

  testWidgets('a CSV file of a month and an account', (tester) async {
    await open(tester);
    await tapAndSettle(tester, find.text('CSV'));
    await tapAndSettle(tester, find.text('Ce mois-ci'));
    await tapAndSettle(tester, chip('Compte courant'));
    await export(tester, done);
    final [head, ...lines] = csv(files.saved.values.single);
    expect(head, startsWith('date,account,account_currency,type,amount'));
    expect(lines, isNotEmpty);
    for (final line in lines) {
      expect(line, startsWith('2026-12-'));
      expect(line, contains('Compte courant'));
      expect(line, isNot(contains(',opening,')));
    }
  });

  testWidgets('a category takes what is under it, and no transfer', (
    tester,
  ) async {
    await open(tester);
    await tapAndSettle(tester, find.text('CSV'));
    expect(says('Les virements n’ont pas de catégorie'), findsNothing);
    await tapAndSettle(tester, find.text('Choisir une catégorie'));
    await tapAndSettle(tester, find.text('Alimentation').first);
    expect(says('Les virements n’ont pas de catégorie'), findsOneWidget);
    await export(tester, done);
    final [_, ...lines] = csv(files.saved.values.single);
    expect(lines, isNotEmpty);
    for (final line in lines) {
      expect(line, contains(',Alimentation,'));
    }
  });

  testWidgets('what has no category is there when that is chosen', (
    tester,
  ) async {
    await open(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        final account = (await store.accounts.watch().first).first;
        await store.entries.save([
          Payment(
            accountId: account.id!,
            day: Day(2026, 12, 20),
            amount: Money(-777, account.currency),
            splits: [Split(amount: Money(-777, account.currency))],
          ),
        ], testChange());
      },
    );
    await tapAndSettle(tester, find.text('CSV'));
    await tapAndSettle(tester, find.text('Choisir une catégorie'));
    await tester.enterText(find.byType(TextField), 'sans');
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Sans catégorie'));
    await export(tester, done);
    final [_, ...lines] = csv(files.saved.values.single);
    expect(lines, isNotEmpty);
    expect(lines.where((line) => line.contains(',7.77,')), hasLength(1));
  });

  testWidgets('nothing can be changed while the file is made', (tester) async {
    final dialog = Completer<void>();
    files.meanwhile = () => dialog.future;
    await open(tester);
    await tester.tap(save);
    await tester.pump();
    expect(find.byType(WorkProgress), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    for (final one in ['CSV', 'Ce mois-ci', 'Choisir une catégorie']) {
      expect(find.text(one), findsOneWidget);
      expect(find.text(one).hitTestable(), findsNothing);
    }
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(WorkProgress), findsOneWidget);
    dialog.complete();
    await waitFor(tester, done, isOnce: false);
    await tester.pumpAndSettle();
    expect(find.byType(WorkProgress), findsNothing);
    expect(files.saved.keys.single, endsWith('.xlsx'));
  });

  testWidgets('the first and the last day in either order', (tester) async {
    await open(tester);
    await tapAndSettle(tester, find.text('CSV'));
    expect(says('Les soldes de départ ne seront pas'), findsNothing);
    tester
        .widget<PeriodChips>(find.byType(PeriodChips))
        .onChanged(Day(2026, 12, 31), Day(2026, 12, 1));
    await tester.pumpAndSettle();
    expect(says('Les soldes de départ ne seront pas'), findsOneWidget);
    await export(tester, done);
    final [_, ...lines] = csv(files.saved.values.single);
    expect(lines, isNotEmpty);
    expect(lines, everyElement(startsWith('2026-12-')));
  });

  testWidgets('an archived account is there, and no opening nobody gave', (
    tester,
  ) async {
    await open(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        final ids = [
          for (final (name, opening) in [('Ancien', 100), ('Inconnu', null)])
            await store.accounts.save(
              Account(
                name: name,
                type: .current,
                country: 'FR',
                opening: Money(opening ?? 0, Currency.of('EUR')),
                openingDay: Day(2026, 1, 1),
                isOpeningKnown: opening != null,
              ),
              testChange(),
            ),
        ];
        await store.accounts.archive(ids.first, testChange());
      },
    );
    await tapAndSettle(tester, find.text('CSV'));
    await export(tester, done);
    final [_, ...lines] = csv(files.saved.values.single);
    expect(
      lines.where((line) => line.contains('Ancien,EUR,opening,1.00')),
      hasLength(1),
    );
    expect(lines.where((line) => line.contains('Inconnu')), isEmpty);
  });

  testWidgets('what went wrong is in sight on a small phone', (tester) async {
    files.refuses = const FormatException('no room');
    await open(tester, phone: smallPhone, textScale: 2);
    await export(tester, find.byType(Trouble));
    expect(find.byType(Trouble).hitTestable(), findsOneWidget);
  });

  testWidgets('all the data as JSON, whatever was chosen before', (
    tester,
  ) async {
    await open(tester);
    await tapAndSettle(tester, find.text('Ce mois-ci'));
    await tapAndSettle(tester, find.text('JSON'));
    expect(find.text('Ce mois-ci'), findsNothing);
    await export(tester, done);
    expect(files.saved.keys.single, endsWith('.json'));
    final json = jsonDecode(
      utf8.decode(files.saved.values.single),
    ) as Map<String, Object?>;
    final tables = json['tables']! as Map<String, Object?>;
    expect(tables['transaction']! as List, isNotEmpty);
  });

  testWidgets('says so when nothing matches', (tester) async {
    await open(tester, ledger: (_) async {});
    await export(tester, find.byType(Trouble));
    expect(says('Aucune opération ne correspond'), findsOneWidget);
    expect(files.saved, isEmpty);
    // It goes once something else is chosen.
    await tapAndSettle(tester, find.text('CSV'));
    expect(find.byType(Trouble), findsNothing);
  });

  testWidgets('stays there when the user closed the dialog', (tester) async {
    files.isClosed = true;
    await open(tester);
    await tester.tap(save);
    await tester.pump();
    expect(find.text('Préparation du fichier…'), findsOneWidget);
    await waitFor(tester, save);
    await tester.pumpAndSettle();
    expect(find.byType(Trouble), findsNothing);
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
  });

  testWidgets('says that it could not be saved', (tester) async {
    files.refuses = const FormatException('no room');
    await open(tester);
    await export(tester, find.byType(Trouble));
    expect(says('Le fichier n’a pas pu être enregistré'), findsOneWidget);
    expect(find.byType(Trouble).hitTestable(), findsOneWidget);
  });

  testWidgets('no dialog once the app was left', (tester) async {
    await open(tester);
    await tester.tap(save);
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    // The file is made meanwhile.
    for (var i = 0; i < 100; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(files.saved, isEmpty);
    [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await waitFor(tester, save);
    expect(files.saved, isEmpty);
    expect(says('L’application a été quittée'), findsOneWidget);
    // Asked again, it is there.
    await export(tester, done);
    expect(files.saved, hasLength(1));
  });

  testWidgets('nor for whoever is back before the file is ready', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(save);
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await waitFor(tester, find.byType(Trouble));
    expect(says('L’application a été quittée'), findsOneWidget);
    expect(files.saved, isEmpty);
  });

  testWidgets('closes from under another page', (tester) async {
    await open(tester);
    final navigator = Navigator.of(tester.element(save));
    await tester.tap(save);
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => const Text('Autre page')),
    );
    await waitFor(tester, done);
    await tester.pumpAndSettle();
    expect(find.text('Autre page'), findsOneWidget);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(save, findsNothing);
  });

  testWidgets('asks who is there first', (tester) async {
    await open(tester, ledger: lock.on(ledger: fillLedger));
    await tapAndSettle(tester, save);
    expect(find.byType(PinPad), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(files.saved, isEmpty);
    await tapAndSettle(tester, save);
    await tapPin(tester, 'Continuer');
    await waitFor(tester, done, isOnce: false);
    expect(files.saved, hasLength(1));
  });
}
