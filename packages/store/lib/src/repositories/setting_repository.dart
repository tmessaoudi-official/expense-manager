import 'package:store/src/database.dart';

/// Preferences of this phone, as text under a key.
final class SettingRepository {
  const new(this._db);

  final StoreDatabase _db;

  Future<String?> read(String key) async {
    final query = _db.select(_db.settingTable)
      ..where((row) => row.key.equals(key));
    return (await query.getSingleOrNull())?.value;
  }

  /// All preferences, again after each change.
  Stream<Map<String, String>> watchAll() => _db
      .select(_db.settingTable)
      .watch()
      .map((rows) => {for (final row in rows) row.key: row.value});

  Future<void> write(String key, String value, {required DateTime now}) => _db
      .into(_db.settingTable)
      .insertOnConflictUpdate(
        SettingRow(key: key, value: value, updatedAt: now),
      );
}
