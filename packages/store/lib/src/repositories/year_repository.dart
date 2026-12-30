import 'package:drift/drift.dart';
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/budget_repository.dart';
import 'package:store/src/repositories/foresight_repository.dart';
import 'package:store/src/repositories/month_repository.dart';
import 'package:store/src/repositories/rate_repository.dart';
import 'package:store/src/repositories/running_limits.dart';
import 'package:store/src/repositories/series_repository.dart';
import 'package:store/src/repositories/setting_repository.dart';
import 'package:store/src/repositories/usual_rows.dart';

/// What the year may end with, in one currency.
typedef YearAhead = ({
  Currency currency,
  YearEnd end,

  /// The day from which the result of the year counts: 1 January, or the first
  /// entry of the ledger when it came later.
  Day since,

  /// The occasional expenses that are in this result.
  Money occasional,

  /// How many entries of the year have no known amount, and are in no figure:
  /// until today, and in the days to come.
  int unknown,
  int unknownLater,
});

/// The end of the year (`FOR-007`). Worked out from the rows at each read, and
/// never kept.
final class YearRepository {
  const new(this._db);

  final StoreDatabase _db;

  SeriesRepository get _series => SeriesRepository(_db);

  /// One for each currency that has entries in the last twelve months, in the
  /// order of the codes, now and after each change.
  Stream<List<YearAhead>> watch(Day today) => _db.watching({
    ...ForesightRepository(_db).readTables,
    _db.categoryTable,
    _db.budgetTable,
    _db.budgetLineTable,
    _db.budgetCycleTable,
  }, () => on(today));

  /// The same, once.
  Future<List<YearAhead>> on(Day today) async {
    final household = await _db.householdOrNull();
    final since = await _db.firstDay();
    if (household == null || since == null) return const [];
    final running = Month.of(today);
    final january = Month(today.year, 1);
    final december = Month(today.year, 12);
    final past = running.plus(-12);
    final months = await _db.monthsBetween(
      past < january ? past : january,
      running,
      today,
    );
    // What is paid back later lowers the month of the purchase.
    final whole = await _db.monthsBetween(january, december, december.last);
    final currencies = {
      for (final one in months.results.values) one.currency.code: one.currency,
    };
    if (currencies.isEmpty) return const [];

    final accounts = await AccountRepository(_db).balancesOn(today);
    final all = await _series.all(today, until: december.last);
    final rates = await _db.ratesOn(today);
    // What goes from an account to another is no result.
    final flows = pocketFlows(
      [
        for (final one in all)
          if (!one.isAccountClosed)
            (
              id: one.id,
              dates: [
                for (final date in one.dates)
                  if (date.terms.toAccountId == null) date,
              ],
              isSure: one.facts.isCountedOn,
            ),
      ],
      codeOf: (id) => accounts
          .where((one) => one.account.id == id)
          .firstOrNull
          ?.balance
          .currency
          .code,
      convert: (price, code) =>
          switch (convert(price, Currency.of(code), rates: rates, day: today)) {
            Converted(:final money) => money,
            Unconverted() => null,
          },
    );

    final week = await _db.usualRowsOn(household, today, all, accounts);
    final settings = SettingRepository(_db);
    final isWithoutOccasional =
        await settings.read(.budgetsOccasionalOut) == 'yes';
    final budget = await _db.budgetOn(
      today,
      today: today,
      isWithoutOccasional: isWithoutOccasional,
    );
    final groups = await _groups();
    final dated = await _db.entriesBetween(
      today.addDays(1),
      december.last,
      until: december.last,
    );

    final comesBack = await _comingBack(
      budget.lines,
      calendar: budget.calendar,
      today: today,
      isAny: dated.any((one) => one.day <= today),
    );

    return [
      for (final code in currencies.keys.toList()..sort())
        if (currencies[code]! case final currency)
          _ahead(
            currency,
            today: today,
            since: since < january.first ? january.first : since,
            results: [
              for (var month = january; !(running < month); month = month.next)
                ?months.results[(month, code)],
            ],
            whole: [
              for (var month = january; !(december < month); month = month.next)
                ?whole.results[(month, code)],
            ],
            wholeMonths: months.results.keys
                .where(
                  (one) =>
                      one.$2 == code &&
                      one.$1 < running &&
                      !(one.$1.first < since),
                )
                .length,
            flows: flows[code] ?? const [],
            week: week,
            lines: [
              for (final line in budget.lines)
                if (line.key.currency.code == code) line,
            ],
            calendar: budget.calendar,
            comesBack: comesBack,
            isWithoutOccasional: isWithoutOccasional,
            groups: groups,
            categoryOf: {
              for (final one in all)
                one.id: one.facts.categoryId ?? groups.none,
            },
            dated: [
              for (final one in costsOf(dated, currency: currency))
                if (!isWithoutOccasional || !one.isOccasional) one,
            ],
          ),
    ];
  }

