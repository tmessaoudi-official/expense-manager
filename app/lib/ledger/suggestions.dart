import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ledger/worth.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// Something the user could do now (`COA-001`), with everything its words
/// need. It is worked out from the ledger each time.
sealed class Proposal {
  const new();

  SuggestionKind get kind;
  String get target;
  Currency get pocket;

  /// What it changes in a year. Null when it claims nothing.
  Money? get impact => null;

  /// The day after which it is too late.
  Day? get urgentOn => null;
  bool get isHistory => false;

  Candidate get candidate => Candidate(
    kind: kind,
    target: target,
    pocket: pocket,
    impact: impact,
    urgentOn: urgentOn,
    isHistory: isHistory,
  );
}

/// A trial is about to be paid for (`SUG-001`).
final class TrialProposal extends Proposal {
  const new(this.of, this.endsOn);

  final Followed of;
  final Day endsOn;

  /// What it costs from then on.
  Money get price => of.agreed.price;

  @override
  SuggestionKind get kind => .trial;
  @override
  String get target => of.id;
  @override
  Currency get pocket => price.currency;
  @override
  Money get impact => overYear(price, of.agreed.recurrence);
  @override
  Day get urgentOn => endsOn;
}

/// What the user means to leave renews soon (`SUG-002`).
final class CancelByProposal extends Proposal {
  const new(this.of, this.before, {required this.isUnused});

  final Followed of;

  /// The last day to cancel it.
  final Day before;

  /// Whether it is told for what the user said of its use, and not because
  /// they mean to leave.
  final bool isUnused;

  /// The last day of what was agreed, once it is cancelled.
  Day get endsOn => before.addDays((of.facts.noticeDays ?? 0) - 1);

  @override
  SuggestionKind get kind => .cancelBy;
  @override
  String get target => of.id;
  @override
  Currency get pocket => of.terms.price.currency;
  @override
  Money get impact => of.yearly;
  @override
  Day get urgentOn => before;
}

/// Two months without any use (`SUG-004`).
final class UnusedProposal extends Proposal {
  const new(this.of, {required this.first, required this.last});

  final Followed of;
  final Month first;
  final Month last;

  @override
  SuggestionKind get kind => .unused;
  @override
  String get target => of.id;
  @override
  Currency get pocket => of.terms.price.currency;
  @override
  Money get impact => of.yearly;
}

/// Money goes to savings just before some is missing (`SUG-005`).
final class PutOffProposal extends Proposal {
  const new(this.coming, {required this.missing, required this.lowOn});

  final Coming coming;

  /// How much is expected to be missing on the day [lowOn], above zero.
  final Money missing;
  final Day lowOn;

  @override
  SuggestionKind get kind => .putOff;
  @override
  String get target => _dateOf(coming);
  @override
  Currency get pocket => missing.currency;
  @override
  Day get urgentOn => coming.date.day;
}

/// A price went up (`SUG-003`).
final class PriceProposal extends Proposal {
  const new(this.of, this.price);

  final Followed of;
  final NewPrice price;

  @override
  SuggestionKind get kind => .price;
  @override
  String get target => of.id;
  @override
  Currency get pocket => price.now.currency;
  @override
  Money get impact => overYear(price.now - price.before, of.terms.recurrence);
  @override
  bool get isHistory => price.on.paidBy!.isHistory;
}

/// The amount that is counted on is not the usual one any more (`SUG-014`).
final class UsualProposal extends Proposal {
  const new(this.of, this.better);

  final Followed of;
  final BetterUsual better;

  @override
  SuggestionKind get kind => .usual;
  @override
  String get target => of.id;
  @override
  Currency get pocket => better.now.currency;
  // Its newest payment is what it speaks of (`GRD-016`).
  @override
  bool get isHistory => better.of.last.paidBy?.isHistory ?? false;
}

/// The same amount was paid twice in a few days (`SUG-006`).
final class DoubledProposal extends Proposal {
  const new(this.odd);

  final SameAgain odd;

  @override
  SuggestionKind get kind => .doubled;
  @override
  String get target => odd.last.id;
  @override
  Currency get pocket => odd.last.cost.currency;
  @override
  Money get impact => odd.last.cost;
  @override
  bool get isHistory => odd.last.isHistory;
}

