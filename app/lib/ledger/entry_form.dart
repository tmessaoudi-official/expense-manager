import 'dart:convert';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/shares.dart';
import 'package:flutter/foundation.dart';
import 'package:store/store.dart';

/// What the form writes. Money back for an expense is an [income] in an expense
/// category (`LED-002` acceptance 2). A [loan] goes either way (`LED-020`).
enum EntryKind { expense, income, transfer, loan }

/// A category that the app found by itself, and why (`ENG-005`).
@immutable
final class Proposal {
  const new({
    required this.categoryId,
    required this.source,
    this.confidence,
    this.words = const {},
  });

  /// Null for a part that the app did not find the category of.
  static Proposal? _of(Split split) => switch (split.categoryId) {
    final id? when isGuess(split.source) => Proposal(
      categoryId: id,
      source: split.source,
      confidence: split.confidence,
      words: split.evidence,
    ),
    _ => null,
  };

  static Proposal? _read(Object? draft) => switch (draft) {
    [
      final String id,
      final String source,
      final int? confidence,
      final List<Object?> words,
    ] =>
      Proposal(
        categoryId: id,
        source: CategorySource.values.byName(source),
        confidence: confidence,
        words: {...words.cast<String>()},
      ),
    _ => null,
  };

  final String categoryId;
  final CategorySource source;

  /// In basis points.
  final int? confidence;

  /// What it was found by, when it was found by words.
  final Set<String> words;

  List<Object?> get _draft => [
    categoryId,
    source.name,
    confidence,
    [...words],
  ];
}

/// One part of a divided purchase, while it is typed.
@immutable
final class FormPart {
  const new({
    this.amount = const TypedAmount(),
    this.categoryId,
    this.person,
    this.memo,
    this.isGuess = false,
    this.proposal,
  });

  factory _of(Split split) {
    final proposal = Proposal._of(split);
    return FormPart(
      // As it was typed, whatever the bank took.
      amount: TypedAmount.of(split.original ?? split.amount),
      categoryId: split.categoryId,
      person: split.person,
      memo: split.memo,
      isGuess: proposal != null && !split.isConfirmed,
      proposal: proposal,
    );
  }

  final TypedAmount amount;
  final String? categoryId;

  /// The name of whom it is for (`LED-016`).
  final String? person;
  final String? memo;

  /// The category was filled in, not picked.
  final bool isGuess;

  /// What the app found, whatever was picked since.
  final Proposal? proposal;

  FormPart withAmount(TypedAmount amount) => FormPart(
    amount: amount,
    categoryId: categoryId,
    person: person,
    memo: memo,
    isGuess: isGuess,
    proposal: proposal,
  );

  FormPart withCategory(String? id) => FormPart(
    amount: amount,
    categoryId: id,
    person: person,
    memo: memo,
    proposal: proposal,
  );

  FormPart withPerson(String? person) => FormPart(
    amount: amount,
    categoryId: categoryId,
    person: person,
    memo: memo,
    isGuess: isGuess,
    proposal: proposal,
  );

  FormPart _withOnly(bool Function(String) isKept) {
    final (id, found) = (categoryId, proposal);
    final isHere = id == null || isKept(id);
    final isFoundHere = found == null || isKept(found.categoryId);
    if (isHere && isFoundHere) return this;
    return FormPart(
      amount: amount,
      categoryId: isHere ? id : null,
      person: person,
      memo: memo,
      isGuess: isGuess && isHere,
      proposal: isFoundHere ? found : null,
    );
  }

  /// In a copy, what was picked is the user's own: nothing was found for it.
  FormPart _copy() => isGuess
      ? this
      : FormPart(
          amount: amount,
          categoryId: categoryId,
          person: person,
          memo: memo,
        );
}

/// What the user said an income is linked to: the purchase it repays. None is
/// said too.
typedef RepaymentLink = ({String? id});

/// What the user said another account pays of a purchase (`LED-014`). Zero when
/// they gave all of it back to the first one.
typedef FormCover = ({String accountId, TypedAmount amount});

/// Who chose a category, and the words that pointed to it.
typedef Why = ({CategorySource source, Set<String> words});

/// What the form still needs before it can save, the most useful first.
enum FormGap {
  amount,
  account,
  destination,
  person,
  other,
  less,
  parts,
  emptyPart,
}

/// All that is typed in the form of an entry. It never changes: each key gives
/// a new one, which is kept as a draft at once.
@immutable
final class EntryForm {
  const new({
    required this.kind,
    bool? isGiven,
    this.isWaySaid = false,
    this.amount = const TypedAmount(),
    this.currency,
    this.other = const TypedAmount(),
    this.fee = const TypedAmount(),
    this.method = '',
    this.accountId,
    this.toAccountId,
    this.categoryId,
    this.isGuess = false,
    this.proposal,
    this.person,
    this.parts = const [],
    this.payee = '',
    this.day,
    this.note = '',
    this.tags = const {},
    this.country,
    this.isExpectedBack = false,
    this.isOccasional = false,
    this.event,
    this.isEventSaid = false,
    this.isToReview = false,
    this.isByCard,
    this.cardOf,
    this.link,
    this.repaid = const {},
    this.cover,
    this.expiresOn,
    this.isLastDayChosen = false,
    this._otherLastDay,
    this.saved,
  }) : isGiven = isGiven ?? kind != EntryKind.income;

