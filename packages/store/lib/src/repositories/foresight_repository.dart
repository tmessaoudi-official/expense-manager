import 'package:drift/drift.dart';
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/covering.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/rate_repository.dart';
import 'package:store/src/repositories/series_repository.dart';
import 'package:store/src/repositories/usual_rows.dart';

/// What is ahead (`FOR-001`, `FOR-002`). Worked out from the rows at each read,
/// and never kept: nothing here can be older than the ledger.
final class ForesightRepository {
  const new(this._db);

  final StoreDatabase _db;

  SeriesRepository get _series => SeriesRepository(_db);

  /// One for each pocket that has money to spend, the one that needs a look
  /// first, now and after each change.
  Stream<List<PocketAhead>> watch(Day today) =>
      _db.watching(readTables, () => on(today));

  /// What it is worked out from.
  Set<TableInfo<Table, Object?>> get readTables => {
    ..._series.readTables,
    _db.pocketSettingTable,
    _db.memberTable,
    _db.fxRateTable,
    _db.settingTable,
  };

  /// The same, once.
  Future<List<PocketAhead>> on(Day today) async {
    final household = await _db.householdOrNull();
    if (household == null) return const [];
    final accounts = await AccountRepository(_db).balancesOn(today);
    final states = {for (final one in accounts) ?one.account.id: _stateOf(one)};
    final spendable = {
      for (final MapEntry(key: id, value: one) in states.entries)
        if (one.isSpendable && !one.isArchived) id: one,
    };
    if (spendable.isEmpty) return const [];
    final all = await _series.all(today);
    final rates = await _db.ratesOn(today);
    final flows = pocketFlows(
      today: today,
      [
        for (final one in all)
          if (!one.isAccountClosed)
            (id: one.id, dates: one.dates, isSure: one.facts.isCountedOn),
      ],
      codeOf: (id) => spendable[id]?.balance.currency.code,
      convert: (price, code) =>
          switch (convert(price, Currency.of(code), rates: rates, day: today)) {
            Converted(:final money) => money,
            Unconverted() => null,
          },
      ahead: await _dated(household, today),
      estimated: all.estimated,
      late: all.late,
    );

    final week = await _db.usualRowsOn(household, today, all, accounts);
    final buffers = await _buffers(household);

    return byNeed([
      for (final pocket in pocketsOf(spendable.values))
        PocketAhead(
          balance: pocket.spendable,
          buffer: Money(buffers[pocket.currency.code] ?? 0, pocket.currency),
          flows: flows[pocket.currency.code] ?? const [],
          week: week.of(pocket.currency),
          spentToday: week.spentToday(pocket.currency),
          today: today,
        ),
    ]);
  }

  /// Whether the usual week holds payments to who is paid by the series [id],
  /// made before the user wrote it down: for some weeks they are counted beside
  /// its dates (`OBL-001` acceptance 4). Now and after each change.
  Stream<bool> watchIsTwice(String id, Day today) =>
      _db.watching(readTables, () => _isTwice(id, today));

  Future<bool> _isTwice(String id, Day today) async {
    final household = await _db.householdOrNull();
    if (household == null) return false;
    final all = await _series.all(today);
    final one = all.where((one) => one.id == id).firstOrNull;
    final payeeId = one?.terms.payeeId;
    if (one == null ||
        payeeId == null ||
        one.isIncome ||
        one.isAccountClosed ||
        one.next == null) {
      return false;
    }
    final accounts = await AccountRepository(_db).balancesOn(today);
    final payer = accounts
        .where((of) => of.account.id == one.terms.accountId)
        .firstOrNull;
    // What leaves money that is not to be spent is not among the days ahead.
    if (payer == null || !_stateOf(payer).isSpendable) return false;
    final paid = await _db
        .customSelect(
          'SELECT id FROM "transaction" WHERE household_id = ? '
          'AND deleted_at IS NULL AND payee_id = ? AND date BETWEEN ? AND ?',
          variables: [
            Variable(household),
            Variable(payeeId),
            Variable('${today.addDays(-7 * (Week.farthestWeek + 1))}'),
            Variable('${one.recordedOn}'),
          ],
        )
        .get();
    if (paid.isEmpty) return false;
    final week = await _db.usualRowsOn(household, today, all, accounts);
    return week.holdsOneOf({
      for (final row in paid) row.read<String>('id'),
    }, payer.balance.currency);
  }

