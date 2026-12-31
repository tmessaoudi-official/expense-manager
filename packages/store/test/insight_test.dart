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

Future<UsualBefore> _usualHere({
  Currency? currency,
  Day? day,
  String? without,
}) async => await _store.insights
    .watchUsual(
      await _payee('Marché'),
      currency ?? _eur,
      day: day ?? today,
      without: without,
    )
    .first;

Future<Usual> _usual({Currency? currency, Day? day, String? without}) async =>
    (await _usualHere(currency: currency, day: day, without: without)).usual;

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

  test('what is usual at a payee reads the payments of that payee', () async {
    final recorder = Recorder();
    final db = StoreDatabase(NativeDatabase.memory().interceptWith(recorder));
    addTearDown(db.close);
    final store = Store(db);
    await store.identity.createOwner(owner, _change());
    await store.insights.watchUsual('x', _eur, day: today).first;
    final (sql, values) = recorder.selects.lastWhere(
      (one) => one.$1.contains('PARTITION BY'),
    );
    final plan = await db
        .customSelect(
          'EXPLAIN QUERY PLAN $sql',
          variables: [for (final value in values) Variable(value)],
        )
        .get();
    final steps = [for (final row in plan) row.read<String>('detail')];
    // Asked for by their identifiers alone, each payment is looked at.
    for (final row in ['t', 'b']) {
      expect(steps, contains(matches('SEARCH $row USING .*payee_id=')));
    }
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
    expect(one.occasional?.minor, 3049);
    final usual = await _usual(without: dear);
    expect((usual.count, (usual as Typical).median.minor), (50, 3024));
  });

  for (final (what, payee, account) in [
    ('in dinars', 'Marché', () => _dinars),
    ('to somebody else', 'Boulanger', () => _bank),
  ]) {
    test('many payments $what do not crowd the others out', () async {
      for (var i = 0; i < 50; i++) {
        await _pay(100 - i, 30000 + i, payee: payee, account: account());
      }
      // Of these days too: its payments are read.
      await _pay(3, 30000, payee: payee, account: account());
      await _six();
      final dear = await _pay(2, 9000);
      expect(await _oddIds(), [dear]);
    });
  }

  test(
    'two of one file on one day are in the order they are kept in',
    () async {
      await _six();
      final day = today.addDays(-2);
      final ids =
          await _store.entries.save([
              for (final minor in [3000, 9000])
                Payment(
                  accountId: _bank,
                  day: day,
                  amount: Money(-minor, _eur),
                  splits: [Split(amount: Money(-minor, _eur))],
                  payee: 'Marché',
                ),
            ], _change())
            ..sort();
      expect((await _usual(day: day, without: ids.first)).count, 6);
      expect((await _usual(day: day, without: ids.last)).count, 7);
    },
  );

  test('what came back whole takes the place of no other', () async {
    for (var i = 0; i < 50; i++) {
      await _pay(200 - i, 3000 + i);
    }
    for (var i = 0; i < 50; i++) {
      final lent = await _pay(100 - i, 5000);
      if (i > 45) continue;
      final back = (await _store.entries.save([
        Payment(
          accountId: _bank,
          day: today,
          amount: Money(5000, _eur),
          splits: [Split(amount: Money(5000, _eur))],
        ),
      ], _change())).single;
      await _store.repayments.link(lent, back, _change());
    }
    final dear = await _pay(2, 9000);
    final one = (await _odd()).single as UnusualAmount;
    expect(one.last.id, dear);
    expect((one.typical.count, one.typical.median.minor), (50, 3029));
    final usual = await _usual(without: dear) as Typical;
    expect((usual.count, usual.median.minor), (50, 3029));
  });

  test('what came back in part counts, and still only fifty do', () async {
    for (var i = 0; i < 50; i++) {
      await _pay(100 - i, 3000);
    }
    final lent = await _pay(10, 5000);
    final back = (await _store.entries.save([
      Payment(
        accountId: _bank,
        day: today,
        amount: Money(1000, _eur),
        splits: [Split(amount: Money(1000, _eur))],
      ),
    ], _change())).single;
    await _store.repayments.link(lent, back, _change());
    expect((await _usual()).count, 50);
  });

  test('a habit is known from occasional payments too', () async {
    await _pay(33, 4000, isOccasional: true);
    await _pay(31, 4000, isOccasional: true);
    await _pay(29, 4000);
    await _pay(28, 4000);
    expect(await _odd(), isEmpty);
    await _pay(5, 4000);
    await _pay(4, 4000);
    expect(await _odd(), hasLength(1), reason: 'three weeks later it is not');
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
    expect((await _usualHere()).occasional?.minor, 9000);
  });

  test('an occasional one is both once the user says so', () async {
    await _six();
    final dear = await _pay(3, 9000, isOccasional: true);
    final seen = <List<OddCharge>>[];
    final listening = _store.insights.watchOdd(today).listen(seen.add);
    addTearDown(listening.cancel);
    while (seen.isEmpty) {
      await pumpEventQueue();
    }
    await _store.settings.write(.usualOccasionalOut, 'no', now: DateTime(2026));
    while (seen.length < 2) {
      await pumpEventQueue();
    }
    expect([for (final one in seen) one.length], [0, 1]);
    expect(seen.last.single.last.id, dear);
    expect((await _usual()).count, 7);
    expect((await _usualHere()).occasional, isNull);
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
        twice.add([for (final one in all) one.id].join('+'));
        expect({for (final one in all) (one.payee, one.minor)}, hasLength(1));
        expect(all.any((one) => one.old || one.ago >= daysTold), isFalse);
        for (var i = 1; i < all.length; i++) {
          expect(all[i - 1].ago - all[i].ago, inInclusiveRange(0, 2));
        }
      }
      // And none is left out.
      final naive = <String>{};
      final alike = <(String, int), List<({String id, int ago, bool old})>>{};
      for (final (_, one) in order) {
        (alike[(one.payee, one.minor)] ??= []).add((
          id: one.id,
          ago: one.ago,
          old: one.old,
        ));
      }
      for (final same in alike.values) {
        for (var from = 0; from < same.length;) {
          var to = from + 1;
          while (to < same.length && same[to - 1].ago - same[to].ago <= 2) {
            to++;
          }
          final group = same.sublist(from, to);
          from = to;
          if (group.length < 2 ||
              group.any((one) => one.old || one.ago >= daysTold)) {
            continue;
          }
          final last = group.last.ago;
          final pair = {last, group[group.length - 2].ago};
          final others = {
            for (final one in same)
              if (one.ago >= last && one.ago - last <= 14) one.ago,
          }.difference(pair);
          if (others.length < 2) {
            naive.add([for (final one in group) one.id].join('+'));
          }
        }
      }
      expect(twice, naive);
      expect(twice.length + unusual.length, isPositive);
    });
  }

  test('what waits for a category is counted, and found as it was '
      'counted', () async {
    Future<String> waiting() async => [
      await _store.insights.watchUncategorised().first,
      for (final one
          in (await _store.entries
                  .watchFound(
                    const EntryFilter(isUncategorised: true),
                    limit: 99,
                  )
                  .first)
              .entries)
        one.id,
    ].join(' ');
    expect(await waiting(), '0');
    final fee = Fee(accountId: _bank, amount: Money(100, _eur));
    final id = await _pay(1, 3000, fees: [fee]);
    // One of long ago that was written down now is no news.
    await _pay(40, 3000, recorded: today);
    expect(await waiting(), '1 $id');
    final back = await _pay(0, -1000);
    expect(await waiting(), '2 $back $id');
    await _store.repayments.link(id, back, _change());
    expect(await waiting(), '1 $id');
    final category = await _store.categories.save(
      const Category(
        name: 'Courses',
        kind: CategoryKind.expense,
        nature: CategoryNature.essential,
        colour: '#AA5500',
        icon: 'cart',
      ),
      _change(),
      language: 'fr',
    );
    Future<void> share(String? other) => _store.entries.save([
      Payment(
        id: id,
        accountId: _bank,
        day: today.addDays(-1),
        amount: Money(-3000, _eur),
        splits: [
          Split(amount: Money(-1000, _eur), categoryId: category),
          Split(amount: Money(-2000, _eur), categoryId: other),
        ],
      ),
    ], _change());
    await share(null);
    expect(await waiting(), '1 $id');
    await share(category);
    expect(await waiting(), '0');
    await _pay(1, 3000);
    final counted = <int>[];
    final watched = _store.insights.watchUncategorised().listen(counted.add);
    final found = <int>[];
    final list = _store.entries
        .watchFound(const EntryFilter(isUncategorised: true), limit: 99)
        .listen((all) => found.add(all.count));
    await pumpEventQueue();
    await _store.accounts.archive(_bank, _change());
    expect(await waiting(), '0');
    await pumpEventQueue();
    // Who looks at it is told.
    expect((counted.first, counted.last), (1, 0));
    expect((found.first, found.last), (1, 0));
    await watched.cancel();
    await list.cancel();
  });
}
