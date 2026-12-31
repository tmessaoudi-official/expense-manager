import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// A subscription whose use of a month is asked about. A `used` of null: the
/// user has not answered.
typedef AskedUse = ({Followed of, Used? used});

/// What the review of a week asks (`WTH-001`, `WTH-002`).
final class WeekReview {
  const new({
    required this.weekStart,
    required this.purchases,
    required this.month,
    required this.uses,
  });

  /// The first day of the week it is asked in.
  final Day weekStart;

  /// The largest first.
  final List<Purchase> purchases;

  /// The month that [uses] are about.
  final Month month;
  final List<AskedUse> uses;

  bool get isEmpty => purchases.isEmpty && uses.isEmpty;

  /// How many of them have no answer.
  int get left =>
      purchases.where((one) => one.judged == null).length +
      uses.where((one) => one.used == null).length;
}

/// The day that the user counts weeks from, 1 for Monday.
final Provider<int> firstWeekdayProvider = Provider.autoDispose<int>(
  (ref) => ref.watch(
    ownerProvider.select((read) => read.value?.weekStart ?? DateTime.monday),
  ),
);

/// The first day of the week that runs, as the user counts weeks.
final Provider<Day> weekStartProvider = Provider.autoDispose<Day>((ref) {
  final today = ref.watch(todayProvider);
  final first = ref.watch(firstWeekdayProvider);
  return today.addDays(-((today.weekday - first) % 7));
});

// The type of a provider is not exported.
// ignore: specify_nonobvious_property_types
final _purchasesProvider = StreamProvider.autoDispose<List<Purchase>>((ref) {
  final (:from, :to) = weekAsked(ref.watch(weekStartProvider));
  return ref.watch(storeProvider).ratings.watchPurchases(from, to);
}, retry: (_, _) => null);

/// What was said of the use of each subscription, by month.
// The type of a provider is not exported.
// ignore: specify_nonobvious_property_types
final usesProvider = StreamProvider.autoDispose<Map<String, Map<Month, Used>>>(
  (ref) => ref.watch(storeProvider).ratings.watchUses(),
  retry: (_, _) => null,
);

/// The months of which the user said how much they used [id].
Map<Month, Use> usesOf(Map<String, Map<Month, Used>> all, String id) => {
  for (final MapEntry(key: month, value: said) in (all[id] ?? const {}).entries)
    month: ?said.use,
};

/// Null when the user does not want it.
final Provider<AsyncValue<WeekReview?>> reviewProvider =
    Provider.autoDispose<AsyncValue<WeekReview?>>((ref) {
      if (ref.watch(quietKindsProvider).contains(InsightKind.review)) {
        return const AsyncData(null);
      }
      final weekStart = ref.watch(weekStartProvider);
      final purchases = ref.watch(_purchasesProvider);
      final uses = ref.watch(usesProvider);
      final series = ref.watch(seriesProvider);
      final categories = ref.watch(categoriesProvider);
      final parts = [purchases, uses, series, categories];
      for (final part in parts) {
        if (part.hasError) return AsyncError(part.error!, part.stackTrace!);
      }
      if (parts.any((part) => !part.hasValue)) return const AsyncLoading();
      // What settles a date of a series was decided once, and not that week.
      final ofSeries = {
        for (final of in series.requireValue)
          for (final date in of.dates) ?date.paidBy?.id,
      };
      final byId = {
        for (final one in purchases.requireValue)
          if (!ofSeries.contains(one.payment.id)) one.payment.id!: one,
      };
      final month = monthAsked(ref.watch(todayProvider));
      return AsyncData(
        WeekReview(
          weekStart: weekStart,
          purchases: [
            for (final one in worthAsking([
              for (final MapEntry(key: id, value: one) in byId.entries)
                (
                  id: id,
                  day: one.payment.day,
                  cost: one.cost ?? Money.zero(one.payment.amount.currency),
                  isAnswered: one.judged != null,
                ),
            ], weekStart: weekStart))
              byId[one.id]!,
          ],
          month: month,
          uses: [
            for (final of in series.requireValue)
              if (isUseAsked(of, categories.requireValue, month: month))
                (of: of, used: uses.requireValue[of.id]?[month]),
          ],
        ),
      );
    });

/// Whether the app asks how much [of] was used in [month] (`WTH-002`). Never
/// of what is fixed or essential (`GRD-008`).
bool isUseAsked(
  Followed of,
  List<Category> categories, {
  required Month month,
}) =>
    _isStillAsked(of, categories) &&
    !of.isAccountClosed &&
    didRun(
      month,
      terms: of.series.terms,
      recordedOn: of.recordedOn,
      endedOn: of.series.endedOn,
    );

/// What it cost in the [month] that is asked about, a year being twelve of
/// them.
Money costIn(Month month, Followed of) {
  final terms = of.series.termsOn(month.last);
  return overMonth(terms.priceOn(month.last), terms.recurrence);
}

/// Whether its category is a choice. One without a category is: the user calls
/// it a subscription, and not a bill.
bool isChoice(Followed of, List<Category> categories) => switch (categories
    .where((one) => one.id == of.facts.categoryId)
    .firstOrNull
    ?.nature) {
  null || .discretionary => true,
  .fixed || .essential => false,
};

/// The two months in a row in which [of] was not used (`ENG-036` rule 7).
({Month first, Month last})? unusedIn(
  Followed of,
  Map<String, Map<Month, Used>> uses,
  List<Category> categories, {
  required Day today,
}) => _isStillAsked(of, categories)
    ? unusedFor(usesOf(uses, of.id), asked: monthAsked(today))
    : null;

/// Whether the last thing that was said of it is that it is never used.
bool isLastNever(
  Followed of,
  Map<String, Map<Month, Used>> uses,
  List<Category> categories, {
  required Day today,
}) {
  if (!_isStillAsked(of, categories)) return false;
  final said = usesOf(uses, of.id);
  final asked = monthAsked(today);
  return (said[asked] ?? said[asked.previous])?.isNever ?? false;
}

bool _isStillAsked(Followed of, List<Category> categories) =>
    of.facts.kind == .subscription &&
    of.facts.isUseAsked &&
    of.terms.recurrence is! Once &&
    isChoice(of, categories);
