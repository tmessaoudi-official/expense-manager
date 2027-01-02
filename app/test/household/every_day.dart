import 'dart:math';

import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/suggestions.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';

import 'household.dart';
import 'pocket_phone.dart';

/// What must be true at the end of every day, whatever happened.
final class EveryDay {
  new(this.of);

  final Household of;

  Store get _store => of.store;
  String get _when => 'seed ${of.seed}, ${of.today}';

  /// What was proposed and said, so that a test can tell that it was.
  final Set<SuggestionKind> proposed = {};
  final Set<InsightKind> said = {};

  Future<void> look() async {
    expect(await _store.health.check(), isEmpty, reason: _when);
    await _entries();
    await balances();
    await card();
    await figures();
    await limits();
    await _dates();
    await ahead();
    await coach();
    await _reminders();
  }

  /// Those of the days to come too.
  Future<void> _entries() async {
    final shown = await _store.entries.watchLatest(limit: 5000).first;
    expect(
      {for (final one in shown) (one.id, one.day)},
      {for (final one in of.written) (one.id, one.day)},
      reason: _when,
    );
    // For a file, the part of a meal that the bank account paid stands alone.
    expect(
      await _store.entries.readAll(),
      hasLength(
        of.written.length + of.written.where((one) => one.covered > 0).length,
      ),
      reason: _when,
    );
  }

  Future<void> balances() async {
    final found = {
      for (final one in await _store.accounts.balancesOn(of.today))
        one.account.id: (one.balance.minor, one.balance.currency.code),
    };
    expect(found, {
      for (final MapEntry(:key, :value) in of.balances().entries)
        key: (value, of.currencies[key]!.code),
    }, reason: _when);
  }

  /// What a card that is limited each day still pays, and what is on it.
  Future<void> card() async {
    final card = (await _store.accounts.limitedOn(of.today)).single;
    final held = of.balances()[of.meals]!;
    expect(
      (card.balance.minor, card.left?.minor),
      (held, of.mealsLeft()),
      reason: '$_when, the card for meals',
    );
    final dated = [
      for (final one in [...card.days.open, ...card.days.passed])
        one.left.minor,
    ].fold(0, (sum, minor) => sum + minor);
    expect(dated, held, reason: '$_when, what has a last day');
  }

  Future<Set<String?>> _found(EntryFilter filter) async => {
    for (final one
        in (await _store.entries.watchFound(filter, limit: 1000).first).entries)
      one.id,
  };

  /// No figure of the month without the entries behind it, and no currency
  /// added to another.
  Future<void> figures() async {
    final month = Month.of(of.today);
    final months = await _store.months
        .watch(first: month, last: month, until: of.today)
        .first;
    final here = [
      for (final one in of.written)
        if (one.day <= of.today && Month.of(one.day) == month) one,
    ];
    final results = months.of(month);
    expect(
      {for (final one in results) one.currency.code},
      hasLength(results.length),
      reason: _when,
    );
    for (final currency in [eur, tnd]) {
      final result = results
          .where((one) => one.currency.code == currency.code)
          .firstOrNull;
      final own = [
        for (final one in here)
          if (of.currencies[one.account]!.code == currency.code &&
              one.into == null &&
              one.repays == null)
            one,
      ];
      int back(Written one) => [
        for (final other in of.written)
          if (other.repays == one.id && other.day <= of.today) other.minor!,
      ].fold(0, (sum, minor) => sum + minor);
      final (out, into) = (
        [
          for (final one in own)
            if ((of.costOf(one) ?? 0) < 0) one,
        ],
        [
          for (final one in own)
            if ((of.costOf(one) ?? 0) > 0) one,
        ],
      );
      expect(
        (result?.all.moneyOut.minor ?? 0, result?.all.moneyIn.minor ?? 0),
        (
          out.fold(0, (sum, one) => sum - of.costOf(one)! - back(one)),
          into.fold(0, (sum, one) => sum + of.costOf(one)!),
        ),
        reason: '$_when, ${currency.code}',
      );
      for (final (side, those) in [
        (MonthSide.moneyOut, out),
        (MonthSide.moneyIn, into),
        (
          MonthSide.unknown,
          [
            for (final one in own)
              if (of.costOf(one) == null) one,
          ],
        ),
      ]) {
        expect(
          await _found(
            EntryFilter(
              figure: MonthFigure(
                month: month,
                until: of.today,
                currency: currency,
                side: side,
              ),
            ),
          ),
          {for (final one in those) one.id},
          reason: '$_when, $side of ${currency.code}',
        );
      }
      for (final moved in result?.wentTo ?? const <MonthMoved>[]) {
        expect(moved.other.code, isNot(currency.code), reason: _when);
        expect(moved.ids, isNotEmpty, reason: _when);
      }
    }
  }

