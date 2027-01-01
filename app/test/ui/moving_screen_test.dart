import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/moving/former_files.dart';
import 'package:expense_manager/moving/moving_desk.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../backup/fake_files.dart';
import '../ledger_fixture.dart';
import '../lock/fake_lock.dart';
import '../moving/former.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// Bringing in the history of another app, as the user meets it (`SCR-012`,
/// `ENG-043`).
void main() {
  late List<Override> more;
  late FakeFormerFiles files;
  late TestLock lock;
  setUp(() {
    more = const [];
    files = FakeFormerFiles();
    lock = TestLock();
  });

  Future<Store> open(
    WidgetTester tester, {
    Future<void> Function(Store)? ledger = fillLedger,
  }) async {
    final store = await showApp(
      tester,
      ledger: ledger,
      phone: const Size(412, 6000),
      overrides: [...lock.overrides, ...withFormer(files), ...more],
    );
    await openSetting(tester, Icons.move_to_inbox_outlined);
    return store;
  }

  /// What a sheet says stands over what the page says.
  Future<void> tap(WidgetTester tester, String text) =>
      tapAndSettle(tester, find.text(text).last);

  /// The page of the import, with its file read.
  Future<Store> read(WidgetTester tester) async {
    final store = await open(tester);
    await tap(tester, 'Choisir le fichier');
    return store;
  }

  Finder line(String title, String said) => find.ancestor(
    of: find.text(title),
    matching: find.ancestor(of: says(said), matching: find.byType(InkWell)),
  );

  Finder tick(String title) => find.ancestor(
    of: find.text(title),
    matching: find.byType(CheckboxListTile),
  );

  bool isOn(WidgetTester tester, Finder box) =>
      tester.widget<CheckboxListTile>(box).value!;

  Future<void> back(WidgetTester tester) =>
      tapAndSettle(tester, find.byType(BackButton));

  Future<void> keepBackup(WidgetTester tester, Store store) async {
    await tester.runAsync(
      () => store.settings.write(
        .backupAt,
        testNow.add(const Duration(minutes: 1)).toIso8601String(),
        now: testNow,
      ),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  /// The last page before it is written.
  Future<Store> check(WidgetTester tester) async {
    final store = await read(tester);
    await tap(tester, 'Vérifier');
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    return store;
  }

  Future<void> doImport(WidgetTester tester) async {
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Importer'));
    await tapAndSettle(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Importer'),
      ),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  group('the file', () {
    testWidgets('asks for an account first', (tester) async {
      await open(tester, ledger: null);
      expect(
        find.text('Ajoutez d’abord votre premier compte.'),
        findsOneWidget,
      );
      expect(find.text('Choisir le fichier'), findsNothing);
      await tap(tester, 'Nouveau compte');
      expect(find.byType(SaveBar), findsOneWidget);
    });

    testWidgets('says where to find it, and nothing when none is picked', (
      tester,
    ) async {
      files.picked = null;
      await open(tester);
      expect(says('.mmbak'), findsOneWidget);
      await tap(tester, 'Choisir le fichier');
      expect(find.text('Choisir le fichier'), findsOneWidget);
      expect(find.text('Vérifier'), findsNothing);
    });

    for (final (refuses, said) in <(Exception, String)>[
      (const MovingFileRefused(.other), 'n’est pas une sauvegarde de Money'),
      (const MovingFileRefused(.tooLarge), 'trop grand'),
      (const MovingFileRefused(.broken), 'abîmé'),
      (const MovingFileRefused(.tooSlow), 'trop de temps'),
      (const FormerTooLarge(), 'trop grand'),
      (const FormerNotRead(), 'n’a pas donné ce fichier'),
      (Exception('of the phone'), 'n’a pas donné ce fichier'),
    ]) {
      testWidgets('says why it was not read: $refuses $said', (tester) async {
        files.refuses = refuses;
        await open(tester);
        await tap(tester, 'Choisir le fichier');
        expect(says(said), findsOneWidget);
        // The next one is read all the same.
        files.refuses = null;
        await tap(tester, 'Choisir le fichier');
        expect(says(said), findsNothing);
        expect(find.text('histoire.mmbak'), findsOneWidget);
      });
    }

    testWidgets('that holds nothing cannot be brought in', (tester) async {
      files.picked = (
        name: 'vide.mmbak',
        sha256: 'e',
        ledger: const FormerLedger(accounts: [], categories: [], rows: []),
      );
      await read(tester);
      final button = find.widgetWithText(
        FilledButton,
        'Rien à importer dans ce fichier',
      );
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
    });

    testWidgets('is summed up, each part with its answer', (tester) async {
      await read(tester);
      expect(says('du 3 janv. 2023 au 22 déc.'), findsOneWidget);
      expect(line('Comptes', '4 comptes, 3 nouveaux'), findsOneWidget);
      expect(line('Catégories', 'à regarder'), findsOneWidget);
      expect(line('Personnes', '4 prêts'), findsOneWidget);
      expect(line('Événements', '1 sur 1'), findsOneWidget);
      expect(line('Ce qui revient', '1 sur 2'), findsOneWidget);
      expect(line('Ce qui reste dehors', 'Une ligne'), findsOneWidget);
    });

    testWidgets('another can take its place, and the answers stay', (
      tester,
    ) async {
      await read(tester);
      await tap(tester, 'Comptes');
      await tap(tester, 'Compte courant');
      await tap(tester, 'Nouveau compte');
      await back(tester);
      expect(says('4 comptes, 4 nouveaux'), findsOneWidget);
      files.picked = formerFile(sha256: 'newer');
      await tap(tester, 'Choisir un autre fichier');
      expect(says('4 comptes, 4 nouveaux'), findsOneWidget);
    });
  });

  group('the answers', () {
    testWidgets('an account is another one, or a new one', (tester) async {
      await read(tester);
      await tap(tester, 'Comptes');
      expect(
        line('Compte courant', 'Votre compte « Compte courant »'),
        findsOne,
      );
      await tap(tester, 'Poche');
      // That of the other currency is not proposed, nor one that is taken.
      expect(find.text('Compte à Tunis'), findsNothing);
      expect(find.text('Livret'), findsOneWidget);
      await tap(tester, 'Espèces');
      expect(line('Poche', 'Votre compte « Espèces »'), findsOneWidget);
    });

    testWidgets('a category goes where the user says', (tester) async {
      await read(tester);
      await tap(tester, 'Catégories');
      expect(find.text('À regarder d’abord'), findsOneWidget);
      await tap(tester, 'Potager');
      await tapAndSettle(tester, says('Devient : '));
      expect(says('Où va « Potager » ?'), findsOneWidget);
      await tapAndSettle(tester, says('Nouvelle catégorie : Potager').last);
      expect(says('Devient : Nouvelle catégorie : Potager'), findsOneWidget);
      // One of its texts goes elsewhere, then back.
      await tap(tester, 'graines');
      await tap(tester, 'Dépensé pour quelqu’un');
      await tester.enterText(find.byType(TextField), 'Lina');
      await tester.pumpAndSettle();
      await tapAndSettle(
        tester,
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(FilledButton),
        ),
      );
      expect(line('graines', 'Devient : Dépensé pour Lina'), findsOneWidget);
      await tap(tester, 'graines');
      await tap(tester, 'Comme toute la catégorie');
      expect(says('Lina'), findsNothing);
      await back(tester);
      expect(says('Nouvelle catégorie : Potager'), findsOneWidget);
    });

    testWidgets('a category goes to one that is here', (tester) async {
      await read(tester);
      await tap(tester, 'Catégories');
      await tap(tester, 'Salaire');
      await tapAndSettle(tester, says('Devient : '));
      // Money that came in was spent for nobody.
      expect(find.text('Dépensé pour quelqu’un'), findsNothing);
      await tap(tester, 'Une de mes catégories');
      await tapAndSettle(tester, find.text('Autres revenus'));
      expect(says('Devient : Autres revenus'), findsOneWidget);
    });

    testWidgets('all that was to be looked at is right', (tester) async {
      await read(tester);
      await tap(tester, 'Catégories');
      await tap(tester, 'Tout est juste');
      expect(find.text('À regarder d’abord'), findsNothing);
      await back(tester);
      expect(
        find.ancestor(
          of: find.text('Catégories'),
          matching: find.ancestor(
            of: says('à regarder'),
            matching: find.byType(InkWell),
          ),
        ),
        findsNothing,
      );
    });

    testWidgets('two names are one person, and a loan gets its name', (
      tester,
    ) async {
      await read(tester);
      await tap(tester, 'Personnes');
      expect(says('Mariane et Marianne'), findsOneWidget);
      await tap(tester, 'La même');
      expect(says('Mariane et Marianne'), findsNothing);
      expect(line('Mariane', 'donné 80,00 € · reçu 30,00 €'), findsOneWidget);
      expect(find.text('Marianne'), findsNothing);
      expect(says('Avec qui ?'), findsOneWidget);
      await tapAndSettle(tester, says('Avec qui ?'));
      await tapAndSettle(tester, find.text('Omar').last);
      expect(says('Avec qui ?'), findsNothing);
      expect(says('Omar · 2 juil. 2024'), findsOneWidget);
    });

    testWidgets('two names that were one are two again', (tester) async {
      await read(tester);
      await tap(tester, 'Personnes');
      await tap(tester, 'Mariane');
      expect(find.text('Ce sont plusieurs personnes'), findsNothing);
      await tap(tester, 'Réglé');
      await tap(tester, 'La même');
      expect(find.text('Marianne'), findsNothing);
      await tap(tester, 'Mariane');
      expect(says('Mariane · Marianne'), findsOneWidget);
      await tap(tester, 'Ce sont plusieurs personnes');
      expect(find.text('Marianne'), findsOneWidget);
    });

    testWidgets('two names stay two people', (tester) async {
      await read(tester);
      await tap(tester, 'Personnes');
      await tap(tester, 'Deux personnes');
      expect(says('Mariane et Marianne'), findsNothing);
      expect(find.text('Marianne'), findsOneWidget);
    });

    testWidgets('what is still owed is said, and by whom', (tester) async {
      await read(tester);
      await tap(tester, 'Personnes');
      expect(line('Mariane', 'Réglé'), findsOneWidget);
      await tap(tester, 'Mariane');
      await tap(tester, 'Encore dû');
      expect(line('Mariane', 'vous doit 80,00 €'), findsOneWidget);
      await tap(tester, 'Marianne');
      await tap(tester, 'Encore dû');
      expect(line('Marianne', 'vous devez 30,00 €'), findsOneWidget);
      await tap(tester, 'Mariane');
      await tap(tester, 'Réglé');
      expect(says('vous doit'), findsNothing);
    });

    testWidgets('a person is renamed', (tester) async {
      await read(tester);
      await tap(tester, 'Personnes');
      await tap(tester, 'Omar');
      await tap(tester, 'Changer le nom');
      await tester.enterText(find.byType(TextField), 'Omar B.');
      await tester.pumpAndSettle();
      await tapAndSettle(
        tester,
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(FilledButton),
        ),
      );
      expect(find.text('Omar B.'), findsOneWidget);
      expect(find.text('Omar'), findsNothing);
    });

    testWidgets('gifts, events, doubles and what comes again are ticked', (
      tester,
    ) async {
      await read(tester);
      await tap(tester, 'Cadeaux');
      expect(isOn(tester, tick('Omar')), isTrue);
      await tapAndSettle(tester, tick('Omar'));
      expect(isOn(tester, tick('Omar')), isFalse);
      await back(tester);

      await tap(tester, 'Événements');
      final trip = find.byType(CheckboxListTile);
      expect(isOn(tester, trip), isTrue);
      await tapAndSettle(tester, trip);
      await back(tester);
      expect(line('Événements', '0 sur 1'), findsOneWidget);

      await tap(tester, 'Doublons possibles');
      expect(find.text('Deux fois la même ligne'), findsOneWidget);
      await tap(tester, 'Tout cocher');
      expect(find.text('Tout cocher'), findsNothing);
      expect(isOn(tester, tick('graines')), isTrue);
      await tap(tester, 'Tout décocher');
      expect(isOn(tester, tick('graines')), isFalse);
      await back(tester);

      await tap(tester, 'Ce qui revient');
      expect(isOn(tester, tick('Loyer du garage')), isTrue);
      expect(says('Chaque mois, le 2'), findsOneWidget);
      // Its rhythm is not known.
      expect(
        tester.widget<CheckboxListTile>(tick('Musique')).onChanged,
        isNull,
      );
      await tapAndSettle(tester, tick('Loyer du garage'));
      await back(tester);
      expect(line('Ce qui revient', '0 sur 2'), findsOneWidget);
    });

    testWidgets('habits are learned from a day on, or from everything', (
      tester,
    ) async {
      await read(tester);
      await tap(tester, 'Vos habitudes');
      await tap(tester, 'Apprises de tout l’historique');
      await back(tester);
      expect(
        line('Vos habitudes', 'Apprises de tout l’historique'),
        findsOneWidget,
      );
      await tap(tester, 'Vos habitudes');
      await tap(tester, 'À partir d’un jour');
      await tap(tester, '20');
      await tap(tester, 'OK');
      expect(says('Apprises depuis le 20'), findsOneWidget);
    });

    testWidgets('what stays out is listed with its reason', (tester) async {
      await read(tester);
      await tap(tester, 'Ce qui reste dehors');
      expect(find.text('Montant de zéro'), findsOneWidget);
      expect(says('3 juil. 2024 · Compte courant'), findsOneWidget);
    });
  });

  group('the last look', () {
    testWidgets('says what each account will hold, and what goes', (
      tester,
    ) async {
      await check(tester);
      expect(find.text('Le solde de chaque compte'), findsOneWidget);
      expect(find.text('Caisse de Tunis'), findsOneWidget);
      // One of this app that the file does not know.
      expect(says('revient à son solde de départ'), findsWidgets);
      expect(says('opérations d’ici seront enlevées'), findsOneWidget);
      expect(says('Pas dans le fichier : ajoutez-les là-bas'), findsOneWidget);
      expect(find.byType(EntryTile), findsNWidgets(6));
    });

    testWidgets('waits for a backup of what goes', (tester) async {
      final store = await check(tester);
      final button = find.widgetWithText(
        FilledButton,
        'Faites d’abord une sauvegarde',
      );
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      await keepBackup(tester, store);
      expect(button, findsNothing);
      await doImport(tester);
      expect(says('opérations importées'), findsOneWidget);
    });

    testWidgets('needs none when nothing goes', (tester) async {
      await open(tester, ledger: fillOneAccount);
      await tap(tester, 'Choisir le fichier');
      await tap(tester, 'Vérifier');
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(says('rien ne sera enlevé'), findsOneWidget);
      await doImport(tester);
      expect(says('opérations importées'), findsOneWidget);
    });

    testWidgets('corrects what an account really holds, below zero too', (
      tester,
    ) async {
      await check(tester);
      await tap(tester, 'Poche');
      await tap(tester, 'Le vrai solde de ce compte');
      await answer(tester, '40');
      await tap(tester, 'Ce solde est négatif');
      await save(tester);
      expect(says('Corrigé de -240,00 €'), findsOneWidget);
      expect(says('-40,00 €'), findsOneWidget);
      await tap(tester, 'Poche');
      await tap(tester, 'Comme dans le fichier');
      expect(says('Corrigé de'), findsNothing);
    });

    testWidgets('looks again when the ledger changed meanwhile', (
      tester,
    ) async {
      final store = await check(tester);
      await keepBackup(tester, store);
      // Nothing on the page shows a category.
      await tester.runAsync(() async {
        final one = (await store.categories.all()).firstWhere(
          (one) => one.nameIn('fr') == 'Courses',
        );
        await store.categories.archive(
          one.id!,
          testChange(later: const Duration(hours: 1)),
        );
      });
      await doImport(tester);
      expect(says('Vos données ont changé entre-temps'), findsOneWidget);
      expect(await readLedger(tester, store.moving.watch().first), isNull);
      await keepBackup(tester, store);
      await doImport(tester);
      expect(says('opérations importées'), findsOneWidget);
    });

    testWidgets('can be left when it cannot look again', (tester) async {
      more = [movingDeskProvider.overrideWith(_Stuck.new)];
      final store = await check(tester);
      await keepBackup(tester, store);
      await tester.runAsync(
        () => store.accounts.save(
          Account(
            name: 'Un autre',
            type: .current,
            country: 'FR',
            opening: Money(0, Currency.of('EUR')),
            openingDay: Day(2026, 12, 1),
          ),
          testChange(later: const Duration(hours: 1)),
        ),
      );
      await doImport(tester);
      expect(says('Rien n’a été importé'), findsOneWidget);
      await back(tester);
      expect(find.text('Vérifier'), findsOneWidget);
    });

    testWidgets('shows what came at once, and no other page before', (
      tester,
    ) async {
      final store = await check(tester);
      await keepBackup(tester, store);
      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Importer'));
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Importer'),
        ),
      );
      for (var at = 0; at < 400; at++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump(const Duration(milliseconds: 10));
        expect(find.text('Choisir le fichier'), findsNothing);
        if (says('opérations importées').evaluate().isNotEmpty) break;
      }
      await tester.pumpAndSettle();
      expect(says('opérations importées'), findsOneWidget);
    });

    testWidgets('does nothing without a yes', (tester) async {
      final store = await check(tester);
      await keepBackup(tester, store);
      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Importer'));
      await tap(tester, 'Annuler');
      expect(await readLedger(tester, store.moving.watch().first), isNull);
      expect(find.text('Avant d’importer'), findsOneWidget);
    });
  });

  group('once it is here', () {
    Future<Store> moved(WidgetTester tester) => open(tester, ledger: fillMoved);

    testWidgets('says what came, and what was taken out', (tester) async {
      await moved(tester);
      expect(says('opérations importées'), findsOneWidget);
      expect(says('histoire.mmbak, importé le'), findsOneWidget);
      expect(find.text('Ce qui a été enlevé d’ici'), findsOneWidget);
      expect(find.byType(EntryTile), findsWidgets);
    });

    testWidgets('one that was taken out comes back', (tester) async {
      final store = await moved(tester);
      final before = tester.widgetList(find.byType(EntryTile)).length;
      await tapAndSettle(tester, find.byType(EntryTile).first);
      await tap(tester, 'Remettre');
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(find.text('Opération remise'), findsOneWidget);
      expect(find.byType(EntryTile), findsNWidgets(before - 1));
      final record = await readLedger(tester, store.moving.watch().first);
      expect(
        await tester.runAsync(() => store.moving.takenOut(record!.id)),
        hasLength(before - 1),
      );
    });

    testWidgets('all of it is undone, and the answers stay', (tester) async {
      final store = await moved(tester);
      await tap(tester, 'Annuler l’import');
      expect(says('Ce qui avait été enlevé revient'), findsOneWidget);
      await tapAndSettle(tester, find.text('Annuler l’import').last);
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(find.text('L’import est annulé'), findsOneWidget);
      expect(find.text('Choisir le fichier'), findsOneWidget);
      expect(await entries(tester, store), hasLength(6));
    });

    testWidgets('its answers are found again after an undo', (tester) async {
      final store = await read(tester);
      await tap(tester, 'Comptes');
      await tap(tester, 'Poche');
      await tap(tester, 'Espèces');
      await back(tester);
      await tap(tester, 'Vérifier');
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      await keepBackup(tester, store);
      await doImport(tester);
      await tap(tester, 'Annuler l’import');
      await tapAndSettle(tester, find.text('Annuler l’import').last);
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(says('Vos réponses de la dernière fois'), findsOneWidget);
      // What was said at the bottom goes away.
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      await tap(tester, 'Choisir le fichier');
      await tap(tester, 'Comptes');
      expect(line('Poche', 'Votre compte « Espèces »'), findsOneWidget);
    });
  });
}

/// One that cannot read what is here again.
class _Stuck extends MovingDesk {
  @override
  Future<void> renew(String language) => throw StateError('not read');
}
