import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

extension BudgetWords on BuildContext {
  /// "Décembre 2026", or "Du 21 déc. au 27 déc." when it is not a month of the
  /// calendar.
  String periodName(Period period, {required Day today}) {
    final month = Month.of(period.first);
    return period == Period(month.first, month.last)
        ? this.month(month)
        : texts.budgetSpan(
            dayInside(period.first, today: today),
            dayInside(period.last, today: today),
          );
  }

  /// The same in the middle of a sentence, and "2026" for a limit of the year.
  String periodInside(Period period, LimitSpan span, {required Day today}) {
    final month = Month.of(period.first);
    return span == LimitSpan.year
        ? '${period.first.year}'
        : period == Period(month.first, month.last)
        ? monthInside(month)
        : texts.budgetSpanInside(
            dayInside(period.first, today: today),
            dayInside(period.last, today: today),
          );
  }

  /// "Restaurants, décembre 2026 : il restera 24,00 €", or what is over.
  String limitSaid(
    SaidLimit said,
    List<Category> categories, {
    required Day today,
  }) {
    final (:key, :effect) = said;
    final LineState(:period, :remaining) = effect.after;
    final name =
        categories
            .where((category) => category.id == key.categoryId)
            .firstOrNull
            ?.nameIn(language) ??
        '';
    return (effect.isOver ? texts.limitWillExceed : texts.limitWillLeave)(
      name,
      periodInside(period, key.span, today: today),
      money(remaining.abs()),
    );
  }

  /// The same for one that is over or will run out: by how much, or when.
  String shortSaid(BudgetLine line, {required Day today}) {
    final LineState(:period, :remaining) = line.state;
    return [
      // The same category can have a limit of the month too.
      if (line.key.span == LimitSpan.year) '${period.first.year}',
      if (remaining.isNegative)
        texts.limitIsOver(money(remaining.abs()))
      else
        ?paceOf(line, today: today),
    ].join(' · ');
  }

  /// Where a limit is going. Null while it is too early to say.
  String? paceOf(BudgetLine line, {required Day today}) {
    final LineState(:period, :pace) = line.state;
    return switch (pace.state) {
      null => null,
      PaceState.over => texts.budgetOver,
      PaceState.onTrack =>
        period.last < today ? texts.budgetKept : texts.budgetOnTrack,
      PaceState.runsOut => texts.budgetRunsOut(
        paceSpanOf(line),
        dayInside(pace.runsOutOn!, today: today),
      ),
    };
  }

  String cycleName(BudgetCycle cycle) => cycle.paydays != null
      ? texts.budgetPayday
      : cycle.isWeekly
      ? texts.budgetWeekly(weekday(cycle.startDay))
      : texts.budgetMonthly(cycle.startDay);

  /// The same in the middle of a sentence.
  String cycleInside(BudgetCycle cycle) {
    final name = cycleName(cycle);
    return '${name[0].toLowerCase()}${name.substring(1)}';
  }

  /// Its name in the middle of a sentence, 1 for Monday.
  String weekday(int day) =>
      // The 5th of January 2026 is a Monday.
      DateFormat.EEEE(language).format(DateTime(2026, 1, 4 + day));
}

/// Which words name the period of a pace.
String paceSpanOf(BudgetLine line) {
  final period = line.state.period;
  final month = Month.of(period.first);
  return switch (line.key.span) {
    LimitSpan.year => 'year', // not shown: a choice of the text
    _ when period == Period(month.first, month.last) =>
      'month', // not shown: a choice of the text
    _ when period.days == 7 => 'week', // not shown: a choice of the text
    _ => 'other', // not shown: a choice of the text
  };
}

/// The category [id], even an archived one.
Category? categoryOf(WidgetRef ref, String? id) =>
    ref.watch(categoriesProvider).value?.where((it) => it.id == id).firstOrNull;
