import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// What is left of an amount whose last day has passed (`LED-015`).
typedef Passed = ({LimitedToday of, LeftUntil left});

/// All that is to be asked about today, the oldest first.
// The type of a provider is not exported.
// ignore: specify_nonobvious_property_types
final passedProvider = Provider.autoDispose<List<Passed>>((ref) {
  final read = ref.watch(limitedProvider);
  // What was read before an error is not true any more.
  if (read.hasError) return const [];
  final today = ref.watch(todayProvider);
  return [
    for (final of in read.value?.values ?? const <LimitedToday>[])
      for (final left in of.askedOn(today)) (of: of, left: left),
  ]..sort((a, b) => a.left.on.compareTo(b.left.on));
});

/// An entry that may have taken off all of what is left, a line of the bank
/// say.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final takenOffProvider = FutureProvider.autoDispose
    .family<Payment?, ({String accountId, Day on})>((ref, asked) {
      // Another entry may be the one, or it may be answered.
      ref.watch(limitedProvider);
      return ref
          .watch(storeProvider)
          .expiries
          .takenOffBy(asked.accountId, asked.on, ref.watch(todayProvider));
    }, retry: (_, _) => null);

/// What was taken off beyond what was left, of one account.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final tooMuchProvider = FutureProvider.autoDispose
    .family<List<TooMuch>, String>((ref, accountId) async {
      final of = ref.watch(limitedProvider).value?[accountId];
      if (of == null || of.days.tooMuch.isEmpty) return const [];
      return await ref
          .watch(storeProvider)
          .expiries
          .tooMuchOn(accountId, ref.watch(todayProvider));
    }, retry: (_, _) => null);