  /// The form of an entry that exists.
  factory of(Entry entry) => switch (entry) {
    Payment(:final splits, :final foreign) => EntryForm._payment(
      entry,
      foreign,
      [for (final split in splits) FormPart._of(split)],
    ),
    Transfer() => EntryForm(
      kind: EntryKind.transfer,
      amount: TypedAmount.of(entry.sent),
      other: entry.sent.currency.code == entry.received.currency.code
          ? const TypedAmount()
          : TypedAmount.of(entry.received),
      fee: _feeOf(entry, entry.fromId),
      method: entry.method ?? '',
      accountId: entry.fromId,
      toAccountId: entry.toId,
      day: entry.day,
      note: entry.note ?? '',
      tags: entry.tags,
      isToReview: entry.isToReview,
      expiresOn: entry.expiresOn,
      saved: entry,
    ),
  };

  factory _payment(
    Payment entry,
    ForeignAmount? foreign,
    List<FormPart> parts,
  ) => EntryForm(
    kind: entry.isLoan
        ? EntryKind.loan
        : entry.typed.isNegative
        ? EntryKind.expense
        : EntryKind.income,
    isGiven: entry.typed.isNegative,
    isWaySaid: entry.isLoan,
    amount: TypedAmount.of(foreign?.original ?? entry.amount),
    currency: foreign?.original.currency,
    other: foreign?.status == FxStatus.realised
        ? TypedAmount.of(entry.amount)
        : const TypedAmount(),
    fee: _feeOf(entry, entry.accountId),
    accountId: entry.accountId,
    // The one of a loan says that it is one: nobody picked it.
    categoryId: parts.length == 1 && !entry.isLoan
        ? parts.single.categoryId
        : null,
    isGuess: parts.length == 1 && parts.single.isGuess && !entry.isAside,
    proposal: parts.length == 1 ? parts.single.proposal : null,
    person: parts.length == 1 ? parts.single.person : null,
    parts: parts.length == 1 ? const [] : parts,
    payee: entry.payee ?? '',
    country: entry.country,
    day: entry.day,
    note: entry.note ?? '',
    tags: entry.tags,
    isExpectedBack: entry.isExpectedBack,
    isOccasional: entry.isOccasional,
    event: entry.event,
    isToReview: entry.isToReview,
    isByCard: entry.isByCard,
    expiresOn: entry.expiresOn,
    saved: entry,
  );

  /// Reads a draft. Null when there is none, or when an older app wrote it in a
  /// way this one does not know. One of another day keeps that day.
  static EntryForm? read(String? draft, {required Day today}) {
    if (draft == null || draft.isEmpty) return null;
    try {
      final json = jsonDecode(draft) as Map<String, Object?>;
      final day = json['day'] as String? ?? json['on']! as String;
      return EntryForm(
        kind: EntryKind.values.byName(json['kind']! as String),
        isGiven: json['given'] as bool?,
        isWaySaid: json['way_said'] == true,
        amount: TypedAmount.read(json['amount']! as String),
        currency: switch (json['currency']) {
          final String code => Currency.of(code),
          _ => null,
        },
        other: TypedAmount.read(json['other'] as String? ?? ''),
        fee: TypedAmount.read(json['fee'] as String? ?? ''),
        method: json['method'] as String? ?? '',
        accountId: json['account'] as String?,
        toAccountId: json['to'] as String?,
        categoryId: json['category'] as String?,
        isGuess: json['guess'] == true,
        proposal: Proposal._read(json['found']),
        person: json['for'] as String?,
        parts: [
          for (final part in (json['parts']! as List).cast<List<Object?>>())
            FormPart(
              amount: TypedAmount.read(part[0]! as String),
              categoryId: part[1] as String?,
              isGuess: part[2]! as bool,
              proposal: Proposal._read(part.elementAtOrNull(3)),
              person: part.elementAtOrNull(4) as String?,
            ),
        ],
        payee: json['payee']! as String,
        day: Day.parse(day) == today ? null : Day.parse(day),
        note: json['note']! as String,
        country: json['country'] as String?,
        tags: {...(json['tags']! as List).cast<String>()},
        isExpectedBack: json['back'] == true,
        isOccasional: json['occasional'] == true,
        event: switch (json['event']) {
          // The form finds its name, and whether it is still there.
          final String id when json['event_said'] == true => (
            id: id,
            name: '',
            isOutOfUsual: false,
          ),
          _ => null,
        },
        isEventSaid: json['event_said'] == true,
        isToReview: json['review'] == true,
        isByCard: json['card'] as bool?,
        cardOf: json['cardOf'] as String?,
        link: switch (json['repays']) {
          final String id => (id: id),
          _ => null,
        },
        cover: switch (json['cover']) {
          [final String id, final String amount] => (
            accountId: id,
            amount: TypedAmount.read(amount),
          ),
          _ => null,
        },
        expiresOn: switch (json['until']) {
          final String until => Day.parse(until),
          _ => null,
        },
        isLastDayChosen: json['until'] != null || json['anytime'] == true,
      );
      // Whatever is wrong with it, an unreadable draft is no draft.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      return null;
    }
  }

