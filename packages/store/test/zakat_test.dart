import 'dart:math';

import 'package:engines/engines.dart' hide Series;
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// Zakat on money: what is chosen, typed and kept (`ZAK-001`, `ENG-032`).
late Store _store;
late StoreDatabase _db;
late String _purse;
int _minute = 0;

final Currency _tnd = Currency.of('TND');
final Currency _eur = Currency.of('EUR');

/// 1 Muharram 1447, and a lunar year later.
final Day _start = Day(2025, 6, 27);
final Day _due = Day(2026, 6, 17);

Money _dinars(int whole) => Money(whole * 1000, _tnd);

Change _change([Day? on]) {
  final change = changeAt(++_minute);
  return Change(at: change.at, today: on ?? today, newId: change.newId);
}

Future<String> _open(
  String name,
  Money opening, {
  Day? on,
  bool isKnown = true,
}) => _store.accounts.save(
  Account(
    name: name,
    type: AccountType.current,
    country: 'TN',
    opening: opening,
    openingDay: on ?? _start,
    isOpeningKnown: isKnown,
  ),
  _change(),
);

Future<String> _pay(String account, Money amount, Day day) async =>
    (await _store.entries.save([
      Payment(
        accountId: account,
        day: day,
        amount: amount,
        splits: [Split(amount: amount)],
      ),
    ], _change(day))).single;

/// One euro in dinars.
Future<void> _rate(String value, Day day) => _store.rates.keep([
  DatedRate(
    day: day,
    rate: FxRate(
      base: Currency.of('EUR'),
      quote: Currency.of('TND'),
      value: Decimal.parse(value),
      day: day,
      provider: FxProvider.bct,
    ),
  ),
], _change());

Future<void> _type(
  Money amount, {
  String country = 'TN',
  Day? from,
  String? id,
  String? note,
}) => _store.zakat.saveThreshold(
  TypedThreshold(
    id: id,
    country: country,
    amount: amount,
    from: from ?? _start,
    note: note,
  ),
  _change(),
);

Future<void> _add(
  Money amount, {
  ZakatItemKind kind = .owned,
  Day? from,
  Day? until,
  String? id,
  String label = 'Or',
}) => _store.zakat.saveItem(
  ZakatItem(
    id: id,
    label: label,
    kind: kind,
    amount: amount,
    from: from ?? _start,
    until: until,
  ),
  _change(),
);

