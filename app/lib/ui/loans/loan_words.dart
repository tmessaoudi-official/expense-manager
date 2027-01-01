import 'package:engines/engines.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter/widgets.dart';
import 'package:store/store.dart';

/// Who owes [money], as the texts ask for it: above zero it is the person.
String sideOf(Money money) => money.isZero
    ? 'none' // not shown: what the texts choose by
    : money.isNegative
    ? 'you' // not shown: what the texts choose by
    : 'them'; // not shown: what the texts choose by

extension LoanWords on BuildContext {
  /// What the person called [name] owes, or is owed when [money] is below zero,
  /// in the words that [say] has for it.
  String owed(
    Money money,
    String name, {
    String Function(String side, String name, String amount)? say,
  }) => (say ?? texts.loanOwed)(sideOf(money), name, this.money(money.abs()));
}

extension OpenLoans on LoansOf {
  /// Something is owed, or is about to change.
  bool get isOpen => !trail.now.isZero || trail.coming != null;
}

/// The currencies of [all], in the order of their codes.
List<Currency> currenciesOf(Iterable<LoansOf> all) => [
  ...{for (final one in all) one.currency},
]..sort((a, b) => a.code.compareTo(b.code));

/// What the user is owed in [currency], and what they owe, above zero.
({Money owed, Money owing}) owedIn(Iterable<LoansOf> all, Currency currency) {
  var (owed, owing) = (Money.zero(currency), Money.zero(currency));
  for (final one in all) {
    final now = one.trail.now;
    if (one.currency != currency) continue;
    if (now.isNegative) {
      owing += now.abs();
    } else {
      owed += now;
    }
  }
  return (owed: owed, owing: owing);
}
