import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/moving/moving_desk.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/backup/backup_words.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/lock/who_is_there.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/moving/moving_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// What came in from the other app, and the way back.
class MovingDone extends ConsumerStatefulWidget {
  const new(this.record, {super.key});

  final MovingRecord record;

  @override
  ConsumerState<MovingDone> createState() => _MovingDoneState();
}

class _MovingDoneState extends ConsumerState<MovingDone> {
  bool _isWorking = false;
  String? _problem;

  Future<void> _undo() async {
    final texts = context.texts;
    final isAgreed = await confirm(
      context,
      title: texts.movingUndoAsk,
      body: widget.record.isClean
          ? texts.movingUndoCleanBody
          : texts.movingUndoBody,
      action: texts.movingUndo,
    );
    if (!isAgreed || !mounted || _isWorking) return;
    if (!await isKnown(context, ref) || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    setState(() {
      _isWorking = true;
      _problem = null;
    });
    try {
      final undone = await ref
          .read(storeProvider)
          .moving
          .undo(widget.record.id, ref.read(changeProvider)());
      final said = undone.hasLost ? texts.movingUndoneLost : texts.movingUndone;
      if (undone.accounts.isEmpty && undone.people.isEmpty) {
        messenger
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(said)));
      } else {
        tellOver(
          navigator,
          [
            said,
            if (undone.accounts.isNotEmpty)
              texts.movingKeptAccounts(undone.accounts.join(', ')),
            if (undone.people.isNotEmpty)
              texts.movingKeptPeople(undone.people.join(', ')),
          ].join('\n\n'),
        );
      }
    } on MovingHeld {
      _problem = texts.movingHeld;
      // What was not undone is told, whatever stopped it.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      _problem = texts.movingUndoFailed;
    }
    if (mounted) setState(() => _isWorking = false);
  }

  Future<void> _bringBack(Entry entry) async {
    final texts = context.texts;
    final messenger = ScaffoldMessenger.of(context);
    final isAgreed = await confirm(
      context,
      title: texts.movingBack,
      body: texts.movingBackBody,
      action: texts.movingBackDo,
    );
    if (!isAgreed || !mounted) return;
    final isDone = await tryToSave(
      context,
      () => ref
          .read(storeProvider)
          .moving
          .bringBack(entry.id!, ref.read(changeProvider)()),
    );
    ref.invalidate(movingTakenProvider(widget.record.id));
    if (!isDone) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(texts.movingBackDone)));
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final record = widget.record;
    final today = ref.watch(todayProvider);
    final taken = ref.watch(movingTakenProvider(record.id)).value ?? const [];
    return PopScope(
      canPop: !_isWorking,
      child: Scaffold(
        appBar: AppBar(
          // A way back that does nothing would only puzzle.
          automaticallyImplyLeading: !_isWorking,
          title: PageTitle(texts.movingTitle),
          actions: const [AmountsEye(), SizedBox(width: 8)],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: AbsorbPointer(
                  absorbing: _isWorking,
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 24),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Semantics(
                          header: true,
                          child: Headline(
                            record.isClean
                                ? texts.movingDoneClean
                                : texts.movingDone(record.created),
                          ),
                        ),
                      ),
                      for (final said in [
                        texts.movingDoneFrom(
                          record.fileName,
                          context.instant(record.at),
                        ),
                        if (record.isClean)
                          texts.movingAccountsMade(record.accounts)
                        else ...[
                          if (record.period case (:final first, :final last))
                            texts.movingDoneOf(
                              context.dayInside(first, today: today),
                              context.dayInside(last, today: today),
                            ),
                          texts.movingDoneNew(
                            record.accounts,
                            record.categories,
                          ),
                          if (record.matched > 0)
                            texts.movingDoneBoth(record.matched),
                          texts.movingDoneOut(record.leftOut),
                        ],
                        texts.movingDoneHelp,
                      ])
                        MovingNote(said),
                      if (taken.isNotEmpty) ...[
                        MovingHeading(texts.movingTaken),
                        MovingNote(texts.movingTakenHelp),
                        for (final one in taken)
                          EntryTile(
                            one,
                            onTap: () => unawaited(_bringBack(one)),
                          ),
                      ],
                      const SizedBox(height: 8),
                      MovingAction(
                        texts.movingUndo,
                        onPressed: _isWorking ? null : () => unawaited(_undo()),
                      ),
                      if (_problem case final problem?)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Trouble(problem, comesIntoView: true),
                        ),
                    ],
                  ),
                ),
              ),
              if (_isWorking) WorkProgress(sentence: texts.movingUndoing),
            ],
          ),
        ),
      ),
    );
  }
}
