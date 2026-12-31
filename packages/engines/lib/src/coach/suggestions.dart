import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// What the app can propose. The one to say first of a target comes first.
enum SuggestionKind {
  /// `SUG-001`.
  trial('SUG-001'),

  /// `SUG-002`.
  cancelBy('SUG-002'),

  /// `SUG-005`.
  putOff('SUG-005'),

  /// `SUG-003`.
  price('SUG-003'),

  /// `SUG-004`.
  unused('SUG-004'),

  /// `SUG-006`.
  doubled('SUG-006'),

  /// `SUG-007`.
  awaited('SUG-007'),

  /// `SUG-008`.
  yearly('SUG-008'),

  /// `SUG-014`.
  usual('SUG-014');

  new(this.key);

  /// What it is kept as.
  final String key;
}

/// `shown` and `snoozed` are open: the user has not answered for good.
enum SuggestionState { shown, snoozed, accepted, dismissed, expired }

/// Something that could be proposed now. It exists only when everything that
/// its words need is known (rule 1).
final class Candidate {
  const new({
    required this.kind,
    required this.target,
    required this.pocket,
    this.impact,
    this.urgentOn,
    this.isHistory = false,
  });

  final SuggestionKind kind;

  /// What it is about: a series, a payment.
  final String target;
  final Currency pocket;

  /// What it changes in a year, in the currency of [pocket]. Null when it
  /// claims nothing.
  final Money? impact;

  /// The day after which it is too late.
  final Day? urgentOn;

  /// What was written down long after is no news (`GRD-016`).
  final bool isHistory;

  /// One is open at a time for each of them.
  String get key => '${kind.key}|$target';
}

/// One that was shown, with what the user answered.
final class KeptSuggestion {
  const new({
    required this.id,
    required this.key,
    required this.kind,
    required this.impact,
    required this.shownOn,
    required this.wasUrgent,
    required this.state,
    this.decidedOn,
    this.until,
    this.isForgiven = false,
  });

  final String id;
  final String key;
  final SuggestionKind kind;
  final Money? impact;
  final Day shownOn;

  /// It took none of the places of its week.
  final bool wasUrgent;
  final SuggestionState state;
  final Day? decidedOn;

  /// The day a snoozed one comes back.
  final Day? until;

  /// The user asked for this kind again since: it does not mute it any more.
  final bool isForgiven;

  bool get _isOpen => state == .shown || state == .snoozed;
}

/// What is to be said now, and what became of the others.
typedef Suggestions = ({
  /// In the order they are said. One that was not kept yet has no identifier.
  List<({String? id, Candidate of})> shown,

  /// Those that are shown for the first time.
  List<Candidate> toKeep,

  /// The open ones that hold no more.
  List<String> over,

  /// The kinds that are quiet, until a day.
  Map<SuggestionKind, Day> muted,
});

/// How many new ones in a week, besides those with a near date.
const mostNewInAWeek = 3;
const daysUrgent = 7;
const daysQuiet = 90;
const dismissalsThatMute = 3;