  static AccountState _stateOf(AccountBalance one) => AccountState(
    balance: one.balance,
    type: one.account.type,
    convertibility: one.account.convertibility,
    isOnBudget: one.account.isOnBudget,
    isArchived: one.account.isArchived,
  );

  /// The user never wants this [buffer] counted in what can be spent.
  Future<void> keepAside(Money buffer, Change change) async {
    if (buffer.isNegative) throw ArgumentError.value(buffer, 'buffer');
    final household = await _db.householdOrNull();
    final changed =
        await (_db.update(_db.pocketSettingTable)..where(
              (row) =>
                  row.householdId.equalsNullable(household) &
                  row.currency.equals(buffer.currency.code) &
                  row.deletedAt.isNull(),
            ))
            .write(
              PocketSettingTableCompanion(
                bufferMinor: Value(buffer.minor),
                updatedAt: Value(change.at),
              ),
            );
    if (changed == 0) throw StateError('No pocket in this currency');
  }

  Future<Map<String, int>> _buffers(String household) async => {
    for (final row
        in await (_db.select(_db.pocketSettingTable)..where(
              (row) =>
                  row.householdId.equals(household) & row.deletedAt.isNull(),
            ))
            .get())
      row.currency: row.bufferMinor,
  };

  /// What the user recorded with a day to come. No balance holds it yet. Of a
  /// purchase that two accounts pay, each part leaves its own account.
  Future<List<Dated>> _dated(String household, Day today) async {
    final rows = await _db
        .customSelect(
          'SELECT t.id, t.date, t.account_id, ' // one currency: of its row
          't.amount_minor + $coveredOf AS amount, '
          "t.currency, t.fx_status = 'unconverted' AS is_waiting, "
          'coalesce(t.original_amount_minor, t.amount_minor) < 0 AS is_out, '
          // Lent, borrowed or given back: none of it is an income either.
          't.repays_transaction_id IS NOT NULL OR ${isLoan('t')} AS is_back, '
          'iif(t.rest_of_id IS NULL, p.account_id, NULL) AS other, '
          'p.date AS other_date '
          'FROM "transaction" t '
          'LEFT JOIN "transaction" p ON p.id = t.transfer_peer_id '
          'WHERE t.household_id = ? AND t.deleted_at IS NULL '
          'AND (t.rest_of_id IS NULL OR t.amount_minor < 0) '
          'AND t.date > ? AND t.date <= ? ORDER BY t.date, t.id',
          variables: [
            Variable(household),
            Variable('$today'),
            Variable('${today.addDays(SafeToSpend.farthest)}'),
          ],
        )
        .get();
    return [
      for (final row in rows)
        (
          id: row.read<String>('id'),
          day: Day.parse(row.read<String>('date')),
          accountId: row.read<String>('account_id'),
          other: row.read<String?>('other'),
          otherDay: switch (row.read<String?>('other_date')) {
            final day? => Day.parse(day),
            null => null,
          },
          amount: row.read<bool>('is_waiting')
              ? null
              : Money(
                  row.read<int>('amount'),
                  Currency.of(row.read<String>('currency')),
                ),
          isOut: row.read<bool>('is_out'),
          isIncome:
              row.read<String?>('other') == null && !row.read<bool>('is_back'),
        ),
    ];
  }
}

/// The pocket that needs a look first: one that goes short, then one that comes
/// near to it, the soonest first. The others stay as they are.
List<PocketAhead> byNeed(List<PocketAhead> all) {
  int need(PocketAhead one) =>
      one.safe.state == .short || one.horizon.state == .shortfall
      ? 0
      : one.horizon.state == .atRisk
      ? 1
      : 2;
  return [
    ...[
      for (final one in all)
        if (need(one) < 2) one,
    ]..sort(
      (a, b) => switch (need(a).compareTo(need(b))) {
        0 => a.horizon.lowPoint.day.compareTo(b.horizon.lowPoint.day),
        final before => before,
      },
    ),
    for (final one in all)
      if (need(one) == 2) one,
  ];
}
