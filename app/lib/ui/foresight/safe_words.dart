import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// The date of a series that [flow] is, with what it is a date of. Null for an
/// entry, and once the series is gone.
Coming? comingOf(PocketFlow flow, List<Followed> all) =>
    switch ((flow.date, all.where((one) => one.id == flow.seriesId))) {
      (final date?, final found) when found.isNotEmpty => (
        of: found.first,
        date: date,
      ),
      _ => null,
    };

extension SafeWords on BuildContext {
  /// Until when it has to last.
  String safeWindow(
    SafeToSpend safe,
    List<Followed> all,
    List<AccountBalance> accounts,
  ) {
    if (safe.isWholeHorizon) {
      return texts.safeWholeHorizon(dayInside(safe.lastDay, today: safe.today));
    }
    final income = safe.income;
    if (income == null) return texts.safeNoIncome(safe.days);
    final name = switch (comingOf(income, all)) {
      final coming? => seriesName(coming.of, accounts),
      null => texts.kindIncome,
    };
    return income.day == safe.today
        ? texts.safeUntilToday(name)
        : texts.safeUntil(dayInside(income.day, today: safe.today), name);
  }

  /// For each day, and what of it is left today once something was spent.
  String safeDay(SafeToSpend safe) => switch (safe.leftToday) {
    final left when left == safe.perDay => texts.safePerDay(money(left)),
    final left when left.isNegative => texts.safePerDayOver(
      money(safe.perDay),
      money(-left),
    ),
    final left => texts.safePerDayLeft(money(safe.perDay), money(left)),
  };
}
