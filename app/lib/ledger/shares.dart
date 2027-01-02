import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:flutter/foundation.dart';
import 'package:store/store.dart';

/// Who pays the purchase that is typed, when its account does not pay all of it
/// by itself (`LED-014`).
@immutable
final class Shares {
  const new({
    required this.account,
    required this.other,
    required this.own,
    required this.rest,
    this.reason,
    this.isSaid = false,
  });

  final Account account;

  /// The account that pays the [rest]. Null when nothing does: the purchase is
  /// stopped.
  final Account? other;

  /// What [account] pays, and what is left of the purchase. None is below zero.
  final Money own;
  final Money rest;

  /// What limits the account. Null when it is not the limits that share.
  final LimitReason? reason;

  /// The user shared it by hand, or it was saved so.
  final bool isSaid;

  bool get isStopped => other == null;

  /// The account the purchase is written on: the other one when the first pays
  /// nothing.
  Account get payer => own.isZero ? other ?? account : account;

  /// What is written with the purchase.
  Cover? get cover => switch (other) {
    final other? when !own.isZero && !rest.isZero => (
      accountId: other.id!,
      amount: rest,
    ),
    _ => null,
  };
}

/// Whether the limits of its account say something of what is typed in [form]:
/// a purchase that is new, or that moved since it was saved. What a file or a
/// series brought, and what the bank confirmed, happened already.
bool isLimited(EntryForm form, Account account, {required bool isOfSeries}) {
  if (form.kind != EntryKind.expense || account.limits == null || isOfSeries) {
    return false;
  }
  // Money whose last day has passed is taken off, not spent.
  if (form.expiresOn != null) return false;
  return switch (form.saved) {
    null => true,
    Payment(
      source: EntrySource.manual || EntrySource.receipt,
      status: EntryStatus.pending,
      feeOfId: null,
    ) =>
      !isAsSaved(form),
    _ => false,
  };
}

/// Whether the money of [form] moves as it was saved: as much, on the same day,
/// from the same account.
bool isAsSaved(EntryForm form) {
  final before = form.saved;
  if (before is! Payment) return false;
  final was = EntryForm.of(before);
  final currency = (before.foreign?.original ?? before.amount).currency;
  final own = before.amount.currency;
  return form.kind == was.kind &&
      form.accountId == was.accountId &&
      form.currency?.code == was.currency?.code &&
      (form.day ?? before.day) == before.day &&
      form.amount.money(currency) == was.amount.money(currency) &&
      form.other.money(own) == was.other.money(own);
}

/// Who pays what is typed in [form] on [day]. Null when its account pays all of
/// it, and nobody said otherwise. [accounts] holds every one, by identifier;
/// [limits] is null where [isLimited] is false. [rates] are those of the day.
Shares? sharesOf(
  EntryForm form, {
  required Map<String?, Account> accounts,
  required LimitsOnDay? limits,
  required Day day,
  List<FxRate> rates = const [],
}) {
  final account = accounts[form.accountId];
  if (account == null || form.kind != EntryKind.expense) return null;
  if (form.isForeignOn(account)) {
    return _foreign(form, account, limits, day, rates);
  }
  final amount = form.amount.money(account.currency);
  if (amount.isZero) return null;
  Shares shared(String id, Money rest, {LimitReason? reason}) {
    final all = rest < amount ? rest : amount;
    return Shares(
      account: account,
      other: accounts[id],
      own: amount - all,
      rest: all,
      reason: reason,
      isSaid: reason == null,
    );
  }

  if (form.cover case (:final accountId, amount: final typed)
      when _isStillGiven(form, account, accounts[accountId], limits)) {
    return shared(accountId, typed.money(account.currency));
  }
  if (limits != null) {
    final (share: _, :rest, :reason) = limits.shareOf(amount, day);
    if (reason == null) return null;
    return switch (limits.restAccountId) {
      final id? => shared(id, rest, reason: reason),
      null => _stopped(account, amount, rest, reason),
    };
  }
  // Without limits to say something else, it stays shared as it was.
  if (form.saved case Payment(cover: (:final accountId, amount: final rest))
      when form.accountId == (form.saved! as Payment).accountId &&
          rest < amount) {
    return shared(accountId, rest);
  }
  return null;
}

/// What the account of [form] holds, when it stops the user beyond its limits
/// and the purchase is within them but above that: the bank may have more than
/// the app knows (`LED-014` acceptance 8). Null when there is nothing to say,
/// and what is typed takes the same things as in [sharesOf].
Money? aboveHeld(
  EntryForm form, {
  required Map<String?, Account> accounts,
  required LimitsOnDay? limits,
  required Day day,
  List<FxRate> rates = const [],
}) {
  final account = accounts[form.accountId];
  final balance = limits?.balance;
  if (account == null ||
      balance == null ||
      limits!.limits.beyond != BeyondLimit.stop ||
      sharesOf(
            form,
            accounts: accounts,
            limits: limits,
            day: day,
            rates: rates,
          ) !=
          null) {
    return null;
  }
  final amount = form.isForeignOn(account)
      ? form.settledOn(account, rates: rates, day: day).amount.abs()
      : form.amount.money(account.currency);
  final nothing = Money.zero(account.currency);
  final held = balance < nothing ? nothing : balance;
  return held < amount ? held : null;
}

/// Whether the share that was typed in [form] still holds: a draft can come
/// back after the account began to stop or lost its limits, or after the
/// [other] one was put away. What is saved shared stays so, whoever pays the
/// rest now.
bool _isStillGiven(
  EntryForm form,
  Account account,
  Account? other,
  LimitsOnDay? limits,
) {
  if (other == null || limits?.limits.beyond == BeyondLimit.stop) return false;
  final payer = switch (form.saved) {
    Payment(accountId: final on, cover: (:final accountId, amount: _))
        when on == account.id =>
      accountId,
    _ => null,
  };
  return payer == other.id ||
      (payer != null || account.limits != null) && other.covers(account);
}

/// The estimate of a purchase in another currency moves with its rate: it is
/// never shared, only stopped.
Shares? _foreign(
  EntryForm form,
  Account account,
  LimitsOnDay? on,
  Day day,
  List<FxRate> rates,
) {
  if (on == null) return null;
  final typed = form.amount.money(form.currencyOn(account));
  if (typed.isZero) return null;
  final amount = form.settledOn(account, rates: rates, day: day).amount.abs();
  // What it takes from the account may not be known yet: a day on which nothing
  // is paid stops it all the same.
  final closed = on.limits.closedOn(day);
  if (closed != null) return _stopped(account, amount, amount, closed);
  final (share: _, :rest, :reason) = on.shareOf(amount, day);
  return reason == null ? null : _stopped(account, amount, rest, reason);
}

Shares _stopped(Account account, Money all, Money rest, LimitReason reason) =>
    Shares(
      account: account,
      other: null,
      own: all - rest,
      rest: rest,
      reason: reason,
    );
