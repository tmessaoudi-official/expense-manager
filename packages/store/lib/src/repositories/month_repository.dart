import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/repayment_repository.dart';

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
}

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
        await _entries(range, until),
        await _moves(range),
        from: first.first,
        until: end,
      ),
      recorded: await _recorded(range),
      since: await _since(household),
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
      'WHERE t.deleted_at IS NULL AND ${_within('t')}',
      variables: range,
    ).get())
      Month.of(Day.parse('${row.read<String>('month')}-01')),
  };

  Future<Month?> _since(String household) async {
    final row = await customSelect(
      'SELECT min(date) AS day FROM "transaction" '
      'WHERE household_id = ? AND deleted_at IS NULL',
      variables: [Variable(household)],
    ).getSingle();
    return switch (row.read<String?>('day')) {
      final day? => Month.of(Day.parse(day)),
      null => null,
    };
  }

  static String _within(String row) =>
      '$row.household_id = ? AND $row.date BETWEEN ? AND ?';

  /// Every payment of the [range], and each older one that a payment of the
  /// range repays. A repayment is told with its purchase only.
  Future<List<MonthEntry>> _entries(List<Variable> range, Day until) async {
    final repaid = await paidBack(
      'p.id IN (SELECT r.repays_transaction_id FROM "transaction" r '
      'WHERE r.repays_transaction_id IS NOT NULL AND ${isIncoming('r')} '
      'AND ${_within('r')} '
      'UNION SELECT p.id FROM "transaction" p JOIN "transaction" r '
      'ON r.repays_transaction_id = p.id AND ${isIncoming('r')} '
      'WHERE ${_within('p')})',
      [...range, ...range],
      until: until,
    );
    final rows = await customSelect(
      'SELECT t.id, t.date, t.currency, t.fx_status AS status, '
      // What was taken for an occasional expense is a part of it, and so is
      // what was taken for that.
      't.is_occasional OR EXISTS (WITH RECURSIVE above(parent, mark) AS ( '
      'SELECT o.fee_of_id, o.is_occasional FROM "transaction" o '
      'WHERE o.id = t.fee_of_id '
      'UNION SELECT o.fee_of_id, o.is_occasional FROM "transaction" o '
      'JOIN above ON o.id = above.parent) '
      'SELECT 1 FROM above WHERE mark) AS occasional, '
      'ifnull(s.amount_minor, t.amount_minor) AS amount, '
      "CASE WHEN c.system_key = 'uncategorised' THEN NULL ELSE c.kind END "
      'AS kind '
      'FROM "transaction" t '
      'LEFT JOIN transaction_split s '
      'ON s.transaction_id = t.id AND s.deleted_at IS NULL '
      'LEFT JOIN category c ON c.id = s.category_id '
      'WHERE t.deleted_at IS NULL AND t.transfer_peer_id IS NULL '
      'AND ${_within('t')} '
      'AND NOT (${isIncoming('t')} AND EXISTS (SELECT 1 FROM "transaction" p '
      'WHERE p.id = t.repays_transaction_id AND ${isOutgoing('p')})) '
      'ORDER BY t.id, s.sort_order',
      variables: range,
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
            repaid: _known(repaid[id]),
            backOn: repaid[id]?.days ?? const [],
          ),
      // Out of the range, a purchase only tells what came back beyond it.
      for (final MapEntry(key: id, value: back) in repaid.entries)
        if (!firsts.containsKey(id))
          MonthEntry(
            id: id,
            day: back.day,
            currency: back.currency,
            parts: const [],
            isKnown: back.sum != null,
            repaid: _known(back),
            backOn: back.days,
          ),
    ];
  }

  static Repayments? _known(PaidBack? back) => switch (back?.sum) {
    final sum? => (sum: sum, last: back!.last, withoutRate: back.withoutRate),
    null => null,
  };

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
