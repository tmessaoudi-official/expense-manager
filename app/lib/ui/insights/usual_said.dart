import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Under the amount of an expense that is written: what is usually paid to that
/// payee, when it is much less (`INS-007`). A slip of the finger is seen before
/// it is saved. Nothing for a payee seen too few times,
/// and nothing of a day long gone (`GRD-016`).
class UsualSaidView extends ConsumerWidget {
  const new(this.entry, {super.key});

  /// Null while it cannot be saved, and when a part of it came back: what it
  /// cost in the end is not its amount.
  final Entry? entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entry = this.entry;
    if (entry is! Payment ||
        !entry.amount.isNegative ||
        entry.isOutOfUsual ||
        isHistory(entry.day, recordedOn: ref.watch(todayProvider)) ||
        ref.watch(quietKindsProvider).contains(InsightKind.unusual)) {
      return const SizedBox.shrink();
    }
    final name = foldName(entry.payee ?? '');
    final payee = name.isEmpty
        ? null
        : ref
              .watch(payeesProvider)
              .value
              ?.where((payee) => foldName(payee.name) == name)
              .firstOrNull;
    if (payee == null) return const SizedBox.shrink();
    final before = ref
        .watch(
          usualProvider((
            payeeId: payee.id,
            currency: entry.amount.currency.code,
            day: entry.day,
            without: entry.id,
          )),
        )
        .value;
    if (before == null) return const SizedBox.shrink();
    final (:usual, :occasional, charges: _) = before;
    if (usual is! Typical || !usual.isMuchMore(entry.amount.abs())) {
      return const SizedBox.shrink();
    }
    final colour = Theme.of(context).colorScheme.onSurfaceVariant;
    return Semantics(
      container: true,
      // Heard by itself: a slip of the finger is easy to miss without eyes.
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.trending_up, size: 20, color: colour),
            const SizedBox(width: 8),
            Expanded(
              child: WholeWords(
                [
                  context.texts.insightUsualHere(context.money(usual.median)),
                  if (occasional != null)
                    context.texts.monthLeftOut(context.money(occasional)),
                ].join('\n'),
                style: TextStyle(color: colour),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
