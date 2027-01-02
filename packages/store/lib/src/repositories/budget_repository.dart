import 'package:drift/drift.dart' hide Limit;
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/limits_kept.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/habits.dart';
import 'package:store/src/repositories/month_repository.dart';
import 'package:store/src/repositories/rate_repository.dart';
import 'package:store/src/repositories/running_limits.dart';
import 'package:store/src/repositories/series_repository.dart';

/// A line that has a limit in the period that is looked at.
typedef BudgetLine = ({LineKey key, Limits limits, LineState state});

/// A line without a limit yet: its first one comes on a later day.
typedef ComingLine = ({LineKey key, Limits limits, Day from});

/// The limits of the periods, seen in one currency (`BUD-005`).
typedef BudgetTogether = ({
  Currency into,
  List<JointLine> lines,

  /// What each other currency was converted at, by its code.
  Map<String, PlanningRate> rates,

  /// The codes of the ones without a rate: they are in no figure.
  Set<String> withoutRate,
});

/// What a category cost in the months before, for who has no limit yet.
typedef Cost = ({String categoryId, Money spent});

/// The budget in one of its periods.
final class Budget {
  const new({
    required this.calendar,
    required this.period,
    required this.lines,
    required this.coming,
    required this.since,
    required this.isCycleFree,
    required this.costliest,
    required this.over,
    this.together,
  });

  final BudgetCalendar calendar;
  final Period period;

  /// The kind of this period.
  BudgetCycle get cycle => calendar.on(period.first);

  /// In the order of the categories, and of the codes of the currencies. The
  /// one of the period comes before the one of the year.
  final List<BudgetLine> lines;

  /// Those that begin after this period, in the same order.
  final List<ComingLine> coming;

  /// The first day that has a limit. Null when there is none at all.
  final Day? since;

  /// Whether another kind of period holds at once: no line rests on them.
  final bool isCycleFree;

  /// When there is no line: the three categories that cost the most in the
  /// last three whole months, in the currency that was used the most.
  final List<Cost> costliest;

  /// What is over the limits of the period in each currency, and what is left
  /// in the others (`ENG-011` rule 12).
  final List<OverLimits> over;

  /// Null unless it was asked for.
  final BudgetTogether? together;
}

/// What a limit is refused for.
enum BudgetProblem {
  /// Only what is spent has a limit.
  notAnExpense,

  /// The periods that are over stay as they were.
  isPast,

  /// It begins in the middle of a period.
  notAFirstDay,

  /// Lines rest on the periods.
  hasLines,

  /// An undo comes after another change.
  changedSince,

  /// Two limits become one, and nothing says which.
  noAnswer,
}

final class BudgetRefused implements Exception {
  const new(this.problem);

  final BudgetProblem problem;

  @override
  String toString() => 'BudgetRefused: ${problem.name}';
}

/// What a change left of a line, and the periods it rests on: what an undo of
/// that change must find.
typedef LimitsLeft = ({Limits limits, BudgetCalendar calendar});

/// An amount that another kind of period brings to a line, from a day on. It
/// was another one before, or none.
typedef ProposedLimit = ({LineKey key, Day from, Money? before, Money amount});

/// The periods with another kind of them to come, or without one that was to
/// come, and the amounts that this brings.
typedef CyclePlan = ({BudgetCalendar calendar, List<ProposedLimit> amounts});

/// Two limits of which one will be left from a day on: the one of the category
/// that stays, and the one of the category that goes.
/// It says whether what counts and what is carried differ too, and whether one
/// of the two was to change after that day.
typedef LimitClash = ({
  LineKey key,
  Day from,
  Money stays,
  Money goes,
  bool hasOtherRules,
  bool changesLater,
});

/// The limits, and where each one stands (`ENG-011`).
final class BudgetRepository {
  const new(this._db);

  final StoreDatabase _db;

  /// The period that holds the day [on], again after each change. Nothing after
  /// [today] counts. [into] is the currency to see all of it in as well.
  Stream<Budget> watch({
    required Day on,
    required Day today,
    bool isWithoutOccasional = false,
    Currency? into,
  }) => _db.watching(
    {
      ...EntryRepository(_db).readTables,
      _db.categoryTable,
      _db.budgetTable,
      _db.budgetLineTable,
      _db.budgetCycleTable,
      _db.seriesTermsTable,
    },
    () => _db.budgetOn(
      on,
      today: today,
      isWithoutOccasional: isWithoutOccasional,
      into: into,
    ),
  );

  /// The limits that run [today], to say what an entry does to them. Again
  /// after each change.
  Stream<RunningLimits> watchRunning({
    required Day today,
    bool isWithoutOccasional = false,
  }) => _db.watching({
    ...EntryRepository(_db).readTables,
    _db.categoryTable,
    _db.budgetTable,
    _db.budgetLineTable,
    _db.budgetCycleTable,
    _db.seriesTermsTable,
  }, () => _db.runningOn(today, isWithoutOccasional: isWithoutOccasional));

