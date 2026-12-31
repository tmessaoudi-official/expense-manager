import 'package:engines/engines.dart' hide Said, Series;
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/suggestions.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/insights/insight_words.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// What a proposal is about, what was noticed and what it changes. Every
/// figure that nobody has paid yet is said to be about that much (`GRD-012`).
Said proposedWords(BuildContext context, WidgetRef ref, Proposal of) {
  final texts = context.texts;
  final today = ref.watch(todayProvider);
  final accounts = ref.watch(accountsProvider).value ?? const [];
  String day(Day day) => context.dayInside(day, today: today);
  String name(Followed series) => context.seriesName(series, accounts);
  String overYear() => texts.suggestOverYear(context.money(of.impact!));
  return switch (of) {
    TrialProposal(of: final series, :final endsOn, :final price) => (
      title: name(series),
      sentence: [
        texts.suggestTrial(day(endsOn), context.money(price)),
        // A short month ends with a full stop of its own.
        context.scheduleName(series.agreed.recurrence),
        overYear(),
      ].join('\n'),
    ),
    CancelByProposal(of: final series, :final before) => (
      title: name(series),
      sentence: [
        texts.suggestCancelBy(day(before), context.money(series.terms.price)),
        overYear(),
      ].join('\n'),
    ),
    UnusedProposal(of: final series, :final first, :final last) => (
      title: name(series),
      sentence: [
        texts.suggestUnused(
          context.monthInside(first),
          context.monthInside(last),
          context.money(series.terms.price),
        ),
        context.scheduleName(series.terms.recurrence),
        overYear(),
      ].join('\n'),
    ),
    PriceProposal(of: final series, :final price) => (
      title: name(series),
      sentence: context.newPriceSaid(series, price),
    ),
    UsualProposal(of: final series, :final better) => (
      title: name(series),
      sentence: context.usualSaid(better),
    ),
    PutOffProposal(:final coming, :final missing, :final lowOn) => (
      title: name(coming.of),
      sentence: texts.suggestPutOff(
        context.money(missing),
        day(lowOn),
        context.money(coming.date.price),
        day(coming.date.day),
      ),
    ),
    DoubledProposal(:final odd) => wordsOf(context, ref, OddInsight(odd)),
    AwaitedProposal(
      :final purchase,
      :final missing,
      :final open,
      :final total,
    ) =>
      (
        title: context.entryTitle(ref, purchase),
        sentence: [
          texts.suggestAwaited(context.money(missing), day(purchase.day)),
          if (open.length > 1)
            texts.suggestAwaitedAll(open.length, context.money(total)),
        ].join('\n'),
      ),
    YearlyProposal(:final coming, :final aside, :final price) => (
      title: name(coming.of),
      sentence: texts.suggestYearly(
        context.money(price),
        day(coming.date.day),
        context.money(aside.each),
        aside.times,
      ),
    ),
  };
}

/// Why it is proposed (`ENG-018` rule 9).
String whyOf(BuildContext context, Proposal of) {
  final texts = context.texts;
  return switch (of) {
    TrialProposal() => texts.suggestWhyTrial(trialDays),
    CancelByProposal(isUnused: true) => texts.suggestWhyCancelUnused(
      cancelDays,
    ),
    CancelByProposal() => texts.suggestWhyCancelBy(cancelDays),
    UnusedProposal() => texts.suggestWhyUnused,
    PriceProposal() => texts.suggestWhyPrice,
    PutOffProposal() => texts.suggestWhyPutOff,
    DoubledProposal() => texts.suggestWhyDoubled,
    AwaitedProposal() => texts.suggestWhyAwaited(AwaitedProposal.days),
    YearlyProposal() => texts.suggestWhyYearly,
    UsualProposal(:final better) => texts.usualWhy(
      better.of.length,
      leastAwayBp ~/ 100,
    ),
  };
}
