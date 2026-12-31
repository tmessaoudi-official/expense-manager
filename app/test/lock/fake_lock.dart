import 'dart:async';

import 'package:expense_manager/backup/backup_file.dart';
import 'package:expense_manager/backup/passphrase_mark.dart';
import 'package:expense_manager/lock/gate.dart';
import 'package:expense_manager/lock/lock_keeper.dart';
import 'package:expense_manager/platform/biometrics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';

import '../backup/fake_files.dart';
import '../phone.dart';

/// Stands for the sensor of a phone. It answers when the test says.
final class FakeBiometrics implements Biometrics {
  bool isKnown = false;

  /// How many times the phone asked, and how many times it was taken away.
  int asked = 0;
  int stopped = 0;
  Completer<Recognised>? _question;

  /// The phone does not ask any more: too many tries.
  bool isBlocked = false;

  /// Taking the question away does not answer it at once.
  bool isSlowToStop = false;

  bool get isUp => _question != null;

  /// A finger, or no.
  void answer({required bool isRight}) {
    final question = _question!;
    _question = null;
    question.complete(isRight ? .yes : .no);
  }

  @override
  Future<bool> isThere() async => isKnown;

  @override
  Future<Recognised> recognise(BiometricWords words) async {
    // As a phone does: the second question is refused, and the first one stays.
    if (isUp) return .no;
    if (isBlocked) return .notAsked;
    asked++;
    return await (_question = Completer()).future;
  }

  @override
  Future<void> stop() async {
    stopped++;
    if (isUp && !isSlowToStop) answer(isRight: false);
  }
}

/// The lock of a phone whose sensor and uptime are the test's.
final class TestLock {
  final biometrics = FakeBiometrics();
  Duration uptime = const Duration(hours: 5);

  late final LockKeeper keeper = LockKeeper(
    uptime: () => uptime,
    clock: testNow.toUtc,
    cost: cheap,
  );

  List<Override> get overrides => [
    biometricsProvider.overrideWithValue(biometrics),
    uptimeProvider.overrideWithValue(() => uptime),
    lockKeeperProvider.overrideWithValue(keeper),
  ];

  /// Puts a lock on the ledger, before the app starts.
  Future<void> Function(Store) on({
    String pin = '2580',
    bool usesFinger = false,
    String? passphrase,
    Future<void> Function(Store)? ledger,
  }) => (store) async {
    await ledger?.call(store);
    await keeper.switchOn(store, pin);
    await store.settings.writeAll({
      if (usesFinger) .lockBiometrics: '1',
      if (passphrase != null) ...{
        .lockPassphrase: PassphraseMark.of(
          await sharedKeyOf(passphrase, cost: cheap),
        ),
        .backupAt: DateTime(2026, 12, 12, 6, 12).toUtc().toIso8601String(),
      },
    }, now: testNow.toUtc());
  };

  /// The app is left for [time], through every state a phone goes by.
  Future<void> leave(WidgetTester tester, Duration time) async {
    // Nothing is drawn meanwhile: what is said late finds the same pages.
    go(tester, const [.inactive, .hidden, .paused]);
    uptime += time;
    go(tester, const [.hidden, .inactive, .resumed]);
    await tester.pump();
  }

  void go(WidgetTester tester, List<AppLifecycleState> states) =>
      states.forEach(tester.binding.handleAppLifecycleStateChanged);
}
