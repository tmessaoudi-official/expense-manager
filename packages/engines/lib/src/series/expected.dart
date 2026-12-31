/// What is expected, and the payment that settles it (`ENG-008`).
library;

import 'package:engines/src/money/exact.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/series/recurrence.dart';
import 'package:engines/src/time/day.dart';

/// How long before today what comes is worked out (`ENG-008` rule 2).
const daysAhead = 90;

/// How long an expected payment stays due before it is missed.
const daysDue = 5;

/// How far from its day a payment can be, before and after.
const daysEarly = 5;
const daysLate = 10;

/// How far its amount can be when nobody says otherwise: wide enough for a
/// price that rose.
const defaultToleranceBp = 3000;

enum ExpectedState { upcoming, due, missed, paid, skipped }

/// Where an expected payment is today. It is worked out each time: a state that
/// is kept would be wrong the next day (`ENG-008` rule 3).
ExpectedState expectedState(
  Day dueOn, {
  required Day today,
  bool isPaid = false,
  bool isSkipped = false,
}) => switch (today.daysSince(dueOn)) {
  _ when isPaid => .paid,
  _ when isSkipped => .skipped,
  < 0 => .upcoming,
  <= daysDue => .due,
  _ => .missed,
};

/// An expected payment that nothing has settled yet.
final class Expected {
  const new({
    required this.id,
    required this.dueOn,
    required this.amount,
    required this.accountId,
    this.toAccountId,
    this.payeeId,
    this.isIncome = false,
    this.isAmountVariable = false,
    this.careful,
    this.isBounded = false,
    this.toleranceBp = defaultToleranceBp,
    this.refused = const {},
  });

  final String id;
  final Day dueOn;

  /// In the currency it is charged in, above zero.
  final Money amount;
  final String accountId;

  /// Where it goes, for a transfer. It has no payee then.
  final String? toAccountId;
  final String? payeeId;
  final bool isIncome;

  /// It differs each time: how far it can be is not told by [toleranceBp].
  final bool isAmountVariable;

  /// The least or the most that one that varies can be (`ENG-035`).
  final Money? careful;

  /// The app asks for the amount: one that is far from what is usual is
  /// something else. Else the amount of what varies says nothing.
  final bool isBounded;

  /// How far the amount can be, in hundredths of a percent.
  final int toleranceBp;

  /// The payments that never settle it by themselves: the user said so.
  final Set<String> refused;

  /// Whether the amount of [one] can be its own. When it is not known in the
  /// currency it is charged in, who and when decide.
  bool takes(Settlement one) {
    final charged = one.chargedAs(this);
    if (charged == null) return true;
    if (isAmountVariable) return !isBounded || _isUsual(charged, this);
    final away = BigInt.from((charged - amount).abs().minor);
    return away * BigInt.from(10000) <=
        BigInt.from(amount.minor) * BigInt.from(toleranceBp);
  }
}

/// A payment, or a transfer, that may settle one.
final class Settlement {
  const new({
    required this.id,
    required this.day,
    required this.amount,
    required this.accountId,
    this.charged,
    this.toAccountId,
    this.payeeId,
    this.categoryId,
    this.isIncome = false,
    this.isHistory = false,
    this.isEstimated = false,
  });

  final String id;
  final Day day;

  /// It was old already when it was written down.
  final bool isHistory;

  /// What moved on the account, above zero.
  final Money amount;

  /// What the merchant charged in another currency, above zero.
  final Money? charged;

  /// [amount] was worked out with a reference rate: the account did not say it.
  final bool isEstimated;
  final String accountId;
  final String? toAccountId;
  final String? payeeId;

  /// Null when it has several too.
  final String? categoryId;
  final bool isIncome;

  /// What was charged in the currency of [expected]. Null when nobody knows.
  Money? chargedAs(Expected expected) => [?charged, amount]
      .where((one) => one.currency.code == expected.amount.currency.code)
      .firstOrNull;
}

/// Whether [one] can be what was [expected] (`ENG-008` rule 4).
bool settles(Settlement one, Expected expected) {
  final late = one.day.daysSince(expected.dueOn);
  final isTo = expected.toAccountId;
  return !expected.refused.contains(one.id) &&
      one.accountId == expected.accountId &&
      one.isIncome == expected.isIncome &&
      late >= -daysEarly &&
      late <= daysLate &&
      one.toAccountId == isTo &&
      (isTo != null ||
          expected.payeeId != null && one.payeeId == expected.payeeId) &&
      expected.takes(one);
}

/// From half of what is usual to twice that, and up to the careful amount.
bool _isUsual(Money charged, Expected expected) {
  final given = BigInt.from(charged.minor);
  final usual = BigInt.from(expected.amount.minor);
  final careful = expected.careful;
  return (given * BigInt.two >= usual ||
          careful != null && charged >= careful) &&
      (given <= usual * BigInt.two || careful != null && charged <= careful);
}

