import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/setting_repository.dart';

/// [row] says how the user lives: not one that came from another app, and is
/// older than the day from which the app learns from these (`ENG-043` rule 13).
String isOfHabits(String row) =>
    "($row.source <> 'migration' OR $row.date >= ifnull((SELECT value "
    "FROM setting WHERE key = '${SettingKey.importedSince.key}'), ''))";

extension HabitsRead on StoreDatabase {
  /// The entries of the days from [first] to [last] that say nothing of how the
  /// user lives.
  Future<Set<String>> outOfHabits(Day first, Day last) async => {
    for (final row in await customSelect(
      'SELECT t.id FROM "transaction" t WHERE t.date BETWEEN ? AND ? '
      'AND NOT ${isOfHabits('t')}',
      variables: [Variable('$first'), Variable('$last')],
    ).get())
      row.read<String>('id'),
  };
}
