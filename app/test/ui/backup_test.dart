import 'dart:async';

import 'package:expense_manager/backup/backup_file.dart';
import 'package:expense_manager/backup/backup_refused.dart';
import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../backup/fake_files.dart';
import '../ledger_fixture.dart';
import '../lock/fake_lock.dart';
import '../phone.dart';
import '../rates/network.dart';
import 'screens.dart';
import 'steps.dart';

/// Records what is asked of the opening of the ledger.
final class _Opening extends Opening {
  new(this._opening);

  final StoreOpening _opening;
  int again = 0;

  /// The phone lets nothing go.
  bool isStuck = false;
  Store? erased;

  /// What goes wrong with the new ledger.
  Future<void> Function(Store)? spoil;

  @override
  Future<StoreOpening> build() async => _opening;

  @override
  Future<void> readAgain() async {
    again++;
    // Everything is read again. The real one is in backups_test.dart.
    ref.invalidate(accountsProvider);
  }

  @override
  Future<StartedOver> startOver({Future<void> Function(Store)? fill}) async {
    if (isStuck) return StartedOver.notErased;
    erased = memoryStore();
    addTearDown(erased!.close);
    await spoil?.call(erased!);
    try {
      await fill?.call(erased!);
      return StartedOver.done;
    } on Object {
      return StartedOver.notFilled;
    }
  }
}

