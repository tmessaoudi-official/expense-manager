import 'dart:convert';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/budgets.dart';
import 'package:expense_manager/ledger/events.dart';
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
  review('review'),

  /// What a rate changed, and what conversions cost.
  currencies('currencies'),

  /// A stay in another currency, which could be an event.
  stays('stays'),

  /// What the figures do without.
  missing('missing');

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

  /// Whether the user has seen it: [seen] holds the keys they put away.
  bool isAmong(Set<String> seen) => seen.contains(key);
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

/// The price did not move, and the last payment cost more or less on the
/// account (`INS-005`).
final class RateInsight extends Insight {
  const new(this.of, this.effect);

  final Followed of;
  final RateEffect effect;

  @override
  InsightKind get kind => .currencies;

  @override
  String get key => [
    'rate', of.id, effect.on.paidBy!.id, effect.now.minor, //
  ].join('|');
}

/// What the conversions of the last days cost together (`INS-006`).
final class ConversionsInsight extends Insight {
  const new(this.cost, {required this.newest});

  /// How many days are looked at.
  static const int days = daysTold;

  final CostTogether cost;

  /// The day of the last one.
  final Day newest;

  @override
  InsightKind get kind => .currencies;

  /// Said again with the first conversion of another month.
  @override
  String get key => ['conversions', newest.year, newest.month].join('|');
}

/// Entries without a category (`INS-011`): no limit and no month knows what
/// they are.
final class UncategorisedInsight extends Insight {
  const new(this.count);

  /// The fewest that are worth a word.
  static const fewest = 11;

  /// How many more make it worth another one.
  static const more = 10;
  static const _name = 'uncategorised';

  /// Whether [key] is that of such a card, whatever it counted.
  static bool isOne(String key) => key.split('|').first == _name;

  final int count;

  @override
  InsightKind get kind => .missing;

  @override
  String get key => '$_name|$count';

  @override
  bool isAmong(Set<String> seen) => seen.any(
    (one) => switch (one.split('|')) {
      [_name, final before] => count < (int.tryParse(before) ?? 0) + more,
      _ => false,
    },
  );
}

/// Cash that nobody has counted for long (`INS-011`).
final class UncountedInsight extends Insight {
  const new(this.account, {required this.since});

  static const days = 30;

  /// Null when [of] has no cash, or was counted not long before [today].
  static UncountedInsight? among(AccountBalance of, {required Day today}) {
    final AccountBalance(:account, :count) = of;
    final since = count?.day ?? account.openingDay;
    return account.type != AccountType.cash ||
            account.isArchived ||
            today.daysSince(since) < days
        ? null
        : UncountedInsight(account, since: since);
  }

  final Account account;

  /// The day of the last count, or the first day of the account.
  final Day since;

  @override
  InsightKind get kind => .missing;

  @override
  String get key => ['count', account.id, since].join('|');
}

/// Expenses in another currency, close to each other (`INS-017`).
final class StayInsight extends Insight {
  const new(this.stay);

  final Stay stay;

  @override
  InsightKind get kind => .stays;

  /// Another expense of it says nothing more.
  @override
  String get key => [kind.name, stay.currency, stay.first].join('|');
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

/// How many entries wait for a category.
// The type of a provider is not exported.
// ignore: specify_nonobvious_property_types
final uncategorisedProvider = StreamProvider.autoDispose<int>(
  (ref) => ref.watch(storeProvider).insights.watchUncategorised(),
  retry: (_, _) => null,
);

/// The conversions that [ConversionsInsight] is about, the latest first.
// The type of a provider is not exported.
// ignore: specify_nonobvious_property_types
final lastConversionsProvider = StreamProvider.autoDispose<List<Entry>>(
  (ref) => ref
      .watch(storeProvider)
      .entries
      .watchConversions(
        limit: _manyConversions,
        last: (today: ref.watch(todayProvider), days: ConversionsInsight.days),
      )
      .map(
        (all) => [
          for (final one in all)
            if (costOfEntry(one) != null) one,
        ],
      ),
  retry: (_, _) => null,
);

/// More than anybody makes in a month.
const _manyConversions = 1000;

/// Null when there is nothing to say of them.
ConversionsInsight? conversionsOf(List<Entry> all) {
  if (all.isEmpty) return null;
  final cost = costTogether([
    for (final one in all)
      // A fee without a rate, or a guess of one, is a cost nobody knows yet.
      if (one.fees.any((fee) => !fee.isKnown))
        const UnknownCost(otherFees: [])
      else
        ?costOfEntry(one),
  ]);
  return cost.costs.any((one) => !one.isNegative)
      ? ConversionsInsight(cost, newest: all.first.day)
      : null;
}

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
      final conversions = ref.watch(lastConversionsProvider);
      final uncategorised = ref.watch(uncategorisedProvider);
      final accounts = ref.watch(accountsProvider);
      final stay = ref.watch(stayProvider);
      final parts = [
        settings, budget, odd, series, savings, //
        conversions, uncategorised, accounts, stay,
      ];
      for (final part in parts) {
        if (part.hasError) return AsyncError(part.error!, part.stackTrace!);
      }
      if (parts.any((part) => !part.hasValue)) return const AsyncLoading();
      final today = ref.watch(todayProvider);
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
          for (final of in series.requireValue)
            if (of.rateEffect case final effect?
                when !effect.on.paidBy!.isHistory &&
                    effect.on.paidBy!.day > today.addDays(-daysTold))
              RateInsight(of, effect),
          if (stay.requireValue case final stay?) StayInsight(stay),
          ?conversionsOf(conversions.requireValue),
          if (uncategorised.requireValue case final count
              when count >= UncategorisedInsight.fewest)
            UncategorisedInsight(count),
          for (final of in accounts.requireValue)
            ?UncountedInsight.among(of, today: today),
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
            if (isAmong(insight.isAmong(putAway))) insight,
        ],
      );
});

/// Whether too few entries wait for a category to say so, after the user put
/// away the card that did.
// The type is not exported.
// ignore: specify_nonobvious_property_types
final isSortedProvider = Provider.autoDispose<bool>((ref) {
  final count = ref.watch(uncategorisedProvider).value;
  return count != null &&
      count < UncategorisedInsight.fewest &&
      ref.watch(putAwayProvider).any(UncategorisedInsight.isOne);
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

  /// The entries without a category were sorted: that their card was put away
  /// is forgotten, and it counts from the start again (`INS-011`).
  Future<void> forgetUncategorised() => _change(
    (keys) => {
      for (final key in keys)
        if (!UncategorisedInsight.isOne(key)) key,
    },
  );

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
