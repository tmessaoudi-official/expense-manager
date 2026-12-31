import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/worth.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';

/// What the review of a week asks (`WTH-001`, `WTH-002`). Today is Tuesday 22
/// December 2026.
void main() {
  late Store store;

  setUp(() async {
    store = memoryStore();
    addTearDown(store.close);
    await fillReview(store);
  });

  Future<WeekReview?> on([Day? day]) async {
    final container = ProviderContainer(
      overrides: [
        storeProvider.overrideWithValue(store),
        todayProvider.overrideWithValue(day ?? testDay),
      ],
    );
    addTearDown(container.dispose);
    final held = container.listen(reviewProvider, (_, _) {});
    for (var turn = 0; turn < 200 && !held.read().hasValue; turn++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    return held.read().requireValue;
  }

  List<String?> purchases(WeekReview? review) => [
    for (final one in review!.purchases) one.payment.payee,
  ];

  List<String?> uses(WeekReview? review) => [
    for (final one in review!.uses) one.of.payee,
  ];

  Future<Followed> followed(String payee) async =>
      (await store.series.watch(testDay).first).firstWhere(
        (one) => one.payee == payee,
      );

  test('asks about the purchases of choice of the week before, and never of '
      'a date of a subscription', () async {
    final review = await on();
    expect(review!.weekStart, Day(2026, 12, 21));
    expect(purchases(review), [
      'Casque audio',
      'Billets du concert',
      'Librairie Kléber',
    ]);
    expect(review.left, 5);
    // The week after, they are over.
    expect(purchases(await on(Day(2026, 12, 28))), isEmpty);
    // The one before: they are not asked about yet.
    expect(purchases(await on(Day(2026, 12, 20))), isEmpty);
  });

  test('asks how much each subscription was used in the last month', () async {
    final review = await on();
    expect(review!.month, const Month(2026, 11));
    expect(uses(review), unorderedEquals(['Films en ligne', 'Salle Vauban']));
    // What was said of October is no answer.
    expect(review.uses.every((one) => one.used == null), isTrue);
    await store.series.askUse(
      (await followed('Salle Vauban')).id,
      testChange(),
      isOn: false,
    );
    expect(uses(await on()), ['Films en ligne']);
  });

  test('keeps in view what has an answer, and counts what has none', () async {
    final [headset, tickets, _] = (await on())!.purchases;
    await store.ratings.judge(
      headset.payment.id!,
      Judgement.regret,
      testChange(),
      askedOn: Day(2026, 12, 21),
    );
    await store.ratings.judge(
      tickets.payment.id!,
      null,
      testChange(),
      askedOn: Day(2026, 12, 21),
    );
    final review = await on();
    expect(purchases(review), hasLength(3));
    expect(review!.left, 3);
    expect(review.isEmpty, isFalse);
  });

  test('asks nothing once it is switched off', () async {
    await store.settings.change(
      SettingKey.insightsOff,
      (_) => InsightKind.review.key,
      now: testChange().at,
    );
    expect(await on(), isNull);
  });

  test(
    'takes a subscription without a category for a choice, and no bill',
    () async {
      final current = (await store.accounts.watch().first).first.id!;
      final id = await comesBack(
        store,
        accountId: current,
        payee: 'Musique',
        price: Money(999, Currency.of('EUR')),
        first: Day(2026, 11, 2),
      );
      expect(uses(await on()), contains('Musique'));
      // Rent has none either, and it is a bill.
      expect(uses(await on()), isNot(contains('Loyer')));
      await store.series.end(id, Day(2026, 11, 28), testChange());
      expect(uses(await on()), isNot(contains('Musique')));
    },
  );
}