  /// The fee the form shows: the first one taken from this account. One without
  /// a rate yet has nothing to show, and is kept as it is.
  static Fee? _firstFee(Entry? entry, String accountId) => entry?.fees
      .where((fee) => fee.accountId == accountId && !fee.isWaiting)
      .firstOrNull;

  static TypedAmount _feeOf(Entry entry, String accountId) =>
      switch (_firstFee(entry, accountId)) {
        Fee(:final amount) => TypedAmount.of(amount),
        null => const TypedAmount(),
      };

  final EntryKind kind;

  /// Whether the user gives the money of a loan, or receives it.
  final bool isGiven;

  /// The user said so, or it was saved like that: no look at other kinds
  /// turns it round.
  final bool isWaySaid;

  /// The money leaves the account.
  bool get isOut => _leaves(kind, isGiven: isGiven);

  static bool _leaves(EntryKind kind, {required bool isGiven}) =>
      kind == EntryKind.expense || kind == EntryKind.loan && isGiven;

  /// What was paid, received or sent, in [currency].
  final TypedAmount amount;

  /// The currency of [amount] when it is not the one of the account
  /// (`CUR-003`). Never for a transfer.
  final Currency? currency;

  /// The second amount of an exchange: what arrived for a transfer
  /// (`LED-006`), what the bank took for a purchase in another currency.
  final TypedAmount other;

  /// What was taken on top, in the currency of the account.
  final TypedAmount fee;

  /// How the user changed the money, in their own words.
  final String method;

  /// Where money leaves from, or arrives for an income.
  final String? accountId;
  final String? toAccountId;
  final String? categoryId;

  /// The category was filled in, not picked.
  final bool isGuess;

  /// What the app found for the payee, whatever was picked since. Null when it
  /// is only what the user had for them before.
  final Proposal? proposal;

  /// The name of whom it is for (`LED-016`), when it is not divided. Of a loan,
  /// who it is between the user and.
  final String? person;

  /// Empty unless the purchase is divided.
  final List<FormPart> parts;
  final String payee;

  /// Null for today, whatever the day it is saved on.
  final Day? day;
  final String note;
  final Set<String> tags;

  /// Where the money was spent, when the user said so (`CUR-006`).
  final String? country;

  /// The user expects the money of this purchase back (`LED-011`).
  final bool isExpectedBack;

  /// The user calls this expense occasional (`LED-013`).
  final bool isOccasional;

  /// What the expense is a part of (`LED-021`). Of a new one, the one of its
  /// day until the user chose: see [isEventSaid].
  final InEvent? event;

  /// The user chose [event], or said that there is none.
  final bool isEventSaid;

  /// The user wants to come back to it (`LED-017`).
  final bool isToReview;

  /// Whether the card paid this expense (`LED-018`). Null while nobody said so.
  /// It waits here while another account, or another kind, is looked at: who
  /// writes the entry holds it to [cardOf].
  final bool? isByCard;

  /// The account that [isByCard] was said of. Null when it was not said here:
  /// of a saved entry.
  final String? cardOf;

  /// Null while the user said nothing: it is linked as it was.
  final RepaymentLink? link;

  /// What the user said of the money that came in since a purchase: that it
  /// repaid it, or that it did not. The rest is linked as it was.
  final Map<String, bool> repaid;

  /// Null while the limits of the account say who pays. Another amount, day or
  /// account is another purchase to share: it is forgotten then.
  final FormCover? cover;

  /// The last day on which what arrives can be used (`LED-015`). Of an expense,
  /// the one of the amount whose rest it takes off once it has passed.
  /// While the user has not said it, see [lastDayOn].
  final Day? expiresOn;

  /// The user gave [expiresOn], or said that there is none.
  final bool isLastDayChosen;

  /// The last day that was said while the money went the other way. It waits
  /// for the one who only looked at another kind.
  final ({Day? day, bool isChosen})? _otherLastDay;

  /// The entry being changed, null for a new one.
  final Entry? saved;

  /// Nothing worth keeping was typed.
  bool get isEmpty =>
      amount.isEmpty &&
      other.isEmpty &&
      fee.isEmpty &&
      method.trim().isEmpty &&
      (categoryId == null || isGuess) &&
      person == null &&
      parts.isEmpty &&
      payee.trim().isEmpty &&
      note.trim().isEmpty &&
      country == null &&
      !isExpectedBack &&
      !isOccasional &&
      !isEventSaid &&
      !isToReview &&
      link == null &&
      expiresOn == null &&
      tags.isEmpty;

  /// Whether [now] says what [saved] said when the form was opened. What the
  /// app fills in by itself, the rate of an estimate, may have moved.
  bool isStill(Entry now) {
    (String, String, String?, Money?) typed(Entry entry) => (
      EntryForm.of(entry)
          .copyWith(fee: const TypedAmount())
          .toDraft(today: entry.day),
      [
        for (final fee in entry.fees)
          if (fee.isKnown) '${fee.id} ${fee.amount}' else '${fee.id}',
      ].join(','),
      entry is Payment ? entry.cover?.accountId : null,
      entry is Payment ? entry.cover?.amount : null,
    );
    return saved == null || typed(saved!) == typed(now);
  }

