import 'dart:math';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// What the insights rest on (`INS-007`, `INS-008`, `ENG-016`).
late StoreDatabase _db;
late Store _store;
late String _bank;
late String _dinars;
int _minute = 0;

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');

Change _change() => changeAt(++_minute);

Future<String> _account(Currency currency) => _store.accounts.save(
  Account(
    name: currency.code,
    type: AccountType.current,
    country: 'FR',
    opening: Money(100000, currency),
    openingDay: today.addDays(-400),
  ),
  _change(),
);

/// A payment [ago] days ago, recorded that day unless [recorded] says when.
Future<String> _pay(
  int ago,
  int minor, {
  String? payee = 'Marché',
  String? account,
  bool isOccasional = false,
  List<Fee> fees = const [],
  ForeignAmount? foreign,
  Day? recorded,
}) async {
  final day = today.addDays(-ago);
  final amount = Money(-minor, account == _dinars ? _tnd : _eur);
  final change = _change();
  return (await _store.entries.save(
    [
      Payment(
        accountId: account ?? _bank,
        day: day,
        amount: amount,
        splits: [Split(amount: amount)],
        payee: payee,
        isOccasional: isOccasional,
        fees: fees,
        foreign: foreign,
      ),
    ],
    Change(at: change.at, today: recorded ?? day, newId: change.newId),
  )).single;
}

/// Six payments of about 30 €, long before.
Future<void> _six() async {
  for (var i = 0; i < 6; i++) {
    await _pay(100 - i * 7, 2900 + i * 50);
  }
}

Future<List<OddCharge>> _odd() => _store.insights.watchOdd(today).first;

Future<List<String>> _oddIds() async => [
  for (final one in await _odd())
    [for (final charge in one.charges) charge.id].join('+'),
];

Future<String> _payee(String name) async => (await (_db.select(
  _db.payeeTable,
)..where((row) => row.displayName.equals(name))).getSingle()).id;