/// Money that did not come back (`SUG-007`).
final class AwaitedProposal extends Proposal {
  const new(this.purchase, this.missing, {required this.open});

  /// How long nothing came back.
  static const days = 30;

  final Payment purchase;
  final Money missing;

  /// Everything that is still to come back in this currency, this one among
  /// them.
  final List<Money> open;

  Money get total => Money.sum(open, missing.currency);

  @override
  SuggestionKind get kind => .awaited;
  @override
  String get target => purchase.id!;
  @override
  Currency get pocket => missing.currency;
}

/// A large charge that comes seldom (`SUG-008`).
final class YearlyProposal extends Proposal {
  const new(this.coming, this.aside);

  final Coming coming;
  final PutAside aside;

  Money get price => coming.date.price;

  @override
  SuggestionKind get kind => .yearly;
  @override
  String get target => _dateOf(coming);
  @override
  Currency get pocket => price.currency;
}

String _dateOf(Coming coming) => '${coming.of.id}@${coming.date.day}';

/// The switch of each kind (`GRD-010`): what is said of prices and of what was
/// paid twice shares the one of its insight.
extension SuggestionSwitch on SuggestionKind {
  InsightKind get isSwitchedBy => switch (this) {
    .trial => .trials,
    .cancelBy => .cancelBy,
    .putOff => .putOff,
    .price => .prices,
    .unused => .review,
    .doubled => .again,
    .awaited => .awaited,
    .yearly => .yearly,
    .usual => .usual,
  };
}

/// How long before it is proposed.
const trialDays = 3;
const cancelDays = 14;

/// Everything that could be proposed on a day, before what the user answered
/// is looked at. One of a [quiet] kind takes the place of no other. The
/// series [saidOfLeaving] were answered for not long ago, when their last day
/// to cancel was told: the same is not asked in other words.
List<Proposal> proposalsOf({
  required List<Followed> series,
  required List<PocketAhead> ahead,
  required List<OddCharge> odd,
  required List<StillOwed> open,
  required List<AccountBalance> accounts,
  required Map<String, Map<Month, Used>> uses,
  required List<Category> categories,
  required Day today,
  Set<SuggestionKind> quiet = const {},
  Set<String> saidOfLeaving = const {},
}) => [
  for (final of in series)
    if (of.isContract && of.series.endedOn == null) ...[
      if (of.trialEnd case final end?
          when end <= today.addDays(trialDays) &&
              of.facts.plannedEndOn == null &&
              of.agreed.recurrence is! Once)
        TrialProposal(of, end),
      if (of.cancelBefore case final before?
          when (of.facts.plannedEndOn != null ||
                  isLastNever(of, uses, categories, today: today)) &&
              !quiet.contains(SuggestionKind.cancelBy) &&
              before >= today &&
              before <= today.addDays(cancelDays))
        CancelByProposal(of, before, isUnused: of.facts.plannedEndOn == null)
      // Who means to leave has decided already.
      else if (unusedIn(of, uses, categories, today: today)
          case (:final first, :final last)?
          when of.facts.plannedEndOn == null && !saidOfLeaving.contains(of.id))
        UnusedProposal(of, first: first, last: last),
      if (of.newPrice case final price? when price.now > price.before)
        PriceProposal(of, price),
    ],
  for (final of in series)
    if (of.betterUsual case final better? when of.endedOn == null)
      UsualProposal(of, better),
  for (final one in ahead) ?_putOff(one, series, accounts),
  for (final one in odd)
    if (one is SameAgain) DoubledProposal(one),
  ..._awaited(open, today: today),
  for (final of in series) ?_yearly(of, series, ahead, accounts, today: today),
];

/// Only the first one: the next low point says whether another is needed.
PutOffProposal? _putOff(
  PocketAhead ahead,
  List<Followed> series,
  List<AccountBalance> accounts,
) {
  final horizon = ahead.horizon;
  if (horizon.state != .shortfall) return null;
  for (final flow in horizon.leadsToLow) {
    final of = series.where((one) => one.id == flow.seriesId).firstOrNull;
    final date = flow.date;
    if (of == null || date == null || flow.kind != .out) continue;
    // What pays a loan, or feeds an account that is lived on, is no saving.
    final to = _accountOf(accounts, date.terms.toAccountId);
    if (to?.type != AccountType.savings) continue;
    return PutOffProposal(
      (of: of, date: date),
      missing: -horizon.lowPoint.expected,
      lowOn: horizon.lowPoint.day,
    );
  }
  return null;
}

