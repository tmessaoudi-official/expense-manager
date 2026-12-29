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

  String cycleName(BudgetCycle cycle) => cycle.isWeekly
      ? texts.budgetWeekly(weekday(cycle.startDay))
      : texts.budgetMonthly(cycle.startDay);

  /// Its name in the middle of a sentence, 1 for Monday.
  String weekday(int day) =>
      // The 5th of January 2026 is a Monday.
      DateFormat.EEEE(language).format(DateTime(2026, 1, 4 + day));
}

/// The category [id], even an archived one.
Category? categoryOf(WidgetRef ref, String? id) =>
    ref.watch(categoriesProvider).value?.where((it) => it.id == id).firstOrNull;