  /// Whether nothing else was touched than the mark of a saved entry, the
  /// answer about its card, and its event: what no balance and no statement
  /// depends on. Each is told when it changed.
  ({bool mark, bool card, bool event}) get onlySaid {
    final before = saved;
    const none = (mark: false, card: false, event: false);
    if (before == null || link != null || repaid.isNotEmpty) return none;
    final was = EntryForm.of(before);
    final isSame =
        copyWith(
          isToReview: was.isToReview,
          isByCard: () => was.isByCard,
          event: () => was.event,
          isEventSaid: false,
        ).toDraft(today: before.day) ==
        was.toDraft(today: before.day);
    return isSame
        ? (
            mark: isToReview != was.isToReview,
            card: isByCard != was.isByCard,
            event: event?.id != was.event?.id,
          )
        : none;
  }

  /// What [read] gives back. [today] is the day it is typed on.
  String toDraft({required Day today}) => jsonEncode({
    'kind': kind.name,
    'given': isGiven,
    'way_said': isWaySaid,
    'amount': amount.saved,
    'currency': currency?.code,
    'other': other.saved,
    'fee': fee.saved,
    'method': method,
    'account': accountId,
    'to': toAccountId,
    'category': categoryId,
    'guess': isGuess,
    'found': proposal?._draft,
    'for': person,
    'parts': [
      for (final part in parts)
        [
          part.amount.saved,
          part.categoryId,
          part.isGuess,
          part.proposal?._draft,
          part.person,
        ],
    ],
    'payee': payee,
    'day': day?.toString(),
    'on': '$today',
    'note': note,
    'country': country,
    'tags': [...tags]..sort(),
    'back': isExpectedBack,
    'occasional': isOccasional,
    'event': event?.id,
    'event_said': isEventSaid,
    'review': isToReview,
    'card': isByCard,
    'cardOf': isByCard == null ? null : cardOf,
    'repays': link?.id,
    'cover': switch (cover) {
      (:final accountId, :final amount) => [accountId, amount.saved],
      null => null,
    },
    'until': expiresOn?.toString(),
    'anytime': isLastDayChosen && expiresOn == null,
  });

  /// The currency [amount] is typed in.
  Currency currencyOn(Account account) => kind == EntryKind.transfer
      ? account.currency
      : currency ?? account.currency;

  bool isForeignOn(Account account) =>
      currencyOn(account).code != account.currency.code;

  /// What a purchase in another currency takes from [account]: what the bank
  /// said when it was typed, else what the [rates] of [day] tell. Only with an
  /// amount.
  ({Money amount, ForeignAmount foreign, AppliedRate? rate}) settledOn(
    Account account, {
    required List<FxRate> rates,
    required Day day,
  }) {
    Money signed(Money money) => isOut ? -money : money;
    final original = signed(amount.money(currencyOn(account)));
    if (other.money(account.currency).isZero) {
      return estimate(original, account.currency, rates: rates, day: day);
    }
    final charged = signed(other.money(account.currency));
    final before = saved is Payment ? saved! as Payment : null;
    return (
      amount: charged,
      rate: null,
      // What the bank said keeps saying so.
      foreign:
          before?.foreign?.status == FxStatus.realised &&
              before!.amount == charged &&
              before.foreign!.original == original
          ? before.foreign!
          : ForeignAmount(
              original: original,
              status: FxStatus.realised,
              source: FxSource.user,
              rate: realisedRate(from: original, to: charged),
            ),
    );
  }

  /// What the parts leave of the amount, in the currency it is typed in.
  Money leftToAssign(Currency currency) => parts.fold(
    amount.money(currency),
    (left, part) => left - part.amount.money(currency),
  );

  /// Whether what is left tells of an amount that was there before.
  bool get isLeftKept =>
      amount.isKept || parts.any((part) => part.amount.isKept);

  /// Where the amount taken in the [currency] of the account comes from: what
  /// the bank said, or else an estimate of what was paid. As [settledOn] does.
  TypedAmount chargedFrom(Currency currency) =>
      other.money(currency).isZero ? amount : other;

  /// What arrives above what leaves, below zero when it is less. Null where it
  /// is not asked: a gift card is bought for less than it holds, a bank account
  /// is not (`LED-015`). Once saved, it is an entry of its own.
  Money? gainOn(Account from, Account? to) =>
      kind != EntryKind.transfer ||
          saved != null ||
          to?.limits?.onlyAt == null ||
          to!.currency.code != from.currency.code
      ? null
      : other.money(to.currency).isZero
      ? Money.zero(to.currency)
      : other.money(to.currency) - amount.money(from.currency);

  /// The income that is saved beside the transfer for what was gained. Null
  /// when nothing was.
  Payment? gainEntry(
    Map<String, Account> accounts, {
    required Day today,
    required String note,
    required String? categoryId,
  }) {
    final to = accounts[toAccountId];
    final gain = gainOn(accounts[accountId]!, to);
    if (gain == null || gain.isZero || gain.isNegative) return null;
    return Payment(
      accountId: to!.id!,
      day: day ?? today,
      amount: gain,
      splits: [
        Split(
          amount: gain,
          categoryId: categoryId,
          source: categoryId == null
              ? CategorySource.none
              : CategorySource.payeeDefault,
        ),
      ],
      note: note,
      expiresOn: lastDayOn(to, among: accounts, today: today),
    );
  }

