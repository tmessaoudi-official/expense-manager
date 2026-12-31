import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ui/foresight/safe_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

extension HorizonWords on BuildContext {
  /// The chart in one sentence: the lowest point, its day, the payment before
  /// it and the income after it (`FOR-002` acceptance 3).
  String horizonLow(WidgetRef ref, Horizon horizon) {
    final low = horizon.lowPoint;
    final amount = money(low.expected);
    final day = horizonDay(horizon, low.day);
    String? nameOf(PocketFlow? flow) {
      if (flow == null) return null;
      if (flow.entryId case final id?) {
        return _nameOfEntry(
          ref.watch(datedProvider(id)).value,
          ref.watch(categoriesProvider).value ?? const [],
        );
      }
      final all = ref.watch(seriesProvider).value ?? const <Followed>[];
      return switch (comingOf(flow, all)) {
        final coming? => seriesName(
          coming.of,
          ref.watch(accountsProvider).value ?? const [],
        ),
        null => null,
      };
    }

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

  /// Who is paid, or what for.
  String? _nameOfEntry(Entry? entry, List<Category> categories) =>
      switch (entry) {
        Payment(:final payee?) => payee,
        Payment(splits: [final only]) =>
          categories
              .where((one) => one.id == only.categoryId)
              .firstOrNull
              ?.nameIn(language),
        Transfer() => texts.kindTransfer,
        _ => null,
      };

  /// "on 4 Jan", or "today".
  String horizonDay(Horizon horizon, Day day) {
    final today = horizon.days.first.day;
    return day == today
        ? texts.horizonToday
        : texts.horizonOn(dayInside(day, today: today));
  }

  /// What is expected at the end of [of], in its range when it has one.
  String horizonExpected(HorizonDay of) => of.low == of.high
      ? texts.horizonExpected(money(of.expected))
      : texts.horizonExpectedBetween(
          money(of.expected),
          money(of.low),
          money(of.high),
        );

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
