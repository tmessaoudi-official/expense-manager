import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

/// Everything that lives in the ledger, but for when it was written or read,
/// and for the currencies that were ever used. A part of an entry that is gone
/// is as good as gone.
Future<Map<String, List<String>>> wholeOf(StoreDatabase db) async {
  final whole = <String, List<String>>{};
  for (final table in BackupRepository.carried) {
    if (const {
      'pocket_setting',
      'import_batch',
      'import_touched',
    }.contains(table)) {
      continue;
    }
    final isPart = const {
      'transaction_split',
      'transaction_tag',
    }.contains(table);
    final rows = await db
        .customSelect(
          isPart
              ? 'SELECT r.* FROM "$table" r JOIN "transaction" t '
                    'ON t.id = r.transaction_id AND t.deleted_at IS NULL'
              : 'SELECT * FROM "$table"',
        )
        .get();
    whole[table] = [
      for (final row in rows)
        if (row.data['deleted_at'] == null)
          '${{...row.data}
            ..remove('updated_at')
            ..remove('fetched_at')}',
    ]..sort();
  }
  return whole;
}

/// Every row is what it was [before]: only what differs is told.
Future<void> expectAs(
  StoreDatabase db,
  Map<String, List<String>> before, {
  String? reason,
}) async {
  final now = await wholeOf(db);
  expect(
    {
      for (final table in before.keys)
        for (final row in before[table]!)
          if (!now[table]!.contains(row)) '$table lost $row',
      for (final table in now.keys)
        for (final row in now[table]!)
          if (!before[table]!.contains(row)) '$table has $row',
    },
    isEmpty,
    reason: reason,
  );
}
