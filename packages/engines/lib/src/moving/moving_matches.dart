import 'package:engines/src/time/day.dart';

/// Something written in one app. What is the same money has the same key:
/// the account and the amount, of each side for a transfer.
typedef WrittenEntry = ({String id, Object key, Day day});

/// Which of what is here is which of what comes in.
final class Matches {
  const new({required this.of, required this.several});

  /// What comes in, by what is here.
  final Map<String, String> of;

  /// Those here that could be more than one.
  final Set<String> several;
}

/// Finds [here] in [incoming] (`ENG-043` rule 14): the same money on the same
/// day, else one day apart. Two coffees of one day are two and two: each finds
/// one. One and two is a question, and no answer.
Matches matchWritten(List<WrittenEntry> here, List<WrittenEntry> incoming) {
  final of = <String, String>{};
  final several = <String>{};
  final ours = _byKey(here);
  final theirs = _byKey(incoming);
  for (final MapEntry(:key, value: mine) in ours.entries) {
    final found = [...?theirs[key]];
    final open = <WrittenEntry>[];
    for (final MapEntry(key: day, value: some) in _byDay(mine).entries) {
      final same = [
        for (final one in found)
          if (one.day == day) one,
      ];
      if (same.length != some.length) {
        open.addAll(some);
        continue;
      }
      for (final (at, one) in some.indexed) {
        of[one.id] = same[at].id;
        found.remove(same[at]);
      }
    }
    for (final (some, near) in _near(open, found)) {
      if (near.isEmpty) continue;
      final isOneToOne =
          near.length == some.length &&
          some.indexed.every(
            (one) => near[one.$1].day.daysSince(one.$2.day).abs() <= 1,
          );
      for (final (at, one) in some.indexed) {
        if (isOneToOne) {
          of[one.id] = near[at].id;
        } else if (near.any((n) => n.day.daysSince(one.day).abs() <= 1)) {
          several.add(one.id);
        }
      }
    }
  }
  return Matches(of: of, several: several);
}

Map<Object, List<WrittenEntry>> _byKey(List<WrittenEntry> all) {
  final found = <Object, List<WrittenEntry>>{};
  for (final one in all) {
    (found[one.key] ??= []).add(one);
  }
  for (final some in found.values) {
    some.sort((a, b) {
      final byDay = a.day.compareTo(b.day);
      return byDay != 0 ? byDay : a.id.compareTo(b.id);
    });
  }
  return found;
}

Map<Day, List<WrittenEntry>> _byDay(List<WrittenEntry> some) {
  final found = <Day, List<WrittenEntry>>{};
  for (final one in some) {
    (found[one.day] ??= []).add(one);
  }
  return found;
}

/// Runs of days that touch, each with what is here and what comes in on them.
Iterable<(List<WrittenEntry>, List<WrittenEntry>)> _near(
  List<WrittenEntry> here,
  List<WrittenEntry> incoming,
) sync* {
  final days = {
    for (final one in here) one.day,
    for (final one in incoming) one.day,
  }.toList()..sort();
  var from = 0;
  for (var at = 1; at <= days.length; at++) {
    if (at < days.length && days[at].daysSince(days[at - 1]) <= 1) continue;
    bool isIn(WrittenEntry one) =>
        one.day >= days[from] && one.day <= days[at - 1];
    yield (here.where(isIn).toList(), incoming.where(isIn).toList());
    from = at;
  }
}
