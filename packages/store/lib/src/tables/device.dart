import 'package:drift/drift.dart';
import 'package:store/src/tables/columns.dart';

@DataClassName('SettingRow')
class SettingTable extends StrictTable {
  @override
  String get tableName => 'setting';

  TextColumn get key => text()();
  TextColumn get value => text()();
  IntColumn get updatedAt => integer().map(const InstantConverter())();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
