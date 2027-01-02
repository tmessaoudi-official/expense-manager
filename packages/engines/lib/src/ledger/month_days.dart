import 'package:engines/src/foresight/horizon.dart';
import 'package:engines/src/foresight/pocket_flow.dart';
import 'package:engines/src/ledger/month_result.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// One day of a calendar, in one currency (`ENG-037`).
final class MonthDay {
  const new({
    required this.moneyIn,
    required this.moneyOut,
    required this.plannedIn,
    required this.plannedOut,
    required this.isMarked,
  });

  /// What was recorded. Money out is above zero.
  final Money moneyIn;
  final Money moneyOut;

  /// What is expected, never a part of what was recorded.
  final Money plannedIn;
  final Money plannedOut;

  /// The day holds something that is in none of these figures.
  final bool isMarked;
}

/// The days of a calendar: what each cost and brought, and what those to come
/// are expected to.
final class MonthDays {
  const new _(
    this._recorded,
    this._planned,
    this._flows,
    this._marked,
    this._unplanned,
    this._guessed,
  );

  /// From what was [recorded], as it is told [today], and what is [dated] after
  /// it, as it is told at the end. A purchase that is told again in [dated] has
  /// to be in [recorded] too, however old it is: only so is it known what came
  /// back beyond it before. The days when money [moved] between accounts
  /// or came back have a mark. The [planned] dates are those of every account,
  /// each move among them.
  factory of({
    required Iterable<MonthEntry> recorded,
    required Iterable<MonthEntry> dated,
    required Set<Day> moved,
    required Map<String, List<PocketFlow>> planned,
    required Day today,
    required Day from,
    required Day until,
  }) {
    bool isShown(Day day) => day >= from && day <= until;
    final known = {for (final entry in recorded) entry.id};
    for (final entry in dated) {
      if (entry.day <= today && !known.contains(entry.id)) {
        throw ArgumentError.value(entry.id, 'dated', 'not in recorded');
      }
    }
    final tomorrow = today.addDays(1);
    final figures = {
      ...dayFigures(recorded, from: from, until: until < today ? until : today),
      ...dayFigures(
        dated,
        from: from < tomorrow ? tomorrow : from,
        until: until,
        told: recorded,
      ),
    };
    final marked = {
      for (final day in moved)
        if (isShown(day)) day,
      for (final MapEntry(key: (day, _), :value) in figures.entries)
        if (!value.isWhole) day,
    };
    final sums = <(Day, String), ({Money moneyIn, Money moneyOut})>{};
    final flows = <Day, List<PocketFlow>>{};
    final unplanned = <String, int>{};
    final guessed = <String, int>{};
    for (final MapEntry(key: code, value: all) in planned.entries) {
      final none = Money.zero(Currency.of(code));
      for (final one in all) {
        // What is late is planned today.
        final day = one.day < today ? today : one.day;
        if (!isShown(day) || day > lastPlanned(today)) continue;
        (flows[day] ??= []).add(one);
        final isCounted = switch (one.kind) {
          .out => one.date?.terms.toAccountId == null,
          .sureIncome || .toCheck => !one.isLate,
          .otherIncome || .moveIn || .moveOut => false,
        };
        final amount = one.amount;
        if (!isCounted || amount == null) {
          marked.add(day);
          if (isCounted) unplanned[code] = (unplanned[code] ?? 0) + 1;
          continue;
        }
        if (one.isEstimate) guessed[code] = (guessed[code] ?? 0) + 1;
        final held = sums[(day, code)] ?? (moneyIn: none, moneyOut: none);
        sums[(day, code)] = one.kind == .out
            ? (moneyIn: held.moneyIn, moneyOut: held.moneyOut + amount)
            : (moneyIn: held.moneyIn + amount, moneyOut: held.moneyOut);
      }
    }
    return MonthDays._(figures, sums, flows, marked, unplanned, guessed);
  }

  /// The last day whose planned dates are shown (`ENG-010`).
  static Day lastPlanned(Day today) => today.addDays(Horizon.daysShown);

  final Map<(Day, String), MonthFigures> _recorded;
  final Map<(Day, String), ({Money moneyIn, Money moneyOut})> _planned;
  final Map<Day, List<PocketFlow>> _flows;
  final Set<Day> _marked;
  final Map<String, int> _unplanned;
  final Map<String, int> _guessed;

  /// How many entries and how many planned dates are in no figure of
  /// [currency] for want of a rate, and how many are there for an amount that
  /// may still move.
  ({int unknown, int unplanned, int estimated}) doubtsOf(Currency currency) {
    final all = [
      for (final MapEntry(key: (_, code), :value) in _recorded.entries)
        if (code == currency.code) value,
    ];
    return (
      // One can be missing on the day it was made and on the one it came back.
      unknown: {for (final one in all) ...one.unknown}.length,
      unplanned: _unplanned[currency.code] ?? 0,
      estimated:
          {for (final one in all) ...one.estimated}.length +
          (_guessed[currency.code] ?? 0),
    );
  }

  /// Nothing is recorded nor planned on any of its days.
  bool get isEmpty => _recorded.isEmpty && _flows.isEmpty && _marked.isEmpty;

  /// The codes of the currencies that have a figure on one of the days.
  Set<String> get currencies => {
    for (final (_, code) in _recorded.keys) code,
    for (final (_, code) in _planned.keys) code,
    ..._unplanned.keys,
  };

  MonthDay on(Day day, Currency currency) {
    final code = currency.code;
    final none = Money.zero(currency);
    final recorded = _recorded[(day, code)];
    final planned = _planned[(day, code)];
    return MonthDay(
      moneyIn: recorded?.moneyIn ?? none,
      moneyOut: recorded?.moneyOut ?? none,
      plannedIn: planned?.moneyIn ?? none,
      plannedOut: planned?.moneyOut ?? none,
      isMarked:
          _marked.contains(day) ||
          currencies.any(
            (other) =>
                other != code &&
                (_recorded.containsKey((day, other)) ||
                    _planned.containsKey((day, other))),
          ),
    );
  }

  /// Everything that is planned on a [day], in every currency, moves between
  /// accounts and what is in no figure too.
  List<PocketFlow> plannedOn(Day day) => _flows[day] ?? const [];
}
