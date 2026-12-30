import 'package:engines/engines.dart' hide Series;
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// The limits of an account, and the purchases that another one covers in part
/// (`LED-014`).
late StoreDatabase _db;
late Store _store;
late String _card;
late String _bank;
int _minute = 0;

final Currency _eur = Currency.of('EUR');
Money _euros(int minor) => Money(minor, _eur);
Change _change() => changeAt(++_minute);

Future<String> _account(
  String name, {
  int opening = 10000,
  AccountType type = AccountType.current,
  bool isOnBudget = true,
  AccountLimits? limits,
  String currency = 'EUR',
}) => _store.accounts.save(
  Account(
    name: name,
    type: type,
    country: 'FR',
    opening: Money(opening, Currency.of(currency)),
    openingDay: Day(2026, 1, 1),
    isOnBudget: isOnBudget,
    limits: limits,
  ),
  _change(),
);

/// 32,00 at the restaurant, of which the bank covers [covered].
Payment _meal({
  String? id,
  int amount = -3200,
  int? covered = 700,
  String? by,
  Day? day,
  String? account,
  String? payee = 'Bistrot',
  List<Split>? splits,
}) => Payment(
  id: id,
  accountId: account ?? _card,
  day: day ?? today,
  amount: _euros(amount),
  splits: splits ?? [Split(amount: _euros(amount))],
  payee: payee,
  cover: covered == null
      ? null
      : (accountId: by ?? _bank, amount: _euros(covered)),
);

Future<String> _save(Entry entry, {bool evenReconciled = false}) async =>
    (await _store.entries.save(
      [entry],
      _change(),
      evenReconciled: evenReconciled,
    )).single;

Future<Payment> _read(String id) async =>
    (await _store.entries.read(id))! as Payment;

Future<Map<String, int>> _balances([Day? day]) async => {
  for (final one in await _store.accounts.balancesOn(day ?? today))
    one.account.name: one.balance.minor,
};

Future<List<String>> _lists(String? account) async => [
  for (final entry
      in await _store.entries.watchLatest(limit: 9, accountId: account).first)
    switch (entry) {
      Payment() => switch (account) {
        final id? => '${entry.payee} ${entry.ownOf(id).minor}',
        null => '${entry.payee} ${entry.amount.minor}',
      },
      Transfer() => 'transfer ${entry.sent.minor}',
    },
];

Future<List<Map<String, Object?>>> _legs() async => [
  for (final row
      in await _db
          .customSelect(
            'SELECT account_id, date, amount_minor, status, rest_of_id, id '
            'FROM "transaction" WHERE transfer_peer_id IS NOT NULL '
            'AND deleted_at IS NULL ORDER BY amount_minor',
          )
          .get())
    row.data,
];

Future<void> _isSound() async => expect(await _store.health.check(), isEmpty);

