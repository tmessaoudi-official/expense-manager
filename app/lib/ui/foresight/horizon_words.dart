import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ui/foresight/safe_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:flutter/widgets.dart';
import 'package:store/store.dart';

extension HorizonWords on BuildContext {
  /// The chart in one sentence: the lowest point, its day, the payment before
  /// it and the income after it (`FOR-002` acceptance 3).
  String horizonLow(
    Horizon horizon,
    List<Followed> all,
    List<AccountBalance> accounts,
  ) {
    final low = horizon.lowPoint;
    final amount = money(low.expected);
    final day = horizonDay(horizon, low.day);
    String? nameOf(PocketFlow? flow) => switch (flow) {
      final flow? => switch (comingOf(flow, all)) {
        final coming? => seriesName(coming.of, accounts),
        null => null,
      },
      null => null,
    };
    return switch ((nameOf(horizon.mainOut), nameOf(horizon.nextIncome))) {
      (final out?, final income?) => texts.horizonLowBetween(
        amount,
        day,
        out,
        income,
      ),
      (final out?, null) => texts.horizonLowAfter(amount, day, out),
      (null, final income?) => texts.horizonLowBefore(amount, day, income),
      (null, null) => texts.horizonLow(amount, day),
    };
  }

  /// "on 4 Jan", or "today".
  String horizonDay(Horizon horizon, Day day) {
    final today = horizon.days.first.day;
    return day == today
        ? texts.horizonToday
        : texts.horizonOn(dayInside(day, today: today));
  }

  /// What the range rests on, or how far the app is from having one.
  String horizonWeek(Week week) => switch (week) {
    UsualWeek(:final low, :final high, :final weeks) => texts.horizonRange(
      money(low),
      money(high),
      weeks,
    ),
    Learning(:final weeks, :final purchases) => texts.horizonLearning(
      weeks.clamp(0, Week.enoughWeeks),
      Week.enoughWeeks,
      purchases.clamp(0, Week.enoughPurchases),
      Week.enoughPurchases,
    ),
  };
}
