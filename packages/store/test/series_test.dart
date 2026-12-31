import 'dart:math';

import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// What comes back, as the store keeps it (`OBL-001`, `OBL-002`, `ENG-008`).
late StoreDatabase _db;
late Store _store;
late String _bank;
late String _savings;
late String _dollars;
int _minute = 0;

final Currency _eur = Currency.of('EUR');
final Currency _usd = Currency.of('USD');

Money _euros(int minor) => Money(minor, _eur);

Change _change([Day? on]) {
  final change = changeAt(++_minute);
  return Change(at: change.at, today: on ?? today, newId: change.newId);
}

Future<String> _account(String name, Currency currency) => _store.accounts.save(
  Account(
    name: name,
    type: AccountType.current,
    country: 'FR',
    opening: Money(100000, currency),
    openingDay: Day(2025, 1, 1),
  ),
  _change(),
);

Future<String> _pay(
  Day day,
  int minor, {
  String payee = 'Énergie',
  String? account,
  ForeignAmount? foreign,
}) async {
  final amount = Money(-minor, account == _dollars ? _usd : _eur);
  return (await _store.entries.save([
    Payment(
      accountId: account ?? _bank,
      day: day,
      amount: amount,
      splits: [Split(amount: amount)],
      payee: payee,
      foreign: foreign,
    ),
  ], _change())).single;
}

const SeriesFacts _bill = (
  kind: SeriesKind.bill,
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
);

SeriesFacts _of(SeriesKind kind) => (
  kind: kind,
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
);

Agreed _agreed(
  Day first, {
  Recurrence? recurrence,
  Money? price,
  String? account,
  String? to,
  String? payee = 'Énergie',
  bool isAmountVariable = false,
  Trial? trial,
}) => (
  first: first,
  recurrence: recurrence ?? Monthly(day: first.day),
  price: price ?? _euros(8000),
  accountId: account ?? _bank,
  toAccountId: to,
  payee: to == null ? payee : null,
  isAmountVariable: isAmountVariable,
  careful: null,
  isChargeUnknown: false,
  trial: trial,
);

Future<String> _create(
  Agreed agreed, {
  SeriesFacts facts = _bill,
  String? paidBy,
}) async =>
    (await _store.series.create(facts, agreed, _change(), paidBy: paidBy)).id;

Future<List<Entry>> _live(List<String> ids) async => [
  for (final id in ids) ?await _store.entries.read(id),
];

Future<List<Followed>> _all([Day? on]) =>
    _store.series.watch(on ?? today).first;

Future<Followed> _one(String id, [Day? on]) async =>
    (await _all(on)).firstWhere((one) => one.id == id);

/// Its dates until [until], and what settled each.
Future<List<String>> _told(String id, {Day? until, Day? on}) async => [
  for (final date in (await _one(id, on)).dates)
    if (date.day <= (until ?? today))
      [
        '${date.day} ${date.state.name}',
        if (date.paidBy case final by?) ' ${by.amount.minor} on ${by.day}',
        if (date.isByHand) ' by hand',
      ].join(),
];

/// All that can be read of the series: two equal ones say the same.
Future<String> _whole() async => [
  for (final one in await _all())
    [
      one.id,
      one.facts,
      one.endedOn,
      one.payee,
      for (final terms in one.series.terms)
        [
          terms.from,
          terms.anchor,
          terms.recurrence,
          terms.price,
          terms.accountId,
          terms.toAccountId,
          terms.payeeId,
          terms.trialEndsOn,
        ],
      one.series.refused,
      for (final date in one.dates)
        [date.day, date.state.name, date.paidBy?.id, date.isByHand],
    ].join(' '),
].join('\n');

final Day _sep = Day(2026, 9, 5);
final Day _oct = Day(2026, 10, 5);
final Day _nov = Day(2026, 11, 5);
final Day _dec = Day(2026, 12, 5);
final Day _jan = Day(2027, 1, 5);

Matcher _refused(SeriesProblem problem) => throwsA(
  isA<SeriesRefused>().having((one) => one.problem, 'problem', problem),
);

