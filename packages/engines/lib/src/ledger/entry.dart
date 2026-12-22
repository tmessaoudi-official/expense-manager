import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// Why an entry cannot be saved.
enum EntryProblem {
  /// No amount.
  nothing,

  /// More than [largestAmount]: a slip, and sums must stay in 64 bits.
  tooLarge,
  splitsDoNotAddUp,

  /// A part of a purchase that gives money back, or the reverse.
  splitOnTheOtherSide,
  mixedCurrencies,
  sameAccount,

  /// What arrived is not what left, in one currency: the gap is a fee, which is
  /// a transaction of its own.
  unequalLegs,

  /// Its category was merged into another meanwhile. Found when saving.
  unknownCategory,
}

/// In minor units: a thousand billion dinars.
const largestAmount = 1000000000000000;

bool _isTooLarge(Money money) =>
    money.minor > largestAmount || money.minor < -largestAmount;

/// Something the user did with money: a [Payment] or a [Transfer]. Every way
/// in, typed or read, makes one of these (06-architecture.md §4).
sealed class Entry {
  const new({
    required this.day,
    this.id,
    this.note,
    this.tags = const {},
    this.source = EntrySource.manual,
  });

  /// Null until it is saved.
  final String? id;
  final Day day;
  final String? note;

  /// Names, as the user writes them.
  final Set<String> tags;
  final EntrySource source;

  Set<EntryProblem> get problems;
}

/// One part of a payment, in one category.
final class Split {
  const new({
    required this.amount,
    this.categoryId,
    this.memo,
    this.source = CategorySource.none,
  });

  final Money amount;

  /// Null when the part has no category yet.
  final String? categoryId;
  final String? memo;
  final CategorySource source;
}

/// An expense, an income or a refund.
final class Payment extends Entry {
  const new({
    required this.accountId,
    required super.day,
    required this.amount,
    required this.splits,
    super.id,
    super.note,
    super.tags,
    super.source,
    this.payee,
    this.rawText,
    this.occurredAt,
    this.status = EntryStatus.pending,
  });

  final String accountId;

  /// Below zero when money leaves the account.
  final Money amount;
  final List<Split> splits;

  /// The name of the shop or the person.
  final String? payee;

  /// What the bank wrote, untouched.
  final String? rawText;
  final DateTime? occurredAt;
  final EntryStatus status;

  /// What the parts do not cover yet. The form saves at zero only.
  Money get leftToAssign => splits.fold(amount, (left, s) => left - s.amount);

  @override
  Set<EntryProblem> get problems {
    if (_isTooLarge(amount) || splits.any((s) => _isTooLarge(s.amount))) {
      return {EntryProblem.tooLarge};
    }
    if (splits.any((s) => s.amount.currency.code != amount.currency.code)) {
      return {EntryProblem.mixedCurrencies};
    }
    return {
      if (amount.isZero) EntryProblem.nothing,
      if (splits.isEmpty || !leftToAssign.isZero) EntryProblem.splitsDoNotAddUp,
      if (splits.any(
        (s) => !s.amount.isZero && s.amount.isNegative != amount.isNegative,
      ))
        EntryProblem.splitOnTheOtherSide,
    };
  }
}

/// Money moved between two accounts of the user. Never spending, never income.
final class Transfer extends Entry {
  const new({
    required this.fromId,
    required this.toId,
    required super.day,
    required this.sent,
    required this.received,
    super.id,
    super.note,
    super.tags,
    super.source,
    this.arrivalDay,
  });

  final String fromId;
  final String toId;

  /// What left, above zero.
  final Money sent;

  /// What arrived, above zero.
  final Money received;

  /// When it is not [day].
  final Day? arrivalDay;

  @override
  Set<EntryProblem> get problems => {
    if (_isTooLarge(sent) || _isTooLarge(received)) EntryProblem.tooLarge,
    if (fromId == toId) EntryProblem.sameAccount,
    if (sent.minor <= 0 || received.minor <= 0)
      EntryProblem.nothing
    else if (sent.currency.code == received.currency.code && sent != received)
      EntryProblem.unequalLegs,
  };
}

/// Recorded more than 14 days after its date. It counts in every figure and is
/// never the subject of a question or a suggestion (`GRD-016`).
bool isHistory(Day day, {required Day recordedOn}) =>
    recordedOn.daysSince(day) > 14;
