import 'dart:async';
import 'dart:typed_data';

import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/app.dart';
import 'package:expense_manager/ui/backup/backup_words.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/lock/who_is_there.dart';
import 'package:expense_manager/ui/start_over.dart';
import 'package:expense_manager/ui/tabs.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Lets the user pick a backup, then opens the page that puts it back. With
/// [isRecovery] there is no open ledger: what is on the phone is erased first.
Future<void> pickBackup(
  BuildContext context,
  WidgetRef ref, {
  bool isRecovery = false,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  String sentence;
  try {
    final file = await ref.read(backupsProvider).pick();
    if (file == null || !context.mounted) return;
    return await openPage(
      context,
      RestoreScreen(file: file, isRecovery: isRecovery),
    );
    // Every other failure of the phone's own dialog ends the same way.
    // ignore: avoid_catches_without_on_clauses
  } catch (error) {
    if (!context.mounted) return;
    sentence = context.backupProblem(error);
  }
  messenger
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(sentence)));
}

/// Opens a backup with its passphrase, says what is in it, and puts it in the
/// place of the ledger once the user agreed (`TRU-002` acceptance 3).
class RestoreScreen extends ConsumerStatefulWidget {
  const new({required this.file, required this.isRecovery, super.key});

  final Uint8List file;
  final bool isRecovery;

  @override
  ConsumerState<RestoreScreen> createState() => _RestoreScreenState();
}

enum _Work { opening, restoring }

class _RestoreScreenState extends ConsumerState<RestoreScreen> {
  final _passphrase = TextEditingController();
  _Work? _work;
  double? _done;
  String? _problem;
  OpenedBackup? _opened;

  /// How many entries there are on the phone. Null when nothing was ever
  /// written there: only then is there nothing to ask.
  int? _here;

  @override
  void dispose() {
    _passphrase.dispose();
    super.dispose();
  }

  /// Does one thing at a time, and says why it was not done.
  Future<void> _run(_Work work, Future<void> Function() what) async {
    if (_work != null) return;
    setState(() {
      _work = work;
      _done = null;
      _problem = null;
    });
    try {
      await what();
      // The phone, the file and the ledger can each refuse.
      // ignore: avoid_catches_without_on_clauses
    } catch (error) {
      if (mounted) _problem = context.backupProblem(error);
    }
    if (mounted) setState(() => _work = null);
  }

  Future<void> _open() => _run(_Work.opening, () async {
    int? here;
    if (!widget.isRecovery) {
      final backup = ref.read(storeProvider).backup;
      if (await backup.hasSomething()) here = await backup.entries();
    }
    final opened = await ref
        .read(backupsProvider)
        .open(
          widget.file,
          _passphrase.text,
          onProgress: (done) {
            if (mounted) setState(() => _done = done);
          },
        );
    if (!mounted) return;
    setState(() {
      _here = here;
      _opened = opened;
    });
  });

  Future<void> _restore(OpenedBackup opened) async {
    final here = _here;
    final isAgreed = widget.isRecovery
        ? await agreeToErase(context)
        : here == null ||
              await confirm(
                context,
                title: context.texts.restoreAsk,
                body: context.texts.restoreReplaces(here),
                action: context.texts.restoreReplace,
              );
    if (!isAgreed || !mounted) return;
    // Its passphrase opens the lock from then on.
    if (!widget.isRecovery && !await isKnown(context, ref)) return;
    if (!mounted) return;
    // Read now: this page is gone when they are needed.
    final (opening, backups, news, router) = (
      ref.read(openingProvider.notifier),
      ref.read(backupsProvider),
      ref.read(restoreNewsProvider.notifier),
      ref.read(routerProvider),
    );
    final navigator = Navigator.of(context);
    final app = ProviderScope.containerOf(context, listen: false);
    await _run(_Work.restoring, () async {
      if (widget.isRecovery) {
        final end = await opening.startOver(
          fill: (store) => backups.restore(store, opened),
        );
        switch (end) {
          case StartedOver.done:
            news.tell(BackupCameBack(opened.entries));
          case StartedOver.notFilled:
            news.tell(const BackupDidNotComeBack());
          case StartedOver.notErased:
            // The first page says that nothing changed.
            break;
        }
      } else {
        await backups.restore(ref.read(storeProvider), opened);
        news.tell(BackupCameBack(opened.entries));
        router.go(AppTab.home.path);
        await opening.readAgain();
        // Other days are missing now, for the same currencies perhaps.
        if (app.read(startViewProvider) == StartView.ready) {
          app.read(rateRefresherProvider).refresh().ignore();
        }
      }
      if (mounted) navigator.popUntil((route) => route.isFirst);
    });
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final opened = _opened;
    final isWorking = _work != null;
    return PopScope(
      canPop: !isWorking,
      child: Scaffold(
        appBar: AppBar(
          // A way back that does nothing would only puzzle.
          automaticallyImplyLeading: !isWorking,
          title: PageTitle(texts.restoreTitle),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                // All of it is built, so that the page can move to its end.
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (opened == null)
                        PassphraseField(
                          label: texts.restorePassphrase,
                          controller: _passphrase,
                          isEnabled: !isWorking,
                          onChanged: () => setState(() => _problem = null),
                          onDone: () {
                            if (_passphrase.text.isNotEmpty) unawaited(_open());
                          },
                        )
                      else ...[
                        Icon(
                          Icons.settings_backup_restore,
                          size: 40,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 16),
                        Semantics(
                          liveRegion: true,
                          child: Text(switch (opened.backup.madeAt) {
                            final at? => texts.restoreFound(
                              context.instant(at),
                              opened.entries,
                            ),
                            null => texts.restoreFoundUndated(opened.entries),
                          }, style: Theme.of(context).textTheme.bodyLarge),
                        ),
                        if (widget.isRecovery) ...[
                          const SizedBox(height: 12),
                          Text(texts.restoreErases),
                        ] else if (_here case final here?) ...[
                          const SizedBox(height: 12),
                          Text(texts.restoreReplaces(here)),
                        ],
                      ],
                      if (_problem case final problem?)
                        Trouble(problem, comesIntoView: true),
                    ],
                  ),
                ),
              ),
              if (isWorking)
                WorkProgress(
                  sentence: _work == _Work.opening
                      ? texts.restoreOpening
                      : texts.restoreWorking,
                  done: _done,
                )
              else if (opened == null)
                SaveBar(
                  label: texts.restoreOpen,
                  onSave: _passphrase.text.isEmpty
                      ? null
                      : () => unawaited(_open()),
                )
              else
                SaveBar(
                  label: texts.restoreDo,
                  onSave: () => unawaited(_restore(opened)),
                ),
            ],
          ),
        ),
      ),
    );
    // Its passphrase will be one that opens a forgotten lock.
  }
}
