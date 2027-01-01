import 'package:engines/src/fx/conversion.dart';
import 'package:engines/src/ledger/foreign.dart';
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

  /// Another currency that is not another one, or on the other side.
  badOriginal,

  /// Without a rate there is nothing to divide yet.
  partsNeedRate,

  /// Another account covers a part of what is no purchase of this one, or not a
  /// part of it.
  badCover,

  /// Money lent or borrowed that names nobody, or that has what a loan can not
  /// have: several parts, a fee, another account that covers it.
  badLoan,

  /// What only corrected a balance has a fee, several parts, or another account
  /// that covers it. Found when saving.
  badCorrection,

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
    this.fees = const [],
    this.expiresOn,
    this.isToReview = false,
  });

  /// Null until it is saved.
  final String? id;
  final Day day;
  final String? note;

  /// Names, as the user writes them.
  final Set<String> tags;
  final EntrySource source;

  /// What was taken on top. Each is a transaction of its own (`LED-006`).
  final List<Fee> fees;

  /// The last day on which what arrived can be used (`LED-015`). On money that
  /// left, the last day of what it takes off, that has passed.
  final Day? expiresOn;

  /// The user wants to come back to it (`LED-017`). It changes no figure.
  final bool isToReview;

  Set<EntryProblem> get problems;

  /// What it does to each account it touches, and when: its fees too.
  List<({String accountId, Day day, Money amount})> get moves => [
    for (final fee in fees)
      (accountId: fee.accountId, day: day, amount: -fee.amount),
  ];

  Set<EntryProblem> get _feeProblems => {
    for (final Fee(:amount, :isWaiting) in fees)
      if (_isTooLarge(amount))
        EntryProblem.tooLarge
      else if (amount.minor <= 0 && !isWaiting)
        EntryProblem.nothing,
  };
}

/// Money taken for an [Entry], beside it.
final class Fee {
  const new({
    required this.accountId,
    required this.amount,
    this.id,
    this.read,
    this.isEstimated = false,
  });

  /// Null until it is saved.
  final String? id;
  final String accountId;

  /// Above zero, unless it [isWaiting].
  final Money amount;

  /// What it was when it was read. An [amount] equal to it was not typed again,
  /// even when a rate moved the stored one since.
  final Money? read;

  /// It is in another currency and has no rate yet: it comes to nothing so far.
  bool get isWaiting => amount.isZero && read == amount;

  /// It is in another currency, and the reference rate says what it comes to
  /// until the bank does.
  final bool isEstimated;

  /// What was taken, and no guess.
  bool get isKnown => !isWaiting && !isEstimated;
}

/// One part of a payment, in one category.
final class Split {
  const new({
    required this.amount,
    this.original,
    this.categoryId,
    this.person,
    this.memo,
    this.source = CategorySource.none,
    this.confidence,
    this.evidence = const {},
    this.isConfirmed = false,
    this.proposedId,
  });

  final Money amount;

  /// What was typed for this part of a purchase in another currency. It stays,
  /// and [amount] is its share of what the bank took. Null when the purchase
  /// is whole, or in the currency of the account.
  final Money? original;

  /// Null when the part has no category yet.
  final String? categoryId;

  /// The name of whom it was paid for (`LED-016`). Only of money that left.
  final String? person;
  final String? memo;
  final CategorySource source;

  /// How sure the app was, in basis points, when it found the category.
  final int? confidence;

  /// The words that pointed to the category, when the app found it by words.
  final Set<String> evidence;

  /// Whether the user agreed to a category that the app found. One that is
  /// saved without it goes on waiting for their word.
  final bool isConfirmed;

  /// What the app had proposed, when the user chose another one while the entry
  /// was typed. It is only written.
  final String? proposedId;

  /// The same part for another amount.
  Split of(Money amount) => Split(
    amount: amount,
    original: original,
    categoryId: categoryId,
    person: person,
    memo: memo,
    source: source,
    confidence: confidence,
    evidence: evidence,
    isConfirmed: isConfirmed,
    proposedId: proposedId,
  );
}

