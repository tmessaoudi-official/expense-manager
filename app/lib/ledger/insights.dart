import 'dart:convert';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/budgets.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// What the app can point out, or propose. Each kind has its switch
/// (`GRD-010`).
enum InsightKind {
  limits('limits'),
  unusual('unusual'),
  again('again'),
  prices('prices'),
  subscriptions('subscriptions'),

  /// Told on the first page, beside the pocket it is about.
  week('week'),

  /// What was ended, and is charged again.
  back('back'),

  // What is only ever proposed.
  trials('trials'),
  cancelBy('cancelBy'),
  putOff('putOff'),
  awaited('awaited'),
  yearly('yearly'),
  usual('usual'),

  /// Never pushed: it waits in its page.
  review('review');

  new(this.key);

  /// What it is kept as.
  final String key;
}

/// Something worth knowing (`COA-004`). It is worked out from the ledger each
/// time, and nothing of it is kept but its [key] once the user has seen it.
sealed class Insight {
  const new();

  InsightKind get kind;

  /// The same as long as it says the same thing.
  String get key;
}

/// A limit that is over, or that runs out before its period ends (`INS-003`).
final class LimitInsight extends Insight {
  const new(this.line);

  final BudgetLine line;

  @override
  InsightKind get kind => .limits;

  @override
  String get key {
    final BudgetLine(key: of, :state) = line;
    return [
      'b', of.categoryId, of.currency.code, of.span.name, //
      state.period.first, state.limit.minor, state.pace.state?.name,
    ].join('|');
  }
}

/// A payment that is not like the others (`INS-007`, `INS-008`).
final class OddInsight extends Insight {
  const new(this.odd);

  final OddCharge odd;

  @override
  InsightKind get kind => switch (odd) {
    UnusualAmount() => .unusual,
    SameAgain() => .again,
  };

  /// What it says when the ledger was changed since, or null when it no longer
  /// holds. [all] is what holds now.
  OddInsight? among(List<OddCharge> all) {
    final ids = {for (final charge in odd.charges) charge.id};
    return [for (final one in all) OddInsight(one)]
        .where(
          (one) =>
              one.kind == kind &&
              one.odd.charges.any((charge) => ids.contains(charge.id)),
        )
        .firstOrNull;
  }

  /// A payment that was corrected since is another one.
  @override
  String get key => [
    kind.name,
    for (final charge in odd.charges) charge.id,
    odd.last.payeeId, odd.last.day, odd.last.cost.minor, //
  ].join('|');
}

/// A bill that is not charged at the agreed price any more (`INS-004`).
final class PriceInsight extends Insight {
  const new(this.of, this.price);

  final Followed of;
  final NewPrice price;

  @override
  InsightKind get kind => .prices;

  @override
  String get key => [
    kind.name, of.id, //
    price.before.minor, price.now.minor, price.now.currency.code,
  ].join('|');
}

/// What the subscriptions add up to (`INS-009`).
final class SubscriptionsInsight extends Insight {
  const new(this.totals);

  /// The fewest that are worth adding up.
  static const fewest = 2;

  /// One for each currency they are charged in.
  final List<SubscriptionTotal> totals;

  @override
  InsightKind get kind => .subscriptions;

  @override
  String get key => [
    kind.name,
    for (final (:count, :year, month: _) in totals) ...[
      count,
      year.minor,
      year.currency.code,
    ],
  ].join('|');
}

/// Something the user ended is charged again (`ENG-019` rule 3).
final class BackInsight extends Insight {
  const new(this.of, this.endedOn);

  final Followed of;
  final Day endedOn;

  @override
  InsightKind get kind => .back;

  /// Said once: another charge says nothing more.
  @override
  String get key => [kind.name, of.id, endedOn].join('|');
}

/// What is odd among the last payments, whatever the user said of it.
// The type of a provider is not exported.
// ignore: specify_nonobvious_property_types
final oddProvider = StreamProvider.autoDispose<List<OddCharge>>(
  (ref) => ref.watch(storeProvider).insights.watchOdd(ref.watch(todayProvider)),
  retry: (_, _) => null,
);

/// What the user did to pay less, and what came of it (`COA-003`).
// The type of a provider is not exported.
// ignore: specify_nonobvious_property_types
final savingsProvider = StreamProvider.autoDispose<List<Saving>>(
  (ref) => ref
      .watch(storeProvider)
      .suggestions
      .watchSavings(ref.watch(todayProvider)),
  retry: (_, _) => null,
);

/// The kinds the user does not want.
final quietKindsProvider = Provider<Set<InsightKind>>(
  (ref) => _readOff(ref.watch(settingsProvider).value?[SettingKey.insightsOff]),
);

Set<InsightKind> _readOff(String? kept) {
  final keys = kept?.split(',').toSet() ?? const {};
  return {
    for (final kind in InsightKind.values)
      if (keys.contains(kind.key)) kind,
  };
}

/// What the user has seen and put away, the newest last.
final putAwayProvider = Provider<List<String>>(
  (ref) => _readPutAway(
    ref.watch(settingsProvider).value?[SettingKey.insightsPutAway],
  ),
);

List<String> _readPutAway(String? kept) {
  if (kept == null) return const [];
  try {
    return [...(jsonDecode(kept) as List).whereType<String>()];
    // Written by another version: nothing is lost but a word on each.
    // ignore: avoid_catching_errors
  } on TypeError {
    return const [];
  } on FormatException {
    return const [];
  }
}

