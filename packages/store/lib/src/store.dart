import 'package:store/src/database.dart';
import 'package:store/src/repositories/identity_repository.dart';
import 'package:store/src/repositories/setting_repository.dart';

/// The open ledger. Everything the app reads or writes goes through one of
/// these; nothing else of the database leaves this package.
final class Store {
  new(this._db);

  final StoreDatabase _db;

  late final SettingRepository settings = SettingRepository(_db);
  late final IdentityRepository identity = IdentityRepository(_db);

  /// Closes the file with its pending writes folded in.
  Future<void> close() => _db.close();
}
