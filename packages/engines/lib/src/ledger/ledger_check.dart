/// ENG-014: what is wrong with a ledger.
library;

import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/money/currency.dart';

/// What must hold after each write (docs/spec/02-data-model.md §1.3), as far as
/// the rows can show it. That the currency of an account never changes (4) is
/// seen through [accountCurrency]; that a settled amount is never computed
/// again (5) leaves no trace in the rows.
enum Invariant {
  partsAddUp(1),
  accountCurrency(2),
  twoLegs(3),
  noRateNoAmount(6),
  countableCurrency(7);

  new(this.number);

  final int number;
}

/// An entry as its row and its parts say it, deleted ones too: a transfer may
/// still point at one.
typedef CheckedEntry = ({
  String id,
  String accountId,
  String currency,
  int amount,
  List<int> parts,
  String? peerId,
  String? restOfId,
  bool isDeleted,
  String? originalCurrency,
  FxStatus status,
  bool hasRate,
});

typedef CheckedAccount = ({String id, String currency});

typedef CheckedConversion = ({String outId, String intoId});

/// One thing that does not hold, in some [entries] or in an account.
final class Breach {
  const new(this.broken, {this.entries = const [], this.accountId});

  final Invariant broken;
  final List<String> entries;
  final String? accountId;
}

/// What does not hold, in the order of the invariants. [accounts] and
/// [conversions] are those that are not deleted.
List<Breach> checkLedger({
  required List<CheckedAccount> accounts,
  required List<CheckedEntry> entries,
  required List<CheckedConversion> conversions,
}) {
  final countable = {
    for (final currency in Currency.accountable) currency.code,
  };
  final currencyOf = {
    for (final account in accounts) account.id: account.currency,
  };
  final live = [
    for (final entry in entries)
      if (!entry.isDeleted) entry,
  ];
  return [
    for (final entry in live)
      if (entry.peerId == null &&
          entry.parts.fold(0, (sum, part) => sum + part) != entry.amount)
        Breach(.partsAddUp, entries: [entry.id]),
    for (final entry in live)
      if (currencyOf[entry.accountId] != entry.currency)
        Breach(.accountCurrency, entries: [entry.id]),
    for (final pair in _brokenPairs(entries, conversions))
      Breach(.twoLegs, entries: pair),
    for (final entry in live)
      if (switch (entry.status) {
        .unconverted =>
          entry.amount != 0 ||
              entry.parts.isEmpty ||
              entry.parts.any((part) => part != 0),
        .estimated => !entry.hasRate,
        .none || .realised => false,
      })
        Breach(.noRateNoAmount, entries: [entry.id]),
    for (final account in accounts)
      if (!countable.contains(account.currency))
        Breach(.countableCurrency, accountId: account.id),
    for (final entry in live)
      if (entry.originalCurrency case final original?
          when !countable.contains(original))
        Breach(.countableCurrency, entries: [entry.id]),
  ];
}

/// Whether two legs that cover a part of a purchase name the same one, which is
/// there and is more than what they bring to its account. True of all others.
bool _coversRight(
  CheckedEntry leg,
  CheckedEntry other,
  Map<String, CheckedEntry> byId,
) {
  if (leg.restOfId != other.restOfId) return false;
  final id = leg.restOfId;
  if (id == null) return true;
  final purchase = byId[id];
  final into = leg.amount > 0 ? leg : other;
  return purchase != null &&
      !purchase.isDeleted &&
      purchase.accountId == into.accountId &&
      purchase.amount + into.amount < 0;
}

/// The transfers that are not two legs with, when the currencies differ, one
/// conversion; and the conversions of something else.
Iterable<List<String>> _brokenPairs(
  List<CheckedEntry> entries,
  List<CheckedConversion> conversions,
) sync* {
  final byId = {for (final entry in entries) entry.id: entry};
  final converted = <String, List<CheckedConversion>>{};
  for (final conversion in conversions) {
    (converted[conversion.outId] ??= []).add(conversion);
  }
  final told = <String>{};
  for (final leg in entries) {
    if (leg.isDeleted || leg.peerId == null) continue;
    if (byId[leg.peerId]?.peerId == leg.id && told.contains(leg.id)) continue;
    final other = byId[leg.peerId];
    if (other == null) {
      told.add(leg.id);
      yield [leg.id];
      continue;
    }
    final of = [...?converted[leg.id], ...?converted[other.id]];
    final isRight =
        other.peerId == leg.id &&
        !other.isDeleted &&
        leg.amount.sign * other.amount.sign == -1 &&
        _coversRight(leg, other, byId) &&
        of.length == (leg.currency == other.currency ? 0 : 1) &&
        of.every(
          (one) =>
              {one.outId, one.intoId}.containsAll([leg.id, other.id]) &&
              byId[one.outId]!.amount < 0,
        );
    if (isRight) continue;
    told.addAll([leg.id, other.id]);
    yield [leg.id, other.id];
  }
  for (final conversion in conversions) {
    final out = byId[conversion.outId];
    if (told.contains(conversion.outId)) continue;
    // Between entries that are gone it changes nothing, and nobody could open
    // or delete anything to be rid of it.
    if ([out, byId[conversion.intoId]].every((one) => one?.isDeleted ?? true)) {
      continue;
    }
    if (out == null || out.isDeleted || out.peerId == null) {
      yield [
        for (final id in [conversion.outId, conversion.intoId])
          if (byId.containsKey(id)) id,
      ];
    }
  }
}
