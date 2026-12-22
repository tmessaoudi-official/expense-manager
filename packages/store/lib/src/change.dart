import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';

/// Who asks for a change says when it happens and where new identifiers come
/// from. The store reads neither the clock nor a source of chance.
final class Change {
  const new({required this.at, required this.today, required this.newId});

  final DateTime at;

  /// The day it is for the user, in their time zone.
  final Day today;

  /// Gives a new UUIDv7 at each call.
  final String Function() newId;
}

extension Reading on StoreDatabase {
  /// What [read] gives, again after each change of one of [tables].
  Stream<T> watching<T>(
    Set<TableInfo<Table, Object?>> tables,
    Future<T> Function() read,
  ) => customSelect(
    'SELECT 1',
    readsFrom: tables,
  ).watch().asyncMap((_) => transaction(read));

  /// The household everything belongs to. There is one until sharing exists.
  Future<String> household() async {
    final query = select(householdTable)
      ..where((row) => row.deletedAt.isNull());
    final found = await query.getSingleOrNull();
    if (found == null) throw StateError('No household yet: the first run');
    return found.id;
  }
}
