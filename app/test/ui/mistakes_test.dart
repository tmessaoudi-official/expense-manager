import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations_fr.dart';
import 'package:expense_manager/ledger/entry_memory.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// What happens to someone in a hurry, on a slow phone, or who changes their
/// mind. Nothing they typed is lost or altered without a word.
void main() {
  Future<void> openEntryOf(WidgetTester tester, String payee) async {
    await tapAndSettle(tester, find.text('Opérations'));
    await tapAndSettle(tester, find.text(payee));
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  Future<void> openCategory(WidgetTester tester, String name) async {
    await tapAndSettle(tester, find.byTooltip('Réglages'));
    await tapAndSettle(tester, find.text('Catégories'));
    await tapAndSettle(tester, find.text('Alimentation'));
    if (name == 'Alimentation') {
      await tapAndSettle(tester, find.byTooltip('Modifier la catégorie'));
    } else {
      await tapAndSettle(tester, find.text(name));
    }
  }

  group('a tap too many', () {
    testWidgets('on the kind that is on changes nothing', (tester) async {
      final store = await showApp(tester, ledger: fillLedger);
      await openEntryOf(tester, 'Le Marché du coin');
      await tapAndSettle(tester, chip('Dépense'));
      await tapAndSettle(tester, chip('Revenu'));
      await tapAndSettle(tester, chip('Dépense'));
      await save(tester);
      final saved = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((e) => e.amount.minor == -8640);
      expect(saved.splits.map((part) => part.amount.minor), [-6240, -2400]);
      expect(saved.splits.every((part) => part.categoryId != null), isTrue);
    });

    testWidgets('on the category that is suggested accepts it', (tester) async {
      final store = await showApp(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await type(tester, '9');
      await tester.enterText(find.byType(TextField), 'Dar El Marsa');
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Restaurants, proposée'));
      await save(tester);
      final saved = (await entries(tester, store)).first as Payment;
      expect(saved.splits.single.source, CategorySource.user);
    });

    testWidgets('on Save saves once', (tester) async {
      final store = await showApp(tester, ledger: fillLedger);
      final before = (await entries(tester, store)).length;
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await type(tester, '9');
      await tester.tap(find.text('Enregistrer'));
      await tester.tap(find.text('Enregistrer'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(await entries(tester, store), hasLength(before + 1));
    });

    testWidgets('on back while it saves never empties the app', (tester) async {
      await showApp(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await type(tester, '9');
      await tester.tap(find.text('Enregistrer'));
      await tester.pump();
      await back(tester);
      expect(find.byType(EntryScreen), findsNothing);
      expect(find.text('Opérations'), findsOneWidget);
    });
  });

  group('the amount', () {
    testWidgets('on the screen is the one that is saved after a change of '
        'account', (tester) async {
      final store = await showApp(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await tapAndSettle(tester, chip('Compte courant'));
      await tapAndSettle(tester, find.text('Compte à Tunis'));
      await type(tester, '14,569');
      await tapAndSettle(tester, chip('Compte à Tunis'));
      await tapAndSettle(tester, find.text('Compte courant'));
      expect(amount('14,56 €'), findsOneWidget);
      await save(tester);
      expect(
        ((await entries(tester, store)).first as Payment).amount.minor,
        -1456,
      );
    });

    testWidgets('can be typed after the name of the shop', (tester) async {
      await showApp(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await tester.showKeyboard(find.byType(TextField));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(find.byType(Keypad), findsNothing);
      // The back key of Android hides its keyboard and nothing else.
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(find.byType(Keypad), findsOneWidget);
    });

    testWidgets('that is less than its parts says by how much', (tester) async {
      await showApp(tester, ledger: fillLedger);
      await openEntryOf(tester, 'Le Marché du coin');
      await tester.longPress(find.byIcon(Icons.backspace_outlined));
      await tester.pump();
      await type(tester, '80');
      expect(find.textContaining('de trop'), findsOneWidget);
    });
  });

  group('the account that was archived', () {
    Future<void> archiveTunis(Store store) async {
      final all = await store.accounts.watchBalances(Day(2026, 12, 22)).first;
      await store.accounts.archive(
        all.firstWhere((a) => a.account.name == 'Compte à Tunis').account.id!,
        testChange(),
      );
    }

    testWidgets('is never replaced without a word in a copy', (tester) async {
      await showApp(
        tester,
        ledger: (store) async {
          await fillLedger(store);
          await archiveTunis(store);
        },
      );
      await openEntryOf(tester, 'Dar El Marsa');
      await tapAndSettle(tester, find.byTooltip('Dupliquer'));
      expect(amount('38,750 TND'), findsOneWidget);
      expect(find.text('Choisissez un compte'), findsWidgets);
      await tapAndSettle(tester, find.byType(ActionChip).first);
      await tapAndSettle(tester, find.text('Compte courant'));
      expect(amount('38,75 €'), findsOneWidget);
    });

    testWidgets('nor in what was being typed', (tester) async {
      final store = await showApp(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await tapAndSettle(tester, chip('Compte courant'));
      await tapAndSettle(tester, find.text('Compte à Tunis'));
      await type(tester, '14,569');
      await tapAndSettle(tester, find.byType(CloseButton));
      await tester.runAsync(() => archiveTunis(store));
      await letLedgerWork(tester);
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      expect(amount('14,569 TND'), findsOneWidget);
      expect(find.text('Choisissez un compte'), findsWidgets);
    });
  });

  group('what was being typed', () {
    testWidgets('survives the copy of another entry', (tester) async {
      await showApp(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await type(tester, '12,34');
      await tapAndSettle(tester, find.byType(CloseButton));
      await openEntryOf(tester, 'Épicerie Barbès');
      await tapAndSettle(tester, find.byTooltip('Dupliquer'));
      await type(tester, '1');
      await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
      await save(tester);
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      expect(amount('12,34 €'), findsOneWidget);
    });

    testWidgets('is saved after its category was merged', (tester) async {
      final store = await showApp(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await type(tester, '4,2');
      await tapAndSettle(tester, chip('Café'));
      await tapAndSettle(tester, find.byType(CloseButton));
      await tester.runAsync(() async {
        final all = await store.categories.watch().first;
        String of(String key) =>
            all.firstWhere((category) => category.nameKey == key).id!;
        await store.categories.merge(
          from: of('food.coffee'),
          into: of('food.bakery'),
          change: testChange(),
        );
      });
      await letLedgerWork(tester);
      final before = (await entries(tester, store)).length;
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await save(tester);
      expect(await entries(tester, store), hasLength(before + 1));
    });

    testWidgets('keeps its parts when the app is killed', (tester) async {
      final store = await showApp(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await type(tester, '10');
      await tapAndSettle(tester, find.text('Plus'));
      await tapAndSettle(tester, find.text('Répartir'));
      await tapAndSettle(tester, find.text('Ajouter une part'));
      await tapAndSettle(tester, find.text('Parts égales'));
      await tester.pumpWidget(const SizedBox.shrink());
      await showApp(tester, store: store);
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      expect(find.text('3 catégories'), findsOneWidget);
    });

    testWidgets('in a form is not dropped by the back key', (tester) async {
      await showApp(tester);
      await tapAndSettle(tester, find.text('Ajouter un compte'));
      await tester.enterText(find.byType(TextField).first, 'Banque');
      await tester.pump();
      await back(tester);
      expect(find.textContaining('Quitter sans enregistrer'), findsOneWidget);
      await tapAndSettle(tester, find.text('Annuler'));
      expect(find.text('Banque'), findsOneWidget);
      await back(tester);
      await tapAndSettle(tester, find.text('Quitter'));
      expect(find.text('Banque'), findsNothing);
    });

    testWidgets('nor by the cross of an entry that was changed', (
      tester,
    ) async {
      await showApp(tester, ledger: fillLedger);
      await openEntryOf(tester, 'Épicerie Barbès');
      await tapAndSettle(tester, find.byType(CloseButton));
      expect(find.byType(EntryScreen), findsNothing);
      await tapAndSettle(tester, find.text('Épicerie Barbès'));
      await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
      await tapAndSettle(tester, find.byType(CloseButton));
      expect(find.textContaining('Quitter sans enregistrer'), findsOneWidget);
    });
  });

  group('when the ledger refuses', () {
    testWidgets('to be read, the add screen says so and closes', (
      tester,
    ) async {
      await showApp(
        tester,
        overrides: [
          accountsProvider.overrideWithValue(
            AsyncError<List<AccountBalance>>(
              StateError('gone'),
              StackTrace.empty,
            ),
          ),
        ],
      );
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      expect(find.text(AppLocalizationsFr().notRead), findsWidgets);
      await tapAndSettle(tester, find.byType(CloseButton));
      expect(find.byType(EntryScreen), findsNothing);
    });

    testWidgets('is saved and its draft forgotten in one write', (
      tester,
    ) async {
      // The memory reads the clock for each thing it writes. Drift marks the
      // zone of a transaction with this.
      final isInOne = <bool>[];
      final store = await showApp(
        tester,
        ledger: fillLedger,
        overrides: [
          entryMemoryProvider.overrideWith(
            (ref) => EntryMemory(ref.watch(storeProvider).settings, () {
              isInOne.add(Zone.current[#DatabaseConnectionUser] != null);
              return testNow;
            }),
          ),
        ],
      );
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await type(tester, '9');
      await letLedgerWork(tester);
      Future<String?> draft() =>
          readLedger(tester, store.settings.read(SettingKey.draft));
      expect(await draft(), isNotEmpty);
      expect(isInOne, isNot(contains(true)));
      await save(tester);
      expect(isInOne, contains(true));
      expect(await draft(), isEmpty);
    });

    testWidgets('is not kept as a draft by a key pressed too late', (
      tester,
    ) async {
      final store = await showApp(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await type(tester, '9');
      await letLedgerWork(tester);
      // Another write is under way, and the entry waits behind it.
      final other = Completer<void>();
      unawaited(
        store.together(() async {
          await store.settings.write(SettingKey.lastCurrency, '', now: testNow);
          await other.future;
        }),
      );
      await letLedgerWork(tester);
      await tester.tap(find.text('Enregistrer'));
      await tester.pump();
      await type(tester, '5');
      other.complete();
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(
        await readLedger(tester, store.settings.read(SettingKey.draft)),
        '',
      );
      expect(
        (await newest<Payment>(tester, store)).amount,
        Money(-900, Currency.of('EUR')),
      );
    });

    testWidgets('leaves no draft when it is saved with two taps', (
      tester,
    ) async {
      final store = await showApp(tester, ledger: fillLedger);
      final before = (await entries(tester, store)).length;
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await type(tester, '9');
      await letLedgerWork(tester);
      // Before a frame turned the button off.
      await tester.tap(find.text('Enregistrer'));
      await tester.tap(find.text('Enregistrer'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(
        await readLedger(tester, store.settings.read(SettingKey.draft)),
        '',
      );
      expect(await entries(tester, store), hasLength(before + 1));
    });

    testWidgets('keeps what was typed when it failed to be saved', (
      tester,
    ) async {
      final store = await showApp(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await type(tester, '9');
      await tapAndSettle(tester, find.text('Café').last);
      await letLedgerWork(tester);
      // Its category goes while it waits, so it is refused.
      final other = Completer<void>();
      unawaited(
        store.together(() async {
          await store.settings.write(SettingKey.lastCurrency, '', now: testNow);
          await other.future;
          final categories = await store.categories.watch().first;
          String of(String key) =>
              categories.singleWhere((one) => one.nameKey == key).id!;
          await store.categories.merge(
            from: of('food.coffee'),
            into: of('food.restaurants'),
            change: testChange(),
          );
        }),
      );
      await letLedgerWork(tester);
      await tester.tap(find.text('Enregistrer'));
      await tester.pump();
      // The form is held while it is being saved: this is not taken.
      await tester.tap(
        find.descendant(of: find.byType(Keypad), matching: find.text('7')),
        warnIfMissed: false,
      );
      await tester.pump();
      other.complete();
      await letLedgerWork(tester);
      await tester.pump(const Duration(seconds: 1));
      await letLedgerWork(tester);
      expect(find.text('Enregistrer'), findsOneWidget);
      // It is given back with what it had, and takes more.
      await type(tester, '5');
      await letLedgerWork(tester);
      expect(
        await readLedger(tester, store.settings.read(SettingKey.draft)),
        contains('"95"'),
      );
    });

    testWidgets('to forget the draft, the entry is saved all the same', (
      tester,
    ) async {
      final gone = memoryStore();
      await tester.runAsync(gone.close);
      final store = await showApp(
        tester,
        ledger: fillLedger,
        overrides: [
          entryMemoryProvider.overrideWithValue(
            EntryMemory(gone.settings, () => testNow),
          ),
        ],
      );
      final before = (await entries(tester, store)).length;
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await type(tester, '9');
      await save(tester);
      expect(find.text('Enregistré'), findsOneWidget);
      expect(await entries(tester, store), hasLength(before + 1));
    });

    testWidgets('to save, the message leaves the button free', (tester) async {
      final store = await showApp(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await type(tester, '9');
      await tester.runAsync(store.close);
      await tester.tap(find.text('Enregistrer'));
      await letLedgerWork(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Enregistrer').hitTestable(), findsOneWidget);
    });
  });

  group('an account', () {
    testWidgets('that is a loan is owed, even when its balance comes later', (
      tester,
    ) async {
      final store = await showApp(tester);
      await tapAndSettle(tester, find.text('Ajouter un compte'));
      await tester.enterText(find.byType(TextField).first, 'Voiture');
      await tapAndSettle(tester, find.text('Prêt'));
      await save(tester);
      await tapAndSettle(tester, find.text('Voiture'));
      await tapAndSettle(tester, find.text('Renseigner le solde de départ'));
      await tapAndSettle(tester, find.textContaining('Solde de départ, le '));
      await type(tester, '20000');
      await tapAndSettle(tester, find.text('OK'));
      await save(tester);
      expect((await accounts(tester, store)).single.opening.minor, -2000000);
    });

    testWidgets('that leaves Tunisia leaves its rules there', (tester) async {
      final store = await showApp(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.text('Compte à Tunis'));
      await tapAndSettle(tester, find.byTooltip('Modifier le compte'));
      await findAndTap(tester, chip('France'));
      await save(tester);
      expect(
        (await accounts(tester, store))
            .firstWhere((account) => account.name == 'Compte à Tunis')
            .convertibility,
        Convertibility.unknown,
      );
    });

    testWidgets('asks before it is archived without what was typed', (
      tester,
    ) async {
      final store = await showApp(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.text('Livret'));
      await tapAndSettle(tester, find.byTooltip('Modifier le compte'));
      await tester.enterText(find.byType(TextField).first, '');
      await tester.pump();
      await findAndTap(tester, find.text('Archiver'));
      Future<bool> isArchived() async => (await accounts(
        tester,
        store,
      )).firstWhere((account) => account.name == 'Livret').isArchived;
      expect(await isArchived(), isFalse);
      await tapAndSettle(tester, find.text(AppLocalizationsFr().leave));
      expect(await isArchived(), isTrue);
    });

    testWidgets('keeps the name just typed when it is archived', (
      tester,
    ) async {
      final store = await showApp(tester, ledger: fillLedger);
      await tapAndSettle(tester, find.text('Livret'));
      await tapAndSettle(tester, find.byTooltip('Modifier le compte'));
      await tester.enterText(find.byType(TextField).first, 'Livret A');
      await tester.pump();
      await findAndTap(tester, find.text('Archiver'));
      final saved = (await accounts(
        tester,
        store,
      )).firstWhere((account) => account.name == 'Livret A');
      expect(saved.isArchived, isTrue);
    });
  });

  group('a category', () {
    testWidgets('that is archived can be brought back at once, and its group '
        'closes', (tester) async {
      final store = await showApp(tester, ledger: fillLedger);
      await openCategory(tester, 'Alimentation');
      await tester.enterText(find.byType(TextField), 'Manger');
      await tester.pump();
      await findAndTap(tester, find.text('Archiver'));
      // Back on the list of groups.
      expect(find.text('Transports'), findsOneWidget);
      expect(find.text('Catégorie archivée'), findsOneWidget);
      await tapAndSettle(tester, find.text('Annuler'));
      final all = await readLedger(tester, store.categories.watch().first);
      expect(
        all.firstWhere((category) => category.name == 'Manger').isArchived,
        isFalse,
      );
    });

    testWidgets('of an archived group is not offered', (tester) async {
      await showApp(
        tester,
        ledger: (store) async {
          await fillLedger(store);
          final all = await store.categories.watch().first;
          await store.categories.archive(
            all.firstWhere((category) => category.nameKey == 'food').id!,
            testChange(),
          );
        },
      );
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      expect(find.text('Café'), findsNothing);
      await tester.enterText(find.byType(TextField), 'Dar El Marsa');
      await tester.pumpAndSettle();
      expect(find.textContaining('proposée'), findsNothing);
    });

    testWidgets('keeps following the language of the phone', (tester) async {
      final store = await showApp(tester, ledger: fillLedger);
      await openCategory(tester, 'Café');
      tester.platformDispatcher.localesTestValue = [const Locale('en')];
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Save'));
      final all = await readLedger(tester, store.categories.watch().first);
      expect(all.any((one) => one.nameKey == 'food.coffee'), isTrue);
    });

    testWidgets('says what its pictures and colours are', (tester) async {
      final handle = tester.ensureSemantics();
      await showApp(tester, ledger: fillLedger);
      await openCategory(tester, 'Café');
      expect(find.bySemanticsLabel('Restaurant, 7 sur 41'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Bleu, 1 sur 10'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('is missing in a new group, which says what to do', (
      tester,
    ) async {
      await showApp(
        tester,
        ledger: (store) async {
          await fillLedger(store);
          await store.categories.save(
            const Category(
              name: 'Projets',
              kind: CategoryKind.expense,
              nature: CategoryNature.discretionary,
              icon: 'other',
              colour: 'grey',
            ),
            testChange(),
            language: 'fr',
          );
        },
      );
      await tapAndSettle(tester, find.byTooltip('Réglages'));
      await tapAndSettle(tester, find.text('Catégories'));
      await findAndTap(tester, find.text('Projets'));
      expect(find.text('Aucune catégorie dans ce groupe.'), findsOneWidget);
    });
  });

  testWidgets('a payee merged by its name takes the category just chosen', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.byTooltip('Réglages'));
    await tapAndSettle(tester, find.text('Commerces et personnes'));
    await tapAndSettle(tester, find.text('Épicerie Barbès'));
    await tapAndSettle(tester, find.text('Catégorie habituelle'));
    await tester.enterText(find.byType(TextField).last, 'boul');
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Boulangerie').last);
    await tester.enterText(find.byType(TextField), 'le marche du coin');
    await tester.pump();
    await save(tester);
    await tapAndSettle(tester, find.text('Fusionner'));
    final kept = (await readLedger(
      tester,
      store.payees.watch().first,
    )).firstWhere((payee) => payee.name == 'Le Marché du coin');
    final all = await readLedger(tester, store.categories.watch().first);
    expect(
      all.firstWhere((one) => one.id == kept.usualCategoryId).nameKey,
      'food.bakery',
    );
  });

  testWidgets('someone who pays often fills the category of an income', (
    tester,
  ) async {
    final store = await showApp(tester, ledger: fillLedger);
    for (final isFirst in [true, false]) {
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      await tapAndSettle(tester, chip('Revenu'));
      await type(tester, '9');
      if (isFirst) await tapAndSettle(tester, chip('Salaire'));
      await tester.enterText(find.byType(TextField), 'Employeur');
      await tester.pumpAndSettle();
      await save(tester);
    }
    final saved = (await entries(tester, store)).first as Payment;
    expect(saved.splits.single.source, CategorySource.payeeDefault);
  });

  testWidgets('the figure of a pocket is read apart from its account', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await showApp(tester, ledger: fillLedger);
    expect(
      find.bySemanticsLabel(
        RegExp(r'^Dinar tunisien.: à dépenser(?![\s\S]*Compte à Tunis)'),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('what was changed is not lost to a copy', (tester) async {
    await showApp(tester, ledger: fillTravels);
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await tapAndSettle(tester, find.text('Épicerie Barbès'));
    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pump();
    await tapAndSettle(tester, find.byTooltip('Dupliquer'));
    expect(find.byType(AlertDialog), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    expect(find.text('Opération'), findsOneWidget);
    await tapAndSettle(tester, find.byTooltip('Dupliquer'));
    await tapAndSettle(tester, find.text('Quitter'));
    expect(find.byTooltip('Dupliquer'), findsNothing);
  });

  testWidgets('a note and how it was converted are two fields', (tester) async {
    await showApp(tester, ledger: fillTravels);
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    await type(tester, '100');
    await tapAndSettle(tester, find.text('Virement'));
    await tapAndSettle(tester, find.textContaining('Vers quel compte'));
    await tapAndSettle(tester, find.text('Compte à Tunis').last);
    await findAndTap(tester, find.text('Plus'));
    final fields = find.byType(EditableText);
    for (final index in [0, 1]) {
      await findAndTap(tester, fields.at(index));
      expect(
        [
          for (final field in tester.widgetList<EditableText>(fields))
            field.focusNode.hasFocus,
        ],
        [index == 0, index == 1],
      );
    }
  });
}