void main() {
  setUp(() async {
    _db = StoreDatabase(memory());
    _store = Store(_db);
    addTearDown(_store.close);
    _minute = 0;
    await _store.identity.createOwner(owner, _change());
    _purse = await _open('Compte', _dinars(32000));
  });

  Future<Zakat?> on(Day day) async => (await _store.zakat.on(day)).zakat;

  test('nothing is worked out before both are given', () async {
    expect(await on(_due), isNull);
    await _store.zakat.count({_purse}, _change());
    expect(await on(_due), isNull);
    await _type(_dinars(30000));
    final zakat = (await on(_due))!;
    expect(zakat.waiting.single.due, _dinars(800));
    await _store.zakat.count({}, _change());
    expect(await on(_due), isNull);
    expect(await _store.zakat.needed(_due), isNull);
  });

  group('the accounts', () {
    setUp(() => _type(_dinars(30000)));

    test('that count are those that were chosen, and no other', () async {
      final other = await _open('Autre', _dinars(100));
      await _store.zakat.count({_purse, other}, _change());
      expect((await on(_start))!.total, _dinars(32100));
      await _store.zakat.count({other}, _change());
      final book = await _store.zakat.on(_start);
      expect(book.counted, {other});
      expect(book.zakat!.total, _dinars(100));
      expect(book.accounts, hasLength(2));
    });

    test('hold what their entries say, by day', () async {
      await _store.zakat.count({_purse}, _change());
      await _pay(_purse, _dinars(-3000), Day(2025, 9, 1));
      final back = await _pay(_purse, _dinars(2500), Day(2025, 9, 3));
      final zakat = (await on(Day(2025, 9, 5)))!;
      expect(zakat.fellOn, Day(2025, 9, 1));
      expect(zakat.startedOn, Day(2025, 9, 3));
      expect(zakat.total, _dinars(31500));
      await _store.entries.delete(back, _change());
      expect((await on(Day(2025, 9, 5)))!.startedOn, isNull);
    });

    test('that are archived count until that day', () async {
      await _store.zakat.count({_purse}, _change());
      await _store.accounts.archive(_purse, _change());
      final zakat = (await on(today))!;
      expect(zakat.total, _dinars(0));
      expect(zakat.fellOn, today);
      expect((await on(today.addDays(-1)))!.total, _dinars(32000));
    });

    test('without a first balance are told', () async {
      final other = await _open('Autre', _dinars(0), isKnown: false);
      await _store.zakat.count({_purse}, _change());
      expect((await _store.zakat.on(today)).withoutOpening, isEmpty);
      await _store.zakat.count({_purse, other}, _change());
      final book = await _store.zakat.on(today);
      expect(book.withoutOpening.single.id, other);
    });

    test('hold the same as on the page of the accounts', () async {
      final random = Random(11);
      final other = await _open('Autre', Money(-70, _tnd), on: today);
      for (var i = 0; i < 40; i++) {
        await _pay(
          random.nextBool() ? _purse : other,
          Money(random.nextInt(9000) - 4000, _tnd),
          today.addDays(-random.nextInt(300)),
        );
      }
      await _store.zakat.count({_purse, other}, _change());
      final held = {
        for (final one in await _store.accounts.watchBalances(today).first)
          one.account.id: one.balance,
      };
      expect({
        for (final part in (await on(today))!.parts) part.id: part.amount,
      }, held);
    });
  });

  group('a threshold', () {
    test('of the same day takes the place of the other', () async {
      await _type(_dinars(30000), note: ' Diwan ');
      await _type(_dinars(31000));
      final book = await _store.zakat.on(today);
      expect(book.thresholds.single.amount, _dinars(31000));
      expect(book.country, 'TN');
      await _type(_dinars(33000), from: _due, note: 'Autre');
      await _type(
        _dinars(34000),
        id: (await _store.zakat.on(today)).thresholds.first.id,
        from: _start,
      );
      final one = (await _store.zakat.on(today)).thresholds.single;
      expect((one.amount, one.note), (_dinars(34000), null));
    });

    test('is of the chosen country only', () async {
      await _store.zakat.count({_purse}, _change());
      await _type(_dinars(30000));
      await _type(Money(700000, _eur), country: 'FR');
      expect((await on(_start))!.threshold, _dinars(30000));
      await _store.zakat.chooseCountry('FR', now: _change().at);
      expect((await on(_start))!.threshold, Money(700000, _eur));
      expect((await on(_start))!.missing, {'TND'});
    });

    test('of the other country applies once the chosen one has none', () async {
      await _type(_dinars(100));
      await _type(Money(500000, _eur), country: 'FR');
      expect((await _store.zakat.on(today)).country, 'TN');
      final book = await _store.zakat.on(today);
      for (final one in book.thresholds) {
        await _store.zakat.deleteThreshold(one.id!, _change());
      }
      await _type(Money(500000, _eur), country: 'FR');
      expect((await _store.zakat.on(today)).country, 'FR');
    });

    test('is refused in the money of another country, or at zero', () async {
      await expectLater(_type(Money(700000, _eur)), throwsArgumentError);
      await expectLater(_type(_dinars(0)), throwsArgumentError);
      expect((await _store.zakat.on(today)).thresholds, isEmpty);
    });

    test('goes and comes back', () async {
      await _type(_dinars(30000));
      final id = (await _store.zakat.on(today)).thresholds.single.id!;
      await _store.zakat.deleteThreshold(id, _change());
      expect((await _store.zakat.on(today)).thresholds, isEmpty);
      await _store.zakat.deleteThreshold(id, _change(), isBack: true);
      expect((await _store.zakat.on(today)).thresholds.single.id, id);
    });
  });

  group('an item', () {
    setUp(() async {
      await _store.zakat.count({_purse}, _change());
      await _type(_dinars(30000));
    });

    test('adds what is owned and takes off what is owed', () async {
      await _add(_dinars(500));
      await _add(_dinars(200), kind: .owed, label: 'Dette');
      expect((await on(_start))!.total, _dinars(32300));
    });

    test('changed from a day on keeps the days before', () async {
      await _add(_dinars(500));
      final id = (await _store.zakat.on(today)).items.single.id!;
      await _store.zakat.changeItem(
        id,
        _dinars(700),
        from: Day(2025, 8, 1),
        change: _change(),
      );
      expect((await on(Day(2025, 7, 31)))!.total, _dinars(32500));
      expect((await on(Day(2025, 8, 1)))!.total, _dinars(32700));
      expect((await _store.zakat.on(today)).items, hasLength(2));
      // From its first day on: it is corrected.
      await _store.zakat.changeItem(
        id,
        _dinars(600),
        from: _start,
        change: _change(),
      );
      expect((await on(Day(2025, 7, 31)))!.total, _dinars(32600));
      expect((await _store.zakat.on(today)).items, hasLength(2));
    });

    test('counts no more after its last day', () async {
      await _add(_dinars(500), until: Day(2025, 7, 31));
      expect((await on(Day(2025, 7, 31)))!.total, _dinars(32500));
      expect((await on(Day(2025, 8, 1)))!.total, _dinars(32000));
    });

    test('without a name, an amount or in the wrong order is none', () async {
      await expectLater(_add(_dinars(5), label: ' '), throwsArgumentError);
      await expectLater(_add(_dinars(0)), throwsArgumentError);
      await expectLater(_add(-_dinars(5)), throwsArgumentError);
      await expectLater(
        _add(_dinars(5), until: _start.addDays(-1)),
        throwsArgumentError,
      );
      expect((await _store.zakat.on(today)).items, isEmpty);
    });
  });

  group('a year that is kept', () {
    setUp(() async {
      await _store.zakat.count({_purse}, _change());
      await _type(_dinars(30000));
    });

    test('is never worked out again', () async {
      final year = (await on(_due))!.waiting.single;
      await _store.zakat.keep(year, _change(_due.addDays(1)));
      await _pay(_purse, _dinars(-9000), _start.addDays(9));
      await _type(_dinars(10000));
      final book = await _store.zakat.on(_due.addDays(2));
      final record = book.records.single;
      expect(
        (record.startedOn, record.dueOn, record.due, record.total),
        (_start, _due, _dinars(800), _dinars(32000)),
      );
      expect(record.threshold, _dinars(30000));
      expect(book.zakat!.waiting, isEmpty);
      expect(book.zakat!.startedOn, _due);
    });

    test('keeps the rates it rests on', () async {
      final euros = await _open('Euros', Money(100000, Currency.of('EUR')));
      await _store.zakat.count({_purse, euros}, _change());
      await _rate('3.4', _start);
      await _rate('3.5', _due.addDays(-1));
      final year = (await on(_due))!.waiting.single;
      await _store.zakat.keep(year, _change(_due.addDays(1)));
      await _rate('3.9', _due);
      final record = (await _store.zakat.on(_due.addDays(2))).records.single;
      expect(record.total, _dinars(35500));
      expect(record.rates, [
        (
          from: Currency.of('EUR'),
          value: Decimal.parse('3.5'),
          day: _due.addDays(-1),
        ),
      ]);
    });

    test('cannot be before its last day is over', () async {
      final year = (await on(_due))!.waiting.single;
      await expectLater(
        _store.zakat.keep(year, _change(_due)),
        throwsArgumentError,
      );
    });

    test('names the entry that paid it, for as long as it is there', () async {
      final year = (await on(_due))!.waiting.single;
      final paid = await _pay(_purse, _dinars(-800), _due.addDays(1));
      await _store.zakat.keep(year, _change(_due.addDays(1)), paidId: paid);
      Future<ZakatRecord> record() async =>
          (await _store.zakat.on(_due.addDays(2))).records.single;
      expect((await record()).paidId, paid);
      await _store.entries.delete(paid, _change());
      expect((await record()).paidId, isNull);
      expect((await record()).due, _dinars(800));
      await _store.entries.bringBack(paid, _change());
      expect((await record()).paidId, paid);
      await _store.zakat.payWith((await record()).id, null, _change());
      expect((await record()).paidId, isNull);
    });

    test('waits again once its trace is removed', () async {
      final year = (await on(_due))!.waiting.single;
      await _store.zakat.keep(year, _change(_due.addDays(1)));
      final id = (await _store.zakat.on(_due)).records.single.id;
      await _store.zakat.deleteRecord(id, _change());
      expect((await on(_due))!.waiting, hasLength(1));
      await _store.zakat.deleteRecord(id, _change(), isBack: true);
      expect((await on(_due))!.waiting, isEmpty);
    });
  });

  test('the rule and the start are those that were chosen', () async {
    await _store.zakat.count({_purse}, _change());
    await _type(_dinars(30000));
    await _pay(_purse, _dinars(-3000), Day(2025, 9, 1));
    await _pay(_purse, _dinars(3000), Day(2025, 9, 2));
    expect((await on(_due))!.waiting, isEmpty);
    await _store.zakat.chooseRule(.startAndEnd, now: _change().at);
    expect((await on(_due))!.waiting.single.startedOn, _start);
    await _store.zakat.startOn(Day(2025, 10, 1), now: _change().at);
    final book = await _store.zakat.on(_due);
    expect(book.typedStart, Day(2025, 10, 1));
    expect(book.zakat!.startedOn, Day(2025, 10, 1));
    await _store.zakat.startOn(null, now: _change().at);
    await _store.zakat.chooseRule(.startAgain, now: _change().at);
    expect((await on(_due))!.startedOn, Day(2025, 9, 2));
  });

  test('a start that no one can read is none', () async {
    await _store.settings.write(.zakatStart, 'hier', now: _change().at);
    expect((await _store.zakat.on(today)).typedStart, isNull);
  });

  test('what is added is told to who looks', () async {
    final seen = <int>[];
    final looking = _store.zakat
        .watch(today)
        .listen((book) => seen.add(book.thresholds.length));
    addTearDown(looking.cancel);
    await pumpEventQueue();
    await _type(_dinars(30000));
    await pumpEventQueue();
    expect(seen.toSet(), {0, 1});
  });

  group('the rates that are asked for', () {
    test('go back to the first day that is looked at', () async {
      expect((await _store.rates.needed(today)).since, today);
      await _store.zakat.count({_purse}, _change());
      await _type(Money(700000, _eur), country: 'FR');
      await _add(Money(100, Currency.of('SAR')));
      final needed = await _store.rates.needed(today);
      expect(needed.since, _start);
      expect({
        for (final one in needed.currencies) one.code,
      }, containsAll(<String>['TND', 'EUR', 'SAR']));
      await _store.zakat.startOn(_due, now: _change().at);
      expect((await _store.rates.needed(today)).since, _due);
    });
  });
}