  /// Whether what arrives on [into] can have a last day: money that is limited
  /// can, and what was saved with one keeps it or changes it. An expense only
  /// names the one of the money it takes off, and what is lent names none.
  bool hasLastDayOn(Account? into) => isOut
      ? kind == EntryKind.expense && expiresOn != null
      : into?.limits != null ||
            saved?.expiresOn != null && into?.id == _savedInto;

  /// Where what is saved arrived.
  String? get _savedInto => switch (saved) {
    Payment(:final accountId) => accountId,
    Transfer(:final toId) => toId,
    null => null,
  };

  /// The last day of what arrives [into] one of the accounts [among] all: what
  /// the user said, or what the rule of the account gives. An entry that was
  /// saved follows the rule only while its day is the one the rule gave, and
  /// has not passed.
  Day? lastDayOn(
    Account? into, {
    required Map<String, Account> among,
    required Day today,
  }) {
    if (into == null || !hasLastDayOn(into)) return null;
    if (kind == .expense ||
        isLastDayChosen ||
        saved == null && expiresOn != null) {
      return expiresOn;
    }
    final day = this.day ?? today;
    final ruled = into.lastDayOf(_arrivalDay(day) ?? day);
    final (was, arrived) = switch (saved) {
      null => (null, null),
      Payment(:final amount) when amount.isNegative => (null, null),
      final saved => (
        saved.expiresOn,
        saved is Transfer ? saved.arrivalDay ?? saved.day : saved.day,
      ),
    };
    if (arrived == null) return ruled;
    final isMoved = into.id != _savedInto;
    if (was == null) return isMoved ? ruled : null;
    return was >= today && was == among[_savedInto]?.lastDayOf(arrived)
        ? ruled
        : was;
  }

  /// [accounts] are those that can be picked, by identifier, and [rates] those
  /// of the day.
  FormGap? gap(
    Map<String, Account> accounts, {
    List<FxRate> rates = const [],
    Day? today,
  }) {
    final account = accounts[accountId];
    if (account == null) return FormGap.account;
    final typedIn = currencyOn(account);
    if (amount.money(typedIn).isZero) return FormGap.amount;
    if (kind == EntryKind.transfer) {
      final to = accounts[toAccountId];
      if (to == null || to.id == account.id) return FormGap.destination;
      if (gainOn(account, to)?.isNegative ?? false) return FormGap.less;
      return to.currency.code != account.currency.code &&
              other.money(to.currency).isZero
          ? FormGap.other
          : null;
    }
    final parts = _written;
    if (kind == EntryKind.loan) {
      if ((person ?? '').trim().isEmpty) return FormGap.person;
    } else if (parts.isNotEmpty && !leftToAssign(typedIn).isZero) {
      return FormGap.parts;
    } else if (parts.any((part) => part.amount.money(typedIn).isZero)) {
      return FormGap.emptyPart;
    }
    if (!isForeignOn(account)) return null;
    final settled = settledOn(account, rates: rates, day: day ?? today!);
    // What nobody knows cannot be divided, and less than a cent is not a
    // payment: the bank says what it took.
    return settled.amount.isZero &&
            (parts.isNotEmpty || settled.foreign.status != FxStatus.unconverted)
        ? FormGap.other
        : null;
  }

  /// The day on which a transfer of [day] was seen to arrive: what the bank
  /// said while it still leaves on the same day, and else a later one only.
  Day? _arrivalDay(Day day) => switch (saved) {
    Transfer(:final arrivalDay?, day: final left)
        when kind == EntryKind.transfer && (left == day || arrivalDay > day) =>
      arrivalDay,
    _ => null,
  };

