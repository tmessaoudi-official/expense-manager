import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/habits.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/rate_repository.dart';
import 'package:store/src/repositories/repayment_repository.dart';
import 'package:store/src/repositories/series_repository.dart';

/// What was read of some months.
final class Months {
  const new({this.results = const {}, this.recorded = const {}, this.since});

  /// By month and code of currency.
  final Map<(Month, String), MonthResult> results;

  /// The months that have an entry. A transfer inside one currency is one, and
  /// is in no figure.
  final Set<Month> recorded;

  /// The month of the oldest entry of all, these months or not. Null in an
  /// empty ledger.
  final Month? since;

  /// The results of one [month], in the order of the codes.
  List<MonthResult> of(Month month) => [
    for (final MapEntry(key: (one, _), :value) in results.entries)
      if (one == month) value,
  ]..sort((a, b) => a.currency.code.compareTo(b.currency.code));
}

/// What came in and what went out, month by month (`ENG-029`).
final class MonthRepository {
  const new(this._db);

  final StoreDatabase _db;

  /// The months from the [first] to the [last], again after each change. A
  /// month without an entry has no result. Nothing after [until] counts: it is
  /// today, in the month that runs.
  Stream<Months> watch({
    required Month first,
    required Month last,
    required Day until,
  }) => _db.watching({
    ...EntryRepository(_db).readTables,
    _db.categoryTable,
  }, () => _db.monthsBetween(first, last, until));

  /// The days of a [month], what is planned [today] and after it too
  /// (`ENG-037`), again after each change.
  Stream<MonthDays> watchDays(Month month, {required Day today}) =>
      _db.watching({
        ...EntryRepository(_db).readTables,
        ...SeriesRepository(_db).readTables,
        _db.categoryTable,
        _db.fxRateTable,
        _db.settingTable,
      }, () => _db.daysOf(month, today));
}

/// What an event holds: its expenses, by their identifiers, and the entries of
/// those and of what was taken for them.
typedef EventEntries = ({List<MonthEntry> entries, Set<String> expenses});

/// Every figure of a month, and every list that one opens, is read here.
extension MonthsRead on StoreDatabase {
  Future<Months> monthsBetween(Month first, Month last, Day until) async {
    final household = await householdOrNull();
    if (household == null) return const Months();
    final end = last.last < until ? last.last : until;
    final range = [
      Variable(household),
      Variable('${first.first}'),
      Variable('$end'),
    ];
    return Months(
      results: monthResults(
        await entriesBetween(first.first, end, until: until),
        await _moves(range),
        from: first.first,
        until: end,
        corrections: await _corrections(range),
      ),
      recorded: await _recorded(range),
      since: switch (await firstDay()) {
        final day? => Month.of(day),
        null => null,
      },
    );
  }

  Future<MonthDays> daysOf(Month month, Day today) async {
    final (first, last) = (month.first, month.last);
    final household = await householdOrNull();
    final hasPast = household != null && first <= today;
    final hasFuture = household != null && last > today;
    final tomorrow = today.addDays(1);
    final recorded = hasPast
        ? await entriesBetween(first, last < today ? last : today, until: today)
        : const <MonthEntry>[];
    // What is dated is told with all that comes back for it, however late.
    final dated = hasFuture
        ? await entriesBetween(
            first < tomorrow ? tomorrow : first,
            last,
            until: _end,
          )
        : const <MonthEntry>[];
    final known = {for (final one in recorded) one.id};
    final older = [
      for (final one in dated)
        if (one.day <= today && !known.contains(one.id)) one.id,
    ];
    return MonthDays.of(
      recorded: [
        ...recorded,
        if (older.isNotEmpty) ...await _asOf(today, older),
      ],
      dated: dated,
      moved: household == null
          ? const {}
          : await _movedOn([
              Variable(household),
              Variable('$first'),
              Variable('$last'),
            ]),
      planned: hasFuture || month == Month.of(today)
          ? await _plannedOn(today)
          : const {},
      today: today,
      from: first,
      until: last,
    );
  }

  /// No entry is dated after it.
  static final Day _end = Day(9999, 12, 31);

