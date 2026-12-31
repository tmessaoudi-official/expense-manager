import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Under the amount of an expense that is written: what it leaves of the limit
/// that matters most (`BUD-009`). Nothing when it counts in none.
class LimitSaidView extends ConsumerWidget {
  const new(this.said, {super.key});

  final List<SaidLimit> said;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final first = said.firstOrNull;
    if (first == null) return const SizedBox.shrink();
    final texts = context.texts;
    final colors = Theme.of(context).colorScheme;
    final isOver = first.effect.isOver;
    final others = said.skip(1).where((one) => one.effect.isOver).length;
    final colour = isOver ? colors.error : colors.onSurfaceVariant;
    final style = TextStyle(color: colour);
    return Semantics(
      container: true,
      // Heard by itself only when it warns: the amount is said at each key.
      liveRegion: isOver,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isOver ? Icons.error_outline : Icons.speed,
              size: 20,
              color: colour,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WholeWords(
                    context.limitSaid(
                      first,
                      ref.watch(categoriesProvider).value ?? const [],
                      today: ref.watch(todayProvider),
                    ),
                    style: style,
                  ),
                  if (others > 0)
                    WholeWords(texts.limitsOver(others), style: style),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
