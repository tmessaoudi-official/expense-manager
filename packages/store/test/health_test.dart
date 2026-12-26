import 'package:drift/drift.dart' hide isNull;
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// The daily look at the ledger (`TRU-007`, `ENG-014`).
late StoreDatabase _db;
late Store _store;
late String _bank;
late String _wallet;
late String _dinars;
late String _shop;
late String _out;
late String _into;
int _minute = 0;

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');

Change _change({int days = 0}) {
  final change = changeAt(++_minute);
  return Change(
    at: change.at.add(Duration(days: days)),
    today: today.addDays(days),
    newId: change.newId,
  );
}

Future<String> _account(Currency currency, {String? name}) =>
    _store.accounts.save(
      Account(
        name: name ?? currency.code,
        type: AccountType.current,
        country: 'FR',
        opening: Money(100000, currency),
        openingDay: today.addDays(-90),
      ),
      _change(),
    );

/// Writes past everything that keeps the ledger whole.
Future<void> _break(String sql, [List<String> ids = const []]) async {
  await _db.customUpdate(
    sql,
    variables: [for (final id in ids) Variable.withString(id)],
    updates: _db.allTables.toSet(),
  );
}

Future<List<String>> _found() async => [
  for (final breach in await _store.health.check()) _words(breach),
];

String _words(Breach breach) => [
  breach.broken.number,
  for (final id in [...breach.entries, ?breach.accountId])
    {
      _shop: 'shop',
      _out: 'out',
      _into: 'into',
      _bank: 'bank',
      _dinars: 'dinars',
    }[id],
].join(' ');

