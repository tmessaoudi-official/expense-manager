import 'package:engines/src/series/recurrence.dart';
import 'package:engines/src/series/series.dart';
import 'package:engines/src/time/day.dart';
import 'package:engines/src/time/month.dart';

/// The days an income is due, without a beginning or an end: a budget from
/// payday to payday rests on them (`BUD-002`). What was agreed of it holds from
/// its day on, so that the days of before stay where they were. Until its first
/// date, those of before go on as long as a whole period of theirs fits: one
/// payday that moves makes the period longer, and a year without pay has
/// periods too. An income that has ended goes on: its budget still needs its
/// periods.
final class Paydays {
  new({required this.incomeId, required Iterable<Terms> terms})
    : _spells = [
        for (final one in [...terms]..sort((a, b) => a.from.compareTo(b.from)))
          (from: one.from, anchor: one.anchor, every: _regular(one)),
      ] {
    if (_spells.isEmpty) throw ArgumentError.value(terms, 'terms');
  }

  final String incomeId;
  final List<({Day from, Day anchor, Recurrence every})> _spells;

  /// How often a budget begins again: each month, or every few weeks. An income
  /// of each quarter or year gives the day of the month.
  static Recurrence _regular(Terms terms) => switch (terms.recurrence) {
    Weekly(:final every, :final weekdays) => Weekly(
      every: every,
      weekdays: weekdays.take(1),
    ),
    Monthly(:final day) || Yearly(:final day) => Monthly(day: day),
    Once() => Monthly(day: terms.anchor.day),
  };

  /// How many weeks from one to the next, as last agreed. Null for months.
  int? get weeks => switch (_spells.last.every) {
    Weekly(:final every) => every,
    _ => null,
  };

  /// The last one that is not after [day].
  Day until(Day day) {
    for (var at = _spells.length - 1; at > 0; at--) {
      final anchor = _spells[at].anchor;
      if (anchor > day) continue;
      final found = _on(at, _earlier(day, _endOf(at)));
      if (found >= anchor) return found;
    }
    return _on(0, _earlier(day, _endOf(0)));
  }

  /// The first one after [day].
  Day after(Day day) {
    for (final (at, (:from, :anchor, every: _)) in _spells.indexed) {
      final end = _endOf(at);
      if (end != null && end <= day) continue;
      var last = day;
      if (at > 0 && last < anchor) last = anchor.addDays(-1);
      final next = _next(at, last);
      if (end == null || next <= end) return next;
      assert(from <= end, 'in order');
    }
    throw StateError('The last ones have no end');
  }

  static Day _earlier(Day day, Day? end) =>
      end != null && end < day ? end : day;

  /// The last day on which a period of the terms [at] can begin. Null for the
  /// last ones.
  Day? _endOf(int at) {
    if (at + 1 == _spells.length) return null;
    final (:from, :anchor, every: _) = _spells[at + 1];
    // Its period would be cut.
    final cut = _on(at, anchor);
    return (cut > from ? cut : from).addDays(-1);
  }

  /// The last one that the terms [at] give, not after [day], wherever they
  /// begin.
  Day _on(int at, Day day) {
    final (from: _, :anchor, :every) = _spells[at];
    switch (every) {
      case Weekly(every: final weeks, :final weekdays):
        // The first one is in the week of the anchor or, when its day of the
        // week is over by then, `weeks` later.
        final first = every
            .days(anchor, until: anchor.addDays(7 * weeks))
            .first;
        assert(weekdays.length == 1, 'one a week');
        return day.addDays(-(day.daysSince(first) % (7 * weeks)));
      case Monthly(day: final number):
        final here = dayIn(Month.of(day), number);
        return here <= day ? here : dayIn(Month.of(day).previous, number);
      case Yearly() || Once():
        throw StateError('Told in months');
    }
  }

  Day _next(int at, Day day) {
    final last = _on(at, day);
    return switch (_spells[at].every) {
      Weekly(:final every) => last.addDays(7 * every),
      Monthly(day: final number) => dayIn(Month.of(last).next, number),
      Yearly() || Once() => throw StateError('Told in months'),
    };
  }

  @override
  bool operator ==(Object other) =>
      other is Paydays &&
      other.incomeId == incomeId &&
      other._spells.length == _spells.length &&
      _spells.indexed.every((it) => it.$2 == other._spells[it.$1]);

  @override
  int get hashCode => Object.hash(incomeId, Object.hashAll(_spells));
}