void main() {
  setUp(() async {
    _db = StoreDatabase(NativeDatabase.memory());
    _store = Store(_db);
    addTearDown(_store.close);
    _minute = 0;
    await _store.identity.createOwner(owner, _change());
    _bank = await _account('Banque', _eur);
    _savings = await _account('Livret', _eur);
    _dollars = await _account('Dollars', _usd);
  });

  test('a bill is followed from its first date', () async {
    await _pay(_oct, 8000);
    await _pay(Day(2026, 11, 7), 8200);
    final id = await _create(_agreed(_oct));
    expect(await _told(id), [
      '2026-10-05 paid 8000 on 2026-10-05',
      '2026-11-05 paid 8200 on 2026-11-07',
      '2026-12-05 missed',
    ]);
    final one = await _one(id);
    expect(one.payee, 'Énergie');
    expect(one.next!.day, _dec);
    expect(one.waiting.map((date) => date.day), [_dec]);
    expect(one.agreed, _agreed(_dec));
    // The same payee: no second one of that name.
    expect(await _store.payees.watch().first, hasLength(1));
  });

  test('a new payee is made for what nobody was paid for yet', () async {
    await _create(_agreed(_dec, payee: '  Loyer '));
    await _create(_agreed(_dec, payee: 'loyer'));
    expect(
      [for (final one in await _store.payees.watch().first) one.name],
      ['Loyer'],
    );
  });

  test('what makes no sense is refused, and nothing is written', () async {
    for (final (agreed, facts, problem) in [
      (_agreed(_dec, price: _euros(0)), _bill, SeriesProblem.noAmount),
      (_agreed(_dec, payee: ' '), _bill, SeriesProblem.nobody),
      (_agreed(_dec, to: _savings), _bill, SeriesProblem.nobody),
      (_agreed(_dec), _of(SeriesKind.transfer), SeriesProblem.nobody),
      (
        (
          first: _dec,
          recurrence: const Monthly(day: 5),
          price: _euros(8000),
          accountId: _bank,
          toAccountId: _savings,
          payee: 'Énergie',
          isAmountVariable: false,
          careful: null,
          isChargeUnknown: false,
          trial: null,
        ),
        _bill,
        SeriesProblem.nobody,
      ),
      (
        _agreed(_dec, to: _bank),
        _of(SeriesKind.transfer),
        SeriesProblem.nobody,
      ),
      (
        _agreed(_dec, trial: (endsOn: _dec, price: Money(0, _usd))),
        _bill,
        SeriesProblem.oddTrial,
      ),
      (
        _agreed(_dec, trial: (endsOn: _dec, price: _euros(-1))),
        _bill,
        SeriesProblem.oddTrial,
      ),
    ]) {
      await expectLater(
        _create(agreed, facts: facts),
        _refused(problem),
        reason: '$agreed',
      );
    }
    expect(await _all(), isEmpty);
    expect(await _store.payees.watch().first, isEmpty);
  });

  group('what can settle a date', () {
    test('is no fee, no repayment, and no leg of a transfer', () async {
      final id = await _create(_agreed(_dec));
      await _store.entries.save([
        Payment(
          accountId: _bank,
          day: _dec,
          amount: _euros(-100),
          splits: [Split(amount: _euros(-100))],
          payee: 'Autre',
          fees: [Fee(amount: _euros(8000), accountId: _bank)],
        ),
      ], _change());
      expect(await _told(id), ['2026-12-05 missed']);
      final fee = await (_db.select(
        _db.transactionTable,
      )..where((row) => row.feeOfId.isNotNull())).getSingle();
      await expectLater(
        _store.series.link(id, _dec, fee.id, _change()),
        _refused(SeriesProblem.noPayment),
      );

      // Money that comes back for a purchase is no income.
      final bought = await _pay(_nov, 5000, payee: 'Magasin');
      final salary = await _create(
        _agreed(_dec, payee: 'Magasin', price: _euros(5000)),
        facts: _of(SeriesKind.income),
      );
      final back = await _pay(_dec, -5000, payee: 'Magasin');
      expect(await _told(salary), ['2026-12-05 paid 5000 on 2026-12-05']);
      await _store.repayments.link(bought, back, _change());
      expect(await _told(salary), ['2026-12-05 missed']);
      // There is nothing left that it pays back.
      await _store.entries.delete(bought, _change());
      expect(await _told(salary), ['2026-12-05 paid 5000 on 2026-12-05']);
    });

    test('is not what paid back a purchase, once it does', () async {
      final purchase = await _pay(_nov, 20000, payee: 'Loin');
      final came = (await _store.entries.save([
        Payment(
          accountId: _bank,
          day: _dec,
          amount: _euros(8000),
          splits: [Split(amount: _euros(8000))],
          payee: 'Énergie',
        ),
      ], _change())).single;
      final id = await _create(_agreed(_dec), facts: _of(.income));
      expect((await _one(id)).dates.first.paidBy?.id, came);
      // Another one makes it keep what it had.
      await _create(_agreed(_dec, payee: 'Autre'), facts: _of(.income));
      await _store.repayments.link(purchase, came, _change());
      expect((await _one(id)).dates.first.paidBy, isNull);
      // Unless the user says so.
      await _store.series.link(id, _dec, came, _change());
      expect((await _one(id)).dates.first.paidBy?.id, came);
    });

    test('is a transfer that goes the same way', () async {
      final id = await _create(
        _agreed(_dec, to: _savings, price: _euros(10000)),
        facts: _of(SeriesKind.transfer),
      );
      Future<void> transfer(String from, String to) => _store.entries.save([
        Transfer(
          fromId: from,
          toId: to,
          day: _dec,
          sent: _euros(10000),
          received: _euros(10000),
        ),
      ], _change());
      await transfer(_savings, _bank);
      expect(await _told(id), ['2026-12-05 missed']);
      await transfer(_bank, _savings);
      expect(await _told(id), ['2026-12-05 paid 10000 on 2026-12-05']);
    });

    test('is known in the currency it was charged in', () async {
      final id = await _create(_agreed(_nov, price: Money(1000, _usd)));
      ForeignAmount dollars(int minor, {FxStatus status = FxStatus.realised}) =>
          ForeignAmount(original: Money(-minor, _usd), status: status);
      await _pay(_nov, 920, foreign: dollars(1000));
      await _pay(_dec, 945, foreign: dollars(1000));
      final one = await _one(id);
      expect(one.dates[1].charged, Money(1000, _usd));
      expect(rateEffectBp(one.dates[1], one.dates), 272);
      expect(one.newPrice, isNull);

      // What the bank took tells what the rate did, never what was worked out.
      expect(one.rateEffect, isNull, reason: 'less than 3 %');
      final far = await _create(
        _agreed(_nov, price: Money(1000, _usd), payee: 'Serveur'),
      );
      Future<String> server(Day day, int minor, FxStatus status) => _pay(
        day,
        minor,
        payee: 'Serveur',
        foreign: dollars(1000, status: status),
      );
      await server(_nov, 920, .realised);
      final guessed = await server(_dec, 990, .estimated);
      expect((await _one(far)).rateEffect, isNull);
      await _store.entries.delete(guessed, _change());
      await server(_dec, 990, .realised);
      expect((await _one(far)).rateEffect?.effectBp, 761);

      // One that waits for its rate cost nobody knows how many euros.
      final euros = await _create(_agreed(_dec, payee: 'Loin'));
      await _pay(
        _dec,
        0,
        payee: 'Loin',
        foreign: dollars(9000, status: FxStatus.unconverted),
      );
      final waiting = (await _one(euros)).dates.first;
      expect(waiting.state, ExpectedState.paid);
      expect(waiting.charged, isNull);
    });
  });

  group('the user', () {
    test('says which payment it was, and it settles no other date', () async {
      final id = await _create(_agreed(_nov));
      final far = await _pay(Day(2026, 11, 28), 3000, payee: 'Autre');
      await _store.series.link(id, _nov, far, _change());
      expect(await _told(id), [
        '2026-11-05 paid 3000 on 2026-11-28 by hand',
        '2026-12-05 missed',
      ]);
      await _store.series.link(id, _dec, far, _change());
      expect(await _told(id), [
        '2026-11-05 missed',
        '2026-12-05 paid 3000 on 2026-11-28 by hand',
      ]);
      // Of another series too.
      final other = await _create(_agreed(_dec, payee: 'Eau'));
      await _store.series.link(other, _dec, far, _change());
      expect((await _told(id)).last, '2026-12-05 missed');
      expect((await _told(other)).single, contains('by hand'));
      // Gone with the payment, back with it.
      await _store.entries.delete(far, _change());
      expect(await _told(other), ['2026-12-05 missed']);
      await _store.entries.bringBack(far, _change());
      expect((await _told(other)).single, contains('by hand'));
      await _store.entries.delete(far, _change());
      await expectLater(
        _store.series.link(id, _dec, far, _change()),
        _refused(SeriesProblem.noPayment),
      );
    });

    test('says that a payment is none of this series', () async {
      final id = await _create(_agreed(_dec));
      final paid = await _pay(_dec, 8000);
      expect((await _told(id)).single, contains('paid'));
      await _store.series.refuse(id, paid, _change());
      expect(await _told(id), ['2026-12-05 missed']);
      // By hand it is one again, and refusing it takes that back.
      await _store.series.link(id, _dec, paid, _change());
      expect((await _told(id)).single, contains('by hand'));
      await _store.series.unsay(id, _dec, _change());
      expect(await _told(id), [
        '2026-12-05 paid 8000 on 2026-12-05',
      ], reason: 'naming it took the refusal back');
      await _store.series.link(id, _dec, paid, _change());
      await _store.series.refuse(id, paid, _change());
      expect(await _told(id), ['2026-12-05 missed']);
      // It is free for another one.
      final other = await _create(_agreed(_dec, payee: 'Eau'));
      expect(
        await _store.series.watchCandidates(other, _dec, today: today).first,
        hasLength(1),
      );
    });

    test('names one date after the other in one go', () async {
      final id = await _create(_agreed(_nov));
      final paid = await _pay(Day(2026, 11, 28), 3000, payee: 'Autre');
      final at = _change();
      for (final day in [_nov, _dec, _nov]) {
        await _store.series.link(id, day, paid, at);
      }
      expect(await _told(id), [
        '2026-11-05 paid 3000 on 2026-11-28 by hand',
        '2026-12-05 missed',
      ]);
    });

    test('takes a word back after the payment went elsewhere', () async {
      for (final (first, second) in [(_nov, _dec), (_dec, _nov)]) {
        final id = await _create(_agreed(_nov));
        final paid = await _pay(Day(2026, 11, 28), 3000, payee: 'Autre');
        await _store.series.link(id, first, paid, _change());
        final undo = await _store.series.unsay(id, first, _change());
        await _store.series.link(id, second, paid, _change());
        // What was said last holds.
        await _store.series.undo(undo, _change());
        expect(
          [
            for (final date in (await _one(id)).dates)
              if (date.paidBy != null) date.day,
          ],
          [first],
        );
      }
    });

    test('takes a word back, and the skips stay', () async {
      final id = await _create(_agreed(_nov));
      await _store.series.skip(id, _nov, _change());
      await _store.series.skip(id, _dec, _change());
      final undo = await _store.series.skip(id, _jan, _change());
      await _store.series.undo(undo, _change());
      expect(await _told(id), ['2026-11-05 skipped', '2026-12-05 skipped']);
    });

    test('begins with a payment that would not have matched', () async {
      final far = await _pay(Day(2026, 11, 28), 3000, payee: 'Autre');
      final id = await _create(_agreed(_dec), paidBy: far);
      expect(await _told(id), ['2026-12-05 paid 3000 on 2026-11-28 by hand']);
    });

    test('skips a date, and takes it back', () async {
      final id = await _create(_agreed(_dec));
      await _store.series.skip(id, _dec, _change());
      expect(await _told(id), ['2026-12-05 skipped']);
      expect((await _one(id)).next!.day, _jan);
      await _store.series.unsay(id, _dec, _change());
      expect(await _told(id), ['2026-12-05 missed']);
      await _store.series.skip(id, _dec, _change());
      expect(await _told(id), ['2026-12-05 skipped']);
    });

    test('says that it is paid: the entry is written, and named', () async {
      final categories = await _store.categories.watch().first;
      final food = categories.firstWhere(
        (one) => one.nameKey == 'food.groceries',
      );
      final id = await _create(
        _agreed(_dec),
        facts: (
          kind: SeriesKind.bill,
          name: 'Courant',
          categoryId: food.id,
          isAutopay: false,
          noticeDays: null,
          commitmentEndsOn: null,
          plannedEndOn: null,
          isReminderOn: true,
          leadDays: 3,
          isCountedOn: true,
          isEstimateCounted: true,
          isUseAsked: true,
        ),
      );
      final undo = await _store.series.pay(
        id,
        _dec,
        on: today,
        change: _change(),
      );
      expect(await _told(id), ['2026-12-05 paid 8000 on 2026-12-22 by hand']);
      final entry = (await _store.entries.read(undo.entryId!))! as Payment;
      expect(entry.payee, 'Énergie');
      expect(entry.amount, _euros(-8000));
      expect(entry.splits.single.categoryId, food.id);
      await _store.series.undo(undo, _change());
      expect(await _told(id), ['2026-12-05 missed']);
      expect(await _store.entries.read(undo.entryId!), isNull);

      final salary = await _create(
        _agreed(_dec, payee: 'Travail', price: _euros(200000)),
        facts: _of(SeriesKind.income),
      );
      final came = await _store.series.pay(
        salary,
        _dec,
        on: _dec,
        change: _change(),
      );
      expect(
        ((await _store.entries.read(came.entryId!))! as Payment).amount,
        _euros(200000),
      );
      final aside = await _create(
        _agreed(_dec, to: _savings),
        facts: _of(SeriesKind.transfer),
      );
      final moved = await _store.series.pay(
        aside,
        _dec,
        on: _dec,
        change: _change(),
      );
      expect(
        ((await _store.entries.read(moved.entryId!))! as Transfer).toId,
        _savings,
      );
      expect((await _told(aside)).single, contains('by hand'));
    });

    test('is offered the payments of about that time', () async {
      final id = await _create(_agreed(_dec));
      final near = await _pay(Day(2026, 12, 20), 8000);
      final other = await _pay(_dec, 100, payee: 'Autre');
      await _pay(Day(2026, 9, 1), 8000);
      await _pay(_dec, -8000);
      Future<List<String?>> offered() async => [
        for (final one
            in await _store.series
                .watchCandidates(id, _dec, today: today)
                .first)
          one.id,
      ];
      expect(await offered(), [near, other]);
      final water = await _create(_agreed(_dec, payee: 'Eau'));
      await _store.series.link(water, _dec, near, _change());
      expect(await offered(), [other]);
      await _store.series.delete(water, _change());
      expect(await offered(), [near, other]);
    });
  });

  group('a second touch', () {
    late String id;
    setUp(() async => id = await _create(_agreed(_nov)));

    /// What was said twice is said once, and the first undo still works.
    Future<void> once(Future<SeriesUndo> Function() change) async {
      final before = await _whole();
      final undo = await change();
      final after = await _whole();
      expect(after, isNot(before));
      await expectLater(change(), _refused(SeriesProblem.alreadySaid));
      expect(await _whole(), after);
      await _store.series.undo(undo, _change());
      expect(await _whole(), before);
    }

    test('pays a date once', () async {
      await once(
        () => _store.series.pay(id, _dec, on: today, change: _change()),
      );
      await once(
        () => _store.series.pay(id, _jan, on: today, change: _change()),
      );
      expect(await _told(id, until: _dec), [
        '2026-11-05 missed',
        '2026-12-05 missed',
      ]);
    });

    test('skips it once, and ends it once', () async {
      await once(() => _store.series.skip(id, _dec, _change()));
      await once(() => _store.series.end(id, _dec, _change()));
      await once(() => _store.series.planEnd(id, _jan, _change()));
    });

    test('links, refuses and takes back once', () async {
      final paid = await _pay(_dec, 9900);
      await once(() => _store.series.link(id, _nov, paid, _change()));
      final other = await _pay(_nov, 8000);
      await once(() => _store.series.refuse(id, other, _change()));
      await _store.series.skip(id, _jan, _change());
      await once(() => _store.series.unsay(id, _jan, _change()));
    });

    test('that changes nothing in a form is no fault', () async {
      final one = await _one(id);
      await _store.series.change(id, one.facts, _change(), agreed: one.agreed);
    });
  });

  test('another amount or day of an entry is matched again', () async {
    final id = await _create(_agreed(_dec));
    final paid = await _pay(_dec, 80000);
    expect(await _told(id), ['2026-12-05 missed']);
    final entry = (await _store.entries.read(paid))! as Payment;
    Future<void> correct(int minor, Day day) => _store.entries.save([
      Payment(
        id: entry.id,
        accountId: entry.accountId,
        day: day,
        amount: _euros(-minor),
        splits: [Split(amount: _euros(-minor))],
        payee: entry.payee,
      ),
    ], _change());
    // One zero too many.
    await correct(8000, _dec);
    expect(await _told(id), ['2026-12-05 paid 8000 on 2026-12-05']);
    await correct(8000, _nov);
    expect(await _told(id), ['2026-12-05 missed']);
    await correct(8000, Day(2026, 12, 6));
    expect(await _told(id), ['2026-12-05 paid 8000 on 2026-12-06']);
    await correct(80000, Day(2026, 12, 6));
    expect(await _told(id), ['2026-12-05 missed']);
  });

  test('an undo leaves a payment that was corrected since', () async {
    final id = await _create(_agreed(_dec));
    final undo = await _store.series.pay(
      id,
      _dec,
      on: today,
      change: _change(),
    );
    final entry = (await _store.entries.read(undo.entryId!))! as Payment;
    await _store.entries.save([
      Payment(
        id: entry.id,
        accountId: entry.accountId,
        day: entry.day,
        amount: _euros(-9000),
        splits: [Split(amount: _euros(-9000))],
        payee: entry.payee,
      ),
    ], _change());
    await expectLater(
      _store.series.undo(undo, _change()),
      _refused(SeriesProblem.changedSince),
    );
    expect(await _store.entries.read(undo.entryId!), isNotNull);
  });

  test('a payment says whether it was old when it was written down', () async {
    final id = await _create(_agreed(_nov));
    await _pay(_nov, 8000);
    await _pay(Day(2026, 12, 14), 8000);
    expect(
      [
        for (final date in (await _one(id)).dates.take(2))
          date.paidBy?.isHistory,
      ],
      [true, false],
    );
  });

  group('other terms', () {
    test('leave what is over as it was', () async {
      await _pay(_oct, 8000);
      await _pay(Day(2026, 11, 7), 8000);
      final id = await _create(_agreed(_oct));
      final bank = await _account('Autre', _eur);
      await _store.series.change(
        id,
        _bill,
        _change(),
        agreed: _agreed(_dec, account: bank, payee: 'Nouveau'),
      );
      expect(await _told(id), [
        '2026-10-05 paid 8000 on 2026-10-05',
        '2026-11-05 paid 8000 on 2026-11-07',
        '2026-12-05 missed',
      ]);
      expect((await _one(id)).payee, 'Nouveau');
      await expectLater(
        _store.series.change(id, _bill, _change(), agreed: _agreed(_nov)),
        _refused(SeriesProblem.alreadySettled),
      );
    });

    test('do not take a payment that had settled a date before', () async {
      await _pay(Day(2026, 11, 12), 4000);
      final id = await _create(_agreed(_nov, price: _euros(4000)));
      final day = Day(2026, 11, 13);
      final undo = await _store.series.change(
        id,
        _bill,
        _change(day),
        agreed: _agreed(
          Day(2026, 11, 16),
          recurrence: Weekly(weekdays: [1]),
          price: _euros(4000),
        ),
        keepsOpen: false,
      );
      expect(await _told(id, until: Day(2026, 11, 16), on: day), [
        '2026-11-05 paid 4000 on 2026-11-12',
        '2026-11-16 upcoming',
      ]);
      // The user can still say that it was for the other date.
      expect(
        await _store.series
            .watchCandidates(id, Day(2026, 11, 16), today: day)
            .first,
        hasLength(1),
      );
      await _store.series.undo(undo, _change());
      expect((await _one(id)).series.terms, hasLength(1));
      // Something new of the same payee does not either.
      final other = await _create(
        _agreed(Day(2026, 11, 12), price: _euros(4000)),
      );
      expect((await _told(id)).first, contains('on 2026-11-12'));
      expect((await _told(other)).first, '2026-11-12 missed');
    });

    test('move what was skipped ahead', () async {
      final id = await _create(_agreed(_dec));
      await _store.series.skip(id, _jan, _change());
      await _store.series.change(
        id,
        _bill,
        _change(),
        agreed: _agreed(Day(2026, 12, 8)),
        keepsOpen: false,
      );
      expect(await _told(id, until: Day(2027, 1, 31)), [
        '2026-12-08 missed',
        '2027-01-08 skipped',
      ]);
    });

    test('are the new price, once it is kept', () async {
      for (final (day, minor) in [(_oct, 1349), (_nov, 1349), (_dec, 1599)]) {
        await _pay(day, minor);
      }
      final id = await _create(_agreed(_oct, price: _euros(1349)));
      final price = (await _one(id)).newPrice!;
      expect(
        (price.before, price.now, price.changeBp),
        (_euros(1349), _euros(1599), 1853),
      );
      final undo = await _store.series.keepPrice(id, _change());
      expect((await _one(id)).newPrice, isNull);
      expect((await _one(id)).agreed.price, _euros(1599));
      expect((await _one(id)).dates[1].price, _euros(1349));
      await _store.series.undo(undo, _change());
      expect((await _one(id)).newPrice, isNotNull);
      await _store.series.keepPrice(id, _change());
      await expectLater(
        _store.series.keepPrice(id, _change()),
        _refused(SeriesProblem.alreadySaid),
      );
    });
  });

  test('it ends, and goes on', () async {
    final id = await _create(_agreed(_dec));
    await _store.series.end(id, _dec, _change());
    expect((await _one(id)).dates, hasLength(1));
    expect((await _one(id)).endedOn, _dec);
    expect((await _one(id)).cancelBefore, isNull);
    await _store.series.end(id, null, _change());
    expect((await _one(id)).dates.length, greaterThan(1));
    await _store.series.planEnd(id, _jan, _change());
    expect((await _one(id)).facts.plannedEndOn, _jan);
    expect((await _one(id)).dates.length, greaterThan(1));
  });

  test('nothing is expected of an account that is closed', () async {
    final id = await _create(
      _agreed(_dec, to: _savings),
      facts: _of(SeriesKind.transfer),
    );
    expect((await _one(id)).isAccountClosed, isFalse);
    await _store.accounts.archive(_savings, _change());
    final one = await _one(id);
    expect(one.isAccountClosed, isTrue);
    expect(one.endedOn, isNull);
    expect(one.dates.map((date) => date.day), [_dec]);
    await _store.accounts.bringBack(_savings, _change());
    expect((await _one(id)).dates.length, greaterThan(1));

    // The first of the days that end it.
    await _store.series.end(id, _dec, _change());
    await _store.accounts.archive(_savings, _change(_jan));
    expect((await _one(id)).dates.map((date) => date.day), [_dec]);
    await _store.series.end(id, Day(2027, 3, 1), _change());
    expect(
      (await _one(id)).dates.map((date) => date.day).last,
      lessThanOrEqualTo(_jan),
    );
  });

  test('a bill that leaves a closed account owes nothing since', () async {
    for (final day in [_sep, _oct]) {
      await _pay(day, 8000);
    }
    final id = await _create(_agreed(_sep));
    final closing = _change();
    await _store.accounts.archive(
      _bank,
      Change(
        at: DateTime.utc(2026, 10, 10, 9),
        today: Day(2026, 10, 10),
        newId: closing.newId,
      ),
    );
    final one = await _one(id);
    for (final keepsOpen in [true, false]) {
      final undo = await _store.series.change(
        id,
        one.facts,
        _change(),
        agreed: _agreed(_jan, account: _savings),
        keepsOpen: keepsOpen,
      );
      expect(await _told(id, until: _jan), [
        '2026-09-05 paid 8000 on 2026-09-05',
        '2026-10-05 paid 8000 on 2026-10-05',
        '2027-01-05 upcoming',
      ]);
      await _store.series.undo(undo, _change());
    }
  });

  test('a date that is gone stays gone, whatever had settled it', () async {
    final id = await _create(_agreed(_nov));
    // Nine days late, four before the first date of the new terms: it is
    // written that it settled the one of November.
    final paid = await _pay(Day(2026, 11, 14), 8000);
    await _store.series.change(
      id,
      _bill,
      _change(),
      agreed: _agreed(Day(2026, 11, 18)),
    );
    await _store.entries.save([
      Payment(
        id: paid,
        accountId: _bank,
        day: Day(2026, 7, 7),
        amount: _euros(-8000),
        splits: [Split(amount: _euros(-8000))],
        payee: 'Énergie',
      ),
    ], _change());
    expect(await _told(id, until: Day(2026, 11, 30)), [
      '2026-11-05 missed',
      '2026-11-18 missed',
    ]);
    await _store.series.change(
      id,
      _bill,
      _change(),
      agreed: _agreed(_jan),
      keepsOpen: false,
    );
    expect(await _told(id, until: _jan), ['2027-01-05 upcoming']);
  });

  test('an account that it left can be closed', () async {
    final id = await _create(_agreed(_nov));
    await _pay(_nov, 8000);
    await _store.series.change(
      id,
      _bill,
      _change(),
      agreed: _agreed(_dec, account: _savings),
    );
    await _store.accounts.archive(_bank, _change());
    final one = await _one(id);
    expect(one.isAccountClosed, isFalse);
    expect(one.dates.length, greaterThan(2));
  });

  test('one that is over begins again today, or after what was paid', () async {
    final id = await _create(_agreed(_nov));
    await _pay(_nov, 8000);
    await _store.series.end(id, _nov, _change());
    expect((await _one(id)).next, isNull);
    expect((await _one(id)).agreed.first, today);
    final once = await _create(
      _agreed(_jan, payee: 'Eau', recurrence: const Once()),
    );
    await _store.series.pay(once, _jan, on: today, change: _change());
    expect((await _one(once)).next, isNull);
    expect((await _one(once)).agreed.first, _jan.addDays(1));
  });

  test('the last day to cancel comes from its notice', () async {
    final id = await _create(
      _agreed(Day(2027, 9, 1), recurrence: const Yearly(month: 9, day: 1)),
      facts: (
        kind: SeriesKind.subscription,
        name: 'Journal',
        categoryId: null,
        isAutopay: true,
        noticeDays: 30,
        commitmentEndsOn: null,
        plannedEndOn: null,
        isReminderOn: true,
        leadDays: 3,
        isCountedOn: true,
        isEstimateCounted: true,
        isUseAsked: true,
      ),
    );
    expect((await _one(id)).cancelBefore, Day(2027, 8, 2));
    final payee = (await _store.payees.watch().first).single.id;
    await _store.payees.setCancelling(
      payee,
      url: ' https://example.org ',
      notes: ' ',
      change: _change(),
    );
    final one = await _one(id);
    expect((one.cancelUrl, one.cancelNotes), ('https://example.org', null));
  });

  test('payees and categories that become one take it with them', () async {
    final categories = await _store.categories.watch().first;
    String named(String key) =>
        categories.firstWhere((one) => one.nameKey == key).id!;
    await _pay(_dec, 8000, payee: 'EDF');
    final id = await _create(
      _agreed(_dec),
      facts: (
        kind: SeriesKind.bill,
        name: null,
        categoryId: named('food.groceries'),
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
    );
    final payees = {
      for (final one in await _store.payees.watch().first) one.name: one.id,
    };
    expect(await _told(id), ['2026-12-05 missed']);
    await _store.payees.merge(
      from: payees['Énergie']!,
      into: payees['EDF']!,
      change: _change(),
    );
    expect((await _told(id)).single, contains('paid'));
    expect((await _one(id)).payee, 'EDF');
    final into = categories
        .firstWhere(
          (one) =>
              one.kind == CategoryKind.expense &&
              one.system == null &&
              one.parentId != null &&
              one.nameKey != 'food.groceries',
        )
        .id!;
    await _store.categories.merge(
      from: named('food.groceries'),
      into: into,
      change: _change(),
    );
    expect((await _one(id)).facts.categoryId, into);
  });

  /// The same rules, told entry by entry: nothing here comes from the queries.
  Future<List<Settlement>> naive(
    List<Entry> entries,
    Map<String, String> paysBack,
    Set<String> named,
    Day since,
  ) async {
    final purchases = {
      for (final entry in entries)
        if (entry case Payment(:final id?, :final amount, :final foreign))
          if ((foreign?.original ?? amount).isNegative) id,
    };
    return [
      for (final entry in entries)
        if (entry.day >= since || named.contains(entry.id))
          switch (entry) {
            Payment(:final id)
                when purchases.contains(paysBack[id]) && !named.contains(id) =>
              null,
            Payment(:final payee) => Settlement(
              id: entry.id!,
              day: entry.day,
              amount: entry.foreign?.status == FxStatus.unconverted
                  ? entry.foreign!.original.abs()
                  : entry.amount.abs(),
              charged: entry.foreign?.original.abs(),
              accountId: entry.accountId,
              payeeId: payee,
              isIncome: !(entry.foreign?.original ?? entry.amount).isNegative,
            ),
            Transfer() => Settlement(
              id: entry.id!,
              day: entry.day,
              amount: entry.sent,
              charged: entry.received,
              accountId: entry.fromId,
              toAccountId: entry.toId,
            ),
          },
    ].nonNulls.toList();
  }

  for (var seed = 1; seed <= 20; seed++) {
    test('the queries see what the entries say ($seed)', () async {
      final random = Random(seed);
      T one<T>(List<T> all) => all[random.nextInt(all.length)];
      final accounts = [_bank, _savings, _dollars];
      Currency of(String account) => account == _dollars ? _usd : _eur;
      final ids = <String>[];
      for (var i = 0; i < 60; i++) {
        final day = Day(2026, 9, 1).addDays(random.nextInt(120));
        final account = one(accounts);
        final minor = 1000 + 50 * random.nextInt(4);
        final amount = Money(
          random.nextInt(5) == 0 ? minor : -minor,
          of(account),
        );
        final Entry entry;
        if (random.nextInt(4) == 0) {
          final to = one([...accounts]..remove(account));
          entry = Transfer(
            fromId: account,
            toId: to,
            day: day,
            sent: amount.abs(),
            received: Money(minor, of(to)),
          );
        } else {
          final isAbroad = random.nextInt(4) == 0;
          final waits = isAbroad && random.nextBool();
          final own = waits ? Money.zero(of(account)) : amount;
          entry = Payment(
            accountId: account,
            day: day,
            amount: own,
            splits: [Split(amount: own)],
            payee: one(['Énergie', 'Eau', 'Autre', null]),
            fees: [
              if (random.nextInt(6) == 0)
                Fee(amount: _euros(1000), accountId: _bank),
            ],
            foreign: !isAbroad
                ? null
                : ForeignAmount(
                    original: Money(
                      amount.isNegative ? -minor : minor,
                      Currency.of('TND'),
                    ),
                    status: waits ? FxStatus.unconverted : FxStatus.realised,
                  ),
          );
        }
        ids.addAll(await _store.entries.save([entry], _change()));
      }
      // Some of what came in pays back what went out, or another income.
      final paysBack = <String, String>{};
      final named = <String>{};
      final all = [...(await _live(ids)).whereType<Payment>()];
      bool isIn(Payment one) =>
          !(one.foreign?.original ?? one.amount).isNegative;
      for (final back in all.where(isIn)) {
        final bought = one(all);
        if (!isIn(bought)) {
          await _store.repayments.link(bought.id!, back.id!, _change());
          paysBack[back.id!] = bought.id!;
        }
      }
      for (var i = 0; i < 6; i++) {
        await _store.entries.delete(one(ids), _change());
      }

      Agreed agreed(SeriesKind kind) {
        final first = Day(2026, 9, 1).addDays(random.nextInt(40));
        final account = one(accounts);
        return _agreed(
          first,
          recurrence: one([
            Monthly(day: first.day),
            Weekly(weekdays: [first.weekday]),
          ]),
          price: Money(
            1000 + 50 * random.nextInt(4),
            Currency.of(one(['EUR', 'USD', 'TND'])),
          ),
          account: account,
          payee: one(['Énergie', 'Eau']),
          to: kind == SeriesKind.transfer
              ? one([...accounts]..remove(account))
              : null,
        );
      }

      for (final kind in SeriesKind.values) {
        final id = await _create(agreed(kind), facts: _of(kind));
        if (random.nextBool()) {
          final live = await _store.entries.read(one(ids));
          final date = one((await _one(id)).dates).day;
          if (live != null) {
            named.add(live.id!);
            await _store.series.link(id, date, live.id!, _change());
          }
        }
      }
      final told = await _all();
      final names = {
        for (final one in await _store.payees.watch().first) one.id: one.name,
      };
      // The payees by their name, as the entries have them.
      final series = [
        for (final one in told)
          Series(
            id: one.id,
            isIncome: one.isIncome,
            said: one.series.said,
            refused: one.series.refused,
            terms: [
              for (final terms in one.series.terms)
                Terms(
                  from: terms.from,
                  anchor: terms.anchor,
                  recurrence: terms.recurrence,
                  price: terms.price,
                  accountId: terms.accountId,
                  toAccountId: terms.toAccountId,
                  payeeId: names[terms.payeeId],
                ),
            ],
          ),
      ];
      final since = [for (final one in series) one.terms.first.anchor]
          .reduce((a, b) => a < b ? a : b)
          .addDays(-daysEarly);
      final live = await _live(ids);
      final entries = [
        for (final day in {for (final one in live) one.day}.toList()..sort())
          ...live.where((one) => one.day == day),
      ];
      final expected = follow(
        series,
        await naive(entries, paysBack, named, since),
        today: today,
      );
      List<String> dates(String id, List<DueDate> all) => [
        for (final date in all)
          [
            id,
            date.day,
            date.state.name,
            date.paidBy?.id,
            date.charged,
            date.isByHand,
          ].join(' '),
      ];
      expect(
        [for (final one in told) ...dates(one.id, one.dates)],
        [
          for (final MapEntry(:key, :value) in expected.entries)
            ...dates(key, value),
        ],
      );
    });
  }

  test('years of entries do not slow it down', () async {
    final id = await _pay(Day(2022, 1, 1), 8000, payee: 'Payee 0');
    final row = await _db
        .customSelect('SELECT * FROM "transaction" LIMIT 1')
        .getSingle();
    for (var i = 1; i < 200; i++) {
      await _pay(Day(2022, 1, 1), 100, payee: 'Payee $i');
    }
    final columns = row.data.keys;
    final values = [
      for (final column in columns)
        switch (column) {
          'id' => "printf('%036d', i)",
          'date' => "date('2022-01-01', '+' || (i % 1800) || ' days')",
          'payee_id' =>
            '(SELECT id FROM payee '
                "WHERE display_name = 'Payee ' || (i % 200))",
          _ => 't.$column',
        },
    ];
    await _db.customStatement(
      'WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n '
      'WHERE i < 51000) INSERT INTO "transaction" (${columns.join(', ')}) '
      'SELECT ${values.join(', ')} FROM n, "transaction" t WHERE t.id = ?',
      [id],
    );
    for (var i = 0; i < 40; i++) {
      await _create(_agreed(Day(2022, 1, 5 + i % 20), payee: 'Payee $i'));
    }
    await _all();
    final watch = Stopwatch()..start();
    expect(await _all(), hasLength(40));
    // About 90 ms here. It would take seconds if each series read them again.
    expect(watch.elapsedMilliseconds, lessThan(600));
  });

  group('an undo', () {
    test('is refused once something else changed it', () async {
      final id = await _create(_agreed(_dec));
      final undo = await _store.series.skip(id, _dec, _change());
      final other = await _create(_agreed(_dec, payee: 'Eau'));
      await _store.series.skip(other, _dec, _change());
      await _store.series.unsay(id, _dec, _change());
      await expectLater(
        _store.series.undo(undo, _change()),
        _refused(SeriesProblem.changedSince),
      );
      expect((await _told(other)).single, contains('skipped'));
    });

    test('of a deletion leaves a payment to who has it now', () async {
      final id = await _create(_agreed(_dec));
      final other = await _create(_agreed(_dec, payee: 'Eau'));
      final paid = await _pay(_nov, 8000, payee: 'Autre');
      await _store.series.link(id, _dec, paid, _change());
      final undo = await _store.series.delete(id, _change());
      expect(await _all(), hasLength(1));
      await _store.series.link(other, _dec, paid, _change());
      await _store.series.undo(undo, _change());
      expect(await _told(id), ['2026-12-05 missed']);
      expect((await _told(other)).single, contains('by hand'));
    });

    for (var seed = 1; seed <= 40; seed++) {
      test('gives back all that was there ($seed)', () async {
        final random = Random(seed);
        T one<T>(List<T> all) => all[random.nextInt(all.length)];
        Day day() => Day(2026, 9, 1).addDays(random.nextInt(130));
        Agreed agreed(Day first) => _agreed(
          first,
          recurrence: one([
            Monthly(day: first.day),
            Weekly(weekdays: [first.weekday]),
            const Monthly(day: lastDayOfMonth),
          ]),
          price: _euros(1000 + 100 * random.nextInt(4)),
          payee: one(['Énergie', 'Eau']),
          account: one([_bank, _savings]),
        );
        final paid = <String>[
          for (var i = 0; i < 12; i++)
            await _pay(
              day(),
              1000 + 100 * random.nextInt(4),
              payee: one(['Énergie', 'Eau', 'Autre']),
            ),
        ];
        final ids = [await _create(agreed(_sep)), await _create(agreed(_oct))];
        for (var turn = 0; turn < 12; turn++) {
          final before = await _whole();
          final id = one(ids);
          final now = await _one(id);
          final date = now.dates.isEmpty ? day() : one(now.dates).day;
          final change = _change();
          Future<SeriesUndo> act() async => switch (random.nextInt(8)) {
            0 => await _store.series.skip(id, date, change),
            1 => await _store.series.unsay(id, date, change),
            2 => await _store.series.link(id, date, one(paid), change),
            3 => await _store.series.refuse(id, one(paid), change),
            4 => await _store.series.end(id, day(), change),
            5 => await _store.series.end(id, null, change),
            6 => (await _store.series.create(
              _bill,
              agreed(day()),
              change,
            )).undo,
            _ => await _store.series.change(
              id,
              _bill,
              change,
              agreed: agreed(now.agreed.first.addDays(random.nextInt(20))),
              keepsOpen: random.nextBool(),
            ),
          };

          final SeriesUndo undo;
          try {
            undo = await act();
          } on SeriesRefused catch (refused) {
            // Said before: nothing changed, and there is nothing to undo.
            expect(refused.problem, SeriesProblem.alreadySaid);
            expect(await _whole(), before);
            continue;
          }
          final after = await _all();
          final used = [
            for (final one in after)
              for (final date in one.dates) ?date.paidBy?.id,
          ];
          expect(used.toSet().length, used.length, reason: 'one date each');
          // Half of the time it stays, and the next ones rest on it.
          if (random.nextBool()) {
            await _store.series.undo(undo, _change());
            expect(await _whole(), before);
          }
        }
      });
    }
  });
}
