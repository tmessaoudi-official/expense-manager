import 'package:engines/src/money/money.dart';
import 'package:engines/src/series/series.dart';
import 'package:engines/src/time/day.dart';

enum FlowKind {
  /// A bill, or money that goes where it is not to be spent.
  out,

  /// The user's own money comes from there.
  moveIn,

  /// The user counts on it.
  sureIncome,

  /// Never added to anything.
  otherIncome,
}

/// Money that is expected to move in a pocket.
final class PocketFlow {
  const new({
    required this.kind,
    required this.day,
    required this.amount,
    this.isEstimate = false,
    this.date,
  });

  final FlowKind kind;
  final Day day;

  /// Above zero, in the currency of the pocket. Null when nobody knows it: a
  /// price in another currency, that was never paid and has no rate.
  final Money? amount;

  /// The price varies, or was converted.
  final bool isEstimate;

  /// Where it comes from. Null for one that is only tried.
  final DueDate? date;
}

/// What a planned date does to the pockets, by the code of their currency.
/// [codeOf] tells the currency of an account whose money can be spent, and null
/// for another: a move between two accounts of a pocket changes nothing of it.
/// [convert] gives the worth of a price at the reference rate, or null. The
/// dates of a series are all of them, the oldest first.
Map<String, List<PocketFlow>> pocketFlows(
  Iterable<({List<DueDate> dates, bool isSure})> all, {
  required String? Function(String accountId) codeOf,
  required Money? Function(Money price, String code) convert,
}) {
  final flows = <String, List<PocketFlow>>{};
  for (final (:dates, :isSure) in all) {
    for (final date in dates) {
      if (!date.isOpen) continue;
      final terms = date.terms;
      final code = codeOf(terms.accountId);
      final other = switch (terms.toAccountId) {
        final to? => codeOf(to),
        null => null,
      };
      if (terms.toAccountId != null && code == other) continue;
      void add(String code, FlowKind kind, {Money? last}) {
        final isKnown = date.price.currency.code == code;
        (flows[code] ??= []).add(
          PocketFlow(
            kind: kind,
            day: date.day,
            amount: isKnown
                ? date.price
                : last?.currency.code == code
                ? last
                : convert(date.price, code),
            isEstimate: !isKnown || terms.isAmountVariable,
            date: date,
          ),
        );
      }

      if (code != null) {
        final isIncome = date.series.isIncome;
        add(
          code,
          !isIncome
              ? .out
              : isSure
              ? .sureIncome
              : .otherIncome,
          // What the account gave the last time says more than a rate.
          last: _lastPaid(dates, date),
        );
      }
      if (other != null) add(other, .moveIn);
    }
  }
  for (final one in flows.values) {
    one.sort((a, b) => a.day.compareTo(b.day));
  }
  return flows;
}

/// What moved for the last date that was paid at the same price as [open].
Money? _lastPaid(List<DueDate> dates, DueDate open) => dates.reversed
    .where((date) => date.paidBy != null && date.price == open.price)
    .firstOrNull
    ?.paidBy
    ?.amount;
