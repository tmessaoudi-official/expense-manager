import 'package:engines/src/ledger/entry.dart' show largestAmount;
import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/moving/former_ledger.dart';
import 'package:engines/src/moving/former_names.dart';
import 'package:engines/src/moving/former_reading.dart';
import 'package:engines/src/time/day.dart';
import 'package:engines/src/time/month.dart';

/// Somebody the other app lent to or borrowed from, under each of the
/// categories that say their name.
final class FormerPerson {
  const new({
    required this.name,
    required this.categoryIds,
    required this.given,
    required this.taken,
    required this.count,
  });

  final String name;
  final Set<String> categoryIds;

  /// Both above zero, by currency.
  final Map<String, Money> given;
  final Map<String, Money> taken;
  final int count;
}

/// The people below the groups of loans; the pairs of names that may be one
/// person; and the rows that name nobody.
typedef FormerPeople = ({
  List<FormerPerson> people,
  List<(String, String)> alike,
  List<FormerPayment> unnamed,
});

final _aside = RegExp(r'\([^)]*\)?');
final _spaces = RegExp(r'\s+');

/// A name as it is shown: without what was written beside it.
String formerPersonName(String name) {
  final bare = name.replaceAll(_aside, ' ').replaceAll(_spaces, ' ').trim();
  return bare.isEmpty ? name.trim() : bare;
}

/// Names shorter than this differ by one letter and are two people.
const _shortestAlike = 6;

/// Whether [category], of loans, is a person: not the group itself, nor one
/// without a name.
bool isFormerPerson(FormerCategory category) {
  final key = formerKey(category.name);
  return key.isNotEmpty && !formerLoanNames.contains(key);
}

/// Who was lent to, and who lent (`ENG-043`). [loans] are the payments that
/// are loans, by what the user confirmed, and [isOfPerson] says of which the
/// old category is somebody.
FormerPeople proposePeople(
  FormerLedger former,
  Iterable<FormerPayment> loans, {
  required bool Function(FormerPayment) isOfPerson,
}) {
  final categories = {for (final one in former.categories) one.id: one};
  final held = <String, List<FormerPayment>>{};
  final names = <String, String>{};
  final ids = <String, Set<String>>{};
  final unnamed = <FormerPayment>[];
  for (final one in loans) {
    final category = categories[one.row.categoryId];
    if (category == null || !isFormerPerson(category) || !isOfPerson(one)) {
      unnamed.add(one);
      continue;
    }
    final name = formerPersonName(category.name);
    final key = formerKey(name);
    names[key] ??= name;
    (held[key] ??= []).add(one);
    (ids[key] ??= {}).add(category.id);
  }
  final keys = names.keys.toList()..sort();
  return (
    people: [
      for (final key in keys)
        FormerPerson(
          name: names[key]!,
          categoryIds: ids[key]!,
          given: sumsOf(held[key]!.where((one) => one.amount.isNegative)),
          taken: sumsOf(held[key]!.where((one) => !one.amount.isNegative)),
          count: held[key]!.length,
        ),
    ],
    alike: [
      if (keys.length <= _mostAlike)
        for (final (at, one) in keys.indexed)
          for (final other in keys.skip(at + 1))
            if (one.length >= _shortestAlike &&
                other.length >= _shortestAlike &&
                _isOneLetterApart(one, other))
              (names[one]!, names[other]!),
    ],
    unnamed: unnamed,
  );
}

/// What [payments] come to, each above zero, by currency.
Map<String, Money> sumsOf(Iterable<FormerPayment> payments) {
  final sums = <String, Money>{};
  for (final one in payments) {
    final amount = one.amount.abs();
    final code = amount.currency.code;
    sums[code] = (sums[code] ?? Money.zero(amount.currency)) + amount;
  }
  return sums;
}

bool _isOneLetterApart(String one, String other) {
  final (short, long) = one.length <= other.length
      ? (one, other)
      : (other, one);
  if (long.length - short.length > 1) return false;
  var at = 0;
  while (at < short.length && short[at] == long[at]) {
    at++;
  }
  return short.length == long.length
      ? short.substring(at + 1) == long.substring(at + 1)
      : short.substring(at) == long.substring(at + 1);
}

/// A loan that looks like a gift: surely, by what is written beside it, or
/// maybe, by how many gave at the same time.
typedef GiftProposal = ({FormerPayment payment, bool isSure});

/// More names than this is no phone: looking at each pair would never end.
const _mostAlike = 2000;

const _giftDays = 60;
const _giftPeople = 5;
const _giftQuietDays = 365;