  /// The entry to save. Only without a [gap]. What the form does not show, such
  /// as the text of the bank, is kept as it was. [shares] are those of the
  /// form, when its account does not pay all of it. A new payment comes from
  /// [source].
  Entry toEntry(
    Map<String, Account> accounts, {
    required DateTime now,
    required Day today,
    List<FxRate> rates = const [],
    Shares? shares,
    EntrySource source = EntrySource.manual,
  }) {
    final account = shares?.payer ?? accounts[accountId]!;
    final currency = currencyOn(account);
    final day = this.day ?? today;
    final fees = _fees(account);
    if (kind == EntryKind.transfer) {
      final money = amount.money(currency);
      final into = accounts[toAccountId]!.currency;
      final before = saved is Transfer ? saved! as Transfer : null;
      return Transfer(
        id: before?.id,
        fromId: accountId!,
        toId: toAccountId!,
        day: day,
        arrivalDay: _arrivalDay(day),
        sent: money,
        received: into.code == currency.code ? money : other.money(into),
        method: into.code == currency.code || method.trim().isEmpty
            ? null
            : method.trim(),
        fees: fees,
        note: note,
        tags: tags,
        isToReview: isToReview,
        source: before?.source ?? EntrySource.manual,
        expiresOn: lastDayOn(
          accounts[toAccountId],
          among: accounts,
          today: today,
        ),
      );
    }
    final before = saved is Payment ? saved! as Payment : null;
    final isLoan = kind == EntryKind.loan;
    final parts = _written;
    Money signed(TypedAmount typed) =>
        isOut ? -typed.money(currency) : typed.money(currency);
    final typed = signed(amount);
    final settled = isForeignOn(account)
        ? settledOn(account, rates: rates, day: day)
        : null;
    final total = settled?.amount ?? typed;
    final typedParts = parts.isEmpty
        ? [
            FormPart(
              amount: amount,
              // The ledger gives a loan its own.
              categoryId: isLoan ? null : categoryId,
              person: isForSomeone || isLoan ? person : null,
              isGuess: isGuess && !isLoan && !isCorrection,
              proposal: isLoan ? null : proposal,
              memo: before?.splits.length == 1
                  ? before!.splits.single.memo
                  : null,
            ),
          ]
        : isForSomeone
        ? parts
        : [for (final part in parts) part.withPerson(null)];
    var splits = [
      for (final (index, part) in typedParts.indexed)
        _splitOf(
          part,
          before?.splits.elementAtOrNull(index),
          amount: parts.isEmpty ? typed : signed(part.amount),
          original: settled == null || parts.length < 2
              ? null
              : signed(part.amount),
        ),
    ];
    if (settled != null) splits = rescale(splits, total);
    return Payment(
      id: before?.id,
      accountId: account.id!,
      day: day,
      amount: total,
      splits: splits,
      foreign: settled?.foreign,
      fees: isLoan || isCorrection ? const [] : fees,
      feeOfId: before?.feeOfId,
      cover: shares?.cover,
      country: isLoan || isCorrection ? null : country,
      payee: isLoan || isCorrection ? null : payee,
      note: note,
      tags: tags,
      isLoan: isLoan,
      isExpectedBack:
          isExpectedBack && kind == EntryKind.expense && !isCorrection,
      isOccasional: isOccasional && kind == EntryKind.expense && !isCorrection,
      event: isForSomeone ? event : null,
      isToReview: isToReview,
      isByCard: isForSomeone ? isByCard : null,
      rawText: before?.rawText,
      occurredAt: before == null
          ? (day == today ? now.toUtc() : null)
          // The hour of another day says nothing.
          : (day == before.day ? before.occurredAt : null),
      status: before?.status ?? EntryStatus.pending,
      source: before?.source ?? source,
      expiresOn: lastDayOn(account, among: accounts, today: today),
    );
  }

  /// Whether the fee that the form shows was worked out with a rate.
  bool isFeeEstimated(Account account) =>
      !fee.money(account.currency).isZero && _fees(account).first.isEstimated;

  /// The fee of the form, and those it does not show.
  List<Fee> _fees(Account account) {
    final before = switch (saved) {
      Payment(:final accountId) => _firstFee(saved, accountId),
      Transfer(:final fromId) => _firstFee(saved, fromId),
      null => null,
    };
    final money = fee.money(account.currency);
    return [
      if (!money.isZero)
        Fee(
          id: before?.id,
          accountId: account.id!,
          amount: money,
          read: before?.read,
          isEstimated: before?.amount == money && before!.isEstimated,
        ),
      for (final other in saved?.fees ?? const <Fee>[])
        if (other != before) other,
    ];
  }

  /// A category that was not touched keeps saying who chose it. One that the
  /// app found says so too: picked, it is confirmed.
  static Split _splitOf(
    FormPart part,
    Split? before, {
    required Money amount,
    required Money? original,
  }) {
    final FormPart(:categoryId, :person, :memo, :isGuess, :proposal) = part;
    final isFound = proposal != null && proposal.categoryId == categoryId;
    return Split(
      amount: amount,
      original: original,
      categoryId: categoryId,
      person: person,
      memo: memo,
      source: _sourceOf(part, before),
      confidence: isFound ? proposal.confidence : null,
      evidence: isFound ? proposal.words : const {},
      isConfirmed: isFound && !isGuess,
      proposedId: isFound ? null : proposal?.categoryId,
    );
  }

  static CategorySource _sourceOf(FormPart part, Split? before) {
    final FormPart(:categoryId, :isGuess, :proposal) = part;
    return switch (categoryId) {
      null => CategorySource.none,
      _ when proposal?.categoryId == categoryId => proposal!.source,
      // What the app had found before that was given up for something else.
      _
          when before?.categoryId == categoryId &&
              Proposal._of(before!) == null =>
        before.source,
      _ when isGuess => CategorySource.payeeDefault,
      _ => CategorySource.user,
    };
  }

  /// Why the entry has its category.
  Why get why => whyOf(
    FormPart(categoryId: categoryId, isGuess: isGuess, proposal: proposal),
  );

