import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// The result of a month (`ENG-029`), as the ledger gives it.
late StoreDatabase _db;
late Store _store;
late String _bank;
late String _savings;
late String _dinars;
late Map<String, String> _categories;
int _minute = 0;

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');
const _november = Month(2026, 11);
const _december = Month(2026, 12);

Change _change() => changeAt(++_minute);

Future<String> _account(
  String name,
  Currency currency, {
  bool isOnBudget = true,
}) => _store.accounts.save(
  Account(
    name: name,
    type: AccountType.current,
    country: 'FR',
    opening: Money(100000, currency),
    openingDay: Day(2026, 11, 20),
    isOnBudget: isOnBudget,
  ),
  _change(),
);

Future<String> _pay(
  int minor, {
  String? id,
  String? account,
  Day? day,
  String? category,
  bool isOccasional = false,
  ForeignAmount? foreign,
  List<Fee> fees = const [],
  List<(int, String?)>? parts,
}) async {
  final currency = account == _dinars ? _tnd : _eur;
  return (await _store.entries.save([
    Payment(
      id: id,
      accountId: account ?? _bank,
      day: day ?? today,
      amount: Money(minor, currency),
      splits: [
        for (final (minor, category) in parts ?? [(minor, category)])
          Split(
            amount: Money(minor, currency),
            categoryId: category == null ? null : _categories[category],
          ),
      ],
      isOccasional: isOccasional,
      foreign: foreign,
      fees: fees,
    ),
  ], _change())).single;
}

Future<String> _move(
  String from,
  String to,
  Money sent,
  Money received, {
  Day? day,
  Day? arrivalDay,
  List<Fee> fees = const [],
}) async => (await _store.entries.save([
  Transfer(
    fromId: from,
    toId: to,
    day: day ?? today,
    sent: sent,
    received: received,
    arrivalDay: arrivalDay,
    fees: fees,
  ),
], _change())).single;

Future<void> _link(String purchase, String repayment) =>
    _store.repayments.link(purchase, repayment, _change());

Future<void> _rate(String rate, {Day? day}) => _store.rates.keep([
  DatedRate(
    day: day ?? today,
    rate: FxRate(
      base: _eur,
      quote: _tnd,
      value: Decimal.parse(rate),
      day: day ?? today,
      provider: FxProvider.bct,
    ),
  ),
], _change());

Future<Months> _results({Day? until}) => _store.months
    .watch(first: _november, last: _december, until: until ?? today)
    .first;

Future<MonthResult?> _of(Month month, {Currency? currency, Day? until}) async =>
    (await _results(until: until)).results[(month, (currency ?? _eur).code)];

(int, int) _figures(MonthResult? result) =>
    (result!.all.moneyIn.minor, result.all.moneyOut.minor);

