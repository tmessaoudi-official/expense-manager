import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ledger/to_check.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

extension SeriesWords on BuildContext {
  /// The name the user gave it, or who is paid, or the account it goes to.
  String seriesName(Followed of, List<AccountBalance> accounts) =>
      of.facts.name ??
      of.payee ??
      switch (accountOf(accounts, of.terms.toAccountId)) {
        final to? => texts.toAccount(to.title),
        null => kindName(of.facts.kind),
      };

  String kindName(SeriesKind kind) => switch (kind) {
    .bill => texts.seriesBill,
    .subscription => texts.seriesSubscription,
    .income => texts.kindIncome,
    .transfer => texts.kindTransfer,
  };

  String scheduleName(Recurrence recurrence) {
    // In French the first day of a month is not a plain number.
    String number(int day) => day == 1 ? texts.firstOfMonth : '$day';
    return switch (recurrence) {
      Once() => texts.seriesOnce,
      Weekly(:final every, :final weekdays) => texts.seriesWeekly(
        every,
        weekdays.map(weekday).join(', '),
      ),
      Monthly(:final every, day: lastDayOfMonth) => texts.seriesLastDay(every),
      Monthly(:final every, :final day) => texts.seriesMonthly(
        every,
        number(day),
      ),
      Yearly(:final every, :final month, :final day) => texts.seriesYearly(
        every,
        dayInside(Day(2024, month, day), today: Day(2024, 1, 1)),
      ),
    };
  }

  /// Where a date is, when there is something to say of it.
  String? stateOf(Followed of, DueDate date) => switch (date.state) {
    _ when of.askedOn(date.day) != null => texts.toCheckTitle,
    .upcoming || .due => null,
    .missed => of.isIncome ? texts.seriesNotReceived : texts.seriesMissed,
    .paid => switch (of.facts.kind) {
      .income => texts.seriesReceived,
      .transfer => texts.seriesMoved,
      .bill || .subscription => texts.seriesPaid,
    },
    .skipped => texts.seriesSkipped,
  };

  /// "+20 %", from hundredths of a percent, to the nearest tenth.
  String share(int basisPoints) {
    final text = Decimal.fromInt(basisPoints.abs())
        .shift(-2)
        .toStringAsFixed(1);
    final sign = basisPoints < 0 ? '−' : '+';
    final short = number(Decimal.parse(text));
    return texts.percent('$sign$short');
  }

  /// "9,99 € → 11,99 € (+20 %). Sur un an, 24,00 € de plus" (`INS-004`).
  String newPriceSaid(Followed of, NewPrice price) {
    final year = overYear(price.now - price.before, of.terms.recurrence);
    return (year.isNegative ? texts.seriesPriceLess : texts.seriesPriceMore)(
      money(price.before),
      money(price.now),
      share(price.changeBp),
      money(year.abs()),
    );
  }

  /// "Les 3 derniers montants sont autour de 2 305,00 €" (`SUG-014`).
  String usualSaid(BetterUsual better) => texts.usualSaid(
    better.of.length,
    money(better.now),
    money(better.before),
  );

  /// Amounts of several currencies, side by side.
  String allOf(List<Money> totals) => totals.map(money).join(' + ');

  /// "3 abonnements : 45,20 € par mois, 542,40 € par an" (`INS-009`), a line
  /// for each currency.
  String subscriptionsSaid(List<SubscriptionTotal> totals) => [
    for (final (:count, :month, :year) in totals)
      texts.insightSubscriptions(count, money(month), money(year)),
  ].join('\n');

  /// What the user is asked to do so that a date is settled.
  String settleName(Followed of) => switch (of.facts.kind) {
    .income => texts.seriesReceived,
    .transfer => texts.seriesMoved,
    .bill || .subscription => texts.seriesPaid,
  };
}

Account? accountOf(List<AccountBalance> accounts, String? id) =>
    accounts.where((held) => held.account.id == id).firstOrNull?.account;

/// The picture of its category.
Widget pictureOfSeries(Followed of, List<Category> categories) {
  if (of.facts.kind == SeriesKind.transfer) {
    return const LookBadge(icon: LookIcon.transfer, colour: LookColour.grey);
  }
  final category = categories
      .where((one) => one.id == of.facts.categoryId)
      .firstOrNull;
  return LookBadge(
    icon: LookIcon.of(category?.icon),
    colour: LookColour.of(category?.colour),
  );
}
