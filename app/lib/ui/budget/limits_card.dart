import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/budgets.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/budget/budget_screen.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/budget/limit_view.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// At the top of the first page: the limits that are over, or that will run out
/// early (`BUD-010`). Nothing when all goes well.
class LimitsCard extends ConsumerWidget {
  const new({super.key});

  static const _most = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final isWithout = ref.watch<bool>(budgetsLeaveOccasionalOutProvider);
    final budget = ref
        .watch(
          budgetProvider((
            on: today,
            isWithoutOccasional: isWithout,
            into: null,
          )),
        )
        .value;
    final short = [
      for (final line in budget?.lines ?? const <BudgetLine>[])
        if (line.state.pace.state case PaceState.over || PaceState.runsOut)
          line,
    ]..sort((a, b) => byShareLeft(a.state, b.state));
    if (short.isEmpty) return const SizedBox.shrink();
    final others = short.length - _most;
    return Card.filled(
      margin: const EdgeInsets.only(bottom: 16),
      color: theme.colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      semanticContainer: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Semantics(
              header: true,
              child: WholeWords(
                texts.homeLimits,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          for (final line in short.take(_most))
            _tile(context, ref, line, today, isWithout: isWithout),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: TextButton(
                onPressed: () => openPage(context, const BudgetScreen()),
                child: Text(
                  others > 0 ? texts.budgetsOthers(others) : texts.budgetSee,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    WidgetRef ref,
    BudgetLine line,
    Day today, {
    required bool isWithout,
  }) {
    final BudgetLine(:key, :state) = line;
    final look = paceLook(context, state.pace.state);
    return LedgerTile(
      leading: Icon(look.icon, color: look.colour),
      leadingWidth: 24,
      title: categoryOf(ref, key.categoryId)?.nameIn(context.language) ?? '',
      subtitle: [
        // The same category can have a limit of the month too.
        if (key.span == LimitSpan.year) '${state.period.first.year}',
        if (state.remaining.isNegative)
          context.texts.limitIsOver(context.money(state.remaining.abs()))
        else
          ?context.paceOf(line, today: today),
      ].join(' · '),
      onTap: () => unawaited(
        openPage(
          context,
          LimitScreen(line: key, on: null, isWithoutOccasional: isWithout),
        ),
      ),
    );
  }
}
