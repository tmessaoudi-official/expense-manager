import 'package:drift/drift.dart';
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/month_repository.dart';
import 'package:store/src/repositories/rate_repository.dart';
import 'package:store/src/repositories/series_repository.dart';
import 'package:store/src/repositories/setting_repository.dart';
import 'package:store/src/tables/identity.dart';

/// What a pocket leaves until the next income, and what it is expected to hold
/// in the days to come.
typedef PocketAhead = ({SafeToSpend safe, Horizon horizon});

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
    final states = {
      for (final one in await AccountRepository(_db).balancesOn(today))
        ?one.account.id: AccountState(
          balance: one.balance,
          type: one.account.type,
          convertibility: one.account.convertibility,
          isOnBudget: one.account.isOnBudget,
          isArchived: one.account.isArchived,
        ),
    };
    final spendable = {
      for (final MapEntry(key: id, value: one) in states.entries)
        if (one.isSpendable && !one.isArchived) id: one,
    };
    if (spendable.isEmpty) return const [];
    final all = await _series.all(today);
    final rates = await _db.ratesOn(today);
    final flows = pocketFlows(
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
    );

    // The weeks that are over, and the one that runs.
    final first = today.addDays(-7 * (Week.mostWeeks + 1));
    final entries = await _db.entriesBetween(first, today, until: today);
    final leftOut = {
      ..._settling(all),
      ...await _elsewhere(household, first, [
        for (final MapEntry(key: id, value: one) in states.entries)
          if (!one.isSpendable) id,
      ]),
    };
    final since = await _db.firstDay();
    final weekStart = await _weekStart(household);
    final buffers = await _buffers(household);
    final isWithoutOccasional = await SettingRepository(_db)
        .leavesOccasionalOutOfUsual();

    return byNeed([
      for (final pocket in pocketsOf(spendable.values))
        _ahead(
          pocket.spendable,
          buffer: Money(buffers[pocket.currency.code] ?? 0, pocket.currency),
          flows: flows[pocket.currency.code] ?? const [],
          week: .of(
            variableOf(entries, currency: pocket.currency, leftOut: leftOut),
            currency: pocket.currency,
            since: since,
            today: today,
            weekStart: weekStart,
            isWithoutOccasional: isWithoutOccasional,
          ),
          spentToday: Money.sum(
            variableOf(
              entries.where((one) => one.day == today),
              currency: pocket.currency,
              leftOut: leftOut,
            ).map((one) => one.amount),
            pocket.currency,
          ),
          today: today,
        ),
    ]);
  }

  static PocketAhead _ahead(
    Money balance, {
    required Money buffer,
    required List<PocketFlow> flows,
    required Week week,
    required Money spentToday,
    required Day today,
  }) => (
    safe: .of(
      balance: balance,
      buffer: buffer,
      flows: flows,
      spentToday: spentToday,
      week: week,
      today: today,
    ),
    horizon: .of(
      balance: balance,
      buffer: buffer,
      flows: flows,
      week: week,
      today: today,
    ),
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

  Future<int> _weekStart(String household) async {
    final owner =
        await (_db.select(_db.memberTable)..where(
              (row) =>
                  row.householdId.equals(household) &
                  row.role.equalsValue(MemberRole.owner) &
                  row.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    return owner?.weekStart ?? DateTime.monday;
  }

  /// The entries that paid a date of a series.
  static Set<String> _settling(List<Followed> all) => {
    for (final one in all) ...[
      for (final date in one.dates) ?date.paidBy?.id,
      for (final said in one.series.said.values)
        ...switch (said) {
          PaidBy(:final paymentId) ||
          SettledBefore(:final paymentId) => [paymentId],
          Skipped() => const [],
        },
    ],
  };

  /// What was spent from one of these [accounts], whose money is not to be
  /// spent: it is in no usual week.
  Future<Set<String>> _elsewhere(
    String household,
    Day first,
    List<String> accounts,
  ) async {
    if (accounts.isEmpty) return const {};
    final table = _db.transactionTable;
    final query = _db.selectOnly(table)
      ..addColumns([table.id])
      ..where(
        table.householdId.equals(household) &
            table.accountId.isIn(accounts) &
            table.date.isBiggerOrEqualValue('$first'),
      );
    return {for (final row in await query.get()) row.read(table.id)!};
  }

  /// What the user recorded with a day to come. No balance holds it yet.
  Future<List<Dated>> _dated(String household, Day today) async {
    final rows = await _db
        .customSelect(
          'SELECT t.id, t.date, t.account_id, t.amount_minor AS amount, '
          "t.currency, t.fx_status = 'unconverted' AS is_waiting, "
          'coalesce(t.original_amount_minor, t.amount_minor) < 0 AS is_out, '
          't.repays_transaction_id IS NOT NULL AS is_back, '
          'p.account_id AS other FROM "transaction" t '
          'LEFT JOIN "transaction" p ON p.id = t.transfer_peer_id '
          'WHERE t.household_id = ? AND t.deleted_at IS NULL '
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
