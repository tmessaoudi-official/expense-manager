import 'dart:ui';

import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/platform/phone_reminders.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:intl/intl.dart' show DateFormat, toBeginningOfSentenceCase;
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:store/store.dart';

/// What the reminders say. The phone shows them when it wants, and with the
/// app closed: they give a date, never "today", and need no screen to be
/// written.
final class ReminderWords {
  const new _(this.texts, this._moneyLocale, {required this.showsAmounts});

  /// For a page of the app, which shows the amounts in its own way.
  const new onScreen(this.texts) : _moneyLocale = '', showsAmounts = false;

  final AppLocalizations texts;
  final String _moneyLocale;
  final bool showsAmounts;

  /// For a phone set to [phone]. The names of the days are read first: no
  /// screen has done it in a background task.
  static Future<ReminderWords> read(
    Locale language, {
    required List<Locale> phone,
    required bool showsAmounts,
  }) async {
    await GlobalMaterialLocalizations.delegate.load(language);
    return ReminderWords._(
      lookupAppLocalizations(language),
      moneyLocaleOf(language.languageCode, phone),
      showsAmounts: showsAmounts,
    );
  }

  ReminderNames get names => (
    channel: texts.remindersTitle,
    buttons: {
      for (final button in ReminderButton.values)
        button: switch (button) {
          .paid => texts.seriesPaid,
          .received => texts.seriesReceived,
          .moved => texts.seriesMoved,
          .tomorrow => texts.reminderTomorrow,
          .skip => texts.reminderSkip,
          .plan => texts.reminderPlan,
          .ended => texts.reminderEnded,
          .amount => texts.reminderAmount,
          .notReceived => texts.checkNotReceived,
          .notPaid => texts.checkNotPaid,
        },
    },
  );

  /// Who or what it is about.
  String titleOf(ReminderSubject subject) => switch (subject) {
    AboutLimit(:final category) => category.nameIn(texts.localeName),
    AboutShortfall(:final currency) => toBeginningOfSentenceCase(
      currencyNameIn(texts.localeName, currency),
    ),
    AboutLastDay(:final of) => of.account.title,
    AboutCardUse(:final of) => of.account.title,
    AboutLunarYear() => texts.reminderLunar,
    AboutAccountsToCheck() => texts.reminderAccounts,
    AboutSeries(:final of) =>
      of.facts.name ??
          of.payee ??
          switch (of.facts.kind) {
            .bill => texts.seriesBill,
            .subscription => texts.seriesSubscription,
            .income => texts.kindIncome,
            .transfer => texts.kindTransfer,
          },
  };

  /// Whether what is said of that [kind] holds an amount.
  bool saysAmount(ReminderKind kind) =>
      showsAmounts &&
      switch (kind) {
        .due || .check || .expires || .expired || .cardUse => true,
        _ => false,
      };

  String bodyOf(ReminderKind kind, Day about, ReminderSubject subject) =>
      switch (subject) {
        AboutLimit(:final line) => texts.reminderPace(
          paceSpanOf(line),
          dayAlone(texts, line.state.pace.runsOutOn!),
        ),
        AboutShortfall() => texts.reminderShortfall(dayAlone(texts, about)),
        AboutLastDay() when kind == .expired => switch (subject.leftUntil(
          about,
        )) {
          final left? when showsAmounts => texts.reminderPassedAmount(
            formatMoney(left, locale: _moneyLocale),
            dayAlone(texts, about),
          ),
          _ => texts.reminderPassed(dayAlone(texts, about)),
        },
        AboutLastDay() => switch (subject.leftUntil(about)) {
          final left? when showsAmounts => texts.reminderExpiresAmount(
            formatMoney(left, locale: _moneyLocale),
            dayAlone(texts, about),
          ),
          _ => texts.reminderExpires(dayAlone(texts, about)),
        },
        AboutCardUse() => _ofCard(about, subject),
        AboutLunarYear() => texts.reminderLunarBody(dayAlone(texts, about)),
        AboutAccountsToCheck() => texts.reminderAccountsBody,
        AboutSeries(:final of) => _ofSeries(kind, about, of),
      };

  /// [last] is the last day of the month in question.
  String _ofCard(Day last, AboutCardUse about) {
    final month = DateFormat.MMMM(texts.localeName)
        .format(DateTime(last.year, last.month));
    final account = about.of.account;
    return [
      switch (account.monthlyUse) {
        .purchaseOrWithdrawal => texts.reminderCardNoneOr(month),
        _ => texts.reminderCardNone(month),
      },
      if (about.isUnsure(last)) texts.reminderCardUnsure,
      if (account.monthlyFee case final fee? when showsAmounts)
        texts.reminderCardCost(formatMoney(fee, locale: _moneyLocale)),
    ].join(' ');
  }

  String _ofSeries(ReminderKind kind, Day about, Followed of) {
    final day = dayAlone(texts, about);
    return switch (kind) {
      .due => _dueOn(day, about, of),
      .check => _checkOn(day, about, of),
      .missed => texts.reminderMissed(day),
      .trialEnds => texts.reminderTrialEnds(day),
      .lastDay => texts.reminderLastDay(day),
      .plannedEnd => texts.reminderPlanned(day),
      // Never of a series.
      .pace ||
      .shortfall ||
      .expires ||
      .expired ||
      .cardUse ||
      .lunarYear ||
      .accounts => throw ArgumentError.value(kind),
    };
  }

  /// Null when it may not be said.
  String? _priceOn(Day about, Followed of) {
    final date = of.dates.where((date) => date.day == about).firstOrNull;
    return date == null || !showsAmounts
        ? null
        : formatMoney(date.price, locale: _moneyLocale);
  }

  String _checkOn(String day, Day about, Followed of) =>
      switch (_priceOn(about, of)) {
        final amount? => texts.reminderCheckAmount(day, amount),
        null => texts.reminderCheck(day),
      };

  String _dueOn(String day, Day about, Followed of) {
    final amount = _priceOn(about, of);
    if (of.facts.kind == .transfer) {
      return amount == null
          ? texts.reminderMoves(day)
          : texts.reminderMovesAmount(day, amount);
    }
    if (of.facts.isAutopay) {
      return amount == null
          ? texts.reminderCharged(day)
          : texts.reminderChargedAmount(day, amount);
    }
    return amount == null
        ? texts.reminderDue(day)
        : texts.reminderDueAmount(day, amount);
  }

  static ReminderButtons buttonsOf(
    ReminderKind kind,
    ReminderSubject subject,
  ) => switch (kind) {
    .due => switch (subject) {
      AboutSeries(:final of) when !of.facts.isAutopay =>
        of.facts.kind == .transfer ? .dueMove : .due,
      _ => .none,
    },
    .missed => switch (subject) {
      AboutSeries(:final of) => switch (of.facts.kind) {
        .income => .missedIncome,
        .transfer => .missedMove,
        .bill || .subscription => .missed,
      },
      _ => .none,
    },
    .check => switch (subject) {
      AboutSeries(:final of) when of.isIncome => .checkIncome,
      _ => .check,
    },
    .trialEnds => .trial,
    .lastDay ||
    .pace ||
    .shortfall ||
    .expires ||
    .expired ||
    .cardUse ||
    .lunarYear ||
    .accounts => .none,
    .plannedEnd => .planned,
  };
}
