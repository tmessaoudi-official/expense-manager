import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// What was lent and borrowed, for each person and currency (`LED-020`).
final loansProvider = StreamProvider<List<LoansOf>>(
  (ref) => ref.watch(storeProvider).loans.watch(ref.watch(todayProvider)),
  retry: (_, _) => null,
);

/// What each entry that is a loan was, going by what was owed before it. Empty
/// while the ledger is read.
final loanWaysProvider = Provider<Map<String, LoanWay>>(
  (ref) => {
    for (final one in ref.watch(loansProvider).value ?? const <LoansOf>[])
      for (final line in one.trail.lines) line.move.id: line.way,
  },
);

/// The names to offer for a loan in [currency]: those who owe or are owed
/// something first, then the [others], each once.
List<String> offeredForLoan(
  List<LoansOf> loans,
  Iterable<String> others, {
  required Currency currency,
}) {
  final open = [
    for (final one in loans)
      if (one.currency == currency && !one.trail.now.isZero) one,
  ]..sort((a, b) => b.trail.now.abs().compareTo(a.trail.now.abs()));
  final seen = <String>{};
  return [
    for (final name in [for (final one in open) one.name, ...others])
      if (seen.add(foldName(name))) name,
  ];
}

/// What the person called [name] owes without a loan and with it, below zero
/// when the user does. Of a [day] to come, all that is expected counts.
/// [amount] is above zero when the user gives; [entryId] is the loan itself,
/// when it is saved.
({Money before, Money after}) owedAround(
  List<LoansOf> loans, {
  required String name,
  required Money amount,
  required Day day,
  required Day today,
  String? entryId,
}) {
  final folded = foldName(name);
  final trail = loansOf(
    [
      for (final one in loans)
        if (one.currency == amount.currency && foldName(one.name) == folded)
          for (final move in one.moves)
            if (move.id != entryId) move,
    ],
    currency: amount.currency,
    today: today,
  );
  final before = day > today ? trail.now + trail.expected : trail.now;
  return (before: before, after: before + amount);
}
