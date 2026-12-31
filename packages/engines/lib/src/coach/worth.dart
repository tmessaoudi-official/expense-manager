import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/exact.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/series/recurrence.dart';
import 'package:engines/src/series/series.dart';
import 'package:engines/src/time/day.dart';
import 'package:engines/src/time/month.dart';

/// What the user says of a purchase (`WTH-001`).
enum Judgement {
  worthIt('worth_it'),
  okay('okay'),
  regret('regret');

  new(this.key);

  /// What it is kept as.
  final String key;
}

/// How much something was used in a month (`WTH-002`).
enum UseLevel { often, sometimes, never }

/// How much a subscription was used in a month: a level, or a number of times.
final class Use {
  const new level(UseLevel this.level) : times = null;

  const new times(int this.times) : level = null;

  final UseLevel? level;
  final int? times;

  bool get isNever => level == UseLevel.never || times == 0;

  /// What one time cost, of what a [month] costs. Null when nobody counted, or
  /// when there was no time (rule 6).
  Money? costEach(Money month) => switch (times) {
    final times? when times > 0 => month.share(1, times),
    _ => null,
  };

  @override
  bool operator ==(Object other) =>
      other is Use && other.level == level && other.times == times;

  @override
  int get hashCode => Object.hash(level, times);
}

/// The most purchases that are asked about in a week, and what the smallest one
/// costs, in whole units of its own currency.
const worthMost = 5;
const worthFrom = 20;

/// The week that is asked about in the one of [weekStart].
({Day from, Day to}) weekAsked(Day weekStart) =>
    (from: weekStart.addDays(-7), to: weekStart.addDays(-1));

/// A purchase, with what it cost once what came back is taken off.
typedef Bought = ({String id, Day day, Money cost, bool isAnswered});

/// The purchases of the week before that are asked about (`ENG-036` rules 1 to
/// 3), the largest first. [all] holds only what can be asked about.
/// Those that were answered are still there: they take the place of others.
List<Bought> worthAsking(List<Bought> all, {required Day weekStart}) {
  final (:from, :to) = weekAsked(weekStart);
  final rows = [
    for (final one in all)
      if (one.day >= from &&
          one.day <= to &&
          (one.isAnswered || _isWorthAsking(one.cost)))
        one,
  ]..sort(_largestFirst);
  final answered = rows.where((one) => one.isAnswered).length;
  var left = worthMost - answered;
  return [
    for (final one in rows)
      if (one.isAnswered || left-- > 0) one,
  ];
}

BigInt _unit(Currency currency) => powerOfTen(currency.storageExponent);

bool _isWorthAsking(Money cost) =>
    BigInt.from(cost.minor) >= BigInt.from(worthFrom) * _unit(cost.currency);

/// By whole units, whatever the currency: no rate is needed to put them in
/// order, and the threshold is the same number in each.
int _largestFirst(Bought a, Bought b) {
  final bySize = (BigInt.from(b.cost.minor) * _unit(a.cost.currency)).compareTo(
    BigInt.from(a.cost.minor) * _unit(b.cost.currency),
  );
  if (bySize != 0) return bySize;
  final byDay = a.day.compareTo(b.day);
  return byDay != 0 ? byDay : a.id.compareTo(b.id);
}

/// The month whose use is asked about on [today]: the last whole one.
Month monthAsked(Day today) => Month.of(today).previous;

/// The first day a subscription could be used (rule 5). One whose first date is
/// less than a period after it was recorded renews then: it runs already, and
/// since when nobody said. One that is further away has not begun, nor has a
/// trial.
Day usableFrom({
  required Day first,
  required Recurrence recurrence,
  required Day recordedOn,
  required bool isTrial,
}) {
  if (first <= recordedOn || isTrial) return first;
  final before = recurrence.periodBefore(first);
  return before == null || before > recordedOn ? first : recordedOn;
}

/// Whether the use of a subscription in [month] can be asked about (rule 5): it
/// ran from the 15th at the latest to the end of the month.
bool wasUsable(Month month, {required Day startedOn, Day? endedOn}) =>
    startedOn <= Day(month.year, month.month, 15) &&
    (endedOn == null || endedOn >= month.last);

/// The same of one that changed: [terms] are those it had, one after the other.
/// What was over and began again leaves a gap before its new first date, and
/// so does a date that moved far. A month with 15 days of it is not asked
/// about, as one that began on the 16th is not.
bool didRun(
  Month month, {
  required List<Terms> terms,
  required Day recordedOn,
  Day? endedOn,
}) {
  final first = terms.first;
  final startedOn = usableFrom(
    first: first.anchor,
    recurrence: first.recurrence,
    recordedOn: recordedOn,
    isTrial: first.trialEndsOn != null,
  );
  var without = 0;
  for (final (at, one) in terms.indexed.skip(1)) {
    final from = one.from < month.first ? month.first : one.from;
    var until = month.last.addDays(1);
    if (one.anchor < until) until = one.anchor;
    if (at + 1 < terms.length && terms[at + 1].from < until) {
      until = terms[at + 1].from;
    }
    if (from < until) without += until.daysSince(from);
  }
  return wasUsable(month, startedOn: startedOn, endedOn: endedOn) &&
      without < 15;
}

/// The two months in a row of which the user said that they never used it, the
/// last ones they answered for (rule 7). Null when there are none, or when more
/// than one month went by without an answer.
({Month first, Month last})? unusedFor(
  Map<Month, Use> uses, {
  required Month asked,
}) {
  for (final last in [asked, asked.previous]) {
    final use = uses[last];
    if (use == null) continue;
    final before = uses[last.previous];
    return use.isNever && (before?.isNever ?? false)
        ? (first: last.previous, last: last)
        : null;
  }
  return null;
}