  /// The category that the user chose by hand, here and for the whole of a
  /// purchase that says where it was. Null when they chose it before.
  String? get pickedNow {
    if (kind == EntryKind.transfer || kind == EntryKind.loan) return null;
    if (parts.isNotEmpty || isCorrection) return null;
    if (payee.trim().isEmpty || why.source != CategorySource.user) return null;
    final before = switch (saved) {
      Payment(splits: [final split]) => split,
      _ => null,
    };
    final isAsBefore =
        before?.source == CategorySource.user &&
        before?.categoryId == categoryId;
    return isAsBefore ? null : categoryId;
  }

  /// Why [part], at [index] in the entry, has its category.
  Why whyOf(FormPart part, [int index = 0]) {
    final before = switch (saved) {
      Payment(:final splits) => splits.elementAtOrNull(index),
      _ => null,
    };
    return (
      source: _sourceOf(part, before),
      words: part.proposal?.words ?? const {},
    );
  }

  /// What the app proposed and the user saves as it is, they agree to
  /// (`RUL-004` acceptance 2). Parts are on a page of their own: they wait.
  EntryForm agreed() => isGuess && proposal != null
      ? copyWith(categoryId: () => categoryId)
      : this;

  /// Another kind of entry. A refund goes to the category of the purchase, so
  /// an expense keeps the ones that were picked when it becomes an income; the
  /// reverse makes no sense. What is expected back, occasional, of an event,
  /// shared or repaid is of one kind only: it waits behind the others, for the
  /// one who only looked at them.
  EntryForm withKind(
    EntryKind kind, {
    required Set<String> incomeCategories,
    required Account account,
  }) {
    if (kind == this.kind) return this;
    // The two sides of an exchange are not those of a purchase.
    final form =
        (kind == EntryKind.transfer) == (this.kind == EntryKind.transfer)
        ? this
        : withCurrency(
            account.currency,
            account,
          ).copyWith(fee: const TypedAmount(), other: const TypedAmount());
    final own = form._withoutGuesses().copyWith(
      kind: kind,
      // Until somebody says it, a loan goes the way of the last kind that was
      // shown before it. Looking at another one turns none round.
      isGiven: kind == EntryKind.loan || isWaySaid
          ? null
          : kind != EntryKind.income,
      cover: () => cover,
    );
    return kind == EntryKind.expense
        ? own._withCategories((id) => !incomeCategories.contains(id))
        : own;
  }

  /// The parts that are saved. Those of another kind wait here, as names do.
  List<FormPart> get _written => kind == EntryKind.loan ? const [] : parts;

  /// It still only corrects a balance, in another app (`ENG-043` rule 2). One
  /// that got another category, or parts, is an ordinary entry; nothing but the
  /// import makes one.
  bool get isCorrection =>
      (kind == EntryKind.expense || kind == EntryKind.income) &&
      parts.isEmpty &&
      switch (saved) {
        Payment(isUnexplained: true, splits: [final split]) =>
          split.categoryId == categoryId,
        _ => false,
      };

  /// Only a purchase is for someone (`LED-016` acceptance 1). The names of
  /// another kind wait here, for the one who only looked at it.
  bool get isForSomeone =>
      kind == EntryKind.expense &&
      !isCorrection &&
      switch (saved) {
        Payment(:final feeOfId) => feeOfId == null,
        _ => true,
      };

  /// What was filled in was for money that goes one way (`ENG-005` rule 7).
  EntryForm _withoutGuesses() => copyWith(
    categoryId: isGuess ? () => null : null,
    proposal: isGuess ? () => null : null,
    parts: [
      for (final part in parts)
        if (part.isGuess)
          FormPart(amount: part.amount, person: part.person, memo: part.memo)
        else
          part,
    ],
  );

  /// The money is on [account]: only the decimals it has are kept, and what the
  /// bank took is not known any more. The amount stays in the currency that is
  /// [printed], when there is one.
  EntryForm withAccount(Account account, {Currency? printed}) =>
      account.id == accountId
      ? this
      : copyWith(
          accountId: account.id,
          fee: fee.fitted(account.currency),
          other: kind == EntryKind.transfer ? other : const TypedAmount(),
        ).withCurrency(currency ?? printed ?? account.currency, account);

  /// The other account of a transfer. What arrived in another currency than the
  /// one of [before] has to be typed again.
  EntryForm withDestination(Account to, {Account? before}) => copyWith(
    toAccountId: to.id,
    other: before == null || before.currency.code == to.currency.code
        ? other.fitted(to.currency)
        : const TypedAmount(),
  );

  /// The amount is in [currency]. The one of the [account] is no other one:
  /// what the bank took and its fee are then neither shown nor kept.
  EntryForm withCurrency(Currency currency, Account account) {
    final isTransfer = kind == EntryKind.transfer;
    final isPlain = !isTransfer && currency.code == account.currency.code;
    final typedIn = isTransfer ? account.currency : currency;
    return copyWith(
      currency: () => isPlain || isTransfer ? null : currency,
      other: isPlain ? const TypedAmount() : null,
      fee: isPlain ? const TypedAmount() : null,
      amount: amount.fitted(typedIn),
      parts: [
        for (final part in parts) part.withAmount(part.amount.fitted(typedIn)),
      ],
    );
  }

