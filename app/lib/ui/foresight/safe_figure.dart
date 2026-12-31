import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ui/foresight/safe_screen.dart';
import 'package:expense_manager/ui/foresight/safe_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// At the top of the card of a pocket: what can be spent until an income
/// (`FOR-001`). A touch opens how it was worked out.
class SafeFigure extends ConsumerWidget {
  const new({
    required this.ahead,
    required this.pocket,
    required this.notes,
    super.key,
  });

  /// Null when it could not be read: what the accounts hold is told alone.
  final PocketAhead? ahead;
  final Pocket pocket;

  /// What is to be known of the money of this pocket.
  final List<String> notes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final safe = ahead?.safe;
    final name = context.currencyName(pocket.currency);
    final words = theme.textTheme.bodyMedium;
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  safe == null
                      ? texts.pocketSpendable(name)
                      : texts.safeTitle(name),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              if (safe != null)
                Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            child: MoneyText(
              safe?.safe ?? pocket.spendable,
              style: theme.textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (safe == null)
            Text(texts.notRead, style: words)
          else ...[
            const SizedBox(height: 4),
            _State(safe),
            Text(
              context.safeWindow(
                safe,
                ref.watch(seriesProvider).value ?? const [],
                ref.watch(accountsProvider).value ?? const [],
              ),
              style: words,
            ),
            if (safe.state != SafeState.short) ...[
              Text(context.safeDay(safe), style: words),
              if (safe.isPaceLonger)
                Text(
                  texts.safeLasts(
                    context.dayInside(safe.paceLastDay, today: safe.today),
                  ),
                  style: words,
                ),
            ],
            if (safe.withoutRate.isNotEmpty)
              Text(texts.safeUnknown(safe.withoutRate.length), style: words),
            if (pocket.spendable != safe.safe)
              Text(
                texts.safeHeld(context.money(pocket.spendable)),
                style: words,
              ),
          ],
          for (final note in notes) Text(note, style: words),
        ],
      ),
    );
    if (safe == null) return Semantics(container: true, child: content);
    return Semantics(
      container: true,
      button: true,
      onTapHint: texts.safeSee,
      child: InkWell(
        onTap: () => openPage(context, SafeScreen(pocket.currency)),
        child: content,
      ),
    );
  }
}

/// In words, with a picture: never by a colour alone.
class _State extends StatelessWidget {
  const new(this.safe);

  final SafeToSpend safe;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final (icon, colour, text) = switch (safe.state) {
      .short when safe.missing.isZero => (
        Icons.warning_amber,
        theme.colorScheme.onSurface,
        texts.safeFromReserve(
          context.money(-safe.safe),
          context.money(safe.buffer),
        ),
      ),
      .short => (
        Icons.error_outline,
        theme.colorScheme.error,
        safe.buffer.isZero
            ? texts.safeShort(context.money(safe.missing))
            : texts.safeShortReserve(
                context.money(safe.missing),
                context.money(safe.buffer),
              ),
      ),
      .careful => (
        Icons.warning_amber,
        theme.colorScheme.onSurface,
        texts.safeCareful,
      ),
      .calm => (
        Icons.check,
        theme.colorScheme.onSurface,
        safe.withoutRate.isNotEmpty
            ? texts.safeCoveredKnown
            : safe.taken.isEmpty
            ? texts.safeNothing
            : texts.safeCovered,
      ),
    };
    final style = theme.textTheme.bodyLarge?.copyWith(color: colour);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: MediaQuery.textScalerOf(context).scale(20),
          color: colour,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: style)),
      ],
    );
  }
}
