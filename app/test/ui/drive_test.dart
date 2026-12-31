import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/backup/drive_backups.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/network.dart';
import 'package:expense_manager/platform/secure_key_vault.dart';
import 'package:expense_manager/ui/backup/drive_screen.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../backup/fake_drive.dart';
import '../backup/fake_files.dart';
import '../ledger_fixture.dart';
import '../lock/fake_lock.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// The backups on Google Drive as the user meets them (`SCR-023`).
void main() {
  late FakeDrive google;
  late FakeAccess access;
  late FakeSecrets secrets;
  late FakeFiles files;
  late TestLock lock;

  setUp(() {
    lock = TestLock();
    google = FakeDrive();
    access = FakeAccess();
    secrets = FakeSecrets();
    files = FakeFiles();
  });

  Future<Store> show(
    WidgetTester tester, {
    Future<void> Function(Store)? ledger = fillLedger,
    Store? store,
    DateTime Function()? clock,
    Change Function()? change,
  }) => showApp(
    tester,
    ledger: ledger,
    store: store,
    clock: clock,
    network: google,
    phone: const Size(412, 1400),
    overrides: [
      ...lock.overrides,
      ...withFiles(files),
      ...withDrive(
        google,
        access: access,
        secrets: secrets,
        change: change ?? testChange,
      ),
    ],
  );

  /// What a user who switched it on has on their phone.
  Future<void> switchOn(
    WidgetTester tester,
    Store store, [
    DriveFrequency frequency = .day,
  ]) => tester.runAsync(() async {
    final drive = DriveBackups(
      access: access,
      secrets: secrets,
      network: google,
      change: testChange,
      cost: cheap,
    );
    await drive.connect(store);
    await drive.choosePassphrase(store, backupWords, frequency);
  });

  Finder button(String words) => find.widgetWithText(FilledButton, words);

  Future<void> openDrive(WidgetTester tester) async {
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await findAndTap(tester, find.text('Sauvegarde'));
    await letLedgerWork(tester);
    await findAndTap(tester, find.text('Google Drive'));
    await letLedgerWork(tester);
  }

  Future<String?> setting(WidgetTester tester, Store store, SettingKey key) =>
      readLedger(tester, store.settings.read(key));

  testWidgets('is connected, given a passphrase, and sends the first one', (
    tester,
  ) async {
    final store = await show(tester);
    expect(google.requests, isEmpty);
    await openDrive(tester);
    // Before anything leaves the phone, what will.
    expect(says('Google ne peut pas la lire'), findsOneWidget);
    expect(google.requests, isEmpty);
    await tester.tap(button('Connecter Google Drive'));
    await waitFor(tester, says('Compte : quelquun\u200b@example.com'));
    expect(says('Il manque une phrase secrète'), findsOneWidget);
    expect(google.backups, isEmpty);

    await tapAndSettle(tester, button('Choisir une phrase secrète'));
    await tester.enterText(find.byType(TextField).first, backupWords);
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(button('Les deux phrases sont différentes'))
          .enabled,
      isFalse,
    );
    await tester.enterText(find.byType(TextField).last, backupWords);
    await tester.pump();
    await tester.tap(button('Commencer les sauvegardes'));
    await tester.pump();
    await waitFor(tester, says('Dernier envoi : 22 décembre 2026'));
    expect(says('La sauvegarde est sur votre Google Drive.'), findsOneWidget);
    expect(google.backups, hasLength(1));
    // Every day, unless the user says something else.
    expect(tester.widget<ChoiceChip>(chipOf('Chaque jour')).selected, isTrue);
    await tapAndSettle(tester, chipOf('Chaque semaine'));
    await letLedgerWork(tester);
    expect(await setting(tester, store, .driveFrequency), 'week');
    expect(google.backups, hasLength(1));
    // The reminder knows of it.
    await tapAndSettle(tester, find.byType(BackButton));
    expect(says('Dernière sauvegarde : 22 décembre 2026'), findsOneWidget);
  });

  testWidgets('with a lock, a passphrase is chosen and seen by its owner', (
    tester,
  ) async {
    await show(tester, ledger: lock.on(ledger: fillLedger));
    await tapPin(tester, 'Ouvrir');
    await waitFor(tester, find.byTooltip('Ajouter'));
    await openDrive(tester);
    await tester.tap(button('Connecter Google Drive'));
    await waitFor(tester, button('Choisir une phrase secrète'));
    await tapAndSettle(tester, button('Choisir une phrase secrète'));
    await tester.enterText(find.byType(TextField).first, backupWords);
    await tester.enterText(find.byType(TextField).last, backupWords);
    await tester.pump();
    final start = button('Commencer les sauvegardes');
    await tapAndSettle(tester, start);
    expect(find.text('Votre code'), findsOneWidget);
    await tapAndSettle(tester, find.byType(CloseButton));
    expect(google.backups, isEmpty);
    expect(find.byType(WorkProgress), findsNothing);

    final answer = Completer<void>();
    google.meanwhile = (_) => answer.future;
    await tapAndSettle(tester, start);
    await tapPin(tester, 'Continuer');
    await waitFor(tester, find.byType(WorkProgress));
    await lock.leave(tester, const Duration(seconds: 5));
    final eyes = tester.widgetList<IconButton>(
      find.descendant(
        of: find.byType(PassphraseField),
        matching: find.byType(IconButton),
      ),
    );
    expect(eyes, hasLength(2));
    expect(eyes.map((eye) => eye.onPressed), everyElement(isNull));
    answer.complete();
    await waitFor(tester, says('Dernier envoi : 22 décembre 2026'));
  });

  testWidgets('says no more than that when Google says no', (tester) async {
    await show(tester);
    await openDrive(tester);
    access.refuses = .needsUser;
    await tester.tap(button('Connecter Google Drive'));
    await waitFor(tester, says('Google n’a pas donné l’accès'));
    access.refuses = null;
    google.isAway = true;
    await tester.tap(button('Connecter Google Drive'));
    await waitFor(tester, says('Google Drive ne répond pas'));
    expect(secrets.kept, isEmpty);
  });

  testWidgets('sends by itself when the app comes back to the front', (
    tester,
  ) async {
    var now = testNow;
    Change change() =>
        Change(at: now.toUtc(), today: dayOf(now), newId: testChange().newId);
    final store = memoryStore();
    addTearDown(store.close);
    await tester.runAsync(() async {
      await fillLedger(store);
    });
    await switchOn(tester, store);
    await show(
      tester,
      ledger: null,
      store: store,
      clock: () => now,
      change: change,
    );
    await waitUntil(tester, () => google.backups.length == 1);
    now = now.add(const Duration(days: 1));
    void comeBack() => tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    comeBack();
    await letLedgerWork(tester);
    // Nothing changed since.
    expect(google.backups, hasLength(1));
    await tester.runAsync(() => addAccount(store, change()));
    comeBack();
    await waitUntil(tester, () => google.backups.length == 2);
  });

  testWidgets('a trouble shows in the settings, and leads to its page', (
    tester,
  ) async {
    final store = memoryStore();
    addTearDown(store.close);
    await tester.runAsync(() => fillLedger(store));
    await switchOn(tester, store);
    access.refuses = .needsUser;
    await show(tester, ledger: null, store: store);
    await waitUntil(tester, () => access.refuses != null);
    await letLedgerWork(tester);
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await waitFor(tester, says('Google demande de vous connecter à nouveau'));
    await tapAndSettle(tester, says('Google demande de vous connecter'));
    await letLedgerWork(tester);
    expect(find.byType(DriveScreen), findsOneWidget);
    access.refuses = null;
    await tester.tap(button('Connecter Google Drive'));
    await waitFor(tester, says('Dernier envoi : 22 décembre 2026'));
    expect(says('Google demande'), findsNothing);
  });

  testWidgets('lists the backups, deletes one but never the last', (
    tester,
  ) async {
    google
      ..hold(phone: 'Vieux Phone 1', madeAt: DateTime(2026, 12, 1, 8))
      ..hold(madeAt: DateTime(2026, 12, 12, 6, 12));
    secrets.kept[Secret.driveAccount] = google.address;
    await show(tester);
    await openDrive(tester);
    await tapAndSettle(tester, find.text('Voir les sauvegardes'));
    await waitFor(tester, says('Vieux Phone 1'));
    expect(says('Autre Phone 3'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.byTooltip(RegExp('Supprimer la sauvegarde du 1er? décembre 2026')),
    );
    expect(says('corbeille de Google Drive'), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    expect(google.backups, hasLength(2));
    await tapAndSettle(
      tester,
      find.byTooltip(RegExp('sauvegarde du 1er? déc')),
    );
    await tester.tap(button('Supprimer'));
    await tester.pump();
    await waitFor(tester, says('C’est la seule qui reste'));
    expect(google.backups, hasLength(1));
    expect(find.byIcon(Icons.delete_outline), findsNothing);
  });

  testWidgets('puts one back, and then says that nothing is sent', (
    tester,
  ) async {
    google.hold(
      bytes: await sealedBackup(tester),
      madeAt: DateTime(2026, 12, 12, 6, 12),
    );
    final store = await show(tester, ledger: null);
    await tapAndSettle(tester, find.text('J’ai une sauvegarde'));
    expect(files.picks, 0);
    await tester.tap(find.text('Google Drive'));
    await tester.pumpAndSettle();
    await waitFor(tester, says('Autre Phone 3'));
    expect(access.pages, 1);
    await tester.tap(says('Autre Phone 3'));
    await waitFor(tester, find.byType(TextField));
    await tester.enterText(find.byType(TextField), backupWords);
    await tester.pump();
    await tester.tap(button('Ouvrir la sauvegarde'));
    await tester.pump();
    await waitFor(tester, button('Restaurer cette sauvegarde'));
    await tapAndSettle(tester, button('Restaurer cette sauvegarde'));
    if (find.text('Restaurer').evaluate().isNotEmpty) {
      await tester.tap(find.text('Restaurer'));
      await tester.pump();
    }
    await waitFor(tester, says('Votre sauvegarde est revenue'));
    await waitFor(
      tester,
      says('Les sauvegardes automatiques vers Google Drive sont coupées'),
    );
    expect(await setting(tester, store, .driveFrequency), isNull);
    // Only what the user asked for: no backup of theirs was touched.
    expect(google.requests.every((asked) => asked.method == 'GET'), isTrue);
    await tapAndSettle(tester, find.text('Google Drive'));
    await letLedgerWork(tester);
    expect(find.byType(DriveScreen), findsOneWidget);
  });

  testWidgets('a file is still one tap away', (tester) async {
    await show(tester, ledger: null);
    await tapAndSettle(tester, find.text('J’ai une sauvegarde'));
    await tapAndSettle(tester, find.text('Dans un fichier'));
    expect(files.picks, 1);
    expect(google.requests, isEmpty);
  });

  testWidgets('is disconnected once asked', (tester) async {
    final store = memoryStore();
    addTearDown(store.close);
    await tester.runAsync(() => fillLedger(store));
    await switchOn(tester, store);
    await show(tester, ledger: null, store: store);
    await waitUntil(tester, () => google.backups.length == 1);
    await openDrive(tester);
    await findAndTap(tester, find.text('Déconnecter'));
    expect(says('Vos sauvegardes restent'), findsOneWidget);
    await tester.tap(button('Déconnecter'));
    await tester.pump();
    await waitFor(tester, button('Connecter Google Drive'));
    expect(google.backups, hasLength(1));
    expect(secrets.kept.keys, [Secret.driveInstall]);
  });

  testWidgets('another passphrase does not switch on what is off', (
    tester,
  ) async {
    final store = memoryStore();
    addTearDown(store.close);
    await tester.runAsync(() => fillLedger(store));
    await switchOn(tester, store, .never);
    await show(tester, ledger: null, store: store);
    await openDrive(tester);
    await findAndTap(tester, find.text('Changer de phrase secrète'));
    await tester.enterText(find.byType(TextField).first, 'une autre phrase');
    await tester.enterText(find.byType(TextField).last, 'une autre phrase');
    await tester.pump();
    await tester.tap(button('Enregistrer'));
    await tester.pump();
    await waitFor(tester, button('Envoyer maintenant'));
    await tester.pump(const Duration(seconds: 1));
    expect(says('Cette phrase secrète fermera les prochaines'), findsOneWidget);
    expect(await setting(tester, store, .driveFrequency), 'never');
    expect(google.backups, isEmpty);
  });

  testWidgets('says why one that was asked for did not go, even when off', (
    tester,
  ) async {
    final store = memoryStore();
    addTearDown(store.close);
    await tester.runAsync(() => fillLedger(store));
    await switchOn(tester, store, .never);
    await show(tester, ledger: null, store: store);
    await openDrive(tester);
    access.refuses = .needsUser;
    await tester.tap(button('Envoyer maintenant'));
    await waitFor(tester, says('Google demande de vous connecter à nouveau'));
    access.refuses = null;
    await tester.tap(button('Connecter Google Drive'));
    await waitFor(tester, button('Envoyer maintenant'));
    expect(says('Google demande'), findsNothing);
  });

  testWidgets('is connected even when the page was left meanwhile', (
    tester,
  ) async {
    await show(tester);
    await openDrive(tester);
    final answer = Completer<void>();
    google.meanwhile = (_) => answer.future;
    await tester.tap(button('Connecter Google Drive'));
    await letLedgerWork(tester);
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    answer.complete();
    await letLedgerWork(tester);
    await findAndTap(tester, find.text('Google Drive'));
    await waitFor(tester, says('Compte : quelquun'));
  });

  testWidgets('is disconnected even when the page was left meanwhile', (
    tester,
  ) async {
    final store = memoryStore();
    addTearDown(store.close);
    await tester.runAsync(() => fillLedger(store));
    await switchOn(tester, store, .never);
    await show(tester, ledger: null, store: store);
    await openDrive(tester);
    await findAndTap(tester, find.text('Déconnecter'));
    final answer = secrets.waits = Completer<void>();
    await tester.tap(button('Déconnecter'));
    await letLedgerWork(tester);
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    answer.complete();
    secrets.waits = null;
    await letLedgerWork(tester);
    await findAndTap(tester, find.text('Google Drive'));
    await waitFor(tester, button('Connecter Google Drive'));
  });

  testWidgets('its form closes from under another page', (tester) async {
    await show(tester);
    await openDrive(tester);
    await tester.tap(button('Connecter Google Drive'));
    await waitFor(tester, button('Choisir une phrase secrète'));
    await tapAndSettle(tester, button('Choisir une phrase secrète'));
    await tester.enterText(find.byType(TextField).first, backupWords);
    await tester.enterText(find.byType(TextField).last, backupWords);
    await tester.pump();
    final answer = Completer<void>();
    google.meanwhile = (_) => answer.future;
    await tester.tap(button('Commencer les sauvegardes'));
    await waitFor(tester, find.byType(WorkProgress));
    // A reminder that is touched opens its page above.
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).last);
    unawaited(
      navigator.push(
        MaterialPageRoute(builder: (_) => const Scaffold(body: Text('above'))),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    answer.complete();
    await waitFor(tester, says('La sauvegarde est sur votre Google Drive.'));
    expect(find.text('above'), findsOneWidget);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(says('Dernier envoi : 22 décembre 2026'), findsOneWidget);
    expect(find.byType(WorkProgress), findsNothing);
  });

  testWidgets('says nothing of a page that was left', (tester) async {
    await show(tester);
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await findAndTap(tester, find.text('Sauvegarde'));
    await letLedgerWork(tester);
    await findAndTap(tester, find.text('Restaurer une sauvegarde'));
    final answer = Completer<void>();
    google
      ..meanwhile = ((_) => answer.future)
      ..isAway = true;
    await tapAndSettle(tester, find.text('Google Drive').last);
    await letLedgerWork(tester);
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    answer.complete();
    await letLedgerWork(tester);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('says that the services of Google stopped', (tester) async {
    final store = memoryStore();
    addTearDown(store.close);
    await tester.runAsync(() => fillLedger(store));
    await switchOn(tester, store, .never);
    await show(tester, ledger: null, store: store);
    await openDrive(tester);
    access.refuses = .noServices;
    await tester.tap(button('Envoyer maintenant'));
    await waitFor(tester, says('services Google Play'));
  });

  testWidgets('says that the phone has no services of Google', (tester) async {
    await show(tester);
    await openDrive(tester);
    access.refuses = .noServices;
    await tester.tap(button('Connecter Google Drive'));
    await waitFor(tester, says('services Google Play'));
  });

  testWidgets('is not spoken of where there is no way to it', (tester) async {
    await showApp(tester, ledger: fillLedger, overrides: withFiles(files));
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await findAndTap(tester, find.text('Sauvegarde'));
    await letLedgerWork(tester);
    expect(find.text('Google Drive'), findsNothing);
    expect(AppHost.values, hasLength(2));
  });
}

Future<void> addAccount(Store store, Change change) => store.accounts.save(
  Account(
    name: 'Tirelire',
    type: AccountType.current,
    country: 'FR',
    opening: Money(5000, Currency.of('EUR')),
    openingDay: change.today,
  ),
  change,
);

Finder chipOf(String text) => find.widgetWithText(ChoiceChip, text);

/// Waits in real time for what no page shows.
Future<void> waitUntil(WidgetTester tester, bool Function() isDone) async {
  for (var i = 0; i < 200 && !isDone(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  expect(isDone(), isTrue);
  await letLedgerWork(tester);
}
