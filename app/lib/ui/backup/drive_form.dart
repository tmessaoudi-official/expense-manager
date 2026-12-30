import 'dart:async';

import 'package:expense_manager/backup/drive_backups.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/backup/drive_words.dart';
import 'package:expense_manager/ui/backup/new_passphrase.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/lock/who_is_there.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Asks for the passphrase of the backups that go to Drive, then sends the
/// first one.
class DriveForm extends ConsumerStatefulWidget {
  const new({required this.isAnother, super.key});

  /// Whether there was one before.
  final bool isAnother;

  @override
  ConsumerState<DriveForm> createState() => _DriveFormState();
}

class _DriveFormState extends ConsumerState<DriveForm> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  bool _isWorking = false;
  String? _problem;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  /// What was chosen stays. One who had nothing yet has just said that they
  /// want backups.
  DriveFrequency? get _frequency =>
      ref.read(driveSettingsProvider).frequency ??
      (widget.isAnother ? null : .day);

  Future<void> _start() async {
    final drive = ref.read(driveBackupsProvider);
    if (drive == null || _isWorking) return;
    setState(() {
      _isWorking = true;
      _problem = null;
    });
    final messenger = undoMessenger(context);
    final navigator = Navigator.of(context);
    final store = ref.read(storeProvider);
    final (frequency, texts) = (_frequency, context.texts);
    try {
      await drive.choosePassphrase(store, _first.text, frequency);
      ref.invalidate(driveKeyProvider);
      var said = texts.drivePassphraseKept;
      if (frequency?.days != null) {
        final run = await drive.send(store, asked: true);
        final trouble = await store.settings.read(SettingKey.driveTrouble);
        if (!mounted) return;
        said = context.driveRun(run, DriveTrouble.of(trouble));
      }
      if (!mounted) return;
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(said)));
      navigator.pop();
      return;
      // The phone and the ledger can each refuse.
      // ignore: avoid_catches_without_on_clauses
    } catch (error) {
      if (mounted) _problem = context.driveProblem(error);
    }
    if (mounted) setState(() => _isWorking = false);
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final missing = passphraseMissing(texts, _first.text, _second.text);
    final starts = !widget.isAnother && _frequency?.days != null;
    // Whoever chooses a passphrase could choose another PIN with it.
    return OnlyOnceKnown(
      isBusy: _isWorking,
      child: PopScope(
        canPop: !_isWorking,
        child: Scaffold(
          appBar: AppBar(
            // A way back that does nothing would only puzzle.
            automaticallyImplyLeading: !_isWorking,
            title: PageTitle(
              widget.isAnother
                  ? texts.driveOtherPassphrase
                  : texts.driveChoosePassphrase,
            ),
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
                        Text(texts.drivePassphraseHelp),
                        if (widget.isAnother) ...[
                          const SizedBox(height: 8),
                          Text(texts.drivePassphraseOld),
                        ],
                        const SizedBox(height: 20),
                        NewPassphrase(
                          first: _first,
                          second: _second,
                          isEnabled: !_isWorking,
                          onChanged: () => setState(() {}),
                          onDone: () => unawaited(_start()),
                        ),
                        if (_problem case final problem?)
                          Trouble(problem, comesIntoView: true),
                      ],
                    ),
                  ),
                ),
                if (_isWorking)
                  WorkProgress(sentence: texts.driveSending)
                else
                  SaveBar(
                    label: missing ?? (starts ? texts.driveStart : texts.save),
                    onSave: missing == null ? () => unawaited(_start()) : null,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
