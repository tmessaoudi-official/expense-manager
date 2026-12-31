import 'package:drift/native.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// What the owner chooses for the whole app (`SET-002`).
void main() {
  test('weeks are counted from the day the owner chose', () async {
    final db = StoreDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final store = Store(db);
    await store.identity.createOwner(owner, changeAt(0));
    final before = await db.select(db.memberTable).getSingle();
    await store.identity.startWeeksOn(DateTime.sunday, changeAt(5));
    expect((await store.identity.watchOwner().first)!.weekStart, 7);
    // Nothing else of the owner moves.
    expect(
      await db.select(db.memberTable).getSingle(),
      before.copyWith(weekStart: 7, updatedAt: changeAt(5).at),
    );
  });
}