void main() {
  setUp(() async {
    _db = StoreDatabase(memory());
    _store = Store(_db);
    addTearDown(_store.close);
    _minute = 0;
    await _store.identity.createOwner(owner, _change());
    _card = await _account('Card', isOnBudget: false);
    _bank = await _account('Bank');
  });

  group('a purchase that another account covers in part', () {
    test('is one entry, and each account loses its part', () async {
      final id = await _save(_meal());
      expect(await _balances(), {'Card': 7500, 'Bank': 9300});
      final read = await _read(id);
      expect(read.amount, _euros(-3200));
      expect(read.cover, (accountId: _bank, amount: _euros(700)));
      expect(await _lists(null), ['Bistrot -3200']);
      expect(await _lists(_card), ['Bistrot -2500']);
      expect(await _lists(_bank), ['Bistrot -700']);
      await _isSound();
    });

    test('is one in the month and in a search, whole', () async {
      await _save(_meal());
      final december = Month.of(today);
      final months = await _store.months
          .watch(first: december, last: december, until: today)
          .first;
      expect(months.results[(december, 'EUR')]!.all.moneyOut, _euros(3200));
      for (final account in [null, _card, _bank]) {
        final found = await _store.entries
            .watchFound(EntryFilter(accountId: account), limit: 9)
            .first;
        expect(found.count, 1, reason: '$account');
        expect(found.totals.single.total, _euros(-3200));
      }
    });

    test('is read by the leg the bank shows', () async {
      final id = await _save(_meal());
      for (final leg in await _legs()) {
        expect((await _read(leg['id']! as String)).id, id);
      }
    });

    test('changes with its cover', () async {
      final id = await _save(_meal());
      final before = await _legs();
      await _save(_meal(id: id, covered: 1000, day: today.addDays(-1)));
      final after = await _legs();
      expect(
        [for (final leg in after) leg['id']],
        [for (final leg in before) leg['id']],
      );
      expect(after.first, containsPair('amount_minor', -1000));
      expect(after.last, containsPair('date', '${today.addDays(-1)}'));
      expect(await _balances(), {'Card': 7800, 'Bank': 9000});
      // Another one covers it.
      final other = await _account('Other');
      await _save(_meal(id: id, by: other));
      expect(await _balances(), {'Card': 7500, 'Bank': 10000, 'Other': 9300});
      await _isSound();
      // None any more, and again.
      await _save(_meal(id: id, covered: null));
      expect(await _balances(), {'Card': 6800, 'Bank': 10000, 'Other': 10000});
      expect(await _legs(), isEmpty);
      expect((await _read(id)).cover, isNull);
      await _save(_meal(id: id));
      expect(await _balances(), {'Card': 7500, 'Bank': 9300, 'Other': 10000});
      await _isSound();
    });

    test(
      'may be moved to another account, and to the one that covered it',
      () async {
        final id = await _save(_meal());
        final other = await _account('Other');
        await _save(_meal(id: id, account: other));
        expect(await _balances(), {'Card': 10000, 'Bank': 9300, 'Other': 7500});
        await _save(_meal(id: id, account: _bank, by: _card));
        expect(await _balances(), {'Card': 9300, 'Bank': 7500, 'Other': 10000});
        await _isSound();
      },
    );

    test('goes and comes back whole, by its leg too', () async {
      final id = await _save(_meal());
      final leg = (await _legs()).first['id']! as String;
      for (final name in [id, leg]) {
        await _store.entries.delete(name, _change());
        expect(await _balances(), {'Card': 10000, 'Bank': 10000});
        expect(await _lists(_bank), isEmpty);
        expect(await _legs(), isEmpty);
        await _isSound();
        await _store.entries.bringBack(id, _change());
        expect(await _balances(), {'Card': 7500, 'Bank': 9300});
        await _isSound();
      }
    });

    test(
      'that lost its cover, deleted and brought back, stays without',
      () async {
        final id = await _save(_meal());
        await _save(_meal(id: id, covered: null));
        await _store.entries.delete(id, _change());
        await _store.entries.bringBack(id, _change());
        expect(await _balances(), {'Card': 6800, 'Bank': 10000});
      },
    );

    test('is refused when the part is not a part', () async {
      for (final wrong in [
        _meal(covered: 0),
        _meal(covered: 3200),
        _meal(covered: -100),
        _meal(by: _card),
        _meal(amount: 3200),
      ]) {
        await expectLater(
          _save(wrong),
          throwsA(
            isA<EntryRefused>().having((one) => one.problems, 'problems', {
              EntryProblem.badCover,
            }),
          ),
        );
      }
      final dinars = await _account('Dinars', currency: 'TND');
      await expectLater(_save(_meal(by: dinars)), throwsA(isA<EntryRefused>()));
      expect(await _legs(), isEmpty);
    });

    test('is two lines in an export, as the bank says it', () async {
      await _save(_meal());
      final all = await _store.entries.readAll();
      expect(all, hasLength(2));
      expect(all.whereType<Payment>().single.amount, _euros(-3200));
      final transfer = all.whereType<Transfer>().single;
      expect((transfer.fromId, transfer.toId), (_bank, _card));
      expect(transfer.sent, _euros(700));
    });

    test('is not taken for a side of a transfer', () async {
      await _save(_meal(payee: null));
      await _save(
        Payment(
          accountId: _bank,
          day: today,
          amount: _euros(3200),
          splits: [Split(amount: _euros(3200))],
        ),
      );
      expect(await _store.transfers.count().first, 0);
    });
  });

  group('a statement', () {
    Future<List<Open>> lines(String account) async =>
        (await _store.entries.watchOpen(account, until: today).first).lines;

    test('holds what each account paid', () async {
      final id = await _save(_meal());
      final onCard = (await lines(_card)).single;
      expect(onCard.line.amount, _euros(-2500));
      expect(onCard.entry.id, id);
      final onBank = (await lines(_bank)).single;
      expect(onBank.line.amount, _euros(-700));
      expect(onBank.entry.id, id);
      // The bank has not taken it yet.
      expect(
        await _store.accounts.reconcile(
          _bank,
          day: today,
          stated: _euros(10000),
          without: {onBank.line.id},
          change: _change(),
        ),
        _euros(0),
      );
      expect(await _store.entries.isReconciled(id), isFalse);
      expect(
        await _store.accounts.reconcile(
          _card,
          day: today,
          stated: _euros(10000),
          without: {onCard.line.id},
          change: _change(),
        ),
        _euros(0),
      );
      expect(await _store.entries.isReconciled(id), isFalse);
      expect(
        await _store.accounts.reconcile(
          _card,
          day: today,
          stated: _euros(7500),
          change: _change(),
        ),
        _euros(0),
      );
      expect(await lines(_card), isEmpty);
      expect(await lines(_bank), hasLength(1));
      expect(await _store.entries.isReconciled(id), isTrue);
      final leg = (await _legs()).first['id']! as String;
      expect(await _store.entries.isReconciled(leg), isTrue);
      expect(
        _store.entries.delete(id, _change()),
        throwsA(isA<EntryReconciled>()),
      );
    });

    test('that held it lets go of all of it when its part changes', () async {
      final id = await _save(_meal());
      await _store.accounts.reconcile(
        _card,
        day: today,
        stated: _euros(7500),
        change: _change(),
      );
      await _save(_meal(id: id, covered: 800), evenReconciled: true);
      final onCard = (await lines(_card)).single;
      expect(onCard.line.amount, _euros(-2400));
      expect(
        (await _store.accounts.balancesOn(today)).first.confirmed,
        _euros(10000),
      );
    });

    test('that held it lets go of it when nothing covers it', () async {
      final id = await _save(_meal());
      await _store.accounts.reconcile(
        _card,
        day: today,
        stated: _euros(7500),
        change: _change(),
      );
      await _save(_meal(id: id, covered: null), evenReconciled: true);
      final onCard = (await lines(_card)).single;
      expect(onCard.line.amount, _euros(-3200));
    });

    test('that held it lets go of it when something covers it', () async {
      final id = await _save(_meal(covered: null));
      await _store.accounts.reconcile(
        _card,
        day: today,
        stated: _euros(6800),
        change: _change(),
      );
      await _save(_meal(id: id), evenReconciled: true);
      final onCard = (await lines(_card)).single;
      expect(onCard.line.amount, _euros(-2500));
    });

    test('that held it still does after a change of its words', () async {
      final id = await _save(_meal());
      await _store.accounts.reconcile(
        _card,
        day: today,
        stated: _euros(7500),
        change: _change(),
      );
      await _save(_meal(id: id, payee: 'Autre'), evenReconciled: true);
      expect(await lines(_card), isEmpty);
      expect((await _store.accounts.balancesOn(today)).first.agrees, isTrue);
    });
  });

  group('what is ahead', () {
    test('a covered purchase to come takes its part from each', () async {
      await _save(_meal(day: today.addDays(3)));
      final pocket = (await _store.foresight.on(today)).single;
      expect(pocket.safe.balance, _euros(10000));
      expect(pocket.horizon.lowPoint.expected, _euros(9300));
    });

    test('what the bank covered was spent today, and no more', () async {
      await _save(_meal());
      expect(await _spentToday(), _euros(700));
    });

    test('of an account to spend from, only its own part was spent', () async {
      await _save(_meal(account: _bank, by: _card));
      expect(await _spentToday(), _euros(2500));
    });

    test('of what came back, each part has its share', () async {
      final id = await _save(_meal(amount: -3500));
      final back = await _save(
        _meal(amount: 1000, covered: null, account: _bank, payee: null),
      );
      await _store.repayments.link(id, back, _change());
      // 7,00 less a fifth of 10,00.
      expect(await _spentToday(), _euros(500));
    });

    test('one to come that money came back for takes its part', () async {
      final id = await _save(_meal());
      final back = await _save(
        _meal(amount: 700, covered: null, account: _bank, payee: null),
      );
      await _store.repayments.link(id, back, _change());
      await _save(_meal(id: id, day: today.addDays(3)));
      final pocket = (await _store.foresight.on(today)).single;
      expect(pocket.safe.balance, _euros(10700));
      expect(pocket.spentToday, _euros(0));
      expect(pocket.horizon.lowPoint.expected, _euros(10000));
    });

    test('between two accounts to spend from, all of it was', () async {
      final other = await _account('Other');
      await _save(_meal(account: other));
      expect(await _spentToday(), _euros(3200));
    });
  });

  group('the limits of an account', () {
    AccountLimits meal({String? rest}) => AccountLimits(
      dayMostMinor: 2500,
      closedWeekdays: const {6, 7},
      holidaysOf: 'FR',
      beyond: .rest,
      restAccountId: rest ?? _bank,
    );

    test('are kept, and may be taken away', () async {
      final id = await _account('Meals', limits: meal());
      final read = (await _store.accounts.read(id))!;
      final limits = read.limits!;
      expect(limits.dayMostMinor, 2500);
      expect(limits.closedWeekdays, {6, 7});
      expect(limits.holidaysOf, 'FR');
      expect(limits.beyond, BeyondLimit.rest);
      expect(limits.restAccountId, _bank);
      await _store.accounts.save(
        Account(
          id: id,
          name: 'Meals',
          type: .current,
          country: 'FR',
          opening: _euros(0),
          openingDay: Day(2026, 1, 1),
        ),
        _change(),
      );
      expect((await _store.accounts.read(id))!.limits, isNull);
    });

    test('are refused when they can not hold', () async {
      final dinars = await _account('Dinars', currency: 'TND');
      final loan = await _account('Prêt', type: .loan);
      for (final wrong in [
        const AccountLimits(dayMostMinor: 0, beyond: .stop),
        const AccountLimits(dayMostMinor: 100, beyond: .rest),
        AccountLimits(dayMostMinor: 100, beyond: .stop, restAccountId: _bank),
        meal(rest: dinars),
        meal(rest: loan),
        const AccountLimits(beyond: .stop),
      ]) {
        await expectLater(
          _account('Meals', limits: wrong),
          throwsArgumentError,
        );
      }
      final itself = await _account('Meals');
      await expectLater(
        _store.accounts.save(
          Account(
            id: itself,
            name: 'Meals',
            type: .current,
            country: 'FR',
            opening: _euros(0),
            openingDay: Day(2026, 1, 1),
            limits: meal(rest: itself),
          ),
          _change(),
        ),
        throwsArgumentError,
      );
    });

    test(
      'count what the account paid that day, without the edited one',
      () async {
        final card = await _account('Meals', limits: meal());
        expect(await _store.accounts.limitsOn(_bank, today), isNull);
        final id = await _save(
          _meal(account: card, amount: -2000, covered: 500),
        );
        await _save(_meal(account: card, amount: -400, covered: null));
        await _save(
          _meal(
            account: card,
            amount: -900,
            covered: null,
            day: today.addDays(-1),
          ),
        );
        // Money that comes back gives nothing back.
        await _save(_meal(account: card, amount: 300, covered: null));
        final all = (await _store.accounts.limitsOn(card, today))!;
        expect(all.spent, _euros(1900));
        expect(all.balance, _euros(10000 - 900 - 1900 + 300));
        expect(all.restAccountId, _bank);
        final without = (await _store.accounts.limitsOn(card, today, but: id))!;
        expect(without.spent, _euros(400));
        expect(without.balance, _euros(10000 - 900 - 400 + 300));
      },
    );

    test('are given again when what they rest on changes', () async {
      final card = await _account('Meals', limits: meal());
      final seen = <(int, int?)?>[];
      final following = _store.accounts
          .watchLimitsOn(card, today)
          .listen(
            (all) => seen.add(
              all == null ? null : (all.spent.minor, all.limits.dayMostMinor),
            ),
          );
      addTearDown(following.cancel);
      await pumpEventQueue();
      expect(seen.last, (0, 2500));
      final id = await _save(_meal(account: card, amount: -400, covered: null));
      await pumpEventQueue();
      expect(seen.last, (400, 2500));
      await _store.entries.delete(id, _change());
      await pumpEventQueue();
      expect(seen.last, (0, 2500));
      await _store.accounts.save(
        Account(
          id: card,
          name: 'Meals',
          type: .current,
          country: 'FR',
          opening: _euros(10000),
          openingDay: today,
        ),
        _change(),
      );
      await pumpEventQueue();
      expect(seen.last, isNull);
    });

    test('a fee and a transfer are no purchase', () async {
      final card = await _account('Meals', limits: meal());
      await _save(
        Transfer(
          fromId: card,
          toId: _bank,
          day: today,
          sent: _euros(1000),
          received: _euros(1000),
          fees: [Fee(accountId: card, amount: _euros(100))],
        ),
      );
      final all = (await _store.accounts.limitsOn(card, today))!;
      expect(all.spent, _euros(0));
      expect(all.balance, _euros(8900));
    });

    test('have no balance when nobody gave one', () async {
      final card = await _store.accounts.save(
        Account(
          name: 'Meals',
          type: .current,
          country: 'FR',
          opening: _euros(0),
          openingDay: today,
          isOpeningKnown: false,
          limits: meal(),
        ),
        _change(),
      );
      expect((await _store.accounts.limitsOn(card, today))!.balance, isNull);
    });

    test('take nothing from an account that is put away', () async {
      final card = await _account('Meals', limits: meal());
      await _store.accounts.archive(_bank, _change());
      final all = (await _store.accounts.limitsOn(card, today))!;
      expect(all.restAccountId, isNull);
      expect(all.limits.beyond, BeyondLimit.stop);
    });

    test('say what is left today', () async {
      final card = await _account('Meals', limits: meal());
      await _save(_meal(account: card, amount: -1000, covered: null));
      final all = await _store.accounts.watchLimited(today).first;
      expect(all.single.account.id, card);
      expect(all.single.balance, _euros(9000));
      expect(all.single.left, _euros(1500));
      expect(all.single.closed, isNull);
      final christmas = await _store.accounts
          .watchLimited(Day(2026, 12, 25))
          .first;
      expect(christmas.single.left, _euros(0));
      expect(christmas.single.closed, LimitReason.holiday);
    });

    test('of which less is left than the most of the day', () async {
      final card = await _account('Meals', limits: meal(), opening: 1200);
      final all = await _store.accounts.watchLimited(today).first;
      expect(all.single.account.id, card);
      expect(all.single.left, _euros(1200));
    });
  });
}

Future<Money> _spentToday() async {
  final all = await _store.foresight.on(today);
  return all.single.spentToday;
}
