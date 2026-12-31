import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// What moved on an account on one day, all its transactions together.
final class DayTotal {
  const new(this.day, this.amount);

  final Day day;
  final Money amount;
}

/// The balance at the end of [day] (`ENG-001` rule 1). [opening] was on the
/// account when the day [since] began: what is older is in it already. Null
/// when nobody gave it, and then everything counts.
Money balanceOn(
  Day day, {
  required Money opening,
  required Day? since,
  required Iterable<DayTotal> movements,
}) {
  var balance = opening;
  for (final movement in movements) {
    final isOlder = since != null && movement.day < since;
    if (movement.day <= day) {
      if (!isOlder) balance += movement.amount;
    } else if (isOlder) {
      balance -= movement.amount;
    }
  }
  return balance;
}

/// An account with its balance on the day asked for.
final class AccountState {
  const new({
    required this.balance,
    required this.type,
    required this.convertibility,
    required this.isOnBudget,
    required this.isArchived,
    this.isApart = false,
  });

  final Money balance;
  final AccountType type;
  final Convertibility convertibility;
  final bool isOnBudget;
  final bool isArchived;

  /// Whether its money does not work everywhere (`LED-014`).
  final bool isApart;

  /// Such money is in no total, unless the user counts it in what can be spent.
  bool get isInTotal => isOnBudget || !isApart;

  /// Whether its money is counted in what can be spent.
  bool get isSpendable =>
      isOnBudget &&
      type != AccountType.loan &&
      convertibility != Convertibility.blocked;
}

/// All the money held in one currency. Pockets are never added together
/// (`ENG-001` rule 3).
final class Pocket {
  const new _({
    required this.total,
    required this.apart,
    required this.spendable,
    required this.movable,
    required this.hasLocalOnly,
    required this.isLocalOnly,
  });

  /// Every account that is not archived, savings and loans included, but for
  /// what is [apart].
  final Money total;

  /// What does not work everywhere. Null when no account holds such money.
  final Money? apart;
  final Money spendable;

  /// What of [spendable] may be converted: money that stays in its country
  /// never feeds another pocket.
  final Money movable;

  /// Part of it stays in the country: the screen says "local only".
  final bool hasLocalOnly;

  /// All of it does.
  final bool isLocalOnly;

  Currency get currency => total.currency;
}

/// One pocket for each currency, in the order the accounts name them.
List<Pocket> pocketsOf(Iterable<AccountState> accounts) {
  final byCurrency = <String, List<AccountState>>{};
  for (final account in accounts) {
    if (account.isArchived) continue;
    byCurrency
        .putIfAbsent(account.balance.currency.code, () => [])
        .add(account);
  }
  return [
    for (final held in byCurrency.values)
      Pocket._(
        total: _sum(
          held.where((account) => account.isInTotal),
          held.first.balance.currency,
        ),
        apart: held.every((account) => account.isInTotal)
            ? null
            : _sum(held.where((account) => !account.isInTotal)),
        spendable: _sum(
          held.where((account) => account.isSpendable),
          held.first.balance.currency,
        ),
        movable: _sum(
          held.where((account) => account.isSpendable && !_staysThere(account)),
          held.first.balance.currency,
        ),
        hasLocalOnly: held.any(_staysThere),
        isLocalOnly: held.every(_staysThere),
      ),
  ];
}

bool _staysThere(AccountState account) =>
    account.convertibility == Convertibility.localOnly;

Money _sum(Iterable<AccountState> accounts, [Currency? currency]) => Money.sum(
  accounts.map((account) => account.balance),
  currency ?? accounts.first.balance.currency,
);