  /// What a limit says is spent is what was bought.
  Future<void> limits() async {
    final budget = await _store.budgets
        .watch(on: of.today, today: of.today)
        .first;
    final line = budget.lines.single;
    final spent = [
      for (final one in of.written)
        if (one.category == 'food.groceries' &&
            of.currencies[one.account]!.code == 'EUR' &&
            one.day <= of.today &&
            one.day >= budget.period.first)
          one,
    ];
    expect(
      line.state.spent.minor,
      spent.fold(0, (sum, one) => sum - of.costOf(one)!),
      reason: _when,
    );
    // Each month leaves the next one what it did not use, or what it used
    // beyond.
    final since = [
      for (final one in of.written)
        if (one.category == 'food.groceries' &&
            of.currencies[one.account]!.code == 'EUR' &&
            one.day <= of.today &&
            one.day >= Household.limitedFrom)
          of.costOf(one)!,
    ].fold(0, (sum, minor) => sum + minor);
    final months =
        (of.today.year - Household.limitedFrom.year) * 12 +
        of.today.month -
        Household.limitedFrom.month +
        1;
    expect(
      line.state.remaining.minor,
      months * Household.limit + since,
      reason: '$_when, what a limit has left',
    );
    expect(
      await _found(
        EntryFilter(
          line: (
            categoryId: line.key.categoryId,
            currency: line.key.currency,
            basis: .accountAmount,
            period: budget.period,
            until: of.today,
            isWithoutOccasional: false,
          ),
        ),
      ),
      {for (final one in spent) one.id},
      reason: _when,
    );
  }

  /// Each date is paid by the entry that paid it, and no entry pays two.
  Future<void> _dates() async {
    final all = await _store.series.all(of.today);
    final used = <String>[];
    for (final one in all) {
      final habit = of.habits.where((habit) => habit.id == one.id).firstOrNull;
      for (final date in one.dates) {
        if (date.paidBy case final paid?) used.add(paid.id);
        if (habit == null || date.day > of.today) continue;
        expect(
          date.paidBy?.id,
          habit.paid[date.day],
          reason: '$_when, ${habit.payee} of ${date.day}',
        );
      }
      if (habit == null) continue;
      expect(
        [
          for (final date in one.dates)
            if (date.day <= of.today) date.day,
        ],
        habit.until(of.today),
        reason: '$_when, the dates of ${habit.payee}',
      );
    }
    expect(used.toSet(), hasLength(used.length), reason: _when);
    expect(all, hasLength(of.habits.length + (of.trial == null ? 0 : 1)));
  }

  /// A pocket holds the money of one currency.
  Future<void> ahead() async {
    final balances = of.balances();
    final pockets = await _store.foresight.on(of.today);
    expect(
      {for (final one in pockets) one.balance.currency.code: one.balance.minor},
      {
        'EUR': balances[of.bank]! + balances[of.purse]!,
        'TND': balances[of.tunis]! + balances[of.dinars]!,
      },
      reason: _when,
    );
    for (final one in pockets) {
      // The salary that is due counts before it is written, at its least.
      var most = one.balance;
      for (final flow in one.safe.toCheck) {
        expect(flow.day <= of.today, isTrue, reason: _when);
        expect(_isDueSalary(flow.day), isTrue, reason: _when);
        most += flow.counted!;
      }
      expect(
        one.safe.safe <= most,
        isTrue,
        reason: '$_when: ${one.safe.safe} of $most',
      );
      _onPaper(one, switch (one.balance.currency.code) {
        'EUR' => {of.bank, of.purse},
        _ => {of.tunis, of.dinars},
      });
    }
  }

  /// What can be spent, and each of the 45 days, as this person would work them
  /// out on paper: day after day, without the engines. The usual week is the
  /// one that the app says: how it is found is not looked at here.
  void _onPaper(PocketAhead ahead, Set<String> accounts) {
    final today = of.today;
    int until(Day day) => day.daysSince(today);
    final all = of.planned(accounts, today.addDays(90));
    // The balance has the salary from its day on, and waits for no other.
    final salary = of.habits.singleWhere(
      (one) => one.payee == 'Atelier Escaut',
    );
    final isHeld = accounts.contains(salary.account);
    final due = !isHeld
        ? 0
        : [
            for (final day in salary.until(today))
              if (!salary.paid.containsKey(day)) day,
          ].length;
    final incomes = [
      for (final one in all)
        if (one.isIncome &&
            (one.day > today ||
                one.day == today && !(isHeld && one.minor == salary.said)))
          one,
    ]..sort((a, b) => a.day.compareTo(b.day));
    final code = ahead.balance.currency.code;
    final start =
        ahead.balance.minor + due * salary.counted - (of.reserves[code] ?? 0);

    int leftAt(Day end, {required Day before}) =>
        start +
        [
          for (final one in all)
            if (!one.isIncome && !one.isMove && one.day < end) one.counted,
          for (final one in incomes)
            if (one.day < before) one.counted,
        ].fold(0, (sum, minor) => sum + minor);

    final ends = [
      for (final (index, one) in incomes.indexed)
        if (index == 0 || until(one.day) <= 45) one.day,
    ];
    int leftIn(int days) =>
        leftAt(today.addDays(days), before: today.addDays(days));
    final isLater = all.any(
      (one) =>
          !one.isIncome &&
          !one.isMove &&
          until(one.day) >= 30 &&
          until(one.day) <= 45,
    );
    final left = [
      for (final day in ends)
        if (day == today)
          (1, leftAt(today.addDays(1), before: day))
        else
          (until(day), leftAt(day, before: day)),
      if (ends.isEmpty) (30, leftIn(30)),
      if (ends.isEmpty ? isLater : until(ends.first) <= 45) (46, leftIn(46)),
    ];
    final safe = ahead.safe;
    expect(
      safe.safe.minor,
      [for (final (_, minor) in left) minor].reduce(min),
      reason: '$_when, $code to spend',
    );
    // Today is one of the days, with what it took already.
    final spent = of.spentToday(accounts);
    final aDay = max(
      0,
      [for (final (days, minor) in left) (minor + spent) ~/ days].reduce(min),
    );
    expect(
      (safe.perDay.minor, safe.leftToday.minor),
      (aDay, aDay - spent),
      reason: '$_when, $code a day',
    );

    var planned = ahead.balance.minor + due * salary.said;
    for (final (at, day) in ahead.horizon.days.indexed) {
      for (final one in all) {
        // What is late is paid today, and an income that is late is not there.
        final on = one.day < today && !one.isIncome ? 0 : until(one.day);
        if (on == at && (!one.isIncome || incomes.contains(one))) {
          planned += one.minor;
        }
      }
      final usual = switch (ahead.week) {
        UsualWeek(:final typical) => typical.share(at, 7).minor,
        _ => 0,
      };
      expect(
        day.expected.minor,
        planned - usual,
        reason: '$_when, $code at $at',
      );
    }
  }

