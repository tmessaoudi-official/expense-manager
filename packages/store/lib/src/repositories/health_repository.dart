import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/setting_repository.dart';

/// Whether the ledger holds together (`TRU-007`, `ENG-014`). It tells, and
/// repairs nothing.
final class HealthRepository {
  const new(this._db);

  final StoreDatabase _db;

  /// Everything that is wrong now.
  Future<List<Breach>> check() => _db.transaction(() async {
    // All in one: a change between two readings would look like a breach.
    final (accounts, table, splits, conversions) = (
      _db.accountTable,
      _db.transactionTable,
      _db.transactionSplitTable,
      _db.conversionTable,
    );
    final ofAccounts = _db.selectOnly(accounts)
      ..addColumns([accounts.id, accounts.currency])
      ..where(accounts.deletedAt.isNull());
    final ofEntries = _toLookAt([
      table.id,
      table.accountId,
      table.currency,
      table.amountMinor,
      table.transferPeerId,
      table.restOfId,
      table.deletedAt,
      table.originalCurrency,
      table.fxStatus,
      table.fxRate,
    ])..orderBy([OrderingTerm.asc(table.id)]);
    final ofParts = _db.selectOnly(splits)
      ..addColumns([splits.transactionId, splits.amountMinor])
      ..where(
        splits.deletedAt.isNull() &
            splits.transactionId.isInQuery(_toLookAt([table.id])),
      );
    final ofConversions = _db.selectOnly(conversions)
      ..addColumns([conversions.legOutId, conversions.legInId])
      ..where(conversions.deletedAt.isNull());
    final parts = <String, List<int>>{};
    for (final row in await ofParts.get()) {
      final entry = row.read(splits.transactionId)!;
      (parts[entry] ??= []).add(row.read(splits.amountMinor)!);
    }
    return checkLedger(
      accounts: [
        for (final row in await ofAccounts.get())
          (id: row.read(accounts.id)!, currency: row.read(accounts.currency)!),
      ],
      entries: [
        for (final row in await ofEntries.get())
          (
            id: row.read(table.id)!,
            accountId: row.read(table.accountId)!,
            currency: row.read(table.currency)!,
            amount: row.read(table.amountMinor)!,
            parts: parts[row.read(table.id)] ?? const [],
            peerId: row.read(table.transferPeerId),
            restOfId: row.read(table.restOfId),
            isDeleted: row.read(table.deletedAt) != null,
            originalCurrency: row.read(table.originalCurrency),
            status: row.readWithConverter(table.fxStatus)!,
            hasRate: row.read(table.fxRate) != null,
          ),
      ],
      conversions: [
        for (final row in await ofConversions.get())
          (
            outId: row.read(conversions.legOutId)!,
            intoId: row.read(conversions.legInId)!,
          ),
      ],
    );
  });

  /// The [columns] of each entry that has something to look at: all but those
  /// in the currency of their account, whose parts add up. Reading every row
  /// takes ten times as long, and the first page waits for it.
  JoinedSelectStatement<HasResultSet, Object?> _toLookAt(
    List<Expression<Object>> columns,
  ) {
    final (accounts, table, splits, conversions) = (
      _db.accountTable,
      _db.transactionTable,
      _db.transactionSplitTable,
      _db.conversionTable,
    );
    final sum = splits.amountMinor.sum(); // one currency: that of the entry
    final ofParts = subqueryExpression<int>(
      _db.selectOnly(splits)
        ..addColumns([sum])
        ..where(
          splits.transactionId.equalsExp(table.id) & splits.deletedAt.isNull(),
        ),
    );
    JoinedSelectStatement<HasResultSet, Object?> ends(
      GeneratedColumn<String> leg,
    ) => _db.selectOnly(conversions)
      ..addColumns([leg])
      ..where(conversions.deletedAt.isNull());
    final legs = _db.alias(table, 'leg');
    final covered = _db.selectOnly(legs)
      ..addColumns([legs.restOfId])
      ..where(legs.restOfId.isNotNull());
    return _db.selectOnly(table).join([
        leftOuterJoin(
          accounts,
          accounts.id.equalsExp(table.accountId) & accounts.deletedAt.isNull(),
          useColumns: false,
        ),
      ])
      ..addColumns(columns)
      ..where(
        table.transferPeerId.isNotNull() |
            table.deletedAt.isNull() &
                (table.fxStatus.equalsValue(FxStatus.none).not() |
                    accounts.id.isNull() |
                    table.currency.equalsExp(accounts.currency).not() |
                    coalesce([ofParts, const Constant(0)])
                        .equalsExp(table.amountMinor)
                        .not()) |
            table.id.isInQuery(ends(conversions.legOutId)) |
            table.id.isInQuery(ends(conversions.legInId)) |
            table.id.isInQuery(covered),
      );
  }

  /// What is wrong, now and after each change.
  Stream<List<Breach>> watch() => _db.watching(_read, check);

  /// The same, once a daily look found something. Until then the ledger is not
  /// read for it.
  Stream<List<Breach>> watchFound() =>
      _db.watching({..._read, _db.settingTable}, () async {
        final found = await SettingRepository(_db).read(SettingKey.healthCount);
        return found == null || found == '0' ? const [] : await check();
      });

  /// Looks at the ledger when that was not done today. True when it was now.
  Future<bool> checkOnceADay(Change change) => _db.transaction(() async {
    final settings = SettingRepository(_db);
    final day = await settings.read(SettingKey.healthDay);
    if (day == '${change.today}') return false;
    await look(change);
    return true;
  });

  /// Everything that is wrong now, kept as the result of the day.
  Future<List<Breach>> look(Change change) => _db.transaction(() async {
    final settings = SettingRepository(_db);
    final found = await check();
    final now = change.at;
    await settings.write(SettingKey.healthDay, '${change.today}', now: now);
    await settings.write(SettingKey.healthCount, '${found.length}', now: now);
    return found;
  });

  Set<TableInfo<Table, Object?>> get _read => {
    _db.accountTable,
    _db.transactionTable,
    _db.transactionSplitTable,
    _db.conversionTable,
  };
}