Future<Usual> _usual({Currency? currency, Day? day, String? without}) async =>
    await _store.insights
        .watchUsual(
          await _payee('Marché'),
          currency ?? _eur,
          day: day ?? today,
          without: without,
        )
        .first;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUp(() async {
    _db = StoreDatabase(NativeDatabase.memory());
    addTearDown(_db.close);
    _store = Store(_db);
    await _store.identity.createOwner(owner, _change());
    _bank = await _account(_eur);
    _dinars = await _account(_tnd);
  });

  test('an empty ledger has nothing to say', () async {
    expect(await _odd(), isEmpty);
    await _pay(0, 5000, payee: null);
    await _pay(0, 5000, payee: null);
    expect(await _odd(), isEmpty, reason: 'nobody was named');
  });

  test('much more than usual is told, with what is usual', () async {
    await _six();
    final dear = await _pay(2, 9000);
    final one = (await _odd()).single as UnusualAmount;
    expect(one.last.id, dear);
    expect((one.typical.median, one.typical.count), (Money(3025, _eur), 6));
    await _store.entries.delete(dear, _change());
    expect(await _odd(), isEmpty);
    await _store.entries.bringBack(dear, _change());
    expect(await _oddIds(), [dear]);
  });

  test('five earlier ones are too few', () async {
    for (var i = 0; i < 5; i++) {
      await _pay(100 - i * 7, 3000);
    }
    await _pay(2, 9000);
    expect(await _odd(), isEmpty);
  });

  test('what came back is taken off', () async {
    await _six();
    final dear = await _pay(2, 9000);
    final change = _change();
    final back = (await _store.entries.save([
      Payment(
        accountId: _bank,
        day: today,
        amount: Money(6000, _eur),
        splits: [Split(amount: Money(6000, _eur))],
      ),
    ], change)).single;
    await _store.repayments.link(dear, back, _change());
    expect(await _odd(), isEmpty, reason: '30 € in the end');
  });

  test('two that came back whole are not the same payment', () async {
    final paid = [await _pay(2, 4000), await _pay(1, 4000)];
    expect(await _odd(), hasLength(1));
    for (final one in paid) {
      final back = (await _store.entries.save([
        Payment(
          accountId: _bank,
          day: today,
          amount: Money(4000, _eur),
          splits: [Split(amount: Money(4000, _eur))],
        ),
      ], _change())).single;
      await _store.repayments.link(one, back, _change());
    }
    expect(await _odd(), isEmpty);
  });

  test('only the last ones say what is usual', () async {
    for (var i = 0; i < 60; i++) {
      await _pay(200 - i, 1000 + i);
    }
    for (var i = 0; i < 50; i++) {
      await _pay(110 - i, 3000 + i, isOccasional: i == 49);
    }
    final dear = await _pay(2, 9000);
    final one = (await _odd()).single as UnusualAmount;
    expect(one.last.id, dear);
    expect(one.typical.count, 50);
    expect(one.typical.median.minor, 3024);
    final usual = await _usual(without: dear);
    expect((usual.count, (usual as Typical).median.minor), (50, 3024));
  });

  test('of one day, those recorded before are the ones before', () async {
    for (var i = 0; i < 5; i++) {
      await _pay(100 - i * 7, 2900 + i * 50);
    }
    _minute += 10;
    final dear = await _pay(2, 9000);
    _minute -= 5;
    final last = await _pay(2, 3100);
    expect(await _oddIds(), [dear]);
    final that = today.addDays(-2);
    expect((await _usual(day: that, without: dear)).count, 6);
    expect((await _usual(day: that, without: last)).count, 5);
    expect((await _usual(day: that)).count, 7);
  });

  test('one that waits for a rate, or is still to come, is none', () async {
    await _six();
    await _pay(
      2,
      0,
      foreign: ForeignAmount(
        original: Money(-900000, Currency.of('USD')),
        status: .unconverted,
      ),
    );
    await _pay(-1, 9000);
    expect(await _odd(), isEmpty);
  });

  test('a fee is not the shop, and dinars are not euros', () async {
    await _six();
    await _pay(
      2,
      3000,
      fees: [Fee(accountId: _bank, amount: Money(9000, _eur))],
    );
    await _pay(1, 90000, account: _dinars);
    expect(await _odd(), isEmpty);
    expect(await _usual(currency: _tnd), isA<NotEnough>());
  });

  test('history counts, and is no news', () async {
    for (var i = 0; i < 6; i++) {
      await _pay(100 - i * 7, 3000, recorded: today);
    }
    await _pay(20, 9000, recorded: today);
    await _pay(20, 9000, recorded: today);
    expect(await _odd(), isEmpty);
    final dear = await _pay(1, 9000);
    expect(await _oddIds(), [dear]);
  });

  test('an occasional one is neither usual nor told', () async {
    await _six();
    await _pay(3, 9000, isOccasional: true);
    expect(await _odd(), isEmpty);
    expect((await _usual()).count, 6);
  });

  test('the same amount twice within two days', () async {
    final first = await _pay(3, 4200);
    final second = await _pay(1, 4200);
    expect(await _oddIds(), ['$first+$second']);
    expect((await _odd()).single, isA<SameAgain>());
    await _pay(1, 4200, payee: 'Autre');
    await _pay(1, 4201);
    expect(await _oddIds(), ['$first+$second']);
  });

  test('what is usual before a day, without the one that is written', () async {
    await _six();
    final dear = await _pay(2, 9000);
    expect((await _usual()).count, 7);
    expect((await _usual(without: dear)).count, 6);
    expect((await _usual(day: today.addDays(-66))).count, 5);
    expect((await _usual(day: today.addDays(-2))).count, 7, reason: 'that day');
  });

  test('it follows each change', () async {
    await _six();
    final seen = <int>[];
    final following = _store.insights
        .watchOdd(today)
        .listen((odd) => seen.add(odd.length));
    addTearDown(following.cancel);
    await pumpEventQueue();
    await _pay(2, 9000);
    await pumpEventQueue();
    expect((seen.first, seen.last), (0, 1));
  });

  // A list in memory, worked out in another way.
  for (var seed = 1; seed <= 20; seed++) {
    test('a random ledger says what a naive one says ($seed)', () async {
      final random = Random(seed);
      final paid =
          <({String id, int ago, int minor, String payee, bool old})>[];
      final base = {'Marché': 3000, 'Boulanger': 240, 'Garage': 12000};
      for (var i = 0; i < 90; i++) {
        final payee = base.keys.elementAt(random.nextInt(3));
        final ago = random.nextInt(120);
        final minor = switch (random.nextInt(8)) {
          0 => base[payee]! * (2 + random.nextInt(3)),
          1 || 2 => base[payee]!,
          _ => base[payee]! + random.nextInt(base[payee]! ~/ 5),
        };
        final isOld = random.nextInt(6) == 0;
        paid.add((
          id: await _pay(
            ago,
            minor,
            payee: payee,
            recorded: isOld ? today.addDays(15) : null,
          ),
          ago: ago,
          minor: minor,
          payee: payee,
          old: isOld,
        ));
      }
      for (var i = 0; i < 8; i++) {
        final gone = paid.removeAt(random.nextInt(paid.length));
        await _store.entries.delete(gone.id, _change());
      }

      final order = [...paid.indexed]
        ..sort((a, b) {
          final byDay = b.$2.ago.compareTo(a.$2.ago);
          return byDay != 0 ? byDay : a.$1.compareTo(b.$1);
        });
      double middle(List<num> of) {
        final sorted = [...of]..sort();
        final half = sorted.length ~/ 2;
        return sorted.length.isOdd
            ? sorted[half].toDouble()
            : (sorted[half - 1] + sorted[half]) / 2;
      }

      final unusual = <String>{};
      final twice = <String>{};
      for (final (at, (_, one)) in order.indexed) {
        if (one.ago >= daysTold || one.old) continue;
        final before = [
          for (final (_, other) in order.take(at))
            if (other.payee == one.payee) other,
        ];
        final amounts = [for (final other in before) other.minor];
        if (amounts.length >= 6 && one.minor >= 1.25 * middle(amounts)) {
          final median = middle(amounts);
          final spread = middle([for (final x in amounts) (x - median).abs()]);
          final away = one.minor - median;
          if (spread == 0 ? away > median / 2 : away * 0.6745 / spread > 3.5) {
            unusual.add(one.id);
          }
        }
      }
      final told = await _odd();
      expect({
        for (final odd in told)
          if (odd is UnusualAmount) odd.last.id,
      }, unusual);
      // Every pair that is told is one, and none of them is history.
      final of = {for (final one in paid) one.id: one};
      for (final odd in told.whereType<SameAgain>()) {
        final all = [for (final charge in odd.charges) of[charge.id]!];
        twice.addAll([for (final one in all) one.id]);
        expect({for (final one in all) (one.payee, one.minor)}, hasLength(1));
        expect(all.any((one) => one.old || one.ago >= daysTold), isFalse);
        for (var i = 1; i < all.length; i++) {
          expect(all[i - 1].ago - all[i].ago, inInclusiveRange(0, 2));
        }
      }
      expect(twice.length + unusual.length, isPositive);
    });
  }
}
