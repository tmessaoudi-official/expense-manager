import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ledger/shares.dart';
import 'package:expense_manager/receipts/receipt_desk.dart';
import 'package:expense_manager/receipts/receipt_form.dart';
import 'package:flutter/foundation.dart';
import 'package:store/store.dart';

/// One way to pay that is printed, and the account the user gave to it.
typedef PaidWay = ({ReceiptPayment way, Account? account});

/// What the user says of a receipt while they look at it (`SCR-005`). The form
/// of its expense is kept apart: what is said here is worked into it each time,
/// so that nothing has to be undone when they change their mind.
@immutable
final class ReceiptReview {
  const new(
    this.hand, {
    this.accounts = const {},
    this.ticked = const {},
    this.moved = const {},
    this.isShared = true,
    this.keepsPhoto,
  });

  factory of(ReceiptAtHand hand) =>
      ReceiptReview(hand, accounts: hand.accounts);

  final ReceiptAtHand hand;

  /// The account of each way to pay, by its printed name.
  final Map<String, String> accounts;

  /// The lines that wait for a category, by their order.
  final Set<int> ticked;

  /// The category of the lines that left the main one, by their order.
  final Map<int, String> moved;

  /// False once the user said that one account paid it all.
  final bool isShared;

  /// Null while the user said nothing: the setting says it.
  final bool? keepsPhoto;

  List<ReceiptItem> get items => hand.draft?.items ?? const [];

  ReceiptReview copyWith({
    Map<String, String>? accounts,
    Set<int>? ticked,
    Map<int, String>? moved,
    bool? isShared,
    bool? keepsPhoto,
  }) => ReceiptReview(
    hand,
    accounts: accounts ?? this.accounts,
    ticked: ticked ?? this.ticked,
    moved: moved ?? this.moved,
    isShared: isShared ?? this.isShared,
    keepsPhoto: keepsPhoto ?? this.keepsPhoto,
  );

  /// The two ways that paid what is typed in [form], the account that the
  /// expense is written on first. Null when the receipt does not say so, or
  /// what is typed is something else.
  (PaidWay, PaidWay)? waysOf(EntryForm form, Map<String, Account> all) {
    if (!isShared || form.kind != EntryKind.expense) return null;
    final [one, other] = switch (twoWays(hand.draft)) {
      [final one, final other] => [one, other],
      _ => const <ReceiptPayment?>[null, null],
    };
    if (one == null || other == null) return null;
    final currency = one.amount.currency;
    final account = all[form.accountId];
    if (account == null ||
        form.currencyOn(account).code != currency.code ||
        form.amount.money(currency) != hand.draft!.total!.abs()) {
      return null;
    }
    PaidWay said(ReceiptPayment way) {
      final given = all[accounts[way.label]];
      return (
        way: way,
        account: given?.currency.code == currency.code ? given : null,
      );
    }

    final (first, second) = (said(one), said(other));
    // The one that was there before the receipt keeps its entry.
    final isOfSecond = switch (hand.pays) {
      final entry? => second.account?.id == entry.accountId,
      // A loan, say, covers nothing.
      null => switch ((first.account, second.account)) {
        (final a?, final b?) => !b.covers(a) && a.covers(b),
        _ => false,
      },
    };
    return isOfSecond ? (second, first) : (first, second);
  }

  /// Who pays, when two ways did and their accounts are known.
  static Shares? sharesOf((PaidWay, PaidWay)? ways) => switch (ways) {
    (
      (way: final own, account: final account?),
      (way: final rest, account: final other?),
    )
        when other.covers(account) =>
      Shares(
        account: account,
        other: other,
        own: own.amount,
        rest: rest.amount,
        isSaid: true,
      ),
    _ => null,
  };

  /// Whether the lines are in the currency that is typed.
  bool hasLines(Currency typedIn) =>
      items.isNotEmpty && hand.draft!.currency.code == typedIn.code;

  /// What is written of [form] in [currency]: on the account that paid, with
  /// the lines that were moved. Null when those are worth more than the total.
  EntryForm? written(EntryForm form, Currency currency, Shares? shares) {
    final on = shares == null
        ? form
        : form.copyWith(accountId: shares.account.id);
    if (moved.isEmpty || form.parts.isNotEmpty || !hasLines(currency)) {
      return on;
    }
    return withMoved(
      on,
      movedSums(items, moved, currency: currency),
      currency: currency,
    );
  }

  /// The printed names whose account is known once [entry] is saved, to propose
  /// it the next time.
  Map<String, String> namesFor(Payment entry, (PaidWay, PaidWay)? ways) {
    if (ways case (
      (way: final a, account: final one?),
      (way: final b, account: final two?),
    )) {
      return {a.label: one.id!, b.label: two.id!};
    }
    return switch (hand.draft?.paidWith) {
      [final only]
          when entry.cover == null &&
              only.amount.currency.code == entry.amount.currency.code =>
        {only.label: entry.accountId},
      _ => const {},
    };
  }
}
