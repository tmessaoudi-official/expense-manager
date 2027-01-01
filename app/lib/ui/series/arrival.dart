import 'dart:async';

import 'package:engines/engines.dart' show Currency;
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/to_check.dart';
import 'package:expense_manager/lock/gate.dart';
import 'package:expense_manager/reminders/reminders.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/accounts/accounts_screen.dart';
import 'package:expense_manager/ui/accounts/check_screen.dart';
import 'package:expense_manager/ui/budget/budget_screen.dart';
import 'package:expense_manager/ui/foresight/shortfall_screen.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:expense_manager/ui/zakat/zakat_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Answers the reminders that were touched, once the lock is open: a button
/// does what it says, and the rest of one shows what it is about.
class ArrivalDesk extends ConsumerStatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<ArrivalDesk> createState() => _ArrivalDeskState();
}

/// None while the lock stands before them.
final _toAnswerProvider = Provider<List<Arrival>>(
  (ref) =>
      ref.watch(gateProvider) == .open ? ref.watch(arrivalsProvider) : const [],
);

class _ArrivalDeskState extends ConsumerState<ArrivalDesk> {
  @override
  void initState() {
    super.initState();
    ref.listenManual(_toAnswerProvider, (_, waiting) {
      if (waiting.isEmpty) return;
      // Once the page is there: it opens others over itself.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // It may have closed again: they wait for the next time.
        if (mounted && ref.read(_toAnswerProvider).isNotEmpty) {
          unawaited(_answerAll());
        }
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    }, fireImmediately: true);
  }

  /// One after the other: each may ask something.
  Future<void> _answerAll() async {
    for (final one in ref.read(arrivalsProvider.notifier).take()) {
      if (mounted) await _answer(one);
    }
  }

  Future<void> _answer(Arrival arrival) async {
    final RemindedOf? touched;
    try {
      touched = await ref
          .read(storeProvider)
          .reminders
          .open(arrival.id, now: ref.read(changeProvider)().at);
    } on StoreFailure {
      if (mounted) _say(context.texts.notRead);
      return;
    }
    if (touched == null || !mounted) return;
    final (:kind, :seriesId, :accountId, :currency, :about) = touched;
    if (currency != null) {
      unawaited(openPage(context, ShortfallScreen(Currency.of(currency))));
      return;
    }
    if (accountId != null) {
      unawaited(openPage(context, AccountScreen(accountId)));
      return;
    }
    if (kind == .lunarYear) {
      unawaited(openPage(context, const ZakatScreen()));
      return;
    }
    if (kind == .accounts) {
      unawaited(openPage(context, const CheckScreen()));
      return;
    }
    if (kind == .pace) {
      unawaited(openPage(context, const BudgetScreen()));
      return;
    }
    final texts = context.texts;
    // The app may have been open since yesterday.
    final today = ref.refresh(todayProvider);
    final List<Followed> all;
    try {
      all = await ref.read(storeProvider).series.watch(today).first;
    } on StoreFailure {
      return mounted ? _say(texts.notRead) : null;
    }
    if (!mounted) return;
    final of = all.where((one) => one.id == seriesId).firstOrNull;
    if (of == null) return _say(texts.reminderGone);

    final date = switch (kind) {
      .due ||
      .missed ||
      .check => of.dates.where((one) => one.day == about).firstOrNull,
      _ => null,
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
      // An entry may be the one: that is asked first.
      case .amount when of.askedOn(date.day)?.maybe != null:
        await openDate(context, ref, coming, withSeries: true);
      case .paid || .received || .moved || .amount:
        await payDate(context, ref, coming);
      case .notReceived || .notPaid:
        await askTomorrow(context, ref, coming);
      case .skip:
        await skipDate(context, ref, coming);
      case .tomorrow:
        await putOffDate(context, ref, coming, until: today.addDays(1));
      case _:
        unawaited(openPage(context, SeriesScreen(of.id)));
        await openDate(context, ref, coming);
    }
  }

  /// A form or a sheet may be open: it is said above it.
  void _say(String sentence) => tell(context, sentence);

  @override
  Widget build(BuildContext context) => widget.child;
}
