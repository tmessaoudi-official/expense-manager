import 'dart:async';

import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/lock/gate.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/app.dart';
import 'package:expense_manager/ui/backup/new_passphrase.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/lock/pin_pad.dart';
import 'package:expense_manager/ui/tabs.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

import '../backup/fake_files.dart';
import '../ledger_fixture.dart';
import '../lock/fake_lock.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// The page of the lock, and none of what is under it (`TRU-001`, `SCR-024`).
void main() {
  late TestLock lock;

  setUp(() => lock = TestLock());

  Future<Store> show(
    WidgetTester tester, {
    Future<void> Function(Store)? ledger,
    Store? store,
    FakeFiles? files,
    Size phone = ordinaryPhone,
  }) => showApp(
    tester,
    phone: phone,
    ledger: ledger,
    store: store,
    overrides: [...lock.overrides, if (files != null) ...withFiles(files)],
  );

  final title = find.text('Votre code');
  final tabs = find.text('Accueil');
  final forgotten = find.text('Code oublié');

  Future<void> typePin(WidgetTester tester, String pin) async {
    for (final digit in pin.split('')) {
      await tester.tap(
        find
            .descendant(of: find.byType(DigitPad), matching: find.text(digit))
            .hitTestable(),
      );
      await tester.pump();
    }
  }

  Future<void> tryPin(WidgetTester tester, String pin, Finder then) async {
    await typePin(tester, pin);
    await tester.tap(find.text('Ouvrir'));
    await tester.pump();
    await waitFor(tester, then);
  }

  /// What the phone is told of "back", the last one last.
  List<Object?> listenToPhone(WidgetTester tester) {
    final said = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
          said.add(call.arguments);
        }
        if (call.method == 'SystemNavigator.pop') said.add('left');
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    return said;
  }

  testWidgets('without a PIN, nothing ever locks', (tester) async {
    await show(tester);
    expect(tabs, findsWidgets);
    await lock.leave(tester, const Duration(days: 3));
    expect(tabs, findsWidgets);
    expect(title, findsNothing);
  });

  testWidgets('the app starts locked, and its PIN opens it', (tester) async {
    final handle = tester.ensureSemantics();
    await show(tester, ledger: lock.on(ledger: fillLedger));
    expect(title, findsOneWidget);
    expect(tabs, findsNothing);
    expect(find.bySemanticsLabel(RegExp('Onglet')), findsNothing);
    expect(find.byTooltip('Ajouter'), findsNothing);

    await tryPin(tester, '2581', find.text('Ce n’est pas le bon code.'));
    expect(tabs, findsNothing);
    expect(find.bySemanticsLabel('Aucun chiffre'), findsOneWidget);
    await typePin(tester, '25');
    expect(find.bySemanticsLabel('2 chiffres'), findsOneWidget);
    await typePin(tester, '80');
    await tester.tap(find.text('Ouvrir'));
    await waitFor(tester, find.byTooltip('Ajouter'));
    expect(title, findsNothing);
    handle.dispose();
  });

  testWidgets('the keys stay in place when something is said', (tester) async {
    lock.biometrics.isKnown = true;
    await show(tester, ledger: lock.on(usesFinger: true));
    lock.biometrics.answer(isRight: false);
    await tester.pump();
    final key = find.descendant(
      of: find.byType(DigitPad),
      matching: find.text('5'),
    );
    final place = tester.getCenter(key);
    await tryPin(tester, '2581', find.text('Ce n’est pas le bon code.'));
    expect(tester.getCenter(key), place);
  });

  testWidgets('a real keyboard types the PIN', (tester) async {
    await show(tester, ledger: lock.on());
    for (final (key, typed) in [
      (LogicalKeyboardKey.digit2, '2'),
      (LogicalKeyboardKey.digit5, '5'),
      (LogicalKeyboardKey.digit5, '5'),
    ]) {
      await tester.sendKeyEvent(key, character: typed);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit8, character: '8');
    await tester.sendKeyEvent(LogicalKeyboardKey.numpad0, character: '0');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await waitFor(tester, find.byTooltip('Ajouter'));
  });

  group('left and come back', () {
    Future<void> open(WidgetTester tester) async {
      await show(tester, ledger: lock.on(ledger: fillLedger));
      await tryPin(tester, '2580', find.byTooltip('Ajouter'));
    }

    testWidgets('after 59 seconds it is open, after 60 it is not', (
      tester,
    ) async {
      await open(tester);
      await lock.leave(tester, const Duration(seconds: 59));
      expect(title, findsNothing);
      await lock.leave(tester, const Duration(seconds: 60));
      expect(title, findsOneWidget);
      expect(tabs, findsNothing);
    });

    testWidgets('what the phone puts over it does not lock it', (tester) async {
      await open(tester);
      lock
        ..go(tester, const [.inactive])
        ..uptime += const Duration(hours: 2)
        ..go(tester, const [.resumed]);
      await tester.pump();
      expect(title, findsNothing);
    });

    testWidgets('what was typed is still there once it opens', (tester) async {
      await open(tester);
      await add(tester);
      await type(tester, '12,50');
      await lock.leave(tester, const Duration(minutes: 1));
      expect(title, findsOneWidget);
      expect(find.byType(TypedAmountText), findsNothing);
      await tryPin(tester, '2580', find.byType(TypedAmountText));
      expect(amount('12,50 €'), findsOneWidget);
    });

    testWidgets('a page below that closes itself late leaves it locked', (
      tester,
    ) async {
      await open(tester);
      await add(tester);
      final below = tester.state<NavigatorState>(find.byType(Navigator).first);
      final messenger = undoMessengerOf(tester);
      await lock.leave(tester, const Duration(minutes: 1));
      below.pop();
      messenger.showSnackBar(const SnackBar(content: Text('850,00 €')));
      await tester.pumpAndSettle();
      expect(title, findsOneWidget);
      expect(find.text('850,00 €'), findsNothing);
      expect(tabs, findsNothing);
    });

    testWidgets('a dialog of the app is behind it too', (tester) async {
      await open(tester);
      showDialog<void>(
        context: tester.element(tabs.first),
        builder: (context) => const AlertDialog(content: Text('850,00 €')),
      );
      await tester.pumpAndSettle();
      expect(find.text('850,00 €'), findsOneWidget);
      await lock.leave(tester, const Duration(minutes: 1));
      expect(find.text('850,00 €'), findsNothing);
      expect(title.hitTestable(), findsOneWidget);
    });

    testWidgets('at once, when the user wants it so', (tester) async {
      final store = await show(tester, ledger: lock.on(ledger: fillLedger));
      await tryPin(tester, '2580', find.byTooltip('Ajouter'));
      unawaited(store.settings.write(.lockTimeout, '0', now: testNow.toUtc()));
      await letLedgerWork(tester);
      expect(title, findsNothing);
      await lock.leave(tester, .zero);
      expect(title, findsOneWidget);
    });
  });

  group('back', () {
    testWidgets('leaves the app, and moves no page below', (tester) async {
      final said = listenToPhone(tester);
      lock.go(tester, const [.resumed]);
      await show(tester, ledger: lock.on(ledger: fillLedger));
      await tryPin(tester, '2580', find.byTooltip('Ajouter'));
      await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
      expect(said.last, isTrue);

      await lock.leave(tester, const Duration(minutes: 1));
      expect(said.last, isFalse);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(said.last, 'left');
      expect(title, findsOneWidget);

      await tryPin(tester, '2580', find.text('Réglages'));
      expect(said.last, isTrue, reason: 'the settings are still open');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Réglages'), findsNothing);
      expect(tabs, findsWidgets);
    });

    testWidgets('goes one page of the lock back', (tester) async {
      final said = listenToPhone(tester);
      await show(tester, ledger: lock.on());
      await tapAndSettle(tester, forgotten);
      await tapAndSettle(tester, find.text('Tout effacer'));
      expect(says('Effacer toutes vos données'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Tout effacer'), findsOneWidget);
      await tapAndSettle(tester, find.byType(BackButton));
      expect(title, findsOneWidget);
      expect(said, isNot(contains('left')));
    });
  });

  group('the finger', () {
    setUp(() => lock.biometrics.isKnown = true);

    testWidgets('is asked for once by itself, and opens', (tester) async {
      await show(tester, ledger: lock.on(usesFinger: true));
      expect(lock.biometrics.asked, 1);
      lock.biometrics.answer(isRight: true);
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(title, findsNothing);
      expect(tabs, findsWidgets);
    });

    testWidgets('is not asked again to one who said no', (tester) async {
      await show(tester, ledger: lock.on(usesFinger: true));
      // The question of the phone stands over the app.
      lock.go(tester, const [.inactive]);
      lock.biometrics.answer(isRight: false);
      await tester.pump();
      lock.go(tester, const [.resumed]);
      await tester.pump();
      expect(lock.biometrics.asked, 1);
      expect(title, findsOneWidget);

      await tester.tap(find.text('Empreinte ou visage'));
      await tester.pump();
      expect(lock.biometrics.asked, 2);
      lock.biometrics.answer(isRight: false);
      await tester.pump();

      await lock.leave(tester, const Duration(seconds: 5));
      expect(lock.biometrics.asked, 3, reason: 'the app was left, and is back');
    });

    testWidgets('waits for the app to be in front', (tester) async {
      await show(tester, ledger: lock.on(usesFinger: true));
      lock.biometrics.answer(isRight: true);
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      lock
        ..go(tester, const [.inactive, .hidden, .paused])
        ..uptime += const Duration(minutes: 2)
        ..go(tester, const [.hidden, .inactive]);
      await tester.pump();
      await letLedgerWork(tester);
      expect(title, findsOneWidget);
      expect(lock.biometrics.asked, 1);
      lock.go(tester, const [.resumed]);
      await tester.pump();
      expect(lock.biometrics.asked, 2);
      lock.go(tester, const [.inactive, .hidden]);
      await tester.pump();
      expect(lock.biometrics.isUp, isFalse, reason: 'left with its question');
      lock.go(tester, const [.inactive, .resumed]);
    });

    testWidgets('is not asked for when it is not wanted', (tester) async {
      await show(tester, ledger: lock.on());
      expect(lock.biometrics.asked, 0);
      expect(find.text('Empreinte ou visage'), findsNothing);
    });

    testWidgets('is not offered by a phone that knows none any more', (
      tester,
    ) async {
      lock.biometrics.isKnown = false;
      await show(tester, ledger: lock.on(usesFinger: true));
      expect(lock.biometrics.asked, 0);
      expect(find.text('Empreinte ou visage'), findsNothing);
    });

    testWidgets('opens during a wait, and ends it', (tester) async {
      final store = await show(
        tester,
        ledger: (store) async {
          await lock.on(usesFinger: true)(store);
          for (var i = 0; i < 5; i++) {
            await lock.keeper.tryPin(store, '0000');
          }
        },
      );
      expect(says('Réessayez dans 30 secondes'), findsOneWidget);
      lock.biometrics.answer(isRight: true);
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(tabs, findsWidgets);
      expect(
        await readLedger(tester, lock.keeper.waitLeft(store)),
        Duration.zero,
      );
    });
  });

  testWidgets('no page below takes the way back while it is locked', (
    tester,
  ) async {
    final said = listenToPhone(tester);
    lock.go(tester, const [.resumed]);
    await show(tester, ledger: lock.on(ledger: fillLedger));
    await tryPin(tester, '2580', find.byTooltip('Ajouter'));
    expect(said.last, isFalse, reason: 'the first page has nothing behind it');
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await findAndTap(tester, find.text('Verrouillage'));
    await findAndTap(tester, find.text('Enlever le verrouillage'));
    expect(said.last, isTrue);
    // The question closes itself, and the page under it still has one behind.
    await lock.leave(tester, const Duration(minutes: 1));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);
    expect(said.last, isFalse);
    await tryPin(tester, '2580', find.text('Se verrouille après'));
    await tester.pumpAndSettle();
    expect(said.last, isTrue);
  });

  group('who was recognised is not who comes next:', () {
    testWidgets('leaving takes back the page for another PIN', (tester) async {
      lock.biometrics.isKnown = true;
      await show(tester, ledger: lock.on(usesFinger: true));
      lock.biometrics.answer(isRight: false);
      await tapAndSettle(tester, forgotten);
      await tester.tap(find.text('Empreinte ou visage'));
      await tester.pump();
      lock.biometrics.answer(isRight: true);
      await tester.pumpAndSettle();
      expect(find.text('Choisir un autre code'), findsOneWidget);
      await lock.leave(tester, const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(title, findsOneWidget);
      expect(find.text('Choisir un autre code'), findsNothing);
    });

    testWidgets('a PIN and a passphrase half typed are gone', (tester) async {
      await show(tester, ledger: lock.on(passphrase: backupWords));
      await typePin(tester, '2580');
      await lock.leave(tester, const Duration(seconds: 1));
      expect(tester.widget<PinPad>(find.byType(PinPad)).pin, isEmpty);
      await tapAndSettle(tester, forgotten);
      await tester.enterText(find.byType(TextField), backupWords);
      await lock.leave(tester, const Duration(seconds: 1));
      expect(title, findsOneWidget);
      await tapAndSettle(tester, forgotten);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text(backupWords), findsNothing);
      await tapAndSettle(tester, find.text('Tout effacer'));
      await tester.enterText(find.byType(TextField), 'effacer');
      await lock.leave(tester, const Duration(seconds: 1));
      expect(title, findsOneWidget);
    });

    testWidgets('a PIN that is right too late opens nothing', (tester) async {
      await show(tester, ledger: lock.on(ledger: fillLedger));
      await typePin(tester, '2580');
      await tester.tap(find.text('Ouvrir'));
      await lock.leave(tester, const Duration(seconds: 1));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(title, findsOneWidget);
      expect(tabs, findsNothing);
      await tryPin(tester, '2580', find.byTooltip('Ajouter'));
    });

    testWidgets('nor does a passphrase', (tester) async {
      await show(tester, ledger: lock.on(passphrase: backupWords));
      await tapAndSettle(tester, forgotten);
      await tester.enterText(find.byType(TextField), backupWords);
      await tester.pump();
      await tester.tap(find.text('Choisir un autre code'));
      await lock.leave(tester, const Duration(seconds: 1));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(find.byType(NewPin), findsNothing);
      expect(title, findsOneWidget);
    });

    /// Answers while the app is hidden: nothing was drawn since.
    Future<void> hidden(WidgetTester tester, {bool? finger}) async {
      lock.go(tester, const [.inactive, .hidden, .paused]);
      if (finger != null) lock.biometrics.answer(isRight: finger);
      // The key of a PIN or a passphrase is worked out beside, in real time.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
      await letLedgerWork(tester);
      lock
        ..uptime += const Duration(seconds: 1)
        ..go(tester, const [.hidden, .inactive, .resumed]);
      await tester.pumpAndSettle();
    }

    testWidgets('a ledger that does not answer leaves the way to try again', (
      tester,
    ) async {
      final store = await show(
        tester,
        ledger: lock.on(passphrase: backupWords),
      );
      await tapAndSettle(tester, forgotten);
      await tester.enterText(find.byType(TextField), backupWords);
      await tester.pump();
      await tester.runAsync(store.close);
      final choose = find.text('Choisir un autre code');
      await tester.tap(choose);
      await waitFor(tester, says('La vérification n’a pas pu se faire'));
      expect(
        tester
            .widget<FilledButton>(
              find.ancestor(of: choose, matching: find.byType(FilledButton)),
            )
            .onPressed,
        isNotNull,
      );
      await tapAndSettle(tester, find.byType(BackButton));
      await tryPin(tester, '2580', says('La vérification n’a pas pu se faire'));
      expect(tester.widget<PinPad>(find.byType(PinPad)).onDone, isNotNull);
    });

    testWidgets('a right PIN while nobody looks opens nothing', (tester) async {
      await show(tester, ledger: lock.on(ledger: fillLedger));
      await typePin(tester, '2580');
      await tester.tap(find.text('Ouvrir'));
      // As on a phone: the button was drawn at work before the app was left.
      await tester.pump();
      await hidden(tester);
      expect(title, findsOneWidget);
      expect(tabs, findsNothing);
    });

    testWidgets('a finger that was still to be asked for is asked once', (
      tester,
    ) async {
      lock.biometrics
        ..isKnown = true
        ..isSlowToStop = true;
      // Something of the phone stands over the app while it opens.
      lock.go(tester, const [.inactive]);
      await show(tester, ledger: lock.on(usesFinger: true));
      expect(lock.biometrics.asked, 0);
      await hidden(tester);
      expect(lock.biometrics.asked, 1);
      expect(lock.biometrics.isUp, isTrue);
      lock.biometrics.answer(isRight: true);
      await waitFor(tester, find.byTooltip('Ajouter'));
    });

    testWidgets('nor does a finger', (tester) async {
      lock.biometrics
        ..isKnown = true
        ..isSlowToStop = true;
      await show(tester, ledger: lock.on(usesFinger: true));
      expect(lock.biometrics.isUp, isTrue);
      await hidden(tester, finger: true);
      expect(title, findsOneWidget);
      expect(tabs, findsNothing);
    });

    testWidgets('nor does a passphrase, or another PIN', (tester) async {
      await show(tester, ledger: lock.on(passphrase: backupWords));
      Future<void> tryWords() async {
        await tapAndSettle(tester, forgotten);
        await tester.enterText(find.byType(TextField), backupWords);
        await tester.pump();
        await tester.tap(find.text('Choisir un autre code'));
      }

      await tryWords();
      await tester.pump();
      await hidden(tester);
      expect(find.byType(NewPin), findsNothing);
      expect(title, findsOneWidget);
      await tryWords();
      await waitFor(tester, find.byType(NewPin));
      await typePin(tester, '1470');
      await tapAndSettle(tester, find.text('Continuer'));
      await typePin(tester, '1470');
      await tester.tap(find.text('Enregistrer'));
      await hidden(tester);
      expect(title, findsOneWidget);
      expect(tabs, findsNothing);
      await tryPin(tester, '1470', find.byTooltip('Ajouter'));
    });

    testWidgets('a wrong answer that comes late breaks nothing', (
      tester,
    ) async {
      await show(tester, ledger: lock.on(passphrase: backupWords));
      await typePin(tester, '2581');
      await tester.tap(find.text('Ouvrir'));
      await lock.leave(tester, const Duration(seconds: 1));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(title, findsOneWidget);
      await tapAndSettle(tester, forgotten);
      await tester.enterText(find.byType(TextField), 'autre chose');
      await tester.pump();
      await tester.tap(find.text('Choisir un autre code'));
      await lock.leave(tester, const Duration(seconds: 1));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(title, findsOneWidget);
    });

    testWidgets('a finger the phone lost is not offered any more', (
      tester,
    ) async {
      lock.biometrics.isKnown = true;
      await show(tester, ledger: lock.on(usesFinger: true));
      lock.biometrics.answer(isRight: false);
      await tester.pumpAndSettle();
      expect(find.text('Empreinte ou visage'), findsOneWidget);
      lock.biometrics.isKnown = false;
      await lock.leave(tester, const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Empreinte ou visage'), findsNothing);
    });
  });

  testWidgets('the same mistake is heard again', (tester) async {
    await show(tester, ledger: lock.on());
    await tryPin(tester, '2581', says('Ce n’est pas le bon code'));
    await typePin(tester, '2582');
    await tester.tap(find.text('Ouvrir'));
    await tester.pump();
    expect(says('Ce n’est pas le bon code'), findsNothing);
    await waitFor(tester, says('Ce n’est pas le bon code'));
  });

  testWidgets('a sensor that is blocked says so, a wait or not', (
    tester,
  ) async {
    lock.biometrics
      ..isKnown = true
      ..isBlocked = true;
    await show(tester, ledger: lock.on(usesFinger: true));
    final blocked = says('Le téléphone ne lit plus');
    expect(blocked, findsOneWidget);
    await tapAndSettle(tester, forgotten);
    expect(blocked, findsNothing);
    await tapAndSettle(tester, find.text('Empreinte ou visage'));
    expect(blocked, findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));
    await tryPin(tester, '2580', find.byTooltip('Ajouter'));
  });

  testWidgets('a wait hides nothing of a blocked sensor', (tester) async {
    lock.biometrics
      ..isKnown = true
      ..isBlocked = true;
    await show(
      tester,
      ledger: (store) async {
        await lock.on(usesFinger: true)(store);
        for (var i = 0; i < 5; i++) {
          await lock.keeper.tryPin(store, '0000');
        }
      },
    );
    await tapAndSettle(tester, find.text('Empreinte ou visage'));
    expect(says('Le téléphone ne lit plus'), findsOneWidget);
    expect(says('Réessayez dans'), findsOneWidget);
  });

  testWidgets('a wrong passphrase is heard again', (tester) async {
    await show(tester, ledger: lock.on(passphrase: backupWords));
    await tapAndSettle(tester, forgotten);
    final other = find.text('Choisir un autre code');
    final wrong = says('Ce n’est pas la phrase de cette sauvegarde');
    await tester.enterText(find.byType(TextField), 'une autre phrase');
    await tester.pump();
    await tester.tap(other);
    await waitFor(tester, wrong);
    await tester.tap(other);
    await tester.pump();
    expect(wrong, findsNothing);
    await waitFor(tester, wrong);
  });

  testWidgets('Enter on a key presses that key', (tester) async {
    await show(tester, ledger: lock.on());
    await typePin(tester, '25801');
    final erase = find.descendant(
      of: find.byType(DigitPad),
      matching: find.byIcon(Icons.backspace_outlined),
    );
    Focus.of(tester.element(erase)).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(tester.widget<PinPad>(find.byType(PinPad)).pin, '2580');
    await letLedgerWork(tester);
    expect(title, findsOneWidget, reason: 'nothing was tried');
  });

  testWidgets('five wrong PINs: a wait that is counted down', (tester) async {
    final handle = tester.ensureSemantics();
    await show(
      tester,
      ledger: (store) async {
        await lock.on()(store);
        for (var i = 0; i < 4; i++) {
          await lock.keeper.tryPin(store, '0000');
        }
      },
    );
    await typePin(tester, '0000');
    await tester.tap(find.text('Ouvrir'));
    await waitFor(tester, says('Réessayez dans 30 secondes'));

    FilledButton button() =>
        tester.widget(find.widgetWithText(FilledButton, 'Ouvrir'));
    await typePin(tester, '2580');
    expect(button().onPressed, isNull);
    lock.uptime += const Duration(seconds: 12);
    await tester.pump(const Duration(seconds: 1));
    expect(says('Réessayez dans 18 secondes'), findsOneWidget);
    // One announcement, not one for each second.
    expect(
      find.bySemanticsLabel(RegExp('Réessayez dans 30 secondes')),
      findsOneWidget,
    );
    lock.uptime += const Duration(seconds: 18);
    await tester.pump(const Duration(seconds: 1));
    expect(says('Trop d’essais'), findsNothing);
    expect(says('Ce n’est pas le bon code'), findsNothing);
    expect(button().onPressed, isNotNull);
    await tester.tap(find.text('Ouvrir'));
    await waitFor(tester, find.byTooltip('Ajouter'));
    handle.dispose();
  });

  group('a forgotten PIN', () {
    testWidgets('the passphrase of the last backup lets in, with another PIN', (
      tester,
    ) async {
      await show(tester, ledger: lock.on(passphrase: backupWords));
      await tapAndSettle(tester, forgotten);
      expect(says('celle du 12 décembre 2026 à 06:12'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'un café à Tunis');
      await tester.pump();
      await tester.tap(find.text('Choisir un autre code'));
      await waitFor(tester, says('Ce n’est pas la phrase'));

      await tester.enterText(find.byType(TextField), backupWords);
      await tester.pump();
      await tester.tap(find.text('Choisir un autre code'));
      await waitFor(tester, find.text('De 4 à 12 chiffres'));
      expect(tabs, findsNothing, reason: 'still locked');
      await typePin(tester, '1470');
      await tapAndSettle(tester, find.text('Continuer'));
      await typePin(tester, '1471');
      await tapAndSettle(tester, find.text('Enregistrer'));
      expect(says('Les deux codes sont différents'), findsOneWidget);
      await typePin(tester, '1470');
      await tapAndSettle(tester, find.text('Continuer'));
      await typePin(tester, '1470');
      await tester.tap(find.text('Enregistrer'));
      await waitFor(tester, find.byTooltip('Ajouter'));

      await lock.leave(tester, const Duration(minutes: 1));
      await tryPin(tester, '2580', says('Ce n’est pas le bon code'));
      await tryPin(tester, '1470', find.byTooltip('Ajouter'));
    });

    testWidgets('so does the finger', (tester) async {
      lock.biometrics.isKnown = true;
      await show(tester, ledger: lock.on(usesFinger: true));
      lock.biometrics.answer(isRight: false);
      await tapAndSettle(tester, forgotten);
      await tester.tap(find.text('Empreinte ou visage'));
      await tester.pump();
      lock.biometrics.answer(isRight: true);
      await tester.pumpAndSettle();
      expect(find.text('Choisir un autre code'), findsOneWidget);
      expect(find.byType(PinPad), findsOneWidget);
      expect(tabs, findsNothing);
    });

    testWidgets('with neither, only erasing is offered', (tester) async {
      await show(tester, ledger: lock.on());
      await tapAndSettle(tester, forgotten);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Empreinte ou visage'), findsNothing);
      expect(says('Sinon'), findsNothing);
      await tapAndSettle(tester, find.text('Tout effacer'));
      expect(says('Sans sauvegarde, tout sera perdu'), findsOneWidget);
    });

    testWidgets('erasing needs the word, and then begins', (tester) async {
      final opening = _Opening();
      await showApp(
        tester,
        ledger: lock.on(passphrase: backupWords),
        overrides: [
          ...lock.overrides,
          openingProvider.overrideWith(() => opening),
        ],
      );
      final router = ProviderScope.containerOf(
        tester.element(find.byType(PinPad)),
        listen: false,
      ).read(routerProvider);
      await tryPin(tester, '2580', find.byTooltip('Ajouter'));
      await tapAndSettle(tester, find.text('Conseils').last);
      String path() => router.routerDelegate.currentConfiguration.uri.path;
      final before = path();
      expect(before, isNot(AppTab.home.path));
      await lock.leave(tester, const Duration(minutes: 1));
      await tapAndSettle(tester, forgotten);
      await tapAndSettle(tester, find.text('Tout effacer'));
      expect(says('Votre dernière sauvegarde est du 12 décembre'), findsOne);
      final button = find.widgetWithText(FilledButton, 'Tout effacer');
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      await tester.enterText(find.byType(TextField), 'effacer');
      await tester.pump();
      await tapAndSettle(tester, button);
      expect(opening.erased, 1);
      expect(path(), before, reason: 'the ledger is still there');
      expect(find.text('Rien n’a pu être effacé. Réessayez.'), findsOneWidget);
      expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    });
  });

  testWidgets('a lock that cannot be read keeps the ledger out of sight', (
    tester,
  ) async {
    var isBroken = true;
    await showApp(
      tester,
      ledger: fillLedger,
      overrides: [
        ...lock.overrides,
        settingsProvider.overrideWith(
          (ref) => isBroken
              ? Stream.error(const FormatException())
              : ref.watch(storeProvider).settings.watchAll(),
        ),
      ],
    );
    expect(tabs, findsNothing);
    expect(find.text('Réessayer'), findsOneWidget);
    isBroken = false;
    await tapAndSettle(tester, find.text('Réessayer'));
    expect(tabs, findsWidgets);
  });

  group('in the settings', () {
    Future<String?> setting(WidgetTester tester, Store store, SettingKey key) =>
        readLedger(tester, store.settings.read(key));

    Future<Store> unlocked(
      WidgetTester tester, {
      FakeFiles? files,
      bool usesFinger = false,
      String? passphrase,
    }) async {
      final store = await show(
        tester,
        files: files,
        ledger: lock.on(
          ledger: fillLedger,
          usesFinger: usesFinger,
          passphrase: passphrase,
        ),
      );
      if (usesFinger) lock.biometrics.answer(isRight: false);
      await tryPin(tester, '2580', find.byTooltip('Ajouter'));
      return store;
    }

    Future<void> openLock(WidgetTester tester) async {
      await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
      await findAndTap(tester, find.text('Verrouillage'));
    }

    Future<void> sayWho(WidgetTester tester, Finder then) async {
      await typePin(tester, '2580');
      await tester.tap(find.text('Continuer'));
      await waitFor(tester, then);
    }

    testWidgets('it is off, says what a forgotten PIN costs, and goes on', (
      tester,
    ) async {
      lock.biometrics.isKnown = true;
      final store = await show(tester);
      await openLock(tester);
      expect(says('Code oublié :'), findsOneWidget);
      expect(says('Mieux vaut commencer par là'), findsOneWidget);
      await tapAndSettle(tester, find.text('Choisir un code'));
      await typePin(tester, '258');
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Continuer'),
            )
            .onPressed,
        isNull,
        reason: 'three digits are too few',
      );
      await typePin(tester, '0');
      await tapAndSettle(tester, find.text('Continuer'));
      await typePin(tester, '2580');
      await tester.tap(find.text('Enregistrer'));
      await waitFor(tester, find.text('Oui'));
      await tester.tap(find.text('Oui'));
      await tester.pumpAndSettle();
      expect(await setting(tester, store, .lockBiometrics), isNull);
      lock.biometrics.answer(isRight: true);
      await letLedgerWork(tester);
      expect(await setting(tester, store, .lockBiometrics), '1');
      expect(title, findsNothing, reason: 'the user is here');
      await lock.leave(tester, const Duration(minutes: 1));
      expect(title, findsOneWidget);
    });

    testWidgets('a finger that is not recognised changes nothing', (
      tester,
    ) async {
      lock.biometrics.isKnown = true;
      final store = await unlocked(tester);
      await openLock(tester);
      await tapAndSettle(tester, find.byType(Switch));
      await sayWho(tester, find.text('Se verrouille après'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      lock.biometrics.answer(isRight: false);
      await tester.pumpAndSettle();
      expect(says('ne vous a pas reconnu'), findsOneWidget);
      expect(await setting(tester, store, .lockBiometrics), isNull);
    });

    testWidgets('a longer delay asks who is there, a shorter one does not', (
      tester,
    ) async {
      final store = await unlocked(tester);
      await openLock(tester);
      await tapAndSettle(tester, find.text('Dès la sortie'));
      expect(await setting(tester, store, .lockTimeout), '0');
      await tapAndSettle(tester, find.text('5 minutes'));
      expect(title, findsOneWidget);
      await tapAndSettle(tester, find.byType(CloseButton));
      expect(await setting(tester, store, .lockTimeout), '0');
      await tapAndSettle(tester, find.text('5 minutes'));
      await sayWho(tester, find.text('Se verrouille après'));
      expect(await setting(tester, store, .lockTimeout), '300');
    });

    testWidgets('taking it off asks who is there', (tester) async {
      final store = await unlocked(tester);
      await openLock(tester);
      await findAndTap(tester, find.text('Enlever le verrouillage'));
      expect(await setting(tester, store, .lockPin), isNotNull);
      await sayWho(tester, find.text('Choisir un code'));
      expect(await setting(tester, store, .lockPin), isNull);
      await lock.leave(tester, const Duration(days: 1));
      expect(title, findsNothing);
    });

    testWidgets('another PIN asks for the one in use', (tester) async {
      await unlocked(tester);
      await openLock(tester);
      await findAndTap(tester, find.text('Choisir un autre code'));
      await sayWho(tester, find.text('De 4 à 12 chiffres'));
      await typePin(tester, '1470');
      await tapAndSettle(tester, find.text('Continuer'));
      await typePin(tester, '1470');
      await tester.tap(find.text('Enregistrer'));
      await waitFor(tester, find.text('Se verrouille après'));
      await lock.leave(tester, const Duration(minutes: 1));
      await tryPin(tester, '2580', says('Ce n’est pas le bon code'));
      await tryPin(tester, '1470', find.text('Se verrouille après'));
    });

    testWidgets('a question that someone left up takes nobody’s finger', (
      tester,
    ) async {
      lock.biometrics.isKnown = true;
      final store = await unlocked(tester, usesFinger: true);
      await openLock(tester);
      await findAndTap(tester, find.text('Enlever le verrouillage'));
      expect(title, findsOneWidget);
      expect(lock.biometrics.isUp, isTrue);

      // The owner takes the phone back, and unlocks it.
      await lock.leave(tester, const Duration(minutes: 1));
      await letLedgerWork(tester);
      await tester.pump();
      expect(title, findsOneWidget);
      expect(lock.biometrics.isUp, isTrue, reason: 'the lock asks');
      lock.biometrics.answer(isRight: true);
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(await setting(tester, store, .lockPin), isNotNull);
      expect(find.text('Se verrouille après'), findsOneWidget);
      expect(title, findsNothing, reason: 'the question went with who asked');
      expect(lock.biometrics.isUp, isFalse);
    });

    testWidgets('and is gone at once, long before the app locks', (
      tester,
    ) async {
      lock.biometrics.isKnown = true;
      final store = await unlocked(tester, usesFinger: true);
      await openLock(tester);
      await findAndTap(tester, find.text('Enlever le verrouillage'));
      final asked = lock.biometrics.asked;
      await lock.leave(tester, const Duration(seconds: 5));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(title, findsNothing);
      expect(find.text('Se verrouille après'), findsOneWidget);
      expect(lock.biometrics.isUp, isFalse);
      expect(lock.biometrics.asked, asked);
      expect(await setting(tester, store, .lockPin), isNotNull);
    });

    testWidgets('a wrong PIN on a question that was closed breaks nothing', (
      tester,
    ) async {
      final store = await unlocked(tester);
      await openLock(tester);
      await findAndTap(tester, find.text('Enlever le verrouillage'));
      await typePin(tester, '2581');
      await tester.tap(find.text('Continuer'));
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(title, findsNothing);
      expect(await setting(tester, store, .lockFailures), isNotNull);
    });

    testWidgets('a PIN that is right too late closes nothing else', (
      tester,
    ) async {
      final store = await unlocked(tester);
      await openLock(tester);
      await findAndTap(tester, find.text('Enlever le verrouillage'));
      await typePin(tester, '2580');
      await tester.tap(find.text('Continuer'));
      await lock.leave(tester, const Duration(seconds: 5));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(find.text('Se verrouille après'), findsOneWidget);
      expect(await setting(tester, store, .lockPin), isNotNull);
    });

    testWidgets('whoever comes next finds no page for another PIN', (
      tester,
    ) async {
      final store = await unlocked(tester);
      await openLock(tester);
      final before = await setting(tester, store, .lockPin);
      await findAndTap(tester, find.text('Choisir un autre code'));
      await sayWho(tester, find.text('De 4 à 12 chiffres'));
      await lock.leave(tester, const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.byType(NewPin), findsNothing);
      expect(find.text('Se verrouille après'), findsOneWidget);
      expect(await setting(tester, store, .lockPin), before);
    });

    Future<void> openBackups(WidgetTester tester) async {
      await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
      await findAndTap(tester, find.text('Sauvegarde'));
    }

    Future<void> typeWords(WidgetTester tester) async {
      for (var i = 0; i < 2; i++) {
        await tester.enterText(find.byType(TextField).at(i), backupWords);
      }
      await tester.pump();
    }

    bool isShown(WidgetTester tester) =>
        !tester.widget<TextField>(find.byType(TextField).first).obscureText;

    testWidgets('a passphrase half typed is covered for whoever comes next', (
      tester,
    ) async {
      await unlocked(tester, files: FakeFiles());
      await openBackups(tester);
      await findAndTap(tester, find.text('Sauvegarder maintenant'));
      await typeWords(tester);
      final show = find.byTooltip('Montrer la phrase').first;
      await tapAndSettle(tester, show);
      expect(isShown(tester), isTrue, reason: 'nobody left');
      await lock.leave(tester, const Duration(seconds: 5));
      expect(isShown(tester), isFalse);
      expect(find.text(backupWords), findsNWidgets(2), reason: 'still there');
      await tapAndSettle(tester, show);
      expect(title, findsOneWidget);
      await tapAndSettle(tester, find.byType(CloseButton));
      expect(isShown(tester), isFalse);
      await tapAndSettle(tester, show);
      await sayWho(tester, find.byType(NewPassphrase));
      await tester.pumpAndSettle();
      expect(isShown(tester), isTrue);
      await tapAndSettle(tester, find.byTooltip('Cacher la phrase').first);
      await tapAndSettle(tester, show);
      expect(isShown(tester), isTrue, reason: 'asked once for each time away');
    });

    testWidgets('a backup asks who is there when it is made', (tester) async {
      await unlocked(tester, files: FakeFiles());
      await openBackups(tester);
      await findAndTap(tester, find.text('Sauvegarder maintenant'));
      await typeWords(tester);
      await tapAndSettle(tester, find.text('Préparer la sauvegarde'));
      expect(title, findsOneWidget);
      await tapAndSettle(tester, find.byType(CloseButton));
      expect(find.byType(WorkProgress), findsNothing);
      expect(find.text('Choisir où l’enregistrer'), findsNothing);

      // Left while it asks: a right PIN that comes late makes no backup.
      await tapAndSettle(tester, find.text('Préparer la sauvegarde'));
      await typePin(tester, '2580');
      await tester.tap(find.text('Continuer'));
      await lock.leave(tester, const Duration(seconds: 5));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(title, findsNothing);
      expect(find.byType(WorkProgress), findsNothing);
      expect(find.text('Choisir où l’enregistrer'), findsNothing);

      await tapAndSettle(tester, find.text('Préparer la sauvegarde'));
      await sayWho(tester, find.text('Choisir où l’enregistrer'));

      // The page of the phone for a file is one more way to leave.
      await lock.leave(tester, const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Choisir où l’enregistrer'), findsOneWidget);
      expect(title, findsNothing);
    });

    testWidgets('the words on a forgotten PIN say what helps today', (
      tester,
    ) async {
      lock.biometrics.isKnown = true;
      final store = await unlocked(tester);
      await openLock(tester);
      await tester.scrollUntilVisible(says('Code oublié :'), 200);
      expect(says('votre empreinte ou votre visage'), findsNothing);
      expect(says('pour l’instant, la seule issue'), findsOneWidget);
      expect(says('la phrase secrète de votre dernière'), findsNothing);
      expect(says('Mieux vaut commencer par là'), findsOneWidget);
      await tester.runAsync(
        () => store.settings.writeAll({
          .backupAt: DateTime(2026, 12, 12).toUtc().toIso8601String(),
          .lockBiometrics: '1',
        }, now: testNow.toUtc()),
      );
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(says('votre empreinte ou votre visage permet'), findsOneWidget);
      expect(says('la phrase secrète de votre dernière'), findsNothing);
      expect(says('Mieux vaut commencer par là'), findsNothing);
      expect(says('Une nouvelle le permettra'), findsOneWidget);
      expect(says('si vous en avez une'), findsOneWidget);
    });

    testWidgets('and the passphrase of the last backup, when it does', (
      tester,
    ) async {
      lock.biometrics.isKnown = true;
      final store = await unlocked(tester, passphrase: backupWords);
      await openLock(tester);
      await tester.scrollUntilVisible(says('Code oublié :'), 200);
      expect(
        says('Code oublié : la phrase secrète de votre dernière'),
        findsOneWidget,
      );
      expect(says('empreinte ou votre visage, ou'), findsNothing);
      // The mark of a backup whose day nobody knows is not looked at.
      final day = await setting(tester, store, .backupAt);
      await tester.runAsync(() => store.settings.forget(.backupAt));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(says('pour l’instant, la seule issue'), findsOneWidget);
      await tester.runAsync(
        () => store.settings.write(.backupAt, day!, now: testNow.toUtc()),
      );
      await tester.runAsync(
        () => store.settings.write(.lockBiometrics, '1', now: testNow.toUtc()),
      );
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(
        says('votre visage, ou la phrase secrète de votre dernière'),
        findsOneWidget,
      );
    });

    testWidgets('a phone that lost its fingers promises none', (tester) async {
      lock.biometrics.isKnown = true;
      await unlocked(tester, usesFinger: true);
      await openLock(tester);
      await tester.scrollUntilVisible(says('Code oublié :'), 200);
      expect(says('votre empreinte ou votre visage'), findsOneWidget);
      lock.biometrics.isKnown = false;
      await lock.leave(tester, const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(says('votre empreinte ou votre visage'), findsNothing);
      expect(says('Code oublié :'), findsOneWidget);
    });

    testWidgets('a sensor that is blocked is not said to have seen anyone', (
      tester,
    ) async {
      lock.biometrics
        ..isKnown = true
        ..isBlocked = true;
      final store = await unlocked(tester);
      await openLock(tester);
      await tapAndSettle(tester, find.byType(Switch));
      await sayWho(tester, find.text('Se verrouille après'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(says('Le téléphone ne lit plus'), findsOneWidget);
      expect(says('ne vous a pas reconnu'), findsNothing);
      expect(await setting(tester, store, .lockBiometrics), isNull);
    });

    testWidgets('the second typing of a new PIN is announced', (tester) async {
      final handle = tester.ensureSemantics();
      await show(tester);
      await openLock(tester);
      await tapAndSettle(tester, find.text('Choisir un code'));
      await typePin(tester, '2580');
      await tapAndSettle(tester, find.text('Continuer'));
      expect(
        tester.getSemantics(find.text('Le même, encore une fois')),
        isSemantics(isLiveRegion: true),
      );
      handle.dispose();
    });

    testWidgets('without a lock nobody is asked', (tester) async {
      await show(tester, ledger: fillLedger, files: FakeFiles());
      await openBackups(tester);
      await findAndTap(tester, find.text('Sauvegarder maintenant'));
      await typeWords(tester);
      await lock.leave(tester, const Duration(days: 1));
      await tapAndSettle(tester, find.byTooltip('Montrer la phrase').first);
      expect(isShown(tester), isTrue);
      await tester.tap(find.text('Préparer la sauvegarde'));
      await waitFor(tester, find.text('Choisir où l’enregistrer'));
    });

    testWidgets('a finger is not allowed by whoever comes next', (
      tester,
    ) async {
      lock.biometrics.isKnown = true;
      final store = await show(tester);
      await openLock(tester);
      await tapAndSettle(tester, find.text('Choisir un code'));
      await typePin(tester, '2580');
      await tapAndSettle(tester, find.text('Continuer'));
      await typePin(tester, '2580');
      await tester.tap(find.text('Enregistrer'));
      await waitFor(tester, find.text('Oui'));
      await lock.leave(tester, const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Oui'));
      expect(title, findsOneWidget);
      expect(lock.biometrics.isUp, isFalse);
      await sayWho(tester, find.text('Se verrouille après'));
      await tester.pumpAndSettle();
      expect(lock.biometrics.isUp, isTrue);

      // Left again while the phone asks: that yes is nobody's.
      await lock.leave(tester, const Duration(seconds: 5));
      lock.biometrics.answer(isRight: true);
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(await setting(tester, store, .lockBiometrics), isNull);
    });
  });

  testWidgets('after a restore a phone without a lock is offered one', (
    tester,
  ) async {
    Future<void> tell() async {
      ProviderScope.containerOf(tester.element(find.byType(ExpenseManagerApp)))
          .read(restoreNewsProvider.notifier)
          .tell(const BackupCameBack(3));
      await tester.pumpAndSettle();
    }

    final store = await show(tester);
    await tell();
    expect(find.text('Verrouiller l’application'), findsOneWidget);
    await tapAndSettle(tester, find.text('Verrouiller l’application'));
    expect(find.text('Choisir un code'), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));

    await tester.runAsync(() => lock.keeper.switchOn(store, '2580'));
    await letLedgerWork(tester);
    expect(find.text('Verrouiller l’application'), findsNothing);
  });

  group('the gate', () {
    /// A phone whose ledger opens when the test says.
    late ProviderContainer phone;
    late StreamController<Map<SettingKey, String>> settings;

    setUp(() {
      settings = StreamController();
      phone = ProviderContainer(
        overrides: [
          ...lock.overrides,
          startViewProvider.overrideWithValue(StartView.ready),
          settingsProvider.overrideWith((ref) => settings.stream),
        ],
      )..listen(gateProvider, (_, _) {});
      addTearDown(settings.close);
      addTearDown(phone.dispose);
    });

    Future<Gate> gate() async {
      await pumpEventQueue();
      final now = phone.read(gateProvider);
      return now;
    }

    test('time away while nobody knew of the lock counts', () async {
      final keeper = phone.read(gateProvider.notifier);
      expect(await gate(), Gate.reading);
      settings.add({SettingKey.lockPin: 'x'});
      expect(await gate(), Gate.locked);
      keeper.unlock();
      expect(await gate(), Gate.open);

      // The ledger is opened anew, as after a restore.
      phone.updateOverrides([
        ...lock.overrides,
        startViewProvider.overrideWithValue(StartView.opening),
        settingsProvider.overrideWith((ref) => settings.stream),
      ]);
      expect(await gate(), Gate.reading);
      keeper.wasLeft();
      lock.uptime += const Duration(minutes: 3);
      keeper
        ..cameBack()
        ..wasLeft();
      lock.uptime += const Duration(seconds: 1);
      keeper.cameBack();
      phone.updateOverrides([
        ...lock.overrides,
        startViewProvider.overrideWithValue(StartView.ready),
        settingsProvider.overrideWith((ref) => settings.stream),
      ]);
      expect(await gate(), Gate.locked);
    });
  });
}

ScaffoldMessengerState undoMessengerOf(WidgetTester tester) =>
    ScaffoldMessenger.of(tester.element(find.byType(Navigator).first));

/// A ledger that will not go.
base class _Opening extends Opening {
  int erased = 0;

  @override
  Future<StoreOpening> build() => Completer<StoreOpening>().future;

  @override
  Future<void> erase() async {
    erased++;
    throw const NotErased();
  }
}
