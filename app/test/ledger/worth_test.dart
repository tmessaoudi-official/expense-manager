import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/suggestions.dart';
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
  final eur = Currency.of('EUR');
  late Store store;

  setUp(() async {
    store = memoryStore();
    addTearDown(store.close);
    await fillReview(store);
  });

  Future<T> read<T>(Provider<AsyncValue<T>> provider, [Day? day]) async {
    final container = ProviderContainer(
      overrides: [
        storeProvider.overrideWithValue(store),
        todayProvider.overrideWithValue(day ?? testDay),
      ],
    );
    addTearDown(container.dispose);
    final held = container.listen(provider, (_, _) {});
    for (var turn = 0; turn < 200 && !held.read().hasValue; turn++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    return held.read().requireValue;
  }

  Future<WeekReview?> on([Day? day]) => read(reviewProvider, day);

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
        price: Money(999, eur),
        first: Day(2026, 11, 2),
      );
      expect(uses(await on()), contains('Musique'));
      // Rent has none either, and it is a bill.
      expect(uses(await on()), isNot(contains('Loyer')));
      await store.series.end(id, Day(2026, 11, 28), testChange());
      expect(uses(await on()), isNot(contains('Musique')));
    },
  );

  group('a subscription', () {
    late String current;

    setUp(() async {
      current = (await store.accounts.watch().first).first.id!;
    });

    Future<String> gym(Day first, {Recurrence? recurrence, Trial? trial}) =>
        comesBack(
          store,
          accountId: current,
          payee: 'Salle',
          price: Money(12000, eur),
          first: first,
          recurrence: recurrence,
          trial: trial,
        );

    test('that was only one payment is not asked about', () async {
      await gym(Day(2026, 11, 2), recurrence: const Once());
      expect(uses(await on()), isNot(contains('Salle')));
    });

    test('whose account was closed is not asked about any more', () async {
      await gym(Day(2026, 11, 2));
      expect(uses(await on()), contains('Salle'));
      await store.accounts.archive(current, testChange());
      expect(uses(await on()), isEmpty);
      expect(uses(await on(Day(2027, 2, 2))), isEmpty);
    });

    test('that begins again is not asked about for the months it was '
        'over', () async {
      final id = await gym(Day(2026, 1, 5));
      // The last date that was paid: what follows it was never due.
      await store.entries.save([
        Payment(
          accountId: current,
          day: Day(2026, 6, 5),
          amount: Money(-12000, eur),
          splits: [Split(amount: Money(-12000, eur))],
          payee: 'Salle',
        ),
      ], testChange());
      await store.series.end(id, Day(2026, 6, 30), testChange());
      expect(uses(await on()), isNot(contains('Salle')));
      await store.series.end(id, null, testChange());
      final now = await followed('Salle');
      final was = now.agreed;
      await store.series.change(
        id,
        now.facts,
        testChange(),
        agreed: (
          first: Day(2027, 1, 10),
          recurrence: const Monthly(day: 10),
          price: was.price,
          accountId: was.accountId,
          toAccountId: null,
          payee: was.payee,
          isAmountVariable: false,
          careful: null,
          isChargeUnknown: false,
          trial: null,
        ),
        keepsOpen: false,
      );
      expect((await followed('Salle')).series.terms, hasLength(2));
      expect(uses(await on()), isNot(contains('Salle')));
      expect(uses(await on(Day(2027, 1, 5))), isNot(contains('Salle')));
      expect(uses(await on(Day(2027, 2, 2))), contains('Salle'));
    });

    test('that renews in months is used from the day it was typed', () async {
      await gym(Day(2027, 6, 10), recurrence: const Yearly(month: 6, day: 10));
      // It was typed on 22 December.
      expect(uses(await on(Day(2027, 1, 5))), isNot(contains('Salle')));
      expect(uses(await on(Day(2027, 2, 2))), contains('Salle'));
    });

    test('cost what it cost in that month, a trial included', () async {
      final id = await gym(
        Day(2026, 10, 5),
        trial: (endsOn: Day(2026, 11, 2), price: Money.zero(eur)),
      );
      Future<Money> of(Month month) async =>
          costIn(month, await followed('Salle'));
      expect(await of(const Month(2026, 10)), Money.zero(eur));
      expect(await of(const Month(2026, 11)), Money(12000, eur));
      final now = await followed('Salle');
      final was = now.agreed;
      await store.series.change(
        id,
        now.facts,
        testChange(),
        agreed: (
          first: Day(2027, 1, 5),
          recurrence: was.recurrence,
          price: Money(15000, eur),
          accountId: was.accountId,
          toAccountId: null,
          payee: was.payee,
          isAmountVariable: false,
          careful: null,
          isChargeUnknown: false,
          trial: null,
        ),
      );
      expect(await of(const Month(2026, 11)), Money(12000, eur));
      expect(await of(const Month(2027, 1)), Money(15000, eur));
    });

    test('of which one said never is to be left soon, and not once the '
        'review is off', () async {
      final id = await comesBack(
        store,
        accountId: current,
        price: Money(999, eur),
        first: Day(2026, 10, 5),
        noticeDays: 10,
      );
      await store.ratings.tellUse(
        id,
        const Month(2026, 11),
        const Use.level(UseLevel.never),
        testChange(),
      );
      Future<Iterable<String>> toLeave() async => [
        for (final one in (await read(proposedProvider)).shown)
          if (one is CancelByProposal) one.of.id,
      ];
      expect(await toLeave(), [id]);
      await store.settings.change(
        SettingKey.insightsOff,
        (_) => InsightKind.review.key,
        now: testChange().at,
      );
      expect(await toLeave(), isEmpty);
    });

    test('whose last day to cancel got its answer is not told as unused '
        'right after', () async {
      final id = await comesBack(
        store,
        accountId: current,
        price: Money(999, eur),
        first: Day(2026, 9, 5),
        noticeDays: 10,
      );
      for (final month in [10, 11]) {
        await store.ratings.tellUse(
          id,
          Month(2026, month),
          const Use.level(UseLevel.never),
          testChange(),
        );
      }
      Future<List<SuggestionKind>> kinds([Day? day]) async => [
        for (final one in (await read(proposedProvider, day)).shown) one.kind,
      ];
      expect(await kinds(), [SuggestionKind.cancelBy]);
      // Its last day is over: nobody answered, and it is unused all the same.
      expect(await kinds(Day(2026, 12, 27)), [SuggestionKind.unused]);
      final told = (await read(proposedProvider)).shown.single;
      await store.suggestions.answer(told.candidate, .dismissed, testChange());
      expect(await kinds(), isEmpty);
      expect(await kinds(Day(2026, 12, 27)), isEmpty);
    });

    test('that begins in months is asked about once it has begun', () async {
      await gym(Day(2027, 6, 10));
      expect(uses(await on(Day(2027, 2, 2))), isNot(contains('Salle')));
      expect(uses(await on(Day(2027, 7, 2))), contains('Salle'));
    });
  });
}
