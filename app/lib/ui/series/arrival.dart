import 'dart:async';

import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/lock/gate.dart';
import 'package:expense_manager/reminders/reminders.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/budget/budget_screen.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Answers the reminder that the app was opened from, once the lock is open:
/// a button does what it says, and the rest of it shows what it is about.
class ArrivalDesk extends ConsumerStatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<ArrivalDesk> createState() => _ArrivalDeskState();
}

/// Null while the lock stands before it.
final _toAnswerProvider = Provider<Arrival?>(
  (ref) => ref.watch(gateProvider) == .open ? ref.watch(arrivalProvider) : null,
);

class _ArrivalDeskState extends ConsumerState<ArrivalDesk> {
  @override
  void initState() {
    super.initState();
    ref.listenManual(_toAnswerProvider, (_, arrival) {
      if (arrival == null) return;
      // Once the page is there: it opens others over itself.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final taken = ref.read(arrivalProvider.notifier).take();
        if (taken != null) unawaited(_answer(taken));
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    }, fireImmediately: true);
  }

  Future<void> _answer(Arrival arrival) async {
    final (:kind, :seriesId, :about) = arrival.of;
    if (kind == .pace) {
      unawaited(openPage(context, const BudgetScreen()));
      return;
    }
    final messenger = undoMessenger(context);
    void say(String sentence) => messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(sentence)));
    final texts = context.texts;
    // The app may have been open since yesterday.
    final today = ref.refresh(todayProvider);
    final List<Followed> all;
    try {
      all = await ref.read(storeProvider).series.watch(today).first;
    } on StoreFailure {
      return say(texts.notRead);
    }
    if (!mounted) return;
    final of = all.where((one) => one.id == seriesId).firstOrNull;
    if (of == null) return say(texts.reminderGone);

    final date = switch (kind) {
      .due || .missed => of.dates.where((one) => one.day == about).firstOrNull,
      .trialEnds || .lastDay || .plannedEnd || .pace => null,
    };
    if (date == null) {
      unawaited(openPage(context, SeriesScreen(of.id)));
      if (arrival.button == .plan) {
        await planToLeave(context, ref, of);
      } else if (arrival.button == .ended) {
        await endSeries(context, ref, of);
      }
      return;
    }
    final coming = (of: of, date: date);
    // Whatever was done of it since the reminder was shown, the page says it.
    final button = date.isOpen ? arrival.button : null;
    switch (button) {
      case .paid || .received || .moved:
        await payDate(context, ref, coming);
      case .skip:
        await skipDate(context, ref, coming);
      case .tomorrow:
        await putOffDate(context, ref, coming, until: today.addDays(1));
      case _:
        unawaited(openPage(context, SeriesScreen(of.id)));
        await openDate(context, ref, coming);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
