import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/suggestions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';

/// What could be proposed on a day (`COA-001`), before the answers of the user
/// are looked at.
void main() {
  final eur = Currency.of('EUR');
  late Store store;
  late String current;
  late String savings;

  Future<String> account(String name, AccountType type, {Currency? currency}) =>
      store.accounts.save(
        Account(
          name: name,
          type: type,
          country: 'FR',
          opening: Money.zero(currency ?? eur),
          isOnBudget: false,
          openingDay: Day(2026, 10, 19),
        ),
        testChange(),
      );

  setUp(() async {
    store = memoryStore();
    addTearDown(store.close);
    await fillAhead(store, bank: 100000);
    current = (await store.accounts.watch().first).single.id!;
    savings = await account('Livret', AccountType.savings);
  });

  Future<List<Proposal>> on([
    Day? day,
    Set<SuggestionKind> quiet = const {},
  ]) async {
    final today = day ?? testDay;
    return proposalsOf(
      series: await store.series.watch(today).first,
      ahead: await store.foresight.watch(today).first,
      odd: const [],
      open: await store.repayments.watchOpen().first,
      accounts: await store.accounts.watchBalances(today).first,
      uses: await store.ratings.watchUses().first,
      categories: await store.categories.watch().first,
      today: today,
      quiet: quiet,
    );
  }

  Future<List<SuggestionKind>> kinds([Day? day]) async => [
    for (final one in await on(day)) one.kind,
  ];

  test('a trial is told three days before it ends, and not once the user '
      'means to leave', () async {
    final trial = (endsOn: Day(2027, 1, 24), price: Money.zero(eur));
    final id = await comesBack(
      store,
      accountId: current,
      price: Money(999, eur),
      first: Day(2026, 12, 25),
      trial: trial,
    );
    expect(
      await kinds(Day(2027, 1, 20)),
      isNot(contains(SuggestionKind.trial)),
    );
    final told = (await on(Day(2027, 1, 21))).whereType<TrialProposal>();
    expect(told.single.of.id, id);
    // What it costs then, over twelve months.
    expect(told.single.impact, Money(11988, eur));
    expect(told.single.urgentOn, trial.endsOn);
    await comesBack(
      store,
      accountId: current,
      price: Money(999, eur),
      first: Day(2026, 12, 25),
      trial: trial,
      plannedEndOn: Day(2027, 1, 24),
    );
    expect(
      (await on(Day(2027, 1, 21))).whereType<TrialProposal>(),
      hasLength(1),
    );
  });

  test('the last day to cancel is told for two weeks, that day too, and only '
      'of what the user means to leave', () async {
    Future<void> gym({Day? plannedEndOn}) => comesBack(
      store,
      accountId: current,
      price: Money(2990, eur),
      first: Day(2027, 1, 30),
      noticeDays: 10,
      plannedEndOn: plannedEndOn,
    );
    await gym();
    expect(
      await kinds(Day(2027, 1, 15)),
      isNot(contains(SuggestionKind.cancelBy)),
    );
    await gym(plannedEndOn: Day(2027, 1, 20));
    final last = (await on(Day(2027, 1, 15)))
        .whereType<CancelByProposal>()
        .single
        .before;
    for (final (day, isTold) in [
      (last.addDays(-15), false),
      (last.addDays(-14), true),
      (last, true),
    ]) {
      expect(
        await kinds(day),
        isTold ? contains(SuggestionKind.cancelBy) : isEmpty,
      );
    }
    // A day that is over is said by nobody: the next one is another.
    expect(
      (await on(last.addDays(1)))
          .whereType<CancelByProposal>()
          .where((one) => one.before <= last),
      isEmpty,
    );
  });

  group('a subscription that is not used', () {
    late String category;

    setUp(() async {
      category = await store.categories.save(
        const Category(
          name: 'Loisirs',
          kind: CategoryKind.expense,
          nature: CategoryNature.discretionary,
          colour: '#AA5500',
          icon: 'ticket',
        ),
        testChange(),
        language: 'fr',
      );
    });

    Future<String> films({Day? plannedEndOn, int? noticeDays}) => comesBack(
      store,
      accountId: current,
      price: Money(1349, eur),
      first: Day(2026, 10, 5),
      categoryId: category,
      plannedEndOn: plannedEndOn,
      noticeDays: noticeDays,
    );

    Future<void> says(String id, List<(int, UseLevel?)> months) async {
      for (final (month, level) in months) {
        await store.ratings.tellUse(
          id,
          Month(2026, month),
          level == null ? null : Use.level(level),
          testChange(),
        );
      }
    }

    test(
      'is told after two months of never, with the price of a year',
      () async {
        final id = await films();
        await says(id, [(10, .never)]);
        expect(await kinds(), isNot(contains(SuggestionKind.unused)));
        await says(id, [(11, .never)]);
        final told = (await on()).whereType<UnusedProposal>().single;
        expect(
          (told.first, told.last),
          (const Month(2026, 10), const Month(2026, 11)),
        );
        expect(told.impact, Money(16188, eur));
        await says(id, [(11, null)]);
        expect(await kinds(), isNot(contains(SuggestionKind.unused)));
      },
    );

    test('is not told of what the user means to leave, nor once it is not '
        'asked about', () async {
      await says(await films(plannedEndOn: Day(2027, 2, 5)), [
        (10, .never),
        (11, .never),
      ]);
      expect(await kinds(), isNot(contains(SuggestionKind.unused)));
      final id = await films();
      await says(id, [(10, .never), (11, .never)]);
      expect(await kinds(), contains(SuggestionKind.unused));
      await store.series.askUse(id, testChange(), isOn: false);
      expect(await kinds(), isNot(contains(SuggestionKind.unused)));
    });

    test('is never told of what is no choice', () async {
      final id = await films();
      await says(id, [(10, .never), (11, .never)]);
      for (final nature in [CategoryNature.fixed, CategoryNature.essential]) {
        await store.categories.save(
          Category(
            id: category,
            name: 'Santé',
            kind: CategoryKind.expense,
            nature: nature,
            colour: '#AA5500',
            icon: 'ticket',
          ),
          testChange(),
          language: 'fr',
        );
        expect(await kinds(), isNot(contains(SuggestionKind.unused)));
      }
    });

    test('has its last day to cancel told instead, once that is near, also '
        'after one month', () async {
      // It renews on 5 January, and that is told 10 days before.
      final id = await films(noticeDays: 10);
      expect(await kinds(), isNot(contains(SuggestionKind.cancelBy)));
      await says(id, [(11, .never)]);
      expect(await kinds(), contains(SuggestionKind.cancelBy));
      await says(id, [(10, .never)]);
      expect(await kinds(), contains(SuggestionKind.cancelBy));
      expect(await kinds(), isNot(contains(SuggestionKind.unused)));
      await says(id, [(11, .often)]);
      expect(await kinds(), isNot(contains(SuggestionKind.cancelBy)));
    });

    test('says why its last day is told', () async {
      final id = await films(noticeDays: 10);
      await says(id, [(11, .never)]);
      Future<CancelByProposal> told() async =>
          (await on()).whereType<CancelByProposal>().single;
      expect((await told()).isUnused, isTrue);
      await store.series.planEnd(id, Day(2027, 1, 4), testChange());
      expect((await told()).isUnused, isFalse);
    });

    test('is told while its last day to cancel is not', () async {
      final id = await films(noticeDays: 10);
      await says(id, [(10, .never), (11, .never)]);
      expect([
        for (final one in await on(null, {SuggestionKind.cancelBy})) one.kind,
      ], contains(SuggestionKind.unused));
    });

    test('is not told of one whose account is closed', () async {
      final id = await films(noticeDays: 10);
      await says(id, [(10, .never), (11, .never)]);
      await store.accounts.archive(current, testChange());
      expect(await on(), isEmpty);
    });
  });

  group('before a shortfall', () {
    setUp(
      () => comesBack(
        store,
        accountId: current,
        kind: SeriesKind.bill,
        price: Money(200000, eur),
        first: Day(2027, 1, 5),
      ),
    );

    Future<void> moves(String to) => comesBack(
      store,
      accountId: current,
      toAccountId: to,
      kind: SeriesKind.transfer,
      price: Money(15000, eur),
      first: Day(2026, 12, 27),
    );

    test('what goes to savings can wait', () async {
      await moves(savings);
      final told = (await on()).whereType<PutOffProposal>().single;
      expect(told.coming.date.day, Day(2026, 12, 27));
      expect(told.missing.minor, isPositive);
      expect(told.impact, isNull);
    });

    for (final type in AccountType.values) {
      if (type == .savings) continue;
      test(
        'what goes to an account of the type ${type.name} can not',
        () async {
          await moves(await account('Autre', type));
          expect(await kinds(), isNot(contains(SuggestionKind.putOff)));
        },
      );
    }
  });

  group('the charge of a year', () {
    Future<void> insurance(
      Day first, {
      Recurrence? recurrence,
      int minor = 48000,
    }) => comesBack(
      store,
      accountId: current,
      kind: SeriesKind.bill,
      price: Money(minor, eur),
      first: first,
      recurrence: recurrence ?? Yearly(month: first.month, day: first.day),
    );

    for (final (day, isTold) in [
      (Day(2027, 2, 21), false),
      (Day(2027, 2, 22), true),
      (Day(2027, 6, 22), true),
      (Day(2027, 6, 23), false),
    ]) {
      test('due on $day', () async {
        await insurance(day);
        expect(await kinds(), isTold ? [SuggestionKind.yearly] : isEmpty);
      });
    }

    test('that is a small one is left alone', () async {
      await insurance(Day(2027, 4, 15), minor: 500);
      expect(await kinds(), isEmpty);
    });

    test('counts one of three months too, not one of two', () async {
      await insurance(
        Day(2027, 4, 15),
        recurrence: const Monthly(day: 15, every: 2),
      );
      expect(await kinds(), isEmpty);
      await insurance(
        Day(2027, 4, 15),
        recurrence: const Monthly(day: 15, every: 3),
      );
      expect(await kinds(), [SuggestionKind.yearly]);
    });

    test('is asked for once something is set aside no more', () async {
      await insurance(Day(2027, 4, 15));
      final aside = await comesBack(
        store,
        accountId: current,
        toAccountId: savings,
        kind: SeriesKind.transfer,
        price: Money(16000, eur),
        first: Day(2027, 1, 15),
      );
      expect(await kinds(), contains(SuggestionKind.yearly));
      await store.series.end(aside, Day(2027, 4, 14), testChange());
      expect(await kinds(), isNot(contains(SuggestionKind.yearly)));
    });
  });

  group('money that did not come back', () {
    Future<void> lend(int minor, Day day) => store.entries.save([
      Payment(
        accountId: current,
        day: day,
        amount: Money(-minor, eur),
        splits: [Split(amount: Money(-minor, eur))],
        isExpectedBack: true,
      ),
    ], testChange());

    test('is told after thirty days, with all that is open', () async {
      await lend(4500, Day(2026, 12, 10));
      await lend(1200, Day(2026, 12, 20));
      expect(await kinds(Day(2027, 1, 8)), isEmpty);
      final told = (await on(Day(2027, 1, 9)))
          .whereType<AwaitedProposal>()
          .single;
      expect(told.missing, Money(4500, eur));
      expect(told.open, hasLength(2));
      expect(told.total, Money(5700, eur));
      expect(told.impact, isNull);
    });
  });
}
