import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/months.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The entries behind one figure of a month (`FOR-006` acceptance 3), under the
/// figure itself: what they add up to can be more, when a part was paid back.
class MonthEntriesScreen extends ConsumerWidget {
  const new({required this.title, required this.figure, super.key});

  final String title;

  /// As it was when it was touched.
  final MonthFigure figure;

  static Money? _moneyIn(MonthResult result, MonthFigure figure) =>
      switch (figure.side) {
        MonthSide.moneyIn => result.all.moneyIn,
        MonthSide.moneyOut =>
          (figure.isWithoutOccasional ? result.withoutOccasional : result.all)
              .moneyOut,
        MonthSide.occasional => result.occasional,
        MonthSide.unexplained => result.unexplained,
        MonthSide.paidFor => result.outFor(figure.personId),
        MonthSide.wentTo || MonthSide.cameFrom => [
          for (final moved
              in figure.side == MonthSide.wentTo
                  ? result.wentTo
                  : result.cameFrom)
            if (moved.other.code == figure.other?.code) moved.money,
        ].firstOrNull,
        MonthSide.unknown => null,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    // A page that is still open the day after counts that day too, as the
    // figure over it does.
    final figure = this.figure.upTo(ref.watch(todayProvider));
    final month = figure.month;
    final result = ref
        .watch(monthsProvider((first: month, last: month)))
        .value
        ?.results[(month, figure.currency.code)];
    final money = result == null ? null : _moneyIn(result, figure);
    final paidBack = switch (figure.side) {
      MonthSide.moneyOut => result?.paidBackIn(
        isWithoutOccasional: figure.isWithoutOccasional,
      ),
      MonthSide.occasional => result?.occasionalPaidBack,
      _ => null,
    };
    return Scaffold(
      appBar: AppBar(title: PageTitle(title), actions: const [AmountsEye()]),
      body: SafeArea(
        child: EntryListView(
          filter: EntryFilter(figure: figure),
          showsTotals: false,
          header: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.month(month)),
                if (money != null)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: MoneyText(
                      money,
                      withSign: figure.side == MonthSide.unexplained,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                if (result != null) ...[
                  // The entries below add up to more than the figure.
                  if (paidBack != null && !paidBack.isZero)
                    Text(texts.monthPaidBack(context.money(paidBack))),
                  if (figure.side == MonthSide.moneyOut) ...[
                    if (figure.isWithoutOccasional && result.hasOccasional)
                      Text(
                        texts.monthLeftOut(context.money(result.occasional)),
                      ),
                  ],
                  if (figure.side == MonthSide.moneyIn && !result.beyond.isZero)
                    Text(texts.monthBeyond),
                  if (figure.side == MonthSide.paidFor) Text(texts.paidForPart),
                  if (figure.side == MonthSide.unexplained)
                    Text(texts.correctionWhy),
                ],
              ],
            ),
          ),
          whenNoneFound: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(texts.monthNoEntry),
          ),
        ),
      ),
    );
  }
}
