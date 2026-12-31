import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// Counting a cash account (`LED-010` acceptance 2, `ENG-007` rule 5).
late StoreDatabase _db;
late Store _store;
late String _cash;
int _minute = 0;

Change _change() => changeAt(++_minute);
Money _dinars(int minor) => Money(minor, Currency.of('TND'));

Future<String> _account({
  AccountType type = AccountType.cash,
  int opening = 50000,
  bool isOpeningKnown = true,
}) => _store.accounts.save(
  Account(
    name: 'Caisse',
    type: type,
    country: 'TN',
    opening: _dinars(opening),
    openingDay: today.addDays(-20),
    isOpeningKnown: isOpeningKnown,
  ),
  _change(),
);

Future<String> _pay(int minor, {Day? day, ForeignAmount? foreign}) async =>
    (await _store.entries.save([
      Payment(
        accountId: _cash,
        day: day ?? today,
        amount: _dinars(minor),
        splits: [Split(amount: _dinars(minor))],
        foreign: foreign,
      ),
    ], _change())).single;

Future<AccountBalance> _held([String? account]) async =>
    (await _store.accounts.watchBalances(today).first).singleWhere(
      (held) => held.account.id == (account ?? _cash),
    );

Future<void> _count(int counted, {int? expected, String? account}) async =>
    await _store.counts.save(
      account ?? _cash,
      counted: _dinars(counted),
      expected: _dinars(expected ?? (await _held(account)).balance.minor),
      change: _change(),
    );

Future<List<CashCountRow>> _rows() => _db.select(_db.cashCountTable).get();

Future<List<Entry>> _entries() => _store.entries.watchLatest(limit: 99).first;