/// Backup and restore as the user meets them (`SCR-023`, `TRU-002`).
void main() {
  late FakeFiles files;
  late _Opening opening;
  late TestLock lock;
  setUp(() {
    lock = TestLock();
    files = FakeFiles();
    opening = _Opening(const StoreNotReady());
  });

  Future<Store> show(
    WidgetTester tester, {
    Future<void> Function(Store)? ledger = fillLedger,
    StartView view = StartView.ready,
    DateTime Function()? clock,
    RecordingNetwork? network,
  }) => showApp(
    tester,
    clock: clock,
    network: network,
    ledger: ledger,
    view: view,
    phone: const Size(412, 1400),
    overrides: [
      ...lock.overrides,
      ...withFiles(files),
      openingProvider.overrideWith(() => opening),
    ],
  );

  Future<void> openBackups(WidgetTester tester) async {
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await findAndTap(tester, find.text('Sauvegarde'));
    await letLedgerWork(tester);
  }

  Future<void> type(WidgetTester tester, String words, {int field = 0}) async {
    await tester.enterText(find.byType(TextField).at(field), words);
    await tester.pump();
  }

  Finder button(String words) => find.widgetWithText(FilledButton, words);
  bool isOn(WidgetTester tester, String words) =>
      tester.widget<FilledButton>(button(words)).enabled;

  Future<String?> setting(WidgetTester tester, Store store, SettingKey key) =>
      readLedger(tester, store.settings.read(key));

  group('a backup', () {
    testWidgets('is saved once the passphrase is typed twice', (tester) async {
      final store = await show(tester);
      await openBackups(tester);
      expect(find.text('Pas encore de sauvegarde'), findsOneWidget);
      await tapAndSettle(tester, button('Sauvegarder maintenant'));
      bool isHidden() => tester
          .widget<EditableText>(find.byType(EditableText).first)
          .obscureText;
      expect(isHidden(), isTrue);
      await tapAndSettle(tester, find.byTooltip('Montrer la phrase').first);
      expect(isHidden(), isFalse);
      await tapAndSettle(tester, find.byTooltip('Cacher la phrase'));
      expect(isHidden(), isTrue);
      expect(isOn(tester, 'Il manque des caractères'), isFalse);
      await type(tester, 'Sfax');
      expect(find.text('Encore 8 caractères'), findsOneWidget);
      await type(tester, '1234567890123');
      expect(find.text('Facile à deviner'), findsOneWidget);
      expect(isOn(tester, 'Les deux phrases sont différentes'), isFalse);
      await type(tester, '$backupWords ');
      await type(tester, '$backupWords ', field: 1);
      expect(find.text('Assez difficile à deviner'), findsOneWidget);
      // The space may be meant: it counts until the user takes it off.
      expect(isOn(tester, 'Préparer la sauvegarde'), isTrue);
      await tapAndSettle(tester, find.text('Enlever l’espace'));
      expect(says('Elle finit par un espace'), findsNothing);

      await tester.tap(button('Préparer la sauvegarde'));
      await tester.pump();
      expect(find.byType(WorkProgress), findsOneWidget);
      // Its size is said before anything is saved.
      await waitFor(tester, says('Votre sauvegarde est prête'));
      expect(find.textContaining(RegExp(r'\d+\u00a0Ko\.')), findsOneWidget);
      expect(files.saved, isEmpty);
      await tester.tap(button('Choisir où l’enregistrer'));
      await tester.pump();
      await waitFor(tester, says('Dernière sauvegarde'));
      expect(find.text('Sauvegarde enregistrée'), findsOneWidget);
      expect(says('Dernière sauvegarde : 22 décembre 2026 à'), findsOneWidget);
      final MapEntry(key: name, value: file) = files.saved.entries.single;
      expect(name, 'expense-manager-2026-12-22-0930.backup');
      expect(
        await setting(tester, store, SettingKey.backupSize),
        '${file.length}',
      );
      expect(await setting(tester, store, SettingKey.backupBegun), isNull);
      final read = await tester.runAsync(() => readBackup(file, backupWords));
      expect(read!.madeAt, testNow.toUtc());
      expect(read.rows.tables, isNotEmpty);
    });

    Future<void> tryToSave(WidgetTester tester) async {
      await openBackups(tester);
      await tapAndSettle(tester, button('Sauvegarder maintenant'));
      await type(tester, backupWords);
      await type(tester, backupWords, field: 1);
      await tester.tap(button('Préparer la sauvegarde'));
      await tester.pump();
      await waitFor(tester, button('Choisir où l’enregistrer'));
      await tapAndSettle(tester, button('Choisir où l’enregistrer'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
    }

    testWidgets('that nobody kept is none', (tester) async {
      files.isClosed = true;
      final store = await show(tester);
      await tryToSave(tester);
      expect(find.byType(Trouble), findsNothing);
      expect(await setting(tester, store, SettingKey.backupAt), isNull);
      expect(await setting(tester, store, SettingKey.backupBegun), isNull);
      await tapAndSettle(tester, find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Pas encore de sauvegarde'), findsOneWidget);
    });

    testWidgets('that the phone refused is told, and is none', (tester) async {
      files.refuses = PlatformException(code: 'full');
      final store = await show(tester);
      await tryToSave(tester);
      expect(
        says('La sauvegarde n’a pas été enregistrée. Si vous remplaciez un'),
        findsOneWidget,
      );
      expect(await setting(tester, store, SettingKey.backupAt), isNull);
      // Another place will do for the same file.
      files.refuses = null;
      await tapAndSettle(tester, button('Choisir où l’enregistrer'));
      await waitFor(tester, says('Dernière sauvegarde'));
      expect(files.saved, hasLength(1));
    });

    testWidgets('that failed says so in view, at the largest text', (
      tester,
    ) async {
      files.refuses = PlatformException(code: 'full');
      await showApp(
        tester,
        ledger: fillLedger,
        phone: smallPhone,
        textScale: 2,
        overrides: withFiles(files),
      );
      await openBackups(tester);
      await findAndTap(tester, button('Sauvegarder maintenant'));
      await type(tester, backupWords);
      await type(tester, backupWords, field: 1);
      await tester.tap(button('Préparer la sauvegarde'));
      await tester.pump();
      await waitFor(tester, button('Choisir où l’enregistrer'));
      await tapAndSettle(tester, button('Choisir où l’enregistrer'));
      await waitFor(tester, find.byType(Trouble));
      await tester.pumpAndSettle();
      expect(find.byType(Trouble).hitTestable(), findsOneWidget);
    });

    testWidgets('whose end was never seen is told at the next start', (
      tester,
    ) async {
      final store = await show(tester);
      String? begun;
      files
        ..isClosed = true
        ..meanwhile = () async =>
            begun = await store.settings.read(SettingKey.backupBegun);
      await tryToSave(tester);
      expect(begun, testNow.toUtc().toIso8601String());
      await tester.runAsync(
        () => store.settings.write(
          SettingKey.backupBegun,
          begun!,
          now: testNow.toUtc(),
        ),
      );
      await tapAndSettle(tester, find.byType(BackButton));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(says('n’est pas allée au bout'), findsOneWidget);
    });

    testWidgets('is refused while the ledger does not hold together', (
      tester,
    ) async {
      await show(
        tester,
        ledger: (store) async {
          await fillLedger(store);
          await breakLedger(
            store,
            'UPDATE "transaction" SET deleted_at = 1 '
            'WHERE transfer_peer_id IS NOT NULL AND amount_minor > 0',
          );
        },
      );
      await openBackups(tester);
      expect(says('Pas de sauvegarde pour le moment'), findsOneWidget);
      expect(isOn(tester, 'Sauvegarder maintenant'), isFalse);
      await tapAndSettle(tester, find.text('État des données'));
      expect(says('L’application ne corrige rien'), findsOneWidget);
    });
  });

  group('a restore', () {
    Future<void> openFile(WidgetTester tester) async {
      await openBackups(tester);
      await tapAndSettle(tester, find.text('Restaurer une sauvegarde'));
    }

    testWidgets('puts the backup in the place of the ledger, once asked', (
      tester,
    ) async {
      files.picked = await sealedBackup(tester);
      final store = await show(tester);
      final here = await readLedger(tester, store.backup.entries());
      await openFile(tester);
      expect(isOn(tester, 'Ouvrir la sauvegarde'), isFalse);
      await type(tester, 'un cafe a Sfax');
      await tester.tap(button('Ouvrir la sauvegarde'));
      await tester.pump();
      await waitFor(tester, says('Cette phrase n’ouvre pas la sauvegarde.'));
      // What was typed stays, to be mended.
      await type(tester, backupWords);
      expect(find.byType(Trouble), findsNothing);
      await tester.tap(button('Ouvrir la sauvegarde'));
      await tester.pump();
      await waitFor(tester, says('Sauvegarde du 12 décembre 2026 à 06:12'));
      expect(says(': 3 opérations.'), findsOneWidget);
      expect(says('tout ce qui est sur ce téléphone ($here '), findsOneWidget);

      await tapAndSettle(tester, button('Restaurer cette sauvegarde'));
      await tapAndSettle(tester, find.text('Annuler'));
      expect(await readLedger(tester, store.backup.entries()), here);

      await tapAndSettle(tester, button('Restaurer cette sauvegarde'));
      expect(find.text('Remplacer vos données ?'), findsOneWidget);
      await tester.tap(button('Restaurer'));
      await tester.pump();
      await waitFor(
        tester,
        says('Votre sauvegarde est revenue, avec 3 opérations.'),
      );
      expect(find.text('Livret bleu'), findsOneWidget);
      expect(find.text('Compte courant'), findsNothing);
      // Everything is read again.
      expect(opening.again, 1);
      expect(await readLedger(tester, store.backup.entries()), 3);
      await tapAndSettle(tester, find.text('OK'));
      expect(says('Votre sauvegarde est revenue'), findsNothing);
    });

    testWidgets('with a lock, asks who is there once it is agreed to', (
      tester,
    ) async {
      files.picked = await sealedBackup(tester);
      final store = await show(tester, ledger: lock.on(ledger: fillLedger));
      await tapPin(tester, 'Ouvrir');
      await waitFor(tester, find.byTooltip('Ajouter'));
      final here = await readLedger(tester, store.backup.entries());
      await openFile(tester);
      await type(tester, backupWords);
      await tester.tap(button('Ouvrir la sauvegarde'));
      await waitFor(tester, button('Restaurer cette sauvegarde'));
      await tapAndSettle(tester, button('Restaurer cette sauvegarde'));

      // Whoever takes the phone now finds the question, and says yes to it.
      await lock.leave(tester, const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tapAndSettle(tester, button('Restaurer'));
      expect(find.text('Votre code'), findsOneWidget);
      await tapAndSettle(tester, find.byType(CloseButton));
      await letLedgerWork(tester);
      expect(await readLedger(tester, store.backup.entries()), here);

      await tapAndSettle(tester, button('Restaurer cette sauvegarde'));
      await tapAndSettle(tester, button('Restaurer'));
      await tapPin(tester, 'Continuer');
      await waitFor(tester, says('Votre sauvegarde est revenue'));
      expect(await readLedger(tester, store.backup.entries()), 3);
    });

    testWidgets('that the phone refuses says why, and changes nothing', (
      tester,
    ) async {
      files.picked = await sealedBackup(tester);
      final store = await show(tester);
      final here = await readLedger(tester, store.backup.entries());
      await openFile(tester);
      await type(tester, backupWords);
      await tester.tap(button('Ouvrir la sauvegarde'));
      await tester.pump();
      await waitFor(tester, button('Restaurer cette sauvegarde'));
      // The phone fills up in the meantime.
      await tester.runAsync(
        () => breakLedger(
          store,
          'CREATE TRIGGER no_room BEFORE INSERT ON account '
          "BEGIN SELECT RAISE(ABORT, 'no'); END",
        ),
      );
      await tapAndSettle(tester, button('Restaurer cette sauvegarde'));
      await tester.tap(button('Restaurer'));
      await tester.pump();
      await waitFor(tester, find.byType(Trouble));
      expect(says('Rien n’a changé sur ce téléphone.'), findsOneWidget);
      // It can be tried again.
      expect(isOn(tester, 'Restaurer cette sauvegarde'), isTrue);
      expect(await readLedger(tester, store.backup.entries()), here);
      expect(opening.again, 0);
    });

    for (final (name, reason, sentence) in [
      ('other', const BackupRefused(.notABackup), 'n’est pas une sauvegarde'),
      ('lost', const BackupRefused(.notRead), 'n’a pas pu être lu'),
      ('huge', const BackupRefused(.tooLarge), 'est trop gros'),
      ('no dialog', PlatformException(code: 'x'), 'n’a pas abouti'),
    ]) {
      testWidgets('of a file that cannot be one says so: $name', (
        tester,
      ) async {
        files.refuses = reason;
        await show(tester);
        await openFile(tester);
        expect(says(sentence), findsOneWidget);
        expect(find.byType(PassphraseField), findsNothing);
      });
    }

    testWidgets('asks as soon as there is an account, without any entry', (
      tester,
    ) async {
      files.picked = await sealedBackup(tester);
      final store = await show(tester, ledger: fillOneAccount);
      await openFile(tester);
      await type(tester, backupWords);
      await tester.tap(button('Ouvrir la sauvegarde'));
      await tester.pump();
      await waitFor(tester, button('Restaurer cette sauvegarde'));
      expect(says('remplacera tout ce qui est sur ce'), findsOneWidget);
      await tapAndSettle(tester, button('Restaurer cette sauvegarde'));
      expect(says('Remplacer vos données'), findsOneWidget);
      await tapAndSettle(tester, find.text('Annuler'));
      expect(await readLedger(tester, store.backup.entries()), 0);
    });

    testWidgets('on an empty phone asks nothing', (tester) async {
      files.picked = await sealedBackup(tester, count: 1);
      await show(tester, ledger: null);
      await tapAndSettle(tester, find.text('J’ai une sauvegarde'));
      await type(tester, backupWords);
      await tester.tap(button('Ouvrir la sauvegarde'));
      await tester.pump();
      await waitFor(tester, button('Restaurer cette sauvegarde'));
      expect(says('La sauvegarde remplacera'), findsNothing);
      await tester.tap(button('Restaurer cette sauvegarde'));
      await tester.pump();
      await waitFor(
        tester,
        says('Votre sauvegarde est revenue, avec 1 opération.'),
      );
      expect(find.text('Livret bleu'), findsOneWidget);
    });

    testWidgets('where the ledger does not open comes before the erasing', (
      tester,
    ) async {
      files.picked = await sealedBackup(tester);
      opening = _Opening(const StoreNeedsRecovery(RecoveryReason.doesNotOpen));
      await show(tester, view: StartView.doesNotOpen);
      await tapAndSettle(tester, find.text('Restaurer une sauvegarde'));
      await type(tester, backupWords);
      await tester.tap(button('Ouvrir la sauvegarde'));
      await tester.pump();
      await waitFor(tester, button('Restaurer cette sauvegarde'));
      expect(says('ne s’ouvre pas'), findsOneWidget);
      expect(opening.erased, isNull);
      await tapAndSettle(tester, button('Restaurer cette sauvegarde'));
      // The word that starting over asks for.
      await tester.enterText(find.byType(TextField).last, 'effacer');
      await tester.pump();
      await tapAndSettle(tester, find.text('Effacer'));
      await waitFor(tester, find.text('Réessayer'));
      expect(await readLedger(tester, opening.erased!.backup.entries()), 3);
    });

    for (final isStuck in [false, true]) {
      testWidgets(
        isStuck
            ? 'that could not erase first says nothing of the kind'
            : 'that fails after the erasing is told',
        (tester) async {
          files.picked = await sealedBackup(tester);
          opening =
              _Opening(const StoreNeedsRecovery(RecoveryReason.doesNotOpen))
                ..isStuck = isStuck
                ..spoil = (store) => breakLedger(
                  store,
                  'CREATE TRIGGER no_room BEFORE INSERT ON account '
                  "BEGIN SELECT RAISE(ABORT, 'no'); END",
                );
          await show(tester, view: StartView.doesNotOpen);
          final app = ProviderScope.containerOf(
            tester.element(find.byType(Scaffold).last),
          );
          await tapAndSettle(tester, find.text('Restaurer une sauvegarde'));
          await type(tester, backupWords);
          await tester.tap(button('Ouvrir la sauvegarde'));
          await tester.pump();
          await waitFor(tester, button('Restaurer cette sauvegarde'));
          await tapAndSettle(tester, button('Restaurer cette sauvegarde'));
          await tester.enterText(find.byType(TextField).last, 'effacer');
          await tester.pump();
          await tapAndSettle(tester, find.text('Effacer'));
          await waitFor(tester, find.text('Réessayer'));
          expect(
            app.read(restoreNewsProvider),
            isStuck ? isNull : isA<BackupDidNotComeBack>(),
          );
        },
      );
    }

    testWidgets('asks for the rates that its days lack', (tester) async {
      files.picked = await sealedBackup(tester, also: addDinars);
      final network = RecordingNetwork();
      await show(
        tester,
        network: network,
        ledger: (store) async {
          await fillOneAccount(store);
          await addDinars(store);
        },
      );
      await letLedgerWork(tester);
      await openFile(tester);
      await type(tester, backupWords);
      await tester.tap(button('Ouvrir la sauvegarde'));
      await tester.pump();
      await waitFor(tester, button('Restaurer cette sauvegarde'));
      await tapAndSettle(tester, button('Restaurer cette sauvegarde'));
      final before = network.asked.length;
      await tester.tap(button('Restaurer'));
      await tester.pump();
      await waitFor(tester, says('Votre sauvegarde est revenue'));
      await letLedgerWork(tester);
      expect(network.asked.length, greaterThan(before));
    });

    testWidgets('asks for one file at a time', (tester) async {
      await show(tester);
      await openBackups(tester);
      final dialog = Completer<void>();
      files.meanwhile = () => dialog.future;
      final restore = find.text('Restaurer une sauvegarde');
      await tester.tap(restore);
      await tester.tap(restore);
      await tester.pump();
      expect(files.picks, 1);
      dialog.complete();
      await tester.pumpAndSettle();
      await tapAndSettle(tester, restore);
      expect(files.picks, 2);
    });
  });

  group('the reminder', () {
    Future<Store> open(
      WidgetTester tester, {
      required int days,
      String? delay,
      bool hasChanged = true,
    }) async {
      final store = await show(
        tester,
        clock: hasChanged
            ? null
            : () => testNow.add(Duration(days: days, minutes: 1)),
        ledger: (store) async {
          await fillLedger(store);
          // The rows of the invented ledger are of now.
          final at = hasChanged
              ? testNow.subtract(Duration(days: days)).toUtc()
              : testNow.add(const Duration(minutes: 1)).toUtc();
          for (final (key, value) in [
            (SettingKey.backupAt, at.toIso8601String()),
            if (delay != null) (SettingKey.backupReminder, delay),
          ]) {
            await store.settings.write(key, value, now: at);
          }
        },
      );
      await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      return store;
    }

    final line = says('Votre dernière sauvegarde n’est plus toute jeune');

    testWidgets('comes after a month, in the settings and on the page', (
      tester,
    ) async {
      await open(tester, days: 31);
      expect(line, findsOneWidget);
      await tapAndSettle(tester, line);
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(line, findsOneWidget);
      await tapAndSettle(tester, chip('3 mois'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(line, findsNothing);
      await tapAndSettle(tester, chip('1 semaine'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(line, findsOneWidget);
    });

    for (final (name, days, delay) in [
      ('before a month', 29, null),
      ('once it is switched off', 900, 'never'),
    ]) {
      testWidgets('does not come $name', (tester) async {
        await open(tester, days: days, delay: delay);
        expect(line, findsNothing);
      });
    }

    testWidgets('counts from today when the clock was ahead that day', (
      tester,
    ) async {
      final store = await open(tester, days: -400);
      expect(line, findsNothing);
      final settings = await readLedger(
        tester,
        store.settings.watchAll().first,
      );
      expect(
        DateTime.parse(settings[SettingKey.backupAt]!).isAfter(testNow),
        isFalse,
      );
    });

    for (final (name, days, ledger, delay, isTold) in [
      ('comes a month after', 31, fillLedger, null, true),
      ('does not come before a month', 29, fillLedger, null, false),
      ('does not come when it is off', 900, fillLedger, 'never', false),
      ('does not come while nothing is', 900, fillOwner, null, false),
    ]) {
      testWidgets('without any backup, it $name', (tester) async {
        await show(
          tester,
          clock: () => testNow.add(Duration(days: days)),
          ledger: (store) async {
            await ledger(store);
            if (delay == null) return;
            await store.settings.write(
              SettingKey.backupReminder,
              delay,
              now: testNow.toUtc(),
            );
          },
        );
        await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
        await letLedgerWork(tester);
        await tester.pumpAndSettle();
        final line = says('Vos données n’existent que sur ce téléphone');
        expect(line, isTold ? findsOneWidget : findsNothing);
        if (!isTold) return;
        await tapAndSettle(tester, line);
        await letLedgerWork(tester);
        await tester.pumpAndSettle();
        expect(find.text('Pas encore de sauvegarde'), findsOneWidget);
        expect(line, findsOneWidget);
      });
    }

    testWidgets('does not come when nothing was written since', (tester) async {
      await open(tester, days: 31, hasChanged: false);
      expect(line, findsNothing);
    });
  });

  for (final view in [
    StartView.failed,
    StartView.keyNotKept,
    StartView.startedOver,
  ]) {
    testWidgets('a ledger erased for a backup is never said unchanged: $view', (
      tester,
    ) async {
      await show(tester, view: view);
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).last))
          .read(restoreNewsProvider.notifier)
          .tell(const BackupDidNotComeBack());
      await tester.pump();
      expect(says('la sauvegarde n’est pas encore revenue'), findsOneWidget);
      expect(says('n’ont pas été modifiées'), findsNothing);
      expect(find.text('Réessayer'), findsOneWidget);
    });

    testWidgets(
      'a ledger replaced by a backup is never said unchanged: $view',
      (tester) async {
        await show(tester, view: view);
        ProviderScope.containerOf(tester.element(find.byType(Scaffold).last))
            .read(restoreNewsProvider.notifier)
            .tell(const BackupCameBack(12));
        await tester.pump();
        expect(says('Votre sauvegarde a remplacé les données'), findsOneWidget);
        expect(says('n’ont pas été modifiées'), findsNothing);
        expect(says('Rien n’a encore été enregistré'), findsNothing);
        expect(find.text('Réessayer'), findsOneWidget);
      },
    );
  }

  for (final isStuck in [false, true]) {
    testWidgets(
      isStuck
          ? 'starting over that the phone refuses keeps what is said of it'
          : 'starting over ends what is said of a backup that came before',
      (tester) async {
        opening = _Opening(const StoreNeedsRecovery(RecoveryReason.doesNotOpen))
          ..isStuck = isStuck;
        await show(tester, view: StartView.doesNotOpen);
        final app = ProviderScope.containerOf(
          tester.element(find.byType(Scaffold).last),
        );
        app.read(restoreNewsProvider.notifier).tell(const BackupCameBack(12));
        await tapAndSettle(tester, find.text('Repartir de zéro'));
        await tester.enterText(find.byType(TextField).last, 'effacer');
        await tester.pump();
        await tapAndSettle(tester, find.text('Effacer'));
        expect(
          app.read(restoreNewsProvider),
          isStuck ? isA<BackupCameBack>() : isA<LedgerStartedOver>(),
        );
      },
    );
  }

  testWidgets('a new ledger that does not open says the old one is erased', (
    tester,
  ) async {
    await show(tester, view: StartView.failed);
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).last))
        .read(restoreNewsProvider.notifier)
        .tell(const LedgerStartedOver());
    await tester.pumpAndSettle();
    expect(says('Vos anciennes données ont été effacées'), findsOneWidget);
    expect(says('n’ont pas été modifiées'), findsNothing);
  });

  testWidgets('the page of what is wrong offers the last backup', (
    tester,
  ) async {
    await show(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        await breakLedger(store, 'UPDATE transaction_split SET deleted_at = 1');
        await store.settings.write(
          SettingKey.backupAt,
          DateTime(2026, 12, 12, 6, 12).toUtc().toIso8601String(),
          now: testNow.toUtc(),
        );
      },
    );
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await findAndTap(tester, find.text('État des données'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(says('La dernière est du 12 décembre 2026 à 06:12'), findsOneWidget);
    expect(find.text('Restaurer une sauvegarde'), findsOneWidget);
  });
}
