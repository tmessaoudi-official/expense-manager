import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// An account whose card must be used each month (`LED-018`), and which card to
/// pay with (`LED-019`). Today is 22 December 2026.
void main() {
  late Store store;
  late String bank;
  late String free;
  late String cash;
  late String food;
  late String bankFees;
  var minute = 0;
  final euro = Currency.of('EUR');
  Money euros(int minor) => Money(minor, euro);
  Change change([Day? on]) {
    final all = changeAt(++minute);
    return Change(at: all.at, today: on ?? today, newId: all.newId);
  }

  Account account(
    String name, {
    String? id,
    AccountType type = .current,
    int opening = 100000,
    MonthlyUse? use,
    Money? fee,
    AccountLimits? limits,
    String? owner,
  }) => Account(
    id: id,
    name: name,
    type: type,
    country: 'FR',
    opening: euros(opening),
    openingDay: Day(2025, 1, 1),
    monthlyUse: use,
    monthlyFee: fee,
    limits: limits,
    owner: owner,
  );

  Future<String> pay(
    Day day,
    int minor, {
    String? id,
    String? from,
    String? payee = 'Carrefour',
    String? categoryId,
    bool? isByCard,
    String? label,
    Cover? cover,
  }) async => (await store.entries.save([
    Payment(
      id: id,
      accountId: from ?? free,
      day: day,
      amount: euros(minor),
      splits: [
        Split(
          amount: euros(minor),
          categoryId: categoryId ?? food,
          source: .user,
        ),
      ],
      payee: payee,
      rawText: label,
      isByCard: isByCard,
      cover: cover,
    ),
  ], change())).single;

  Future<UsedCard> used([Day? on, String? id]) async => [
    for (final one in await store.cards.usedOn(on ?? today))
      if (one.account.id == (id ?? free)) one,
  ].single;

  setUp(() async {
    store = Store(StoreDatabase(NativeDatabase.memory()));
    addTearDown(store.close);
    minute = 0;
    await store.identity.createOwner(owner, change());
    bank = await store.accounts.save(account('Main'), change());
    free = await store.accounts.save(
      account('Free', use: .purchase, fee: euros(900)),
      change(),
    );
    cash = await store.accounts.save(account('Cash', type: .cash), change());
    final all = await store.categories.all();
    String keyed(String key) => all.firstWhere((one) => one.nameKey == key).id!;
    food = keyed('food.groceries');
    bankFees = keyed('money.bank_fees');
  });

  group('the rule of an account', () {
    test('is kept with what a month without it costs', () async {
      final kept = (await store.accounts.read(free))!;
      expect(
        (kept.monthlyUse, kept.monthlyFee),
        (MonthlyUse.purchase, euros(900)),
      );
      final other = (await store.accounts.read(bank))!;
      expect((other.monthlyUse, other.monthlyFee), (null, null));
    });

    for (final type in AccountType.values) {
      final may = <AccountType>{.current, .card, .wallet}.contains(type);
      test('a ${type.name} ${may ? 'keeps' : 'loses'} it', () async {
        await store.accounts.sayUsed(free, today, change());
        await store.accounts.save(
          account('F', id: free, type: type, use: .purchase, fee: euros(900)),
          change(),
        );
        final kept = (await store.accounts.read(free))!;
        expect((
          kept.monthlyUse,
          kept.monthlyFee,
          kept.saidUsedOn,
        ), may ? (MonthlyUse.purchase, euros(900), today) : (null, null, null));
      });
    }

    test('without it, the cost and the word of the user go', () async {
      await store.accounts.sayUsed(free, today, change());
      await store.accounts.save(
        account('Free', id: free, fee: euros(900)),
        change(),
      );
      final kept = (await store.accounts.read(free))!;
      expect(
        (kept.monthlyUse, kept.monthlyFee, kept.saidUsedOn),
        (null, null, null),
      );
    });

    test('a cost is above zero and in the currency of the account', () async {
      for (final fee in [euros(0), euros(-1), Money(900, Currency.of('TND'))]) {
        await expectLater(
          store.accounts.save(
            account('Free', id: free, use: .purchase, fee: fee),
            change(),
          ),
          throwsArgumentError,
        );
      }
    });

    test('a form of the account does not take back what was said', () async {
      await store.accounts.sayUsed(free, today, change());
      await store.accounts.save(
        account('Free of charge', id: free, use: .purchase),
        change(),
      );
      expect((await store.accounts.read(free))!.saidUsedOn, today);
      await store.accounts.sayUsed(free, null, change());
      expect((await store.accounts.read(free))!.saidUsedOn, isNull);
    });
  });

  group('whether it was used', () {
    test('only the accounts that ask for it and are in use say it', () async {
      expect(
        [for (final one in await store.cards.usedOn(today)) one.account.id],
        [free],
      );
      await store.accounts.archive(free, change());
      expect(await store.cards.usedOn(today), isEmpty);
    });

    test('by a purchase by card, and not by one of another month', () async {
      await pay(Day(2026, 11, 30), -1200, isByCard: true);
      expect((await used()).use.isDone, isFalse);
      final one = await pay(Day(2026, 12, 4), -1200, isByCard: true);
      final UsedCard(:account, :use, :by, :unknown) = await used();
      expect((account.id, use.isDone, use.by), (free, true, one));
      expect((by!.id, unknown.length), (one, 0));
    });

    test('one that is not said is asked about, and the answer holds', () async {
      final one = await pay(Day(2026, 12, 3), -1200);
      final before = await used();
      expect((before.use.isDone, before.by), (false, null));
      expect([for (final one in before.unknown) one.id], [one]);
      await store.cards.answer(one, change(), isByCard: true);
      expect((await used()).by!.id, one);
      final next = Day(2027, 1, 5);
      final other = await pay(next, -800);
      expect((await used(next)).by!.id, other);
      await store.cards.answer(one, change(), isByCard: null);
      expect((await used(next)).use.isDone, isFalse);
    });

    test('the text of the bank tells, whoever was paid', () async {
      await pay(Day(2026, 12, 3), -4000, payee: null, label: 'PRLV SEPA EDF');
      await pay(Day(2026, 12, 3), -4000, payee: null, label: 'CB RETRAIT DAB');
      final before = await used();
      expect((before.use.isDone, before.unknown.length), (false, 0));
      final one = await pay(
        Day(2026, 12, 5),
        -4000,
        payee: null,
        label: 'CB CARREFOUR',
      );
      expect((await used()).by!.id, one);
    });

    test('a fee of the bank, a refund and a transfer are none', () async {
      await pay(Day(2026, 12, 3), -900, categoryId: bankFees, isByCard: true);
      await pay(Day(2026, 12, 3), 900, isByCard: true);
      await store.entries.save([
        Transfer(
          fromId: free,
          toId: bank,
          day: Day(2026, 12, 4),
          sent: euros(500),
          received: euros(500),
          fees: [Fee(accountId: free, amount: euros(100))],
        ),
      ], change());
      final now = await used();
      expect((now.use.isDone, now.unknown.length), (false, 0));
    });

    test('money taken from a machine, where the rule takes it', () async {
      final taken = (await store.entries.save([
        Transfer(
          fromId: free,
          toId: cash,
          day: Day(2026, 12, 4),
          sent: euros(5000),
          received: euros(5000),
        ),
      ], change())).single;
      expect((await used()).use.isDone, isFalse);
      await store.accounts.save(
        account('Free', id: free, use: .purchaseOrWithdrawal),
        change(),
      );
      final now = await used();
      expect((now.use.isDone, now.by!.id), (true, taken));
    });

    test('what it covers of a purchase of another account counts', () async {
      final one = await pay(
        Day(2026, 12, 4),
        -3200,
        from: bank,
        cover: (accountId: free, amount: euros(700)),
      );
      expect([for (final one in (await used()).unknown) one.id], [one]);
      await store.cards.answer(one, change(), isByCard: true);
      expect((await used()).by!.id, one);
    });

    test('a purchase that waits for its rate is one', () async {
      final one = (await store.entries.save([
        Payment(
          accountId: free,
          day: Day(2026, 12, 4),
          amount: euros(0),
          splits: [Split(amount: euros(0))],
          foreign: ForeignAmount(
            original: Money(-100000, Currency.of('TND')),
            status: .unconverted,
          ),
          isByCard: true,
        ),
      ], change())).single;
      expect((await used()).by!.id, one);
    });

    test('what takes off money that has passed is none', () async {
      await store.entries.save([
        Payment(
          accountId: free,
          day: Day(2026, 12, 4),
          amount: euros(-500),
          splits: [Split(amount: euros(-500))],
          expiresOn: Day(2026, 12, 1),
          isByCard: true,
        ),
      ], change());
      final now = await used();
      expect((now.use.isDone, now.unknown.length), (false, 0));
    });

    test('what the user said holds for that month only', () async {
      await store.accounts.sayUsed(free, Day(2026, 12, 7), change());
      expect((await used(Day(2026, 12, 31))).use.isDone, isTrue);
      expect((await used(Day(2027, 1, 1))).use.isDone, isFalse);
    });

    test('a bill has its own answer, whoever else is paid', () async {
      // A phone at Orange by card, and the bill of Orange from the account.
      await pay(Day(2026, 11, 4), -30000, payee: 'Orange', isByCard: true);
      final (:id, undo: _) = await store.series.create(
        (
          name: 'Phone',
          kind: .bill,
          categoryId: null,
          isReminderOn: true,
          leadDays: 1,
          isAutopay: false,
          noticeDays: null,
          commitmentEndsOn: null,
          plannedEndOn: null,
          isCountedOn: false,
          isEstimateCounted: true,
          isUseAsked: false,
        ),
        (
          first: Day(2026, 12, 9),
          recurrence: const Monthly(day: 9),
          price: euros(2000),
          accountId: free,
          toAccountId: null,
          payee: 'Orange',
          isAmountVariable: false,
          careful: null,
          isChargeUnknown: false,
          trial: null,
        ),
        change(),
      );
      final bill = await pay(Day(2026, 12, 9), -2000, payee: 'Orange');
      expect([for (final one in (await used()).unknown) one.id], [bill]);
      expect(
        await store.cards.lastAnswer(
          free,
          on: today,
          today: today,
          payee: 'orange',
        ),
        isTrue,
      );
      expect(
        await store.cards.lastAnswer(
          free,
          on: today,
          today: today,
          payee: 'Orange',
          seriesId: id,
        ),
        isNull,
      );
      await store.cards.answer(bill, change(), isByCard: false);
      final later = Day(2027, 1, 9);
      await pay(later, -2000, payee: 'Orange');
      final now = await used(later);
      expect((now.use.isDone, now.unknown.length), (false, 0));
      expect(
        await store.cards.lastAnswer(
          free,
          on: later,
          today: later,
          payee: 'Orange',
          seriesId: id,
        ),
        isFalse,
      );
    });

    test('the last answer leaves out the entry that is changed', () async {
      final one = await pay(Day(2026, 12, 4), -500, isByCard: false);
      Future<bool?> last({String? but}) => store.cards.lastAnswer(
        free,
        on: today,
        today: today,
        payee: 'Carrefour',
        but: but,
      );
      expect((await last(), await last(but: one)), (false, null));
    });
  });

  group('which card', () {
    Future<String> which({
      Day? day,
      int? amount,
      String? payee,
      String? category,
      String? but,
      String? of,
    }) async {
      final names = {
        for (final one in await store.accounts.watch().first) one.id: one.name,
      };
      final all = await store.cards.paying(
        accountId: of ?? bank,
        day: day ?? today,
        today: today,
        payee: payee,
        categoryIds: {?category},
        but: but,
      );
      return [
        for (final (:id, :reasons, :isFirst) in whichCard(
          [for (final one in all) one.pays],
          day: day ?? today,
          today: today,
          amount: amount == null ? null : euros(amount),
        ))
          [
            names[id],
            if (isFirst) '!',
            for (final reason in reasons)
              switch (reason) {
                LostAfter(:final left, :final until) =>
                  ' lost ${left.minor} $until',
                MustBeUsed(:final fee) => ' use ${fee?.minor}',
                PaysThatDay(:final left) => ' day ${left.minor}',
                WorksOnlyAt(:final place) => ' at $place',
                PaysNothing(:final reason) => ' nothing ${reason.name}',
                NeverPaidSuch() => ' never',
                PaysLess(:final pays) => ' less ${pays.minor}',
              },
          ].join(),
      ].join(', ');
    }

    test('the one that must be used comes first until it is', () async {
      expect(await which(), 'Free! use 900, Main, Cash');
      final one = await pay(Day(2026, 12, 4), -500, isByCard: true);
      expect(await which(), 'Main, Free, Cash');
      // The form of that entry: it is not there yet.
      expect(await which(but: one), 'Free! use 900, Main, Cash');
    });

    test('a month that is over asks for nothing', () async {
      expect(await which(day: Day(2026, 11, 30)), 'Main, Free, Cash');
    });

    test('only the accounts that can pay, of the same person', () async {
      await store.accounts.save(account('Hers', owner: 'Léa'), change());
      await store.accounts.save(account('Saved', type: .savings), change());
      await store.accounts.save(account('Owed', type: .loan), change());
      final old = await store.accounts.save(account('Old'), change());
      await store.accounts.archive(old, change());
      await store.accounts.save(
        Account(
          name: 'Dinars',
          type: .current,
          country: 'TN',
          opening: Money(100000, Currency.of('TND')),
          openingDay: Day(2025, 1, 1),
        ),
        change(),
      );
      await store.accounts.save(
        Account(
          name: 'Blocked',
          type: .current,
          country: 'FR',
          opening: euros(5000),
          openingDay: Day(2025, 1, 1),
          convertibility: .blocked,
        ),
        change(),
      );
      expect(await which(), 'Free! use 900, Main, Cash');
    });

    test('a meal card for what it paid before, and not for the rest', () async {
      final meal = await store.accounts.save(
        account(
          'Meal',
          type: .card,
          opening: 0,
          limits: AccountLimits(
            beyond: .rest,
            restAccountId: bank,
            dayMostMinor: 2500,
            expiry: const ExpiresAfter(1, .month),
          ),
        ),
        change(),
      );
      await store.entries.save([
        Payment(
          accountId: meal,
          day: Day(2026, 12, 1),
          amount: euros(6000),
          splits: [Split(amount: euros(6000))],
          expiresOn: Day(2027, 1, 31),
        ),
      ], change());
      const others = 'Free! use 900, Main, Cash';
      expect(
        await which(category: food),
        '$others, Meal lost 6000 2027-01-31 day 2500 never',
      );
      final lunch = await pay(today, -1500, from: meal);
      expect(
        await which(category: food),
        'Meal! lost 4500 2027-01-31 day 1000, Free! use 900, Main, Cash',
      );
      // The same, while that lunch is changed: it is the only one it paid.
      expect(
        await which(category: food, but: lunch),
        '$others, Meal lost 6000 2027-01-31 day 2500 never',
      );
      expect(
        await which(),
        '$others, Meal lost 4500 2027-01-31 day 1000 never',
      );
    });

    test('a card of one shop is for that shop', () async {
      final gift = await store.accounts.save(
        account(
          'Gift',
          type: .wallet,
          opening: 5000,
          limits: const AccountLimits(beyond: .stop, onlyAt: 'Fnac'),
        ),
        change(),
      );
      await pay(Day(2026, 12, 2), -2000, from: gift, payee: 'Fnac');
      expect(
        await which(payee: 'fnac '),
        'Free! use 900, Gift! at Fnac, Main, Cash',
      );
      expect(
        await which(payee: 'Darty', category: food),
        'Free! use 900, Main, Cash, Gift at Fnac never',
      );
      expect(
        await which(payee: 'Fnac', amount: 4000),
        'Free! use 900, Main, Cash, Gift less 3000 at Fnac',
      );
    });
  });
}