  /// The purchases [ids], with what came back for them until [today].
  Future<List<MonthEntry>> _asOf(Day today, List<String> ids) async => [
    for (final MapEntry(key: id, value: back) in (await paidBack(
      'p.id IN (SELECT value FROM json_each(?))',
      [Variable(jsonEncode(ids))],
      until: today,
    )).entries)
      _onlyBack(id, back),
  ];

  /// The days when money moved between two accounts, came back, was lent or
  /// borrowed, or only corrected.
  Future<Set<Day>> _movedOn(List<Variable> range) async => {
    for (final row in await customSelect(
      'SELECT DISTINCT t.date FROM "transaction" t '
      'WHERE t.deleted_at IS NULL AND ${_within('t')} '
      'AND (t.transfer_peer_id IS NOT NULL OR ${isAside('t')} '
      'OR (${isIncoming('t')} '
      'AND EXISTS (SELECT 1 FROM "transaction" p '
      'WHERE p.id = t.repays_transaction_id AND ${isOutgoing('p')})))',
      variables: range,
    ).get())
      Day.parse(row.read<String>('date')),
  };

  /// The dates of every account, on budget or not. What the user dated after
  /// today is an entry already.
  Future<Map<String, List<PocketFlow>>> _plannedOn(Day today) async {
    final codes = {
      for (final one in await AccountRepository(this).balancesOn(today))
        one.account.id: one.balance.currency.code,
    };
    final all = await SeriesRepository(this).all(today);
    final rates = await ratesOn(today);
    return pocketFlows(
      today: today,
      [
        for (final one in all)
          if (!one.isAccountClosed)
            (id: one.id, dates: one.dates, isSure: one.facts.isCountedOn),
      ],
      codeOf: (id) => codes[id],
      convert: (price, code) =>
          switch (convert(price, Currency.of(code), rates: rates, day: today)) {
            Converted(:final money) => money,
            Unconverted() => null,
          },
      estimated: all.estimated,
      late: all.late,
      isEachMove: true,
    );
  }

  /// The entries behind one figure.
  Future<Set<String>> behind(MonthFigure figure) async {
    final month = figure.month;
    final read = await monthsBetween(month, month, figure.until);
    return read.results[(month, figure.currency.code)]?.behind(figure) ??
        const {};
  }

  Future<Set<Month>> _recorded(List<Variable> range) async => {
    for (final row in await customSelect(
      'SELECT DISTINCT substr(t.date, 1, 7) AS month FROM "transaction" t '
      'WHERE t.deleted_at IS NULL AND ${_within('t')} '
      'AND NOT ${isLoan('t')}',
      variables: range,
    ).get())
      Month.of(Day.parse('${row.read<String>('month')}-01')),
  };

  /// The day of the oldest entry. Null in an empty ledger. Money lent says
  /// nothing of it: that may be written long after, and alone. Nor does a
  /// balance that was corrected.
  /// The same with [isOfHabit], of those that say how the user lives.
  Future<Day?> firstDay({bool isOfHabit = false}) async {
    final row = await customSelect(
      'SELECT min(t.date) AS day FROM "transaction" t '
      'WHERE t.household_id = ? AND t.deleted_at IS NULL '
      'AND NOT ${isAside('t')}'
      '${isOfHabit ? ' AND ${isOfHabits('t')}' : ''}',
      variables: [Variable(await householdOrNull())],
    ).getSingle();
    return switch (row.read<String?>('day')) {
      final day? => Day.parse(day),
      null => null,
    };
  }

  static String _within(String row) =>
      '$row.household_id = ? AND $row.date BETWEEN ? AND ?';

