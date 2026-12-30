/// INS-007 and INS-008: what is odd among the last payments.
library;

import 'package:engines/src/insights/typical.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// A payment outside to somebody, for what it cost once what came back is
/// taken off. One that waits for a rate is none, nor is a fee.
final class Charge {
  const new({
    required this.id,
    required this.day,
    required this.cost,
    required this.payeeId,
    required this.accountId,
    this.isHistory = false,
    this.isOccasional = false,
  });

  final String id;
  final Day day;

  /// Above zero, in the currency of the account.
  final Money cost;
  final String payeeId;
  final String accountId;

  /// Recorded long after its day: it counts, and nobody is told of it
  /// (`GRD-016`).
  final bool isHistory;

  /// Out of the usual spending (`LED-013`).
  final bool isOccasional;
}

/// Something worth a look, with the [charges] it is about, oldest first.
sealed class OddCharge {
  const new(this.charges);

  final List<Charge> charges;

  /// The one that made it odd.
  Charge get last => charges.last;
}

/// Much more than usual at that payee.
final class UnusualAmount extends OddCharge {
  new(Charge charge, this.before, this.typical, {this.occasional})
    : super([charge]);

  /// The payments that say what is usual there, oldest first.
  final List<Charge> before;
  final Typical typical;

  /// See [UsualBefore].
  final Money? occasional;
}

/// What is usual at a payee, with the payments that say so, oldest first. What
/// was occasional among them is no part of it, and is told beside it
/// (`LED-013`). Null when nothing was.
typedef UsualBefore = ({List<Charge> charges, Usual usual, Money? occasional});

/// [earlier] are the payments to one payee in one currency, in the order they
/// were made.
UsualBefore usualBefore(List<Charge> earlier) {
  final charges = <Charge>[];
  final others = <Money>[];
  // Those that came before the first that counts, of the ones just seen.
  var older = 0;
  for (final one in earlier.reversed) {
    if (one.isOccasional) {
      others.add(one.cost);
    } else if (charges.length < Usual.mostPayments) {
      charges.add(one);
      older = others.length;
    } else {
      break;
    }
  }
  final among = others.take(older);
  return (
    charges: [...charges.reversed],
    usual: Usual.of([for (final one in charges) one.cost]),
    occasional: among.isEmpty ? null : Money.sum(among, among.first.currency),
  );
}

/// The same amount twice, or more, within two days.
final class SameAgain extends OddCharge {
  const new(super.charges);
}

/// For how many days it is told.
const daysTold = 30;

/// How far apart two payments can be and still be one charged twice.
const _daysBetween = 2;

/// How long before a payment the same amount makes it a habit.
const daysOfHabit = 14;

/// The newest first. [all] are the payments to the payees of the last
/// [daysTold] days, in the order they were made: those of these days and of the
/// [daysOfHabit] before them, and before those the last
/// [Usual.mostPayments] of each payee in each currency that are not occasional,
/// with the occasional ones among them.
/// A payment is judged by those before it, never by itself or by what came
/// later.
List<OddCharge> oddCharges(Iterable<Charge> all, {required Day today}) {
  final since = today.addDays(1 - daysTold);
  bool isTold(Charge charge) =>
      charge.day >= since && charge.day <= today && !charge.isHistory;

  final byPayee = <(String, String), List<Charge>>{};
  final alike = <(String, String, String, int), List<Charge>>{};
  for (final charge in all) {
    if (charge.day > today) continue;
    final code = charge.cost.currency.code;
    (byPayee[(charge.payeeId, code)] ??= []).add(charge);
    (alike[(charge.payeeId, charge.accountId, code, charge.cost.minor)] ??= [])
        .add(charge);
  }
  final odd = <OddCharge>[
    for (final same in alike.values)
      for (final group in _close(same))
        if (group.every(isTold) && !_isHabit(same, group)) SameAgain(group),
    for (final charges in byPayee.values) ..._unusual(charges, isTold),
  ];
  // Two that are told of the same day stay in the order above.
  final order = {for (final (at, one) in odd.indexed) one: at};
  return odd..sort((a, b) {
    final byDay = b.last.day.compareTo(a.last.day);
    return byDay != 0 ? byDay : order[a]!.compareTo(order[b]!);
  });
}

Iterable<UnusualAmount> _unusual(
  List<Charge> charges,
  bool Function(Charge) isTold,
) sync* {
  for (final (at, charge) in charges.indexed) {
    if (charge.isOccasional || !isTold(charge)) continue;
    final (charges: before, :usual, :occasional) = usualBefore(
      charges.sublist(0, at),
    );
    if (usual is Typical && usual.isMuchMore(charge.cost)) {
      yield UnusualAmount(charge, before, usual, occasional: occasional);
    }
  }
}

/// The groups of two or more in which each is at most [_daysBetween] days
/// after the one before it.
Iterable<List<Charge>> _close(List<Charge> same) sync* {
  var group = <Charge>[];
  for (final charge in same) {
    if (group.isNotEmpty &&
        charge.day.daysSince(group.last.day) > _daysBetween) {
      if (group.length > 1) yield group;
      group = [];
    }
    group.add(charge);
  }
  if (group.length > 1) yield group;
}

/// Bread each morning costs the same: on two other days of the two weeks
/// before, that amount was paid there too.
bool _isHabit(List<Charge> same, List<Charge> group) {
  final last = group.last.day;
  final pair = {for (final one in group.skip(group.length - 2)) one.day};
  return {
        for (final one in same)
          if (one.day <= last &&
              last.daysSince(one.day) <= daysOfHabit &&
              !pair.contains(one.day))
            one.day,
      }.length >
      1;
}
