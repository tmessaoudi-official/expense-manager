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

/// What a bill cost through time (`OBL-010`). Null once it is gone.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final billPricesProvider = StreamProvider.autoDispose
    .family<BillPrices?, String>(
      (ref, id) => ref
          .watch(storeProvider)
          .series
          .watchPrices(id, ref.watch(todayProvider)),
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
  /// Whether its dates are announced. What comes in never is.
  bool get isReminded => facts.isReminderOn && !isIncome;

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

  /// What it costs in a year, once the trial is over.
  Money get yearly => overYear(terms.price, terms.recurrence);

  /// Nothing is expected of it any more. An end that is still ahead leaves it
  /// as it is until then.
  bool get isOver => switch (endedOn) {
    final end? => end <= today && next == null,
    null => false,
  };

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
  const new(this.start, this.rows);

  /// Its first day, or null for what waits since before today.
  final Day? start;

  /// The oldest first.
  final List<Coming> rows;

  /// What goes out, one total for each currency (`OBL-006` acceptance 2). What
  /// only moves between two accounts is in none.
  List<Money> get toPay => _totals(isIncome: false);

  /// What comes in.
  List<Money> get toGet => _totals(isIncome: true);

  List<Money> _totals({required bool isIncome}) => _byCurrency([
    for (final (:of, :date) in rows)
      if (of.isIncome == isIncome && date.terms.toAccountId == null) date.price,
  ]);
}

/// One total for each currency, in the order they come.
List<Money> _byCurrency(Iterable<Money> amounts) {
  final totals = <String, Money>{};
  for (final amount in amounts) {
    totals.update(
      amount.currency.code,
      (total) => total + amount,
      ifAbsent: () => amount,
    );
  }
  return [...totals.values];
}

/// How many days [dueSoon] looks at, today being the first.
const soonDays = 7;

/// What is to be paid soon from one of the accounts [from] (`INS-010`), the
/// next one first. What comes in, or only moves, is not, nor an amount that is
/// to be checked: it has its own list.
List<Coming> dueSoon(
  List<Followed> all, {
  required Day today,
  required Set<String> from,
}) => [
  for (final week in weeksOf(
    all,
    today: today,
    weeks: 1,
    weekStart: today.weekday,
  ))
    for (final coming in week.rows)
      if (coming case (:final of, :final date)
          when of.isContract &&
              from.contains(date.terms.accountId) &&
              date.day >= today &&
              date.day < today.addDays(soonDays) &&
              !of.toCheck.any((one) => one.date.day == date.day))
        coming,
];

/// How many payments from one of the accounts [from] have not come, and were to
/// before today. What is asked for has its own list here too.
int lateFrom(
  List<Followed> all, {
  required Day today,
  required Set<String> from,
}) => [
  for (final of in all)
    if (of.isContract)
      for (final date in of.waiting)
        if (date.day < today &&
            from.contains(date.terms.accountId) &&
            !of.toCheck.any((one) => one.date.day == date.day))
          date,
].length;

/// What [rows] come to, one total for each currency.
List<Money> totalsOf(List<Coming> rows) =>
    _byCurrency(rows.map((row) => row.date.price));

/// What the subscriptions charged in one currency cost.
typedef SubscriptionTotal = ({int count, Money month, Money year});

/// Those that go on (`INS-009`): by currency, and the largest over a year
/// first among those of one currency.
List<Followed> subscriptionsOf(List<Followed> all) {
  final held = <String, List<(int, Followed)>>{};
  for (final (index, of) in all.indexed) {
    if (of.facts.kind != SeriesKind.subscription || of.next == null) continue;
    if (of.terms.recurrence is Once) continue;
    (held[of.terms.price.currency.code] ??= []).add((index, of));
  }
  return [
    for (final rows in [
      for (final code in held.keys.toList()..sort()) held[code]!,
    ])
      for (final (_, of)
          in rows..sort((a, b) {
            final bySize = b.$2.yearly.minor.compareTo(a.$2.yearly.minor);
            return bySize != 0 ? bySize : a.$1.compareTo(b.$1);
          }))
        of,
  ];
}

/// What [subscriptions] add up to in a month and in a year, one for each
/// currency they are charged in.
List<SubscriptionTotal> costOf(List<Followed> subscriptions) => [
  for (final year in _byCurrency(subscriptions.map((of) => of.yearly)))
    (
      count: subscriptions
          .where((of) => of.yearly.currency.code == year.currency.code)
          .length,
      // Of the whole, so that both figures say the same thing.
      month: overMonth(year, const Yearly(month: 1, day: 1)),
      year: year,
    ),
];

/// What is still to be paid until [weeks] weeks after this one, by week
/// (`OBL-006`). A week begins on [weekStart], 1 for Monday. What waits since
/// before [today] comes first.
List<ComingWeek> weeksOf(
  List<Followed> all, {
  required Day today,
  required int weeks,
  required int weekStart,
}) {
  Day startOf(Day day) => day.addDays(-((day.weekday - weekStart) % 7));
  final until = startOf(today).addDays(7 * (weeks + 1) - 1);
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
    (held[day < today ? null : startOf(day)] ??= []).add(row);
  }
  return [
    for (final MapEntry(key: start, value: rows) in held.entries)
      ComingWeek(start, rows),
  ];
}

/// What the entry [id] settled a date of. Null when it is of nothing.
Followed? seriesPaidBy(WidgetRef ref, String id) => ref
    .watch(seriesProvider)
    .value
    ?.where((of) => of.dates.any((date) => date.paidBy?.id == id))
    .firstOrNull;

/// Whether nobody can tell yet, or any more, what a payment settles.
bool isSeriesUnread(WidgetRef ref) => !ref.watch(seriesProvider).hasValue;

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

/// The first steps are not shown again (`SET-001`).
Future<void> putFirstStepsAway(
  SettingRepository settings, {
  required DateTime now,
}) => settings.write(.firstStepsPutAway, 'yes', now: now);