  static YearAhead _ahead(
    Currency currency, {
    required Day today,
    required Day since,
    required List<MonthResult> results,
    required List<MonthResult> whole,
    required int wholeMonths,
    required List<PocketFlow> flows,
    required UsualRows week,
    required List<BudgetLine> lines,
    required Periods calendar,
    required Map<LineKey, _ComesBack> comesBack,
    required bool isWithoutOccasional,
    required _Groups groups,
    required Map<String, String?> categoryOf,
    required List<({String? categoryId, Money cost, bool isOccasional})> dated,
  }) {
    Money sum(Iterable<Money> all) => Money.sum(all, currency);
    final (:categories, :parents, :none) = groups;
    bool isIn(String id, String limited) =>
        id == limited || parents[id] == limited;
    // What comes back for a purchase of a limit can be spent again in it.
    Money back(LineKey key) {
      final read = comesBack[key];
      if (read == null) return sum(const []);
      Money cost(List<MonthEntry> entries) => sum([
        for (final one in costsOf(entries, currency: currency))
          if (!isWithoutOccasional || !one.isOccasional)
            if (one.categoryId ?? none case final id?
                when isIn(id, key.categoryId))
              one.cost,
      ]);
      return cost(read.today) - cost(read.later);
    }

    final allowed = [
      for (final line in lines)
        // One that counts prices says nothing of what leaves these accounts.
        if (line.limits.on(line.state.period.first)?.basis ==
            CountBasis.accountAmount)
          if (limitAhead(
                line.limits,
                periods: line.key.span == LimitSpan.period ? calendar : null,
                period: line.state.period,
                remaining: line.state.remaining + back(line.key),
                today: today,
              )
              case final amount?)
            groups.put(line.key.categoryId, amount),
    ];
    final limited = {
      for (final one in allowed)
        for (final id in categories)
          if (isIn(id, one.categoryId)) ...{
            id,
            // What has no category is with the one that says so.
            if (id == none) null,
          },
    };
    final result = sum(results.map((one) => one.all.difference));
    final unknown = results.fold(0, (n, one) => n + one.unknown);
    return (
      currency: currency,
      since: since,
      occasional: sum(results.map((one) => one.occasional)),
      unknown: unknown,
      unknownLater: whole.fold(0, (n, one) => n + one.unknown) - unknown,
      end: .of(
        result: result,
        recorded: sum(whole.map((one) => one.all.difference)) - result,
        wholeMonths: wholeMonths,
        flows: flows,
        week: week.of(currency),
        today: today,
        limits: switch (week.of(currency, without: limited, enough: 0)) {
          final UsualWeek others when allowed.isNotEmpty => (
            all: allowed,
            bills: [
              for (final one in flows)
                if ((one.kind, one.amount) case (.out, final amount?))
                  if (one.day <= Period.year(today.year).last)
                    ?groups.of(categoryOf[one.seriesId], amount),
            ],
            recorded: [
              for (final one in dated)
                ?groups.of(one.categoryId ?? none, one.cost),
            ],
            others: others,
          ),
          _ => null,
        },
      ),
    );
  }

  /// The purchases of each limit until [today], with what came back of them by
  /// today, and with what is written down to come back. What comes once the
  /// period of a limit is over is not spent in it, unless what is left is
  /// carried.
  Future<Map<LineKey, _ComesBack>> _comingBack(
    List<BudgetLine> lines, {
    required Periods calendar,
    required Day today,
    required bool isAny,
  }) async {
    if (!isAny || lines.isEmpty) return const {};
    final year = Period.year(today.year);
    final first = [for (final line in lines) line.state.carriedFrom]
        .reduce((least, one) => one < least ? one : least);
    final read = <Day, List<MonthEntry>>{};
    Future<List<MonthEntry>> until(Day day, Day from) async => [
      for (final one in read[day] ??= await _db.entriesBetween(
        first,
        today,
        until: day,
      ))
        if (one.day >= from) one,
    ];
    return {
      for (final (:key, :limits, :state) in lines)
        key: (
          today: await until(today, state.carriedFrom),
          later: await until(
            key.span == LimitSpan.year ||
                    year.last < state.period.last ||
                    limits.carryInto(calendar.after(state.period).first) !=
                        CarryOver.none
                ? year.last
                : state.period.last,
            state.carriedFrom,
          ),
        ),
    };
  }

  Future<_Groups> _groups() async {
    final rows =
        await (_db.select(_db.categoryTable)..where(
              (row) =>
                  row.deletedAt.isNull() &
                  row.kind.equalsValue(CategoryKind.expense),
            ))
            .get();
    return (
      categories: {for (final row in rows) row.id},
      parents: {for (final row in rows) row.id: row.parentId},
      none: rows
          .where((row) => row.systemKey == SystemCategory.uncategorised)
          .firstOrNull
          ?.id,
    );
  }
}

typedef _ComesBack = ({List<MonthEntry> today, List<MonthEntry> later});

/// The categories of what is spent, the group of each, and the one of what has
/// no category.
typedef _Groups = ({
  Set<String> categories,
  Map<String, String?> parents,
  String? none,
});

extension on _Groups {
  OfCategory put(String categoryId, Money amount) =>
      (categoryId: categoryId, groupId: parents[categoryId], amount: amount);

  OfCategory? of(String? categoryId, Money amount) =>
      categoryId == null ? null : put(categoryId, amount);
}