  bool _isDueSalary(Day day) {
    final salary = of.habits.singleWhere(
      (one) => one.payee == 'Atelier Escaut',
    );
    return !salary.paid.containsKey(day);
  }

  /// At most three new suggestions a week, besides those with a near date.
  Future<void> coach() async {
    final container = ProviderContainer(
      overrides: [
        storeProvider.overrideWithValue(_store),
        todayProvider.overrideWithValue(of.today),
        clockProvider.overrideWithValue(() => of.now),
      ],
    );
    try {
      final insights = container.listen(everyInsightProvider, (_, _) {});
      final now = container.listen(proposedProvider, (_, _) {});
      for (var turn = 0; turn < 5000; turn++) {
        if (insights.read().hasValue && now.read().hasValue) break;
        await Future<void>.delayed(Duration.zero);
      }
      final (:shown, :toKeep, :over, muted: _) = now.read().requireValue;
      proposed.addAll([for (final one in shown) one.kind]);
      final written = {for (final one in of.written) one.id};
      for (final one in insights.read().requireValue) {
        said.add(one.kind);
        final behind = switch (one) {
          OddInsight(:final odd) => [
            for (final charge in odd.charges) charge.id,
          ],
          PriceInsight(:final price) => [price.on.paidBy!.id],
          RateInsight(:final effect) => [effect.on.paidBy!.id],
          _ => const <String>[],
        };
        expect(written.containsAll(behind), isTrue, reason: _when);
      }
      await _store.suggestions.settle(
        shown: toKeep,
        over: over,
        change: of.change,
      );
    } finally {
      container.dispose();
    }
    final weeks = <Day, int>{};
    for (final one in await _store.suggestions.watch().first) {
      if (one.wasUrgent) continue;
      final monday = one.shownOn.addDays(1 - one.shownOn.weekday);
      weeks[monday] = (weeks[monday] ?? 0) + 1;
    }
    expect(weeks.values.where((count) => count > 3), isEmpty, reason: _when);
  }

  /// The phone holds the nearest that are to come, and rings once for each.
  Future<void> _reminders() async {
    final coming = await of.reminders.watchComing(() => of.now).first;
    // The ones that say that a payment is absent are not in that list before
    // its date, and the phone holds them: a full one stops sooner.
    final held = of.phone.waiting;
    expect(held.length, lessThanOrEqualTo(remindersHanded), reason: _when);
    final last = held.length < remindersHanded
        ? null
        : held.map((one) => one.at).reduce((a, b) => a.isAfter(b) ? a : b);
    final nearest = {
      for (final (:reminder, of: subject) in coming)
        if (last == null || of.wall.at(reminder.at).isBefore(last))
          (
            kind: reminder.kind.name,
            of: subjectOf(subject),
            about: '${reminder.about}',
            at: of.wall.at(reminder.at).toUtc(),
          ),
    };
    expect(
      nearest.difference({...held}),
      isEmpty,
      reason: '$_when: wanted, and the phone does not have it',
    );
    final rang = [
      for (final (:kind, of: subject, :about, :at) in of.phone.rang)
        '$kind $subject $about ${of.wall.of(at).day}',
    ];
    expect(rang.toSet(), hasLength(rang.length), reason: _when);
    // Once a month, on the first morning that it holds, and never without it.
    expect(
      [
        for (final one in of.phone.rang)
          if (one.kind == 'pace') of.wall.of(one.at).day,
      ],
      [...of.shortOn.values],
      reason: '$_when, a limit that will not last',
    );
  }
}
