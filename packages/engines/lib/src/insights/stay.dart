/// INS-017: some days spent in another currency, which an event could hold.
library;

import 'package:engines/src/time/day.dart';

/// An expense, by its day and the currency it was typed in. One that is aside,
/// a bill or what was recorded as history, makes no stay.
typedef PaidIn = ({Day day, String currency, bool isAside});

/// Days on which one other currency was paid in.
final class Stay {
  const new({
    required this.currency,
    required this.usual,
    required this.first,
    required this.last,
    required this.expenses,
    required this.goesOn,
  });

  final String currency;

  /// The one most expenses were in before.
  final String usual;
  final Day first;
  final Day last;
  final int expenses;

  /// The last one is no more than a few days old.
  final bool goesOn;
}

/// The days that may lie between two expenses of one stay.
const _gap = 4;
const _enoughDays = 3;
const _enoughExpenses = 5;

/// The latest stay of [paid] that none of the [events] holds a day of. Null
/// when there is none, or when nothing says which currency is the usual one.
Stay? stayToTell(
  Iterable<PaidIn> paid, {
  required Iterable<({Day first, Day last})> events,
  required Day today,
}) {
  final all = [
    for (final one in paid)
      if (one.day <= today) one,
  ]..sort((a, b) => a.day.compareTo(b.day));
  Stay? latest;
  for (final currency in {for (final one in all) one.currency}) {
    for (final stay in _runs([
      for (final one in all)
        if (one.currency == currency && !one.isAside) one.day,
    ])) {
      final (first, last) = (stay.first, stay.last);
      if (today.daysSince(last) > 30) continue;
      if (stay.length < _enoughExpenses) continue;
      if (stay.toSet().length < _enoughDays) continue;
      if (events.any((one) => one.first <= last && one.last >= first)) continue;
      if (latest != null && latest.last >= last) continue;
      final usual = _usual(all, before: first);
      if (usual == null || usual == currency) continue;
      latest = Stay(
        currency: currency,
        usual: usual,
        first: first,
        last: last,
        expenses: stay.length,
        goesOn: today.daysSince(last) <= _gap,
      );
    }
  }
  return latest;
}

/// [days] in their order, cut where too many lie between two.
List<List<Day>> _runs(List<Day> days) {
  final runs = <List<Day>>[];
  for (final day in days) {
    if (runs.isEmpty || day.daysSince(runs.last.last) > _gap + 1) runs.add([]);
    runs.last.add(day);
  }
  return runs;
}

/// That of more than half of the expenses of the 180 days before, of 20 or
/// more.
String? _usual(List<PaidIn> all, {required Day before}) {
  final counts = <String, int>{};
  var sum = 0;
  for (final one in all) {
    final age = before.daysSince(one.day);
    if (age <= 0 || age > 180) continue;
    counts[one.currency] = (counts[one.currency] ?? 0) + 1;
    sum++;
  }
  if (sum < 20) return null;
  for (final MapEntry(key: currency, value: count) in counts.entries) {
    if (count * 2 > sum) return currency;
  }
  return null;
}
