import 'package:engines/src/ledger/budget.dart';
import 'package:engines/src/ledger/budget_line.dart';
import 'package:engines/src/money/exact.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// Another kind of period from one of its first days on.
typedef CycleChange = ({Day from, BudgetCycle cycle});

/// The periods of a budget through time (`ENG-011` rule 14). A period that a
/// change cuts ends the day before it.
final class BudgetCalendar implements Periods {
  /// The [first] kind holds until the oldest of the [changes].
  new(this.first, [Iterable<CycleChange> changes = const []])
    : changes = [...changes]..sort((a, b) => a.from.compareTo(b.from));

  final BudgetCycle first;

  /// The oldest first.
  final List<CycleChange> changes;

  /// The kind of the period that holds [day].
  BudgetCycle on(Day day) =>
      changes.where((one) => one.from <= day).lastOrNull?.cycle ?? first;

  /// The first change that begins after [day]. After today, it is one that can
  /// still be chosen again.
  CycleChange? nextAfter(Day day) =>
      changes.where((one) => one.from > day).firstOrNull;

  @override
  Period holding(Day day) {
    var period = on(day).holding(day);
    // The payday it began on can have moved since.
    final since = changes.where((one) => one.from <= day).lastOrNull?.from;
    if (since != null && since > period.first) {
      period = Period(since, period.last);
    }
    return switch (changes.where((one) => one.from > day).firstOrNull) {
      (:final from, cycle: _) when from <= period.last => Period(
        period.first,
        from.addDays(-1),
      ),
      _ => period,
    };
  }

  @override
  Period after(Period period) => holding(period.last.addDays(1));
  @override
  Period before(Period period) => holding(period.first.addDays(-1));

  /// The day the kind [next] would begin on, chosen [today]: the last of its
  /// first days that the running period reaches, or else the first one after.
  /// The period that it cuts misses less than one of the new ones.
  Day startOf(BudgetCycle next, {required Day today}) {
    final held = _settled(today);
    final last = next.holding(held.holding(today).last.addDays(1)).first;
    return last > today ? last : next.firstFrom(today.addDays(1));
  }

  /// With the kind [next] after [today], in the place of one that was to begin.
  /// The kind that runs is no change.
  BudgetCalendar changedTo(BudgetCycle next, {required Day today}) {
    final held = _settled(today);
    return next == held.on(today)
        ? held
        : BudgetCalendar(held.first, [
            ...held.changes,
            (from: startOf(next, today: today), cycle: next),
          ]);
  }

  /// The first day that is no more as it was, once the kind [next] is chosen
  /// [today].
  Day changesFrom(BudgetCycle next, {required Day today}) {
    final planned = nextAfter(today)?.from;
    if (next == on(today)) return planned ?? startOf(next, today: today);
    final start = startOf(next, today: today);
    return planned != null && planned < start ? planned : start;
  }

  /// The change to come that follows the income [incomeId], where it would
  /// begin were it chosen [today]: the paydays can have moved since it was.
  /// Null when it stays.
  ({Day from, Day to, BudgetCalendar calendar})? movedWith(
    String incomeId, {
    required Day today,
  }) {
    final change = nextAfter(today);
    if (change == null || change.cycle.paydays?.incomeId != incomeId) {
      return null;
    }
    final to = startOf(change.cycle, today: today);
    return to == change.from
        ? null
        : (
            from: change.from,
            to: to,
            calendar: changedTo(change.cycle, today: today),
          );
  }

  /// Without what has not begun.
  BudgetCalendar _settled(Day today) =>
      BudgetCalendar(first, changes.where((one) => one.from <= today));

  @override
  bool operator ==(Object other) =>
      other is BudgetCalendar &&
      other.first == first &&
      other.changes.length == changes.length &&
      changes.indexed.every((it) => it.$2 == other.changes[it.$1]);

  @override
  int get hashCode => Object.hash(first, Object.hashAll(changes));
}

/// What a period of a kind is of a year: a twelfth, or its weeks of the 365
/// days.
({BigInt of, BigInt parts}) _shareOf(BudgetCycle cycle) =>
    switch (cycle.weeks) {
      final weeks? => (of: BigInt.from(7 * weeks), parts: BigInt.from(365)),
      null => (of: BigInt.one, parts: BigInt.from(12)),
    };

/// What an [amount] for each period of one kind is for each one of another, in
/// proportion: 400 a month are 92 a week. In whole units, unless none is left.
Money inProportion(
  Money amount, {
  required BudgetCycle from,
  required BudgetCycle to,
}) {
  if (from.weeks == to.weeks) return amount;
  final (was, becomes) = (_shareOf(from), _shareOf(to));
  final (times, by) = (becomes.of * was.parts, becomes.parts * was.of);
  final scaled = BigInt.from(amount.minor) * times;
  final unit = powerOfTen(amount.currency.storageExponent);
  final whole = divideHalfToEven(scaled, by * unit) * unit;
  if (whole > BigInt.zero) return Money(checkedInt(whole), amount.currency);
  final exact = checkedInt(divideHalfToEven(scaled, by));
  return Money(exact > 0 ? exact : 1, amount.currency);
}