/// What another account covers of a purchase that its own account does not pay
/// whole (`LED-014`): above zero, and less than the purchase.
typedef Cover = ({String accountId, Money amount});

/// The event an expense is in (`LED-021`).
typedef InEvent = ({String id, String name, bool isOutOfUsual});

/// An expense, an income, a refund, or money lent or borrowed.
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
    super.fees,
    super.expiresOn,
    super.isToReview,
    this.payee,
    this.rawText,
    this.occurredAt,
    this.status = EntryStatus.pending,
    this.foreign,
    this.feeOfId,
    this.cover,
    this.country,
    this.isExpectedBack = false,
    this.isOccasional = false,
    this.event,
    this.isByCard,
    this.isLoan = false,
    this.isUnexplained = false,
    this.formerCategory,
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

  /// Null when the merchant charged in the currency of the account.
  final ForeignAmount? foreign;

  /// The entry this one is a fee of.
  final String? feeOfId;

  /// The part another account pays. [amount] is of the whole purchase all the
  /// same.
  final Cover? cover;

  /// The same for another [amount], when it has one part and nothing else goes
  /// with it: no fee, no other currency, no other account.
  Payment of(Money amount) {
    assert(
      splits.length == 1 && fees.isEmpty && foreign == null && cover == null,
      'more than one amount',
    );
    return Payment(
      id: id,
      accountId: accountId,
      day: day,
      amount: amount,
      splits: [splits.single.of(amount)],
      payee: payee,
      rawText: rawText,
      occurredAt: occurredAt,
      note: note,
      tags: tags,
      source: source,
      status: status,
      isExpectedBack: isExpectedBack,
      isOccasional: isOccasional,
      event: event,
      isToReview: isToReview,
      isByCard: isByCard,
      isLoan: isLoan,
      isUnexplained: isUnexplained,
      formerCategory: formerCategory,
      // It is of what arrived: it says something else of what left.
      expiresOn: amount.isNegative == this.amount.isNegative ? expiresOn : null,
      country: country,
    );
  }

  /// A loan that is one no more: an expense, or money that came in, with these
  /// [parts].
  Payment asExpense(List<Split> parts) => Payment(
    id: id,
    accountId: accountId,
    day: day,
    amount: amount,
    splits: parts,
    payee: payee,
    rawText: rawText,
    occurredAt: occurredAt,
    note: note,
    tags: tags,
    source: source,
    status: status,
    foreign: foreign,
    isToReview: isToReview,
    expiresOn: expiresOn,
    formerCategory: formerCategory,
    country: country,
  );

  /// What its own account loses.
  Money get own => switch (cover) {
    (accountId: _, amount: final covered) => amount + covered,
    null => amount,
  };

  /// What the account [id] loses of it.
  Money ownOf(String id) => switch (cover) {
    (:final accountId, amount: final covered) when accountId == id => -covered,
    _ => own,
  };

  /// Where the money was spent, as two letters. Null in the country of the
  /// account (`CUR-006`).
  final String? country;

  /// The user waits for this money to come back (`LED-011`). Only for what left
  /// an account, and not for a fee: the store takes it off anything else.
  final bool isExpectedBack;

  /// The user calls this expense occasional: a repair, a wedding (`LED-013`).
  /// The store keeps it for what left an account only. A fee has the mark of
  /// the entry it was taken for, and none of its own.
  final bool isOccasional;

  /// The store keeps it for what left an account only, and never for a loan.
  final InEvent? event;

  /// Not what is usual: the user said so, or its event does.
  bool get isOutOfUsual => isOccasional || (event?.isOutOfUsual ?? false);

  /// Whether the card of its account paid it, as the user said (`LED-018`).
  /// Null while they said nothing. The store keeps it for a purchase only.
  final bool? isByCard;

  /// The money was lent, borrowed or given back (`LED-020`): with the person of
  /// its one part, no shop, and the category that the store gives it.
  final bool isLoan;

  /// It only corrected a balance, in another app (`ENG-043` rule 2): its one
  /// part has the category that says so. Nobody knows what it was.
  final bool isUnexplained;

  /// It is neither earned nor spent, and no purchase.
  bool get isAside => isLoan || isUnexplained;

  /// The name of its category in the app it came from, `Group › Name`. It is
  /// written with a new entry, and never changed.
  final String? formerCategory;

  /// The amount that was typed, in the currency it was typed in.
  Money get typed => foreign?.original ?? amount;

  @override
  List<({String accountId, Day day, Money amount})> get moves => [
    (accountId: accountId, day: day, amount: own),
    if (cover case (accountId: final other, amount: final covered))
      (accountId: other, day: day, amount: -covered),
    ...super.moves,
  ];

  /// What the parts do not cover yet. The form saves at zero only.
  Money get leftToAssign => splits.fold(amount, (left, s) => left - s.amount);

  bool get _isCoverRight {
    final cover = this.cover;
    return cover == null ||
        cover.accountId != accountId &&
            foreign == null &&
            feeOfId == null &&
            cover.amount.currency.code == amount.currency.code &&
            !cover.amount.isNegative &&
            !cover.amount.isZero &&
            own.isNegative;
  }

  /// It is one sum and no more: no second part, no fee, no other account.
  bool get isBare =>
      splits.length == 1 && fees.isEmpty && feeOfId == null && cover == null;

  bool get _isLoanRight =>
      !isLoan ||
      isBare &&
          (splits.single.person ?? '').trim().isNotEmpty &&
          (expiresOn == null || !amount.isNegative);

  /// The typed parts add up to what was typed, on its side.
  bool get _areOriginalsRight {
    final whole = foreign?.original;
    final typed = [for (final split in splits) ?split.original];
    if (whole == null || splits.length < 2) return typed.isEmpty;
    return typed.length == splits.length &&
        typed.every(
          (part) =>
              part.currency.code == whole.currency.code &&
              (part.isZero || part.isNegative == whole.isNegative),
        ) &&
        typed.fold(whole, (left, part) => left - part).isZero;
  }

  @override
  Set<EntryProblem> get problems {
    if (_isTooLarge(amount) || splits.any((s) => _isTooLarge(s.amount))) {
      return {EntryProblem.tooLarge};
    }
    if (splits.any((s) => s.amount.currency.code != amount.currency.code)) {
      return {EntryProblem.mixedCurrencies};
    }
    final isWaiting = foreign?.status == FxStatus.unconverted;
    if (foreign case final foreign?) {
      final original = foreign.original;
      if (_isTooLarge(original)) return {EntryProblem.tooLarge};
      if (original.currency.code == amount.currency.code ||
          foreign.status == FxStatus.none ||
          original.isZero ||
          (!amount.isZero && original.isNegative != amount.isNegative) ||
          (isWaiting && !amount.isZero)) {
        return {EntryProblem.badOriginal};
      }
      if (isWaiting && splits.length > 1) return {EntryProblem.partsNeedRate};
    }
    if (!_areOriginalsRight) return {EntryProblem.badOriginal};
    if (!_isCoverRight) return {EntryProblem.badCover};
    if (!_isLoanRight) return {EntryProblem.badLoan};
    return {
      ..._feeProblems,
      if (amount.isZero && !isWaiting) EntryProblem.nothing,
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
    super.fees,
    super.expiresOn,
    super.isToReview,
    this.arrivalDay,
    this.method,
    this.reference,
  });

  final String fromId;
  final String toId;

  /// What left, above zero.
  final Money sent;

  /// What arrived, above zero.
  final Money received;

  /// When it is not [day].
  final Day? arrivalDay;

  /// How the user changed the money, in their own words.
  final String? method;

  /// The stored rate its cost is measured against, null when there is none or
  /// when it needs none. The store finds it.
  final FxRate? reference;

  @override
  List<({String accountId, Day day, Money amount})> get moves => [
    (accountId: fromId, day: day, amount: -sent),
    (accountId: toId, day: arrivalDay ?? day, amount: received),
    ...super.moves,
  ];

  @override
  Set<EntryProblem> get problems => {
    ..._feeProblems,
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
