import 'package:engines/engines.dart';
import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/moving/former_files.dart';
import 'package:expense_manager/moving/moving_draft.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// The history of another app that is here. Null when there is none.
final movingRecordProvider = StreamProvider<MovingRecord?>(
  (ref) => ref.watch(storeProvider).moving.watch(),
  retry: (_, _) => null,
);

/// What an import took out of the ledger and is still out.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final movingTakenProvider = FutureProvider.autoDispose
    .family<List<Entry>, String>(
      (ref, id) => ref.watch(storeProvider).moving.takenOut(id),
      retry: (_, _) => null,
    );

/// Whether a backup holds everything that is here. Without one, an import that
/// takes entries out does not start (`ENG-043`).
// The type of an automatically disposed provider is not exported.
// ignore: specify_nonobvious_property_types
final movingBackedUpProvider = FutureProvider.autoDispose<bool>((ref) async {
  final last = ref.watch(lastBackupProvider);
  // What is written since counts again.
  ref.watch(accountsProvider);
  if (last == null) return false;
  return !await ref
      .watch(storeProvider)
      .backup
      .changedSince(last.at, now: ref.watch(clockProvider)());
}, retry: (_, _) => null);

/// The file of the other app while the user looks at it. Its rows are never
/// written anywhere before the import; the answers are, so that a phone that
/// closed the app costs none of them.
final movingDeskProvider = NotifierProvider<MovingDesk, MovingDraft?>(
  MovingDesk.new,
);

class MovingDesk extends Notifier<MovingDraft?> {
  @override
  MovingDraft? build() {
    // Another ledger has other accounts.
    ref.watch(storeProvider);
    return null;
  }

  /// Lets the user pick the file. False when they closed the dialog. Throws
  /// what [FormerFiles.pick] does.
  Future<bool> pick(String language, {void Function()? onPicked}) async {
    final file = await ref.read(formerFilesProvider).pick(onPicked: onPicked);
    if (file == null) return false;
    final store = ref.read(storeProvider);
    final draft = await _draftOf(
      file,
      language,
      await store.settings.read(.movingAnswers),
    );
    // When it was first read is kept though the user says nothing of it.
    await change(draft);
    return true;
  }

  /// Sets the same file against what the ledger holds now.
  Future<void> renew(String language) async {
    final draft = state;
    if (draft == null) return;
    final now = await _draftOf(draft.file, language, draft.toAnswers());
    // The user said something while it was read.
    if (state == draft) state = now;
  }

  Future<MovingDraft> _draftOf(
    FormerFile file,
    String language,
    String? saved,
  ) async {
    final store = ref.read(storeProvider);
    final today = ref.read(todayProvider);
    return MovingDraft.of(
      file: file,
      today: today,
      now: ref.read(changeProvider)().at,
      ground: (
        accounts: await store.accounts.all(),
        categories: await store.categories.all(),
        series: await store.series.all(today),
        loans: await store.loans.all(today),
        known: await store.moving.knownAccounts(),
        people: await store.moving.knownPeople(),
        language: language,
      ),
      saved: saved,
    );
  }

  /// Shows what the user says at once, then keeps it.
  Future<void> change(MovingDraft draft) async {
    state = draft;
    await _keep(draft);
  }

  Future<void> _keep(MovingDraft draft) => ref
      .read(storeProvider)
      .settings
      .write(
        .movingAnswers,
        draft.toAnswers(),
        now: ref.read(changeProvider)().at,
      );

  /// The file was brought in. The answers stay: whoever undoes the import to
  /// change one of them would have to give all of them again.
  Future<void> finish() async {
    final draft = state;
    state = null;
    if (draft != null) await _keep(draft.written);
  }
}