  /// The budget of each period that is over and has limits, the last one first,
  /// [most] at most (`BUD-010`).
  Stream<List<Budget>> watchPast({
    required Day today,
    bool isWithoutOccasional = false,
    int most = 6,
  }) => _db.watching(
    {
      ...EntryRepository(_db).readTables,
      _db.categoryTable,
      _db.budgetTable,
      _db.budgetLineTable,
      _db.budgetCycleTable,
      _db.seriesTermsTable,
    },
    () async {
      final past = <Budget>[];
      var on = (await _db._calendar()).holding(today).first.addDays(-1);
      while (past.length < most) {
        final budget = await _db.budgetOn(
          on,
          today: today,
          isWithoutOccasional: isWithoutOccasional,
        );
        if (budget.since == null || budget.period.last < budget.since!) break;
        past.add(budget);
        on = budget.period.first.addDays(-1);
      }
      return past;
    },
  );

  /// Every limit of a line through time. Empty for one that is not there.
  Future<Limits> limitsOf(LineKey key) => _db.transaction(
    () async => (await _db._limits())[key] ?? Limits(const []),
  );

  /// The same, again after each change.
  Stream<Limits> watchLimitsOf(LineKey key) =>
      _db.watching({_db.budgetLineTable}, () => limitsOf(key));

  /// Says something of a line from the period or the year that begins on the
  /// day [from]: the running one, or a later one. It holds for all that comes
  /// after too. What is null stays as it was, and so does what was planned for
  /// it. A new line needs an [amount]. What is carried is said of the end of
  /// that period: it changes with the one after it (`BUD-004`).
  Future<void> save(
    LineKey key, {
    required Day from,
    required Change change,
    Money? amount,
    CountBasis? basis,
    CarryOver? carry,
  }) => _db.transaction(() async {
    if (amount != null &&
        (amount.minor <= 0 || amount.currency.code != key.currency.code)) {
      throw ArgumentError.value(amount, 'amount');
    }
    final category =
        await (_db.select(_db.categoryTable)..where(
              (row) => row.id.equals(key.categoryId) & row.deletedAt.isNull(),
            ))
            .getSingle();
    if (category.kind != CategoryKind.expense) {
      throw const BudgetRefused(BudgetProblem.notAnExpense);
    }
    final period = await _periodFrom(key.span, from, change);
    final before = await limitsOf(key);
    final now = before.on(from);
    if (now?.amount == null && amount == null) {
      throw ArgumentError.notNull('amount');
    }
    var limits = before;
    if (amount != null) {
      limits = key.span == LimitSpan.period
          ? limits.withAmountIn(await _db._calendar(), amount, from: from)
          : limits.withAmount(amount, from: from);
    }
    if (basis != null) limits = limits.withBasis(basis, from: from);
    if (carry != null && key.span == LimitSpan.period) {
      // Nothing comes into the first one of a line. One that ended just before
      // still leaves what it said it would.
      final isFirst =
          now?.amount == null && before.on(from.addDays(-1))?.amount == null;
      limits = limits.withCarry(
        carry,
        from: isFirst ? from : period.last.addDays(1),
      );
    }
    await _db._writeLimits(key, limits, change);
  });

  /// Takes the limit of a line away from the period or the year that begins on
  /// the day [from]. The ones before keep theirs. Gives what the line says now.
  Future<LimitsLeft> end(
    LineKey key, {
    required Day from,
    required Change change,
  }) => _db.transaction(() async {
    await _periodFrom(key.span, from, change);
    final before = await limitsOf(key);
    if (before.all.isNotEmpty) {
      await _db._writeLimits(key, before.withAmount(null, from: from), change);
    }
    return (limits: await limitsOf(key), calendar: await _db._calendar());
  });

