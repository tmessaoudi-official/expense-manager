import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Which loans were gifts (`LED-020` acceptance 7).
class LoanGiftsForm extends ConsumerStatefulWidget {
  const new(this.loans, {super.key});

  final LoansOf loans;

  @override
  ConsumerState<LoanGiftsForm> createState() => _LoanGiftsFormState();
}

class _LoanGiftsFormState extends ConsumerState<LoanGiftsForm> with SavingForm {
  LoanTrail get _trail => widget.loans.trail;

  /// The only one there is needs no second touch.
  late final Set<String> _chosen = {
    if (_trail.gifts case [final only]) only.id,
  };

  Future<void> _save() async {
    final texts = context.texts;
    final messenger = undoMessenger(context);
    final (store, change) = (ref.read(storeProvider), ref.read(changeProvider));
    final LoansOf(:personId, :currency) = widget.loans;
    final ids = {..._chosen};
    var evenReconciled = false;
    var before = const <Payment>[];
    final isDone = await saveAndClose(
      () async => before = await store.loans.makeGifts(
        personId,
        currency,
        ids,
        change(),
        evenReconciled: evenReconciled,
      ),
      asks: () async {
        final agreed = await agreeToChange(context, store.entries, [...ids]);
        evenReconciled = agreed.evenReconciled;
        return agreed.isGiven;
      },
    );
    if (!isDone) return;
    offerUndo(
      messenger,
      texts,
      entryIds: ids,
      done: (_) => texts.loanGiftDone(ids.length),
      onUndo: () =>
          store.entries.save(before, change(), evenReconciled: evenReconciled),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final canSave = _trail.canBeGifts(_chosen);
    final months = {
      for (final move in _trail.gifts)
        if (_chosen.contains(move.id)) Month.of(move.day),
    };
    return guarded(
      Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: PageTitle(texts.loanWasGift),
          actions: const [AmountsEye(), SizedBox(width: 8)],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: FormTitle(texts.loanGiftAsk),
                    ),
                    for (final move in _trail.gifts.reversed)
                      CheckboxListTile(
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _chosen.contains(move.id),
                        title: Text(context.money(move.amount)),
                        subtitle: Text(
                          [
                            context.dayInside(move.day, today: today),
                            ?widget.loans.notes[move.id],
                          ].join(' · '),
                        ),
                        onChanged: (isOn) => touch(
                          () => isOn ?? false
                              ? _chosen.add(move.id)
                              : _chosen.remove(move.id),
                        ),
                      ),
                    if (_chosen.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            canSave
                                ? texts.loanGiftMonths(
                                    _chosen.length,
                                    [
                                      for (final month in months)
                                        context.monthInside(month),
                                    ].join(', '),
                                  )
                                : texts.loanGiftMany,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SaveBar(
                label: _chosen.isEmpty ? texts.gapLoan : null,
                onSave: canSave && !isSaving ? _save : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
