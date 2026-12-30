import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/foresight/flow_tile.dart';
import 'package:expense_manager/ui/foresight/horizon_screen.dart';
import 'package:expense_manager/ui/foresight/safe_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

extension on BuildContext {
  String between(Money low, Money high) => low == high
      ? texts.estimateOnly
      : texts.estimateBetween(money(low), money(high));
}

/// What the accounts may hold at the end of the month that runs, and what the
/// year may end with, in one currency. Each opens what it is made of
/// (`FOR-007`).
class EstimateTiles extends StatelessWidget {
  const new({required this.ahead, required this.year, super.key});

  /// Null when no account of every day is in this currency.
  final PocketAhead? ahead;

  /// Null when nothing was written in this currency for a year.
  final YearAhead? year;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (ahead case final ahead?) _month(context, ahead),
      if (year case final year?) ..._year(context, year),
    ],
  );

  Widget _month(BuildContext context, PocketAhead ahead) {
    final texts = context.texts;
    final PocketAhead(:safe, :horizon) = ahead;
    final end = horizon.endOfMonth;
    return LedgerTile(
      title: texts.monthEndOnAccounts(context.monthInside(Month.of(end.day))),
      // On the last day it is what is there, but for what is late.
      subtitle: end.day == safe.today && end.expected == safe.balance
          ? null
          : horizon.week is Learning
          ? texts.estimatePlanned
          : context.between(end.low, end.high),
      money: end.expected,
      onTap: () => openPage(context, HorizonScreen(end.expected.currency)),
    );
  }

  List<Widget> _year(BuildContext context, YearAhead year) {
    final texts = context.texts;
    final of = '${year.since.year}'; // not shown: a year, put in a sentence.
    Widget estimate(String title, Expectation end, {required bool isKept}) =>
        LedgerTile(
          title: title,
          subtitle: context.between(end.low, end.high),
          money: end.expected,
          withSign: true,
          onTap: () =>
              openPage(context, YearScreen(year.currency, isKept: isKept)),
        );
    return switch (year.end) {
      YearWaits(:final wholeMonths, :final week) => [
        // Nothing to open: it is no line of a list.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  texts.yearResult(of),
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                if (wholeMonths < YearEnd.enoughMonths)
                  Text(texts.yearWaits(wholeMonths, YearEnd.enoughMonths)),
                if (week case Learning(:final weeks, :final purchases))
                  Text(
                    texts.yearLearning(
                      weeks.clamp(0, Week.enoughWeeks),
                      Week.enoughWeeks,
                      purchases.clamp(0, Week.enoughPurchases),
                      Week.enoughPurchases,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
      YearEstimate(:final atUsualPace, :final kept) => [
        estimate(texts.yearAtPace(of), atUsualPace, isKept: false),
        if (kept != null)
          estimate(texts.yearIfKept(of), kept.expected, isKept: true),
      ],
    };
  }
}

/// How the result of the year was worked out, at the usual pace or as if the
/// limits were kept.
class YearScreen extends ConsumerWidget {
  const new(this.currency, {required this.isKept, super.key});

  final Currency currency;
  final bool isKept;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final read = ref.watch(yearProvider);
    final today = ref.watch(todayProvider);
    final year = read.value
        ?.where((one) => one.currency.code == currency.code)
        .firstOrNull;
    final of = '${today.year}'; // not shown: a year, put in a sentence.
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.yearResult(of)),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: read.hasError
            ? Message(sentence: texts.notRead)
            : !read.hasValue
            ? const SizedBox.shrink()
            : switch (year?.end) {
                final YearEstimate end when !isKept || end.kept != null =>
                  _Calculation(
                    year!,
                    end,
                    kept: isKept ? end.kept : null,
                    today: today,
                  ),
                // Its limits or its entries were deleted meanwhile.
                _ => Message(sentence: texts.yearGone),
              },
      ),
    );
  }
}

class _Calculation extends StatelessWidget {
  const new(this.year, this.end, {required this.kept, required this.today});

  final YearAhead year;
  final YearEstimate end;

