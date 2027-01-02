import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/backup_files.dart';
import 'package:expense_manager/platform/phone_reminders.dart';
import 'package:expense_manager/platform/receipt_pictures.dart';
import 'package:expense_manager/platform/secure_key_vault.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:store/store.dart';

/// Where the ledger lives. The phone keeps it out of every backup: on Android
/// `res/xml/data_extraction_rules.xml`, on iPhone `AppDelegate.swift`.
final ledgerFolderProvider = Provider<Future<Directory>>((ref) async {
  final support = await getApplicationSupportDirectory();
  return Directory('${support.path}/ledger');
});

final keyVaultProvider = Provider<KeyVault>((ref) => const SecureKeyVault());

final secretsProvider = Provider<Secrets>((ref) => const SecureSecrets());

/// The daily task says that it is not the app.
final openerProvider = Provider<Opener>((ref) => Opener.app);

/// The opening of the ledger (docs/spec/06-architecture.md §5.2). It is never
/// repeated on its own: the user asks for another try.
final openingProvider = AsyncNotifierProvider<Opening, StoreOpening>(
  Opening.new,
  retry: (_, _) => null,
);

/// How a new start ended, whether the new ledger opens or not.
enum StartedOver {
  done,

  /// The phone refused, and the ledger is still there, or a part of it.
  notErased,

  /// What was to be put in the new ledger is not there.
  notFilled,
}

/// The phone holds on to something that was to be erased.
final class NotErased implements Exception {
  const new();

  @override
  String toString() => 'Not erased'; // not shown: a log
}

/// All was erased as asked, and the new ledger does not open. The old one is
/// no more: nobody may say that it was not changed.
final class ErasedAndNotOpen implements Exception {
  const new();

  @override
  String toString() => 'Erased, not open'; // not shown: a log
}

/// What was made before amounts were asked for (`ENG-035`) is asked about from
/// the first start of a version that asks.
Future<void> askFromNow(Store store, DateTime Function() clock) async {
  try {
    await store.series.askFrom(dayOf(clock()));
  } on Exception catch (_) {
    // A full phone. The ledger opens all the same: nothing of them is asked
    // until a start can say since when.
  }
}

base class Opening extends AsyncNotifier<StoreOpening> {
  @override
  Future<StoreOpening> build() async {
    final folder = await ref.watch(ledgerFolderProvider);
    final opener = ref.watch(openerProvider);
    final vault = ref.watch(keyVaultProvider);
    if (opener == .app && isErasing(folder)) {
      ref.read(photoWaitingProvider.notifier).forget();
      // Before the ledger: killed in between, the next start does both again.
      final secrets = ref.read(secretsProvider);
      for (final secret in Secret.values) {
        if (!await secrets.forget(secret)) throw const NotErased();
      }
      try {
        await ref.read(backupFilesProvider).forget();
        // The phone keeps the words of those that wait, and shows them.
        await ref.read(phoneRemindersProvider).dropAll();
      } on Exception {
        throw const NotErased();
      }
    } else if (opener == .app) {
      // Whatever becomes of the opening: a copy takes room too.
      unawaited(_tidy());
    }
    final StoreOpening opening;
    try {
      opening = await openStore(
        folder: folder,
        vault: vault,
        newKey: _newKey,
        opener: opener,
      );
    } on Exception {
      if (isErasing(folder)) throw const NotErased();
      if (isErased(folder)) throw const ErasedAndNotOpen();
      rethrow;
    }
    if (opening case StoreNeedsRecovery(reason: .keyNotKept)
        when isErased(folder)) {
      throw const ErasedAndNotOpen();
    }
    if (opening case StoreOpened(:final store)) {
      ref.onDispose(store.close);
      await askFromNow(store, ref.read(clockProvider));
    }
    return opening;
  }

  /// The camera wrote in the same folder: what it left is read first.
  Future<void> _tidy() async {
    final files = ref.read(backupFilesProvider);
    if (await ref.read(photoWaitingProvider.notifier).find()) {
      await files.tidy();
    }
  }

  void tryAgain() => ref.invalidateSelf();

  /// Opens the ledger anew, once another was put in its place: nothing that was
  /// read before holds any more. The open one is closed first, which can take a
  /// while, or it would stand in the way of the new one. Ends once that one is
  /// open, or is known not to open: the first screen says so.
  Future<void> readAgain() async {
    final opening = state.value;
    state = const AsyncLoading();
    try {
      if (opening is StoreOpened) await opening.store.close();
      // The next opening says whether it stands in the way.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {}
    ref.invalidateSelf();
    await future.then<void>((_) {}, onError: (_, _) {});
  }

  /// Erases all that this phone holds of the user, then starts as on the first
  /// day. Only behind a typed confirmation. When something does not go, the
  /// first screen says that it did not open, and each new try goes on from
  /// there: the ledger never opens again. Throws when it could not begin, and
  /// then all is as it was.
  Future<void> erase() async {
    await beginErasing(await ref.read(ledgerFolderProvider));
    await readAgain();
  }

  /// Deletes everything, then starts as on the first day. Only behind a typed
  /// confirmation, and only when the ledger does not open. What [fill] puts in
  /// the new ledger is there before anything is shown of it.
  Future<StartedOver> startOver({Future<void> Function(Store)? fill}) async {
    if (state.value is! StoreNeedsRecovery) return StartedOver.notErased;
    state = const AsyncLoading();
    var end = StartedOver.notErased;
    state = await AsyncValue.guard(() async {
      final folder = await ref.read(ledgerFolderProvider);
      try {
        await deleteLedger(folder);
      } on FileSystemException {
        if (isErased(folder)) throw const NotErased();
        rethrow;
      }
      ref.read(photoWaitingProvider.notifier).forget();
      try {
        await ref.read(phoneRemindersProvider).dropAll();
      } on Exception {
        // The new ledger knows none of them: it drops them once it is open.
      }
      end = fill == null ? StartedOver.done : StartedOver.notFilled;
      final opening = await build();
      if (opening is StoreOpened && fill != null) {
        try {
          await fill(opening.store);
          end = StartedOver.done;
          // The new ledger is whole, and empty: it opens all the same.
          // ignore: avoid_catches_without_on_clauses
        } catch (_) {}
      }
      return opening;
    });
    return end;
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

  /// What was to be erased is not all gone.
  notErased,

  /// All was erased, and the new ledger does not open.
  startedOver,

  /// Anything else, such as a phone with no space left.
  failed,
}

final startViewProvider = Provider<StartView>((ref) {
  final opening = ref.watch(openingProvider);
  if (opening.isLoading) return StartView.opening;
  if (opening.hasError) {
    return switch (opening.error) {
      NotErased() => StartView.notErased,
      ErasedAndNotOpen() => StartView.startedOver,
      _ => StartView.failed,
    };
  }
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
