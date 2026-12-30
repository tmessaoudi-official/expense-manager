import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// An amount that is asked for (`OBL-009`), and what it is a date of.
typedef Asked = ({Followed of, ToCheck check});

/// All of them, the oldest first.
// The type of a provider is not exported.
// ignore: specify_nonobvious_property_types
final askedProvider = Provider.autoDispose<List<Asked>>((ref) {
  final read = ref.watch(seriesProvider);
  // What was read before an error is not true any more.
  return read.hasError ? const [] : askedOf(read.value ?? const []);
});

List<Asked> askedOf(Iterable<Followed> all) => [
  for (final of in all)
    for (final check in of.toCheck) (of: of, check: check),
]..sort((a, b) => a.check.date.day.compareTo(b.check.date.day));

extension AskedAmounts on List<Asked> {
  List<Asked> on(String? accountId) => [
    for (final one in this)
      if (one.check.date.terms.accountId == accountId) one,
  ];

  /// Those of the accounts that are counted in that currency.
  List<Asked> of(Currency pocket, Iterable<AccountBalance> accounts) => [
    for (final held in accounts)
      if (held.balance.currency.code == pocket.code) ...on(held.account.id),
  ];

  /// Those of the accounts of which the money is told apart (`ENG-001`).
  List<Asked> apart(Currency pocket, Iterable<AccountBalance> accounts) {
    final total = {for (final held in inTotal(accounts)) held.account.id};
    return of(
      pocket,
      accounts.where((held) => !total.contains(held.account.id)),
    );
  }

  /// The usual amounts that count in the balance of that account until the
  /// user answers. They are no entries.
  Money shownOn(AccountBalance held) => held.balance + _estimateOn(held);

  Money _estimateOn(AccountBalance held) => Money.sum([
    for (final one in on(held.account.id)) ?one.check.estimate?.usual,
  ], held.balance.currency);
}

extension AskedOf on Followed {
  /// How the amount of [date] is asked for. Null when it is not.
  ToCheck? askedOn(Day date) =>
      this.toCheck.where((one) => one.date.day == date).firstOrNull;
}