  /// Every payment from the [first] day to the [last], and each older one that
  /// a payment of these days repays. A repayment is told with its purchase, and
  /// not at all after [until]. What was lent or borrowed is not told, nor what
  /// only corrected a balance.
  Future<List<MonthEntry>> entriesBetween(
    Day first,
    Day last, {
    required Day until,
  }) async {
    final range = [
      Variable(await household()),
      Variable('$first'),
      Variable('$last'),
    ];
    return await _entriesOf(
      _within('t'),
      range,
      repaid:
          'p.id IN (SELECT r.repays_transaction_id FROM "transaction" r '
          'WHERE r.repays_transaction_id IS NOT NULL AND ${isIncoming('r')} '
          'AND ${_within('r')} '
          'UNION SELECT p.id FROM "transaction" p JOIN "transaction" r '
          'ON r.repays_transaction_id = p.id AND ${isIncoming('r')} '
          'WHERE ${_within('p')})',
      repaidOf: [...range, ...range],
      until: until,
    );
  }

  /// The expenses of each event that is there (`LED-021`), by event, and what
  /// was taken for each. Nothing that came back after [until] is taken off.
  Future<Map<String, EventEntries>> entriesOfEvents({
    required Day until,
  }) async {
    final household = await householdOrNull();
    if (household == null) return const {};
    final found = await customSelect(
      'WITH RECURSIVE its(id, event, is_fee) AS ( '
      'SELECT t.id, t.event_id, 0 FROM "transaction" t '
      'WHERE t.household_id = ? AND ${isInEvent('t')} AND ${isOutgoing('t')} '
      'UNION SELECT f.id, its.event, 1 FROM "transaction" f '
      'JOIN its ON f.fee_of_id = its.id WHERE ${isOutgoing('f')}) '
      'SELECT id, event, is_fee FROM its',
      variables: [Variable(household)],
    ).get();
    if (found.isEmpty) return const {};
    final ids = [
      Variable<String>(
        jsonEncode([for (final row in found) row.read<String>('id')]),
      ),
    ];
    final entries = {
      for (final one in await _entriesOf(
        't.id IN (SELECT value FROM json_each(?))',
        ids,
        repaid: 'p.id IN (SELECT value FROM json_each(?))',
        repaidOf: ids,
        until: until,
      ))
        one.id: one,
    };
    final events = <String, EventEntries>{};
    for (final row in found) {
      final of = events[row.read<String>('event')] ??= (
        entries: [],
        expenses: {},
      );
      final id = row.read<String>('id');
      of.entries.add(entries[id]!);
      if (!row.read<bool>('is_fee')) of.expenses.add(id);
    }
    return events;
  }