/// The entries that a figure opens.
Future<Set<String?>> _behind(
  MonthSide side, {
  Month month = _december,
  Currency? currency,
  Currency? other,
  Day? until,
  bool isWithoutOccasional = false,
}) async {
  final found = await _store.entries
      .watchFound(
        EntryFilter(
          figure: MonthFigure(
            month: month,
            until: until ?? today,
            currency: currency ?? _eur,
            side: side,
            other: other,
            isWithoutOccasional: isWithoutOccasional,
          ),
        ),
        limit: 99,
      )
      .first;
  return {for (final entry in found.entries) entry.id};
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUp(() async {
    _db = StoreDatabase(memory());
    addTearDown(_db.close);
    _store = Store(_db);
    await _store.identity.createOwner(owner, _change());
    _bank = await _account('Banque', _eur);
    _savings = await _account('Livret', _eur, isOnBudget: false);
    _dinars = await _account('Tunis', _tnd);
    _categories = {
      for (final category in await _store.categories.watch().first)
        ?category.nameKey: category.id!,
    };
  });

  test('a ledger without an owner has no month', () async {
    final db = StoreDatabase(memory());
    addTearDown(db.close);
    final months = await Store(db).months
        .watch(first: _november, last: _december, until: today)
        .first;
    expect(months.results, isEmpty);
    expect(months.recorded, isEmpty);
  });

  test('money in and money out, by the kind of the category', () async {
    final salary = await _pay(200000, category: 'income.salary');
    final food = await _pay(-10000, category: 'food.groceries');
    final gift = await _pay(3000);
    final lost = await _pay(-700);
    final back = await _pay(2000, category: 'food.groceries');
    final result = await _of(_december);
    expect(_figures(result), (203000, 8700));
    expect(await _behind(MonthSide.moneyIn), {salary, gift});
    expect(await _behind(MonthSide.moneyOut), {food, lost, back});
    expect(await _of(_november), isNull);
  });

  test('"without a category" is no category, whatever its kind', () async {
    final gift = await _pay(3000, category: 'other.uncategorised');
    await _pay(-700, category: 'other.uncategorised');
    expect(_figures(await _of(_december)), (3000, 700));
    expect(await _behind(MonthSide.moneyIn), {gift});
  });

  test(
    'money put aside is in neither figure, and its account counts',
    () async {
      await _move(_bank, _savings, Money(50000, _eur), Money(50000, _eur));
      final months = await _results();
      expect(months.results, isEmpty);
      // The month is not an empty one all the same.
      expect(months.recorded, {_december});
      await _pay(125, account: _savings);
      expect(_figures(await _of(_december)), (125, 0));
      await _store.accounts.archive(_savings, _change());
      expect(_figures(await _of(_december)), (125, 0));
    },
  );

  test('what is older than its account was still spent', () async {
    await _pay(-4000, day: Day(2026, 11, 3));
    expect(_figures(await _of(_november)), (0, 4000));
  });

  test('each leg of an exchange is told on its own day', () async {
    final id = await _move(
      _bank,
      _dinars,
      Money(30000, _eur),
      Money(1005000, _tnd),
      day: Day(2026, 11, 30),
      arrivalDay: Day(2026, 12, 2),
      fees: [Fee(accountId: _bank, amount: Money(300, _eur))],
    );
    final euros = await _of(_november);
    expect(_figures(euros), (0, 300));
    expect(euros!.wentTo.single.money, Money(30000, _eur));
    expect(euros.wentTo.single.other.code, 'TND');
    expect(await _of(_december), isNull);
    final dinars = await _of(_december, currency: _tnd);
    expect(_figures(dinars), (0, 0));
    expect(dinars!.cameFrom.single.money, Money(1005000, _tnd));
    expect(await _behind(MonthSide.wentTo, month: _november, other: _tnd), {
      id,
    });
    expect(await _behind(MonthSide.cameFrom, currency: _tnd, other: _eur), {
      id,
    });
    expect(await _behind(MonthSide.moneyOut, month: _november), hasLength(1));
  });

  test('what came back lowers the month of the purchase', () async {
    final lunch = await _pay(-5000, day: Day(2026, 11, 25));
    final half = await _pay(3500, day: Day(2026, 11, 28));
    await _link(lunch, half);
    var november = await _of(_november);
    expect(_figures(november), (0, 1500));
    expect(november!.paidBack, Money(3500, _eur));
    expect(await _behind(MonthSide.moneyOut, month: _november), {lunch});
    expect(await _behind(MonthSide.moneyIn, month: _november), isEmpty);

    final rest = await _pay(2500, day: Day(2026, 12, 4));
    await _link(lunch, rest);
    november = await _of(_november);
    expect(_figures(november), (0, 0));
    final december = await _of(_december);
    expect(_figures(december), (1000, 0));
    expect(december!.beyond, Money(1000, _eur));
    expect(await _behind(MonthSide.moneyIn), {rest});
    // The same when the purchase is out of what is asked for.
    final alone = await _store.months
        .watch(first: _december, last: _december, until: today)
        .first;
    expect(_figures(alone.results[(_december, 'EUR')]), (1000, 0));

    await _store.entries.delete(lunch, _change());
    expect(_figures(await _of(_november)), (3500, 0));
    expect(_figures(await _of(_december)), (2500, 0));
  });

  test('a repayment in another currency follows its rate', () async {
    final lunch = await _pay(-5000, day: Day(2026, 12, 1));
    final dinars = await _pay(335000, account: _dinars, day: Day(2026, 12, 3));
    await _link(lunch, dinars);
    var euros = await _of(_december);
    expect(_figures(euros), (0, 5000));
    expect(euros!.estimated, 0);
    expect(await _behind(MonthSide.unknown), {dinars});
    expect(await _of(_december, currency: _tnd), isNull);

    await _rate('3.35', day: Day(2026, 12, 3));
    euros = await _of(_december);
    // 335 dinars are 100 euros: 50 of them beyond the purchase.
    expect(_figures(euros), (5000, 0));
    expect(euros!.estimated, 2);
    expect(await _behind(MonthSide.unknown), isEmpty);
    expect(await _behind(MonthSide.moneyIn), {dinars});
    expect(await _of(_december, currency: _tnd), isNull);
  });

  test(
    'money that came back without a rate is told to its own month',
    () async {
      Future<MonthVerdict?> december({Month first = _november}) async =>
          (await _store.months
                  .watch(first: first, last: _december, until: today)
                  .first)
              .results[(_december, 'EUR')]!
              .all
              .verdict;
      await _pay(-3000, day: Day(2026, 12, 9));
      expect(await december(), MonthVerdict.nothingCameIn);
      final lunch = await _pay(-5000, day: Day(2026, 11, 25));
      final dinars = await _pay(
        335000,
        account: _dinars,
        day: Day(2026, 12, 3),
      );
      await _link(lunch, dinars);
      // The purchase is among the months asked for, or not.
      expect(await december(), isNull);
      expect(await december(first: _december), isNull);
      await _rate('3.35', day: Day(2026, 12, 3));
      expect(await december(), MonthVerdict.saved);

      // It came back in euros, for a purchase that has no rate itself.
      await _store.entries.delete(lunch, _change());
      await _store.entries.delete(dinars, _change());
      expect(await december(), MonthVerdict.nothingCameIn);
      final hotel = await _pay(
        0,
        day: Day(2026, 11, 20),
        foreign: ForeignAmount(
          original: Money(-90000, Currency.of('XOF')),
          status: FxStatus.unconverted,
        ),
      );
      await _link(hotel, await _pay(4000, day: Day(2026, 12, 5)));
      expect(await december(), isNull);
      expect(await december(first: _december), isNull);
    },
  );

  // Each of three repayments has a rate, or waits for one; the months hold
  // something else, or nothing; the first rate arrives first, or the last.
  for (var which = 0; which < 32; which++) {
    test('what a month says of money that came in stays true as the rates '
        'arrive: $which', () async {
      const months = [Month(2026, 10), _november, _december];
      final isLastFirst = which & 16 != 0;
      Day third(Month month) => Day(month.year, month.month, 3);
      final lunch = await _pay(-5000, day: Day(2026, 9, 25));
      final waiting = <Month>{};
      for (final (index, month) in months.indexed) {
        if (which & 8 != 0) await _pay(-3000, day: third(month));
        final waits = which & (1 << index) != 0;
        if (waits) waiting.add(month);
        await _link(
          lunch,
          await (waits
              ? _pay(100000, account: _dinars, day: third(month))
              : _pay(2500, day: third(month))),
        );
      }

      /// The months that say that no money came in, in one way or another.
      Future<Set<Month>> withoutMoney({required bool alone}) async {
        final found = <Month>{};
        for (final month in months) {
          final read = await _store.months
              .watch(
                first: alone ? month : months.first,
                last: alone ? month : months.last,
                until: today,
              )
              .first;
          final result = read.results[(month, 'EUR')];
          if (result == null ||
              result.all.verdict == MonthVerdict.nothingCameIn) {
            found.add(month);
          }
        }
        return found;
      }

      var said = await withoutMoney(alone: false);
      expect(await withoutMoney(alone: true), said);
      if (waiting.isNotEmpty) expect(said, isEmpty);
      for (final month in isLastFirst ? waiting.toList().reversed : waiting) {
        await _rate('3.35', day: third(month));
        final now = await withoutMoney(alone: false);
        expect(await withoutMoney(alone: true), now);
        expect(now, containsAll(said), reason: 'once $month has its rate');
        said = now;
      }
    });
  }

  test(
    'a purchase without a rate is said, and counts once it has one',
    () async {
      final hotel = await _pay(
        0,
        day: Day(2026, 12, 10),
        foreign: ForeignAmount(
          original: Money(-335000, _tnd),
          status: FxStatus.unconverted,
        ),
      );
      var result = await _of(_december);
      expect(_figures(result), (0, 0));
      expect(await _behind(MonthSide.unknown), {hotel});
      await _rate('3.35', day: Day(2026, 12, 10));
      result = await _of(_december);
      expect(_figures(result), (0, 10000));
      expect(result!.estimated, 1);
      expect(await _behind(MonthSide.unknown), isEmpty);
    },
  );

  test('nothing after today counts', () async {
    await _pay(-100, day: today);
    final later = await _pay(-20, day: today.addDays(1));
    expect(_figures(await _of(_december)), (0, 100));
    expect(await _behind(MonthSide.moneyOut), isNot(contains(later)));
    final tomorrow = today.addDays(1);
    expect(_figures(await _of(_december, until: tomorrow)), (0, 120));
    expect(await _behind(MonthSide.moneyOut, until: tomorrow), contains(later));
  });

  test(
    'an occasional expense is in the result, and said, with its fee',
    () async {
      final balances = await _store.accounts.watchBalances(today).first;
      final wedding = await _pay(
        -160000,
        fees: [Fee(accountId: _bank, amount: Money(500, _eur))],
      );
      final plain = await _of(_december);
      await _pay(
        -160000,
        id: wedding,
        isOccasional: true,
        fees: ((await _store.entries.read(wedding))! as Payment).fees,
      );
      final marked = await _of(_december);
      expect(_figures(marked), _figures(plain));
      expect(plain!.occasional, Money(0, _eur));
      expect(marked!.occasional, Money(160500, _eur));
      expect(marked.withoutOccasional.moneyOut, Money(0, _eur));
      expect(await _behind(MonthSide.occasional), contains(wedding));
      expect(await _behind(MonthSide.occasional), hasLength(2));
      final after = await _store.accounts.watchBalances(today).first;
      expect(after.first.balance, balances.first.balance - Money(160500, _eur));
    },
  );

  test('money that will come back lowers nothing before its day', () async {
    final lunch = await _pay(-5000);
    final part = await _pay(4500);
    final later = await _pay(1500, day: today.addDays(3));
    await _link(lunch, later);
    expect(_figures(await _of(_december)), (4500, 5000));
    await _link(lunch, part);
    expect(_figures(await _of(_december)), (0, 500));
    final then = today.addDays(3);
    expect(_figures(await _of(_december, until: then)), (1000, 0));
  });

  test('a mark is of money that left, and goes with what it was for', () async {
    Future<bool> isMarked(String id) async =>
        ((await _store.entries.read(id))! as Payment).isOccasional;
    final repair = await _pay(
      -9000,
      isOccasional: true,
      fees: [Fee(accountId: _bank, amount: Money(100, _eur))],
    );
    expect(await isMarked(repair), isTrue);
    final fee =
        ((await _store.entries.read(repair))! as Payment).fees.single.id!;
    // A fee of the fee, as a form of the fee writes it.
    final below = (await _store.entries.read(fee))! as Payment;
    await _store.entries.save([
      Payment(
        id: fee,
        accountId: below.accountId,
        day: below.day,
        amount: below.amount,
        splits: below.splits,
        feeOfId: below.feeOfId,
        fees: [Fee(accountId: _bank, amount: Money(7, _eur))],
        isOccasional: true,
      ),
    ], _change());
    expect(await isMarked(fee), isFalse);
    final result = await _of(_december);
    expect(_figures(result), (0, 9107));
    expect(result!.occasional, Money(9107, _eur));
    expect(await _behind(MonthSide.occasional), hasLength(3));
    await _pay(-50);
    expect(await _behind(MonthSide.moneyOut), hasLength(4));
    expect(
      await _behind(MonthSide.moneyOut, isWithoutOccasional: true),
      hasLength(1),
    );

    // The same entry, as money that came in.
    await _pay(9000, id: repair, isOccasional: true);
    expect(await isMarked(repair), isFalse);
    expect((await _of(_december))!.occasional, Money(0, _eur));
  });

  test('a month gives its currencies, in the order of their codes', () async {
    await _pay(-500, account: _dinars);
    await _pay(-700);
    await _pay(-900, day: Day(2026, 11, 25));
    final months = await _results();
    expect(
      [for (final result in months.of(_december)) result.currency.code],
      ['EUR', 'TND'],
    );
    expect(months.of(_november).single.all.moneyOut, Money(900, _eur));
  });

  test(
    'the oldest entry is known, even outside the months asked for',
    () async {
      expect((await _results()).since, isNull);
      final oldest = await _pay(-100, day: Day(2025, 3, 31));
      await _pay(-100);
      expect((await _results()).since, const Month(2025, 3));
      await _store.entries.delete(oldest, _change());
      expect((await _results()).since, _december);
    },
  );

  test('a deleted entry is in no month', () async {
    final id = await _pay(-100);
    await _store.entries.delete(id, _change());
    final months = await _results();
    expect(months.results, isEmpty);
    expect(months.recorded, isEmpty);
    await _store.entries.bringBack(id, _change());
    expect(_figures(await _of(_december)), (0, 100));
  });

  test('the results follow each change', () async {
    final seen = <int>[];
    final watching = _store.months
        .watch(first: _december, last: _december, until: today)
        .listen(
          (results) => seen.add(
            results.results[(_december, 'EUR')]?.all.moneyOut.minor ?? 0,
          ),
        );
    addTearDown(watching.cancel);
    await pumpEventQueue();
    final id = await _pay(-100);
    await pumpEventQueue();
    await _pay(-250, id: id);
    await pumpEventQueue();
    expect(seen, containsAllInOrder([0, 100, 250]));
  });
}