void main() {
  setUp(() async {
    _db = StoreDatabase(memory());
    _store = Store(_db);
    addTearDown(_store.close);
    await _store.identity.createOwner(owner, _change());
    _bank = await _account(_eur);
    _wallet = await _account(_eur, name: 'Wallet');
    _dinars = await _account(_tnd);
    _shop = (await _store.entries.save([
      Payment(
        accountId: _bank,
        day: today,
        amount: Money(-3000, _eur),
        splits: [
          Split(amount: Money(-1800, _eur)),
          Split(amount: Money(-1200, _eur)),
        ],
      ),
    ], _change())).single;
    _out = (await _store.entries.save([
      Transfer(
        fromId: _bank,
        toId: _dinars,
        day: today,
        sent: Money(10000, _eur),
        received: Money(335000, _tnd),
      ),
    ], _change())).single;
    final legs = _db.select(_db.transactionTable)
      ..where((row) => row.transferPeerId.equals(_out));
    _into = (await legs.getSingle()).id;
  });

  test('a ledger that was only written by the app is whole', () async {
    expect(await _found(), isEmpty);
    await _store.entries.delete(_out, _change());
    await _store.entries.delete(_shop, _change());
    expect(await _found(), isEmpty);
  });

  group('is found', () {
    test('a part that is gone', () async {
      await _break(
        'UPDATE transaction_split SET deleted_at = 1 '
        'WHERE transaction_id = ? AND amount_minor = -1200',
        [_shop],
      );
      expect(await _found(), ['1 shop']);
    });

    test('an entry in the currency of another account', () async {
      await _break('UPDATE "transaction" SET account_id = ? WHERE id = ?', [
        _dinars,
        _shop,
      ]);
      expect(await _found(), ['2 shop']);
    });

    test('an account that changed its currency', () async {
      await _break("UPDATE account SET currency = 'TND' WHERE id = ?", [_bank]);
      expect(await _found(), ['2 shop', '2 out']);
    });

    test('a transfer with one leg', () async {
      await _break('UPDATE "transaction" SET deleted_at = 1 WHERE id = ?', [
        _into,
      ]);
      expect(await _found(), ['3 out into']);
    });

    test('a transfer in one currency with one leg', () async {
      final sent = (await _store.entries.save([
        Transfer(
          fromId: _bank,
          toId: _wallet,
          day: today,
          sent: Money(700, _eur),
          received: Money(700, _eur),
        ),
      ], _change())).single;
      await _break(
        'UPDATE "transaction" SET deleted_at = 1 WHERE transfer_peer_id = ?',
        [sent],
      );
      final breach = (await _store.health.check()).single;
      expect(breach.broken, Invariant.twoLegs);
      expect(breach.entries, hasLength(2));
      expect(breach.entries, contains(sent));
    });

    test('an entry on an account that is gone', () async {
      await _break('UPDATE account SET deleted_at = 1 WHERE id = ?', [_bank]);
      expect(await _found(), ['2 shop', '2 out']);
    });

    test('a conversion into an entry that is right in itself', () async {
      await _break('UPDATE conversion SET leg_in_id = ?', [_shop]);
      await _break(
        'UPDATE "transaction" SET deleted_at = 1 '
        'WHERE transfer_peer_id IS NOT NULL',
      );
      expect(await _found(), ['3 out shop']);
    });

    test('a conversion of an entry that is none', () async {
      await _break('UPDATE conversion SET leg_out_id = ?', [_shop]);
      expect(await _found(), ['3 out into', '3 shop into']);
    });

    test('a transfer without its conversion', () async {
      await _break('UPDATE conversion SET deleted_at = 1');
      expect(await _found(), ['3 out into']);
    });

    test('a conversion of what is no transfer any more', () async {
      await _break('UPDATE "transaction" SET transfer_peer_id = NULL');
      expect(await _found(), ['1 out', '1 into', '3 out into']);
    });

    test('a side whose other side says otherwise', () async {
      await _break(
        'UPDATE "transaction" SET transfer_peer_id = NULL WHERE id = ?',
        [_into],
      );
      expect(await _found(), ['1 into', '3 out into']);
    });

    test('an amount that came from no rate', () async {
      await _break(
        "UPDATE \"transaction\" SET fx_status = 'estimated', "
        "original_currency = 'TND', original_amount_minor = -9000, "
        'fx_rate = NULL WHERE id = ?',
        [_shop],
      );
      expect(await _found(), ['6 shop']);
    });

    test('an account in gold', () async {
      await _break("UPDATE account SET currency = 'XAU' WHERE id = ?", [
        _wallet,
      ]);
      expect(
        [
          for (final breach in await _store.health.check())
            (breach.broken, breach.accountId),
        ],
        [(Invariant.countableCurrency, _wallet)],
      );
    });
  });

  group('a row that is wrong hides nothing else:', () {
    Future<List<String>> listed() async => [
      for (final entry in await _store.entries.watchLatest(limit: 9).first)
        entry.id!,
    ];

    for (final isOut in [true, false]) {
      test(
        'a transfer without its ${isOut ? 'second' : 'first'} leg',
        () async {
          final (kept, gone) = isOut ? (_out, _into) : (_into, _out);
          await _break('UPDATE "transaction" SET deleted_at = 1 WHERE id = ?', [
            gone,
          ]);
          expect(await _found(), [if (isOut) '3 out into' else '3 into out']);
          expect(await listed(), containsAll([_shop, if (isOut) _out]));
          final found = await _store.entries
              .watchFound(const EntryFilter(), limit: 9)
              .first;
          expect(found.entries, isNotEmpty);
          // What is left can be opened, and mended by the user.
          final left = (await _store.entries.read(kept))! as Payment;
          expect(left.splits, isEmpty);
          await _store.entries.delete(kept, _change());
          expect(await _found(), isEmpty);
          await _store.entries.bringBack(kept, _change());
          expect(await _found(), hasLength(1));
        },
      );
    }

    test('a leg that is alone is an entry once it is saved', () async {
      await _break('UPDATE "transaction" SET deleted_at = 1 WHERE id = ?', [
        _into,
      ]);
      await _store.entries.save([
        Payment(
          id: _out,
          accountId: _bank,
          day: today,
          amount: Money(-10000, _eur),
          splits: [Split(amount: Money(-10000, _eur))],
        ),
      ], _change());
      expect(await _found(), isEmpty);
    });

    for (final code in ['CHF', 'TND']) {
      test('an amount in $code on an account in euros', () async {
        await _break(
          "UPDATE \"transaction\" SET currency = '$code' WHERE id = ?",
          [_shop],
        );
        final all = await _store.accounts.watchBalances(today).first;
        expect(
          {
            for (final one in all)
              one.account.id: (one.balance.minor, one.unconverted),
          },
          {_bank: (90000, 1), _wallet: (100000, 0), _dinars: (435000, 0)},
        );
      });
    }
  });

  // A breach nobody can mend would refuse every backup from then on.
  group('goes with the entries it names:', () {
    for (final (name, sql) in [
      ('parts', 'UPDATE transaction_split SET deleted_at = 1'),
      ('no parts', 'DELETE FROM transaction_split'),
      ('currency', "UPDATE \"transaction\" SET currency = 'CHF'"),
      (
        'the leg that arrived',
        'UPDATE "transaction" SET deleted_at = 1 '
            'WHERE transfer_peer_id IS NOT NULL AND amount_minor > 0',
      ),
      (
        'the leg that left',
        'UPDATE "transaction" SET deleted_at = 1 '
            'WHERE transfer_peer_id IS NOT NULL AND amount_minor < 0',
      ),
      ('the same side', 'UPDATE "transaction" SET amount_minor = -5'),
      ('no conversion', 'UPDATE conversion SET deleted_at = 1'),
      ('no transfer', 'UPDATE "transaction" SET transfer_peer_id = NULL'),
      (
        'one way',
        'UPDATE "transaction" SET transfer_peer_id = NULL '
            'WHERE amount_minor > 0',
      ),
      (
        'the other way',
        'UPDATE "transaction" SET transfer_peer_id = NULL '
            'WHERE amount_minor < 0',
      ),
      (
        'no rate',
        "UPDATE \"transaction\" SET fx_status = 'estimated', "
            "original_currency = 'XAU', original_amount_minor = -9000",
      ),
    ]) {
      test(name, () async {
        await _break(sql);
        final found = await _store.health.check();
        expect(found, isNotEmpty);
        for (final breach in found) {
          expect(
            [for (final id in breach.entries) ?await _store.entries.read(id)],
            isNotEmpty,
            reason: 'nothing to open: ${breach.broken}',
          );
        }
        for (final id in {for (final breach in found) ...breach.entries}) {
          // As the page lists them: what can be read, under its own name.
          if (await _store.entries.read(id) case final entry?) {
            await _store.entries.delete(entry.id!, _change());
          }
        }
        expect(await _found(), isEmpty);
      });
    }
  });

  test('a conversion whose two sides are deleted is no matter', () async {
    await _break(
      'UPDATE "transaction" SET deleted_at = 1 '
      'WHERE transfer_peer_id IS NOT NULL',
    );
    expect(await _found(), isEmpty);
  });

  test('looking changes nothing', () async {
    await _break('UPDATE conversion SET deleted_at = 1');
    Future<List<Object?>> all() async => [
      for (final table in ['"transaction"', 'transaction_split', 'conversion'])
        for (final row in await _db.customSelect('SELECT * FROM $table').get())
          row.data,
    ];
    final before = await all();
    await _store.health.checkOnceADay(_change());
    await _store.health.check();
    expect(await all(), before);
  });

  group('once a day', () {
    Future<String?> kept() => _store.settings.read(SettingKey.healthDay);

    test('it is looked at, and the day is kept', () async {
      expect(await kept(), isNull);
      expect(await _store.health.checkOnceADay(_change()), isTrue);
      expect(await kept(), '2026-12-22');
      expect(await _store.health.checkOnceADay(_change()), isFalse);
      expect(await _store.health.checkOnceADay(_change(days: 1)), isTrue);
      expect(await kept(), '2026-12-23');
    });

    test('a clock that was set back does not stop it', () async {
      await _store.health.checkOnceADay(_change(days: 400));
      expect(await _store.health.checkOnceADay(_change()), isTrue);
    });
  });

  group('what was found', () {
    test('is told after the daily look, and until it is mended', () async {
      final told = <List<String>>[];
      final listening = _store.health.watchFound().listen(
        (all) => told.add([for (final breach in all) _words(breach)]),
      );
      addTearDown(listening.cancel);
      await pumpEventQueue();
      await _break(
        'UPDATE transaction_split SET deleted_at = 1 '
        'WHERE transaction_id = ? AND amount_minor = -1200',
        [_shop],
      );
      await pumpEventQueue();
      // Nobody looked yet: opening a page does not read the whole ledger.
      expect(told, everyElement(isEmpty));
      await _store.health.checkOnceADay(_change());
      await pumpEventQueue();
      expect(told.last, ['1 shop']);
      await _store.entries.delete(_shop, _change());
      await pumpEventQueue();
      expect(told.last, isEmpty);
    });
  });
}