  /// Every payment [which] holds for, which names it `t`, and each purchase
  /// that [repaid] does, which names it `p`.
  Future<List<MonthEntry>> _entriesOf(
    String which,
    List<Variable> variables, {
    required String repaid,
    required List<Variable> repaidOf,
    required Day until,
  }) async {
    final back = await paidBack(repaid, repaidOf, until: until);
    final rows = await customSelect(
      'SELECT t.id, t.date, t.currency, t.fx_status AS status, '
      // What was taken for an occasional expense is a part of it, and so is
      // what was taken for that.
      '${isOccasional('t')} OR EXISTS (WITH RECURSIVE above(parent, mark) AS ( '
      'SELECT o.fee_of_id, ${isOccasional('o')} FROM "transaction" o '
      'WHERE o.id = t.fee_of_id '
      'UNION SELECT o.fee_of_id, ${isOccasional('o')} '
      'FROM "transaction" o JOIN above ON o.id = above.parent) '
      'SELECT 1 FROM above WHERE mark) AS occasional, '
      // A fee is no purchase: it says nothing of the week it was taken in.
      'CASE WHEN t.fee_of_id IS NULL THEN ${isOfEvent('t')} END AS of_event, '
      'ifnull(s.amount_minor, t.amount_minor) AS amount, '
      't.original_currency, c.id AS category_id, s.person_id, '
      's.original_amount_minor AS original, '
      't.original_amount_minor AS original_whole, '
      "CASE WHEN c.system_key = 'uncategorised' THEN NULL ELSE c.kind END "
      'AS kind '
      'FROM "transaction" t '
      'LEFT JOIN transaction_split s '
      'ON s.transaction_id = t.id AND s.deleted_at IS NULL '
      'LEFT JOIN category c ON c.id = s.category_id '
      'WHERE t.deleted_at IS NULL AND t.transfer_peer_id IS NULL '
      'AND NOT ${isAside('t')} AND $which '
      'AND NOT (${isIncoming('t')} AND EXISTS (SELECT 1 FROM "transaction" p '
      'WHERE p.id = t.repays_transaction_id AND ${isOutgoing('p')})) '
      'ORDER BY t.id, s.sort_order',
      variables: variables,
    ).get();
    final kinds = categoryTable.kind.converter;
    final states = transactionTable.fxStatus.converter;
    final parts = <String, List<MonthPart>>{};
    final firsts = <String, QueryRow>{};
    for (final row in rows) {
      final id = row.read<String>('id');
      firsts[id] ??= row;
      (parts[id] ??= []).add((
        amount: Money(
          row.read<int>('amount'),
          Currency.of(row.read<String>('currency')),
        ),
        kind: switch (row.read<String?>('kind')) {
          final kind? => kinds.fromSql(kind),
          null => null,
        },
        categoryId: row.read<String?>('category_id'),
        personId: row.read<String?>('person_id'),
        original: _original(row, 'original'),
      ));
    }
    return [
      for (final MapEntry(key: id, value: row) in firsts.entries)
        if (states.fromSql(row.read<String>('status')) case final status)
          MonthEntry(
            id: id,
            day: Day.parse(row.read<String>('date')),
            currency: Currency.of(row.read<String>('currency')),
            parts: parts[id]!,
            isKnown: status != FxStatus.unconverted,
            isEstimated: status == FxStatus.estimated,
            isOccasional: row.read<bool>('occasional'),
            isOfEvent: row.read<bool?>('of_event'),
            original: _original(row, 'original_whole'),
            repaid: _repayments(back[id]),
            backOn: back[id]?.days ?? const [],
          ),
      // Out of the range, a purchase only tells what came back beyond it.
      for (final MapEntry(key: id, value: one) in back.entries)
        if (!firsts.containsKey(id)) _onlyBack(id, one),
    ];
  }

  static MonthEntry _onlyBack(String id, PaidBack back) => MonthEntry(
    id: id,
    day: back.day,
    currency: back.currency,
    parts: const [],
    isKnown: back.sum != null,
    repaid: _repayments(back),
    backOn: back.days,
  );

  static Money? _original(QueryRow row, String column) => switch ((
    row.read<int?>(column),
    row.read<String?>('original_currency'),
  )) {
    (final minor?, final code?) => Money(minor, Currency.of(code)),
    _ => null,
  };

  static Repayments? _repayments(PaidBack? back) => back == null
      ? null
      : (sum: back.sum, last: back.last, withoutRate: back.withoutRate);

  Future<List<MonthCorrection>> _corrections(List<Variable> range) async => [
    for (final row in await customSelect(
      'SELECT t.id, t.date, t.amount_minor AS amount, t.currency '
      'FROM "transaction" t '
      'WHERE t.deleted_at IS NULL AND t.transfer_peer_id IS NULL '
      'AND ${_within('t')} AND ${isUnexplained('t')} ORDER BY t.id',
      variables: range,
    ).get())
      (
        id: row.read<String>('id'),
        day: Day.parse(row.read<String>('date')),
        money: Money(
          row.read<int>('amount'),
          Currency.of(row.read<String>('currency')),
        ),
      ),
  ];

  Future<List<MonthMove>> _moves(List<Variable> range) async => [
    for (final row in await customSelect(
      'SELECT t.id, t.date, t.amount_minor AS amount, t.currency, '
      'p.currency AS other '
      'FROM "transaction" t '
      'JOIN "transaction" p ON p.id = t.transfer_peer_id '
      'WHERE t.deleted_at IS NULL AND p.deleted_at IS NULL '
      'AND p.currency <> t.currency '
      'AND ${_within('t')} '
      'ORDER BY t.id',
      variables: range,
    ).get())
      MonthMove(
        id: row.read<String>('id'),
        day: Day.parse(row.read<String>('date')),
        money: Money(
          row.read<int>('amount'),
          Currency.of(row.read<String>('currency')),
        ),
        other: Currency.of(row.read<String>('other')),
      ),
  ];
}
