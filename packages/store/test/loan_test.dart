import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/month_repository.dart';
import 'package:store/src/repositories/repayment_repository.dart';
import 'package:store/src/repositories/usual_rows.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');
Money _euros(int minor) => Money(minor, _eur);

/// Money lent and borrowed (`LED-020`). Today is 22 December 2026.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late StoreDatabase db;
  late Store store;
  late String bank;
  late String cash;
  late String groceries;
  late String gifts;
  var minute = 0;
  Change change() => changeAt(++minute);
  Day on(int days) => today.addDays(days);

  Future<void> open() async {
    db = StoreDatabase(memory());
    store = Store(db);
    addTearDown(store.close);
    await store.identity.createOwner(owner, change());
    [bank, cash] = [
      for (final (name, type) in [
        ('Banque', AccountType.current),
        ('Espèces', AccountType.cash),
      ])
        await store.accounts.save(
          Account(
            name: name,
            type: type,
            country: 'FR',
            opening: _euros(500000),
            openingDay: on(-200),
          ),
          change(),
        ),
    ];
    final all = await store.categories.watch().first;
    String of(String key) => all.singleWhere((one) => one.nameKey == key).id!;
    groceries = of('food.groceries');
    gifts = of('family.gifts');
  }

  setUp(() async {
    minute = 0;
    await open();
  });

  Future<String> save(Entry entry) async =>
      (await store.entries.save([entry], change())).single;

  Payment loanOf(
    int minor,
    int days, {
    String? id,
    String who = 'Sami',
    String? from,
    String? note,
    ForeignAmount? foreign,
    Day? expiresOn,
    String? rawText,
  }) => Payment(
    id: id,
    accountId: from ?? bank,
    day: on(days),
    amount: _euros(minor),
    splits: [Split(amount: _euros(minor), person: who)],
    isLoan: true,
    note: note,
    foreign: foreign,
    expiresOn: expiresOn,
    rawText: rawText,
  );

  /// Below zero it was given.
  Future<String> loan(int minor, int days, {String who = 'Sami'}) =>
      save(loanOf(minor, days, who: who));

  Payment spentOf(
    int minor,
    int days, {
    String? id,
    String? payee = 'Épicerie',
    String? by,
    String? who,
    String? guessed,
    bool isExpectedBack = false,
    List<Fee> fees = const [],
    Cover? cover,
  }) => Payment(
    id: id,
    accountId: bank,
    day: on(days),
    amount: _euros(minor),
    splits: [
      Split(
        amount: _euros(minor),
        categoryId: guessed ?? by ?? (minor < 0 ? groceries : null),
        source: guessed != null
            ? .starter
            : by == null && minor > 0
            ? .none
            : .user,
        proposedId: guessed,
        person: who,
      ),
    ],
    payee: payee,
    isExpectedBack: isExpectedBack,
    fees: fees,
    cover: cover,
  );

  Future<String> spend(int minor, int days, {String? payee = 'Épicerie'}) =>
      save(spentOf(minor, days, payee: payee));

  Future<Payment> read(String id) async =>
      (await store.entries.read(id))! as Payment;

  Future<LoansOf> sami([Currency? currency]) async =>
      (await store.loans.watch(today).first).singleWhere(
        (one) => one.name == 'Sami' && one.currency == (currency ?? _eur),
      );

  Future<int> owed() async => (await sami()).trail.now.minor;

  group('a loan is written', () {
    for (final minor in [-5000, 5000]) {
      test('$minor, and read again with its person', () async {
        final id = await save(
          Payment(
            accountId: bank,
            day: today,
            amount: _euros(minor),
            // What no loan has is not kept.
            splits: [
              Split(
                amount: _euros(minor),
                person: ' Sami ',
                categoryId: groceries,
                source: .user,
              ),
            ],
            payee: 'Épicerie',
            isLoan: true,
            isExpectedBack: true,
            isOccasional: true,
            isByCard: true,
            note: 'Retour',
          ),
        );
        final one = await read(id);
        expect(one.isLoan, isTrue);
        expect(one.splits.single.person, 'Sami');
        expect((one.payee, one.note), (null, 'Retour'));
        expect((one.isExpectedBack, one.isOccasional), (false, false));
        expect(one.isByCard, isNull);
        expect(
          (await store.accounts.balancesOn(today)).first.balance.minor,
          [500000 + minor].single,
        );
        expect(one.splits.single.source, CategorySource.rule);
      });
    }

    test('an expense for the same person is none', () async {
      final id = await save(spentOf(-5000, 0, who: 'Sami'));
      expect((await read(id)).isLoan, isFalse);
    });

    test('with what a loan has to have', () async {
      for (final wrong in [
        loanOf(-5000, 0, who: ' '),
        Payment(
          accountId: bank,
          day: today,
          amount: _euros(-200),
          splits: [
            for (final who in ['Sami', 'Lina'])
              Split(amount: _euros(-100), person: who),
          ],
          isLoan: true,
        ),
        loanOf(-5000, 0, expiresOn: today),
        Payment(
          accountId: bank,
          day: today,
          amount: _euros(-200),
          splits: [Split(amount: _euros(-200), person: 'Sami')],
          fees: [Fee(accountId: bank, amount: _euros(10))],
          isLoan: true,
        ),
        Payment(
          accountId: bank,
          day: today,
          amount: _euros(-200),
          splits: [Split(amount: _euros(-200), person: 'Sami')],
          cover: (accountId: cash, amount: _euros(10)),
          isLoan: true,
        ),
      ]) {
        await expectLater(
          save(wrong),
          throwsA(
            isA<EntryRefused>().having((one) => one.problems, 'problems', {
              EntryProblem.badLoan,
            }),
          ),
        );
      }
      expect(await store.entries.readAll(), isEmpty);
    });
  });

  group('an expense becomes a loan', () {
    test('and is one again with all it had', () async {
      final id = await save(
        spentOf(-5000, -3, who: 'Lina', isExpectedBack: true),
      );
      final before = await read(id);
      await save(loanOf(-5000, -3, id: id));
      expect((await read(id)).isLoan, isTrue);
      expect(await owed(), 5000);
      await save(before);
      final again = await read(id);
      expect(again.isLoan, isFalse);
      expect((again.payee, again.isExpectedBack), ('Épicerie', true));
      expect(again.splits.single.person, 'Lina');
      expect(again.splits.single.categoryId, groceries);
      expect(await store.loans.watch(today).first, isEmpty);
    });

    test('and a loan again, without what was linked to it meanwhile', () async {
      final lent = await save(loanOf(-5000, -3));
      final came = await save(loanOf(2000, -2));
      final (given, received) = (await read(lent), await read(came));
      // The one is a purchase with a fee, which the other pays back in part,
      // and another account covers some of it.
      await save(
        spentOf(
          -5000,
          -3,
          id: lent,
          isExpectedBack: true,
          fees: [Fee(accountId: bank, amount: _euros(100))],
          cover: (accountId: cash, amount: _euros(1000)),
        ),
      );
      await save(spentOf(2000, -2, id: came));
      await store.repayments.link(lent, came, change());
      for (final one in [received, given]) {
        await expectLater(save(one), throwsA(isA<NoLoan>()));
        await store.loans.restore(one, change());
      }
      expect(await store.entries.readAll(), hasLength(2));
      for (final (before, id) in [(given, lent), (received, came)]) {
        final again = await read(id);
        expect((again.isLoan, again.fees.length), (true, 0));
        expect((again.amount, again.cover), (before.amount, null));
        expect(again.splits.single.person, before.splits.single.person);
        expect(await store.loans.whyNot(id, today), isEmpty);
      }
      expect(await owed(), 3000);
    });

    Future<void> refused(String id, LoanBar why, {int minor = -5000}) async {
      expect(await store.loans.whyNot(id, today), {why});
      await expectLater(
        save(loanOf(minor, 0, id: id)),
        throwsA(isA<NoLoan>().having((one) => one.reasons, 'reasons', {why})),
      );
      expect((await read(id)).isLoan, isFalse);
    }

    test('not with a repayment, on either side', () async {
      final paid = await save(spentOf(-5000, 0, isExpectedBack: true));
      final back = await spend(5000, 0);
      expect(await store.loans.whyNot(paid, today), isEmpty);
      await store.repayments.link(paid, back, change());
      await refused(paid, .repayment);
      await refused(back, .repayment, minor: 5000);
    });

    test('not with a fee, nor as one', () async {
      final id = await save(
        spentOf(
          -5000,
          0,
          fees: [Fee(accountId: bank, amount: _euros(100))],
        ),
      );
      await refused(id, .fee);
      final fee = (await read(id)).fees.single.id!;
      expect(await store.loans.whyNot(fee, today), {LoanBar.fee});
    });

    test('not when another account covers it', () async {
      final id = await save(
        spentOf(-5000, 0, cover: (accountId: cash, amount: _euros(1000))),
      );
      await refused(id, .covered);
    });

    test('not when it is what a count of the cash found', () async {
      await store.counts.save(
        cash,
        counted: _euros(400000),
        expected: _euros(500000),
        change: change(),
      );
      final id = (await store.entries.readAll()).single.id!;
      await refused(id, .counted);
    });

    Future<String> bill({bool isIncome = false}) async =>
        (await store.series.create(
          (
            kind: isIncome ? .income : .bill,
            name: null,
            categoryId: null,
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
          (
            first: today,
            recurrence: Yearly(month: today.month, day: today.day),
            price: _euros(5000),
            accountId: bank,
            toAccountId: null,
            payee: 'Eau',
            isAmountVariable: false,
            careful: null,
            isChargeUnknown: false,
            trial: null,
          ),
          change(),
        )).id;

    test('not when it settles a bill', () async {
      final series = await bill();
      final id = await spend(-5000, 0);
      await store.series.link(series, today, id, change());
      await refused(id, .bill);
    });

    test('nor when it settles one by itself, until the user says no', () async {
      final series = await bill();
      final id = await spend(-5000, 0, payee: 'Eau');
      expect(await store.loans.whyNot(id, today), {LoanBar.bill});
      // Another one of the same shop, that no date waited for.
      final other = await spend(-9900, -60, payee: 'Eau');
      expect(await store.loans.whyNot(other, today), isEmpty);
      await store.series.refuse(series, id, change());
      expect(await store.loans.whyNot(id, today), isEmpty);
    });

    test('nor when it is the income that was waited for', () async {
      await bill(isIncome: true);
      final id = await spend(5000, 0, payee: 'Eau');
      expect(await store.loans.whyNot(id, today), {LoanBar.bill});
    });

    test('a loan that was an expense for a moment is one again', () async {
      await bill();
      final id = await save(loanOf(-5000, 0));
      final before = await read(id);
      await save(spentOf(-5000, 0, id: id, payee: 'Eau'));
      expect(await store.loans.whyNot(id, today), {LoanBar.bill});
      await save(before);
      expect((await read(id)).isLoan, isTrue);
    });

    test('and no loan settles one later, by hand or by its text', () async {
      final series = await bill();
      final id = await save(loanOf(-5000, 0, rawText: 'VIR EAU'));
      await expectLater(
        store.series.link(series, today, id, change()),
        throwsA(isA<SeriesRefused>()),
      );
      final water = (await store.payees.watch().first)
          .singleWhere((one) => one.name == 'Eau')
          .id;
      await store.payees.claim(water, 'VIR EAU', change());
      expect((await read(id)).payee, isNull);
      final followed = (await store.series.all(today)).single;
      expect(followed.dates.map((one) => one.paidBy).nonNulls, isEmpty);
    });

    test('nor is it repaid once what repaid it is brought back', () async {
      for (final isOwed in [true, false]) {
        final paid = await save(spentOf(-5000, 0, isExpectedBack: true));
        final back = await spend(5000, 0);
        await store.repayments.link(paid, back, change());
        final (gone, id) = isOwed ? (back, paid) : (paid, back);
        await store.entries.delete(gone, change());
        await save(loanOf(isOwed ? -5000 : 5000, 0, id: id));
        await store.entries.bringBack(gone, change());
        expect(await store.loans.whyNot(id, today), isEmpty);
        // It can still be changed.
        await save(loanOf(isOwed ? -5100 : 5100, 0, id: id));
      }
    });

    test('a guess about it is neither kept nor refused', () async {
      await store.entries.save([
        spentOf(-5000, 0, guessed: groceries),
      ], change());
      final id = (await store.entries.readAll()).single.id!;
      await save(loanOf(-5000, 0, id: id));
      expect(await store.guesses.kept(), (kept: 0, all: 0));
    });
  });

  group('a loan is in no figure:', () {
    /// A year of ordinary money, and what is made of it.
    Future<void> live() async {
      for (var week = 1; week < 16; week++) {
        await spend(-4000 - week * 100, -7 * week);
        await spend(-1000, -7 * week - 2, payee: 'Café');
      }
      for (final days in [-22, -52, -83]) {
        await save(spentOf(200000, days, payee: 'Employeur'));
      }
      await store.budgets.save(
        (categoryId: groceries, currency: _eur, span: LimitSpan.period),
        amount: _euros(30000),
        from: Day(2026, 12, 1),
        change: change(),
      );
    }

    /// Lent and back, borrowed and given back: as much as before is there.
    Future<void> lend() async {
      for (final (minor, days, who) in [
        (-150000, -180, 'Sami'),
        (150000, -120, 'Sami'),
        (-150000, -60, 'Sami'),
        (150000, -20, 'Sami'),
        (90000, -6, 'Lina'),
        (-90000, -5, 'Lina'),
        (-70000, 0, 'Lina'),
        (70000, 0, 'Lina'),
      ]) {
        await loan(minor, days, who: who);
      }
    }

    Future<Map<String, Object?>> figures() async {
      final household = await db.household();
      final months = await db.monthsBetween(
        const Month(2026, 1),
        const Month(2026, 12),
        today,
      );
      final pocket = (await store.foresight.on(today)).single;
      final budget = await store.budgets.watch(on: today, today: today).first;
      final year = (await store.year.on(today)).single;
      final days = await store.months
          .watchDays(const Month(2026, 12), today: today)
          .first;
      final rows = await db.usualRowsOn(
        household,
        today,
        await store.series.all(today),
        await store.accounts.balancesOn(today),
      );
      return {
        'months': [
          for (final MapEntry(key: (month, _), value: one)
              in months.results.entries)
            '$month ${one.all.moneyIn} ${one.all.moneyOut} ${one.paidBack}',
        ],
        'recorded': {...months.recorded},
        'since': months.since,
        'safe': '${pocket.safe.safe} ${pocket.safe.perDay}',
        'left today': '${pocket.safe.leftToday} ${pocket.spentToday}',
        'low': '${pocket.horizon.lowPoint.expected}',
        'week': switch (pocket.week) {
          UsualWeek(:final typical, :final weeks, :final purchases) =>
            '$typical $weeks $purchases',
          Learning(:final weeks, :final purchases) => '$weeks $purchases',
        },
        'usual': '${rows.spentToday(_eur)}',
        'budget': [for (final one in budget.lines) '${one.state.spent}'],
        'year': [
          year.since,
          year.unknown,
          switch (year.end) {
            YearEstimate(:final result, :final usual) => '$result $usual',
            final other => '$other',
          },
        ],
        'days': [
          for (var day = 1; day < 32; day++)
            days.on(Day(2026, 12, day), _eur).moneyIn,
        ],
        'days out': [
          for (var day = 1; day < 32; day++)
            days.on(Day(2026, 12, day), _eur).moneyOut,
        ],
        'transfers': await store.transfers.count().first,
        'odd': (await store.insights.watchOdd(today).first).length,
      };
    }

    test('the same with them as without', () async {
      await live();
      final without = await figures();
      await lend();
      final found = await figures();
      for (final key in without.keys) {
        expect(found[key], without[key], reason: key);
      }
    });

    test('with a day to come, it is in the forecast and no income', () async {
      await loan(-30000, -2);
      await loan(30000, 5);
      final pocket = (await store.foresight.on(today)).single;
      expect(pocket.horizon.days.last.expected, _euros(1000000));
      expect(pocket.safe.income, isNull);
      expect(pocket.horizon.lowPoint.expected, _euros(970000));
    });

    test('nor does it repay a purchase, or wait to be', () async {
      final paid = await save(spentOf(-5000, -4, isExpectedBack: true));
      final back = await loan(5000, -1);
      expect([
        for (final one in await store.repayments.watchCameIn(paid).first)
          one.payment.id,
      ], isEmpty);
      await expectLater(
        store.repayments.link(paid, back, change()),
        throwsArgumentError,
      );
      final lent = await loan(-5000, -4);
      await expectLater(
        store.repayments.expect(lent, change(), isExpected: true),
        throwsArgumentError,
      );
      expect(await db.awaited(), hasLength(1));
    });

    test('nor is it proposed as a transfer, by hand or from a file', () async {
      await loan(-5000, -1);
      await save(loanOf(5000, -1, from: cash, who: 'Lina'));
      expect(await store.transfers.count().first, 0);
      await loan(-7000, -1);
      await spend(-9000, -1);
      Future<String?> other(int minor) async =>
          ((await store.imports.judge(cash, [
                    StatementLine(
                      line: 1,
                      day: on(-1),
                      amount: _euros(minor),
                      label: 'VERSEMENT',
                    ),
                  ])).single
                  as NewLine)
              .peerId;
      expect(await other(7000), isNull);
      expect(await other(9000), isNotNull);
    });

    test('a line of a file completes it, and it is still one', () async {
      final id = await loan(-5000, -1);
      final lines = [
        StatementLine(
          line: 1,
          day: today,
          amount: _euros(-5000),
          label: 'VIR SEPA SAMI',
        ),
      ];
      final [seen] = await store.imports.judge(bank, lines);
      await store.imports.save(
        StatementImport(
          accountId: bank,
          fileName: 'releve.csv',
          sha256: 'file',
          lines: [(seen: seen, choice: CompleteEntry(id))],
        ),
        change(),
      );
      final one = await read(id);
      expect(
        (one.isLoan, one.payee, one.rawText),
        (true, null, 'VIR SEPA SAMI'),
      );
      expect(one.splits.single.person, 'Sami');
      expect(await owed(), 5000);
      expect(await store.entries.readAll(), hasLength(1));
    });

    test('nor is it the purchase of a receipt', () async {
      await loan(-1800, 0);
      expect(
        await store.receipts.alreadyPaid(day: today, total: _euros(1800)),
        isEmpty,
      );
    });

    test('nor what a limit for a day counts', () async {
      final held = (await store.accounts.balancesOn(today)).first.account;
      await store.accounts.save(
        Account(
          id: held.id,
          name: held.name,
          type: held.type,
          country: held.country,
          opening: held.opening,
          openingDay: on(-200),
          limits: const AccountLimits(beyond: .stop, dayMostMinor: 2500),
        ),
        change(),
      );
      await spend(-1000, 0);
      await loan(-2000, 0);
      final one = (await store.accounts.watchLimited(today).first).single;
      expect(one.left, _euros(1500));
    });

    test('nor what is said of a limit while it is typed', () async {
      await store.budgets.save(
        (categoryId: groceries, currency: _eur, span: LimitSpan.period),
        amount: _euros(1000),
        from: Day(2026, 12, 1),
        change: change(),
      );
      final running = await store.budgets.watchRunning(today: today).first;
      Payment of({required bool isLoan}) => Payment(
        accountId: bank,
        day: today,
        amount: _euros(-5000),
        splits: [
          Split(
            amount: _euros(-5000),
            categoryId: groceries,
            person: 'Sami',
            source: .user,
          ),
        ],
        isLoan: isLoan,
      );
      expect(running.after(of(isLoan: false)), hasLength(1));
      expect(running.after(of(isLoan: true)), isEmpty);
    });

    test('a search finds it by its name, and its sum leaves it out', () async {
      final id = await loan(-5000, -1);
      await spend(-700, -1);
      await save(spentOf(-300, -1, who: 'Sami'));
      final byName = await store.entries
          .watchFound(const EntryFilter(text: 'sam'), limit: 9)
          .first;
      expect([for (final one in byName.entries) one.id], [id]);
      expect((byName.count, byName.loans), (1, 1));
      expect(byName.totals, isEmpty);
      final all = await store.entries
          .watchFound(const EntryFilter(), limit: 9)
          .first;
      expect((all.count, all.loans), (3, 1));
      expect(all.totals.single.total, _euros(-1000));
      final person = (await sami()).personId;
      final his = await store.entries
          .watchFound(EntryFilter(personId: person), limit: 9)
          .first;
      expect((his.count, his.loans), (2, 1));
      expect(his.totals.single.total, _euros(-300));
      final none = await store.entries
          .watchFound(const EntryFilter(isUncategorised: true), limit: 9)
          .first;
      expect(none.count, 0);
    });

    test('the day of one has a mark in the calendar', () async {
      await loan(-5000, -1);
      final days = await store.months
          .watchDays(const Month(2026, 12), today: today)
          .first;
      expect(days.on(on(-1), _eur).isMarked, isTrue);
      expect(days.on(on(-2), _eur).isMarked, isFalse);
    });
  });

  group('what a person owes', () {
    test('is what was given, less what came back', () async {
      final one = await loan(-20000, -40);
      final two = await loan(20000, -10);
      await loan(-5000, -3, who: 'Lina');
      final trail = (await sami()).trail;
      expect(trail.now, _euros(0));
      expect(trail.lines.first.pair?.id, two);
      expect(trail.lines.last.pair?.id, one);
      expect((await sami()).given, _euros(20000));
      expect((await sami()).received, _euros(20000));
      final all = await store.loans.watch(today).first;
      expect([for (final one in all) one.name], ['Lina', 'Sami']);
    });

    test('counts what is planned apart', () async {
      await loan(-6000, -10);
      await loan(6000, 5);
      final now = await sami();
      expect((now.given, now.received), (_euros(6000), _euros(0)));
      expect(
        (now.trail.now, now.trail.expected),
        (_euros(6000), _euros(-6000)),
      );
    });

    test('is in the currency that was typed', () async {
      await save(
        Payment(
          accountId: bank,
          day: on(-1),
          amount: Money.zero(_eur),
          splits: [Split(amount: Money.zero(_eur), person: 'Sami')],
          isLoan: true,
          foreign: ForeignAmount(
            original: Money(-100000, _tnd),
            status: FxStatus.unconverted,
          ),
        ),
      );
      expect((await sami(_tnd)).trail.now, Money(100000, _tnd));
    });

    test('starts before the app, and can be settled and taken back', () async {
      final start = await store.loans.start(
        ' Sami ',
        _euros(8000),
        on(-90),
        change(),
      );
      await loan(-2000, -5);
      expect(await owed(), 10000);
      final person = (await sami()).personId;
      final settled = await store.loans.settle(person, _eur, change());
      expect(await owed(), 0);
      expect((await sami()).given, _euros(2000));
      await expectLater(
        store.loans.settle(person, _eur, change()),
        throwsStateError,
      );
      await expectLater(
        store.loans.takeBack(start, change()),
        throwsStateError,
      );
      await store.loans.takeBack(settled, change());
      expect(await owed(), 10000);
      await store.loans.bringBack(settled, change());
      expect(await owed(), 0);
      await store.loans.takeBack(settled, change());
      await store.loans.takeBack(start, change());
      expect(await owed(), 2000);
      // No account moved.
      expect(
        (await store.accounts.balancesOn(today)).first.balance,
        _euros(498000),
      );
    });

    test('is not settled while a return has a day to come', () async {
      await loan(-2000, -5);
      await loan(1000, 5);
      final person = (await sami()).personId;
      await expectLater(
        store.loans.settle(person, _eur, change()),
        throwsStateError,
      );
    });

    test('a start of nothing, or of nobody, is refused', () async {
      for (final (name, amount) in [('Sami', 0), (' ', 100)]) {
        await expectLater(
          store.loans.start(name, _euros(amount), today, change()),
          throwsArgumentError,
        );
      }
    });

    test('was a gift: an expense of its day, until it is undone', () async {
      final id = await save(loanOf(-5000, -40, note: 'Naissance'));
      final other = await loan(-3000, -10);
      final person = (await sami()).personId;
      final before = await store.loans.makeGifts(person, _eur, {id}, change());
      expect(await owed(), 3000);
      final gift = await read(id);
      expect((gift.isLoan, gift.note, gift.day), (false, 'Naissance', on(-40)));
      expect(gift.splits.single.person, 'Sami');
      expect(gift.splits.single.categoryId, gifts);
      expect((await sami()).gifts, [
        (entryId: id, day: on(-40), amount: _euros(5000)),
      ]);
      await store.entries.save(before, change());
      expect(await owed(), 8000);
      expect((await sami()).gifts, isEmpty);
      // Both are, and then nobody owes anything: the gifts are still told.
      await store.loans.makeGifts(person, _eur, {id, other}, change());
      expect((await sami()).trail.lines, isEmpty);
      expect((await sami()).gifts, hasLength(2));
    });

    test('a loan that came back in part was none', () async {
      final id = await loan(-5000, -40);
      await loan(2000, -10);
      final person = (await sami()).personId;
      await expectLater(
        store.loans.makeGifts(person, _eur, {id}, change()),
        throwsStateError,
      );
      expect((await read(id)).isLoan, isTrue);
    });

    test('goes with the category that gifts were joined to', () async {
      final id = await loan(-5000, -40);
      await store.categories.merge(
        from: gifts,
        into: groceries,
        change: change(),
      );
      await store.loans.makeGifts((await sami()).personId, _eur, {
        id,
      }, change());
      expect((await read(id)).splits.single.categoryId, groceries);
    });
  });

  group('a name', () {
    test('typed with what was owed before goes with its undo', () async {
      Future<List<String>> names() async => [
        for (final one in await store.people.watch().first)
          if (one.name.startsWith('K')) one.name,
      ];
      final id = await store.loans.start('Kim', _euros(50), today, change());
      expect(await names(), ['Kim']);
      await store.loans.undoStart(id, change());
      expect(await names(), isEmpty);

      final first = await store.loans.start('Kim', _euros(5), today, change());
      final next = await store.loans.start('kim', _euros(2), today, change());
      await store.loans.undoStart(next, change());
      expect(await names(), ['Kim'], reason: 'it was there before');
      await store.loans.undoStart(first, change());
      expect(await names(), ['Kim'], reason: 'another one knew it');
    });

    test('of a loan is not removed, even of a deleted one', () async {
      final id = await loan(-5000, -3);
      Future<PaidFor> named() async => (await store.people.watch().first)
          .singleWhere((one) => one.name == 'Sami');
      final person = (await named()).id;
      expect(((await named()).entries, (await named()).isInLoans), (0, true));
      await store.entries.delete(id, change());
      expect((await named()).isInLoans, isTrue);
      await expectLater(
        store.people.remove(person, change()),
        throwsA(isA<NameInLoans>()),
      );
      await store.entries.bringBack(id, change());
      expect(await owed(), 5000);
    });

    test('nor one that owed before the app', () async {
      await store.loans.start('Sami', _euros(100), today, change());
      await expectLater(
        store.people.remove((await sami()).personId, change()),
        throwsA(isA<NameInLoans>()),
      );
    });

    test('that is made another has one trail with it', () async {
      await loan(-5000, -3);
      await store.loans.start('Samy', _euros(100), on(-9), change());
      final all = await store.people.watch().first;
      String of(String name) => all.singleWhere((one) => one.name == name).id;
      await store.people.merge(
        from: of('Samy'),
        into: of('Sami'),
        change: change(),
      );
      expect(await owed(), 5100);
      expect(await store.loans.watch(today).first, hasLength(1));
    });
  });
}
