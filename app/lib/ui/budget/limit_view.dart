import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Told apart from the colour of a limit that holds by people who see colours
/// otherwise. The words and the picture beside it say it too.
const _shortLight = Color(0xFFA84C06);
const _shortDark = Color(0xFFE0A458);

/// The picture and the colour of where a limit is going.
({IconData icon, Color colour}) paceLook(
  BuildContext context,
  PaceState? state,
) {
  final theme = Theme.of(context);
  return switch (state) {
    PaceState.over => (
      icon: Icons.error_outline,
      colour: theme.colorScheme.error,
    ),
    PaceState.runsOut => (
      icon: Icons.hourglass_bottom,
      colour: theme.brightness == Brightness.light ? _shortLight : _shortDark,
    ),
    _ => (icon: Icons.check_circle_outline, colour: theme.colorScheme.primary),
  };
}

/// One limit: what is left of it, its bar, and where it is going in words
/// (`BUD-003`).
class LimitView extends ConsumerWidget {
  const new(this.line, {this.onTap, super.key});

  final BudgetLine line;

  /// Null on the page of the limit itself, which has its name at the top.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final look = paceLook(context, line.state.pace.state);
    return _Figures(
      category: onTap == null ? null : categoryOf(ref, line.key.categoryId),
      limit: line.state.limit,
      spent: line.state.spent,
      available: line.state.available,
      colour: look.colour,
      icon: look.icon,
      pace: context.paceOf(line, today: today),
      notes: _notesIn(context, today),
      onTap: onTap,
    );
  }

  List<String> _notesIn(BuildContext context, Day today) {
    final texts = context.texts;
    final LineState(:period) = line.state;
    final next = period.last < today
        ? null
        : line.limits.all
              .where((one) => one.from > period.first)
              .where((one) => one.amount != line.state.limit)
              .firstOrNull;
    return [
      ..._behindIt(
        context,
        carried: line.state.carried,
        leftOut: line.state.leftOut,
        leftOutBefore: line.state.leftOutBefore,
        isEstimated: line.state.isEstimated,
        withoutRate: line.state.withoutRate,
      ),
      if (next != null)
        switch (next.amount) {
          final amount? => texts.budgetFrom(
            context.dayInside(next.from, today: today),
            context.money(amount),
          ),
          null => texts.budgetUntil(context.dayInside(next.from, today: today)),
        },
    ];
  }
}

/// A category over the currencies it has a limit in, seen in one (`BUD-005`).
class JointView extends ConsumerWidget {
  const new(this.line, {required this.limits, super.key});

  final JointLine line;

  /// The limits it is made of, each in its own currency. What is said of them
  /// is said of each: a rate that moves changes the state of no limit
  /// (`BUD-003` acceptance 2).
  final List<BudgetLine> limits;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final worst = [
      for (final state in [PaceState.over, PaceState.runsOut])
        for (final one in limits)
          if (one.state.pace.state == state) one,
    ];
    final look = paceLook(context, worst.firstOrNull?.state.pace.state);
    final only = limits.length == 1 ? limits.single : null;
    return _Figures(
      category: categoryOf(ref, line.categoryId),
      limit: line.limit,
      spent: line.spent,
      available: line.available,
      colour: look.colour,
      icon: look.icon,
      pace: only != null
          ? context.paceOf(only, today: today)
          : worst.isEmpty
          ? null
          : [
              for (final one in worst)
                context.texts.budgetIn(
                  context.currencyInside(one.key.currency),
                  context.paceOf(one, today: today)!,
                ),
            ].join('\n'),
      notes: _behindIt(
        context,
        carried: line.carried,
        leftOut: line.leftOut,
        leftOutBefore: line.leftOutBefore,
        isEstimated: line.isEstimated,
        withoutRate: line.withoutRate,
      ),
    );
  }
}

/// What the figures rest on, and what is in none of them. What the periods
/// before left, or took, is never a part of the limit (`BUD-004` acceptance 1).
List<String> _behindIt(
  BuildContext context, {
  required Money carried,
  required Money leftOut,
  required Money leftOutBefore,
  required bool isEstimated,
  required Set<String> withoutRate,
}) {
  final texts = context.texts;
  return [
    if (carried.isNegative)
      texts.budgetCarriedLess(context.money(carried.abs()))
    else if (!carried.isZero)
      texts.budgetCarried(context.money(carried)),
    if (!leftOutBefore.isZero)
      texts.budgetLeftOutBefore(context.money(leftOutBefore)),
    if (!leftOut.isZero) texts.monthLeftOut(context.money(leftOut)),
    if (isEstimated) texts.budgetEstimated,
    if (withoutRate.isNotEmpty) texts.holdsUnconverted(withoutRate.length),
  ];
}

/// What is left, over its bar and the figures it comes from.
class _Figures extends StatelessWidget {
  const new({
    required this.category,
    required this.limit,
    required this.spent,
    required this.available,
    required this.colour,
    required this.notes,
    this.icon,
    this.pace,
    this.onTap,
  });

  /// Null where its name is told already: what is left is then the title.
  final Category? category;
  final Money limit;
  final Money spent;
  final Money available;
  final Color colour;
  final IconData? icon;
  final String? pace;
  final List<String> notes;
  final VoidCallback? onTap;

  static const _steps = 500;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final (category, pace, onTap) = (this.category, this.pace, this.onTap);
    final remaining = available - spent;
    final name = category?.nameIn(context.language);
    final left = remaining.isNegative
        ? texts.budgetExceeded(context.money(remaining.abs()))
        : texts.budgetLeft(context.money(remaining));
    final figures = texts.budgetSpent(
      context.money(spent),
      context.money(limit),
    );
    final view = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (category != null) ...[
            LookBadge(
              icon: LookIcon.of(category.icon),
              colour: LookColour.of(category.colour),
            ),
            const SizedBox(width: 16),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (name != null)
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 16,
                    children: [
                      WholeWords(name, style: theme.textTheme.bodyLarge),
                      Text(left, style: theme.textTheme.titleMedium),
                    ],
                  )
                else
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(left, style: theme.textTheme.headlineMedium),
                  ),
                const SizedBox(height: 8),
                _Bar(
                  length: remaining.isNegative
                      ? _steps
                      : barOf(spent, available, steps: _steps),
                  steps: _steps,
                  colour: colour,
                ),
                const SizedBox(height: 8),
                Text(figures),
                if (pace != null)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, size: 18, color: colour),
                      const SizedBox(width: 6),
                      Expanded(child: WholeWords(pace)),
                    ],
                  ),
                for (final note in notes) WholeWords(note),
              ],
            ),
          ),
        ],
      ),
    );
    return Semantics(
      container: true,
      button: onTap != null,
      label: [?name, left, figures, ?pace, ...notes].join('. '),
      onTap: onTap,
      excludeSemantics: true,
      child: onTap == null
          ? view
          : Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onTap, child: view),
            ),
    );
  }
}

class _Bar extends StatelessWidget {
  const new({required this.length, required this.steps, required this.colour});

  final int length;
  final int steps;
  final Color colour;

  @override
  Widget build(BuildContext context) => Container(
    height: 8,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (length > 0)
          Expanded(
            flex: length,
            child: ColoredBox(color: colour),
          ),
        if (length < steps) Spacer(flex: steps - length),
      ],
    ),
  );
}
