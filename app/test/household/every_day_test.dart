import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/insights.dart';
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

  Future<void> next() async {
    household.sleep();
    await household.begin();
    await household.live();
  }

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

  test('groceries of another month, which this one is short of', () async {
    final one = household.written.firstWhere(
      (one) =>
          one.category == 'food.groceries' &&
          Month.of(one.day) != Month.of(household.today),
    );
    one.minor = one.minor! - 1;
    await isSeen(', what a limit has left', by: EveryDay(household).limits);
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

  test('an account that lost a cent', () async {
    final one = household.written.lastWhere((one) => one.minor != null);
    one.minor = one.minor! - 1;
    await isSeen('', by: EveryDay(household).balances);
  });

  test('a meal of another day, taken for one of today', () async {
    // The card pays today, and holds more than a meal.
    while (household.balances()[household.meals]! < 6000 ||
        household.mealsLeft() == 0) {
      await next();
    }
    household.written
            .lastWhere(
              (one) =>
                  one.account == household.meals &&
                  one.minor! < 0 &&
                  one.day < household.today,
            )
            .day =
        household.today;
    await isSeen(', the card for meals', by: EveryDay(household).card);
  });

  test('an amount of the days to come', () async {
    household.habits.singleWhere((one) => one.payee == 'Atelier Escaut').said +=
        1;
    await isSeen(', EUR at ', by: EveryDay(household).ahead);
  });

  test('something said of an entry that nobody wrote', () async {
    final everyDay = EveryDay(household);
    bool rests() => everyDay.said.intersection({
      InsightKind.unusual,
      InsightKind.prices,
      InsightKind.currencies,
    }).isNotEmpty;
    for (var day = 0; day < 200 && !rests(); day++) {
      await next();
      await everyDay.coach();
    }
    expect(rests(), isTrue);
    household.written.clear();
    await isSeen('', by: everyDay.coach);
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

  test('a limit that will not last, and the phone says nothing', () async {
    household.phone.rang.removeWhere((one) => one.kind == 'pace');
    await isSeen(', a limit that will not last');
  });

  test('a limit that lasts, and the phone says that it will not', () async {
    household.shortOn.clear();
    await isSeen(', a limit that will not last');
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