/// Which payment settles which: the identifier of each [Expected] that found
/// its own. Those of the very amount go together first, so that two contracts
/// with one company are not taken for each other; then the nearest in days,
/// then the oldest (rule 5).
Map<String, Settlement> settle(
  Iterable<Expected> expected,
  Iterable<Settlement> payments,
) {
  // Years of payments are looked at: each one beside what is expected of the
  // same account and the same payee only.
  (String, String) place(String from, String? to, String? payee) =>
      (from, to ?? 'payee $payee');
  final alike = <(String, String), List<Expected>>{};
  for (final due in expected) {
    (alike[place(due.accountId, due.toAccountId, due.payeeId)] ??= []).add(due);
  }
  final pairs =
      [
        for (final (at, one) in payments.indexed)
          for (final due
              in alike[place(one.accountId, one.toAccountId, one.payeeId)] ??
                  const <Expected>[])
            if (settles(one, due))
              (
                due: due,
                one: one,
                at: at,
                away: one.day.daysSince(due.dueOn).abs(),
                exact: one.chargedAs(due)?.minor == due.amount.minor ? 0 : 1,
              ),
      ]..sort((a, b) {
        for (final order in [
          a.exact.compareTo(b.exact),
          a.away.compareTo(b.away),
          a.due.dueOn.compareTo(b.due.dueOn),
          a.at.compareTo(b.at),
          a.due.id.compareTo(b.due.id),
        ]) {
          if (order != 0) return order;
        }
        return 0;
      });
  final found = <String, Settlement>{};
  final used = <String>{};
  for (final (:due, :one, at: _, away: _, exact: _) in pairs) {
    if (found.containsKey(due.id) || !used.add(one.id)) continue;
    found[due.id] = one;
  }
  return found;
}

/// How much more was charged than the price that was accepted, in hundredths
/// of a percent, both in the currency of the merchant (rule 7). Null when there
/// was no price.
int? priceChangeBp(Money charged, Money baseline) =>
    baseline.isZero ? null : _changeBp(charged, baseline);

/// Whether a price is worth telling (rule 9): at least 2 %, or one whole unit.
bool isPriceChange(Money charged, Money baseline) {
  final change = priceChangeBp(charged, baseline);
  return change != null &&
      (change.abs() >= 200 ||
          BigInt.from((charged - baseline).abs().minor) >=
              powerOfTen(charged.currency.storageExponent));
}

int _changeBp(Money now, Money before) => checkedInt(
  divideHalfToEven(
    BigInt.from((now - before).minor) * BigInt.from(10000),
    BigInt.from(before.minor),
  ),
);

/// What a payment abroad cost: asked by the merchant, taken from the account.
typedef Abroad = ({Money charged, Money paid});

/// What the exchange rate alone changed since the payment before, in
/// hundredths of a percent (rule 8). It is never a price.
int? fxEffectBp(Abroad now, Abroad before) {
  final isSame =
      now.charged.currency.code == before.charged.currency.code &&
      now.paid.currency.code == before.paid.currency.code;
  if (!isSame ||
      now.charged.currency.code == now.paid.currency.code ||
      [now.charged, before.charged, before.paid].any((one) => one.isZero)) {
    return null;
  }
  // The two rates are compared as whole numbers: each amount paid is multiplied
  // by what the other was charged.
  BigInt product(Money paid, Money charged) =>
      BigInt.from(paid.minor) * BigInt.from(charged.minor);
  final rate = product(now.paid, before.charged);
  final was = product(before.paid, now.charged);
  return checkedInt(divideHalfToEven((rate - was) * BigInt.from(10000), was));
}

/// The last day to cancel (rule 10), from [today] on: the first one that is not
/// gone. Null when nobody knows how long before it must be asked, or when
/// nothing comes any more.
Day? cancelBy(
  Recurrence recurrence, {
  required Day anchor,
  required Day today,
  required int? noticeDays,
  Day? commitmentEndsOn,
}) {
  if (noticeDays == null) return null;
  final least = today.addDays(noticeDays);
  final end = commitmentEndsOn != null && commitmentEndsOn >= least
      ? commitmentEndsOn
      : recurrence.after(least.addDays(-1), anchor: anchor);
  return end?.addDays(-noticeDays);
}

/// The price on [day] of what has a trial (rule 11).
Money priceOn(
  Day day, {
  required Money price,
  Day? trialEndsOn,
  Money? afterTrial,
}) => trialEndsOn != null && day > trialEndsOn ? afterTrial ?? price : price;
