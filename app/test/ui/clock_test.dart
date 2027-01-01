import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:engines/engines.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

final class _Vault implements KeyVault {
  KeyReading _reading = const KeyAbsent();

  @override
  Future<KeyReading> read() async => _reading;

  @override
  Future<void> write(Uint8List key) async => _reading = KeyFound(key);
}

/// A phone is left open for days, and put away for hours.
void main() {
  late DateTime now;
  setUp(() => now = DateTime(2026, 12, 22, 23, 59));

  Future<Store> leaveOpen(WidgetTester tester, {Store? store}) => showApp(
    tester,
    ledger: store == null ? fillLedger : null,
    store: store,
    clock: () => now,
  );

  Future<void> comeBack(WidgetTester tester) async {
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  Future<void> expectNewDay(WidgetTester tester, Store store) async {
    // The coffee of the 22nd.
    expect(says('Aujourd’hui'), findsNothing);
    expect(says('Hier, mardi 22 décembre'), findsOneWidget);
    await add(tester);
    await type(tester, '9');
    await save(tester);
    expect((await entries(tester, store)).first.day, Day(2026, 12, 23));
  }

  testWidgets('the first of a month is written as people say it', (
    tester,
  ) async {
    await leaveOpen(tester);
    final context = tester.element(find.text('Opérations'));
    expect(
      [
        for (final day in [
          Day(2026, 11, 1),
          Day(2026, 11, 11),
          Day(2027, 1, 1),
        ])
          context.day(day, today: testDay),
      ],
      [
        'Dimanche 1er novembre',
        'Mercredi 11 novembre',
        'Vendredi 1er janvier 2027',
      ],
    );
  });

  testWidgets('a draft brought to a day stays on it after midnight', (
    tester,
  ) async {
    final store = await leaveOpen(tester);
    await add(tester);
    await type(tester, '9');
    await tapAndSettle(tester, find.byType(CloseButton));
    await tapAndSettle(tester, find.text('Opérations'));
    await tapAndSettle(tester, find.text('Calendrier'));
    await tapAndSettle(tester, find.text('22'));
    await findAndTap(tester, find.text('Ajouter une dépense ce jour-là'));
    now = DateTime(2026, 12, 23, 0, 1);
    await tester.pump(const Duration(minutes: 2));
    await save(tester);
    final all = await entries(tester, store);
    expect(
      [
        for (final one in all.whereType<Payment>())
          if (one.amount.minor == -900) one.day,
      ],
      [Day(2026, 12, 22)],
    );
  });

  testWidgets('at midnight, today becomes yesterday', (tester) async {
    final store = await leaveOpen(tester);
    await tapAndSettle(tester, find.text('Opérations'));
    expect(says('Aujourd’hui, mardi 22 décembre'), findsOneWidget);
    now = DateTime(2026, 12, 23);
    await tester.pump(const Duration(minutes: 1));
    await letLedgerWork(tester);
    await expectNewDay(tester, store);
  });

  // The clocks of a phone that sleeps stand still.
  testWidgets('the day is looked up again when the app comes back', (
    tester,
  ) async {
    final store = await leaveOpen(tester);
    await tapAndSettle(tester, find.text('Opérations'));
    now = DateTime(2026, 12, 23, 8);
    await comeBack(tester);
    await expectNewDay(tester, store);
  });

  testWidgets('what the background task wrote shows when the app comes back', (
    tester,
  ) async {
    late Directory folder;
    late Store store;
    late Store background;
    late String account;
    final vault = _Vault();
    Future<Store> open() async => (await openStore(
      folder: folder,
      vault: vault,
      newKey: () => Uint8List(keyLength),
    ) as StoreOpened).store;
    await tester.runAsync(() async {
      folder = await Directory.systemTemp.createTemp('clock');
      store = await open();
      await fillLedger(store);
      background = await open();
      final held = await background.accounts.watchBalances(testDay).first;
      account = held.first.account.id!;
    });

    /// A ledger in a file answers later than one in memory.
    Future<void> letFileWork() async {
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
    }

    /// How long it takes depends on the machine: 1 to 7 s were measured on a
    /// busy one.
    Future<void> letFileShow(String text) async {
      final watch = Stopwatch()..start();
      while (find.text(text).evaluate().isEmpty &&
          watch.elapsed.inSeconds < 30) {
        await letFileWork();
      }
      expect(find.text(text), findsOneWidget);
    }

    await leaveOpen(tester, store: store);
    await letFileWork();
    await tapAndSettle(tester, find.text('Opérations'));
    await letFileShow('Épicerie Barbès');
    final amount = Money(-60000, Currency.of('EUR'));
    // The first page behind may still read, and what it has begun goes on only
    // when something is drawn: here it can hold the file for longer than the
    // 5 s that the other one waits.
    Future<bool> save() async {
      Object? refused;
      var isOver = false;
      await tester.runAsync(() async {
        unawaited(
          background.entries
              .save([
                Payment(
                  accountId: account,
                  day: testDay,
                  amount: amount,
                  splits: [Split(amount: amount)],
                  payee: 'Loyer',
                ),
              ], testChange())
              .then<void>((_) {}, onError: (Object error) => refused = error)
              .whenComplete(() => isOver = true),
        );
      });
      while (!isOver) {
        await letFileWork();
      }
      expect(refused, anyOf(isNull, isA<StoreFailure>()));
      return refused == null;
    }

    var tries = 1;
    while (!await save()) {
      expect(tries++, lessThan(6));
    }
    await letFileWork();
    expect(find.text('Loyer'), findsNothing);
    await comeBack(tester);
    await letFileShow('Loyer');

    await tester.pumpWidget(const SizedBox.shrink());
    // The ledger closes once the timers of its streams have run, and only a
    // clock that moves runs them.
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() async {
      await store.close();
      await background.close();
      await folder.delete(recursive: true);
    });
  });
}
