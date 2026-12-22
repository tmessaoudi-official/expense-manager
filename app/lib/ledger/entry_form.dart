import 'dart:convert';

import 'package:engines/engines.dart';
import 'package:flutter/foundation.dart';
import 'package:store/store.dart';

/// The three things the form writes. Money back for an expense is an [income]
/// in an expense category (`LED-002` acceptance 2).
enum EntryKind { expense, income, transfer }

/// One part of a divided purchase, while it is typed.
@immutable
final class FormPart {
  const new({
    this.amount = const TypedAmount(),
    this.categoryId,
    this.memo,
    this.isGuess = false,
  });

  final TypedAmount amount;
  final String? categoryId;
  final String? memo;

  /// The category was filled in from the payee, not picked.
  final bool isGuess;

  FormPart withAmount(TypedAmount amount) => FormPart(
    amount: amount,
    categoryId: categoryId,
    memo: memo,
    isGuess: isGuess,
  );

  FormPart withCategory(String? id) =>
      FormPart(amount: amount, categoryId: id, memo: memo);
}

/// What the form still needs before it can save, the most useful first.
enum FormGap { amount, account, destination, parts }

/// All that is typed in the form of an entry. It never changes: each key gives
/// a new one, which is kept as a draft at once.
@immutable
final class EntryForm {
  const new({
    required this.kind,
    this.amount = const TypedAmount(),
    this.accountId,
    this.toAccountId,
    this.categoryId,
    this.isGuess = false,
    this.parts = const [],
    this.payee = '',
    this.day,
    this.note = '',
    this.tags = const {},
    this.saved,
  });

  /// The form of an entry that exists.
  factory of(Entry entry) => switch (entry) {
    Payment(:final amount, :final splits) => EntryForm(
      kind: amount.isNegative ? EntryKind.expense : EntryKind.income,
      amount: TypedAmount.of(amount),
      accountId: entry.accountId,
      categoryId: splits.length == 1 ? splits.single.categoryId : null,
      parts: splits.length == 1
          ? const []
          : [
              for (final split in splits)
                FormPart(
                  amount: TypedAmount.of(split.amount),
                  categoryId: split.categoryId,
                  memo: split.memo,
                ),
            ],
      payee: entry.payee ?? '',
      day: entry.day,
      note: entry.note ?? '',
      tags: entry.tags,
      saved: entry,
    ),
    Transfer() => EntryForm(
      kind: EntryKind.transfer,
      amount: TypedAmount.of(entry.sent),
      accountId: entry.fromId,
      toAccountId: entry.toId,
      day: entry.day,
      note: entry.note ?? '',
      tags: entry.tags,
      saved: entry,
    ),
  };

  /// Reads a draft. Null when there is none, or when an older app wrote it in a
  /// way this one does not know. One of another day keeps that day.
  static EntryForm? read(String? draft, {required Day today}) {
    if (draft == null || draft.isEmpty) return null;
    try {
      final json = jsonDecode(draft) as Map<String, Object?>;
      final day = json['day'] as String? ?? json['on']! as String;
      return EntryForm(
        kind: EntryKind.values.byName(json['kind']! as String),
        amount: TypedAmount.read(json['amount']! as String),
        accountId: json['account'] as String?,
        toAccountId: json['to'] as String?,
        categoryId: json['category'] as String?,
        isGuess: json['guess'] == true,
        parts: [
          for (final part in (json['parts']! as List).cast<List<Object?>>())
            FormPart(
              amount: TypedAmount.read(part[0]! as String),
              categoryId: part[1] as String?,
              isGuess: part[2]! as bool,
            ),
        ],
        payee: json['payee']! as String,
        day: Day.parse(day) == today ? null : Day.parse(day),
        note: json['note']! as String,
        tags: {...(json['tags']! as List).cast<String>()},
      );
      // Whatever is wrong with it, an unreadable draft is no draft.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      return null;
    }
  }

  final EntryKind kind;
  final TypedAmount amount;

  /// Where money leaves from, or arrives for an income.
  final String? accountId;
  final String? toAccountId;
  final String? categoryId;

  /// The category was filled in from the payee, not picked.
  final bool isGuess;

  /// Empty unless the purchase is divided.
  final List<FormPart> parts;
  final String payee;

  /// Null for today, whatever the day it is saved on.
  final Day? day;
  final String note;
  final Set<String> tags;

  /// The entry being changed, null for a new one.
  final Entry? saved;

  /// Nothing worth keeping was typed.
  bool get isEmpty =>
      amount.isEmpty &&
      (categoryId == null || isGuess) &&
      parts.isEmpty &&
      payee.trim().isEmpty &&
      note.trim().isEmpty &&
      tags.isEmpty;

  /// What [read] gives back. [today] is the day it is typed on.
  String toDraft({required Day today}) => jsonEncode({
    'kind': kind.name,
    'amount': amount.saved,
    'account': accountId,
    'to': toAccountId,
    'category': categoryId,
    'guess': isGuess,
    'parts': [
      for (final part in parts)
        [part.amount.saved, part.categoryId, part.isGuess],
    ],
    'payee': payee,
    'day': day?.toString(),
    'on': '$today',
    'note': note,
    'tags': [...tags],
  });

  /// What the parts leave of the amount, in the currency of the account.
  Money leftToAssign(Currency currency) => parts.fold(
    amount.money(currency),
    (left, part) => left - part.amount.money(currency),
  );

