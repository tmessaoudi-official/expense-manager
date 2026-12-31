import 'package:engines/src/foresight/horizon.dart';
import 'package:engines/src/foresight/pocket_flow.dart';
import 'package:engines/src/foresight/usual_week.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

enum SafeState { calm, careful, short }

typedef _Window = ({
  int days,
  PocketFlow? income,
  bool isWhole,
  List<PocketFlow> due,
  List<PocketFlow> inside,
  Money safe,
});

/// How long "a day" lasts, and what it rests on.
typedef DailyPace = ({
  /// Today included.
  int days,

  /// What the pocket leaves until then.
  Money left,

  /// What counts until then and not in what can be spent: incomes at the least
  /// that they can be, and what goes out at its most.
  List<PocketFlow> also,
});

/// What a pocket leaves until an income (`ENG-009`): the one before which it
/// leaves least. A small one says nothing of the bills that come after it.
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
    required this.counted,
    required this.toCheck,
    required this.withoutRate,
    required this.incomeWithoutRate,
    required this.moves,
    required this.lateIncome,
    required this.income,
    required this.isWholeHorizon,
    required this.pace,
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
    bool isLate(PocketFlow one) => one.day < today || one.isLate;
    final incomes = [
      for (final one in sorted)
        if (one.kind == .sureIncome) one,
    ];
    final coming = [
      for (final one in incomes)
        if (!isLate(one)) one,
    ];
    final toCheck = [
      for (final one in sorted)
        if (one.kind == .toCheck) one,
    ];
    Money sum(Iterable<PocketFlow> all) =>
        Money.sum(all.map((one) => one.counted).nonNulls, balance.currency);
    final start = balance + sum(toCheck) - buffer;

    _Window window(int days, {PocketFlow? income, bool isWhole = false}) {
      final end = today.addDays(days);
      final due = [
        for (final one in sorted)
          if (one.kind == .out && one.day < end) one,
      ];
      final before = income?.day ?? end;
      final inside = [
        for (final one in coming)
          if (one.day < before) one,
      ];
      return (
        days: days,
        income: income,
        isWhole: isWhole,
        due: due,
        inside: inside,
        safe: start + sum(inside) - sum(due),
      );
    }

    final windows = [
      for (final (index, one) in coming.indexed)
        if (one.day.daysSince(today) case final days
            when days <= (index == 0 ? farthest : Horizon.daysShown))
          // It may still come today: the money has to last until it does.
          window(days == 0 ? 1 : days, income: one),
    ];
    if (windows.isEmpty) {
      windows.add(window(withoutIncome));
      // The rent of next month counts, whatever the length of this one.
      final end = today.addDays(Horizon.daysShown);
      if (sorted.any(
        (one) =>
            one.kind == .out &&
            one.day >= today.addDays(withoutIncome) &&
            one.day <= end,
      )) {
        windows.add(window(Horizon.daysShown + 1));
      }
    } else if (coming.first.day.daysSince(today) <= Horizon.daysShown) {
      windows.add(window(Horizon.daysShown + 1, isWhole: true));
    }
    // The soonest of those that leave as little.
    final least = windows.reduce((a, b) => b.safe < a.safe ? b : a);

    final (:days, :income, :isWhole, :due, :inside, :safe) = least;
    // What each day may take without any of them going below zero: the most
    // that lasts until the end of all. A window that comes before the least one
    // leaves more for fewer days.
    final slowest = (safe + spentToday).isNegative
        ? least
        : windows.reduce((a, b) => _isSlower(b, a, spentToday) ? b : a);
    final atStart = slowest.safe + spentToday;
    final perDay = atStart.isNegative
        ? Money.zero(atStart.currency)
        : Money(atStart.minor ~/ slowest.days, atStart.currency);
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
      taken: _known(due),
      counted: _known(inside),
      toCheck: toCheck,
      withoutRate: _unknown(slowest.due),
      incomeWithoutRate: _unknown(slowest.inside),
      moves: [
        for (final one in sorted)
          if (one.kind == .moveIn && one.day < today.addDays(slowest.days))
            // One that has yet to leave changes nothing once it is there.
            if (one.leavesOn == null || one.leavesOn! <= today) one,
      ],
      lateIncome: [
        for (final one in incomes)
          if (isLate(one)) one,
      ],
      income: income,
      isWholeHorizon: isWhole,
      pace: (
        days: slowest.days,
        left: slowest.safe,
        also: [
          for (final one in sorted)
            if (one.amount != null)
              if (slowest.due.contains(one) && !due.contains(one) ||
                  slowest.inside.contains(one) && !inside.contains(one))
                one,
        ],
      ),
    );
  }

  /// Whether [one] leaves less for each of its days.
  static bool _isSlower(_Window one, _Window other, Money spentToday) =>
      BigInt.from((one.safe + spentToday).minor) * BigInt.from(other.days) <
      BigInt.from((other.safe + spentToday).minor) * BigInt.from(one.days);

  static List<PocketFlow> _known(List<PocketFlow> all) => [
    for (final one in all)
      if (one.amount != null) one,
  ];

  static List<PocketFlow> _unknown(List<PocketFlow> all) => [
    for (final one in all)
      if (one.amount == null) one,
  ];

  /// The days that count when no income is planned, unless something is to be
  /// paid after them.
  static const withoutIncome = 30;

  /// An income that is farther away counts as none.
  static const farthest = 90;

  /// Less than half of what a day usually costs.
  static bool _isLow(Money perDay, Money week) =>
      BigInt.from(perDay.minor) * BigInt.from(14) < BigInt.from(week.minor);

  final Money balance;
  final Money buffer;
  final Day today;

  /// What is missing once the reserve is used too. Zero when there is enough,
  /// or when only the reserve is taken.
  Money get missing {
    final left = safe + buffer;
    return left.isNegative ? -left : Money.zero(left.currency);
  }

  /// How many days it has to last, today included.
  final int days;

  /// Below zero when it does not suffice.
  final Money safe;

  /// What can go each day so that nothing falls short until the end of [pace].
  /// Never below zero.
  final Money perDay;

  /// It lasts as long as [safe], or longer.
  final DailyPace pace;

  /// Below zero when more was spent today.
  final Money leftToday;
  final SafeState state;

  /// What was taken off, late ones first.
  final List<PocketFlow> taken;

  /// The incomes that were added, with the least that they can be.
  final List<PocketFlow> toCheck;

  /// The incomes that come before the last day, at the least that they can be:
  /// they were added.
  final List<PocketFlow> counted;

  /// What could not be taken off, for want of a rate.
  final List<PocketFlow> withoutRate;

  /// The incomes that could not be added, for the same reason.
  final List<PocketFlow> incomeWithoutRate;

  /// What comes from money that is not to be spent. It is not counted.
  final List<PocketFlow> moves;

  /// What should have come already. It is not counted.
  final List<PocketFlow> lateIncome;

  /// The one that it has to last until. Null when none is planned, or when
  /// [isWholeHorizon].
  final PocketFlow? income;

  /// An income is near, and still it leaves least at the end of all the days
  /// that are looked at (`ENG-010`).
  final bool isWholeHorizon;

  Day get lastDay => today.addDays(days - 1);

  /// The last day of [pace].
  Day get paceLastDay => today.addDays(pace.days - 1);

  bool get isPaceLonger => pace.days > days;
}

/// Those that do not last, whatever the others hold (rule 7): the money of one
/// is not that of another before it is converted.
List<SafeToSpend> shortPockets(Iterable<SafeToSpend> pockets) => [
  for (final one in pockets)
    if (one.state == .short) one,
];
