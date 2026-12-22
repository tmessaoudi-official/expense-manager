import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  test('the SQLite that is installed can encrypt', () {
    final db = sqlite3.openInMemory();
    addTearDown(db.close);
    // Plain SQLite ignores an unknown pragma and returns no row at all.
    expect(db.select('PRAGMA cipher'), isNotEmpty);
  });
}
