import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What an insight is about, and what it says. Each figure comes from the
/// ledger, none is written in a text (`GRD-001`).
typedef Said = ({String title, String sentence});

Said wordsOf(BuildContext context, WidgetRef ref, Insight insight) {
  final today = ref.watch(todayProvider);
  return switch (insight) {
    LimitInsight(:final line) => (
      title:
          categoryOf(ref, line.key.categoryId)?.nameIn(context.language) ?? '',
      sentence: context.shortSaid(line, today: today),
    ),
    OddInsight(:final odd) => (
      title:
          ref
              .watch(payeesProvider)
              .value
              ?.where((payee) => payee.id == odd.last.payeeId)
              .firstOrNull
              ?.name ??
          '',
      sentence: _odd(context, odd, today),
    ),
    PriceInsight(:final of, :final price) => (
      title: context.seriesName(
        of,
        ref.watch(accountsProvider).value ?? const [],
      ),
      sentence: context.newPriceSaid(of, price),
    ),
    BackInsight(:final of, :final endedOn) => (
      title: context.seriesName(
        of,
        ref.watch(accountsProvider).value ?? const [],
      ),
      sentence: context.texts.insightBack(
        context.dayInside(endedOn, today: today),
      ),
    ),
    SubscriptionsInsight(:final totals) => (
      title: context.texts.seriesSubscriptions,
      sentence: context.subscriptionsSaid(totals),
    ),
    RateInsight(:final of, :final effect) => (
      title: context.seriesName(
        of,
        ref.watch(accountsProvider).value ?? const [],
      ),
      sentence: context.texts.insightRate(
        context.money(effect.price),
        context.dayInside(effect.on.paidBy!.day, today: today),
        context.money(effect.now),
        context.money(effect.before),
      ),
    ),
    ConversionsInsight(:final cost) => (
      title: context.texts.conversionsTitle,
      sentence: context.conversionsSaid(cost),
    ),
    StayInsight(:final stay) => (
      title: context.currencyName(Currency.of(stay.currency)),
      sentence: stay.goesOn
          ? context.texts.insightStay(
              context.currencyInside(Currency.of(stay.currency)),
              context.dayInside(stay.first, today: today),
              stay.expenses,
            )
          : context.texts.insightStayOver(
              context.currencyInside(Currency.of(stay.currency)),
              context.dayInside(stay.first, today: today),
              context.dayInside(stay.last, today: today),
              stay.expenses,
            ),
    ),
    UncategorisedInsight(:final count) => (
      title: context.texts.noCategory,
      sentence: context.texts.insightNoCategorySaid(count),
    ),
    UncountedInsight(:final account, :final since) => (
      title: account.name,
      sentence: context.texts.insightNotCounted(
        context.dayInside(since, today: today),
      ),
    ),
  };
}

extension EntryWords on BuildContext {
  /// What the conversions of the last days cost, one line for each currency.
  String conversionsSaid(CostTogether cost) => [
    texts.insightConversions(cost.known, ConversionsInsight.days),
    for (final one in cost.costs)
      if (one.isNegative)
        texts.insightConversionsLess(money(-one))
      else
        texts.insightConversionsMore(money(one)),
    if (cost.unknown > 0) texts.insightConversionsUnknown(cost.unknown),
  ].join('\n');

  /// Where it was paid, or what for.
  String entryTitle(WidgetRef ref, Payment of) =>
      of.payee ??
      categoryOf(ref, of.splits.first.categoryId)?.nameIn(language) ??
      texts.kindExpense;
}

String _odd(BuildContext context, OddCharge odd, Day today) {
  final texts = context.texts;
  String day(Charge charge) => context.dayInside(charge.day, today: today);
  final cost = context.money(odd.last.cost);
  return switch (odd) {
    UnusualAmount(:final typical, :final occasional) => [
      texts.insightUnusual(
        cost,
        day(odd.last),
        context.money(typical.median),
        typical.count,
      ),
      if (occasional != null) texts.monthLeftOut(context.money(occasional)),
    ].join('\n'),
    SameAgain(:final charges) when charges.first.day == odd.last.day =>
      texts.insightAgainThatDay(cost, charges.length, day(odd.last)),
    SameAgain(:final charges) => texts.insightAgain(
      cost,
      charges.length,
      day(charges.first),
      day(odd.last),
    ),
  };
}
