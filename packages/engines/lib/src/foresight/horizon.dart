import 'package:engines/src/foresight/pocket_flow.dart';
import 'package:engines/src/foresight/usual_week.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

enum HorizonState { clear, atRisk, shortfall }

/// The end of a day to come: what is expected, in its typical range.
typedef HorizonDay = ({Day day, Money expected, Money low, Money high});

/// What a pocket is expected to hold in the days to come (`ENG-010`).
final class Horizon {
  const new _({
    required this.days,
    required this.flows,
    required this.lowPoint,
    required this.state,
    required this.week,
    required this.usualUntilLow,
  });

  /// [flows] are those that are planned. With some that are only tried, it
  /// shows what they would change.
  factory of({
    required Money balance,
    required Money buffer,
    required Iterable<PocketFlow> flows,
    required Week week,
    required Day today,
    int ahead = daysShown,
  }) {
    final last = today.addDays(ahead);
    final shown = [
      for (final one in flows)
        if (one.day <= last)
          if (_isDue(one.kind) || one.day >= today && !one.isLate) one,
    ]..sort((a, b) => a.day.compareTo(b.day));
    final moved = List.filled(ahead + 1, Money.zero(balance.currency));
    for (final one in shown) {
      final amount = one.amount;
      if (amount == null) continue;
      // What is late is still to be paid: today, at the earliest.
      final at = one.day < today ? 0 : one.day.daysSince(today);
      moved[at] += switch (one.kind) {
        .out || .moveOut => -amount,
        .moveIn || .sureIncome || .toCheck => amount,
        .otherIncome => Money.zero(balance.currency),
      };
    }
    final days = <HorizonDay>[];
    var planned = balance;
    for (final (at, change) in moved.indexed) {
      planned += change;
      Money after(Money? week) =>
          week == null ? planned : planned - week.share(at, 7);
      final usual = week is UsualWeek ? week : null;
      days.add((
        day: today.addDays(at),
        expected: after(usual?.typical),
        low: after(usual?.high),
        high: after(usual?.low),
      ));
    }
    final lowPoint = days.reduce(
      (least, one) => one.expected < least.expected ? one : least,
    );
    return ._(
      days: days,
      flows: shown,
      lowPoint: lowPoint,
      week: week,
      usualUntilLow: week is UsualWeek
          ? week.typical.share(lowPoint.day.daysSince(today), 7)
          : Money.zero(balance.currency),
      state: lowPoint.expected.isNegative
          ? .shortfall
          : lowPoint.expected < buffer || days.any((one) => one.low.isNegative)
          ? .atRisk
          : .clear,
    );
  }

  static const daysShown = 45;

  /// What counts today when its day is over.
  static bool _isDue(FlowKind kind) => kind == .out || kind == .toCheck;

  /// Today first.
  final List<HorizonDay> days;

  /// All that is planned until the last day, with what is late, and the income
  /// that nobody counts on: it is not in the figures.
  final List<PocketFlow> flows;

  /// The day that is expected to hold the least, the first of them.
  final HorizonDay lowPoint;
  final HorizonState state;

  /// What the range rests on.
  final Week week;

  /// What is spent as usual until the low point.
  final Money usualUntilLow;

  /// The last day of the month that runs (`ENG-030` rule 1).
  HorizonDay get endOfMonth =>
      days.lastWhere((one) => one.day.month == days.first.day.month);

  /// The first day that is expected to end below zero. Null when none is.
  Day? get firstShort =>
      days.where((one) => one.expected.isNegative).firstOrNull?.day;

  /// What is planned until the low point. With what is there today and
  /// [usualUntilLow], it makes that point, but for the income that nobody
  /// counts on and what has no rate.
  List<PocketFlow> get leadsToLow => [
    for (final one in flows)
      if (one.day <= lowPoint.day) one,
  ];

  /// The largest payment until the low point. Null when none comes before it.
  PocketFlow? get mainOut {
    PocketFlow? most;
    for (final one in flows) {
      final amount = one.amount;
      if (one.kind != .out || amount == null) continue;
      if (one.day > lowPoint.day) break;
      if (most == null || amount > most.amount!) most = one;
    }
    return most;
  }

  /// The money that is counted on after it.
  PocketFlow? get nextIncome => flows
      .where((one) => one.kind == .sureIncome && one.day > lowPoint.day)
      .firstOrNull;
}