void main() {
  setUp(() async {
    _db = StoreDatabase(NativeDatabase.memory());
    addTearDown(_db.close);
    _store = Store(_db);
    await _store.identity.createOwner(owner, _change());
    _cash = await _account();
  });

  // Less than expected goes to untracked cash.
  test('eng_007_v_3', () async {
    await _pay(-6500);
    expect((await _held()).balance, _dinars(43500));
    await _count(40000);

    final untracked = (await _store.categories.watch().first).singleWhere(
      (category) => category.system == SystemCategory.untrackedCash,
    );
    final made = (await _entries()).first as Payment;
    expect(made.amount, _dinars(-3500));
    expect(made.day, today);
    expect(made.splits.single.categoryId, untracked.id);
    expect(made.splits.single.amount, _dinars(-3500));

    final row = (await _rows()).single;
    expect(row.accountId, _cash);
    expect(row.countedOn, today);
    expect((row.countedMinor, row.expectedMinor), (40000, 43500));
    expect(row.adjustmentTransactionId, made.id);

    final held = await _held();
    expect(held.balance, _dinars(40000));
    expect(held.count?.day, today);
    expect(held.count?.counted, _dinars(40000));
  });

  test('more than expected comes in', () async {
    await _count(52000);
    expect(((await _entries()).single as Payment).amount, _dinars(2000));
    expect((await _held()).balance, _dinars(52000));
  });

  test('a count that agrees is kept, and makes no transaction', () async {
    await _count(50000);
    expect(await _entries(), isEmpty);
    expect((await _rows()).single.adjustmentTransactionId, isNull);
    expect((await _held()).count?.counted, _dinars(50000));
  });

  test('nothing in the pocket can be counted too', () async {
    await _count(0);
    expect((await _held()).balance, _dinars(0));
    expect((await _held()).count?.counted, _dinars(0));
  });

  test('an account below zero is brought up to what is there', () async {
    await _pay(-60000);
    await _count(1000);
    expect(((await _entries()).first as Payment).amount, _dinars(11000));
    expect((await _held()).balance, _dinars(1000));
  });

  test('what is dated after today is not in the count', () async {
    await _pay(-7000, day: today.addDays(1));
    await _count(50000);
    expect(await _entries(), hasLength(1));
  });

  test('what the user did not see changed is not counted', () async {
    await _pay(-6500);
    await expectLater(
      _count(40000, expected: 50000),
      throwsA(isA<BalanceMoved>()),
    );
    expect(await _rows(), isEmpty);
    expect(await _entries(), hasLength(1));
    expect((await _held()).count, isNull);
  });

  test('only cash is counted, in its own currency, from zero up', () async {
    final bank = await _account(type: AccountType.current);
    await expectLater(_count(10, account: bank), throwsArgumentError);
    await expectLater(_count(-1), throwsArgumentError);
    await expectLater(_count(largestAmount + 1), throwsArgumentError);
    await expectLater(
      _store.counts.save(
        _cash,
        counted: Money(100, Currency.of('EUR')),
        expected: _dinars(50000),
        change: _change(),
      ),
      throwsArgumentError,
    );
    expect(await _rows(), isEmpty);
    expect(await _entries(), isEmpty);
  });

  // The clock was ahead when it was made. A line of today is then before its
  // opening balance, and would change nothing.
  test('a count that cannot come out right writes nothing', () async {
    final later = await _store.accounts.save(
      Account(
        name: 'Plus tard',
        type: AccountType.cash,
        country: 'TN',
        opening: _dinars(9000),
        openingDay: today.addDays(1),
      ),
      _change(),
    );
    await expectLater(_count(5000, account: later), throwsStateError);
    expect(await _rows(), isEmpty);
    expect(await _entries(), isEmpty);
  });

  // What was counted or stated is a figure in the currency the account had.
  for (final type in [AccountType.cash, AccountType.current]) {
    test('the currency is fixed once a ${type.name} account agreed', () async {
      final id = await _account(type: type);
      expect(await _store.accounts.isCurrencyFixed(id), isFalse);
      if (type == AccountType.cash) {
        await _count(50000, account: id);
      } else {
        await _store.accounts.reconcile(
          id,
          day: today,
          stated: _dinars(50000),
          change: _change(),
        );
      }
      expect(await _entries(), isEmpty);
      expect(await _store.accounts.isCurrencyFixed(id), isTrue);
      await expectLater(
        _store.accounts.save(
          Account(
            id: id,
            name: 'Caisse',
            type: type,
            country: 'FR',
            opening: Money(50000, Currency.of('EUR')),
            openingDay: today.addDays(-20),
          ),
          _change(),
        ),
        throwsA(isA<CurrencyIsFixed>()),
      );
    });
  }

  test('the last count is the one shown', () async {
    await _count(40000);
    await _count(39000);
    expect((await _held()).count?.counted, _dinars(39000));
    expect(await _rows(), hasLength(2));
    final tomorrow = _change();
    await _store.counts.save(
      _cash,
      counted: _dinars(38000),
      expected: _dinars(39000),
      change: Change(
        at: tomorrow.at.add(const Duration(days: 1)),
        today: today.addDays(1),
        newId: tomorrow.newId,
      ),
    );
    expect((await _held()).count, (
      day: today.addDays(1),
      counted: _dinars(38000),
    ));
    final other = await _account();
    expect((await _held(other)).count, isNull);
  });

  test('nothing is confirmed by a count', () async {
    final id = await _pay(-6500);
    await _count(43500);
    expect(
      ((await _store.entries.read(id))! as Payment).status,
      EntryStatus.pending,
    );
    expect(await _store.entries.isReconciled(id), isFalse);
  });

  // It is an entry like any other: the balance follows it, and what was
  // counted stays what it was.
  test('what the count made can be deleted and brought back', () async {
    await _count(40000);
    final made = (await _entries()).single.id!;
    await _store.entries.delete(made, _change());
    expect((await _held()).balance, _dinars(50000));
    expect((await _held()).count?.counted, _dinars(40000));
    await _store.entries.bringBack(made, _change());
    expect((await _held()).balance, _dinars(40000));
  });

  test('an open list hears of a count that made nothing', () async {
    final seen = _store.accounts
        .watchBalances(today)
        .map((all) => all.single.count?.counted);
    final heard = expectLater(seen, emitsInOrder([isNull, _dinars(50000)]));
    await _store.accounts.watchBalances(today).first;
    await _count(50000);
    await heard;
  });

  test('a purchase that waits for a rate is not in the count', () async {
    await _pay(
      0,
      foreign: ForeignAmount(
        original: Money(-1000, Currency.of('USD')),
        status: FxStatus.unconverted,
      ),
    );
    final held = await _held();
    expect((held.unconverted, held.balance), (1, _dinars(50000)));
    await _count(47000);
    expect((await _held()).balance, _dinars(47000));
    expect((await _held()).unconverted, 1);
  });

  group('an entry that a count may have held', () {
    late String made;
    late String bought;
    final before = today.addDays(-2);

    Payment paid(int minor, {String? id, Day? day, String? account}) => Payment(
      id: id,
      accountId: account ?? _cash,
      day: day ?? before,
      amount: _dinars(minor),
      splits: [Split(amount: _dinars(minor))],
    );

    Future<List<ExplainedCount>> asked(Entry entry) =>
        _store.counts.explainedBy(entry);

    Future<int?> booked() async =>
        ((await _store.entries.read(made)) as Payment?)?.amount.minor;

    /// Saves it, and says yes to what is asked.
    Future<List<(Day, int, int)>> yes(Entry entry) async {
      final counts = await asked(entry);
      await _store.entries.save([entry], _change());
      for (final count in counts) {
        await _store.counts.explain(count, _change());
      }
      return [
        for (final count in counts)
          (count.day, count.gap.minor, count.left.minor),
      ];
    }

    // 43,500 was expected and 40,000 counted.
    setUp(() async {
      bought = await _pay(-6500);
      await _count(40000);
      made = (await _rows()).single.adjustmentTransactionId!;
    });

    test('eng_007_v_4', () async {
      expect(await yes(paid(-2000)), [(today, -3500, -1500)]);
      expect(await booked(), -1500);
      expect((await _held()).balance, _dinars(40000));
      final left = (await _store.entries.read(made))! as Payment;
      expect(left.splits.single.amount, _dinars(-1500));
      expect(left.splits.single.source, CategorySource.user);
      expect((await _rows()).single.countedMinor, 40000);
    });

    test('takes the gap away, and no more than the gap', () async {
      expect(await yes(paid(-3000)), [(today, -3500, -500)]);
      expect(await yes(paid(-600)), [(today, -500, 0)]);
      expect(await booked(), isNull);
      expect((await _held()).balance, _dinars(39900));
      // Nothing is left to explain.
      expect(await asked(paid(-100)), isEmpty);
    });

    test('leaves the gap alone once another account paid of it', () async {
      final bank = await _store.accounts.save(
        Account(
          name: 'Banque',
          type: AccountType.current,
          country: 'TN',
          opening: _dinars(0),
          openingDay: before,
        ),
        _change(),
      );
      final gap = (await _store.entries.read(made))! as Payment;
      await _store.entries.save([
        Payment(
          id: gap.id,
          accountId: gap.accountId,
          day: gap.day,
          amount: gap.amount,
          splits: gap.splits,
          cover: (accountId: bank, amount: _dinars(1000)),
        ),
      ], _change());
      expect(await asked(paid(-2000)), isEmpty);
    });

    test('leaves the gap alone with a no', () async {
      await asked(paid(-2000));
      await _store.entries.save([paid(-2000)], _change());
      expect(await booked(), -3500);
      expect((await _held()).balance, _dinars(38000));
    });

    for (final (what, minor, left) in [
      ('a part', -2000, -1500),
      ('all', -3500, 0),
    ]) {
      test('gives $what of the gap back when it is undone', () async {
        final count = (await asked(paid(minor))).single;
        final [id] = await _store.entries.save([paid(minor)], _change());
        await _store.counts.explain(count, _change());
        expect(await booked(), left == 0 ? isNull : left);
        await _store.entries.delete(id, _change());
        await _store.counts.unexplain(count, _change());
        expect(await booked(), -3500);
        expect((await _held()).balance, _dinars(40000));
      });
    }

    for (final second in [-500, -1500]) {
      test(
        'undone, leaves what another one explained since: $second',
        () async {
          final first = (await asked(paid(-2000))).single;
          final [id] = await _store.entries.save([paid(-2000)], _change());
          await _store.counts.explain(first, _change());
          expect(await yes(paid(second)), [(today, -1500, -1500 - second)]);
          await _store.entries.delete(id, _change());
          await _store.counts.unexplain(first, _change());
          expect(await booked(), -3500 - second);
          expect((await _held()).balance, _dinars(40000));
        },
      );
    }

    test('undone, dates nothing that has become money out', () async {
      final count = (await asked(paid(-400))).single;
      await _store.entries.save([paid(-400)], _change());
      await _store.counts.explain(count, _change());
      final left = (await _store.entries.read(made))! as Payment;
      await _store.entries.save([
        Payment(
          id: made,
          accountId: _cash,
          day: left.day,
          amount: _dinars(300),
          splits: [left.splits.single.of(_dinars(300))],
          expiresOn: today.addDays(90),
        ),
      ], _change());
      await _store.counts.unexplain(count, _change());
      final back = (await _store.entries.read(made))! as Payment;
      expect((back.amount.minor, back.expiresOn), (-100, null));
    });

    test('asks nothing of a change', () async {
      Payment slip(int minor, {Day? day}) =>
          paid(minor, id: bought, day: day ?? today);
      for (final entry in [slip(-8000), slip(-8000, day: before)]) {
        expect(await asked(entry), isEmpty);
      }
      await _store.entries.save([slip(-5000)], _change());
      expect(await asked(slip(-7000)), isEmpty);
      expect(await booked(), -3500);
    });

    test('is not asked to make up for an earlier no', () async {
      await _store.entries.save([paid(-2000)], _change());
      expect(await yes(paid(-500)), [(today, -3500, -3000)]);
      expect((await _held()).balance, _dinars(38000));
    });

    test('asks nothing of what was deleted and is typed again', () async {
      await _store.entries.delete(bought, _change());
      expect(await asked(paid(-6500, day: today)), isEmpty);
    });

    for (final came in [1000, 5000]) {
      test('is not misled by $came that came later that day', () async {
        await _pay(came);
        expect(await yes(paid(-2000)), [(today, -3500, -1500)]);
        expect((await _held()).balance, _dinars(40000 + came));
      });
    }

    test('asks nothing once the account is no cash any more', () async {
      final Account(:name, :country, :opening, :openingDay) =
          (await _held()).account;
      await _store.accounts.save(
        Account(
          id: _cash,
          name: name,
          type: AccountType.current,
          country: country,
          opening: opening,
          openingDay: openingDay,
        ),
        _change(),
      );
      expect(await asked(paid(-500)), isEmpty);
    });

    test('is compared with the last count of the day', () async {
      await _count(42000);
      expect(await yes(paid(-400)), [(today, -3500, -3100)]);
      expect((await _held()).balance, _dinars(42000));
    });

    Future<void> change({
      List<Fee> fees = const [],
      ForeignAmount? foreign,
      EntryStatus? status,
    }) async {
      final line = (await _store.entries.read(made))! as Payment;
      await _store.entries.save([
        Payment(
          id: made,
          accountId: line.accountId,
          day: line.day,
          amount: line.amount,
          splits: line.splits,
          note: 'Marché',
          tags: const {'souk'},
          isExpectedBack: true,
          isOccasional: true,
          foreign: foreign,
          fees: fees,
          status: status ?? line.status,
        ),
      ], _change());
    }

    test('keeps what the user added to the line of the count', () async {
      await change();
      expect(await yes(paid(-500)), hasLength(1));
      final kept = (await _store.entries.read(made))! as Payment;
      expect(kept.amount, _dinars(-3000));
      expect(kept.note, 'Marché');
      expect(kept.tags, {'souk'});
      expect(kept.isExpectedBack, isTrue);
      expect(kept.isOccasional, isTrue);
    });

    test('leaves a line alone that is more than a gap', () async {
      await change(
        fees: [Fee(accountId: _cash, amount: _dinars(100))],
      );
      expect(await asked(paid(-500)), isEmpty);
      await change(
        foreign: ForeignAmount(
          original: Money(-1000, Currency.of('EUR')),
          status: FxStatus.realised,
          source: FxSource.user,
          rate: realisedRate(
            from: Money(-1000, Currency.of('EUR')),
            to: _dinars(-3500),
          ),
        ),
      );
      expect(await asked(paid(-500)), isEmpty);
      await change();
      expect(await asked(paid(-500)), hasLength(1));
      await _db.customStatement(
        'UPDATE "transaction" SET status = \'reconciled\' WHERE id = ?',
        [made],
      );
      expect(await asked(paid(-500)), isEmpty);
    });

    test(
      'writes nothing into a gap that the user explained meanwhile',
      () async {
        final count = (await asked(paid(-2000))).single;
        await _store.entries.delete(made, _change());
        await _store.counts.explain(count, _change());
        expect(await booked(), isNull);
      },
    );

    group('and an earlier count', () {
      final early = today.addDays(-5);

      setUp(() async {
        final Change(:at, :newId) = _change();
        final then = Change(at: at, today: early, newId: newId);
        final held = (await _store.accounts.balancesOn(early))
            .firstWhere((one) => one.account.id == _cash);
        await _store.counts.save(
          _cash,
          counted: held.balance - _dinars(1000),
          expected: held.balance,
          change: then,
        );
      });

      test('ask about the first one that can have held it', () async {
        final old = paid(-400, day: early);
        expect(await yes(old), [(early, -1000, -600)]);
        expect(await yes(paid(-400)), [(today, -3500, -3100)]);
      });

      test('ask nothing once the later one is right without a yes', () async {
        final old = paid(-700, day: early);
        final [id] = await _store.entries.save([old], _change());
        await _pay(-300, day: early);
        await _count(30000);
        await _store.entries.delete(id, _change());
        expect(await asked(old), isEmpty);
      });

      test('ask nothing of cash that arrives between the two', () async {
        final drawn = Transfer(
          fromId: await _account(type: AccountType.current),
          toId: _cash,
          day: early,
          arrivalDay: today,
          sent: _dinars(1000),
          received: _dinars(1000),
          fees: [Fee(accountId: _cash, amount: _dinars(300))],
        );
        expect(await asked(drawn), isEmpty);
      });
    });

    test('asks nothing when it cannot have been in the count', () async {
      final bank = await _account(type: AccountType.current);
      for (final entry in [
        paid(-2000, day: today.addDays(1)),
        // The opening balance holds what is older.
        paid(-2000, day: today.addDays(-21)),
        paid(-2000, account: bank),
        // Money that came in makes more missing, not less.
        paid(2000),
        Payment(
          accountId: _cash,
          day: before,
          amount: _dinars(0),
          splits: [Split(amount: _dinars(0))],
          foreign: ForeignAmount(
            original: Money(-1000, Currency.of('USD')),
            status: FxStatus.unconverted,
          ),
        ),
      ]) {
        expect(await asked(entry), isEmpty);
      }
      expect(await asked(paid(-2000, day: today)), hasLength(1));
      expect(await asked(paid(-2000, day: today.addDays(-20))), hasLength(1));
    });

    test('money too much is explained by what came in', () async {
      final other = await _account();
      await _count(52000, account: other);
      expect(await asked(paid(-500, account: other)), isEmpty);
      final count = (await asked(paid(500, account: other))).single;
      expect((count.gap, count.left), (_dinars(2000), _dinars(1500)));
      expect(count.accountId, other);
    });

    test(
      'a withdrawal and the fee of a purchase change the cash too',
      () async {
        final bank = await _account(type: AccountType.current);
        Transfer moved({required bool toCash, List<Fee> fees = const []}) =>
            Transfer(
              fromId: toCash ? bank : _cash,
              toId: toCash ? _cash : bank,
              day: before,
              sent: _dinars(1000),
              received: _dinars(1000),
              fees: fees,
            );
        final fee = Fee(accountId: _cash, amount: _dinars(300));
        expect(await asked(moved(toCash: true)), isEmpty);
        expect(await yes(moved(toCash: false)), [(today, -3500, -2500)]);
        expect(await yes(moved(toCash: false, fees: [fee])), [
          (today, -2500, -1200),
        ]);
        expect((await _held()).balance, _dinars(40000));
        // The cash arrives after the count.
        final late = Transfer(
          fromId: _cash,
          toId: await _account(),
          day: before,
          arrivalDay: today.addDays(1),
          sent: _dinars(200),
          received: _dinars(200),
        );
        expect((await asked(late)).single.accountId, _cash);
      },
    );

    test('what the user explained since is left to them', () async {
      final food = (await _store.categories.watch().first).firstWhere(
        (category) => category.system == null,
      );
      final entry = (await _store.entries.read(made))! as Payment;
      Future<void> write(List<Split> splits) => _store.entries.save([
        Payment(
          id: made,
          accountId: _cash,
          day: entry.day,
          amount: entry.amount,
          splits: splits,
        ),
      ], _change());
      await write([
        entry.splits.single.of(_dinars(-1000)),
        Split(amount: _dinars(-2500), categoryId: food.id),
      ]);
      expect(await asked(paid(-2000)), isEmpty);
      await write([Split(amount: entry.amount, categoryId: food.id)]);
      expect(await asked(paid(-2000)), isEmpty);
      await write(entry.splits);
      expect(await asked(paid(-2000)), hasLength(1));
      await _store.entries.delete(made, _change());
      expect(await asked(paid(-2000)), isEmpty);
    });

    test('the first count with something to explain is asked about', () async {
      Future<void> later(int days, int counted) async {
        final change = _change();
        final day = today.addDays(days);
        await _store.counts.save(
          _cash,
          counted: _dinars(counted),
          expected: (await _store.accounts.balancesOn(day))
              .singleWhere((held) => held.account.id == _cash)
              .balance,
          change: Change(
            at: change.at.add(Duration(days: days)),
            today: day,
            newId: change.newId,
          ),
        );
      }

      await later(1, 40000);
      await later(2, 39000);
      final day = today.addDays(1);
      expect(await asked(paid(-700)), [
        isA<ExplainedCount>().having((one) => one.day, 'day', today),
      ]);
      expect(await yes(paid(-700, day: day)), [
        (today.addDays(2), -1000, -300),
      ]);
      expect(await booked(), -3500);
    });
  });
}