  /// One part is no division.
  EntryForm withParts(List<FormPart> parts) => parts.length == 1
      ? copyWith(
          parts: const [],
          categoryId: () => parts.single.categoryId,
          isGuess: parts.single.isGuess,
          proposal: () => parts.single.proposal,
          person: () => parts.single.person,
        )
      : copyWith(
          parts: parts,
          categoryId: () => null,
          proposal: () => null,
          person: () => null,
        );

  /// Without the categories that are gone since it was typed.
  EntryForm withOnly(Set<String> categories) =>
      _withCategories(categories.contains);

  EntryForm _withCategories(bool Function(String) isKept) {
    final whole = FormPart(
      categoryId: categoryId,
      isGuess: isGuess,
      proposal: proposal,
    );
    final kept = whole._withOnly(isKept);
    final keptParts = [for (final part in parts) part._withOnly(isKept)];
    if (identical(kept, whole) && listEquals(keptParts, parts)) return this;
    return copyWith(
      categoryId: () => kept.categoryId,
      isGuess: kept.isGuess,
      proposal: () => kept.proposal,
      parts: keptParts,
    );
  }

  /// Whether the last day means something else from now on: an expense names
  /// the one of what it takes off, and what arrives has its own.
  bool _turns(EntryKind? kind, bool? isGiven) =>
      _leaves(kind ?? this.kind, isGiven: isGiven ?? this.isGiven) != isOut;

  EntryForm copyWith({
    EntryKind? kind,
    bool? isGiven,
    bool? isWaySaid,
    TypedAmount? amount,
    Currency? Function()? currency,
    TypedAmount? other,
    TypedAmount? fee,
    String? method,
    String? accountId,
    String? toAccountId,
    String? Function()? categoryId,
    bool isGuess = false,
    Proposal? Function()? proposal,
    String? Function()? person,
    List<FormPart>? parts,
    String? payee,
    Day? Function()? day,
    String? note,
    Set<String>? tags,
    String? Function()? country,
    bool? isExpectedBack,
    bool? isOccasional,
    InEvent? Function()? event,
    bool? isEventSaid,
    bool? isToReview,
    bool? Function()? isByCard,
    String? cardOf,
    RepaymentLink? Function()? link,
    Map<String, bool>? repaid,
    FormCover? Function()? cover,
    Day? Function()? expiresOn,
  }) => EntryForm(
    kind: kind ?? this.kind,
    isGiven: isGiven ?? this.isGiven,
    isWaySaid: isWaySaid ?? this.isWaySaid,
    amount: amount ?? this.amount,
    currency: currency == null ? this.currency : currency(),
    other: other ?? this.other,
    fee: fee ?? this.fee,
    method: method ?? this.method,
    accountId: accountId ?? this.accountId,
    toAccountId: toAccountId ?? this.toAccountId,
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    isGuess: categoryId == null ? this.isGuess : isGuess,
    proposal: proposal == null ? this.proposal : proposal(),
    person: person == null ? this.person : person(),
    parts: parts ?? this.parts,
    payee: payee ?? this.payee,
    day: day == null ? this.day : day(),
    note: note ?? this.note,
    tags: tags ?? this.tags,
    country: country == null ? this.country : country(),
    isExpectedBack: isExpectedBack ?? this.isExpectedBack,
    isOccasional: isOccasional ?? this.isOccasional,
    event: event == null ? this.event : event(),
    isEventSaid: isEventSaid ?? this.isEventSaid,
    isToReview: isToReview ?? this.isToReview,
    isByCard: isByCard == null ? this.isByCard : isByCard(),
    cardOf: isByCard == null ? this.cardOf : cardOf,
    link: link == null ? this.link : link(),
    repaid: repaid ?? this.repaid,
    cover: cover != null
        ? cover()
        : kind == null &&
              amount == null &&
              currency == null &&
              accountId == null &&
              day == null
        ? this.cover
        : null,
    expiresOn: expiresOn != null
        ? expiresOn()
        : _turns(kind, isGiven)
        ? (accountId == null ? _otherLastDay?.day : null)
        // It named an amount of the account that was left.
        : accountId != null && isOut
        ? null
        : this.expiresOn,
    isLastDayChosen:
        expiresOn != null ||
        (_turns(kind, isGiven)
            ? accountId == null && (_otherLastDay?.isChosen ?? false)
            : isLastDayChosen),
    otherLastDay: accountId != null
        ? null
        : _turns(kind, isGiven)
        ? (day: this.expiresOn, isChosen: isLastDayChosen)
        : _otherLastDay,
    saved: saved,
  );

  /// The same thing again, today. The rate of the day is another one, so the
  /// second amount of an exchange is not copied. Neither is what is expected
  /// back: that was about the first one. Nor is the mark to come back to it, or
  /// how the first one was paid. Its event is that of its own day.
  EntryForm duplicate() => EntryForm(
    kind: kind,
    isGiven: isGiven,
    isWaySaid: isWaySaid,
    amount: amount,
    currency: currency,
    fee: fee,
    method: method,
    accountId: accountId,
    toAccountId: toAccountId,
    categoryId: categoryId,
    isGuess: isGuess,
    proposal: isGuess ? proposal : null,
    person: person,
    parts: [for (final part in parts) part._copy()],
    payee: payee,
    note: note,
    tags: tags,
    country: country,
  );
}
