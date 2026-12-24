import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:expense_manager/platform/secure_key_vault.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:store/store.dart';

/// Where the ledger lives. Android keeps it out of every backup, see
/// `res/xml/data_extraction_rules.xml`.
final ledgerFolderProvider = Provider<Future<Directory>>((ref) async {
  final support = await getApplicationSupportDirectory();
  return Directory('${support.path}/ledger');
});

final keyVaultProvider = Provider<KeyVault>((ref) => const SecureKeyVault());

/// The daily task says that it is not the app.
final openerProvider = Provider<Opener>((ref) => Opener.app);

/// The opening of the ledger (docs/spec/06-architecture.md §5.2). It is never
/// repeated on its own: the user asks for another try.
final openingProvider = AsyncNotifierProvider<Opening, StoreOpening>(
  Opening.new,
  retry: (_, _) => null,
);

final class Opening extends AsyncNotifier<StoreOpening> {
  @override
  Future<StoreOpening> build() async {
    final opening = await openStore(
      folder: await ref.watch(ledgerFolderProvider),
      vault: ref.watch(keyVaultProvider),
      newKey: _newKey,
      opener: ref.watch(openerProvider),
    );
    if (opening is StoreOpened) ref.onDispose(opening.store.close);
    return opening;
  }

  void tryAgain() => ref.invalidateSelf();

  /// Deletes everything, then starts as on the first day. Only behind a typed
  /// confirmation, and only when the ledger does not open.
  Future<void> startOver() async {
    if (state.value is! StoreNeedsRecovery) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await deleteLedger(await ref.read(ledgerFolderProvider));
      return await build();
    });
  }
}

Uint8List _newKey() {
  final random = Random.secure();
  return Uint8List.fromList([
    for (var i = 0; i < keyLength; i++) random.nextInt(256),
  ]);
}

/// The open ledger. Read only by what is shown once it is open.
final storeProvider = Provider<Store>((ref) {
  final opening = ref.watch(openingProvider).value;
  if (opening is StoreOpened) return opening.store;
  throw StateError('the ledger is not open'); // not shown: a mistake in code
});

/// What the first screen shows.
enum StartView {
  opening,
  ready,

  /// The phone was not unlocked since it started.
  locked,

  /// The ledger was written by a newer version.
  newer,
  keyAbsent,
  keyUnreadable,
  doesNotOpen,
  halfRestored,
  keyNotKept,

  /// Anything else, such as a phone with no space left.
  failed,
}

final startViewProvider = Provider<StartView>((ref) {
  final opening = ref.watch(openingProvider);
  if (opening.isLoading) return StartView.opening;
  if (opening.hasError) return StartView.failed;
  return switch (opening.requireValue) {
    StoreOpened() => StartView.ready,
    StoreNotReady() => StartView.locked,
    StoreIsNewer() => StartView.newer,
    StoreNeedsRecovery(:final reason) => switch (reason) {
      RecoveryReason.keyAbsent => StartView.keyAbsent,
      RecoveryReason.keyUnreadable => StartView.keyUnreadable,
      RecoveryReason.doesNotOpen => StartView.doesNotOpen,
      RecoveryReason.halfRestored => StartView.halfRestored,
      RecoveryReason.keyNotKept => StartView.keyNotKept,
    },
  };
});
