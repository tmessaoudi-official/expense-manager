import 'package:engines/src/insights/typical.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/series/expected.dart';
import 'package:engines/src/series/recurrence.dart';
import 'package:engines/src/series/series.dart';
import 'package:engines/src/time/day.dart';
import 'package:engines/src/time/month.dart';

enum ProofState { pending, verified, notConfirmed, reversed }

/// What the payments say of something the user did (`ENG-019`). It is worked
/// out from the ledger each time, and kept nowhere.
final class Proof {
  const new({
    required this.state,
    required this.baseline,
    required this.startedOn,
    required this.realised,
    required this.times,
    this.isAbout = false,
    this.checkAfter,
    this.verifiedOn,
    this.reversedOn,
    this.isBackKnownLate = false,
  });

  final ProofState state;

  /// What it cost each time, or the difference of a price that went down.
  final Money baseline;

  /// The amounts differed: [baseline] is what is usual.
  final bool isAbout;
  final Day startedOn;

  /// The last day of the wait.
  final Day? checkAfter;
  final Day? verifiedOn;

  /// The day it was charged again.
  final Day? reversedOn;

  /// All that was charged again was old already when it was written down: it
  /// counts, and it is no news (`GRD-016`).
  final bool isBackKnownLate;

  /// What was not paid so far, [times] in all.
  final Money realised;
  final int times;
}

/// How long after a date a charge can still come.
const daysToProve = 10;

/// How many payments say what a bill that differs costs.
const paymentsOfBaseline = 6;

/// Whether [series] is over for good since the user ended it (rules 2 to 4).
/// [dates] are those that [follow] gave, with [payments]: what settles one of
/// them is no new charge. What settles a contract that was there already is not
/// among [payments]. Null when it goes on, or when nothing was to come.
Proof? proofOfEnd(
  Series series,
  Iterable<DueDate> dates,
  Iterable<Settlement> payments, {
  required Day today,
}) {
  final endedOn = series.endedOn;
  if (endedOn == null) return null;
  final last = _aYearAfter(endedOn);
  // As it would have gone on, with the terms that were agreed for later. A
  // date of a trial, or one that was skipped, would have cost nothing.
  final open = Series(id: series.id, terms: series.terms);
  final dues = [
    for (final day in open.days(until: last))
      if (day > endedOn &&
          !open.termsOn(day).isTrialOn(day) &&
          series.said[day] is! Skipped)
        day,
  ];
  if (dues.isEmpty) return null;
  final terms = open.termsOn(dues.first);
  final checkAfter = dues.first.addDays(daysToProve);
  // One more charge is of the date it pays, or at another price that was
  // agreed: of before, or for later. Only a price that says something about an
  // amount can tell the second.
  final agreed = {
    open.termsOn(endedOn),
    for (final day in dues) open.termsOn(day),
  };
  bool isOneMore(Settlement one) =>
      _isOneMore(one, series, open.termsOn(_nearest(dues, one.day))) ||
      agreed.any(
        (terms) =>
            !terms.isAmountVariable &&
            [
              one.amount,
              ?one.charged,
            ].any((paid) => paid.currency.code == terms.price.currency.code) &&
            _isOneMore(one, series, terms),
      );
  final own = {
    for (final date in dates)
      if (date.paidBy case final one?) one.id,
  };
  final again = [
    for (final one in payments)
      if (one.day > endedOn && one.day <= last && one.day <= today)
        if (!own.contains(one.id) && isOneMore(one)) one,
  ];
  final back = again
      .map((one) => one.day)
      .fold<Day?>(null, (a, b) => a == null || b < a ? b : a);
  final usual = _usual(dates, terms);
  Money costOf(Terms one) =>
      one.isAmountVariable ? usual ?? one.price : one.price;
  final baseline = costOf(terms);
  Proof proof(ProofState state, [bool Function(Day day)? isSpared]) {
    // No sum mixes currencies: a later price in another one is left out.
    final spared = [
      for (final day in dues)
        if (isSpared != null && isSpared(day))
          if (open.termsOn(day) case final one
              when one.price.currency.code == baseline.currency.code)
            one,
    ];
    return Proof(
      state: state,
      baseline: baseline,
      isAbout: [terms, ...spared].any((one) => one.isAmountVariable),
      startedOn: endedOn,
      checkAfter: checkAfter,
      verifiedOn: state == .verified || state == .reversed
          ? checkAfter.addDays(1)
          : null,
      reversedOn: state == .reversed ? back : null,
      isBackKnownLate: again.isNotEmpty && again.every((one) => one.isHistory),
      realised: Money.sum(spared.map(costOf), baseline.currency),
      times: spared.length,
    );
  }

  if (back != null && back <= checkAfter) return proof(.notConfirmed);
  if (today <= checkAfter) return proof(.pending);
  if (back == null) return proof(.verified, (day) => day <= today);
  // The date that this charge pays was not spared.
  final paid = _nearest(dues, back);
  return proof(.reversed, (day) => day < paid);
}

