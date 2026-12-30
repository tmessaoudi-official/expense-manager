import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// All that comes back, with each of its dates (`OBL-001`).
// The type of a provider is not exported.
// ignore: specify_nonobvious_property_types
final seriesProvider = StreamProvider.autoDispose<List<Followed>>(
  (ref) => ref.watch(storeProvider).series.watch(ref.watch(todayProvider)),
  retry: (_, _) => null,
);

/// One date of a series.
typedef OfSeries = ({String id, Day day});

/// The payments the user may mean for a date (`OBL-002` acceptance 2).
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final candidatesProvider = StreamProvider.autoDispose
    .family<List<Entry>, OfSeries>(
      (ref, of) => ref
          .watch(storeProvider)
          .series
          .watchCandidates(of.id, of.day, today: ref.watch(todayProvider)),
      retry: (_, _) => null,
    );

extension FollowedToday on Followed {
  /// The end of the trial that runs. Null when there is none.
  Day? get trialEnd => switch (series.termsOn(today).trialEndsOn) {
    final end? when end >= today => end,
    _ => null,
  };

  /// The prices agreed for after the next date, from which day on each.
  List<({Day from, Money price})> get laterPrices {
    final shown = terms;
    return [
      for (final one in series.terms)
        if (one.from > shown.from && one.price != shown.price)
          (from: one.anchor, price: one.price),
    ];
  }

  /// Something that can be cancelled.
  bool get isContract => switch (facts.kind) {
    .bill || .subscription => true,
    .income || .transfer => false,
  };
}

/// A date that is still to be paid, and what it is a date of.
typedef Coming = ({Followed of, DueDate date});

/// What is due in one week, or what waits since before today.
final class ComingWeek {
  const new(this.monday, this.rows);

  /// Null for what waits since before today.
  final Day? monday;

  /// The oldest first.
  final List<Coming> rows;

  /// What goes out, one total for each currency (`OBL-006` acceptance 2). What
  /// only moves between two accounts is in none.
  List<Money> get toPay => _totals(isIncome: false);

  /// What comes in.
  List<Money> get toGet => _totals(isIncome: true);

  List<Money> _totals({required bool isIncome}) {
    final totals = <String, Money>{};
    for (final (:of, :date) in rows) {
      if (of.isIncome != isIncome || date.terms.toAccountId != null) continue;
      final price = date.price;
      totals.update(
        price.currency.code,
        (total) => total + price,
        ifAbsent: () => price,
      );
    }
    return [...totals.values];
  }
}

/// What is still to be paid until [weeks] weeks after this one, by week
/// (`OBL-006`). What waits since before [today] comes first.
List<ComingWeek> weeksOf(
  List<Followed> all, {
  required Day today,
  required int weeks,
}) {
  Day mondayOf(Day day) => day.addDays(1 - day.weekday);
  final until = mondayOf(today).addDays(7 * (weeks + 1) - 1);
  final rows =
      [
        for (final (index, of) in all.indexed)
          for (final date in of.dates)
            if (date.isOpen && date.day <= until) (index, (of: of, date: date)),
      ]..sort((a, b) {
        final byDay = a.$2.date.day.compareTo(b.$2.date.day);
        return byDay != 0 ? byDay : a.$1.compareTo(b.$1);
      });
  final held = <Day?, List<Coming>>{};
  for (final (_, row) in rows) {
    final day = row.date.day;
    (held[day < today ? null : mondayOf(day)] ??= []).add(row);
  }
  return [
    for (final MapEntry(key: monday, value: rows) in held.entries)
      ComingWeek(monday, rows),
  ];
}

/// What the entry [id] settled a date of. Null when it is of nothing.
Followed? seriesPaidBy(WidgetRef ref, String id) => ref
    .watch(seriesProvider)
    .value
    ?.where((of) => of.dates.any((date) => date.paidBy?.id == id))
    .firstOrNull;

/// How often something comes back, as the form offers it (`OBL-001`
/// acceptance 1).
enum Schedule { once, week, twoWeeks, month, twoMonths, quarter, half, year }

/// Null for one that the form does not offer.
Schedule? scheduleOf(Recurrence recurrence) => switch (recurrence) {
  Once() => .once,
  Weekly(every: 1, weekdays: [_]) => .week,
  Weekly(every: 2, weekdays: [_]) => .twoWeeks,
  Monthly(every: 1) => .month,
  Monthly(every: 2) => .twoMonths,
  Monthly(every: 3) => .quarter,
  Monthly(every: 6) => .half,
  Yearly(every: 1) => .year,
  Weekly() || Monthly() || Yearly() => null,
};

/// [schedule] from [first] on. [isLastDay] is for those that count in months.
Recurrence recurrenceOf(
  Schedule schedule,
  Day first, {
  bool isLastDay = false,
}) {
  final day = isLastDay ? lastDayOfMonth : first.day;
  return switch (schedule) {
    .once => const Once(),
    .week => Weekly(weekdays: [first.weekday]),
    .twoWeeks => Weekly(weekdays: [first.weekday], every: 2),
    .month => Monthly(day: day),
    .twoMonths => Monthly(day: day, every: 2),
    .quarter => Monthly(day: day, every: 3),
    .half => Monthly(day: day, every: 6),
    .year => Yearly(month: first.month, day: first.day),
  };
}
