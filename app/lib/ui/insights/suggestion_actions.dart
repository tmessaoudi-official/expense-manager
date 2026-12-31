import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/suggestions.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/reminders/ask_for_reminders.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/series/series_form.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// What takes back the change of the ledger that goes with an answer.
typedef _Back = Future<void> Function();

/// What the user can do with [of], the main thing last. Each is one touch and
/// one change, which can be taken back (`ENG-018` rule 6).
List<({String label, Future<bool> Function() act})> actionsOf(
  BuildContext context,
  WidgetRef ref,
  Proposal of,
) {
  final texts = context.texts;
  final today = ref.watch(todayProvider);
  Future<bool> later({String? done}) => _refuse(context, ref, of, done: done);
  Future<bool> snooze(Day until) => _answer(
    context,
    ref,
    of,
    .snoozed,
    until: until,
    done: texts.suggestQuietUntil(context.dayInside(until, today: today)),
  );
  return [
    switch (of) {
      AwaitedProposal() => (
        label: texts.suggestTwoWeeks,
        act: () => snooze(today.addDays(14)),
      ),
      DoubledProposal() => (
        label: texts.suggestAllRight,
        act: () => later(done: texts.suggestNoted),
      ),
      _ => (label: texts.suggestLater, act: later),
    },
    ...switch (of) {
      TrialProposal(of: final series) => [
        (
          label: texts.suggestKeep,
          act: () =>
              _answer(context, ref, of, .accepted, done: texts.suggestNoted),
        ),
        (
          label: texts.suggestCancelled,
          act: () => _end(context, ref, of, series, today),
        ),
      ],
      CancelByProposal(of: final series, :final before, :final endsOn) => [
        if (before > today)
          (
            label: texts.suggestRemind(context.dayInside(before, today: today)),
            act: () => snooze(before),
          ),
        (
          label: texts.suggestCancelled,
          act: () => _end(context, ref, of, series, endsOn),
        ),
      ],
      UnusedProposal(of: final series) => [
        (
          label: texts.suggestCancelled,
          act: () => _end(context, ref, of, series, today),
        ),
        (
          label: texts.seriesPlanToLeave,
          act: () => _planToLeave(context, ref, of, series),
        ),
      ],
      PriceProposal(of: final series) => [
        (
          label: texts.seriesPlanToLeave,
          act: () => _planToLeave(context, ref, of, series),
        ),
        (
          label: texts.seriesKeepPrice,
          act: () => _answer(
            context,
            ref,
            of,
            .accepted,
            done: texts.seriesPriceKept,
            change: _ofSeries(
              (all, change) => all.keepPrice(series.id, change),
            ),
          ),
        ),
      ],
      UsualProposal(of: final series, :final better) => [
        (
          label: texts.usualKeep(context.money(better.now)),
          act: () => _answer(
            context,
            ref,
            of,
            .accepted,
            done: texts.usualKept,
            change: _ofSeries(
              (all, change) => all.keepUsual(series.id, change),
            ),
          ),
        ),
      ],
      PutOffProposal(:final coming) => [
        (
          label: texts.seriesSkip,
          act: () => _answer(
            context,
            ref,
            of,
            .accepted,
            done: texts.seriesSkipped,
            change: _ofSeries(
              (all, change) => all.skip(coming.of.id, coming.date.day, change),
            ),
          ),
        ),
      ],
      DoubledProposal(:final target) => [
        (
          label: texts.suggestMistake,
          act: () => _answer(
            context,
            ref,
            of,
            .accepted,
            done: texts.suggestExpected,
            change: (store, change) async {
              final all = store.repayments;
              final was = await all.expect(target, change(), isExpected: true);
              return () => all.expect(target, change(), isExpected: was);
            },
          ),
        ),
      ],
      AwaitedProposal(:final purchase) => [
        (
          label: texts.suggestCameBack,
          // What came in is chosen there. Once it is, nothing is awaited.
          act: () async {
            await openEntry(context, purchase);
            return false;
          },
        ),
      ],
      YearlyProposal() => [
        (
          label: texts.suggestSetAside,
          act: () async {
            await _setAside(context, ref, of);
            return false;
          },
        ),
      ],
    },
  ];
}

Future<_Back> Function(Store, Change Function()) _ofSeries(
  Future<SeriesUndo> Function(SeriesRepository, Change) act,
) => (store, change) async {
  final undo = await act(store.series, change());
  return () => store.series.undo(undo, change());
};

