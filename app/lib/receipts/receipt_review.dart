import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ledger/shares.dart';
import 'package:expense_manager/receipts/receipt_desk.dart';
import 'package:expense_manager/receipts/receipt_form.dart';
import 'package:flutter/foundation.dart';
import 'package:store/store.dart';

/// One way to pay that is printed, the order it comes in, and the account the
/// user gave to it.
typedef PaidWay = ({int order, ReceiptPayment way, Account? account});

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
    this.isDaySaid = false,
    this.keepsPhoto,
    this.arePricesLost = false,
  });

  factory of(ReceiptAtHand hand) => ReceiptReview(
    hand,
    accounts: hand.accounts,
    keepsPhoto: hand.isPhotoKept ? true : null,
  );

  final ReceiptAtHand hand;

  /// The account of each way to pay, by its order.
  final Map<int, String> accounts;

  /// The lines that wait for a category, by their order.
  final Set<int> ticked;

  /// The category of the lines that left the main one, by their order.
  final Map<int, String> moved;

  /// False once the user said that one account paid it all.
  final bool isShared;

  /// The user picked the day.
  final bool isDaySaid;

  /// Null while the user said nothing: the setting says it.
  final bool? keepsPhoto;

  /// It was read again in another currency: the prices that the user had put
  /// right were of the first one.
  final bool arePricesLost;

  List<ReceiptItem> get items => hand.draft?.items ?? const [];

  /// The day was not read, and that of today stands for it until the user says
  /// another.
  bool get isDayMissing =>
      !isDaySaid &&
      hand.pays == null &&
      hand.draft != null &&
      hand.draft!.day == null;

  /// The same receipt, read again as [hand]. What was said of its lines stays
  /// when they are the same ones.
  ReceiptReview readAgain(ReceiptAtHand hand) {
    final now = hand.draft?.items ?? const <ReceiptItem>[];
    final areSame = listEquals(
      [for (final item in now) item.printed],
      [for (final item in items) item.printed],
    );
    return ReceiptReview(
      hand,
      accounts: hand.accounts,
      ticked: areSame ? ticked : const {},
      moved: areSame ? moved : const {},
      isShared: isShared,
      isDaySaid: isDaySaid,
      keepsPhoto: keepsPhoto,
      arePricesLost: arePricesLost || _prices(this.hand) > _prices(hand),
    );
  }

  static int _prices(ReceiptAtHand hand) =>
      hand.said.values.where((one) => one.amount != null).length;

  /// The same once the line of [order] was put right.
  ReceiptReview saying(int order, ItemSaid said) =>
      copyWith(hand: hand.saying(order, said));

  ReceiptReview copyWith({
    ReceiptAtHand? hand,
    Map<int, String>? accounts,
    Set<int>? ticked,
    Map<int, String>? moved,
    bool? isShared,
    bool? isDaySaid,
    bool? keepsPhoto,
  }) => ReceiptReview(
    hand ?? this.hand,
    accounts: accounts ?? this.accounts,
    ticked: ticked ?? this.ticked,
    moved: moved ?? this.moved,
    isShared: isShared ?? this.isShared,
    isDaySaid: isDaySaid ?? this.isDaySaid,
    keepsPhoto: keepsPhoto ?? this.keepsPhoto,
    arePricesLost: arePricesLost,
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
    PaidWay said(int order, ReceiptPayment way) {
      final given = all[accounts[order]];
      return (
        order: order,
        way: way,
        account: given?.currency.code == currency.code ? given : null,
      );
    }

    final (first, second) = (said(0, one), said(1, other));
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
      (order: _, way: final own, account: final account?),
      (order: _, way: final rest, account: final other?),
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

  /// Whether a printed name says which of [ways] it is. When both print the
  /// same, or nobody knows, it is of no use the next time.
  bool areNamed((PaidWay, PaidWay) ways) =>
      !hand.areWaysUnsure &&
      paymentNameKey(ways.$1.way.label) != paymentNameKey(ways.$2.way.label);

  /// Whether lines can go to another category: those of an expense, in the
  /// currency that is typed. What was divided by hand is not divided again.
  bool hasLines(EntryForm form, Currency typedIn) =>
      form.kind == EntryKind.expense &&
      form.parts.isEmpty &&
      items.isNotEmpty &&
      hand.draft!.currency.code == typedIn.code;

  /// What is written of [form] in [currency]: on the account that paid, which
  /// has no fee of another one, with the lines that were moved. Null when those
  /// are worth more than the total.
  EntryForm? written(EntryForm form, Currency currency, Shares? shares) {
    final on = shares == null
        ? form
        : form.withAccount(shares.account, printed: currency);
    if (moved.isEmpty || !hasLines(form, currency)) return on;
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
      (order: _, way: final a, account: final one?),
      (order: _, way: final b, account: final two?),
    )) {
      return areNamed(ways) ? {a.label: one.id!, b.label: two.id!} : const {};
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
