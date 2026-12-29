import 'package:drift/drift.dart' hide Limit;
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/month_repository.dart';

/// One category, or a group with all that is in it, in one currency, for each
/// period or for the year (`BUD-001`, `BUD-008`).
typedef LineKey = ({String categoryId, Currency currency, LimitSpan span});

/// A line that has a limit in the period that is looked at.
typedef BudgetLine = ({LineKey key, Limits limits, LineState state});

/// A line without a limit yet: its first one comes on a later day.
typedef ComingLine = ({LineKey key, Limits limits, Day from});

/// What a category cost in the months before, for who has no limit yet.
typedef Cost = ({String categoryId, Money spent});

/// The budget in one of its periods.
final class Budget {
  const new({
    required this.cycle,
    required this.period,
    required this.lines,
    required this.coming,
    required this.since,
    required this.isCycleFree,
    required this.costliest,
  });

  final BudgetCycle cycle;
  final Period period;

  /// In the order of the categories, and of the codes of the currencies. The
  /// one of the period comes before the one of the year.
  final List<BudgetLine> lines;

  /// Those that begin after this period, in the same order.
  final List<ComingLine> coming;

  /// The first day that has a limit. Null when there is none at all.
  final Day? since;

  /// Whether the periods can still be chosen: no line rests on them.
  final bool isCycleFree;

  /// When there is no line: the three categories that cost the most in the
  /// last three whole months, in the currency that was used the most.
  final List<Cost> costliest;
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
}

final class BudgetRefused implements Exception {
  const new(this.problem);

  final BudgetProblem problem;

  @override
  String toString() => 'BudgetRefused: ${problem.name}';
}

/// The limits, and where each one stands (`ENG-011`).
final class BudgetRepository {
  const new(this._db);

  final StoreDatabase _db;

  /// The period that holds the day [on], again after each change. Nothing after
  /// [today] counts.
  Stream<Budget> watch({
    required Day on,
    required Day today,
    bool isWithoutOccasional = false,
  }) => _db.watching(
    {
      ...EntryRepository(_db).readTables,
      _db.categoryTable,
      _db.budgetTable,
      _db.budgetLineTable,
    },
    () => _db.budgetOn(
      on,
      today: today,
      isWithoutOccasional: isWithoutOccasional,
    ),
  );

  /// Every limit of a line through time. Empty for one that is not there.
  Future<Limits> limitsOf(LineKey key) => _db.transaction(
    () async => (await _db._limits())[key] ?? Limits(const []),
  );

