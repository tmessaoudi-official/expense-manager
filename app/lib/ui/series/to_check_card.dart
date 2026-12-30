import 'dart:async';

import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/passed.dart';
import 'package:expense_manager/ledger/to_check.dart';
import 'package:expense_manager/ui/accounts/passed.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:expense_manager/ui/series/upcoming_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The amounts that are asked for, on the first page until they are answered
/// (`OBL-009` acceptance 3), after the money whose last day has passed
/// (`LED-015` acceptance 9).
class ToCheckCard extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ToCheckCard> createState() => _ToCheckCardState();
}

class _ToCheckCardState extends ConsumerState<ToCheckCard> {
  static const _few = 3;

  bool _showsAll = false;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final all = <Widget>[
      for (final one in ref.watch(passedProvider))
        PassedTile(
          one,
          withAccount: true,
          key: ValueKey('${one.of.account.id}/${one.left.on}'),
        ),
      for (final one in ref.watch(askedProvider))
        ToCheckTile(one, key: ValueKey(_keyOf(one))),
    ];
    if (all.isEmpty) return const SizedBox.shrink();
    final shown = _showsAll ? all : all.take(_few).toList();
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
                texts.toCheckTitle,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          ...shown,
          if (shown.length < all.length)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: TextButton(
                  onPressed: () => setState(() => _showsAll = true),
                  child: Text(texts.missedOthers(all.length - shown.length)),
                ),
              ),
            )
          else
            const SizedBox(height: 8),
        ],
      ),
    );
  }

  static String _keyOf(Asked one) => keyOf((of: one.of, date: one.check.date));
}

/// One amount that is asked for. A touch opens the answers.
class ToCheckTile extends ConsumerWidget {
  const new(this.asked, {super.key});

  final Asked asked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final (:of, :check) = asked;
    final price = check.date.price;
    return LedgerTile(
      leading: pictureOfSeries(
        of,
        ref.watch(categoriesProvider).value ?? const [],
      ),
      title: context.seriesName(
        of,
        ref.watch(accountsProvider).value ?? const [],
      ),
      subtitle: [
        context.day(check.date.day, today: ref.watch(todayProvider)),
        if (check.maybe != null)
          texts.checkMaybe
        else if (check.estimate == null)
          texts.horizonNotCounted,
      ].join(' · '),
      money: of.isIncome ? price : -price,
      withSign: of.isIncome,
      moneyColour: of.isIncome
          ? LookColour.green.on(Theme.of(context).brightness)
          : null,
      onTap: () => unawaited(
        openDate(context, ref, (of: of, date: check.date), withSeries: true),
      ),
    );
  }
}
