import 'dart:math';

import 'package:engines/engines.dart' hide Series;
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart' hide changeAt, today;
import 'ledger.dart' as ledger;

/// The rule for the last day of what arrives, and what became of what passed
/// it (`LED-015` acceptances 7 to 11).
void main() {
  late Store store;
  late String bank;
  late String card;
  var minute = 0;
  var today = Day(2026, 12, 22);
  final eur = Currency.of('EUR');
  Money euros(int minor) => Money(minor, eur);
  Change change() {
    final made = ledger.changeAt(++minute);
    return Change(at: made.at, today: today, newId: made.newId);
  }

  // The end of February of the year after.
  const february = ExpiresEachYear(month: 2, day: 31, yearsAfter: 1);
  const rule = AccountLimits(expiry: february, beyond: .stop);
  final end = Day(2027, 2, 28);
  final then = Day(2028, 2, 29);

  Future<String> account(
    String name, {
    int opening = 0,
    String? id,
    AccountLimits? limits,
    Day? until,
    Day? since,
    bool isOpeningKnown = true,
    Currency? currency,
  }) => store.accounts.save(
    Account(
      id: id,
      name: name,
      type: .current,
      country: 'FR',
      opening: Money(opening, currency ?? eur),
      openingDay: since ?? Day(2026, 12, 1),
      isOpeningKnown: isOpeningKnown,
      limits: limits,
      openingExpiresOn: until,
    ),
    change(),
  );

  Future<String> save(Entry entry) async =>
      (await store.entries.save([entry], change())).single;

  Future<String> moved(int minor, Day day, {Day? until}) => save(
    Payment(
      accountId: card,
      day: day,
      amount: euros(minor),
      splits: [Split(amount: euros(minor))],
      expiresOn: until,
    ),
  );

  Future<LimitedToday> of() async =>
      (await store.accounts.watchLimited(today).first).singleWhere(
        (one) => one.account.id == card,
      );

  Future<List<String>> left() async {
    final LimitedToday(:days) = await of();
    String say(LeftUntil one) =>
        '${one.on} ${one.left.minor}'
        '${one.keptBefore.isZero ? '' : ' (${one.keptBefore.minor})'}';
    return [
      for (final one in days.open) say(one),
      for (final one in days.passed) 'passed ${say(one)}',
    ];
  }

  Future<int> balance() async => (await of()).balance.minor;

  Future<PassedUndo> answer(Day day, {int? kept, Day? until}) =>
      store.expiries.answer(
        card,
        day,
        kept: kept == null ? null : euros(kept),
        until: until,
        note: 'Non utilisé à temps',
        change: change(),
      );

  setUp(() async {
    store = Store(StoreDatabase(memory()));
    addTearDown(store.close);
    minute = 0;
    today = Day(2026, 12, 22);
    await store.identity.createOwner(owner, change());
    bank = await account('Bank', opening: 100000);
    card = await account('Card', limits: rule);
  });

  group('the rule', () {
    test('is a limit by itself, and is kept', () async {
      for (final one in const [
        february,
        ExpiresEachYear(month: 12, day: 5),
        ExpiresAfter(90, .day),
        ExpiresAfter(3, .month),
        ExpiresAfter(1, .year),
      ]) {
        final id = await account(
          'One',
          limits: AccountLimits(expiry: one, beyond: .stop),
        );
        expect((await store.accounts.read(id))!.limits!.expiry, one);
      }
      for (final wrong in const [
        ExpiresEachYear(month: 13, day: 1),
        ExpiresEachYear(month: 1, day: 0),
        ExpiresAfter(21, .year),
      ]) {
        await expectLater(
          account(
            'One',
            limits: AccountLimits(expiry: wrong, beyond: .stop),
          ),
          throwsArgumentError,
        );
      }
      expect(
        () => account('One', limits: const AccountLimits(beyond: .stop)),
        throwsArgumentError,
      );
    });

    test('stops no purchase, whatever the account holds', () async {
      final on = (await store.accounts.limitsOn(card, today))!;
      expect(on.shareOf(euros(5000), today).rest, euros(0));
    });

    test('stays when the account that paid the rest is put away', () async {
      await account(
        'Card',
        id: card,
        limits: AccountLimits(
          expiry: february,
          beyond: .rest,
          restAccountId: bank,
        ),
      );
      await store.accounts.archive(bank, change());
      final alone = (await store.accounts.limitsOn(card, today))!.limits;
      expect((alone.beyond, alone.expiry), (BeyondLimit.stop, february));
    });

    test('dates what a series pays, both ways in', () async {
      today = Day(2027, 1, 6);
      final day = Day(2027, 1, 5);
      for (final to in [null, card]) {
        final (:id, undo: _) = await store.series.create(
          (
            kind: to == null ? .income : .transfer,
            name: null,
            categoryId: null,
            isAutopay: true,
            noticeDays: null,
            commitmentEndsOn: null,
            plannedEndOn: null,
            isReminderOn: true,
            leadDays: 3,
            isCountedOn: true,
            isEstimateCounted: true,
            isUseAsked: true,
          ),
          (
            first: day,
            recurrence: const Monthly(day: 5),
            price: euros(15000),
            accountId: to == null ? card : bank,
            toAccountId: to,
            payee: to == null ? 'Smile' : null,
            isAmountVariable: false,
            careful: null,
            isChargeUnknown: false,
            trial: null,
          ),
          change(),
        );
        await store.series.pay(id, day, on: day, change: change());
      }
      expect(await left(), ['$then 30000']);
    });

    test('dates a starting balance that is given later', () async {
      card = await account(
        'Later',
        limits: rule,
        isOpeningKnown: false,
        since: Day(2026, 12, 20),
      );
      await moved(1000, Day(2025, 11, 3));
      await store.accounts.startFrom(card, euros(4000), change());
      // It was there before the first entry.
      final read = (await store.accounts.read(card))!;
      expect(read.openingExpiresOn, Day(2026, 2, 28));
    });

    test('dates no starting balance that is a debt', () async {
      card = await account('Later', limits: rule, isOpeningKnown: false);
      await store.accounts.startFrom(card, euros(-4000), change());
      final read = (await store.accounts.read(card))!;
      expect(read.openingExpiresOn, isNull);
    });

    test('dates what a file brings, a transfer too', () async {
      card = await account('Card', limits: rule);
      final out = await save(
        Payment(
          accountId: bank,
          day: Day(2026, 12, 20),
          amount: euros(-5000),
          splits: [Split(amount: euros(-5000))],
        ),
      );
      final seen = await store.imports.judge(card, [
        StatementLine(
          line: 1,
          day: Day(2026, 12, 21),
          amount: euros(5000),
          label: 'RECHARGE',
        ),
      ]);
      await store.imports.save(
        StatementImport(
          accountId: card,
          fileName: 'releve.csv',
          sha256: 'one',
          lines: [(seen: seen.single, choice: JoinTransfer(out))],
        ),
        change(),
      );
      expect(await left(), ['$end 5000']);
    });
  });

  group('what was there before the rule', () {
    setUp(() async {
      // A balance of the year, one of the year before, and what is used.
      card = await account('Old', opening: 6000, since: Day(2025, 11, 1));
      await moved(4000, Day(2026, 5, 2));
      await moved(-1000, Day(2026, 6, 2));
    });

    Future<void> rules(ExpiryRule? expiry) async {
      final now = (await store.accounts.read(card))!;
      await account(
        'Old',
        id: card,
        opening: now.opening.minor,
        since: now.openingDay,
        until: now.openingExpiresOn,
        limits: AccountLimits(expiry: expiry, onlyAt: 'x', beyond: .stop),
      );
    }

    Future<List<int>> asked({ExpiryRule? before}) async {
      final what = await store.expiries.toDate(
        card,
        today: today,
        before: before,
      );
      return [what.undated.minor, what.redated.minor, what.passed.minor];
    }

    test('is dated at once when the user agrees, and back', () async {
      await rules(february);
      expect(await left(), isEmpty);
      // The balance of 2025 passed in February: the purchase of June was then
      // paid with the money of the year.
      expect(await asked(), [9000, 0, 6000]);
      final what = await store.expiries.toDate(card, today: today);
      final undo = await store.expiries.date(card, what, change());
      expect(await left(), ['$end 3000', 'passed 2026-02-28 6000']);
      expect(await asked(), [0, 0, 0]);
      await store.expiries.undate(card, undo, change());
      expect(await left(), isEmpty);
      expect(await asked(), [9000, 0, 6000]);
    });

    test('changes with the rule, but not once it has passed', () async {
      await rules(february);
      final what = await store.expiries.toDate(card, today: today);
      await store.expiries.date(card, what, change());
      const march = ExpiresEachYear(month: 3, day: 31, yearsAfter: 1);
      await rules(march);
      expect(await asked(before: february), [0, 3000, 0]);
      final more = await store.expiries.toDate(
        card,
        today: today,
        before: february,
      );
      final undo = await store.expiries.date(card, more, change());
      expect(await left(), ['2027-03-31 3000', 'passed 2026-02-28 6000']);
      // What was changed since is left as it is.
      final entry = (await store.entries.readAll()).firstWhere(
        (one) => one.day == Day(2026, 5, 2),
      ) as Payment;
      await save(
        Payment(
          id: entry.id,
          accountId: card,
          day: entry.day,
          amount: entry.amount,
          splits: entry.splits,
          expiresOn: today,
        ),
      );
      await store.expiries.undate(card, undo, change());
      expect(await left(), ['$today 3000', 'passed 2026-02-28 6000']);
      // No rule: each keeps its day.
      await rules(null);
      expect(await asked(before: march), [0, 0, 0]);
    });

    test('and one that the user chose stays', () async {
      await moved(500, Day(2026, 12, 2), until: today);
      await rules(february);
      expect(await asked(before: february), [9000, 0, 6000]);
    });
  });

  group('what has passed', () {
    setUp(() async {
      await moved(6000, Day(2026, 12, 2), until: end);
      await moved(4000, Day(2027, 1, 2), until: then);
      today = Day(2027, 3, 4);
    });

    test('is kept whole, and asked about again', () async {
      expect(await left(), ['$then 4000', 'passed $end 6000']);
      final undo = await answer(end, until: then);
      expect(await left(), ['$then 10000 (6000)']);
      expect(await balance(), 10000);
      expect(
        [for (final one in (await of()).kept) (one.amount.minor, one.until)],
        [(6000, then)],
      );
      await store.expiries.undo(undo, change());
      expect(await left(), ['$then 4000', 'passed $end 6000']);
      await answer(end, until: then);
      today = Day(2028, 3, 1);
      expect(await left(), ['passed $then 10000 (6000)']);
      await answer(then, until: Day(2029, 2, 28));
      expect(await left(), ['2029-02-28 10000 (10000)']);
    });

    test('is removed with one expense of the day after', () async {
      final undo = await answer(end, kept: 0);
      expect(await left(), ['$then 4000']);
      expect(await balance(), 4000);
      final off = (await store.entries.readAll()).last as Payment;
      expect(
        (off.day, off.amount.minor, off.expiresOn, off.note),
        (Day(2027, 3, 1), -6000, end, 'Non utilisé à temps'),
      );
      await store.expiries.undo(undo, change());
      expect(await left(), ['$then 4000', 'passed $end 6000']);
    });

    test('is kept in part, in one change', () async {
      final undo = await answer(end, kept: 2500, until: then);
      expect(await left(), ['$then 6500 (2500)']);
      expect(await balance(), 6500);
      await store.expiries.undo(undo, change());
      expect(await left(), ['$then 4000', 'passed $end 6000']);
      expect(await balance(), 10000);
    });

    test('takes no other answer', () async {
      for (final (kept, until, wrong) in [
        (6001, then, throwsA(isA<PassedChanged>())),
        (0, then, throwsArgumentError),
        (null, null, throwsArgumentError),
        (-1, then, throwsArgumentError),
        (null, Day(2027, 3, 3), throwsArgumentError),
      ]) {
        await expectLater(answer(end, kept: kept, until: until), wrong);
      }
      await answer(end, until: then);
      await expectLater(
        answer(end, until: then),
        throwsA(isA<PassedChanged>()),
      );
      expect(await balance(), 10000);
    });

    test('is not removed on a day that a statement confirmed', () async {
      await store.accounts.reconcile(
        card,
        day: Day(2027, 3, 2),
        stated: euros(10000),
        change: change(),
      );
      await answer(end, kept: 0);
      final off = (await store.entries.readAll()).last;
      expect(off.day, Day(2027, 3, 3));
    });

    test('was taken off by the bank already', () async {
      Future<String?> found() async =>
          (await store.expiries.takenOffBy(card, end, today))?.id;
      await moved(-5999, Day(2027, 3, 1));
      await moved(5999, Day(2027, 3, 1), until: then);
      expect(await found(), isNull);
      final line = await moved(-6000, Day(2027, 3, 1));
      // What had not passed went first: the app cannot tell yet.
      expect(await left(), ['passed $end 4000']);
      expect(await found(), line);
      // Another purchase of that day changes nothing.
      final coffee = await moved(-1, Day(2027, 3, 1));
      expect(await found(), line);
      await store.entries.delete(coffee, change());
      final first = await store.expiries.nameTakenOff(line, end, change());
      expect(await left(), ['$then 4000']);
      await store.expiries.undo(first, change());
      // Without it, that much would not have been left.
      final other = await moved(-1000, Day(2027, 2, 20));
      expect(await found(), isNull);
      await store.entries.delete(other, change());
      await moved(6000, Day(2027, 3, 1), until: then);
      expect(await left(), ['$then 4000', 'passed $end 6000']);
      expect(await found(), line);
      final undo = await store.expiries.nameTakenOff(line, end, change());
      expect(await left(), ['$then 10000']);
      // Nothing has passed any more, so nothing is asked.
      await expectLater(found(), throwsA(isA<PassedChanged>()));
      await store.expiries.undo(undo, change());
      expect(await left(), ['$then 4000', 'passed $end 6000']);
    });

    test('was kept until another day, or not at all', () async {
      await answer(end, until: then);
      final id = (await of()).kept.single.id;
      final later = Day(2028, 12, 31);
      final undo = await store.expiries.changeKept(id, later, change());
      expect(await left(), ['$then 4000', '$later 6000 (6000)']);
      await store.expiries.undo(undo, change());
      expect(await left(), ['$then 10000 (6000)']);
      await expectLater(
        store.expiries.changeKept(id, end, change()),
        throwsArgumentError,
      );
      final gone = await store.expiries.forgetKept(id, change());
      expect(await left(), ['$then 4000', 'passed $end 6000']);
      await store.expiries.undo(gone, change());
      expect(await left(), ['$then 10000 (6000)']);
    });

    test('is asked about later', () async {
      Future<int> asked() async => (await of()).askedOn(today).length;
      expect(await asked(), 1);
      await store.reminders.putOffPassed(
        card,
        end,
        until: Day(2027, 3, 11),
        change: change(),
      );
      expect(await asked(), 0);
      today = Day(2027, 3, 11);
      expect(await asked(), 1);
    });

    test('gives back what a purchase typed late had used', () async {
      await answer(end, kept: 0);
      expect(await store.expiries.tooMuchOn(card, today), isEmpty);
      await moved(-1000, Day(2027, 2, 20));
      expect(await left(), ['$then 3000']);
      final one = (await store.expiries.tooMuchOn(card, today)).single;
      expect((one.on, one.amount.minor), (end, 1000));
      final was = await store.expiries.giveBack(card, one, change());
      expect(await left(), ['$then 4000']);
      expect(await balance(), 4000);
      expect(await store.expiries.tooMuchOn(card, today), isEmpty);
      await store.expiries.takeBack(was, change());
      expect(await balance(), 3000);
      // All of it was used in time.
      await moved(-5000, Day(2027, 2, 21));
      final all = (await store.expiries.tooMuchOn(card, today)).single;
      final gone = await store.expiries.giveBack(card, all, change());
      expect(await balance(), 4000);
      await store.expiries.takeBack(gone, change());
      expect(await balance(), -2000);
    });

    test('gives back what was seen on the card too', () async {
      await answer(end, kept: 4000, until: then);
      expect(await store.expiries.tooMuchOn(card, today), isEmpty);
      await moved(-1000, Day(2027, 2, 20));
      expect(await left(), ['$then 7000 (3000)']);
      final one = (await store.expiries.tooMuchOn(card, today)).single;
      expect((one.on, one.amount.minor), (end, 1000));
      await store.expiries.giveBack(card, one, change());
      expect(await left(), ['$then 8000 (4000)']);
      expect(await store.expiries.tooMuchOn(card, today), isEmpty);
    });

    test('fixes the currency, also once the answer is taken back', () async {
      card = await account(
        'Gift',
        opening: 3000,
        limits: rule,
        until: Day(2027, 1, 31),
      );
      final undo = await answer(Day(2027, 1, 31), until: then);
      await store.expiries.undo(undo, change());
      await expectLater(
        account(
          'Gift',
          id: card,
          opening: 3000,
          limits: rule,
          currency: Currency.of('TND'),
        ),
        throwsA(isA<CurrencyIsFixed>()),
      );
    });
  });

  // Whatever happened, the parts add up to what the account holds, an answer
  // changes what it says and no more, and an undo gives it all back.
  for (var seed = 1; seed <= 12; seed++) {
    test('random answers leave the balance explained ($seed)', () async {
      final c = Random(seed);
      const soon = ExpiresAfter(40, .day);
      today = Day(2026, 1, 5);
      card = await account(
        'Random',
        limits: const AccountLimits(expiry: soon, beyond: .stop),
        since: today,
        opening: 90000,
        until: soon.of(today),
      );
      String shown(LimitedToday of) => [
        of.balance.minor,
        for (final one in of.days.open) one,
        for (final one in of.days.passed) one,
        for (final one in of.days.arrived) one,
        for (final one in of.days.tooMuch) one,
        for (final one in of.kept)
          '${one.expiredOn} ${one.until} ${one.amount}',
      ].join(' | ');
      Money sum(Iterable<Money> all) => Money.sum(all, eur);
      var answers = 0;
      for (var step = 0; step < 60; step++) {
        switch (c.nextInt(4)) {
          case 0:
            final day = today.addDays(-c.nextInt(20));
            await moved(
              1 + c.nextInt(5000),
              day,
              until: c.nextInt(5) == 0 ? null : soon.of(day),
            );
          case 1:
            await moved(-1 - c.nextInt(3000), today.addDays(-c.nextInt(90)));
          case 2:
            today = today.addDays(c.nextInt(40));
          case _:
            final before = await of();
            final passed = before.days.passed;
            if (passed.isEmpty) continue;
            answers++;
            final one = passed[c.nextInt(passed.length)];
            final kept = c.nextInt(one.left.minor + 1);
            final until = soon.next(one.on, today: today);
            final undo = await answer(
              one.on,
              kept: kept,
              until: kept == 0 ? null : until,
            );
            final after = await of();
            expect(
              after.balance.minor,
              before.balance.minor - one.left.minor + kept,
            );
            expect(
              after.days.passed.map((one) => one.on),
              isNot(contains(one.on)),
            );
            if (c.nextBool()) {
              await store.expiries.undo(undo, change());
              expect(shown(await of()), shown(before));
            }
        }
        for (var turns = 0; c.nextInt(3) == 0 && turns < 9; turns++) {
          final all = await store.expiries.tooMuchOn(card, today);
          if (all.isEmpty) break;
          final before = await balance();
          await store.expiries.giveBack(card, all.first, change());
          expect(await balance(), before + all.first.amount.minor);
        }
        final LimitedToday(:days, balance: held) = await of();
        final parts =
            sum(days.open.map((one) => one.left)) +
            sum(days.passed.map((one) => one.left)) +
            sum([
              for (final one in days.arrived)
                if (one.until == null) one.left,
            ]);
        expect(parts, held.isNegative ? Money.zero(eur) : held);
      }
      expect(answers, greaterThan(0));
    });
  }
}