  /// Null at the usual pace.
  final KeptYear? kept;
  final Day today;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final kept = this.kept;
    final recorded = kept?.recorded ?? end.recorded;
    final bills = kept?.bills ?? end.bills;
    final usual = kept?.usual ?? end.usual;
    final (:expected, :low, :high) = kept?.expected ?? end.atUsualPace;
    final last = Period.year(today.year).last;
    Widget line(
      String title,
      Money money, {
      String? subtitle,
      bool withSign = false,
    }) => LedgerTile(
      title: title,
      subtitle: subtitle,
      money: money,
      withSign: withSign,
      onTap: null,
    );
    final apart = [
      (
        texts.horizonOther,
        [
          for (final one in end.notCounted)
            if (one.kind != .out && one.amount != null && !(one.day < today))
              one,
        ],
      ),
      (
        texts.safeLateIncome,
        [
          for (final one in end.notCounted)
            if (one.kind != .out && one.amount != null && one.day < today) one,
        ],
      ),
      (
        texts.yearNoRate,
        [
          for (final one in end.notCounted)
            if (one.amount == null) one,
        ],
      ),
    ];
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        FlowsTitle(
          context.currencyName(year.currency),
          under: kept == null ? texts.yearAtPaceHere : texts.yearIfKeptHere,
        ),
        line(
          texts.yearSoFar(context.dayInside(year.since, today: today)),
          end.result,
          withSign: true,
          subtitle: [
            if (!year.occasional.isZero)
              texts.yearOccasional(context.money(year.occasional)),
            if (year.unknown > 0) texts.holdsUnconverted(year.unknown),
          ].join('\n').orNull,
        ),
        if (!recorded.isZero || year.unknownLater > 0)
          line(
            texts.yearRecorded,
            recorded,
            withSign: !recorded.isZero,
            subtitle: year.unknownLater > 0
                ? texts.holdsUnconverted(year.unknownLater)
                : null,
          ),
        line(
          texts.yearIncome,
          end.income,
          withSign: !end.income.isZero,
          subtitle: end.income.isZero ? texts.yearNoIncome : null,
        ),
        if (!bills.isZero) line(texts.yearBills, -bills),
        if (kept != null) line(texts.yearLimits, -kept.limits),
        if (!usual.isZero)
          line(
            kept == null ? texts.shortfallUsual : texts.yearUsualOthers,
            -usual,
            // The range of the whole week says nothing of the other categories.
            subtitle: kept == null
                ? texts.yearUsualDays(
                    end.daysLeft,
                    context.money(end.week.low),
                    context.money(end.week.high),
                  )
                : null,
          ),
        const Divider(),
        line(
          texts.yearEnd(context.dayInside(last, today: today)),
          expected,
          withSign: true,
          subtitle: context.between(low, high),
        ),
        for (final (title, flows) in apart)
          if (flows.isNotEmpty) ...[
            FlowsTitle(title),
            for (final (_, of) in _bySeries(flows))
              _Apart(of, isLate: title == texts.safeLateIncome),
          ],
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Text(texts.yearAbout),
        ),
      ],
    );
  }

  /// A payment of each week would fill the page with the same line.
  static List<(String?, List<PocketFlow>)> _bySeries(List<PocketFlow> flows) {
    final all = <String?, List<PocketFlow>>{};
    for (final one in flows) {
      (all[one.seriesId] ??= []).add(one);
    }
    return [for (final MapEntry(:key, :value) in all.entries) (key, value)];
  }
}

extension on String {
  String? get orNull => isEmpty ? null : this;
}

/// What comes back and is in no figure: all its dates in one line, which opens
/// the first.
class _Apart extends ConsumerWidget {
  const new(this.flows, {required this.isLate});

  final List<PocketFlow> flows;
  final bool isLate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final followed = ref.watch(seriesProvider).value ?? const <Followed>[];
    final all = [for (final one in flows) ?comingOf(one, followed)?.date.price];
    final coming = comingOf(flows.first, followed);
    if (coming == null) return const SizedBox.shrink();
    final isOne = all.every((one) => one.currency == all.first.currency);
    final sum = isOne ? Money.sum(all, all.first.currency) : null;
    final isOut = flows.first.kind == FlowKind.out;
    return LedgerTile(
      leading: pictureOfSeries(
        coming.of,
        ref.watch(categoriesProvider).value ?? const [],
      ),
      title: context.seriesName(
        coming.of,
        ref.watch(accountsProvider).value ?? const [],
      ),
      subtitle: isLate
          ? context.texts.yearLateDates(flows.length)
          : context.texts.yearDates(flows.length),
      money: isOut && sum != null ? -sum : sum,
      withSign: !isOut,
      onTap: () => openDate(context, ref, coming, withSeries: true),
    );
  }
}
