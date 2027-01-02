import 'package:engines/src/money/money.dart';
import 'package:engines/src/series/series.dart';
import 'package:engines/src/time/day.dart';

enum FlowKind {
  /// A bill, or money that goes where it is not to be spent.
  out,

  /// The user's own money comes from there.
  moveIn,

  /// It goes to another account of the pocket, and arrives on a later day.
  moveOut,

  /// The user counts on it.
  sureIncome,

  /// Never added to anything.
  otherIncome,

  /// An income whose day has come, that the balance counts until the user tells
  /// its amount (`ENG-035`).
  toCheck,
}

/// Money that is expected to move in a pocket.
final class PocketFlow {
  const new({
    required this.kind,
    required this.day,
    required this.amount,
    this.careful,
    this.isEstimate = false,
    this.isLate = false,
    this.seriesId,
    this.date,
    this.entryId,
    this.leavesOn,
  });

  final FlowKind kind;
  final Day day;

  /// Above zero, in the currency of the pocket. Null when nobody knows it: a
  /// price in another currency, that was never paid and has no rate.
  final Money? amount;

  /// The most that a bill can be when that is above [amount], or the least that
  /// an income can be when that is below it.
  final Money? careful;

  /// What it does to what can be spent (`ENG-009` rule 12).
  Money? get counted => careful ?? amount;

  /// The price varies, or was converted.
  final bool isEstimate;

  /// An income whose amount is asked for, and that the balance does not hold.
  final bool isLate;

  /// Where it comes from: a date of a series, or an entry that is dated in the
  /// days to come. Neither for one that is only tried.
  final String? seriesId;
  final DueDate? date;
  final String? entryId;

  /// The day it leaves another account of the same pocket.
  final Day? leavesOn;
}

/// An entry that the user dated after today, with what it moves on its account:
/// null while no rate is known. The other account is the one at the other end
/// of a transfer, with its own day there: a balance may hold that end already.
typedef Dated = ({
  String id,
  Day day,
  String accountId,
  String? other,
  Day? otherDay,
  Money? amount,
  bool isOut,
  bool isIncome,
});

/// What the planned dates do to the pockets, by the code of their currency, and
/// what the entries that are [ahead] do. [codeOf] tells the currency of an
/// account whose money can be spent, and null for another: a move between two
/// accounts of a pocket changes nothing of it. [convert] gives the worth of a
/// price at the reference rate, or null. The dates of a series are all of them,
/// the oldest first. The income of those that are [estimated] is counted,
/// and that of those that are [late] is no more waited for. The balances are
/// those of [today]. When it [isEachMove] that is asked for, a move leaves its
/// account even for another one of its currency, and arrives nowhere.
Map<String, List<PocketFlow>> pocketFlows(
  Iterable<({String id, List<DueDate> dates, bool isSure})> all, {
  required String? Function(String accountId) codeOf,
  required Money? Function(Money price, String code) convert,
  required Day today,
  Iterable<Dated> ahead = const [],
  Set<(String, Day)> estimated = const {},
  Set<(String, Day)> late = const {},
  bool isEachMove = false,
}) {
  final flows = <String, List<PocketFlow>>{};
  for (final (:id, :dates, :isSure) in all) {
    for (final date in dates) {
      if (!date.isOpen) continue;
      final terms = date.terms;
      final code = codeOf(terms.accountId);
      final other = switch (terms.toAccountId) {
        final to? when !isEachMove => codeOf(to),
        _ => null,
      };
      if (terms.toAccountId != null && code == other) continue;
      void add(String code, FlowKind kind, {Money? last}) {
        final isKnown = date.price.currency.code == code;
        final amount = isKnown
            ? date.price
            : last?.currency.code == code
            ? last
            : convert(date.price, code);
        final most = terms.isTrialOn(date.day) ? null : terms.careful;
        final careful = amount == null || most == null
            ? null
            : isKnown
            ? most
            : convert(most, code);
        final isWorse = switch (kind) {
          .out => careful != null && careful > amount!,
          .toCheck || .sureIncome => careful != null && careful < amount!,
          _ => false,
        };
        (flows[code] ??= []).add(
          PocketFlow(
            kind: kind,
            day: date.day,
            amount: amount,
            careful: isWorse ? careful : null,
            isEstimate: !isKnown || terms.isAmountVariable,
            isLate: date.series.isIncome && late.contains((id, date.day)),
            seriesId: id,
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
              : estimated.contains((id, date.day))
              ? .toCheck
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
  for (final one in ahead) {
    final code = codeOf(one.accountId);
    if (code == null) continue;
    final isInside = switch (one.other) {
      final other? => codeOf(other) == code,
      null => false,
    };
    // Unless it is on its way for some days, it changes nothing.
    if (isInside && one.otherDay == one.day) continue;
    // The balance holds it twice until it leaves: it is not there to spend.
    final isTwice = isInside && one.otherDay! <= today;
    (flows[code] ??= []).add(
      PocketFlow(
        kind: one.isOut
            ? (isInside && !isTwice ? .moveOut : .out)
            : one.isIncome
            ? .sureIncome
            : .moveIn,
        day: one.day,
        amount: one.amount?.abs(),
        entryId: one.id,
        leavesOn: isInside && !one.isOut ? one.otherDay : null,
      ),
    );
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