  /// Gives a line this [amount] from the period or the year that begins on the
  /// day [from]: the running one, or a later one. What is carried changes with
  /// the next period (`BUD-004`), unless the line is new.
  Future<void> save(
    LineKey key, {
    required Money amount,
    required Day from,
    required Change change,
    CountBasis basis = CountBasis.accountAmount,
    CarryOver carry = CarryOver.none,
  }) => _db.transaction(() async {
    if (amount.minor <= 0 || amount.currency.code != key.currency.code) {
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
    final running = await _runningOn(key.span, from, change);
    final before = await limitsOf(key);
    var limits = before.withAmount(amount, basis: basis, from: from);
    if (key.span == LimitSpan.period && limits.all.last.carry != carry) {
      final next = running.last.addDays(1);
      final isNew = before.on(from)?.amount == null;
      limits = limits.withCarry(
        carry,
        from: isNew || next < from ? from : next,
      );
    }
    await _db._writeLimits(key, limits, change);
  });

  /// Takes the limit of a line away from the period or the year that begins on
  /// the day [from]. The ones before keep theirs.
  Future<void> end(LineKey key, {required Day from, required Change change}) =>
      _db.transaction(() async {
        await _runningOn(key.span, from, change);
        final before = await limitsOf(key);
        if (before.all.isEmpty) return;
        await _db._writeLimits(
          key,
          before.withAmount(
            null,
            basis: before.on(from)?.basis ?? CountBasis.accountAmount,
            from: from,
          ),
          change,
        );
      });

  /// Chooses the periods, as long as no line rests on them.
  Future<void> chooseCycle(BudgetCycle cycle, Change change) =>
      _db.transaction(() async {
        if ((await _db._limits()).isNotEmpty) {
          throw const BudgetRefused(BudgetProblem.hasLines);
        }
        final id = await _db._budgetId(change);
        await (_db.update(
          _db.budgetTable,
        )..where((row) => row.id.equals(id))).write(
          BudgetTableCompanion(
            period: Value(cycle.isWeekly ? .weekly : .monthly),
            startDay: Value(cycle.startDay),
            updatedAt: Value(change.at),
          ),
        );
      });

  /// The period or the year that runs, once [from] is known to begin it or a
  /// later one.
  Future<Period> _runningOn(LimitSpan span, Day from, Change change) async {
    final cycle = await _db._cycle();
    Period holding(Day day) => switch (span) {
      LimitSpan.period => cycle.holding(day),
      LimitSpan.year => Period.year(day.year),
    };
    if (holding(from).first != from) {
      throw const BudgetRefused(BudgetProblem.notAFirstDay);
    }
    final running = holding(change.today);
    if (from < running.first) {
      throw const BudgetRefused(BudgetProblem.isPast);
    }
    return running;
  }
}

extension BudgetsRead on StoreDatabase {
  Future<Budget> budgetOn(
    Day day, {
    required Day today,
    bool isWithoutOccasional = false,
  }) async {
    final cycle = await _cycle();
    final period = cycle.holding(day);
    final all = await _limits();
    final categories = await _spendingCategories();
    // The year that runs, or the one in which a period that is over ended.
    final year = Period.year((period.last < today ? period.last : today).year);
    final since = await firstDay();
    final running = {
      for (final MapEntry(:key, value: limits) in all.entries)
        if (categories.containsKey(key.categoryId) &&
            limits.on(_spanOf(key, period, year).first)?.amount != null)
          key: limits,
    };
    final entries = running.isEmpty || since == null
        ? const <MonthEntry>[]
        : await entriesBetween(
            _reach(running, cycle, period, year, today),
            today,
            until: today,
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
      ..sort(
        (a, b) => switch (order
            .indexOf(a.categoryId)
            .compareTo(order.indexOf(b.categoryId))) {
          0 => switch (a.currency.code.compareTo(b.currency.code)) {
            0 => a.span.index.compareTo(b.span.index),
            final other => other,
          },
          final other => other,
        },
      );
    return Budget(
      cycle: cycle,
      period: period,
      lines: [
        for (final key in keys)
          if (running.containsKey(key))
            (
              key: key,
              limits: running[key]!,
              state: stateOf(
                running[key]!,
                cycle: key.span == LimitSpan.year ? null : cycle,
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
      ],
      coming: [for (final key in keys) ?coming[key]],
      since: [
        for (final limits in all.values) limits.all.first.from,
      ].fold(null, (first, one) => first == null || one < first ? one : first),
      isCycleFree: all.isEmpty,
      costliest: all.isEmpty ? await _costliest(today) : const [],
    );
  }

  static Period _spanOf(LineKey key, Period period, Period year) =>
      key.span == LimitSpan.year ? year : period;

  /// The first day whose entries count: where a line that carries begins, and
  /// what says how much is usual.
  static Day _reach(
    Map<LineKey, Limits> lines,
    BudgetCycle cycle,
    Period period,
    Period year,
    Day today,
  ) {
    var first = period;
    for (var back = 0; back < 3; back++) {
      first = cycle.before(first);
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

  /// The categories of what is spent, in the user's order, each with itself
  /// and all that is in it.
  Future<Map<String, Set<String>>> _spendingCategories() async {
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
    return {
      for (final group in rows.where((row) => row.parentId == null)) ...{
        group.id: {
          group.id,
          for (final row in rows)
            if (row.parentId == group.id) row.id,
        },
        for (final row in rows)
          if (row.parentId == group.id) row.id: {row.id},
      },
    };
  }

  Future<List<Cost>> _costliest(Day today) async {
    if (await householdOrNull() == null) return const [];
    final month = Month.of(today);
    final entries = await entriesBetween(
      month.plus(-3).first,
      month.plus(-1).last,
      until: today,
    );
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
    final all =
        [
            for (final MapEntry(key: id, value: inside)
                in (await _spendingCategories()).entries)
              // A group is not told beside what is in it.
              (
                categoryId: id,
                spent: Money.sum(
                  spendingOf(
                    entries,
                    categories: {id}.intersection(inside),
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

  /// Monthly from the 1st, until the user says otherwise.
  Future<BudgetCycle> _cycle() async => switch (await _budget()) {
    BudgetRow(period: .weekly, :final startDay) => .weekly(startDay: startDay),
    BudgetRow(period: .monthly, :final startDay) => .monthly(
      startDay: startDay,
    ),
    null => const .monthly(),
    BudgetRow(:final period) => throw StateError('No such period: $period'),
  };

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
      final currency = Currency.of(row.currency);
      (lines[(
                categoryId: row.categoryId,
                currency: currency,
                span: row.span,
              )] ??=
              [])
          .add((
            from: row.effectiveFrom,
            amount: switch (row.limitMinor) {
              final minor? => Money(minor, currency),
              null => null,
            },
            basis: row.countBasis,
            carry: row.rolloverPolicy,
          ));
    }
    return {
      for (final MapEntry(:key, :value) in lines.entries) key: Limits(value),
    };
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

  /// Two categories become one: where both have a limit, the one of the
  /// category that stays holds (`LED-003`).
  Future<void> moveLimits({
    required String from,
    required String into,
    required Change change,
  }) async {
    final all = await _limits();
    for (final MapEntry(:key, value: limits) in all.entries) {
      if (key.categoryId != from) continue;
      final (:categoryId, :currency, :span) = key;
      final kept = (categoryId: into, currency: currency, span: span);
      await _writeLimits(
        kept,
        (all[kept] ?? Limits(const [])).over(limits),
        change,
      );
      await _writeLimits(key, Limits(const []), change);
    }
  }
}