Account? _accountOf(List<AccountBalance> accounts, String? id) => accounts
    .map((one) => one.account)
    .where((one) => id != null && one.id == id)
    .firstOrNull;

Iterable<AwaitedProposal> _awaited(
  List<StillOwed> open, {
  required Day today,
}) sync* {
  final byCurrency = <String, List<Money>>{};
  for (final (purchase: _, :sum, since: _) in open) {
    if (sum == null) continue;
    byCurrency
        .putIfAbsent(sum.missing.currency.code, () => [])
        .add(sum.missing);
  }
  for (final (:purchase, :sum, :since) in open) {
    if (sum == null || since > today.addDays(-AwaitedProposal.days)) continue;
    yield AwaitedProposal(
      purchase,
      sum.missing,
      open: byCurrency[sum.missing.currency.code]!,
    );
  }
}

YearlyProposal? _yearly(
  Followed of,
  List<Followed> series,
  List<PocketAhead> ahead,
  List<AccountBalance> accounts, {
  required Day today,
}) {
  final date = of.next;
  if (date == null || !of.isContract || of.facts.plannedEndOn != null) {
    return null;
  }
  final isYearly = switch (of.terms.recurrence) {
    Yearly() => true,
    Monthly(:final every) when every >= 3 => false,
    _ => null,
  };
  if (isYearly == null) return null;
  final month = Month.of(today);
  if (date.day < dayIn(month.plus(2), today.day) ||
      date.day > dayIn(month.plus(6), today.day)) {
    return null;
  }
  // Something is set aside for it already.
  if (series.any(
    (one) => one.facts.kind == .transfer && one.endedOn == date.day.addDays(-1),
  )) {
    return null;
  }
  final code = date.price.currency.code;
  final from = _accountOf(accounts, date.terms.accountId);
  if (from?.currency.code != code ||
      !accounts.any((one) => !one.account.isArchived && one.account != from)) {
    return null;
  }
  final usual = _usualMonth(code, series, ahead);
  if (usual == null ? !isYearly : date.price < usual.share(1, 10)) return null;
  final aside = PutAside.of(date.price, due: date.day, today: today);
  return aside == null ? null : YearlyProposal((of: of, date: date), aside);
}

/// What goes out of a pocket in a month: its bills, and what is usual besides.
/// Null while nobody knows that.
Money? _usualMonth(
  String code,
  List<Followed> series,
  List<PocketAhead> ahead,
) {
  final week = ahead
      .where((one) => one.balance.currency.code == code)
      .firstOrNull
      ?.week;
  if (week is! UsualWeek) return null;
  return Money.sum([
    // A year has 52 weeks and twelve months.
    week.typical.share(13, 3),
    for (final of in series)
      if (of.isContract &&
          of.next != null &&
          of.terms.price.currency.code == code)
        overMonth(of.terms.price, of.terms.recurrence),
  ], week.typical.currency);
}

/// Everything that was shown, with what the user answered.
// The type of a provider is not exported.
// ignore: specify_nonobvious_property_types
final keptSuggestionsProvider =
    StreamProvider.autoDispose<List<KeptSuggestion>>(
      (ref) => ref.watch(storeProvider).suggestions.watch(),
      retry: (_, _) => null,
    );

/// What is still expected back.
// The type of a provider is not exported.
// ignore: specify_nonobvious_property_types
final openRefundsProvider = StreamProvider.autoDispose<List<StillOwed>>(
  (ref) => ref.watch(storeProvider).repayments.watchOpen(),
  retry: (_, _) => null,
);

/// What is proposed now, and what is to be kept of it.
typedef Proposed = ({
  List<Proposal> shown,
  List<Candidate> toKeep,
  List<String> over,
  Map<SuggestionKind, Day> muted,
});

