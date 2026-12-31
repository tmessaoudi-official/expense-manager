import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/budgets.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/budget/budget_screen.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/budget/limit_view.dart';
import 'package:expense_manager/ui/budget/total_over.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// The last periods that are over, each with what went over and the limits that
/// held then (`BUD-010`).
class PastBudgetsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final isWithout = ref.watch<bool>(budgetsLeaveOccasionalOutProvider);
    final read = ref.watch(pastBudgetsProvider);
    // One row for each title and each limit: only those in view are built. A
    // period in which only a limit of the year ran has nothing to show.
    final rows = [
      for (final budget in read.value ?? const <Budget>[])
        if ([
              for (final line in budget.lines)
                if (line.key.span == LimitSpan.period) line,
            ]
            case final lines when lines.isNotEmpty) ...[
          (budget: budget, line: null),
          for (final line in lines) (budget: budget, line: line),
        ],
    ];
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.budgetPast),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: read.hasError
            ? Message(sentence: texts.notRead)
            : read.hasValue && rows.isEmpty
            ? Message(sentence: texts.budgetPastNone)
            : ListView.builder(
                padding: const EdgeInsets.only(bottom: 24),
                itemCount: rows.length,
                itemBuilder: (context, index) => switch (rows[index]) {
                  (:final budget, line: null) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FormTitle(
                          context.periodName(budget.period, today: today),
                        ),
                        if (budget.over.every((one) => one.over.isZero))
                          Text(
                            budget.lines.every(
                                  (one) =>
                                      one.key.span == LimitSpan.year ||
                                      one.state.withoutRate.isEmpty,
                                )
                                ? texts.budgetAllKept
                                : texts.budgetKeptKnown,
                          )
                        else
                          TotalOver(budget.over),
                      ],
                    ),
                  ),
                  (:final budget, :final line?) => LimitView(
                    line,
                    onTap: () => unawaited(
                      openPage(
                        context,
                        LimitScreen(
                          line: line.key,
                          on: budget.period.first,
                          isWithoutOccasional: isWithout,
                        ),
                      ),
                    ),
                  ),
                },
              ),
      ),
    );
  }
}
