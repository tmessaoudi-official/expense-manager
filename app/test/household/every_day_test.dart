import 'package:engines/engines.dart' hide Series;
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import 'every_day.dart';
import 'household.dart';

/// What is looked at every day is seen to fail: the person and the app are
/// made to disagree, in one thing each time.
void main() {
  late Store store;
  late Household household;

  setUp(() async {
    store = memoryStore();
    addTearDown(store.close);
    household = Household(store, seed: 1);
    await household.moveIn();
    for (var day = 0; day < 45; day++) {
      if (day > 0) household.sleep();
      await household.begin();
      await household.live();
    }
    await EveryDay(household).look();
  });

  Future<void> isSeen(String where, {Future<void> Function()? by}) =>
      expectLater(
        (by ?? EveryDay(household).look)(),
        throwsA(
          isA<TestFailure>().having(
            (one) => one.message,
            'message',
            contains('seed 1, ${household.today}$where'),
          ),
        ),
      );

  test('an entry that the app has and nobody wrote', () async {
    household.written.removeLast();
    await isSeen('');
  });

  test('an entry of the month on another day', () async {
    final one = household.written.lastWhere(
      (one) =>
          one.category == 'food.groceries' &&
          Month.of(one.day) == Month.of(household.today),
    );
    one.day = one.day.addDays(-31);
    await isSeen('');
    final everyDay = EveryDay(household);
    await isSeen(', EUR', by: everyDay.figures);
    await isSeen('', by: everyDay.limits);
    // It left the account all the same.
    await everyDay.balances();
  });

  test('a reserve that this person forgot', () async {
    household.reserves['EUR'] = 1;
    await isSeen(', EUR to spend');
  });

  test('a purchase of another day, taken for one of today', () async {
    household.written
            .lastWhere(
              (one) =>
                  one.category == 'food.groceries' && one.day < household.today,
            )
            .day =
        household.today;
    await isSeen(', EUR a day', by: EveryDay(household).ahead);
  });

  test('a date that another entry paid', () async {
    final habit = household.habits.first;
    habit.paid[habit.first] = 'another';
    await isSeen(', ${habit.payee} of ${habit.first}');
  });

  test('a reminder that the phone lost', () async {
    household.phone.lose();
    await isSeen(': wanted, and the phone does not have it');
  });

  test('a reminder that rang twice', () async {
    household.phone.rang.add(household.phone.rang.first);
    await isSeen('');
  });

  test('a fourth suggestion of the week', () async {
    final monday = household.today.addDays(1 - household.today.weekday);
    await store.suggestions.settle(
      shown: [
        for (var i = 0; i < 4; i++)
          Candidate(kind: .usual, target: household.habits[i].id, pocket: eur),
      ],
      over: const [],
      change: Change(
        at: household.now.toUtc(),
        today: monday,
        newId: household.change.newId,
      ),
    );
    await isSeen('');
  });
}