/// The life of the suggestions (`ENG-018`). [kept] is in the order the user
/// answered. [weekStart] is the first day of the week that runs.
Suggestions suggest(
  Iterable<Candidate> candidates, {
  required Iterable<KeptSuggestion> kept,
  required Day today,
  required Day weekStart,
  Set<SuggestionKind> off = const {},
}) {
  final muted = mutedOf(kept, today: today);
  final open = {
    for (final one in kept)
      if (one._isOpen) one.key: one,
  };
  final answered = {
    for (final one in kept)
      if (one.state == .accepted || one.state == .dismissed) one.key: one,
  };
  final now = [...candidates.where((one) => !one.isHistory)];
  final keys = {for (final one in now) one.key};

  bool isWanted(Candidate one) {
    if (off.contains(one.kind) || muted.containsKey(one.kind)) return false;
    if (open[one.key] case final it?) {
      return it.until == null || it.until! <= today;
    }
    final last = answered[one.key];
    return last == null ||
        today >= last.decidedOn!.addDays(daysQuiet) ||
        _hasMoved(last.impact, one.impact);
  }

  final wanted = [...now.where(isWanted)];
  final urgent = <String, Candidate>{};
  for (final one in wanted.where((one) => isUrgent(one, today))) {
    final other = urgent[one.target];
    if (other == null || _byDate(one, other) < 0) urgent[one.target] = one;
  }
  final first = [...urgent.values]..sort(_byDate);
  var left =
      mostNewInAWeek -
      kept.where((one) => !one.wasUrgent && one.shownOn >= weekStart).length;
  final shown = <Candidate>[...first];
  final toKeep = [...first.where((one) => !open.containsKey(one.key))];
  for (final one in _takingTurns([
    ...wanted.where((one) => !isUrgent(one, today)),
  ])) {
    if (!open.containsKey(one.key)) {
      if (left <= 0) continue;
      left -= 1;
      toKeep.add(one);
    }
    shown.add(one);
  }
  return (
    shown: [for (final one in shown) (id: open[one.key]?.id, of: one)],
    toKeep: toKeep,
    over: [
      for (final one in open.values)
        // Of a kind that is quiet, nobody looked whether they still hold.
        if (!keys.contains(one.key) &&
            !off.contains(one.kind) &&
            !muted.containsKey(one.kind))
          one.id,
    ],
    muted: muted,
  );
}

/// Whether it is said at once, whatever was said this week.
bool isUrgent(Candidate one, Day today) => switch (one.urgentOn) {
  final day? => day >= today && day <= today.addDays(daysUrgent),
  null => false,
};

int _byDate(Candidate a, Candidate b) {
  final date = a.urgentOn!.compareTo(b.urgentOn!);
  return date != 0 ? date : a.kind.index.compareTo(b.kind.index);
}

/// The largest of each currency, then the second of each, and so on: amounts of
/// two currencies are never compared (rule 3).
Iterable<Candidate> _takingTurns(List<Candidate> all) sync* {
  final pockets = <String, List<Candidate>>{};
  for (final one in all) {
    pockets.putIfAbsent(one.pocket.code, () => []).add(one);
  }
  for (final some in pockets.values) {
    final order = {for (final (at, one) in some.indexed) one.key: at};
    some.sort((a, b) {
      final impact = _sizeOf(b).compareTo(_sizeOf(a));
      return impact != 0 ? impact : order[a.key]!.compareTo(order[b.key]!);
    });
  }
  for (var at = 0; pockets.values.any((some) => at < some.length); at++) {
    for (final some in pockets.values) {
      if (at < some.length) yield some[at];
    }
  }
}

int _sizeOf(Candidate one) => one.impact?.minor.abs() ?? -1;

/// By a fifth or more.
bool _hasMoved(Money? before, Money? now) {
  if (before == null || now == null) return before != now;
  if (before.currency.code != now.currency.code) return true;
  return (now - before).minor.abs() * 5 >= before.minor.abs();
}

/// What the last ones of [kind] that the user answered are about, as long as
/// their silence runs.
Set<String> answeredOf(
  SuggestionKind kind,
  Iterable<KeptSuggestion> kept, {
  required Day today,
}) => {
  for (final one in kept)
    if (one.kind == kind &&
        (one.state == .accepted || one.state == .dismissed) &&
        today < one.decidedOn!.addDays(daysQuiet))
      one.key.substring(kind.key.length + 1),
};

/// The kinds that are quiet, until a day: three in a row were refused.
Map<SuggestionKind, Day> mutedOf(
  Iterable<KeptSuggestion> kept, {
  required Day today,
}) {
  final inARow = <SuggestionKind, int>{};
  final until = <SuggestionKind, Day>{};
  for (final one in kept) {
    if (one.state == .accepted) inARow.remove(one.kind);
    if (one.state != .dismissed || one.isForgiven) continue;
    final count = (inARow[one.kind] ?? 0) + 1;
    inARow[one.kind] = count;
    if (count < dismissalsThatMute) continue;
    until[one.kind] = one.decidedOn!.addDays(daysQuiet);
    inARow.remove(one.kind);
  }
  return {
    for (final MapEntry(:key, :value) in until.entries)
      if (today < value) key: value,
  };
}
