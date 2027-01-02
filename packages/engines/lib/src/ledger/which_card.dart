import 'package:engines/src/ledger/account_limits.dart';
import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';
import 'package:engines/src/time/month.dart';

/// An account that can pay, as it stands without the purchase (`LED-019`).
final class PayingAccount {
  const new({
    required this.id,
    required this.type,
    required this.spent,
    this.balance,
    this.limits,
    this.hasRest = false,
    this.untils = const [],
    this.mustBeUsed = false,
    this.fee,
    this.hasPaidSuch = false,
  });

  final String id;
  final AccountType type;

  /// What its purchases of that day took from it, zero or more.
  final Money spent;

  /// What it holds on that day. Null when that is not known.
  final Money? balance;
  final AccountLimits? limits;

  /// Another account pays what this one does not.
  final bool hasRest;

  /// What is left with a last day, in any order.
  final List<({Day until, Money left})> untils;

  /// Its card was not used yet this month, and the account asks for it.
  final bool mustBeUsed;

  /// What a month without it costs, when that is known.
  final Money? fee;

  /// It paid such a purchase in the last year: see `ENG-040` rule 3.
  final bool hasPaidSuch;

  /// It is not made for every purchase.
  bool get _isLimited => limits?.dayMostMinor != null || limits?.onlyAt != null;
}

/// Something to know of an account before paying with it.
sealed class PayReason {
  const new();
}

/// What is left can be used until a day.
final class LostAfter extends PayReason {
  const new(this.left, this.until);
  final Money left;
  final Day until;
}

/// Its card must still be used this month. The fee is null when not known.
final class MustBeUsed extends PayReason {
  const new(this.fee);
  final Money? fee;
}

/// What it still pays that day.
final class PaysThatDay extends PayReason {
  const new(this.left);
  final Money left;
}

/// The only places where its money works.
final class WorksOnlyAt extends PayReason {
  const new(this.place);
  final String place;
}

/// It pays nothing that day, and why.
final class PaysNothing extends PayReason {
  const new(this.reason);
  final LimitReason reason;
}

/// It never paid such a purchase.
final class NeverPaidSuch extends PayReason {
  const new();
}

/// It cannot pay all of it, and no other account pays the rest.
final class PaysLess extends PayReason {
  const new(this.pays);
  final Money pays;
}

/// An account with all its reasons. One of them may speak for it.
typedef PayChoice = ({String id, List<PayReason> reasons, bool isFirst});

/// For how many days ahead a last day is a reason to hurry.
const _soonDays = 60;

/// The [accounts], of one currency and in the order of the user, in the order
/// to pay a purchase with, [amount] being null until it is typed (`ENG-040`).
/// The first one has a reason to be it when its `isFirst` says so.
List<PayChoice> whichCard(
  List<PayingAccount> accounts, {
  required Day day,
  required Day today,
  Money? amount,
}) {
  final isThisMonth = Month.of(day) == Month.of(today);
  final placed =
      [
        for (final (index, one) in accounts.indexed)
          (
            index,
            _place(
              one,
              day: day,
              today: today,
              amount: amount,
              isThisMonth: isThisMonth,
            ),
          ),
      ]..sort((a, b) {
        final (first, second) = (a.$2, b.$2);
        final ranks = first.rank.index.compareTo(second.rank.index);
        if (ranks != 0) return ranks;
        final within = switch (first.rank) {
          _Rank.soonLost => first.until!.compareTo(second.until!),
          // The dearest first, and one that is not known last.
          _Rank.mustBeUsed => switch ((first.fee, second.fee)) {
            (final one?, final other?) => other.compareTo(one),
            (null, null) => 0,
            (null, _) => 1,
            (_, null) => -1,
          },
          _ => 0,
        };
        return within != 0 ? within : a.$1.compareTo(b.$1);
      });
  return [
    for (final (_, one) in placed)
      (
        id: one.id,
        reasons: one.reasons,
        isFirst: switch (one.rank) {
          .soonLost || .mustBeUsed || .limited => true,
          .other || .heldBack || .cannot => false,
        },
      ),
  ];
}

enum _Rank { soonLost, mustBeUsed, limited, other, heldBack, cannot }

typedef _Placed = ({
  String id,
  _Rank rank,
  List<PayReason> reasons,
  Day? until,
  Money? fee,
});

_Placed _place(
  PayingAccount one, {
  required Day day,
  required Day today,
  required Money? amount,
  required bool isThisMonth,
}) {
  final limits = one.limits;
  final none = Money.zero(one.spent.currency);
  final left = limits?.leftOn(day, spent: one.spent);
  // What a card without limits spent may be taken later.
  final balance = one.type == .card && limits == null ? null : one.balance;
  final closed = limits?.closedOn(day);
  final nothing = switch ((left, balance)) {
    (final left?, _) when left.isZero => closed ?? LimitReason.dayMost,
    (_, final balance?) when balance <= none => LimitReason.balance,
    _ => null,
  };
  final pays = switch ((left, balance)) {
    (final left?, final balance?) => left < balance ? left : balance,
    (final one, final other) => one ?? other,
  };
  final isShort =
      amount != null && !one.hasRest && pays != null && pays < amount;
  final isStrange = one._isLimited && !one.hasPaidSuch;
  final soon = [
    for (final of in one.untils)
      if (of.until >= day &&
          of.until >= today &&
          !of.left.isZero &&
          !of.left.isNegative)
        if (of.until <= day.addDays(_soonDays)) of,
  ]..sort((a, b) => a.until.compareTo(b.until));
  final mustBeUsed = one.mustBeUsed && isThisMonth;
  return (
    id: one.id,
    rank: nothing != null
        ? .cannot
        : isShort || isStrange
        ? .heldBack
        : soon.isNotEmpty
        ? .soonLost
        : mustBeUsed
        ? .mustBeUsed
        : one._isLimited
        ? .limited
        : .other,
    until: soon.firstOrNull?.until,
    fee: one.fee,
    reasons: [
      if (nothing != null) PaysNothing(nothing),
      if (nothing == null && isShort) PaysLess(pays),
      for (final of in soon) LostAfter(of.left, of.until),
      if (mustBeUsed) MustBeUsed(one.fee),
      if (nothing == null && !isShort && left != null) PaysThatDay(left),
      if (limits?.onlyAt case final place?) WorksOnlyAt(place),
      if (nothing == null && isStrange) const NeverPaidSuch(),
    ],
  );
}
