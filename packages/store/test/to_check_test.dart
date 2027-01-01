import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// Amounts that nobody knows before their day, as the store keeps them
/// (`OBL-009`, `ENG-035`).
void main() {
  late StoreDatabase db;
  late Store store;
  late String bank;
  var minute = 0;

  Money euros(int minor) => Money(minor, Currency.of('EUR'));

  Change change([Day? on]) {
    final change = changeAt(++minute);
    return Change(at: change.at, today: on ?? today, newId: change.newId);
  }

  Future<String> account(String name, {AccountType type = .current}) =>
      store.accounts.save(
        Account(
          name: name,
          type: type,
          country: 'FR',
          opening: euros(60000),
          openingDay: Day(2025, 1, 1),
        ),
        change(),
      );

  SeriesFacts facts({
    SeriesKind kind = .income,
    bool isCountedOn = true,
    bool isEstimateCounted = true,
    String? categoryId,
  }) => (
    kind: kind,
    name: null,
    categoryId: categoryId,
    isAutopay: true,
    noticeDays: null,
    commitmentEndsOn: null,
    plannedEndOn: null,
    isReminderOn: true,
    leadDays: 3,
    isCountedOn: isCountedOn,
    isEstimateCounted: isEstimateCounted,
    isUseAsked: true,
  );

  Agreed agreed(
    Day first, {
    int price = 240000,
    int? careful,
    String payee = 'Employeur',
    String? from,
    bool isVariable = true,
  }) => (
    first: first,
    recurrence: Monthly(day: first.day),
    price: euros(price),
    accountId: from ?? bank,
    toAccountId: null,
    payee: payee,
    isAmountVariable: isVariable,
    careful: careful == null ? null : euros(careful),
    isChargeUnknown: false,
    trial: null,
  );

  Future<String> pay(
    Day day,
    int minor, {
    String payee = 'Employeur',
    String? to,
  }) async => (await store.entries.save([
    Payment(
      accountId: to ?? bank,
      day: day,
      amount: euros(minor),
      splits: [Split(amount: euros(minor))],
      payee: payee,
    ),
  ], change())).single;

  Future<Followed> read(String id, [Day? on]) async =>
      (await store.series.all(on ?? today)).singleWhere((one) => one.id == id);

  Future<ToCheck> asked(String id, [Day? on]) async =>
      (await read(id, on)).toCheck.single;

  Future<PocketAhead> pocket([Day? on]) async =>
      (await store.foresight.on(on ?? today)).single;

  setUp(() async {
    db = StoreDatabase(NativeDatabase.memory());
    store = Store(db);
    addTearDown(store.close);
    minute = 0;
    await store.identity.createOwner(owner, change());
    bank = await account('Banque');
  });

  test('a salary of today is asked for, and counted until then', () async {
    final before = await account('Autre');
    final (:id, undo: _) = await store.series.create(
      facts(),
      agreed(today, careful: 220000),
      change(),
    );
    final one = await asked(id);
    expect((one.date.day, one.askedOn, one.maybe), (today, today, null));
    expect(one.estimate, (usual: euros(240000), careful: euros(220000)));
    // It is no entry: the balance is what was written down.
    final balances = await store.accounts.balancesOn(today);
    expect(
      [for (final one in balances) one.balance],
      [euros(60000), euros(60000)],
    );
    final PocketAhead(:safe, :horizon) = await pocket();
    // What can be spent counts the least, and what is expected the usual.
    expect(safe.safe, euros(120000 + 220000));
    expect(safe.lateIncome, isEmpty);
    expect(horizon.days.first.expected, euros(120000 + 240000));
    expect(safe.days, 31);
    await store.accounts.archive(before, change());

    final undo = await store.series.link(
      id,
      today,
      await pay(today, 231500),
      change(),
    );
    expect((await read(id)).toCheck, isEmpty);
    expect((await pocket()).safe.safe, euros(60000 + 231500));
    await store.series.undo(undo, change());
    // The payment is of the employer and near the usual amount.
    expect((await read(id)).toCheck, isEmpty);
  });

  test('a bill counts the most that it can be', () async {
    final (:id, undo: _) = await store.series.create(
      facts(kind: .bill),
      agreed(today.addDays(4), price: 8000, careful: 12000, payee: 'Énergie'),
      change(),
    );
    // The one of the month after, on day 35, counts at its most too: no income
    // is planned, and what is due by day 45 is looked at.
    expect((await pocket()).safe.safe, euros(48000 - 12000));
    expect((await pocket()).horizon.days[4].expected, euros(52000));
    final due = today.addDays(4);
    final one = await asked(id, due);
    expect(one.estimate, (usual: euros(-8000), careful: euros(-12000)));
    expect((await pocket(due)).safe.safe, euros(48000 - 12000));
    await store.series.pay(id, due, on: due, change: change(due));
    expect((await read(id, due)).toCheck, isEmpty);
    expect((await pocket(due)).safe.safe, euros(52000 - 12000));
  });

  test('nothing is asked of the days before it was made', () async {
    final (:id, undo: _) = await store.series.create(
      facts(),
      agreed(today.addDays(-20)),
      change(),
    );
    final all = await read(id);
    expect([for (final one in all.waiting) one.day], [today.addDays(-20)]);
    expect(all.toCheck, isEmpty);
    // The same series later: its next date is.
    final next = all.dates[1].day;
    expect((await asked(id, next)).date.day, next);
    await store.series.change(id, facts(), change());
    expect((await asked(id, next)).date.day, next);
  });

  test('one that is put off is asked for again, and no more counted', () async {
    final (:id, undo: _) = await store.series.create(
      facts(),
      agreed(today),
      change(),
    );
    final tomorrow = today.addDays(1);
    await store.reminders.putOff(id, today, until: tomorrow, change: change());
    expect((await read(id)).toCheck, isEmpty);
    Future<void> isLate(Day on) async {
      final PocketAhead(:safe, :horizon) = await pocket(on);
      expect(safe.safe, euros(60000), reason: '$on');
      expect(safe.lateIncome.single.day, today);
      expect(horizon.days.first.expected, euros(60000));
    }

    await isLate(today);
    final one = await asked(id, tomorrow);
    expect((one.askedOn, one.estimate), (tomorrow, null));
    await isLate(tomorrow);
    await store.reminders.putOff(id, today, until: null, change: change());
    expect((await asked(id)).estimate, isNotNull);
  });

  test('money of another name may be it', () async {
    final (:id, undo: _) = await store.series.create(
      facts(),
      agreed(today),
      change(),
    );
    await pay(today, 4500, payee: 'Vente');
    expect((await asked(id)).maybe, isNull);
    final other = await pay(today, 231500, payee: 'Virement');
    final one = await asked(id);
    expect((one.maybe?.id, one.estimate), (other, null));
    // It is in the balance once.
    final PocketAhead(:safe, :horizon) = await pocket();
    expect(safe.safe, euros(60000 + 4500 + 231500));
    expect(horizon.days.first.expected, euros(60000 + 4500 + 231500));

    final undo = await store.series.refuse(id, other, change());
    expect((await asked(id)).maybe, isNull);
    expect((await asked(id)).estimate, isNotNull);
    await store.series.undo(undo, change());
    await store.series.link(id, today, other, change());
    expect((await read(id)).toCheck, isEmpty);
    // What settles one date is no guess of another series.
    final (id: second, undo: _) = await store.series.create(
      facts(),
      agreed(today, payee: 'Autre employeur'),
      change(),
    );
    expect((await asked(second)).maybe, isNull);
  });

  test('an odd amount of the same payer may be it', () async {
    final (:id, undo: _) = await store.series.create(
      facts(),
      agreed(today),
      change(),
    );
    final bonus = await pay(today, 110000);
    expect((await asked(id)).maybe?.id, bonus);
  });

  test('nothing is added to what was counted or stated', () async {
    final cash = await account('Espèces', type: .cash);
    final wages = await store.series.create(
      facts(),
      agreed(today, price: 30000, from: cash),
      change(),
    );
    final salary = await store.series.create(
      facts(),
      agreed(today, payee: 'Autre'),
      change(),
    );
    expect((await asked(wages.id)).estimate, isNotNull);
    await store.counts.save(
      cash,
      counted: euros(90000),
      expected: euros(60000),
      change: change(),
    );
    expect((await asked(wages.id)).estimate, isNull);
    expect((await asked(salary.id)).estimate, isNotNull);
    await store.accounts.reconcile(
      bank,
      day: today.addDays(-1),
      stated: euros(60000),
      change: change(),
    );
    expect((await asked(salary.id)).estimate, isNotNull);
    await store.accounts.reconcile(
      bank,
      day: today,
      stated: euros(60000),
      change: change(),
    );
    expect((await asked(salary.id)).estimate, isNull);
    expect((await pocket()).safe.safe, euros(150000));
  });

  test('a bill of its category may be it, whoever was paid', () async {
    final energy = (await store.categories.all())
        .firstWhere((one) => one.kind == .expense && one.parentId != null)
        .id!;
    final (:id, undo: _) = await store.series.create(
      facts(kind: .bill, categoryId: energy),
      agreed(today, price: 8000, payee: 'EDF'),
      change(),
    );
    Future<String> spend(
      int minor, {
      String? category,
      String? payee,
      String? id,
    }) async => (await store.entries.save([
      Payment(
        id: id,
        accountId: bank,
        day: today,
        amount: euros(-minor),
        splits: [Split(amount: euros(-minor), categoryId: category)],
        payee: payee,
      ),
    ], change())).single;
    await spend(9640, payee: 'Garage');
    await spend(1200, category: energy);
    expect((await asked(id)).maybe, isNull);
    final paid = await spend(9640, category: energy);
    expect((await asked(id)).maybe?.id, paid);
    // It was put in the wrong category, then back.
    await spend(9640, id: paid);
    expect((await asked(id)).maybe, isNull);
    await spend(9640, category: energy, id: paid);
    expect((await asked(id)).maybe?.id, paid);
    // Divided between two names, it is all of that category still.
    Future<void> divide(List<(int, String?, String?)> parts) =>
        store.entries.save([
          Payment(
            id: paid,
            accountId: bank,
            day: today,
            amount: euros(-9640),
            splits: [
              for (final (minor, category, person) in parts)
                Split(
                  amount: euros(-minor),
                  categoryId: category,
                  person: person,
                ),
            ],
          ),
        ], change());
    await divide([(5000, energy, 'Léa'), (4640, energy, null)]);
    expect((await asked(id)).maybe?.id, paid);
    expect((await asked(id)).estimate, isNull);
    await divide([(5000, energy, 'Léa'), (4640, null, null)]);
    expect((await asked(id)).maybe, isNull);
    await divide([(9640, energy, null)]);
    expect((await asked(id)).estimate, isNull);
    await store.series.refuse(id, paid, change());
    expect((await asked(id)).estimate!.usual, euros(-8000));
  });

  test('a fee is no bill, and an entry stands for one of two', () async {
    final all = await store.categories.all();
    Future<String> bill(String payee, int price, String categoryId) async =>
        (await store.series.create(
          facts(kind: .bill, categoryId: categoryId),
          agreed(today, price: price, payee: payee),
          change(),
        )).id;
    Future<void> spend(int minor, String? category, {int fee = 0}) =>
        store.entries.save([
          Payment(
            accountId: bank,
            day: today,
            amount: euros(-minor),
            splits: [Split(amount: euros(-minor), categoryId: category)],
            fees: [if (fee > 0) Fee(accountId: bank, amount: euros(fee))],
          ),
        ], change());
    final fees = await bill(
      'Banque',
      500,
      all.singleWhere((one) => one.system == .fxAndFees).id!,
    );
    await spend(10000, null, fee: 450);
    expect((await asked(fees)).maybe, isNull);
    expect((await asked(fees)).estimate!.usual, euros(-500));
    // Nor when the user names who took it.
    final fee = (await store.entries.readAll())
        .whereType<Payment>()
        .singleWhere((one) => one.feeOfId != null);
    await store.entries.save([
      Payment(
        id: fee.id,
        accountId: bank,
        day: today,
        amount: fee.amount,
        splits: fee.splits,
        payee: 'Banque',
        feeOfId: fee.feeOfId,
      ),
    ], change());
    expect((await asked(fees)).maybe, isNull);
    expect((await asked(fees)).estimate!.usual, euros(-500));

    final energy = all
        .firstWhere((one) => one.kind == .expense && one.parentId != null)
        .id!;
    final both = [
      await bill('Gaz', 7000, energy),
      await bill('EDF', 8000, energy),
    ];
    await spend(7500, energy);
    final waiting = [for (final id in both) await asked(id)];
    expect([for (final one in waiting) ?one.maybe], hasLength(2));
    expect([for (final one in waiting) ?one.estimate], hasLength(1));
    await spend(7900, energy);
    expect([for (final id in both) ?(await asked(id)).estimate], isEmpty);
  });

  test('what a count could not explain is not the salary', () async {
    final cash = await account('Espèces', type: .cash);
    final (:id, undo: _) = await store.series.create(
      facts(),
      agreed(today, price: 30000, from: cash),
      change(),
    );
    await store.counts.save(
      cash,
      counted: euros(90000),
      expected: euros(60000),
      change: change(),
    );
    expect((await asked(id)).maybe, isNull);
  });

  test('cash that a count held already is taken off the gap', () async {
    final cash = await account('Espèces', type: .cash);
    final (:id, undo: _) = await store.series.create(
      facts(kind: .bill),
      agreed(today, price: 3000, payee: 'Ménage', from: cash),
      change(),
    );
    await store.counts.save(
      cash,
      counted: euros(55000),
      expected: euros(60000),
      change: change(),
    );
    Future<Money> held() async =>
        (await store.accounts.watchBalances(today).first)
            .singleWhere((one) => one.account.id == cash)
            .balance;
    final [count] = await store.series.explainedBy(
      id,
      today,
      on: today,
      change: change(),
    );
    expect((count.gap, count.left), (euros(-5000), euros(-2000)));
    final undo = await store.series.pay(
      id,
      today,
      on: today,
      change: change(),
      explained: [count],
    );
    expect(await held(), euros(55000));
    await store.series.undo(undo, change());
    expect(await held(), euros(55000));
    expect((await asked(id)).date.isOpen, isTrue);
  });

  test('only asked for, when the user wants real amounts only', () async {
    final (:id, undo: _) = await store.series.create(
      facts(isEstimateCounted: false),
      agreed(today),
      change(),
    );
    expect((await asked(id)).estimate, isNull);
    expect((await read(id)).facts.isEstimateCounted, isFalse);
    expect((await pocket()).safe.safe, euros(60000));
    await store.series.change(id, facts(), change());
    expect((await asked(id)).estimate, isNotNull);
    // Nobody counts on it.
    await store.series.change(id, facts(isCountedOn: false), change());
    expect((await asked(id)).estimate, isNull);
    // Nothing is asked of an account that is closed.
    await store.accounts.archive(bank, change());
    expect((await read(id)).toCheck, isEmpty);
  });

  test('an amount to be careful with is on the right side', () async {
    Future<void> isRefused(SeriesKind kind, Agreed agreed) => expectLater(
      store.series.create(facts(kind: kind), agreed, change()),
      throwsA(
        isA<SeriesRefused>().having(
          (one) => one.problem,
          'problem',
          SeriesProblem.oddCareful,
        ),
      ),
    );
    await isRefused(.income, agreed(today, careful: 240000));
    await isRefused(.income, agreed(today, careful: 0));
    await isRefused(.bill, agreed(today, careful: 240000));
    await isRefused(.income, agreed(today, careful: 200000, isVariable: false));
  });

  test('three payments say a better usual amount', () async {
    final first = today.addDays(-92);
    final (:id, undo: _) = await store.series.create(
      facts(),
      agreed(first, careful: 238000),
      change(),
    );
    final days = (await read(id)).dates.map((one) => one.day).take(3).toList();
    await pay(days[0], 230000);
    await pay(days[1], 233000);
    expect((await read(id)).betterUsual, isNull);
    await expectLater(
      store.series.keepUsual(id, change()),
      throwsA(isA<SeriesRefused>()),
    );
    await pay(days[2], 231500);
    final better = (await read(id)).betterUsual!;
    expect((better.before, better.now), (euros(240000), euros(231500)));
    final undo = await store.series.keepUsual(id, change());
    final now = await read(id);
    // The least is above it now: it says nothing any more.
    expect((now.terms.price, now.terms.careful), (euros(231500), null));
    expect(now.terms.isAmountVariable, isTrue);
    expect(now.betterUsual, isNull);
    await store.series.undo(undo, change());
    expect((await read(id)).terms.careful, euros(238000));
  });

  test('a year holds what is counted until it is told', () async {
    final (:id, undo: _) = await store.series.create(
      facts(),
      agreed(today),
      change(),
    );
    final all = await store.series.all(today);
    expect(all.estimated, {(id, today)});
    expect(all.late, isEmpty);
    await pay(today, 240000, payee: 'Virement');
    final after = await store.series.all(today);
    expect(after.estimated, isEmpty);
    expect(after.late, {(id, today)});
  });

  test('a backup from before asks from the day it is brought back', () async {
    final day = today.addDays(-20);
    final (:id, undo: _) = await store.series.create(
      facts(),
      agreed(day),
      change(),
    );
    final (blocking: _, :rows) = await store.backup.read(change());
    final now = (await read(id)).dates[1].day;
    expect((await asked(id, now)).date.day, now);
    Uint8List without(String table, List<String> columns) => utf8.encode(
      [
        for (final line in const LineSplitter().convert(
          utf8.decode(rows!.tables[table]!),
        ))
          if (jsonDecode(line) case final Map<String, Object?> row)
            '${jsonEncode({for (final MapEntry(:key, :value) in row.entries)
              if (!columns.contains(key)) key: value})}\n',
      ].join(),
    );
    final old = (
      version: 17,
      tables: {
        for (final MapEntry(:key, :value) in rows!.tables.entries)
          if (key != 'kept_amount' &&
              key != 'rating' &&
              !key.startsWith('zakat_') &&
              !const {
                'attachment', 'receipt', 'receipt_line', 'payment_name', //
                'person', 'loan_change', 'event',
                'import_touched',
              }.contains(key))
            key: value,
        'account': without('account', [
          'expiry_unit',
          'expiry_count',
          'expiry_on',
          'monthly_use',
          'monthly_fee_minor',
          'monthly_use_said_on',
        ]),
        'transaction': without('transaction', [
          'is_to_review',
          'is_by_card',
          'event_id',
          'former_category',
        ]),
        'series': without('series', [
          'is_estimate_counted',
          'asked_from',
          'is_use_asked',
        ]),
        'series_terms': without('series_terms', ['careful_minor']),
        'transaction_split': without('transaction_split', ['person_id']),
      },
    );
    await store.backup.restore(
      old,
      madeAt: null,
      size: 1,
      change: change(now.addDays(1)),
    );
    expect((await read(id, now)).toCheck, isEmpty);
    expect((await read(id, now)).waiting, hasLength(2));
    final next = (await read(id, now)).dates[2].day;
    expect((await asked(id, next)).estimate?.usual, euros(240000));
  });
}