  /// [accounts] are those that can be picked, by identifier.
  FormGap? gap(Map<String, Account> accounts) {
    final account = accounts[accountId];
    if (account == null) return FormGap.account;
    if (amount.money(account.currency).isZero) return FormGap.amount;
    if (kind == EntryKind.transfer) {
      final to = accounts[toAccountId];
      return to == null ||
              to.id == account.id ||
              to.currency.code != account.currency.code
          ? FormGap.destination
          : null;
    }
    return parts.isNotEmpty && !leftToAssign(account.currency).isZero
        ? FormGap.parts
        : null;
  }

  /// The entry to save. Only without a [gap]. What the form does not show, such
  /// as the text of the bank, is kept as it was.
  Entry toEntry(
    Map<String, Account> accounts, {
    required DateTime now,
    required Day today,
  }) {
    final currency = accounts[accountId]!.currency;
    final day = this.day ?? today;
    if (kind == EntryKind.transfer) {
      final money = amount.money(currency);
      final before = saved is Transfer ? saved! as Transfer : null;
      final arrival = before?.arrivalDay;
      return Transfer(
        id: before?.id,
        fromId: accountId!,
        toId: toAccountId!,
        day: day,
        arrivalDay: arrival == null || arrival <= day ? null : arrival,
        sent: money,
        received: money,
        note: note,
        tags: tags,
        source: before?.source ?? EntrySource.manual,
      );
    }
    final before = saved is Payment ? saved! as Payment : null;
    Money signed(TypedAmount typed) => kind == EntryKind.expense
        ? -typed.money(currency)
        : typed.money(currency);
    final total = signed(amount);
    final typedParts = parts.isEmpty
        ? [
            FormPart(
              amount: amount,
              categoryId: categoryId,
              isGuess: isGuess,
              memo: before?.splits.length == 1
                  ? before!.splits.single.memo
                  : null,
            ),
          ]
        : parts;
    return Payment(
      id: before?.id,
      accountId: accountId!,
      day: day,
      amount: total,
      splits: [
        for (final (index, part) in typedParts.indexed)
          Split(
            amount: parts.isEmpty ? total : signed(part.amount),
            categoryId: part.categoryId,
            memo: part.memo,
            source: _sourceOf(part, before, index),
          ),
      ],
      payee: payee,
      note: note,
      tags: tags,
      rawText: before?.rawText,
      occurredAt: before == null
          ? (day == today ? now.toUtc() : null)
          // The hour of another day says nothing.
          : (day == before.day ? before.occurredAt : null),
      status: before?.status ?? EntryStatus.pending,
      source: before?.source ?? EntrySource.manual,
    );
  }

  /// A category that was not touched keeps saying who chose it.
  CategorySource _sourceOf(FormPart part, Payment? before, int index) {
    if (part.categoryId == null) return CategorySource.none;
    if (before != null && index < before.splits.length) {
      final split = before.splits[index];
      if (split.categoryId == part.categoryId) return split.source;
    }
    return part.isGuess ? CategorySource.payeeDefault : CategorySource.user;
  }

  /// Another kind of entry. A refund goes to the category of the purchase, so
  /// an expense keeps its categories when it becomes an income; the reverse
  /// makes no sense.
  EntryForm withKind(EntryKind kind, {required Set<String> incomeCategories}) {
    if (kind != EntryKind.expense) return copyWith(kind: kind);
    return _withCategories((id) => !incomeCategories.contains(id))
        .copyWith(kind: kind);
  }

  /// The money is on [account]: only the decimals it has are kept.
  EntryForm withAccount(Account account) => copyWith(
    accountId: account.id,
    amount: amount.fitted(account.currency),
    parts: [
      for (final part in parts)
        part.withAmount(part.amount.fitted(account.currency)),
    ],
  );

  /// One part is no division.
  EntryForm withParts(List<FormPart> parts) => parts.length == 1
      ? copyWith(
          parts: const [],
          categoryId: () => parts.single.categoryId,
          isGuess: parts.single.isGuess,
        )
      : copyWith(parts: parts, categoryId: () => null);

  /// Without the categories that are gone since it was typed.
  EntryForm withOnly(Set<String> categories) =>
      _withCategories(categories.contains);

  EntryForm _withCategories(bool Function(String) isKept) {
    String? kept(String? id) => id != null && isKept(id) ? id : null;
    if (kept(categoryId) == categoryId &&
        parts.every((part) => kept(part.categoryId) == part.categoryId)) {
      return this;
    }
    return copyWith(
      categoryId: () => kept(categoryId),
      isGuess: isGuess && kept(categoryId) != null,
      parts: [
        for (final part in parts)
          if (kept(part.categoryId) == part.categoryId)
            part
          else
            part.withCategory(null),
      ],
    );
  }

  EntryForm copyWith({
    EntryKind? kind,
    TypedAmount? amount,
    String? accountId,
    String? toAccountId,
    String? Function()? categoryId,
    bool isGuess = false,
    List<FormPart>? parts,
    String? payee,
    Day? Function()? day,
    String? note,
    Set<String>? tags,
  }) => EntryForm(
    kind: kind ?? this.kind,
    amount: amount ?? this.amount,
    accountId: accountId ?? this.accountId,
    toAccountId: toAccountId ?? this.toAccountId,
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    isGuess: categoryId == null ? this.isGuess : isGuess,
    parts: parts ?? this.parts,
    payee: payee ?? this.payee,
    day: day == null ? this.day : day(),
    note: note ?? this.note,
    tags: tags ?? this.tags,
    saved: saved,
  );

  /// The same thing again, today.
  EntryForm duplicate() => EntryForm(
    kind: kind,
    amount: amount,
    accountId: accountId,
    toAccountId: toAccountId,
    categoryId: categoryId,
    isGuess: isGuess,
    parts: parts,
    payee: payee,
    note: note,
    tags: tags,
  );
}