  /// Makes a line say [limits] again, as before a change [left] it as it is: an
  /// undo. It is refused when something else changed since, or when its
  /// category was merged away.
  Future<void> putBack(
    LineKey key,
    Limits limits,
    Change change, {
    required LimitsLeft left,
  }) => _db.transaction(() async {
    final category =
        await (_db.select(_db.categoryTable)..where(
              (row) => row.id.equals(key.categoryId) & row.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (category == null ||
        !(await limitsOf(key)).isSameAs(left.limits) ||
        // An amount of a month is none of a week.
        key.span == LimitSpan.period &&
            await _db._calendar() != left.calendar) {
      throw const BudgetRefused(BudgetProblem.changedSince);
    }
    await _db._writeLimits(key, limits, change);
  });

  /// Whether a category has a limit, or had one.
  Future<bool> hasLimits(String categoryId) async =>
      (await _db._limits()).keys.any((key) => key.categoryId == categoryId);

  /// Where the category [from] and the category [into] have a limit each, in
  /// the same currency and for the same time, now or later: what holds once
  /// they are one is for the user to say. Nowhere when the one that stays is
  /// the group of the other: its limit counts that one already.
  Future<List<LimitClash>> clashes({
    required String from,
    required String into,
    required Day today,
  }) => _db.transaction(() async {
    if (await _db.isInside(from, into)) return const [];
    final (all, calendar) = (await _db._limits(), await _db._calendar());
    return [
      for (final MapEntry(:key, value: goes) in all.entries)
        if (key.categoryId == from)
          if (all[key.of(into)]?.clashWith(
                goes,
                from: _runningFrom(key.span, calendar, today),
              )
              case (
                :final from,
                :final mine,
                :final its,
                :final hasOtherRules,
                :final changesLater,
              ))
            (
              key: key.of(into),
              from: from,
              stays: mine,
              goes: its,
              hasOtherRules: hasOtherRules,
              changesLater: changesLater,
            ),
    ];
  });

  /// What becomes of the limits when the periods are of the kind [cycle], as
  /// soon as they can be (`ENG-011` rule 14). Taken back, a change that has not
  /// begun is planned the same way.
  Future<CyclePlan> planCycle(BudgetCycle cycle, {required Day today}) =>
      _db.transaction(() async => (await _planned(cycle, today)).plan);

  Future<({CyclePlan plan, LimitsKept lines})> _planned(
    BudgetCycle cycle,
    Day today,
  ) async {
    final held = await _db._calendar();
    final kept = await _db._limitsKept(held.nextAfter(today)?.from);
    final eve = held.changesFrom(cycle, today: today).addDays(-1);
    final order = (await _db._spendingCategories()).keys.toList();
    final lines = <LineKey, ({Limits before, Limits after})>{};
    for (final MapEntry(:key, :value)
        in (await _db._limits()).entries.toList()
          ..sort((a, b) => _inOrder(order, a.key, b.key))) {
      if (key.span != LimitSpan.period) continue;
      // Where something was said since the change, what it was before is no
      // more what the user wants.
      final before = switch (kept[key]) {
        (:final before, :final after) when after.isSameAs(value) => before,
        _ => value.withoutChange(held: held, today: today),
      };
      lines[key] = (
        before: before,
        after: value.changedTo(cycle, held: held, today: today, was: before),
      );
    }
    return (
      plan: (
        calendar: held.changedTo(cycle, today: today),
        amounts: [
          for (final MapEntry(:key, value: (before: _, :after))
              in lines.entries)
            for (final (from: day, :amount) in after.amountsAfter(eve))
              (
                key: key,
                from: day,
                before: after.on(day.addDays(-1))?.amount,
                amount: amount,
              ),
        ],
      ),
      lines: lines,
    );
  }

  /// Does what was planned, once the user [agreed] to it, with other amounts
  /// where they gave some. It is refused when the plan is no more what they
  /// saw.
  Future<void> changeCycle(
    CyclePlan agreed,
    BudgetCycle cycle,
    Change change, {
    Map<(LineKey, Day), Money> others = const {},
  }) => _db.transaction(() async {
    final (:plan, :lines) = await _planned(cycle, change.today);
    if (plan.calendar != agreed.calendar ||
        plan.amounts.length != agreed.amounts.length ||
        !plan.amounts.indexed.every((it) => it.$2 == agreed.amounts[it.$1])) {
      throw const BudgetRefused(BudgetProblem.changedSince);
    }
    for (final MapEntry(key: (key, _), value: amount) in others.entries) {
      if (amount.minor <= 0 || amount.currency.code != key.currency.code) {
        throw ArgumentError.value(amount, 'others');
      }
    }
    final begins = plan.calendar.nextAfter(change.today)?.from;
    final written = <LineKey, ({Limits before, Limits after})>{};
    for (final MapEntry(:key, value: (:before, :after)) in lines.entries) {
      final given = {
        for (final one in plan.amounts)
          if (one.key == key) one.from: others[(key, one.from)] ?? one.amount,
      };
      written[key] = (
        // What was corrected before the change begins is no part of it: it
        // stays when the change is taken back.
        before: before.corrected({
          for (final MapEntry(key: day, value: amount) in given.entries)
            if (begins != null && day < begins) day: amount,
        }),
        after: after.corrected(given),
      );
    }
    for (final MapEntry(:key, value: (before: _, :after)) in written.entries) {
      await _db._writeLimits(key, after, change);
    }
    await _db._writeChanges(plan.calendar.changes, written, change);
  });

  /// Chooses the periods, as long as no line rests on them.
  Future<void> chooseCycle(BudgetCycle cycle, Change change) =>
      _db.transaction(() async {
        if (!_isFree(await _db._limits())) {
          throw const BudgetRefused(BudgetProblem.hasLines);
        }
        final id = await _db._budgetId(change);
        await (_db.update(
          _db.budgetTable,
        )..where((row) => row.id.equals(id))).write(
          BudgetTableCompanion(
            period: Value(_periodOf(cycle)),
            startDay: Value(cycle.startDay),
            incomeSeriesId: Value(cycle.paydays?.incomeId),
            updatedAt: Value(change.at),
          ),
        );
        await _db._writeChanges(const [], const {}, change);
      });

  /// Declares what two currencies are seen at together. Null for the average of
  /// the period.
  Future<void> declareRate(FxRate? rate, Change change) =>
      _db.transaction(() async {
        final id = await _db._budgetId(change);
        await (_db.update(
          _db.budgetTable,
        )..where((row) => row.id.equals(id))).write(
          BudgetTableCompanion(
            planningRate: Value(rate == null ? null : '${rate.value}'),
            planningRateBase: Value(rate?.base.code),
            planningRateQuote: Value(rate?.quote.code),
            updatedAt: Value(change.at),
          ),
        );
      });

  /// The period or the year that begins on the day [from], once it is known not
  /// to be over.
  Future<Period> _periodFrom(LimitSpan span, Day from, Change change) async {
    final calendar = await _db._calendar();
    Period holding(Day day) => switch (span) {
      LimitSpan.period => calendar.holding(day),
      LimitSpan.year => Period.year(day.year),
    };
    final period = holding(from);
    if (period.first != from) {
      throw const BudgetRefused(BudgetProblem.notAFirstDay);
    }
    if (period.last < change.today) {
      throw const BudgetRefused(BudgetProblem.isPast);
    }
    return period;
  }
}

BudgetPeriod _periodOf(BudgetCycle cycle) => cycle.paydays != null
    ? .payCycle
    : cycle.isWeekly
    ? .weekly
    : .monthly;

/// The first day of the period or of the year that holds [day].
Day _runningFrom(LimitSpan span, Periods periods, Day day) => switch (span) {
  LimitSpan.period => periods.holding(day).first,
  LimitSpan.year => Period.year(day.year).first,
};

/// A year is the one of the calendar, whatever the periods are.
bool _isFree(Map<LineKey, Limits> lines) =>
    lines.keys.every((key) => key.span == LimitSpan.year);

/// In the [order] of the categories, then of the codes of the currencies. The
/// one of the period comes before the one of the year.
int _inOrder(List<String> order, LineKey a, LineKey b) => switch (order
    .indexOf(a.categoryId)
    .compareTo(order.indexOf(b.categoryId))) {
  0 => switch (a.currency.code.compareTo(b.currency.code)) {
    0 => a.span.index.compareTo(b.span.index),
    final other => other,
  },
  final other => other,
};

extension BudgetsRead on StoreDatabase {
  /// The entries that a line counts in one of its periods.
  Future<Set<String>> countedIn(LineFigure figure) async {
    if (await householdOrNull() == null) return const {};
    final (:first, :last) = (
      first: figure.period.first,
      last: figure.period.last < figure.until
          ? figure.period.last
          : figure.until,
    );
    return {
      for (final one in spendingOf(
        await entriesBetween(first, last, until: figure.until),
        categories:
            (await _spendingCategories())[figure.categoryId] ?? const {},
        currency: figure.currency,
        basis: figure.basis,
      ))
        if (!(figure.isWithoutOccasional && one.isOccasional)) one.id,
    };
  }

  /// The limits that hold in the period of a [day], and what is spent on them.
  Future<
    ({
      BudgetCalendar calendar,
      Period period,
      Period year,
      Map<LineKey, Limits> all,
      Map<LineKey, Limits> running,
      Map<String, Set<String?>> categories,
      List<MonthEntry> entries,
      Day? since,
    })
  >
  _heldOn(Day day, {required Day today, Day? backBy}) async {
    final calendar = await _calendar();
    final period = calendar.holding(day);
    final all = await _limits();
    final categories = await _spendingCategories();
    // The year that runs, or the one in which a period that is over ended.
    final year = Period.year((period.last < today ? period.last : today).year);
    final since = await firstDay(isOfHabit: true);
    final running = {
      for (final MapEntry(:key, value: limits) in all.entries)
        if (categories.containsKey(key.categoryId) &&
            limits.on(_spanOf(key, period, year).first)?.amount != null)
          key: limits,
    };
    return (
      calendar: calendar,
      period: period,
      year: year,
      all: all,
      running: running,
      categories: categories,
      entries: running.isEmpty
          ? const <MonthEntry>[]
          : await entriesBetween(
              _reach(running, calendar, period, year, today),
              today,
              until: backBy ?? today,
            ),
      since: since,
    );
  }

  Future<RunningLimits> runningOn(
    Day today, {
    bool isWithoutOccasional = false,
  }) async {
    final held = await _heldOn(today, today: today);
    final rows = await select(categoryTable).get();
    return RunningLimits(
      limits: held.running,
      calendar: held.calendar,
      periodOf: (key) => _spanOf(key, held.period, held.year),
      categories: held.categories,
      entries: held.entries,
      kinds: {
        for (final row in rows)
          if (row.systemKey != SystemCategory.uncategorised) row.id: row.kind,
      },
      today: today,
      since: held.since,
      isWithoutOccasional: isWithoutOccasional,
    );
  }

  /// With [backBy], what is written down to come back by that day has come.
  Future<Budget> budgetOn(
    Day day, {
    required Day today,
    Day? backBy,
    bool isWithoutOccasional = false,
    Currency? into,
  }) async {
    final (
      :calendar,
      :period,
      :year,
      :all,
      :running,
      :categories,
      :entries,
      :since,
    ) = await _heldOn(
      day,
      today: today,
      backBy: backBy,
    );
    final order = categories.keys.toList();
    final coming = {
      for (final MapEntry(:key, value: limits) in all.entries)
        if (categories.containsKey(key.categoryId) && !running.containsKey(key))
          if (limits.all.where(
                (one) =>
                    one.amount != null &&
                    one.from > _spanOf(key, period, year).first,
              )
              case Iterable(isNotEmpty: true, first: Limit(:final from)))
            key: (key: key, limits: limits, from: from),
    };
    final keys = [...running.keys, ...coming.keys]
      ..sort((a, b) => _inOrder(order, a, b));
    final lines = <BudgetLine>[
      for (final key in keys)
        if (running.containsKey(key))
          (
            key: key,
            limits: running[key]!,
            state: stateOf(
              running[key]!,
              cycle: key.span == LimitSpan.year ? null : calendar,
              period: _spanOf(key, period, year),
              spending: (basis) => spendingOf(
                entries,
                categories: categories[key.categoryId]!,
                currency: key.currency,
                basis: basis,
              ),
              currency: key.currency,
              today: today,
              since: since,
              isWithoutOccasional: isWithoutOccasional,
            )!,
          ),
    ];
    return Budget(
      calendar: calendar,
      period: period,
      lines: lines,
      together: into == null
          ? null
          : await _together(lines, into, period, today),
      coming: [for (final key in keys) ?coming[key]],
      since: [
        for (final limits in all.values) limits.all.first.from,
      ].fold(null, (first, one) => first == null || one < first ? one : first),
      isCycleFree: _isFree(all),
      costliest: all.isEmpty ? await _costliest(today) : const [],
      over: overLimits([
        for (final (:key, limits: _, :state) in lines)
          if (key.span == LimitSpan.period)
            (
              categoryId: key.categoryId,
              groupId: categories.keys
                  .where(
                    (id) =>
                        id != key.categoryId &&
                        categories[id]!.contains(key.categoryId),
                  )
                  .firstOrNull,
              state: state,
            ),
      ]),
    );
  }

  Future<BudgetTogether> _together(
    List<BudgetLine> lines,
    Currency into,
    Period period,
    Day today,
  ) async {
    final mine = [
      for (final line in lines)
        if (line.key.span == LimitSpan.period) line,
    ];
    final others = {
      for (final line in mine)
        if (line.key.currency.code != into.code)
          line.key.currency.code: line.key.currency,
    };
    final last = period.last < today ? period.last : today;
    final declared = await _declared();
    final known = others.isEmpty
        ? const <FxRate>[]
        : await ratesBetween(period.first, last);
    final rates = <String, PlanningRate>{};
    for (final MapEntry(key: code, value: from) in others.entries) {
      if (declared != null &&
          {
            declared.base.code,
            declared.quote.code,
          }.containsAll([code, into.code])) {
        rates[code] = (
          rate: AppliedRate.of(declared, from: from, day: declared.day),
          isDeclared: true,
        );
      } else if (averageRate(
            from: from,
            to: into,
            rates: known,
            first: period.first,
            last: last,
          )
          case final rate?) {
        rates[code] = (rate: rate, isDeclared: false);
      }
    }
    return (
      into: into,
      lines: seenTogether(
        [
          for (final (:key, limits: _, :state) in mine)
            (categoryId: key.categoryId, state: state),
        ],
        into,
        rates: {
          for (final MapEntry(key: code, :value) in rates.entries)
            code: value.rate,
        },
      ),
      rates: rates,
      withoutRate: others.keys.toSet().difference(rates.keys.toSet()),
    );
  }

  /// The rate the user declared. It has no day of its own: that of its row.
  Future<FxRate?> _declared() async => switch (await _budget()) {
    BudgetRow(
      :final planningRate?,
      :final planningRateBase?,
      :final planningRateQuote?,
      :final updatedAt,
    ) =>
      FxRate(
        base: Currency.of(planningRateBase),
        quote: Currency.of(planningRateQuote),
        value: Decimal.parse(planningRate),
        day: Day(updatedAt.year, updatedAt.month, updatedAt.day),
        provider: FxProvider.user,
      ),
    _ => null,
  };

  static Period _spanOf(LineKey key, Period period, Period year) =>
      key.span == LimitSpan.year ? year : period;

  /// The first day whose entries count: where a line that carries begins, and
  /// what says how much is usual.
  static Day _reach(
    Map<LineKey, Limits> lines,
    Periods periods,
    Period period,
    Period year,
    Day today,
  ) {
    var first = period;
    for (var back = 0; back < 3; back++) {
      first = periods.before(first);
    }
    return [
      first.first,
      for (final MapEntry(:key, value: limits) in lines.entries)
        if (key.span == LimitSpan.year) ...[
          year.first,
          Month.of(today).plus(-12).first,
        ] else if (limits.all.any((one) => one.carry != CarryOver.none))
          limits.all.first.from,
    ].reduce((a, b) => a < b ? a : b);
  }

  /// The category of what has none.
  Future<String?> _uncategorised() async {
    final query = select(categoryTable)
      ..where(
        (row) =>
            row.deletedAt.isNull() &
            row.systemKey.equalsValue(SystemCategory.uncategorised),
      );
    return (await query.getSingleOrNull())?.id;
  }

  /// The categories of what is spent, in the user's order, each with itself
  /// and all that is in it. Null is with the one of what has none.
  Future<Map<String, Set<String?>>> _spendingCategories() async {
    final query = select(categoryTable)
      ..where(
        (row) =>
            row.deletedAt.isNull() & row.kind.equalsValue(CategoryKind.expense),
      )
      ..orderBy([
        (row) => OrderingTerm(expression: row.sortOrder),
        (row) => OrderingTerm(expression: row.id),
      ]);
    final rows = await query.get();
    final none = await _uncategorised();
    Set<String?> withNone(Set<String> all) => {
      ...all,
      if (all.contains(none)) null,
    };
    return {
      for (final group in rows.where((row) => row.parentId == null)) ...{
        group.id: withNone({
          group.id,
          for (final row in rows)
            if (row.parentId == group.id) row.id,
        }),
        for (final row in rows)
          if (row.parentId == group.id) row.id: withNone({row.id}),
      },
    };
  }

  Future<List<Cost>> _costliest(Day today) async {
    if (await householdOrNull() == null) return const [];
    final month = Month.of(today);
    final (first, last) = (month.plus(-3).first, month.plus(-1).last);
    final out = await outOfHabits(first, last);
    final entries = [
      for (final one in await entriesBetween(first, last, until: today))
        if (!out.contains(one.id)) one,
    ];
    final used = <String, int>{};
    for (final entry in entries) {
      used.update(entry.currency.code, (n) => n + 1, ifAbsent: () => 1);
    }
    if (used.isEmpty) return const [];
    final code = used.keys.reduce(
      (a, b) => switch (used[b]!.compareTo(used[a]!)) {
        0 => a.compareTo(b) < 0 ? a : b,
        final more => more > 0 ? b : a,
      },
    );
    final currency = Currency.of(code);
    final none = await _uncategorised();
    final all =
        [
            for (final id in (await _spendingCategories()).keys)
              // A group is not told beside what is in it, and what has no
              // category is no advice.
              (
                categoryId: id,
                spent: Money.sum(
                  spendingOf(
                    entries,
                    categories: {if (id != none) id},
                    currency: currency,
                    basis: CountBasis.accountAmount,
                  ).map((one) => one.amount),
                  currency,
                ),
              ),
          ].where((one) => one.spent.minor > 0).toList()
          ..sort((a, b) => b.spent.compareTo(a.spent));
    return all.take(3).toList();
  }

  Future<BudgetRow?> _budget() async {
    final query = select(budgetTable)
      ..where((row) => row.deletedAt.isNull() & row.isActive.equals(true));
    return await query.getSingleOrNull();
  }

  /// Monthly from the 1st, until the user says otherwise, and every change of
  /// it since.
  Future<BudgetCalendar> _calendar() async {
    final budget = await _budget();
    if (budget == null) return BudgetCalendar(const .monthly());
    final query = select(budgetCycleTable)
      ..where((row) => row.budgetId.equals(budget.id) & row.deletedAt.isNull());
    return BudgetCalendar(
      await _cycleOf(budget.period, budget.startDay, budget.incomeSeriesId),
      [
        for (final row in await query.get())
          (
            from: row.effectiveFrom,
            cycle: await _cycleOf(row.period, row.startDay, row.incomeSeriesId),
          ),
      ],
    );
  }

  /// The days of an income are those of its terms, once it is deleted too: the
  /// periods that are over stay what they were.
  Future<BudgetCycle> _cycleOf(
    BudgetPeriod period,
    int startDay,
    String? incomeId,
  ) async => switch (period) {
    .weekly => .weekly(startDay: startDay),
    .monthly => .monthly(startDay: startDay),
    .payCycle when incomeId != null => .payday(
      Paydays(incomeId: incomeId, terms: await termsOfSeries(incomeId)),
    ),
    .payCycle || .custom => throw StateError('No such period: ${period.name}'),
  };

  /// A change of the periods that is to come goes with the paydays of the
  /// income [incomeId], and the limits with it. What was said before it, and
  /// what it made of that, is told as if it had been chosen now.
  Future<void> movePlannedPeriods(String incomeId, Change change) async {
    final moved = (await _calendar()).movedWith(incomeId, today: change.today);
    if (moved == null) return;
    final (:from, :to, :calendar) = moved;
    final kept = await _limitsKept(from);
    final written = {
      for (final MapEntry(:key, value: (:before, :after)) in kept.entries)
        key: (
          before: before,
          after: after.withChangeMoved(from: from, to: to, was: before),
        ),
    };
    for (final MapEntry(:key, :value) in (await _limits()).entries) {
      if (key.span != LimitSpan.period) continue;
      final was = switch (kept[key]) {
        (:final before, :final after) when after.isSameAs(value) => before,
        _ => null,
      };
      await _writeLimits(
        key,
        value.withChangeMoved(from: from, to: to, was: was),
        change,
      );
    }
    await _writeChanges(calendar.changes, written, change);
  }

  /// Makes the rows of the budget say just these [changes] of its periods. The
  /// one to come is written with what it made of the [lines].
  Future<void> _writeChanges(
    List<CycleChange> changes,
    LimitsKept lines,
    Change change,
  ) async {
    final budget = await _budgetId(change);
    final query = select(budgetCycleTable)
      ..where((row) => row.budgetId.equals(budget));
    // A deleted one still holds its day: it is the one that comes back.
    final held = {for (final row in await query.get()) row.effectiveFrom: row};
    final wanted = {for (final one in changes) one.from: one.cycle};
    for (final day in {...held.keys, ...wanted.keys}) {
      final (row, cycle) = (held[day], wanted[day]);
      if (cycle == null) {
        if (row!.deletedAt != null) continue;
        await _changeCycle(
          row.id,
          BudgetCycleTableCompanion(
            deletedAt: Value(change.at),
            updatedAt: Value(change.at),
          ),
        );
        continue;
      }
      final values = BudgetCycleTableCompanion(
        period: Value(_periodOf(cycle)),
        startDay: Value(cycle.startDay),
        incomeSeriesId: Value(cycle.paydays?.incomeId),
        limits: Value(writeLimitsKept(lines)),
        updatedAt: Value(change.at),
        deletedAt: const Value(null),
      );
      if (row == null) {
        await into(budgetCycleTable).insert(
          values.copyWith(
            householdId: Value(await household()),
            id: Value(change.newId()),
            createdAt: Value(change.at),
            budgetId: Value(budget),
            effectiveFrom: Value(day),
          ),
        );
      } else if (day > change.today) {
        await _changeCycle(row.id, values);
      }
    }
  }

  Future<void> _changeCycle(String id, BudgetCycleTableCompanion values) =>
      (update(
        budgetCycleTable,
      )..where((row) => row.id.equals(id))).write(values);

  /// The one budget, made when it is first needed.
  Future<String> _budgetId(Change change) async {
    if (await _budget() case final budget?) return budget.id;
    final id = change.newId();
    await into(budgetTable).insert(
      BudgetRow(
        householdId: await household(),
        id: id,
        createdAt: change.at,
        updatedAt: change.at,
        name: '',
        mode: .limits,
        period: .monthly,
        startDay: 1,
        isActive: true,
      ),
    );
    return id;
  }

  /// The rows of every line.
  Future<Map<LineKey, Limits>> _limits() async {
    final budget = await _budget();
    if (budget == null) return const {};
    final query = select(budgetLineTable)
      ..where((row) => row.budgetId.equals(budget.id) & row.deletedAt.isNull());
    final lines = <LineKey, List<Limit>>{};
    for (final row in await query.get()) {
      (lines[_keyOf(row)] ??= []).add(_limitOf(row));
    }
    return {
      for (final MapEntry(:key, :value) in lines.entries) key: Limits(value),
    };
  }

  static LineKey _keyOf(BudgetLineRow row) => (
    categoryId: row.categoryId,
    currency: Currency.of(row.currency),
    span: row.span,
  );

  static Limit _limitOf(BudgetLineRow row) => (
    from: row.effectiveFrom,
    amount: switch (row.limitMinor) {
      final minor? => Money(minor, Currency.of(row.currency)),
      null => null,
    },
    basis: row.countBasis,
    carry: row.rolloverPolicy,
  );

  /// What the change that begins on the day [from] knows of the lines. Nothing
  /// without one.
  Future<LimitsKept> _limitsKept(Day? from) async {
    final budget = await _budget();
    if (budget == null || from == null) return const {};
    final query = select(budgetCycleTable)
      ..where(
        (row) =>
            row.budgetId.equals(budget.id) &
            row.effectiveFrom.equalsValue(from),
      );
    return readLimitsKept((await query.getSingle()).limits);
  }

  /// Makes the rows of a line say just these [limits]. A line that never has an
  /// amount is gone.
  Future<void> _writeLimits(LineKey key, Limits limits, Change change) async {
    final budget = await _budgetId(change);
    final query = select(budgetLineTable)
      ..where(
        (row) =>
            row.budgetId.equals(budget) &
            row.categoryId.equals(key.categoryId) &
            row.currency.equals(key.currency.code) &
            row.span.equalsValue(key.span),
      );
    // A deleted one still holds its day: it is the one that comes back.
    final held = {for (final row in await query.get()) row.effectiveFrom: row};
    final wanted = {
      if (limits.all.any((one) => one.amount != null))
        for (final one in limits.all) one.from: one,
    };
    for (final day in {...held.keys, ...wanted.keys}) {
      final (row, limit) = (held[day], wanted[day]);
      if (limit == null) {
        if (row!.deletedAt != null) continue;
        await _changeLine(
          row.id,
          BudgetLineTableCompanion(
            deletedAt: Value(change.at),
            updatedAt: Value(change.at),
          ),
        );
        continue;
      }
      final values = BudgetLineTableCompanion(
        limitMinor: Value(limit.amount?.minor),
        countBasis: Value(limit.basis),
        rolloverPolicy: Value(limit.carry),
        origin: const Value(LimitOrigin.user),
        updatedAt: Value(change.at),
        deletedAt: const Value(null),
      );
      if (row == null) {
        await into(budgetLineTable).insert(
          values.copyWith(
            householdId: Value(await household()),
            id: Value(change.newId()),
            createdAt: Value(change.at),
            budgetId: Value(budget),
            categoryId: Value(key.categoryId),
            currency: Value(key.currency.code),
            span: Value(key.span),
            effectiveFrom: Value(day),
          ),
        );
      } else if (row.deletedAt != null ||
          row.limitMinor != limit.amount?.minor ||
          row.countBasis != limit.basis ||
          row.rolloverPolicy != limit.carry) {
        await _changeLine(row.id, values);
      }
    }
  }

  Future<void> _changeLine(String id, BudgetLineTableCompanion values) =>
      (update(
        budgetLineTable,
      )..where((row) => row.id.equals(id))).write(values);

  /// Whether the category [id] is one of the [group].
  Future<bool> isInside(String id, String group) async =>
      (await (select(
        categoryTable,
      )..where((row) => row.id.equals(id))).getSingle()).parentId ==
      group;

  /// Two categories become one. Where both have a limit, [chosen] says what
  /// holds from the running period on; in the periods before it is the sum
  /// (`LED-003`). The limit of a group counted its category already: that of
  /// the category ends with it. What is spent still stands in each of the two.
  Future<void> moveLimits({
    required String from,
    required String into,
    required Change change,
    required Map<LineKey, JoinedLimit> chosen,
  }) async {
    for (final MapEntry(:key, value: choice) in chosen.entries) {
      if (choice case OtherLimit(:final amount)
          when amount.minor <= 0 || amount.currency.code != key.currency.code) {
        throw ArgumentError.value(amount, 'chosen');
      }
    }
    final (all, calendar) = (await _limits(), await _calendar());
    final isInside = await this.isInside(from, into);
    for (final kept in {
      for (final key in all.keys)
        if (key.categoryId == from || key.categoryId == into && !isInside)
          key.of(into),
    }) {
      final key = kept.of(from);
      final goes = all[key] ?? Limits(const []);
      if (!isInside) {
        final stays = all[kept] ?? Limits(const []);
        final running = _runningFrom(key.span, calendar, change.today);
        final choice = chosen[kept];
        final clash = stays.clashWith(goes, from: running);
        if (choice == null && clash != null) {
          throw const BudgetRefused(BudgetProblem.noAnswer);
        }
        final joined = stays.joinedWith(
          goes,
          from: running,
          choice: choice ?? const SumOfLimits(),
          asOn: clash == null || key.span == LimitSpan.year
              ? null
              : (amount, day) => inProportion(
                  amount,
                  from: calendar.on(clash.from),
                  to: calendar.on(day),
                ),
        );
        await _writeLimits(
          kept,
          key.span == LimitSpan.year ||
                  await _carriesOn(
                    joined,
                    (key: kept, limits: stays),
                    (key: key, limits: goes),
                    periods: calendar,
                    running: running,
                  )
              ? joined
              : joined.startingAgain(
                  running,
                  next: calendar.after(calendar.holding(running)).first,
                ),
          change,
        );
      }
      if (all.containsKey(key)) {
        await _writeLimits(key, Limits(const []), change);
      }
    }
  }

  /// Whether what two lines left until the [running] period is what the
  /// [joined] one would have left. It is not when something was spent on one of
  /// them that had no limit then, or when the two did not count and carry the
  /// same way.
  Future<bool> _carriesOn(
    Limits joined,
    ({LineKey key, Limits limits}) one,
    ({LineKey key, Limits limits}) two, {
    required Periods periods,
    required Day running,
  }) async {
    if (joined.all.isEmpty || joined.carryInto(running) == CarryOver.none) {
      return true;
    }
    final categories = await _spendingCategories();
    final entries = await entriesBetween(
      joined.all.first.from,
      running.addDays(-1),
      until: running.addDays(-1),
    );
    bool isSpentOn(({LineKey key, Limits limits}) line, Period period) =>
        CountBasis.values.any(
          (basis) => spendingOf(
            entries,
            categories: categories[line.key.categoryId] ?? const {},
            currency: line.key.currency,
            basis: basis,
          ).any((spent) => period.holds(spent.day)),
        );
    var isTrue = true;
    for (
      var period = periods.holding(joined.all.first.from);
      period.first < running;
      period = periods.after(period)
    ) {
      final day = period.first;
      if (joined.carryInto(day) == CarryOver.none) isTrue = true;
      isTrue =
          isTrue &&
          switch ((one.limits.on(day), two.limits.on(day))) {
            (Limit(amount: _?) && final a, Limit(amount: _?) && final b) =>
              (a.basis, a.carry) == (b.basis, b.carry),
            (Limit(amount: _?), _) => !isSpentOn(two, period),
            (_, Limit(amount: _?)) => !isSpentOn(one, period),
            _ => true,
          };
      if (joined.on(day)?.amount == null) isTrue = true;
    }
    return isTrue;
  }
}