/// Keeps what the user answered with the change that goes with it, in one
/// write, and offers to take both back. False when it was not done.
Future<bool> _answer(
  BuildContext context,
  WidgetRef ref,
  Proposal of,
  Answer answer, {
  required String done,
  Day? until,
  Future<_Back> Function(Store, Change Function())? change,
}) async {
  final (messenger, texts) = (undoMessenger(context), context.texts);
  // Read now: the card is gone when the user changes their mind.
  final (store, newChange) = (
    ref.read(storeProvider),
    ref.read(changeProvider),
  );
  _Back? back;
  AnswerUndo? answered;
  final isDone = await tryToSave(
    context,
    () => store.together(() async {
      back = await change?.call(store, newChange);
      answered = await store.suggestions.answer(
        of.candidate,
        answer,
        newChange(),
        until: until,
      );
    }),
  );
  if (!isDone) return false;
  offerUndo(
    messenger,
    texts,
    done: (_) => done,
    onUndo: () => store.together(() async {
      await store.suggestions.undo(answered!, newChange());
      await back?.call();
    }),
  );
  return true;
}

/// "Not now". The third one in a row for a kind makes it quiet, and it is said
/// then (`GRD-010`): taking the answer back takes that back too.
Future<bool> _refuse(
  BuildContext context,
  WidgetRef ref,
  Proposal of, {
  String? done,
}) {
  final texts = context.texts;
  final today = ref.read(todayProvider);
  final day = context.dayInside(today.addDays(daysQuiet), today: today);
  final kept = ref.read(keptSuggestionsProvider).value ?? const [];
  return _answer(
    context,
    ref,
    of,
    .dismissed,
    done: wouldMute(of.candidate, kept, today: today)
        ? texts.suggestMuted(day)
        : done ?? texts.suggestQuietUntil(day),
  );
}

/// The user cancelled it: nothing is expected after [last].
Future<bool> _end(
  BuildContext context,
  WidgetRef ref,
  Proposal of,
  Followed series,
  Day last,
) {
  final today = ref.read(todayProvider);
  final day = [today, last, ?series.earliest].reduce((a, b) => a > b ? a : b);
  return _answer(
    context,
    ref,
    of,
    .accepted,
    done: context.texts.suggestEndsOn(context.dayInside(day, today: today)),
    change: _ofSeries((all, change) => all.end(series.id, day, change)),
  );
}

Future<bool> _planToLeave(
  BuildContext context,
  WidgetRef ref,
  Proposal of,
  Followed series,
) async {
  final day = await askWhenToLeave(context, series);
  if (day == null || !context.mounted) return false;
  final (navigator, container) = (
    Navigator.of(context),
    ProviderScope.containerOf(context, listen: false),
  );
  final isKept = await _answer(
    context,
    ref,
    of,
    .accepted,
    done: context.texts.seriesPlanKept,
    change: _ofSeries((all, change) => all.planEnd(series.id, day, change)),
  );
  // That day is announced.
  if (isKept) await askForReminders(navigator, container);
  return isKept;
}

/// Opens a monthly transfer that ends before the charge is due. It goes to the
/// savings account of that currency when there is only one.
Future<void> _setAside(BuildContext context, WidgetRef ref, YearlyProposal of) {
  final YearlyProposal(:coming, :aside, :pocket) = of;
  final accounts = ref.read(accountsProvider).value ?? const [];
  final savings = [
    for (final AccountBalance(:account) in accounts)
      if (!account.isArchived &&
          account.type == AccountType.savings &&
          account.currency.code == pocket.code &&
          account.id != coming.date.terms.accountId)
        account.id,
  ];
  return openSeriesForm(
    context,
    kind: .transfer,
    tried: Tried(
      amount: TypedAmount.of(aside.each),
      currency: pocket,
      day: aside.first,
      accountId: coming.date.terms.accountId,
      toAccountId: savings.length == 1 ? savings.single : null,
      schedule: .month,
      name: context.texts.asideName(context.seriesName(coming.of, accounts)),
      until: coming.date.day.addDays(-1),
    ),
  );
}

/// This kind is not proposed any more, until its switch is on again.
Future<void> switchOff(BuildContext context, WidgetRef ref, Proposal of) async {
  final (messenger, texts) = (undoMessenger(context), context.texts);
  final memory = ref.read(insightMemoryProvider);
  final kind = of.kind.isSwitchedBy;
  if (!await tryToSave(context, () => memory.pointOut(kind, isOn: false))) {
    return;
  }
  offerUndo(
    messenger,
    texts,
    done: (_) => texts.suggestKindOff,
    onUndo: () => memory.pointOut(kind, isOn: true),
  );
}