/// Everything that holds now, of the kinds the user wants: the limits first,
/// those that matter most before the others, then the new prices, then the
/// payments, the newest first. What only adds up comes last. An error when a
/// part of it could not be read: "nothing to point out" would not be true.
final Provider<AsyncValue<List<Insight>>> everyInsightProvider =
    Provider.autoDispose<AsyncValue<List<Insight>>>((ref) {
      final quiet = ref.watch(quietKindsProvider);
      final settings = ref.watch(settingsProvider);
      final budget = ref.watch(
        budgetProvider((
          on: ref.watch(todayProvider),
          isWithoutOccasional: ref.watch(budgetsLeaveOccasionalOutProvider),
          into: null,
        )),
      );
      final odd = ref.watch(oddProvider);
      final series = ref.watch(seriesProvider);
      final savings = ref.watch(savingsProvider);
      for (final part in [settings, budget, odd, series, savings]) {
        if (part.hasError) return AsyncError(part.error!, part.stackTrace!);
      }
      if (!settings.hasValue ||
          !budget.hasValue ||
          !odd.hasValue ||
          !savings.hasValue ||
          !series.hasValue) {
        return const AsyncLoading();
      }
      final subscriptions = subscriptionsOf(series.requireValue);
      return AsyncData([
        for (final insight in [
          for (final line in shortOf(budget.requireValue)) LimitInsight(line),
          for (final of in series.requireValue)
            // What was written down long after is no news (`GRD-016`). A bill
            // that went up is proposed with something to do.
            if (of.newPrice case final price?
                when !price.on.paidBy!.isHistory &&
                    !(of.isContract && price.now > price.before))
              PriceInsight(of, price),
          for (final one in odd.requireValue)
            if (one is! SameAgain) OddInsight(one),
          for (final Saving(:kind, :of, :proof) in savings.requireValue)
            if (kind == .ended &&
                !proof.isBackKnownLate &&
                (proof.state == .notConfirmed || proof.state == .reversed))
              BackInsight(of!, proof.startedOn),
          if (subscriptions.length >= SubscriptionsInsight.fewest)
            SubscriptionsInsight(costOf(subscriptions)),
        ])
          if (!quiet.contains(insight.kind)) insight,
      ]);
    });

/// What is worth a look: those the user has not put away.
final Provider<AsyncValue<List<Insight>>> insightsProvider = _those(
  (isPutAway) => !isPutAway,
);

/// Those that would be said again if the user asked for them.
final Provider<AsyncValue<List<Insight>>> hiddenInsightsProvider = _those(
  (isPutAway) => isPutAway,
);

Provider<AsyncValue<List<Insight>>> _those(
  bool Function(bool isPutAway) isAmong,
) => Provider.autoDispose<AsyncValue<List<Insight>>>((ref) {
  final putAway = ref.watch(putAwayProvider).toSet();
  return ref
      .watch(everyInsightProvider)
      .whenData(
        (all) => [
          for (final insight in all)
            if (isAmong(putAway.contains(insight.key))) insight,
        ],
      );
});

/// What the user answers to insights.
final insightMemoryProvider = Provider<InsightMemory>(
  (ref) => InsightMemory(
    ref.watch(storeProvider).settings,
    ref.watch(clockProvider),
  ),
);

final class InsightMemory {
  const new(this._settings, this._clock);

  /// Beyond that many, the oldest go: what they were about is long gone from
  /// the page.
  static const _most = 200;

  final SettingRepository _settings;
  final DateTime Function() _clock;

  /// The user has seen [insight]: it is not said again.
  Future<void> putAway(Insight insight) =>
      _change((keys) => {...keys}..add(insight.key));

  /// It is said again after all.
  Future<void> bringBack(Insight insight) =>
      _change((keys) => {...keys}..remove(insight.key));

  /// Everything that was put away is said again, if it still holds.
  Future<void> bringAllBack() => _change((_) => const {});

  Future<void> _change(Set<String> Function(List<String> keys) become) =>
      _settings.change(.insightsPutAway, (kept) {
        final keys = become(_readPutAway(kept)).toList();
        final beyond = keys.length > _most ? keys.length - _most : 0;
        return keys.isEmpty ? null : jsonEncode(keys.sublist(beyond));
      }, now: _clock().toUtc());

  /// Whether [kind] is pointed out from now on.
  Future<void> pointOut(InsightKind kind, {required bool isOn}) =>
      _settings.change(.insightsOff, (kept) {
        final off = _readOff(kept);
        if (isOn) {
          off.remove(kind);
        } else {
          off.add(kind);
        }
        return off.isEmpty ? null : [for (final one in off) one.key].join(',');
      }, now: _clock().toUtc());
}

/// What the user usually pays somewhere (`ENG-016`), before a day. The entry
/// that is written is left out.
typedef UsualOf = ({String payeeId, String currency, Day day, String? without});

// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final usualProvider = StreamProvider.autoDispose.family<UsualBefore, UsualOf>(
  (ref, of) => ref
      .watch(storeProvider)
      .insights
      .watchUsual(
        of.payeeId,
        Currency.of(of.currency),
        day: of.day,
        without: of.without,
      ),
  retry: (_, _) => null,
);
