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

  /// The page of the import, with its file read and the [door] chosen.
  Future<Store> read(
    WidgetTester tester, {
    String door = 'Mon historique',
    Future<void> Function(Store)? ledger = fillLedger,
  }) async {
    final store = await open(tester, ledger: ledger);
    await tap(tester, 'Choisir le fichier');
    await tap(tester, door);
    return store;
  }

  /// The second step of the whole history.
  Future<Store> readRest(WidgetTester tester) async {
    final store = await read(tester);
    await tap(tester, 'Continuer');
    return store;
  }

  Finder line(String title, String said) => find.ancestor(
    of: find.text(title),
    matching: find.ancestor(of: says(said), matching: find.byType(InkWell)),
  );

  /// Opens what can be said of [title], then one thing of it.
  Future<void> say(WidgetTester tester, String title, String what) async {
    await tap(tester, title);
    await tapAndSettle(tester, says(what).last);
  }

  /// Types a name in the sheet that asks for it.
  Future<void> name(WidgetTester tester, String name) async {
    await tester.enterText(find.byType(TextField), name);
    await tester.pumpAndSettle();
    await tapAndSettle(
      tester,
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(FilledButton),
      ),
    );
  }

  /// Ticks each of [titles] once several can be chosen.
  Future<void> choose(WidgetTester tester, List<String> titles) async {
    await tapAndSettle(tester, find.byTooltip('En choisir plusieurs'));
    for (final one in titles) {
      await tap(tester, one);
    }
  }

  FilledButton button(WidgetTester tester, String name) =>
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, name));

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

  Future<void> lastLook(WidgetTester tester) async {
    await tap(tester, 'Vérifier');
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  /// The last page before it is written.
  Future<Store> check(WidgetTester tester) async {
    final store = await readRest(tester);
    await lastLook(tester);
    return store;
  }

  Future<void> doImport(WidgetTester tester, [String name = 'Importer']) async {
    await tapAndSettle(tester, find.widgetWithText(FilledButton, name));
    await tapAndSettle(
      tester,
      find.descendant(of: find.byType(AlertDialog), matching: find.text(name)),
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
      expect(find.text('Événements'), findsNothing);
      await tap(tester, 'Continuer');
      expect(find.text('Comptes'), findsNothing);
      expect(line('Événements', '1 sur 1'), findsOneWidget);
      expect(line('Ce qui revient', '1 sur 2'), findsOneWidget);
      expect(line('Ce qui reste dehors', 'Une ligne'), findsOneWidget);
    });

    testWidgets('another can take its place, and the answers stay', (
      tester,
    ) async {
      await read(tester);
      await tap(tester, 'Comptes');
      await say(tester, 'Compte courant', 'Quel compte d’ici');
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
      await tapAndSettle(tester, says('Quel compte d’ici').last);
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

    testWidgets('a gift of an account that stays out is written nowhere', (
      tester,
    ) async {
      const sentence = 'n’est écrit nulle part';
      await readRest(tester);
      await tap(tester, 'Cadeaux');
      expect(says(sentence), findsNothing);
      await back(tester);
      await back(tester);
      await tap(tester, 'Comptes');
      await say(tester, 'Compte courant', 'Retirer');
      await back(tester);
      await tap(tester, 'Continuer');
      await tap(tester, 'Cadeaux');
      expect(says(sentence), findsOneWidget);
    });

    testWidgets('gifts, events, doubles and what comes again are ticked', (
      tester,
    ) async {
      await readRest(tester);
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
      await readRest(tester);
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
      await readRest(tester);
      await tap(tester, 'Ce qui reste dehors');
      expect(find.text('Montant de zéro'), findsOneWidget);
      expect(says('3 juil. 2024 · Compte courant'), findsOneWidget);
    });
  });

  group('the two ways in', () {
    testWidgets('each says what it gives and what it does not', (tester) async {
      await open(tester);
      await tap(tester, 'Choisir le fichier');
      expect(says('Comment commencer ici'), findsOneWidget);
      expect(says('en une seule somme'), findsOneWidget);
      expect(says('les mois passés restent vides'), findsOneWidget);
      expect(says('le fichier remplace ce que vous avez mis'), findsOneWidget);
      expect(says('l’import s’annule'), findsOneWidget);
      expect(find.byType(SaveBar), findsNothing);
      await tap(tester, 'Nouveau départ');
      expect(find.text('Catégories'), findsNothing);
      expect(line('Comptes', '3 comptes, 2 nouveaux'), findsOneWidget);
      expect(line('Personnes', 'Rien de dû'), findsOneWidget);
      expect(line('Ce qui revient', '0 sur 2'), findsOneWidget);
    });

    testWidgets('the other one can be looked at, and taken', (tester) async {
      await read(tester);
      await tap(tester, 'Mon historique');
      expect(says('Comment commencer ici'), findsOneWidget);
      await back(tester);
      expect(find.text('Catégories'), findsOneWidget);
      await tap(tester, 'Mon historique');
      await tap(tester, 'Nouveau départ');
      expect(find.text('Catégories'), findsNothing);
      // The one that was chosen is found again.
      await back(tester);
      await tapAndSettle(tester, find.byIcon(Icons.move_to_inbox_outlined));
      expect(find.text('Nouveau départ'), findsOneWidget);
      expect(find.text('Catégories'), findsNothing);
    });

    testWidgets('the second step leads back to the first', (tester) async {
      await readRest(tester);
      expect(find.text('Cadeaux'), findsOneWidget);
      await back(tester);
      expect(find.text('Cadeaux'), findsNothing);
      expect(find.text('Comptes'), findsOneWidget);
    });
  });

  group('the lists put right', () {
    testWidgets('an account gets another name and another kind', (
      tester,
    ) async {
      await read(tester);
      await tap(tester, 'Comptes');
      await say(tester, 'Poche', 'Changer le nom');
      await name(tester, 'Portefeuille');
      expect(line('Portefeuille', 'Avant : Poche'), findsOneWidget);
      await say(tester, 'Portefeuille', 'Type');
      await tap(tester, 'Épargne');
      await tap(tester, 'Portefeuille');
      expect(says('Épargne'), findsOneWidget);
    });

    testWidgets('two accounts become one, then two', (tester) async {
      await read(tester);
      await tap(tester, 'Comptes');
      await choose(tester, ['Poche']);
      expect(button(tester, 'Réunir').onPressed, isNull);
      expect(button(tester, 'Retirer').onPressed, isNotNull);
      await tap(tester, 'Caisse de Tunis');
      expect(says('n’ont pas la même devise'), findsOneWidget);
      expect(button(tester, 'Réunir').onPressed, isNull);
      await tap(tester, 'Caisse de Tunis');
      await tap(tester, 'Ancien livret');
      await tap(tester, 'Réunir');
      // One of their names is there to take.
      await tapAndSettle(
        tester,
        find.widgetWithText(ActionChip, 'Ancien livret'),
      );
      expect(find.byType(CheckboxListTile), findsNothing);
      expect(line('Ancien livret', 'Avant : '), findsOneWidget);
      expect(find.text('Poche'), findsNothing);
      await say(tester, 'Ancien livret', 'Ce sont plusieurs comptes');
      expect(find.text('Poche'), findsOneWidget);
    });

    testWidgets('the way back only ends the choice', (tester) async {
      await read(tester);
      await tap(tester, 'Comptes');
      await choose(tester, ['Poche']);
      await tapAndSettle(tester, find.byTooltip('Ne plus choisir'));
      expect(find.byType(CheckboxListTile), findsNothing);
      expect(find.text('Poche'), findsOneWidget);
    });

    testWidgets('an account stays out, then comes back', (tester) async {
      await read(tester);
      await tap(tester, 'Comptes');
      await say(tester, 'Poche', 'Retirer');
      expect(find.text('Restent dehors'), findsOneWidget);
      expect(line('Poche', 'Retiré par vous'), findsOneWidget);
      await back(tester);
      expect(line('Comptes', '3 comptes'), findsOneWidget);
      await tap(tester, 'Comptes');
      await tap(tester, 'Poche');
      expect(find.text('Restent dehors'), findsNothing);
    });

    testWidgets('several categories go to one place', (tester) async {
      await read(tester);
      await tap(tester, 'Catégories');
      await choose(tester, ['Potager', 'Salaire']);
      expect(says('ne peuvent pas être réunis'), findsOneWidget);
      await tap(tester, 'Salaire');
      await tap(tester, 'Voyage Lisbonne');
      await tap(tester, 'Réunir');
      expect(says('Où vont ces 2 catégories'), findsOneWidget);
      await tap(tester, 'Nouvelle catégorie, sous un autre nom');
      await name(tester, 'Loisirs');
      expect(says('Nouvelle catégorie : Loisirs'), findsOneWidget);
      expect(find.text('Potager'), findsOneWidget);
    });

    testWidgets('a category is removed into the starting sum, and comes back', (
      tester,
    ) async {
      await read(tester);
      await tap(tester, 'Catégories');
      await choose(tester, ['Potager', 'Salaire']);
      await tap(tester, 'Retirer');
      expect(find.text('Retiré'), findsOneWidget);
      await tap(tester, 'Salaire');
      await tap(tester, 'Potager');
      expect(find.text('Retiré'), findsNothing);
    });

    testWidgets('people become one, or stay out', (tester) async {
      await read(tester);
      await tap(tester, 'Personnes');
      await choose(tester, ['Mariane', 'Omar']);
      await tap(tester, 'Réunir');
      await tapAndSettle(tester, find.widgetWithText(ActionChip, 'Omar'));
      expect(find.text('Mariane'), findsNothing);
      await choose(tester, ['Omar', 'Marianne']);
      await tap(tester, 'Retirer');
      expect(find.text('Retiré'), findsOneWidget);
      await tap(tester, 'Marianne');
      await tap(tester, 'Omar');
      expect(find.text('Retiré'), findsNothing);
    });

    testWidgets('an event and what comes back get another name', (
      tester,
    ) async {
      await readRest(tester);
      await tap(tester, 'Événements');
      await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
      await name(tester, 'Une semaine à la mer');
      expect(isOn(tester, tick('Une semaine à la mer')), isTrue);
      await back(tester);
      await tap(tester, 'Ce qui revient');
      await tapAndSettle(tester, find.byTooltip('Modifier Loyer du garage'));
      await name(tester, 'Garage');
      expect(isOn(tester, tick('Garage')), isTrue);
    });

    testWidgets('events and what comes back are removed', (tester) async {
      await readRest(tester);
      await tap(tester, 'Événements');
      await choose(tester, ['Voyage Lisbonne']);
      expect(button(tester, 'Réunir').onPressed, isNull);
      await tap(tester, 'Retirer');
      expect(isOn(tester, tick('Voyage Lisbonne')), isFalse);
      await back(tester);
      await tap(tester, 'Ce qui revient');
      await choose(tester, ['Loyer du garage']);
      await tap(tester, 'Retirer');
      expect(isOn(tester, tick('Loyer du garage')), isFalse);
      await choose(tester, ['Loyer du garage', 'Musique']);
      await tap(tester, 'Réunir');
      await tapAndSettle(tester, find.widgetWithText(ActionChip, 'Musique'));
      // The one that can be followed goes on, under that name.
      expect(tick('Loyer du garage'), findsNothing);
      expect(tick('Musique'), findsNWidgets(2));
      await back(tester);
      expect(line('Ce qui revient', '1 sur 2'), findsOneWidget);
    });

    testWidgets('two that are here already are not made one', (tester) async {
      await read(tester);
      await tap(tester, 'Comptes');
      await say(tester, 'Poche', 'Quel compte d’ici');
      await tap(tester, 'Espèces');
      await choose(tester, ['Compte courant', 'Poche']);
      expect(button(tester, 'Réunir').onPressed, isNull);
      expect(says('existent déjà ici'), findsOneWidget);
      expect(button(tester, 'Retirer').onPressed, isNotNull);
    });

    testWidgets('nothing is learned from the history', (tester) async {
      await readRest(tester);
      await tap(tester, 'Vos habitudes');
      await tap(tester, 'Rien n’est appris');
      await back(tester);
      expect(line('Vos habitudes', 'Rien n’est appris'), findsOneWidget);
    });

    testWidgets('what was removed is said before it is written', (
      tester,
    ) async {
      await read(tester);
      await tap(tester, 'Catégories');
      await choose(tester, ['Potager', 'Courses']);
      await tap(tester, 'Retirer');
      await back(tester);
      await tap(tester, 'Continuer');
      await lastLook(tester);
      expect(
        line('Compte courant', 'Somme de départ : -654,95 €'),
        findsOneWidget,
      );
      // The one that is here is a row that was removed.
      expect(says('mais vous l’avez retiré'), findsWidgets);
    });
  });

  group('a clean start', () {
    Future<Store> readClean(
      WidgetTester tester, {
      Future<void> Function(Store)? ledger = fillLedger,
    }) => read(tester, door: 'Nouveau départ', ledger: ledger);

    testWidgets('takes nothing out, asks for no backup, and is undone', (
      tester,
    ) async {
      final store = await readClean(tester);
      final before = await accounts(tester, store);
      await tap(tester, 'Personnes');
      await tap(tester, 'Mariane');
      await tap(tester, 'Retirer');
      expect(find.text('Retiré'), findsOneWidget);
      await tap(tester, 'Mariane');
      await tap(tester, 'Mariane');
      await tap(tester, 'Encore dû');
      await back(tester);
      expect(line('Personnes', 'Encore dû avec une personne'), findsOneWidget);
      await lastLook(tester);
      expect(find.text('Avant de commencer'), findsOneWidget);
      expect(line('Compte courant', 'Ici maintenant : '), findsOneWidget);
      expect(line('Poche', 'Commence aujourd’hui'), findsOneWidget);
      expect(line('Mariane', 'vous doit 80,00 €'), findsOneWidget);
      expect(says('Toutes vos opérations restent'), findsOneWidget);
      expect(find.byType(EntryTile), findsNothing);
      await doImport(tester, 'Commencer ici');
      expect(find.text('Nouveau départ fait'), findsOneWidget);
      expect(says('2 nouveaux comptes'), findsOneWidget);
      expect(says('deux semaines'), findsOneWidget);
      expect(await entries(tester, store), hasLength(6));

      await tap(tester, 'Annuler l’import');
      expect(says('reprend la somme d’avant'), findsOneWidget);
      await tapAndSettle(tester, find.text('Annuler l’import').last);
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(find.text('L’import est annulé'), findsOneWidget);
      expect(
        [for (final one in await accounts(tester, store)) one.opening],
        [for (final one in before) one.opening],
      );
    });

    testWidgets('a gift that was a loan is said to be one', (tester) async {
      await readClean(tester);
      expect(line('Cadeaux', '1 sur 1'), findsOneWidget);
      await tap(tester, 'Personnes');
      await say(tester, 'Omar', 'Encore dû');
      expect(line('Omar', 'vous doit 25,00 €'), findsOneWidget);
      await back(tester);
      await tap(tester, 'Cadeaux');
      expect(says('il ne compte pas dans ce qui est dû'), findsOneWidget);
      await tapAndSettle(tester, tick('Omar'));
      await back(tester);
      await tap(tester, 'Personnes');
      // 25,00 were lent, 100,00 came back.
      expect(line('Omar', 'vous devez 75,00 €'), findsOneWidget);
    });

    testWidgets('who is here keeps their name, and takes in the others', (
      tester,
    ) async {
      final store = await readClean(tester);
      await tap(tester, 'Personnes');
      await say(tester, 'Omar', 'Encore dû');
      await say(tester, 'Mariane', 'Encore dû');
      await back(tester);
      await lastLook(tester);
      await doImport(tester, 'Commencer ici');
      await tester.runAsync(() async {
        for (final name in ['Omar', 'Mariane']) {
          final one = (await store.people.watch().first).singleWhere(
            (one) => one.name == name,
          );
          // What rests on them keeps them here.
          await store.loans.start(
            name,
            Money(100, Currency.of('EUR')),
            testDay,
            testChange(),
          );
          await store.people.rename(one.id, '$name Ali', testChange());
        }
        await store.moving.undo(
          (await store.moving.watch().first)!.id,
          testChange(),
        );
      });
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      await tap(tester, 'Choisir le fichier');
      await tap(tester, 'Personnes');
      await say(tester, 'Omar Ali', 'Changer le nom');
      expect(says('Cette personne existe déjà ici'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      // What was said at the bottom goes away.
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      await choose(tester, ['Omar Ali', 'Mariane Ali']);
      expect(button(tester, 'Réunir').onPressed, isNull);
      expect(says('Plusieurs de ces personnes'), findsOneWidget);
      await tap(tester, 'Mariane Ali');
      await tap(tester, 'Marianne');
      await tap(tester, 'Réunir');
      // No name is asked.
      expect(find.byType(ActionChip), findsNothing);
      expect(find.text('Marianne'), findsNothing);
      await tap(tester, 'Omar Ali');
      await tapAndSettle(tester, says('Ce sont plusieurs personnes'));
      expect(find.text('Marianne'), findsOneWidget);
    });

    testWidgets('of two made one, what is settled of one is said', (
      tester,
    ) async {
      final store = await read(tester, ledger: fillOneAccount);
      await tap(tester, 'Personnes');
      await say(tester, 'Mariane', 'Encore dû');
      expect(line('Mariane', 'Une partie'), findsNothing);
      await back(tester);
      await tap(tester, 'Continuer');
      await lastLook(tester);
      await doImport(tester);
      await tester.runAsync(() async {
        final people = await store.people.watch().first;
        String idOf(String name) =>
            people.singleWhere((one) => one.name == name).id;
        // What rests on them keeps them here.
        await store.loans.start(
          'Mariane',
          Money(100, Currency.of('EUR')),
          testDay,
          testChange(),
        );
        await store.people.merge(
          from: idOf('Omar'),
          into: idOf('Mariane'),
          change: testChange(),
        );
        await store.moving.undo(
          (await store.moving.watch().first)!.id,
          testChange(),
        );
      });
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      await tap(tester, 'Choisir le fichier');
      await tap(tester, 'Personnes');
      expect(line('Mariane', 'Une partie est déjà réglée'), findsOneWidget);
      expect(line('Mariane', 'vous doit 80,00 €'), findsOneWidget);
      await say(tester, 'Mariane', 'Touchez ici pour la compter aussi');
      expect(line('Mariane', 'Une partie'), findsNothing);
      expect(line('Mariane', 'vous doit 80,00 €'), findsNothing);
    });

    testWidgets('asks what is owed in all with somebody of both', (
      tester,
    ) async {
      await readClean(
        tester,
        ledger: (store) async {
          await fillLedger(store);
          await store.loans.start(
            'Mariane',
            Money(2000, Currency.of('EUR')),
            Day(2026, 12, 10),
            testChange(),
          );
        },
      );
      await tap(tester, 'Personnes');
      await tap(tester, 'Mariane');
      await tap(tester, 'Encore dû');
      expect(line('Mariane', 'À dire'), findsOneWidget);
      await back(tester);
      expect(
        button(tester, 'Dites d’abord ce qui est dû en tout').onPressed,
        isNull,
      );
      await tap(tester, 'Personnes');
      await say(tester, 'Mariane', 'Dû en tout');
      expect(
        says('Dans le fichier : vous doit 80,00 €. Déjà ici : vous doit 20,00'),
        findsOneWidget,
      );
      await tap(tester, 'Dû en tout aujourd’hui');
      await answer(tester, '45');
      await save(tester);
      expect(line('Mariane', 'vous doit 45,00 €'), findsOneWidget);
      await back(tester);
      await lastLook(tester);
      expect(line('Mariane', 'vous doit 45,00 €'), findsOneWidget);
    });

    testWidgets('tells what stays, and what was said here and goes', (
      tester,
    ) async {
      final store = await readClean(
        tester,
        ledger: (store) async {
          await fillLedger(store);
          for (final (name, minor) in [('Omar', 2000), ('Salma', -1500)]) {
            await store.loans.start(
              name,
              Money(minor, Currency.of('EUR')),
              Day(2026, 12, 10),
              testChange(),
            );
          }
        },
      );
      await lastLook(tester);
      expect(line('Omar', 'vous doit 20,00 €'), findsOneWidget);
      expect(line('Salma', 'vous devez 15,00 €'), findsOneWidget);
      expect(
        line('Espèces', 'Pas dans le fichier : ne change pas'),
        findsOneWidget,
      );
      expect(says('noté ici comme dû'), findsNothing);
      await back(tester);
      await tap(tester, 'Nouveau départ');
      await tap(tester, 'Mon historique');
      await tap(tester, 'Continuer');
      await lastLook(tester);
      expect(says('noté ici comme dû avant l’application'), findsOneWidget);
      expect(line('Salma', 'vous devez 15,00 €'), findsOneWidget);
      await keepBackup(tester, store);
      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Importer'));
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: says('noté ici comme dû'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a closed account is taken when the user says so', (
      tester,
    ) async {
      await readClean(tester);
      await tap(tester, 'Comptes');
      expect(
        line('Ancien livret', 'Fermé dans l’autre application'),
        findsOneWidget,
      );
      await tap(tester, 'Ancien livret');
      expect(find.text('Restent dehors'), findsNothing);
    });

    testWidgets('an account that was used since stays after the undo', (
      tester,
    ) async {
      final store = await readClean(tester);
      await lastLook(tester);
      await doImport(tester, 'Commencer ici');
      final wallet = (await accounts(
        tester,
        store,
      )).singleWhere((one) => one.name == 'Poche');
      await tester.runAsync(
        () => store.entries.save([
          Payment(
            accountId: wallet.id!,
            day: testDay,
            amount: Money(-500, Currency.of('EUR')),
            splits: [Split(amount: Money(-500, Currency.of('EUR')))],
          ),
        ], testChange(later: const Duration(hours: 1))),
      );
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      await tap(tester, 'Annuler l’import');
      await tapAndSettle(tester, find.text('Annuler l’import').last);
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: says(
            'Ces comptes restent, car ils ont servi depuis : Poche',
          ),
        ),
        findsOneWidget,
      );
      await tap(tester, 'OK');
      expect(find.text('Choisir le fichier'), findsOneWidget);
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
      await read(tester, ledger: fillOneAccount);
      await tap(tester, 'Continuer');
      await lastLook(tester);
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
      await say(tester, 'Poche', 'Quel compte d’ici');
      await tap(tester, 'Espèces');
      await back(tester);
      await tap(tester, 'Continuer');
      await lastLook(tester);
      await keepBackup(tester, store);
      await tap(tester, 'Caisse de Tunis');
      await tap(tester, 'Le vrai solde de ce compte');
      await answer(tester, '40');
      await save(tester);
      expect(says('Corrigé de'), findsOneWidget);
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
      // That balance was the one of before it.
      await back(tester);
      await tap(tester, 'Continuer');
      await lastLook(tester);
      expect(says('Corrigé de'), findsNothing);
    });
  });
}

/// One that cannot read what is here again.
class _Stuck extends MovingDesk {
  @override
  Future<void> renew(String language) => throw StateError('not read');
}
