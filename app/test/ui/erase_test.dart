import 'package:expense_manager/backup/drive_backups.dart';
import 'package:expense_manager/l10n/app_localizations_fr.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/network.dart';
import 'package:expense_manager/reminders/reminders.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/app.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/lock/pin_pad.dart';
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
import '../reminders/fake_reminders.dart';
import 'screens.dart';
import 'steps.dart';

/// A ledger that goes when it is told to, and a new one that comes after.
final class _Opening extends Opening {
  new(this._first);

  final Store _first;
  int erased = 0;

  /// The phone lets nothing go.
  bool isStuck = false;

  /// No space is left for the new one.
  bool isFull = false;

  @override
  Future<StoreOpening> build() async => StoreOpened(_first, isFirstRun: false);

  @override
  Future<void> erase() async {
    erased++;
    if (isStuck) throw const NotErased();
    state = const AsyncLoading();
    // As long as the real one takes, for the phone to draw.
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (isFull) {
      state = AsyncError(StateError('full'), StackTrace.empty);
      return;
    }
    final next = memoryStore();
    addTearDown(next.close);
    state = AsyncData(StoreOpened(next, isFirstRun: true));
  }
}

/// "Delete everything" in the settings (`TRU-006`).
void main() {
  final texts = AppLocalizationsFr();
  final button = find.widgetWithText(FilledButton, texts.lockErase);
  final line = find.text(texts.lockErase);
  late TestLock lock;
  late _Opening opening;
  setUp(() => lock = TestLock());

  /// The app as it is, its ledger opened by [_Opening], on the settings.
  Future<void> show(
    WidgetTester tester, {
    Future<void> Function(Store)? ledger,
    String? driveAccount,
    bool isRead = false,
  }) async {
    tester.view
      ..physicalSize = ordinaryPhone
      ..devicePixelRatio = 1;
    tester.platformDispatcher
      ..localesTestValue = [const Locale('fr')]
      ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
        accessibleNavigation: isRead,
      );
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final store = memoryStore();
    addTearDown(store.close);
    opening = _Opening(store);
    await tester.runAsync(() => (ledger ?? fillLedger)(store));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          openingProvider.overrideWith(() => opening),
          clockProvider.overrideWithValue(() => testNow),
          networkProvider.overrideWithValue(RecordingNetwork()),
          reminderKeeperProvider.overrideWith(IdleKeeper.new),
          driveAccountProvider.overrideWith((_) async => driveAccount),
          ...lock.overrides,
          ...withFiles(FakeFiles()),
        ],
        child: const ExpenseManagerApp(),
      ),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  Future<void> openErase(WidgetTester tester) async {
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await findAndTap(tester, line);
  }

  Future<void> confirm(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), 'effacer');
    await tester.pump();
    await tester.ensureVisible(button);
    await tester.tap(button);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  testWidgets('leaves the app as on the first day', (tester) async {
    await show(tester);
    expect(find.text(texts.homeEmpty), findsNothing);
    await openErase(tester);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await confirm(tester);
    expect(opening.erased, 1);
    // No page of what is gone is left on top.
    expect(button, findsNothing);
    expect(find.byType(BackButton), findsNothing);
    expect(find.text(texts.homeEmpty), findsOneWidget);
  });

  testWidgets('offers a backup first', (tester) async {
    await show(tester);
    await openErase(tester);
    expect(says('Sans sauvegarde, tout sera perdu'), findsOneWidget);
    await tapAndSettle(tester, find.text(texts.eraseBackupFirst));
    await tapAndSettle(
      tester,
      find.widgetWithText(FilledButton, texts.backupNow),
    );
    for (final field in [0, 1]) {
      await tester.enterText(find.byType(TextField).at(field), backupWords);
      await tester.pump();
    }
    await tester.tap(find.widgetWithText(FilledButton, texts.backupPrepare));
    await tester.pump();
    final where = find.widgetWithText(FilledButton, texts.backupWhere);
    await waitFor(tester, where);
    await tapAndSettle(tester, where);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    while (button.evaluate().isEmpty) {
      await tapAndSettle(tester, find.byType(BackButton).last);
    }
    expect(says('Sans sauvegarde, tout sera perdu'), findsNothing);
    expect(says('Votre dernière sauvegarde est du'), findsOneWidget);
    expect(opening.erased, 0);
  });

  testWidgets('says what stays at Google, only when it was connected', (
    tester,
  ) async {
    await show(tester);
    await openErase(tester);
    expect(find.text(texts.eraseDriveAccess), findsNothing);
    expect(find.text(texts.eraseDriveKeeps), findsNothing);
  });

  testWidgets('says what stays at Google', (tester) async {
    await show(tester, driveAccount: 'someone@example.com');
    await openErase(tester);
    expect(find.text(texts.eraseDriveAccess), findsOneWidget);
    // This ledger never went there: older copies may be there all the same.
    expect(find.text(texts.eraseDriveKeeps), findsOneWidget);
    expect(find.text(texts.lockEraseKeeps), findsNothing);
    expect(find.text(texts.lockEraseNone), findsNothing);
  });

  testWidgets('asks who is there last, and a no erases nothing', (
    tester,
  ) async {
    await show(tester, ledger: lock.on(ledger: fillLedger));
    await tapPin(tester, texts.lockOpen);
    await waitFor(tester, find.byIcon(Icons.account_circle_outlined));
    await tester.pumpAndSettle();
    await openErase(tester);
    await confirm(tester);
    expect(find.byType(PinPad), findsOneWidget);
    expect(opening.erased, 0);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(opening.erased, 0);
    // It can be tried again.
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tapPin(tester, texts.next);
    await waitFor(tester, find.text(texts.homeEmpty));
    await tester.pumpAndSettle();
    expect(opening.erased, 1);
    expect(find.text(texts.homeEmpty), findsOneWidget);
    expect(find.byType(PinPad), findsNothing, reason: 'no lock is left');
  });

  testWidgets('says that it was erased when the new ledger does not open', (
    tester,
  ) async {
    await show(tester);
    opening.isFull = true;
    await openErase(tester);
    await confirm(tester);
    expect(find.text(texts.recoveryStartedOver), findsOneWidget);
    expect(find.text(texts.recoveryFailed), findsNothing);
  });

  testWidgets('nothing of the old ledger can be undone', (tester) async {
    // With a screen reader, the way back stays until it is used.
    await show(tester, isRead: true);
    await tapAndSettle(tester, find.text(texts.tabTransactions).last);
    await tester.fling(find.byType(EntryTile).first, const Offset(400, 0), 999);
    await tester.pumpAndSettle();
    expect(find.text(texts.undo), findsOneWidget);
    await tapAndSettle(tester, find.text(texts.tabHome));
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await tester.scrollUntilVisible(
      line,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // As a screen reader does: the message is over it.
    tester
        .widget<ListTile>(
          find.ancestor(of: line, matching: find.byType(ListTile)),
        )
        .onTap!();
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
    await confirm(tester);
    expect(find.text(texts.homeEmpty), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('two touches erase once', (tester) async {
    await show(tester);
    await openErase(tester);
    await tester.enterText(find.byType(TextField), 'effacer');
    await tester.pump();
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.tap(button);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(opening.erased, 1);
  });

  testWidgets('says when nothing could be erased', (tester) async {
    await show(tester);
    opening.isStuck = true;
    await openErase(tester);
    await confirm(tester);
    expect(find.text(texts.lockNotErased), findsOneWidget);
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
  });
}