/// An error when a part of it could not be read.
final Provider<AsyncValue<Proposed>>
proposedProvider = Provider.autoDispose<AsyncValue<Proposed>>((ref) {
  final today = ref.watch(todayProvider);
  final weekStart = ref.watch(weekStartProvider);
  final quiet = ref.watch(quietKindsProvider);
  final putAway = ref.watch(putAwayProvider).toSet();
  final settings = ref.watch(settingsProvider);
  final series = ref.watch(seriesProvider);
  final ahead = ref.watch(aheadProvider);
  final odd = ref.watch(oddProvider);
  final open = ref.watch(openRefundsProvider);
  final accounts = ref.watch(accountsProvider);
  final kept = ref.watch(keptSuggestionsProvider);
  final uses = ref.watch(usesProvider);
  final categories = ref.watch(categoriesProvider);
  final parts = [
    settings, series, ahead, odd, open, accounts, kept, uses, //
    categories,
  ];
  for (final part in parts) {
    if (part.hasError) return AsyncError(part.error!, part.stackTrace!);
  }
  if (parts.any((part) => !part.hasValue)) return const AsyncLoading();
  final off = {
    for (final kind in SuggestionKind.values)
      if (quiet.contains(kind.isSwitchedBy)) kind,
  };
  final all = {
    for (final one in _stillAsked(
      proposalsOf(
        series: series.requireValue,
        ahead: ahead.requireValue,
        odd: odd.requireValue,
        open: open.requireValue,
        accounts: accounts.requireValue,
        // What was said while it was wanted leads to nothing any more.
        uses: quiet.contains(InsightKind.review) ? const {} : uses.requireValue,
        categories: categories.requireValue,
        today: today,
        quiet: {
          ...off,
          ...mutedOf(kept.requireValue, today: today).keys,
        },
        saidOfLeaving: answeredOf(.cancelBy, kept.requireValue, today: today),
      ),
      kept.requireValue,
      putAway,
    ))
      one.candidate.key: one,
  };
  final said = suggest(
    [for (final one in all.values) one.candidate],
    kept: kept.requireValue,
    today: today,
    weekStart: weekStart,
    off: off,
  );
  return AsyncData((
    shown: [for (final one in said.shown) all[one.of.key]!],
    toKeep: said.toKeep,
    over: said.over,
    muted: said.muted,
  ));
});

/// Without what is settled for good: a date that was skipped, and two payments
/// of which the user said what they are. What was put away as an insight,
/// before it was a suggestion, stays away.
List<Proposal> _stillAsked(
  List<Proposal> all,
  List<KeptSuggestion> kept,
  Set<String> putAway,
) {
  final states = {for (final one in kept) one.key: one.state};
  // One that is said again after its silence was answered once.
  for (final one in kept) {
    if (one.state == .shown || one.state == .snoozed) {
      states[one.key] = one.state;
    }
  }
  final left = <Proposal>[];
  // One at a time for each currency, those that were shown before the others.
  final awaited = <String>{
    for (final one in all)
      if (one is AwaitedProposal &&
          states[one.candidate.key] == SuggestionState.shown)
        one.pocket.code,
  };
  for (final one in all) {
    final state = states[one.candidate.key];
    final isOver = switch (one) {
      PutOffProposal() => state == .accepted,
      DoubledProposal(:final odd) =>
        state == .accepted ||
            state == .dismissed ||
            putAway.contains(OddInsight(odd).key),
      PriceProposal(:final of, :final price) =>
        state == null && putAway.contains(PriceInsight(of, price).key),
      AwaitedProposal() => state == null && !awaited.add(one.pocket.code),
      TrialProposal() ||
      CancelByProposal() ||
      UnusedProposal() ||
      YearlyProposal() ||
      UsualProposal() => false,
    };
    if (!isOver) left.add(one);
  }
  return left;
}

/// Whether one more "not now" makes a kind quiet (`GRD-010`).
bool wouldMute(
  Candidate one,
  List<KeptSuggestion> kept, {
  required Day today,
}) => suggest(
  const [],
  kept: [
    ...kept,
    KeptSuggestion(
      id: '',
      key: one.key,
      kind: one.kind,
      impact: one.impact,
      shownOn: today,
      wasUrgent: false,
      state: .dismissed,
      decidedOn: today,
    ),
  ],
  today: today,
  weekStart: today,
).muted.containsKey(one.kind);
