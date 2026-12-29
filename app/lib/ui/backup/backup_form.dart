import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/backup/backup_words.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for the passphrase of a new backup, then where to keep the file
/// (`TRU-002`).
class BackupForm extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<BackupForm> createState() => _BackupFormState();
}

class _BackupFormState extends ConsumerState<BackupForm> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  bool _isWorking = false;
  double? _done;
  String? _problem;

  /// The file, once it is made. Only its place is missing then.
  SealedBackup? _sealed;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  /// Does one thing at a time, and says why it was not done.
  Future<void> _run(Future<void> Function() what) async {
    if (_isWorking) return;
    setState(() {
      _isWorking = true;
      _done = null;
      _problem = null;
    });
    try {
      await what();
    } on BackupBlocked catch (error) {
      if (mounted) _problem = context.backupProblem(error);
      // Every other failure ends the same way for the user.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      if (mounted) {
        _problem = _sealed == null
            ? context.texts.backupNotMade
            : context.texts.backupNotSaved;
      }
    }
    if (mounted) setState(() => _isWorking = false);
  }

  Future<void> _seal() => _run(() async {
    final sealed = await ref
        .read(backupsProvider)
        .seal(
          ref.read(storeProvider),
          _first.text,
          onProgress: (done) {
            if (mounted) setState(() => _done = done);
          },
        );
    if (mounted) setState(() => _sealed = sealed);
  });

  Future<void> _keep(SealedBackup sealed) => _run(() async {
    final messenger = undoMessenger(context);
    final navigator = Navigator.of(context);
    final isKept = await ref
        .read(backupsProvider)
        .keep(ref.read(storeProvider), sealed);
    if (!isKept || !mounted) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(context.texts.backupSaved)));
    navigator.pop();
  });

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final (first, second, sealed) = (_first.text, _second.text, _sealed);
    final strength = strengthOf(first);
    final missing = passphraseLength - first.runes.length;
    final isReady = strength != .tooShort && first == second;
    return PopScope(
      canPop: !_isWorking,
      child: Scaffold(
        appBar: AppBar(
          // A way back that does nothing would only puzzle.
          automaticallyImplyLeading: !_isWorking,
          title: PageTitle(texts.backupNow),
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
                      if (sealed != null) ...[
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 40,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 16),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            texts.backupReady(
                              context.fileSize(sealed.file.length),
                            ),
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(texts.backupReadyNext),
                      ] else ...[
                        Text(texts.passphraseHelp),
                        const SizedBox(height: 20),
                        PassphraseField(
                          label: texts.passphrase,
                          controller: _first,
                          isEnabled: !_isWorking,
                          onChanged: () => setState(() {}),
                        ),
                        if (first.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(switch (strength) {
                            PassphraseStrength.tooShort =>
                              texts.passphraseMissing(missing),
                            PassphraseStrength.weak => texts.passphraseWeak,
                            PassphraseStrength.good => texts.passphraseGood,
                            PassphraseStrength.strong => texts.passphraseStrong,
                          }),
                        ],
                        if (first != first.trimRight()) ...[
                          const SizedBox(height: 8),
                          Text(texts.passphraseSpace),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton(
                              onPressed: _isWorking
                                  ? null
                                  : () => setState(() {
                                      _first.text = first.trimRight();
                                      _second.text = second.trimRight();
                                    }),
                              child: Text(texts.passphraseSpaceOff),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        PassphraseField(
                          label: texts.passphraseAgain,
                          controller: _second,
                          isEnabled: !_isWorking,
                          onChanged: () => setState(() {}),
                          onDone: isReady && !_isWorking
                              ? () => unawaited(_seal())
                              : () {},
                        ),
                      ],
                      if (_problem case final problem?)
                        Trouble(problem, comesIntoView: true),
                    ],
                  ),
                ),
              ),
              if (_isWorking)
                WorkProgress(
                  sentence: sealed == null
                      ? texts.backupWorking
                      : texts.backupKeeping,
                  done: _done,
                )
              else if (sealed != null)
                SaveBar(
                  label: texts.backupWhere,
                  onSave: () => unawaited(_keep(sealed)),
                )
              else
                SaveBar(
                  label: strength == .tooShort
                      ? texts.passphraseTooShort
                      : first != second
                      ? texts.passphraseDiffers
                      : texts.backupPrepare,
                  onSave: isReady ? () => unawaited(_seal()) : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
