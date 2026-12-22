import 'package:engines/engines.dart';
import 'package:store/src/database.dart';

/// The names of the tags (`LED-008`). One is created by using it.
final class TagRepository {
  const new(this._db);

  final StoreDatabase _db;

  Stream<List<String>> watchNames() =>
      (_db.select(
        _db.tagTable,
      )..where((row) => row.deletedAt.isNull())).watch().map(
        (rows) =>
            [for (final row in rows) row.name]
              ..sort((a, b) => foldName(a).compareTo(foldName(b))),
      );
}