/// Each time the price of [series] went down, and what the payments since say
/// (rule 5). A price that was never paid was a slip, not a price.
List<Proof> proofsOfPrice(
  Series series,
  Iterable<DueDate> dates, {
  required Day today,
}) {
  final proofs = <Proof>[];
  for (final (at, now) in series.terms.indexed.skip(1)) {
    final before = series.terms[at - 1];
    if (now.recurrence != before.recurrence ||
        now.price.currency.code != before.price.currency.code ||
        [
          now,
          before,
        ].any((one) => one.isAmountVariable || one.isChargeUnknown) ||
        now.price >= before.price ||
        !dates.any(
          (date) => date.terms == before && _isAt(date, before.price),
        )) {
      continue;
    }
    final later = [
      for (final one
          in series.terms
              .skip(at)
              .takeWhile(
                (one) =>
                    one.price.currency.code == now.price.currency.code &&
                    one.price <= now.price,
              ))
        one,
    ];
    final until = _aYearAfter(now.from);
    final since = [
      for (final date in dates)
        if (date.paidBy != null &&
            date.day >= now.from &&
            date.day < until &&
            !date.isInTrial &&
            later.contains(date.terms))
          date,
    ];
    final lower = [
      for (final date in since)
        if (_isAt(date, date.price)) date,
    ];
    final baseline = before.price - now.price;
    proofs.add(
      Proof(
        state: lower.isNotEmpty
            ? .verified
            : since.isEmpty
            ? .pending
            : .notConfirmed,
        baseline: baseline,
        startedOn: now.from,
        verifiedOn: lower.firstOrNull?.paidBy!.day,
        realised: baseline.share(lower.length, 1),
        times: lower.length,
      ),
    );
  }
  return proofs;
}

/// Money that was charged twice: it counts once, when it is back (rule 6).
Proof proofOfRefund(Money money, {required Day on, required Day? backOn}) =>
    Proof(
      state: backOn == null ? .pending : .verified,
      baseline: money,
      startedOn: on,
      verifiedOn: backOn,
      realised: backOn == null ? Money.zero(money.currency) : money,
      times: backOn == null ? 0 : 1,
    );

/// What is confirmed in all, one sum for each currency.
List<Money> confirmed(Iterable<Proof> proofs) {
  final sums = <String, Money>{};
  for (final one in proofs) {
    if (one.state != .verified) continue;
    final code = one.realised.currency.code;
    final sum = sums[code];
    sums[code] = sum == null ? one.realised : sum + one.realised;
  }
  return [...sums.values];
}

/// The one of [days] that is nearest to [day], the first of two.
Day _nearest(List<Day> days, Day day) => days.reduce(
  (a, b) => b.daysSince(day).abs() < a.daysSince(day).abs() ? b : a,
);

/// The same day a year later, or the last one of its month.
Day _aYearAfter(Day day) => dayIn(Month.of(day).plus(12), day.day);

bool _isAt(DueDate date, Money price) => switch (date.charged) {
  final charged? => !isPriceChange(charged, price),
  null => false,
};

/// Whether [one] looks like one more charge of [series], from any account.
bool _isOneMore(Settlement one, Series series, Terms terms) => settles(
  one,
  Expected(
    id: series.id,
    dueOn: one.day,
    amount: terms.price,
    accountId: one.accountId,
    toAccountId: terms.toAccountId,
    payeeId: terms.payeeId,
    isIncome: series.isIncome,
    isAmountVariable: terms.isAmountVariable,
    toleranceBp: terms.toleranceBp,
    refused: series.refused,
  ),
);

Money? _usual(Iterable<DueDate> dates, Terms terms) {
  final charged = [
    for (final date in dates)
      // What a fixed price took says nothing of one that varies.
      if (date.charged case final one? when date.terms.isAmountVariable)
        if (one.currency.code == terms.price.currency.code) one,
  ];
  final last = charged.skip(
    charged.length > paymentsOfBaseline
        ? charged.length - paymentsOfBaseline
        : 0,
  );
  return switch (Usual.of(last, enough: 1)) {
    Typical(:final median) => median,
    NotEnough() => null,
  };
}
