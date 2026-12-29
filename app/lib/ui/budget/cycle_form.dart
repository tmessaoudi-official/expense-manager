import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show toBeginningOfSentenceCase;
import 'package:material_ui/material_ui.dart';

/// Opens the choice of the periods (`BUD-002`).
Future<void> openCycleForm(BuildContext context, BudgetCycle cycle) =>
    openPage(context, CycleForm(cycle), isForm: true);

class CycleForm extends ConsumerStatefulWidget {
  const new(this.cycle, {super.key});

  final BudgetCycle cycle;

  @override
  ConsumerState<CycleForm> createState() => _CycleFormState();
}

class _CycleFormState extends ConsumerState<CycleForm> with SavingForm {
  late BudgetCycle _cycle = widget.cycle;

  static BudgetCycle _of({required bool isWeekly, int startDay = 1}) => isWeekly
      ? BudgetCycle.weekly(startDay: startDay)
      : BudgetCycle.monthly(startDay: startDay);

  String _dayName(BuildContext context, int day) => _cycle.isWeekly
      ? toBeginningOfSentenceCase(context.weekday(day))
      : '$day';

  Future<void> _pickDay() async {
    final picked = await showSheet<int>(
      context,
      ListView(
        shrinkWrap: true,
        children: [
          for (var day = 1; day <= (_cycle.isWeekly ? 7 : 28); day++)
            Builder(
              builder: (context) => ListTile(
                title: Text(_dayName(context, day)),
                selected: day == _cycle.startDay,
                trailing: day == _cycle.startDay
                    ? const Icon(Icons.check)
                    : null,
                onTap: () => Navigator.of(context).pop(day),
              ),
            ),
        ],
      ),
    );
    if (picked == null) return;
    touch(() => _cycle = _of(isWeekly: _cycle.isWeekly, startDay: picked));
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return guarded(
      Scaffold(
        appBar: AppBar(title: PageTitle(texts.budgetPeriods)),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  children: [
                    Chips(
                      children: [
                        for (final (isWeekly, name) in [
                          (false, texts.everyMonth),
                          (true, texts.everyWeek),
                        ])
                          ChoiceChip(
                            showCheckmark: false,
                            label: ChipText(name),
                            selected: isWeekly == _cycle.isWeekly,
                            // The 25th is not a day of the week.
                            onSelected: (_) => touch(
                              () => _cycle = isWeekly == _cycle.isWeekly
                                  ? _cycle
                                  : _of(isWeekly: isWeekly),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(texts.budgetStartDay),
                      subtitle: Text(_dayName(context, _cycle.startDay)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _pickDay,
                    ),
                    Text(context.cycleName(_cycle)),
                  ],
                ),
              ),
              SaveBar(
                onSave: isSaving
                    ? null
                    : () => saveAndClose(
                        () => ref
                            .read(storeProvider)
                            .budgets
                            .chooseCycle(_cycle, ref.read(changeProvider)()),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
