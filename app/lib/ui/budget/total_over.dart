import 'package:engines/engines.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:material_ui/material_ui.dart';

/// What is over the limits of a period, for each currency, and what is left in
/// the others beside it (`BUD-010` acceptance 2). Nothing where none is over.
class TotalOver extends StatelessWidget {
  const new(this.totals, {super.key});

  final List<OverLimits> totals;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (:over, :left) in totals)
          if (!over.isZero)
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 20,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          WholeWords(
                            texts.budgetTotalOver(context.money(over)),
                            style: theme.textTheme.titleMedium,
                          ),
                          if (!left.isZero)
                            WholeWords(
                              texts.budgetTotalLeft(context.money(left)),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
