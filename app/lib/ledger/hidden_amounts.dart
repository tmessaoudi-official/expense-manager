import 'dart:async';

import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/screen_privacy.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// Whether the user wants no amount on the screen until they ask (`TRU-004`).
final hidesAmountsProvider = Provider<bool>(
  (ref) =>
      ref.watch(settingsProvider).value?[SettingKey.amountsHidden] == 'yes',
);

Future<void> hideAmounts(WidgetRef ref, {required bool isOn}) => ref
    .read(storeProvider)
    .settings
    .write(
      .amountsHidden,
      isOn ? 'yes' : 'no',
      now: ref.read(clockProvider)().toUtc(),
    );

/// Screenshots follow the choice, as far as the phone lets them.
final screenshotsProvider = Provider<void>((ref) {
  final isOn = ref.watch(hidesAmountsProvider);
  unawaited(ref.watch(screenPrivacyProvider).blockScreenshots(isOn: isOn));
});

final screenshotsAreProvider = FutureProvider<Screenshots>(
  (ref) => ref.watch(screenPrivacyProvider).screenshots,
);

final amountsShownProvider = NotifierProvider<AmountsShown, bool>(
  AmountsShown.new,
);

/// Whether the user asked to see the hidden amounts. Nobody has when the app
/// starts, nor once it was left.
final class AmountsShown extends Notifier<bool> {
  @override
  bool build() {
    // Switched on again, it begins again.
    ref.watch(hidesAmountsProvider);
    return false;
  }

  void toggle() => state = !state;

  void wasLeft() => state = false;
}