/// The limit of each period, when the kind of the periods changes.
extension LimitsInCalendar on Limits {
  /// With another [amount] from a period on. After a change of the periods to
  /// come it holds in proportion.
  Limits withAmountIn(
    BudgetCalendar calendar,
    Money amount, {
    required Day from,
  }) {
    var limits = withAmount(amount, from: from);
    final kind = calendar.on(from);
    for (final change in calendar.changes) {
      if (change.from <= from) continue;
      final then = inProportion(amount, from: kind, to: change.cycle);
      if (limits.on(change.from)!.amount != then) {
        limits = limits.withAmount(then, from: change.from);
      }
    }
    return limits;
  }

  /// What they become when the periods go from the ones of [held] to the kind
  /// [next], chosen [today] (rule 14). What was said of the period after the
  /// one that is cut holds from the new kind on, in proportion, and what was
  /// said of a later one from the first new period that is not before it.
  /// Nothing changes before the new kind begins. [was] is what they said before
  /// a change that has not begun, or [withoutChange] when nobody knows.
  Limits changedTo(
    BudgetCycle next, {
    required BudgetCalendar held,
    required Day today,
    Limits? was,
  }) {
    final settled = held._settled(today);
    final mine = was ?? withoutChange(held: held, today: today);
    final kind = settled.on(today);
    if (next == kind) return mine;
    final from = settled.startOf(next, today: today);
    // The first day after the period that is cut, had it gone to its end.
    final cut = settled.holding(from.addDays(-1)).last.addDays(1);
    return _moved(
      mine.all.where((one) => one.from < from),
      [
        if (mine.on(cut) case final limit?)
          (
            from: from,
            amount: limit.amount,
            basis: limit.basis,
            carry: limit.carry,
          ),
        for (final one in mine.all)
          if (one.from > cut) one,
      ],
      from: kind,
      to: next,
    );
  }

  /// The same when a change to come begins on the day [to] and no more on
  /// [from]. Until then holds what they said before it: [was], when that is
  /// known.
  Limits withChangeMoved({required Day from, required Day to, Limits? was}) {
    return _said([
      for (final one in all)
        if (one.from < from && one.from < to) one,
      for (final one in was?.all ?? const <Limit>[])
        if (one.from >= from && one.from < to) one,
      if (on(from > to ? from : to) case final one?)
        (from: to, amount: one.amount, basis: one.basis, carry: one.carry),
      for (final one in all)
        if (one.from > from && one.from > to) one,
    ]);
  }

  /// What they would say without a change that has not begun. The amount of
  /// before goes on where the one that came with the change is its proportion.
  /// Any other is told in proportion: nobody knows what it stood for.
  Limits withoutChange({required BudgetCalendar held, required Day today}) {
    final (change, settled) = (held.nextAfter(today), held._settled(today));
    if (change == null) return this;
    final kind = settled.on(today);
    final before = on(change.from.addDays(-1))?.amount;
    final limits = _moved(
      all.where((one) => one.from < change.from),
      [
        if (on(change.from) case final limit?)
          (
            from: change.from,
            amount: limit.amount,
            basis: limit.basis,
            carry: limit.carry,
          ),
        for (final one in all)
          if (one.from > change.from) one,
      ],
      from: change.cycle,
      to: kind,
    );
    final since = kind.firstFrom(change.from);
    return before == null ||
            on(change.from)?.amount !=
                inProportion(before, from: kind, to: change.cycle)
        ? limits
        : _said([
            for (final one in limits.all)
              if (one.from == since)
                (
                  from: since,
                  amount: before,
                  basis: one.basis,
                  carry: one.carry,
                )
              else
                one,
          ]);
  }

  /// These with the amounts that the user gave in the place of some, by the day
  /// each one holds from.
  Limits corrected(Map<Day, Money> amounts) {
    final said = <Limit>[];
    Money? was;
    Money? given;
    for (final one in all) {
      if (one.amount != was || amounts.containsKey(one.from)) {
        given = amounts[one.from];
      }
      was = one.amount;
      said.add((
        from: one.from,
        amount: one.amount == null ? null : given ?? one.amount,
        basis: one.basis,
        carry: one.carry,
      ));
    }
    return Limits(said);
  }

  /// Each amount that begins after a [day], with the day it holds from.
  List<({Day from, Money amount})> amountsAfter(Day day) => [
    for (final (index, one) in all.indexed)
      if (one.from > day)
        if (one.amount case final amount?
            when index == 0 || all[index - 1].amount != amount)
          (from: one.from, amount: amount),
  ];
}

/// The limits [kept] as they are, and the [later] ones told in another kind of
/// period, each from a first day of it.
Limits _moved(
  Iterable<Limit> kept,
  Iterable<Limit> later, {
  required BudgetCycle from,
  required BudgetCycle to,
}) {
  final moved = <Day, Limit>{};
  for (final (from: day, :amount, :basis, :carry) in later) {
    final first = to.firstFrom(day);
    moved[first] = (
      from: first,
      amount: amount == null ? null : inProportion(amount, from: from, to: to),
      basis: basis,
      carry: carry,
    );
  }
  return _said([...kept, ...moved.values]);
}

/// Only those that say something new.
Limits _said(Iterable<Limit> all) {
  final said = <Limit>[];
  for (final one in Limits(all).all) {
    final last = said.lastOrNull;
    if (last == null
        ? one.amount != null
        : (one.amount, one.basis, one.carry) !=
              (last.amount, last.basis, last.carry)) {
      said.add(one);
    }
  }
  return Limits(said);
}
