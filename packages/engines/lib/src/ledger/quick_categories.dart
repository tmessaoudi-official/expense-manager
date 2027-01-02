import 'package:engines/src/ledger/entry.dart';
import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/ledger/names.dart';
import 'package:engines/src/time/day.dart';

/// Up to [most] categories to offer first for a payment to [payee], the most
/// likely first: the usual one of the payee, the ones it had, then the ones
/// used most among the [recent] entries. Only categories in [among] are
/// offered. What came from another app says nothing of them before [since].
List<String> quickCategories({
  required Iterable<Entry> recent,
  required Set<String> among,
  String? payee,
  String? usual,
  Day? since,
  int most = 3,
}) {
  final name = payee == null ? null : foldName(payee);
  final (own, all) = (<String, int>{}, <String, int>{});
  for (final entry in recent) {
    if (entry is! Payment) continue;
    final isHistory = entry.source == EntrySource.migration;
    if (isHistory && since != null && entry.day < since) continue;
    final isOwn =
        name != null && entry.payee != null && foldName(entry.payee!) == name;
    for (final split in entry.splits) {
      final id = split.categoryId;
      if (id == null || !among.contains(id)) continue;
      all.update(id, (count) => count + 1, ifAbsent: () => 1);
      if (isOwn) own.update(id, (count) => count + 1, ifAbsent: () => 1);
    }
  }
  return {
    if (usual != null && among.contains(usual)) usual,
    ..._byUse(own),
    ..._byUse(all),
  }.take(most).toList();
}

/// The most used first. The latest wins a tie: it was counted first.
Iterable<String> _byUse(Map<String, int> uses) {
  final order = [...uses.keys];
  return [...order]..sort((a, b) {
    final byCount = uses[b]!.compareTo(uses[a]!);
    return byCount != 0 ? byCount : order.indexOf(a) - order.indexOf(b);
  });
}
