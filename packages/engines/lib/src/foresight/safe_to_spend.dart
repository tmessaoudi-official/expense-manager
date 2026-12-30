import 'package:engines/src/foresight/pocket_flow.dart';
import 'package:engines/src/foresight/usual_week.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

enum SafeState { calm, careful, short }

/// What a pocket leaves until the next income (`ENG-009`).
final class SafeToSpend {
  const new _({
    required this.balance,
    required this.buffer,
    required this.today,
    required this.days,
    required this.safe,
    required this.perDay,
    required this.leftToday,
    required this.state,
    required this.taken,
    required this.toCheck,
    required this.withoutRate,
    required this.lateIncome,
    required this.income,
  });

  /// The [balance] is that of today, all recorded. [spentToday] is what of it
  /// went today without a plan, above zero.
  factory of({
    required Money balance,
    required Money buffer,
    required Iterable<PocketFlow> flows,
    required Money spentToday,
    required Week week,
    required Day today,
  }) {
    final sorted = [...flows]..sort((a, b) => a.day.compareTo(b.day));
    final incomes = sorted.where((one) => one.kind == .sureIncome);
    final last = today.addDays(farthest);
    bool isLate(PocketFlow one) => one.day < today || one.isLate;
    final next = incomes
        .where((one) => !isLate(one) && one.day <= last)
        .firstOrNull;
    // It may still come today: the money has to last until it does.
    final days = switch (next) {
      final next? when next.day > today => next.day.daysSince(today),
      _? => 1,
      null => withoutIncome,
    };
    final end = today.addDays(days);
    final due = [
      for (final one in sorted)
        if (one.kind == .out && one.day < end) one,
    ];
    final taken = Money.sum(
      due.map((one) => one.counted).nonNulls,
      balance.currency,
    );
    final toCheck = [
      for (final one in sorted)
        if (one.kind == .toCheck) one,
    ];
    final counted = Money.sum(
      toCheck.map((one) => one.counted).nonNulls,
      balance.currency,
    );
    final safe = balance + counted - taken - buffer;
    final atStart = safe + spentToday;
    final perDay = atStart.isNegative
        ? Money.zero(atStart.currency)
        : Money(atStart.minor ~/ days, atStart.currency);
    return ._(
      balance: balance,
      buffer: buffer,
      today: today,
      days: days,
      safe: safe,
      perDay: perDay,
      leftToday: perDay - spentToday,
      state: safe.isNegative
          ? .short
          : week is UsualWeek && _isLow(perDay, week.typical)
          ? .careful
          : .calm,
      taken: [
        for (final one in due)
          if (one.amount != null) one,
      ],
      toCheck: toCheck,
      withoutRate: [
        for (final one in due)
          if (one.amount == null) one,
      ],
      lateIncome: [
        for (final one in incomes)
          if (isLate(one)) one,
      ],
      income: next,
    );
  }

  /// The days that count when no income is planned.
  static const withoutIncome = 30;

  /// An income that is farther away counts as none.
  static const farthest = 90;

  /// Less than half of what a day usually costs.
  static bool _isLow(Money perDay, Money week) =>
      BigInt.from(perDay.minor) * BigInt.from(14) < BigInt.from(week.minor);

  final Money balance;
  final Money buffer;
  final Day today;

  /// How many days it has to last, today included.
  final int days;

  /// Below zero when it does not suffice.
  final Money safe;

  /// Never below zero.
  final Money perDay;

  /// Below zero when more was spent today.
  final Money leftToday;
  final SafeState state;

  /// What was taken off, late ones first.
  final List<PocketFlow> taken;

  /// The incomes that were added, with the least that they can be.
  final List<PocketFlow> toCheck;

  /// What could not be, for want of a rate.
  final List<PocketFlow> withoutRate;

  /// What should have come already. It is not counted.
  final List<PocketFlow> lateIncome;

  /// The one that it has to last until. Null when none is planned.
  final PocketFlow? income;

  Day get lastDay => today.addDays(days - 1);
}

/// Those that do not last, whatever the others hold (rule 7): the money of one
/// is not that of another before it is converted.
List<SafeToSpend> shortPockets(Iterable<SafeToSpend> pockets) => [
  for (final one in pockets)
    if (one.state == .short) one,
];