/// Which of the [loans] were gifts. [nameOf] says whose each one is.
List<GiftProposal> proposeGifts(
  List<FormerPayment> loans, {
  required String? Function(FormerPayment) nameOf,
}) {
  bool says(FormerPayment one) =>
      formerHolds('${one.row.text} ${one.row.memo}', formerGiftWords);
  final byDay = [...loans]..sort((a, b) => a.day.compareTo(b.day));
  // Whoever was lent to gives back: what came after it is no gift.
  final lastLent = <String, Day>{};
  final quiet = <FormerPayment>{};
  final given = <({Day day, String name})>[];
  for (final day in _byDay(byDay)) {
    for (final one in day) {
      if (!one.amount.isNegative) continue;
      if (nameOf(one) case final name?) lastLent[name] = one.day;
    }
    for (final one in day) {
      if (one.amount.isNegative) continue;
      final name = nameOf(one);
      if (name == null) continue;
      final isQuiet =
          one.row.text.trim().isEmpty && one.row.memo.trim().isEmpty;
      final lent = lastLent[name];
      if (isQuiet &&
          (lent == null || one.day.daysSince(lent) > _giftQuietDays)) {
        quiet.add(one);
      } else if (!says(one)) {
        continue;
      }
      given.add((day: one.day, name: name));
    }
  }
  final many = _daysOfMany(given, {for (final one in quiet) one.day});
  return [
    for (final one in loans)
      if (says(one))
        (payment: one, isSure: true)
      else if (quiet.contains(one) && many.contains(one.day))
        (payment: one, isSure: false),
  ];
}

/// The rows of each day together, in the order of [rows].
Iterable<List<FormerPayment>> _byDay(List<FormerPayment> rows) sync* {
  var from = 0;
  for (var at = 1; at <= rows.length; at++) {
    if (at < rows.length && rows[at].day == rows[from].day) continue;
    yield rows.sublist(from, at);
    from = at;
  }
}

/// The [days] around which enough people gave. Both are in order.
Set<Day> _daysOfMany(List<({Day day, String name})> given, Set<Day> days) {
  final found = <Day>{};
  final around = <String, int>{};
  var (from, to) = (0, 0);
  for (final day in days) {
    while (to < given.length && given[to].day.daysSince(day) <= _giftDays) {
      final name = given[to++].name;
      around[name] = (around[name] ?? 0) + 1;
    }
    while (day.daysSince(given[from].day) > _giftDays) {
      final name = given[from++].name;
      final left = around[name]! - 1;
      left == 0 ? around.remove(name) : around[name] = left;
    }
    if (around.length >= _giftPeople) found.add(day);
  }
  return found;
}

/// An event that a category of the other app stood for.
typedef EventProposal = ({
  String name,
  EventKind kind,
  Day first,
  Day last,
  List<String> rowIds,
  bool isSure, //
});

const _tripGapDays = 45;
const _fewestOfEvent = 3;

/// The events below the old categories whose name, or whose group's, says one.
List<EventProposal> proposeEvents(FormerLedger former, FormerReading reading) {
  final categories = {for (final one in former.categories) one.id: one};
  final held = <String, List<FormerPayment>>{};
  for (final one in reading.payments) {
    if (one.isCorrection || !one.amount.isNegative) continue;
    final category = categories[one.row.categoryId];
    final parent = categories[category?.parentId];
    final event = [
      ?parent,
      ?category,
    ].where((one) => formerEventOf(one.name) != null).firstOrNull;
    if (event != null) (held[event.id] ??= []).add(one);
  }
  return [
    for (final MapEntry(:key, :value) in held.entries)
      ..._eventsOf(categories[key]!.name.trim(), value),
  ];
}

Iterable<EventProposal> _eventsOf(String name, List<FormerPayment> rows) {
  final kind = formerEventOf(name) ?? .other;
  rows.sort((a, b) => a.day.compareTo(b.day));
  final parts = <List<FormerPayment>>[];
  for (final one in rows) {
    final isNew =
        parts.isEmpty ||
        // A wedding is paid over a year. A trip ends.
        (kind == .trip &&
            one.day.daysSince(parts.last.last.day) > _tripGapDays);
    if (isNew) parts.add([]);
    parts.last.add(one);
  }
  final years = [for (final part in parts) part.first.day.year];
  String named(int at) {
    if (parts.length == 1) return name;
    final before = years.take(at).where((one) => one == years[at]).length;
    return '$name ${years[at]}${before == 0 ? '' : ' (${before + 1})'}';
  }

  return [
    for (final (at, part) in parts.indexed)
      (
        name: named(at),
        kind: kind,
        first: part.first.day,
        last: part.last.day,
        rowIds: [for (final one in part) one.row.id],
        isSure: part.length >= _fewestOfEvent,
      ),
  ];
}

/// Why a row may be written twice. It is brought in all the same: two phone
/// lines cost the same on the same day.
enum DoubleReason {
  /// An earlier row says the same: day, account, amount, category and text.
  same,

  /// Money given to somebody that also arrived, as a transfer, on an account
  /// with their name.
  alsoMoved,
}

typedef DoubleProposal = ({FormerPayment payment, DoubleReason reason});

const _movedDays = 3;

