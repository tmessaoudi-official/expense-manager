import 'package:engines/src/fx/conversion.dart';
import 'package:engines/src/ledger/budget_line.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';

/// A category over all the currencies that it has a limit in, seen in one of
/// them. It is for display only and has no pace: the state of a limit never
/// follows an exchange rate (`BUD-003` acceptance 2).
final class JointLine {
  const new _({
    required this.categoryId,
    required this.limit,
    required this.carried,
    required this.spent,
    required this.leftOut,
    required this.leftOutBefore,
    required this.isEstimated,
    required this.withoutRate,
  });

  final String categoryId;
  final Money limit;
  final Money carried;
  final Money spent;

  /// The same as in each `LineState`.
  final Money leftOut;
  final Money leftOutBefore;
  final bool isEstimated;
  final Set<String> withoutRate;

  Money get available => limit + carried;
  Money get remaining => available - spent;
}

/// The [lines] in the order of their categories, seen [into] one currency at
/// the [rates] of the others, by their codes. A line whose currency has none is
/// in no figure.
List<JointLine> seenTogether(
  Iterable<({String categoryId, LineState state})> lines,
  Currency into, {
  required Map<String, AppliedRate> rates,
}) {
  final byCategory = <String, List<LineState>>{};
  for (final (:categoryId, :state) in lines) {
    final code = state.limit.currency.code;
    if (code != into.code && !rates.containsKey(code)) continue;
    final all = byCategory[categoryId] ??= [];
    // What needs no rate comes first, and is the one that counts below.
    code == into.code ? all.insert(0, state) : all.add(state);
  }
  return [
    for (final MapEntry(key: id, value: states) in byCategory.entries)
      _joined(
        id,
        states,
        (all) => Money.sum([
          for (final money in all)
            if (rates[money.currency.code] case final rate?
                when money.currency.code != into.code)
              rate.apply(money, into)
            else
              money,
        ], into),
      ),
  ];
}

JointLine _joined(
  String categoryId,
  List<LineState> states,
  Money Function(Iterable<Money>) seen,
) {
  Money sum(LineState state, Iterable<Spending> all) =>
      Money.sum(all.map((one) => one.amount), state.limit.currency);
  Money once(List<Spending> Function(LineState) of) => seen([
    for (final (index, kept) in _once([...states.map(of)]).indexed)
      sum(states[index], kept),
  ]);

  // It was taken off what each line carried: all but once is given back.
  final taken = [
    for (final state in states)
      [
        for (final one in state.behind)
          if (one.day >= state.carriedFrom) one,
      ],
  ];
  final all = [
    for (final kept in _once([
      for (final state in states) [...state.behind, ...state.counted],
    ]))
      ...kept,
  ];
  return JointLine._(
    categoryId: categoryId,
    limit: seen(states.map((one) => one.limit)),
    carried: seen([
      for (final (index, kept) in _once(taken).indexed)
        states[index].carried +
            sum(states[index], taken[index]) -
            sum(states[index], kept),
    ]),
    spent: once((state) => state.counted),
    leftOut: once((state) => state.aside),
    leftOutBefore: once((state) => state.asideBefore),
    isEstimated: all.any((one) => one.isEstimated),
    withoutRate: {for (final one in all) ...one.withoutRate},
  );
}

/// A price in dinars paid with a card in euros can be in a line of each: it was
/// spent once. It stays in the first one that knows an amount for it.
List<List<Spending>> _once(List<List<Spending>> lists) {
  final held = <String, ({int list, bool isMissing})>{};
  for (final (list, all) in lists.indexed) {
    for (final Spending(:id, :amount, :withoutRate) in all) {
      final isMissing = amount.isZero && withoutRate.contains(id);
      if (held[id] case final other? when isMissing || !other.isMissing) {
        continue;
      }
      held[id] = (list: list, isMissing: isMissing);
    }
  }
  return [
    for (final (list, all) in lists.indexed)
      [
        for (final one in all)
          if (held[one.id]!.list == list) one,
      ],
  ];
}