/// The rows that may be there twice. [someone] says to whom a payment gave
/// money, by what the user confirmed.
List<DoubleProposal> proposeDoubles(
  FormerLedger former,
  FormerReading reading, {
  required String? Function(FormerPayment) someone,
}) {
  final accounts = {for (final one in former.accounts) one.id: one.name};
  final seen = <(String, String, int, String?, String)>{};
  // By amount and day: a file has many of both, and each pair would be looked
  // at after each answer.
  final moves = <(Money, Day), List<FormerMove>>{};
  for (final move in reading.moves) {
    (moves[(move.received, move.day)] ??= []).add(move);
  }
  final found = <String, DoubleProposal>{};
  final given = <(FormerPayment, String)>[];
  for (final one in reading.payments) {
    // It is in no spending.
    if (one.isCorrection) continue;
    if (!seen.add((
      '${one.day}',
      one.row.accountId,
      one.amount.minor,
      one.row.categoryId,
      formerKey('${one.row.text} ${one.row.memo}'),
    ))) {
      found[one.row.id] = (payment: one, reason: .same);
      continue;
    }
    if (someone(one) case final name?) given.add((one, name));
  }
  // The earliest takes the earliest it can have: another order would leave one
  // without, where there is one for each.
  given.sort((a, b) => a.$1.day.compareTo(b.$1.day));
  for (final (one, name) in given) {
    final words = [formerKey(name)];
    for (var away = -_movedDays; away <= _movedDays; away++) {
      final near = moves[(one.amount.abs(), one.day.addDays(away))];
      if (near == null) continue;
      final at = near.indexWhere(
        (move) => formerHolds(accounts[move.into.accountId] ?? '', words),
      );
      if (at < 0) continue;
      near.removeAt(at);
      found[one.row.id] = (payment: one, reason: .alsoMoved);
      break;
    }
  }
  return [for (final one in reading.payments) ?found[one.row.id]];
}

/// Why a repeating entry is not made, and is listed for the user to set.
enum RepeatFault {
  unknownKind,
  unknownPace,
  badDay,
  badAmount,
  badAccount,
  loan,
}

/// A repeating entry of the other app: what it would be here, or why it cannot
/// be made.
typedef RepeatProposal = ({
  FormerRepeat repeat,

  /// Above zero.
  Money? amount,
  Day? next,
  RepeatFault? fault,

  /// One like it is here already, and is the one to keep.
  bool isHere,
});

/// What the repeating entries of [former] would be here. [isLoan] says of an
/// old category that it is one of loans, and [isHere] that an entry repeats on
/// that account for that amount.
List<RepeatProposal> proposeRepeats(
  FormerLedger former,
  FormerReading reading, {
  required bool Function(FormerRepeat) isLoan,
  required bool Function(FormerRepeat, Money) isHere,
}) => [for (final one in former.repeats) _repeat(one, reading, isLoan, isHere)];

RepeatProposal _repeat(
  FormerRepeat one,
  FormerReading reading,
  bool Function(FormerRepeat) isLoan,
  bool Function(FormerRepeat, Money) isHere,
) {
  final currency = reading.currencies[one.accountId];
  final amount = currency == null ? null : formerAmount(one.amount, currency);
  final next = formerDay(one.next);
  final isMove = one.kind == .movedOut;
  final fault = switch (one.kind) {
    .expense || .income || .movedOut => switch ((one.pace, next)) {
      (null, _) => RepeatFault.unknownPace,
      (_, null) => RepeatFault.badDay,
      _ when currency == null => RepeatFault.badAccount,
      _
          when isMove &&
              (reading.currencies[one.toAccountId] == null ||
                  one.toAccountId == one.accountId) =>
        RepeatFault.badAccount,
      _
          when amount == null ||
              amount.minor <= 0 ||
              amount.minor > largestAmount =>
        RepeatFault.badAmount,
      _ when !isMove && isLoan(one) => RepeatFault.loan,
      _ => null,
    },
    _ => RepeatFault.unknownKind,
  };
  return (
    repeat: one,
    amount: amount,
    next: next,
    fault: fault,
    isHere: fault == null && isHere(one, amount!),
  );
}

const _habitMonths = 3;

/// The first day of the life that goes on: the month from which most expenses
/// are in another currency than before. Null when there is no such month.
Day? proposeHabits(FormerReading reading) {
  final months = <Month, Map<String, int>>{};
  for (final one in reading.payments) {
    if (one.isCorrection || !one.amount.isNegative) continue;
    final counts = months[Month.of(one.day)] ??= {};
    final code = one.amount.currency.code;
    counts[code] = (counts[code] ?? 0) + 1;
  }
  final order = months.keys.toList()..sort();
  if (order.length < 2 * _habitMonths) return null;
  String most(Month month) =>
      months[month]!.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  final mosts = [for (final month in order) most(month)];
  final codes = mosts.toSet();
  ({int at, int right})? best;
  for (final before in codes) {
    for (final after in codes) {
      if (before == after) continue;
      for (var at = _habitMonths; at <= order.length - _habitMonths; at++) {
        if (mosts[at] != after || mosts[at - 1] != before) continue;
        final right =
            mosts.take(at).where((one) => one == before).length +
            mosts.skip(at).where((one) => one == after).length;
        if (best == null || right > best.right) best = (at: at, right: right);
      }
    }
  }
  // Better than no split at all, or there was no change of life.
  final without = [
    for (final code in codes) mosts.where((one) => one == code).length,
  ].reduce((a, b) => a > b ? a : b);
  return best == null || best.right < without + _habitMonths
      ? null
      : order[best.at].first;
}
