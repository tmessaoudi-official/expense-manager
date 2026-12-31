import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

final Currency eur = Currency.of('EUR');
final Currency tnd = Currency.of('TND');
final Currency usd = Currency.of('USD');
Day december(int day) => Day(2026, 12, day);

DatedRate rate(
  String base,
  String quote,
  String value,
  int published, {
  int? asked,
  FxProvider provider = FxProvider.bct,
}) => DatedRate(
  day: december(asked ?? published),
  rate: FxRate(
    base: Currency.of(base),
    quote: Currency.of(quote),
    value: Decimal.parse(value),
    day: december(published),
    provider: provider,
  ),
);

/// Counts what is sent to the database.
final class Trips extends QueryInterceptor {
  int count = 0;

  Future<T> _one<T>(Future<T> trip) {
    count++;
    return trip;
  }

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _one(super.runSelect(executor, statement, args));

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _one(super.runInsert(executor, statement, args));

  @override
  Future<int> runUpdate(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _one(super.runUpdate(executor, statement, args));

  @override
  Future<void> runBatched(
    QueryExecutor executor,
    BatchedStatements statements,
  ) => _one(super.runBatched(executor, statements));
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late StoreDatabase db;
  late Trips trips;
  late Store store;
  late String paris;
  late String livret;
  late String tunis;

  Future<List<Object?>> column(String sql) async => [
    for (final row in await db.customSelect(sql).get()) row.data.values.first,
  ];

  /// How many rows of [table] are written from now on, by anything.
  Future<Future<int> Function()> writesTo(String table) async {
    await db.customStatement('CREATE TEMP TABLE written (one)');
    await db.customStatement(
      'CREATE TEMP TRIGGER seen AFTER UPDATE ON main."$table" '
      'BEGIN INSERT INTO written VALUES (1); END',
    );
    return () async =>
        (await column('SELECT count(*) FROM written')).single! as int;
  }

  Future<String> account(String name, Currency currency) => store.accounts.save(
    Account(
      name: name,
      type: AccountType.current,
      country: 'FR',
      opening: Money.zero(currency),
      openingDay: december(1),
    ),
    changeAt(1),
  );

  setUp(() async {
    trips = Trips();
    db = StoreDatabase(NativeDatabase.memory().interceptWith(trips));
    addTearDown(db.close);
    store = Store(db);
    await store.identity.createOwner(owner, changeAt(0));
    paris = await account('Paris', eur);
    livret = await account('Livret', eur);
    tunis = await account('Tunis', tnd);
  });

  Future<String> save(Entry entry, [int at = 2]) async =>
      (await store.entries.save([entry], changeAt(at))).single;

  Future<Map<String, int>> balances() async => {
    for (final held in await store.accounts.watchBalances(today).first)
      held.account.name: held.balance.minor,
  };

  Transfer transfer({
    String? id,
    String? from,
    String? to,
    Money? sent,
    Money? received,
    List<Fee> fees = const [],
    String? method,
    int day = 18,
  }) => Transfer(
    id: id,
    fromId: from ?? paris,
    toId: to ?? tunis,
    day: december(day),
    sent: sent ?? Money(50000, eur),
    received: received ?? Money(1650000, tnd),
    fees: fees,
    method: method,
  );

  group('a transfer between two currencies', () {
    const live = 'SELECT count(*) FROM conversion WHERE deleted_at IS NULL';

    test('keeps both amounts, and the rate they make', () async {
      final id = await save(transfer(method: 'au guichet'));
      final read = (await store.entries.read(id))! as Transfer;
      expect(read.sent, Money(50000, eur));
      expect(read.received, Money(1650000, tnd));
      expect(read.method, 'au guichet');
      expect(read.reference, isNull);
      expect(await column('SELECT realised_rate FROM conversion'), ['3.3']);
      expect(await balances(), {
        'Paris': -50000,
        'Livret': 0,
        'Tunis': 1650000,
      });
    });

    test('takes its yardstick from the rates of the day', () async {
      await store.rates.keep([
        rate('EUR', 'TND', '3.3216', 16),
        rate('EUR', 'TND', '3.3565', 18),
        rate('EUR', 'TND', '3.4', 21),
      ], changeAt(1));
      final id = await save(transfer());
      final read = (await store.entries.read(id))! as Transfer;
      expect(read.reference!.value, Decimal.parse('3.3565'));
      final cost = costOfTransfer(
        sent: read.sent,
        received: read.received,
        reference: read.reference,
        day: read.day,
      ) as KnownCost;
      expect(cost.amount, Money(28250, tnd));
    });

    test('keeps a yardstick of its own when it takes two rates', () async {
      final dollars = await account('New York', usd);
      final yen = await account('Tokyo', Currency.of('JPY'));
      await store.rates.keep([
        rate('EUR', 'USD', '1.2', 18, provider: FxProvider.ecb),
        rate('EUR', 'JPY', '180', 18, provider: FxProvider.ecb),
      ], changeAt(1));
      Transfer swap([String? id]) => transfer(
        id: id,
        from: dollars,
        to: yen,
        sent: Money(1000, usd),
        received: Money(1450, Currency.of('JPY')),
      );
      final id = await save(swap());
      await save(swap(id));
      final read = (await store.entries.read(id))! as Transfer;
      expect(read.reference!.kind, RateKind.derived);
      expect(read.reference!.value, Decimal.parse('150'));
      expect(
        await column(
          "SELECT count(*) FROM fx_rate WHERE rate_kind = 'derived'",
        ),
        [1],
      );
    });

    test('gets a yardstick of two rates that come late, in its own '
        'direction', () async {
      final yen = Currency.of('JPY');
      final id = await save(
        transfer(
          from: await account('New York', usd),
          to: await account('Tokyo', yen),
          sent: Money(1000, usd),
          received: Money(1450, yen),
        ),
      );
      final writes = await writesTo('conversion');
      // The second time they change nothing, and nothing is written.
      for (final minute in [3, 9]) {
        await store.rates.keep([
          rate('EUR', 'USD', '1.2', 18, provider: FxProvider.ecb),
          rate('EUR', 'JPY', '180', 18, provider: FxProvider.ecb),
        ], changeAt(minute));
        expect(await writes(), 1);
      }
      final FxRate(:base, :quote, :value) =
          ((await store.entries.read(id))! as Transfer).reference!;
      expect((base, quote, value), (usd, yen, Decimal.fromInt(150)));
      // The user did not change it.
      expect(await column('SELECT updated_at FROM conversion'), [
        changeAt(2).at.millisecondsSinceEpoch,
      ]);
    });

    test('has one conversion through every change, and none without two '
        'currencies', () async {
      Transfer inEuros(String id) =>
          transfer(id: id, to: livret, received: Money(50000, eur));
      Transfer turned(String id) => transfer(
        id: id,
        from: tunis,
        to: paris,
        sent: Money(1650000, tnd),
        received: Money(50000, eur),
      );
      Future<int> count() async => (await column(live)).single! as int;

      // Same, then cross, then same, then cross.
      final id = await save(transfer(to: livret, received: Money(50000, eur)));
      expect(await count(), 0);
      await save(transfer(id: id));
      expect(await count(), 1);
      await save(inEuros(id));
      expect(await count(), 0);
      await save(transfer(id: id));
      expect(await count(), 1);

      final back = await save(turned(id));
      expect(await count(), 1);
      expect(
        await column(
          'SELECT realised_rate FROM conversion WHERE deleted_at IS NULL',
        ),
        ['0.303030303'],
      );
      expect(
        await column(
          'SELECT leg_out_id FROM conversion '
          'WHERE deleted_at IS NULL',
        ),
        [back],
      );
      expect(await balances(), {
        'Paris': 50000,
        'Livret': 0,
        'Tunis': -1650000,
      });

      await store.entries.delete(back, changeAt(9));
      expect(await count(), 0);
      await store.entries.bringBack(back, changeAt(10));
      expect(await count(), 1);
      final read = (await store.entries.read(back))! as Transfer;
      expect(read.received, Money(50000, eur));
    });

    test('has its fee as a row of its own', () async {
      final id = await save(
        transfer(
          fees: [Fee(accountId: paris, amount: Money(250, eur))],
        ),
      );
      expect((await balances())['Paris'], -50250);
      final read = (await store.entries.read(id))! as Transfer;
      final fee = read.fees.single;
      expect(fee.amount, Money(250, eur));
      expect(
        await column(
          'SELECT c.system_key FROM transaction_split s '
          'JOIN category c ON c.id = s.category_id '
          'WHERE s.deleted_at IS NULL',
        ),
        ['fx_and_fees'],
      );

      // Changed in place, then taken away.
      await save(
        transfer(
          id: id,
          fees: [Fee(id: fee.id, accountId: paris, amount: Money(300, eur))],
        ),
      );
      expect((await balances())['Paris'], -50300);
      await save(transfer(id: id));
      expect((await balances())['Paris'], -50000);

      // And it follows its transfer.
      await save(
        transfer(
          id: id,
          fees: [Fee(accountId: paris, amount: Money(1, eur))],
        ),
      );
      await store.entries.delete(id, changeAt(9));
      expect((await balances())['Paris'], 0);
    });

    group('and its fee, once the fee was changed on its own:', () {
      late String id;
      late Fee fee;

      setUp(() async {
        id = await save(
          transfer(
            fees: [Fee(accountId: paris, amount: Money(250, eur))],
          ),
        );
        fee = (await store.entries.read(id))!.fees.single;
      });

      Future<Payment> row() async =>
          (await store.entries.read(fee.id!))! as Payment;

      Future<void> change({
        int minor = -250,
        String? category,
        ForeignAmount? foreign,
        List<Split>? splits,
      }) => save(
        Payment(
          id: fee.id,
          accountId: paris,
          day: december(18),
          amount: Money(minor, eur),
          splits:
              splits ??
              [Split(amount: Money(minor, eur), categoryId: category)],
          feeOfId: id,
          foreign: foreign,
        ),
      );

      Future<void> touchTransfer({List<Fee>? fees}) async {
        final kept = fees ?? (await store.entries.read(id))!.fees;
        await save(transfer(id: id, method: 'au guichet', fees: kept));
      }

      test('its category stays', () async {
        final other = (await store.categories.watch().first)
            .firstWhere((one) => one.kind == CategoryKind.expense)
            .id!;
        await change(category: other);
        await touchTransfer();
        expect((await row()).splits.single.categoryId, other);
        await touchTransfer(
          fees: [Fee(id: fee.id, accountId: paris, amount: Money(300, eur))],
        );
        final split = (await row()).splits.single;
        expect((split.categoryId, split.amount), (other, Money(-300, eur)));
      });

      test('one divided in dinars is divided in euros once another amount '
          'is typed', () async {
        await change(
          minor: -300,
          foreign: ForeignAmount(
            original: Money(-1000, tnd),
            status: FxStatus.realised,
          ),
          splits: [
            Split(amount: Money(-180, eur), original: Money(-600, tnd)),
            Split(amount: Money(-120, eur), original: Money(-400, tnd)),
          ],
        );
        await touchTransfer(
          fees: [Fee(id: fee.id, accountId: paris, amount: Money(500, eur))],
        );
        final read = await row();
        expect(read.problems, isEmpty);
        expect(
          [for (final part in read.splits) (part.amount.minor, part.original)],
          [(-300, null), (-200, null)],
        );
      });

      test('money given back is no fee, and stays given back', () async {
        await change(minor: 250);
        final read = (await store.entries.read(id))!;
        expect(read.fees, isEmpty);
        expect(read.problems, isEmpty);
        await touchTransfer();
        expect((await row()).amount, Money(250, eur));
        // It still goes with the transfer.
        await store.entries.delete(id, changeAt(9));
        expect((await balances())['Paris'], 0);
      });

      test('money given back that waits for a rate is no fee', () async {
        await change(
          minor: 0,
          foreign: ForeignAmount(
            original: Money(500, Currency.of('USD')),
            status: FxStatus.unconverted,
          ),
        );
        expect((await store.entries.read(id))!.fees, isEmpty);
      });

      test('one taken in dinars stays so, until another amount is '
          'typed', () async {
        await change(
          minor: -298,
          foreign: ForeignAmount(
            original: Money(-10000, tnd),
            status: FxStatus.estimated,
          ),
        );
        await touchTransfer();
        expect((await row()).foreign!.original, Money(-10000, tnd));
        await touchTransfer(
          fees: [Fee(id: fee.id, accountId: paris, amount: Money(500, eur))],
        );
        expect((await row()).foreign, isNull);
        await store.rates.keep([rate('EUR', 'TND', '3.4', 18)], changeAt(6));
        expect((await row()).amount, Money(-500, eur));
      });

      ForeignAmount dinars(FxStatus status) =>
          ForeignAmount(original: Money(-10000, tnd), status: status);

      Future<(int, FxStatus, Day?)> held() async {
        final Payment(:amount, :foreign) = await row();
        return (amount.minor, foreign!.status, foreign.reference?.day);
      }

      test('one estimated takes the rate of the day its transfer moves to, '
          'or waits for it', () async {
        await store.rates.keep([
          rate('EUR', 'TND', '3', 10),
          rate('EUR', 'TND', '4', 18),
        ], changeAt(3));
        await change(foreign: dinars(FxStatus.estimated));
        expect(await held(), (-250, FxStatus.estimated, december(18)));
        // A guess made with the reference is no cost that is known.
        final guessed = (await store.entries.read(id))!.fees.single;
        expect((guessed.isEstimated, guessed.isKnown), (true, false));
        Future<void> moveTo(int day) async {
          final fees = (await store.entries.read(id))!.fees;
          await save(transfer(id: id, day: day, fees: fees));
        }

        await moveTo(12);
        expect(await held(), (-333, FxStatus.estimated, december(10)));
        // No table had come out yet.
        await moveTo(5);
        expect(await held(), (0, FxStatus.unconverted, null));
        await store.rates.keep([rate('EUR', 'TND', '5', 4)], changeAt(4));
        expect(await held(), (-200, FxStatus.estimated, december(4)));
      });

      test('one divided keeps its parts while it waits, and nothing is wrong '
          'with the ledger', () async {
        await store.rates.keep([rate('EUR', 'TND', '4', 18)], changeAt(3));
        await change(
          foreign: dinars(FxStatus.estimated),
          splits: [
            Split(amount: Money(-150, eur), original: Money(-6000, tnd)),
            Split(amount: Money(-100, eur), original: Money(-4000, tnd)),
          ],
        );
        final fees = (await store.entries.read(id))!.fees;
        await save(transfer(id: id, day: 5, fees: fees));
        Future<List<(int, Money?)>> parts() async => [
          for (final part in (await row()).splits)
            (part.amount.minor, part.original),
        ];
        expect(await held(), (0, FxStatus.unconverted, null));
        expect(await parts(), [(0, Money(-6000, tnd)), (0, Money(-4000, tnd))]);
        expect(await store.health.check(), isEmpty);
        await store.rates.keep([rate('EUR', 'TND', '5', 4)], changeAt(4));
        expect(await parts(), [
          (-120, Money(-6000, tnd)),
          (-80, Money(-4000, tnd)),
        ]);
        expect(await store.health.check(), isEmpty);
      });

      test('one realised is measured against the day its transfer moves '
          'to', () async {
        await store.rates.keep([
          rate('EUR', 'TND', '3', 10),
          rate('EUR', 'TND', '4', 18),
        ], changeAt(3));
        await change(foreign: dinars(FxStatus.realised));
        expect(await held(), (-250, FxStatus.realised, december(18)));
        expect((await store.entries.read(id))!.fees.single.isKnown, isTrue);
        final fees = (await store.entries.read(id))!.fees;
        await save(transfer(id: id, day: 12, fees: fees));
        expect(await held(), (-250, FxStatus.realised, december(10)));
        await save(transfer(id: id, day: 5, fees: fees));
        expect(await held(), (-250, FxStatus.realised, null));
      });

      test('one that waits for a rate follows its transfer, turned round '
          'too', () async {
        await change(minor: 0, foreign: dinars(FxStatus.unconverted));
        for (final day in [12, 13]) {
          final read = (await store.entries.read(id))!;
          expect(read.fees.single.isWaiting, isTrue);
          expect(read.problems, isEmpty);
          id = await save(
            transfer(
              id: id,
              day: day,
              from: day == 12 ? tunis : paris,
              to: day == 12 ? paris : tunis,
              sent: day == 12 ? Money(1650000, tnd) : null,
              received: day == 12 ? Money(50000, eur) : null,
              fees: read.fees,
            ),
          );
          final Payment(day: found, :feeOfId) = await row();
          expect((found, feeOfId), (december(day), id));
        }
        await store.rates.keep([rate('EUR', 'TND', '4', 13)], changeAt(5));
        expect(await held(), (-250, FxStatus.estimated, december(13)));
        expect((await store.entries.read(id))!.fees.single.id, fee.id);
      });

      test('one that waits is not lost when its rate comes while the '
          'transfer is open', () async {
        await change(minor: 0, foreign: dinars(FxStatus.unconverted));
        final open = (await store.entries.read(id))!.fees;
        await store.rates.keep([rate('EUR', 'TND', '4', 18)], changeAt(4));
        await touchTransfer(fees: open);
        expect(await held(), (-250, FxStatus.estimated, december(18)));
        // Taken off by the user, it goes.
        await touchTransfer(fees: []);
        expect(await store.entries.read(fee.id!), isNull);
      });

      test('a rate that comes while its transfer is open is not something '
          'the user typed', () async {
        await store.rates.keep([rate('EUR', 'TND', '3', 18)], changeAt(3));
        await change(foreign: dinars(FxStatus.estimated));
        final open = (await store.entries.read(id))!.fees.single;
        await store.rates.keep([rate('EUR', 'TND', '4', 18)], changeAt(4));
        await touchTransfer(fees: [open]);
        expect(await held(), (-250, FxStatus.estimated, december(18)));
      });

      test('what was taken for it goes with the transfer too, and comes '
          'back', () async {
        await save(
          Payment(
            id: fee.id,
            accountId: paris,
            day: december(18),
            amount: Money(-300, eur),
            splits: [Split(amount: Money(-300, eur))],
            feeOfId: id,
            fees: [Fee(accountId: livret, amount: Money(100, eur))],
          ),
        );
        expect(await balances(), {
          'Paris': -50300,
          'Livret': -100,
          'Tunis': 1650000,
        });
        await save(
          transfer(id: id, day: 12, fees: (await store.entries.read(id))!.fees),
        );
        expect(await column('SELECT DISTINCT date FROM "transaction"'), [
          '2026-12-12',
        ]);
        await store.entries.delete(id, changeAt(6));
        expect(await balances(), {'Paris': 0, 'Livret': 0, 'Tunis': 0});
        await store.entries.bringBack(id, changeAt(7));
        expect((await balances())['Livret'], -100);
        // Taken off the transfer.
        await save(transfer(id: id));
        expect((await balances())['Livret'], 0);
      });
    });
  });

  group('a purchase in another currency', () {
    Payment abroad({
      String? id,
      int minor = -3000,
      FxStatus status = FxStatus.estimated,
      List<int>? parts,
      FxSource? source = FxSource.reference,
    }) {
      final amount = Money(minor, eur);
      return Payment(
        id: id,
        accountId: paris,
        day: december(18),
        amount: amount,
        splits: [
          if (parts == null)
            Split(amount: amount)
          else
            for (final part in parts)
              Split(
                amount: Money(minor * part ~/ -100000, eur),
                original: Money(part, tnd),
              ),
        ],
        foreign: ForeignAmount(
          original: Money(-100000, tnd),
          status: status,
          source: source,
          rate: status == FxStatus.unconverted ? null : Decimal.parse('0.3'),
          rateDay: status == FxStatus.unconverted ? null : december(16),
        ),
      );
    }

    test('the oldest that waits for a rate between two currencies', () async {
      Future<String> buy(int day, int minor, FxStatus status, String code) =>
          save(
            Payment(
              accountId: paris,
              day: december(day),
              amount: Money(minor, eur),
              splits: [Split(amount: Money(minor, eur))],
              foreign: ForeignAmount(
                original: Money(-9000, Currency.of(code)),
                status: status,
              ),
            ),
          );
      Future<Day?> oldest(Currency one, Currency other) =>
          store.rates.oldestWaiting(one, other);
      expect(await oldest(eur, tnd), isNull);
      await buy(3, -2700, FxStatus.realised, 'TND');
      await buy(4, 0, FxStatus.unconverted, 'USD');
      final deleted = await buy(5, 0, FxStatus.unconverted, 'TND');
      await store.entries.delete(deleted, changeAt(3));
      await buy(9, 0, FxStatus.unconverted, 'TND');
      await buy(7, 0, FxStatus.unconverted, 'TND');
      expect(await oldest(eur, tnd), december(7));
      expect(await oldest(tnd, eur), december(7));
      expect(await oldest(tnd, usd), isNull);
    });

    test('keeps what the merchant charged beside what the account '
        'paid', () async {
      final id = await save(abroad());
      final read = (await store.entries.read(id))! as Payment;
      final foreign = read.foreign!;
      expect(foreign.original, Money(-100000, tnd));
      expect(foreign.status, FxStatus.estimated);
      expect(foreign.rate, Decimal.parse('0.3'));
      expect(foreign.rateDay, december(16));
      expect((await balances())['Paris'], -3000);
    });

    test('without a rate counts for nothing until there is one, and never '
        'at 1', () async {
      final id = await save(
        abroad(minor: 0, status: FxStatus.unconverted, source: null),
      );
      expect((await balances())['Paris'], 0);
      final held = (await store.accounts.watchBalances(today).first).first;
      expect(held.unconverted, 1);

      await store.rates.keep([rate('EUR', 'TND', '3.3565', 18)], changeAt(3));
      final read = (await store.entries.read(id))! as Payment;
      expect(read.amount, Money(-2979, eur));
      expect(read.splits.single.amount, Money(-2979, eur));
      expect(read.foreign!.status, FxStatus.estimated);
      expect(read.foreign!.rateDay, december(18));
      expect(read.foreign!.source, FxSource.reference);
      final after = (await store.accounts.watchBalances(today).first).first;
      expect((after.unconverted, after.estimated), (0, 1));
    });

    test('is estimated again when the rate of its day arrives, parts '
        'included', () async {
      final id = await save(abroad(parts: [-60000, -40000]));
      // The second rate leaves a cent to be shared, the last one nothing: the
      // parts are still those that were typed.
      for (final (at, value, total, parts) in [
        (3, '3.3565', -2979, [-1787, -1192]),
        (4, '100000', 0, [0, 0]),
        (5, '3.3565', -2979, [-1787, -1192]),
      ]) {
        await store.rates.keep([rate('EUR', 'TND', value, 18)], changeAt(at));
        final read = (await store.entries.read(id))! as Payment;
        expect(read.amount.minor, total);
        expect([for (final part in read.splits) part.amount.minor], parts);
        expect(
          [for (final part in read.splits) part.original],
          [Money(-60000, tnd), Money(-40000, tnd)],
        );
      }
    });

    test('that is divided is refused when its parts are not those that were '
        'typed', () async {
      await expectLater(
        save(abroad(parts: [-60000, -30000])),
        throwsA(isA<EntryRefused>()),
      );
    });

    Payment waiting({int day = 18, String? id}) {
      final entry = abroad(id: id, minor: 0, status: FxStatus.unconverted);
      return Payment(
        id: id,
        accountId: paris,
        day: december(day),
        amount: entry.amount,
        splits: entry.splits,
        foreign: ForeignAmount(
          original: Money(-100000, tnd),
          status: FxStatus.unconverted,
        ),
      );
    }

    FxRate typed(String value, int day) =>
        rate('EUR', 'TND', value, day, provider: FxProvider.user).rate;

    Future<(int, FxProvider?)> held(String id) async {
      final read = (await store.entries.read(id))! as Payment;
      expect(read.splits.single.amount, read.amount);
      return (read.amount.minor, read.foreign!.reference?.provider);
    }

    test('follows a typed rate that is corrected, then the one the bank '
        'publishes', () async {
      final id = await save(waiting());
      await store.rates.type(typed('33', 18), changeAt(3));
      expect(await held(id), (-303, FxProvider.user));
      await store.rates.type(typed('3.3', 18), changeAt(4));
      expect(await held(id), (-3030, FxProvider.user));
      await store.rates.keep([rate('EUR', 'TND', '3.3565', 18)], changeAt(5));
      expect(await held(id), (-2979, FxProvider.bct));
    });

    test('follows a rate of its day that is published again', () async {
      final id = await save(waiting());
      await store.rates.keep([rate('EUR', 'TND', '3.3565', 18)], changeAt(3));
      await store.rates.keep([rate('EUR', 'TND', '3.3', 18)], changeAt(4));
      expect(await held(id), (-3030, FxProvider.bct));
    });

    test('follows a rate that is published again, however late', () async {
      Change years(int minute) => Change(
        at: DateTime.utc(2028, 1, 1, 0, minute),
        today: Day(2028, 1, 1),
        newId: changeAt(0).newId,
      );
      final id = await save(waiting(day: 2));
      await store.rates.keep([rate('EUR', 'TND', '3.3565', 2)], changeAt(3));
      await store.rates.keep([rate('EUR', 'TND', '3.3', 2)], years(1));
      expect(await held(id), (-3030, FxProvider.bct));

      // Two rates make the one of a purchase in dollars paid in dinars.
      final joined = await save(
        Payment(
          accountId: tunis,
          day: december(5),
          amount: Money.zero(tnd),
          splits: [Split(amount: Money.zero(tnd))],
          foreign: ForeignAmount(
            original: Money(-1500, usd),
            status: FxStatus.unconverted,
          ),
        ),
      );
      Future<int> amount() async =>
          ((await store.entries.read(joined))! as Payment).amount.minor;
      FxRate dollars(String value) =>
          rate('EUR', 'USD', value, 5, provider: FxProvider.ecb).rate;
      Future<void> keep(FxRate rate, int minute) => store.rates.keep([
        DatedRate(day: december(5), rate: rate),
      ], years(minute));
      await keep(rate('EUR', 'TND', '3', 5).rate, 2);
      await keep(dollars('1.5'), 3);
      expect(await amount(), -30000);
      await keep(dollars('1.25'), 4);
      expect(await amount(), -36000);
      // A table of the pair itself comes first, though it is older.
      await store.rates.keep([rate('USD', 'TND', '2.5', 4)], years(5));
      expect(await amount(), -37500);
    });

    test('follows the rate of its day however late it comes', () async {
      final empty = await save(waiting(day: 2));
      final unmeasured = await save(transfer(day: 3));
      await store.rates.type(typed('33', 5), changeAt(1));
      final mistyped = await save(waiting(day: 5));
      await store.rates.keep([rate('EUR', 'TND', '3.3', 16)], changeAt(1));
      final older = await save(waiting());
      final measured = await save(transfer());
      expect(await held(empty), (0, null));
      expect(await held(mistyped), (-303, FxProvider.user));
      expect(await held(older), (-3030, FxProvider.bct));

      // The phone had no connection for three months.
      await store.rates.keep(
        [
          for (final day in [1, 18]) rate('EUR', 'TND', '3.3565', day),
        ],
        Change(
          at: DateTime.utc(2027, 3, 20),
          today: Day(2027, 3, 20),
          newId: changeAt(0).newId,
        ),
      );
      for (final id in [empty, mistyped, older]) {
        expect(await held(id), (-2979, FxProvider.bct));
      }
      for (final id in [unmeasured, measured]) {
        final read = (await store.entries.read(id))! as Transfer;
        expect(read.reference!.value, Decimal.parse('3.3565'));
      }
    });

    test('follows a table that is corrected on the days it was carried to, '
        'whatever the days asked for', () async {
      // Asked on Saturday the 19th: Friday's table, with a slip.
      await store.rates.keep([
        rate('EUR', 'TND', '3.93', 18),
        rate('EUR', 'TND', '3.93', 18, asked: 19),
      ], changeAt(1));
      final id = await save(waiting(day: 19));
      final measured = await save(transfer(day: 20));
      expect(await held(id), (-2545, FxProvider.bct));
      // Asked on Monday: the row of the 19th is not part of the answer.
      await store.rates.keep([
        rate('EUR', 'TND', '3.39', 18),
        rate('EUR', 'TND', '3.4', 21),
      ], changeAt(3));
      expect(await held(id), (-2950, FxProvider.bct));
      expect(await held(await save(waiting(day: 20))), (-2950, FxProvider.bct));
      final read = (await store.entries.read(measured))! as Transfer;
      expect(read.reference!.value, Decimal.parse('3.39'));
      // The other way round: the answer only holds the day asked for.
      await store.rates.keep([
        rate('EUR', 'TND', '3.5', 21, asked: 22),
      ], changeAt(4));
      expect(await held(await save(waiting(day: 21))), (-2857, FxProvider.bct));
      expect(await column('SELECT DISTINCT rate FROM fx_rate ORDER BY rate'), [
        '3.39',
        '3.5',
      ]);
    });

    test('is converted as it is saved when a rate came in meanwhile', () async {
      await store.rates.keep([rate('EUR', 'TND', '3.3565', 18)], changeAt(1));
      final id = await save(waiting());
      expect(await held(id), (-2979, FxProvider.bct));
      expect((await balances())['Paris'], -2979);
    });

    test('is converted as it is brought back when a rate came in '
        'meanwhile', () async {
      final id = await save(waiting());
      await store.entries.delete(id, changeAt(3));
      await store.rates.keep([rate('EUR', 'TND', '3.3565', 18)], changeAt(4));
      await store.entries.bringBack(id, changeAt(5));
      expect(await held(id), (-2979, FxProvider.bct));
    });

    test('or a transfer that is brought back takes the yardstick that came '
        'in meanwhile', () async {
      final sent = await save(transfer());
      final paid = await save(abroad(minor: -2900, status: FxStatus.realised));
      await store.entries.delete(sent, changeAt(3));
      await store.entries.delete(paid, changeAt(3));
      await store.rates.keep([rate('EUR', 'TND', '3.3565', 18)], changeAt(4));
      await store.entries.bringBack(sent, changeAt(5));
      await store.entries.bringBack(paid, changeAt(5));
      final [transferred, bought] = [
        for (final id in [sent, paid]) (await store.entries.read(id))!,
      ];
      expect((transferred as Transfer).reference?.day, december(18));
      expect((bought as Payment).foreign!.reference?.day, december(18));
      expect(bought.amount, Money(-2900, eur));
    });

    test('is not written again by a rate that changes nothing', () async {
      final id = await save(waiting());
      final writes = await writesTo('transaction');
      for (final minute in [3, 9]) {
        await store.rates.keep([
          rate('EUR', 'TND', '3.3565', 18),
        ], changeAt(minute));
        expect(await writes(), 1);
      }
      // The user did not change it, nor its parts.
      for (final table in [
        '"transaction" WHERE id', //
        'transaction_split WHERE transaction_id',
      ]) {
        expect(await column("SELECT DISTINCT updated_at FROM $table = '$id'"), [
          changeAt(2).at.millisecondsSinceEpoch,
        ]);
      }
    });

    test('that is realised never follows a rate, and only gets its '
        'yardstick', () async {
      final id = await save(
        abroad(minor: -3055, status: FxStatus.realised, source: FxSource.user),
      );
      await store.rates.keep([rate('EUR', 'TND', '3.3565', 18)], changeAt(3));
      final read = (await store.entries.read(id))! as Payment;
      expect(read.amount.minor, -3055);
      expect(read.foreign!.rate, Decimal.parse('0.3'));
      expect(read.foreign!.reference!.value, Decimal.parse('3.3565'));
    });

    test('that is realised is measured against the rate of its own '
        'day', () async {
      await store.rates.keep([
        rate('EUR', 'TND', '3.3565', 18),
        rate('EUR', 'TND', '3.4', 21),
      ], changeAt(1));
      final id = await save(abroad(status: FxStatus.realised));
      final read = (await store.entries.read(id))! as Payment;
      expect(read.foreign!.reference!.day, december(18));
    });

    test('becomes an ordinary one', () async {
      final id = await save(abroad());
      await save(
        Payment(
          id: id,
          accountId: paris,
          day: december(18),
          amount: Money(-3000, eur),
          splits: [Split(amount: Money(-3000, eur))],
        ),
      );
      expect(((await store.entries.read(id))! as Payment).foreign, isNull);
      expect(await column('SELECT fx_status FROM "transaction"'), ['none']);
    });

    test('is listed with its cost, beside the conversions', () async {
      await store.rates.keep([rate('EUR', 'TND', '3.3565', 18)], changeAt(1));
      await save(abroad(minor: -3055, status: FxStatus.realised));
      await save(transfer());
      await save(
        Payment(
          accountId: paris,
          day: december(18),
          amount: Money(-100, eur),
          splits: [Split(amount: Money(-100, eur))],
        ),
      );
      final listed = await store.entries.watchConversions(limit: 100).first;
      expect(listed, hasLength(2));
    });

    test('is among those of the last days, unless it was written down '
        'late', () async {
      final id = await save(abroad(status: FxStatus.realised));
      Future<List<String?>> on(Day today, int days) async => [
        for (final one
            in await store.entries
                .watchConversions(limit: 100, last: (today: today, days: days))
                .first)
          one.id,
      ];
      expect(await on(december(18), 1), [id]);
      expect(await on(december(17), 9), isEmpty);
      expect(await on(december(19), 1), isEmpty);
      final late = changeAt(9);
      await store.entries.save([
        abroad(status: FxStatus.realised),
      ], Change(at: late.at, today: Day(2027, 1, 2), newId: late.newId));
      expect(await on(december(31), 30), [id]);
    });
  });

  group('the rates', () {
    test('of a day are replaced by a newer table, never by an older '
        'one', () async {
      Future<List<Object?>> stored() => column(
        "SELECT rate || ' ' || published_date FROM fx_rate "
        'ORDER BY rate_date',
      );
      await store.rates.keep([
        rate('EUR', 'TND', '3.33', 18),
        rate('EUR', 'TND', '3.33', 18, asked: 21),
      ], changeAt(1));
      expect(
        await column(
          'SELECT is_carried_forward FROM fx_rate ORDER BY rate_date',
        ),
        [0, 1],
      );
      final id = await column(
        'SELECT id FROM fx_rate WHERE rate_date = '
        "'2026-12-21'",
      );
      await store.rates.keep([rate('EUR', 'TND', '3.4', 21)], changeAt(2));
      expect(await stored(), ['3.33 2026-12-18', '3.4 2026-12-21']);
      await store.rates.keep([
        rate('EUR', 'TND', '3.33', 18, asked: 21),
      ], changeAt(3));
      expect(await stored(), ['3.33 2026-12-18', '3.4 2026-12-21']);
      expect(
        await column("SELECT id FROM fx_rate WHERE rate_date = '2026-12-21'"),
        id,
      );
      expect(await column('SELECT is_carried_forward FROM fx_rate'), [0, 0]);
    });

    test('of a later day are not those of the day before', () async {
      // On the 21st the table of the 18th is still the latest.
      await store.rates.keep([
        rate('EUR', 'TND', '3.3', 18, asked: 21),
        rate('EUR', 'TND', '3.3', 18),
      ], changeAt(1));
      expect(await store.rates.on(december(20)), hasLength(1));
      final id = await save(transfer(day: 20));
      await store.rates.keep([rate('EUR', 'TND', '3.4', 21)], changeAt(2));
      final read = (await store.entries.read(id))! as Transfer;
      expect(
        (read.reference!.day, read.reference!.value),
        (december(18), Decimal.parse('3.3')),
      );
    });

    test('of two banks are joined however far apart their last tables '
        'are', () async {
      await store.rates.keep([
        rate('EUR', 'TND', '3', 1),
        for (final day in [1, 20])
          rate('EUR', 'USD', '1.5', day, provider: FxProvider.ecb),
      ], changeAt(1));
      final found = selectRate(
        from: usd,
        to: tnd,
        rates: await store.rates.on(december(21)),
        day: december(21),
      );
      expect((found!.day, found.value), (december(1), Decimal.fromInt(2)));
    });

    test('of two banks are joined over the longest silence of one', () async {
      await store.rates.keep([
        for (final day in [6, 16]) rate('EUR', 'TND', '3', day),
        for (final day in [6, 17])
          rate('EUR', 'USD', '1.5', day, provider: FxProvider.ecb),
      ], changeAt(1));
      final found = selectRate(
        from: usd,
        to: tnd,
        rates: await store.rates.on(december(17)),
        day: december(17),
      );
      expect(found!.day, december(6));
    });

    test('of years come in one go', () async {
      final first = Day(2018, 1, 1);
      final rates = [
        for (var day = 0; day < 3000; day++)
          DatedRate(
            day: first.addDays(day),
            rate: FxRate(
              base: eur,
              quote: tnd,
              value: Decimal.parse('3.3'),
              day: first.addDays(day),
              provider: FxProvider.bct,
            ),
          ),
      ];
      // Not one by one: each trip to the database keeps the screens waiting.
      trips.count = 0;
      await store.rates.keep(rates, changeAt(1));
      expect(trips.count, lessThan(20));
      expect(await column('SELECT count(*) FROM fx_rate'), [3000]);

      // And they do not slow down what comes after them. Each limit is far
      // above what it takes, and far below a query that starts again for each
      // row: half a second for one day, and more for each purchase.
      Future<int> time(Future<void> Function() work) async {
        final watch = Stopwatch()..start();
        await work();
        return watch.elapsedMilliseconds;
      }

      const oneDay = 100;
      expect(
        await time(() => store.rates.on(first.addDays(2999))),
        lessThan(oneDay),
      );
      await store.entries.save([
        for (var day = 0; day < 3000; day++)
          Payment(
            accountId: paris,
            day: first.addDays(day),
            amount: Money.zero(eur),
            splits: [Split(amount: Money.zero(eur))],
            foreign: ForeignAmount(
              original: Money(-3300, tnd),
              status: FxStatus.unconverted,
            ),
          ),
      ], changeAt(2));
      await store.rates.keep(rates, changeAt(3));
      expect(
        await time(() => store.rates.keep([rates.last], changeAt(4))),
        lessThan(oneDay),
      );
    });

    test('typed the other way round replace each other', () async {
      await store.rates.type(
        rate('TND', 'EUR', '0.5', 20, provider: FxProvider.user).rate,
        changeAt(1),
      );
      await store.rates.type(
        rate('EUR', 'TND', '3.35', 20, provider: FxProvider.user).rate,
        changeAt(2),
      );
      final id = await save(
        Payment(
          accountId: paris,
          day: december(20),
          amount: Money.zero(eur),
          splits: [Split(amount: Money.zero(eur))],
          foreign: ForeignAmount(
            original: Money(-33500, tnd),
            status: FxStatus.unconverted,
          ),
        ),
      );
      final read = (await store.entries.read(id))! as Payment;
      expect(read.amount, Money(-1000, eur));
    });

    test('kept while the clock was ahead do not stop the next ones', () async {
      final ahead = Change(
        at: DateTime.utc(2027, 12, 22),
        today: Day(2027, 12, 22),
        newId: changeAt(0).newId,
      );
      await store.rates.keep([rate('EUR', 'TND', '3.33', 18)], ahead);
      await store.rates.keep([rate('EUR', 'TND', '3.32', 17)], changeAt(1));
      final held = (await store.rates.held(changeAt(5).at)).single;
      expect(held.fetchedAt, changeAt(1).at);
    });

    test('held say what is left to ask', () async {
      await store.rates.keep([
        rate('EUR', 'TND', '3.33', 16),
        rate('EUR', 'TND', '3.33', 18, asked: 21),
      ], changeAt(1));
      await store.rates.type(rate('EUR', 'TND', '3', 20).rate, changeAt(5));
      final held = (await store.rates.held(changeAt(9).at)).single;
      expect(held.provider, FxProvider.bct);
      expect((held.oldest, held.newest), (december(16), december(18)));
      expect(held.fetchedAt, now.add(const Duration(minutes: 1)));
    });

    test('needed start at the first conversion and follow the currencies in '
        'use', () async {
      final first = await store.rates.needed(today);
      expect(first.currencies, {eur, tnd});
      expect(first.since, today);
      await save(transfer());
      await save(
        Payment(
          accountId: paris,
          day: december(3),
          amount: Money(-100, eur),
          splits: [Split(amount: Money(-100, eur))],
          foreign: ForeignAmount(
            original: Money(-120, usd),
            status: FxStatus.realised,
          ),
        ),
      );
      final needed = await store.rates.needed(today);
      expect(needed.currencies, {eur, tnd, usd});
      expect(needed.since, december(3));
    });

    const SeriesFacts nuageFacts = (
      kind: SeriesKind.subscription,
      name: null,
      categoryId: null,
      isAutopay: true,
      noticeDays: null,
      commitmentEndsOn: null,
      plannedEndOn: null,
      isReminderOn: false,
      leadDays: 3,
      isCountedOn: true,
      isEstimateCounted: true,
      isUseAsked: true,
    );
    Agreed nuageTerms(Day first) => (
      first: first,
      recurrence: const Monthly(day: 20),
      price: Money(1000, usd),
      accountId: paris,
      toAccountId: null,
      payee: 'Nuage',
      isAmountVariable: false,
      careful: null,
      isChargeUnknown: false,
      trial: null,
    );

    test('needed are those of what is planned too, while it is', () async {
      final (:id, undo: _) = await store.series.create(
        nuageFacts,
        nuageTerms(today.addDays(3)),
        changeAt(1),
      );
      Future<Set<Currency>> asked() async =>
          (await store.rates.needed(today)).currencies;
      expect(await asked(), {eur, tnd, usd});
      expect((await store.rates.needed(today)).since, today);
      await store.series.end(id, today, changeAt(2));
      expect(await asked(), {eur, tnd});
    });

    test('needed are those of a date that is still to be paid once its series '
        'has ended', () async {
      final (:id, undo: _) = await store.series.create(
        nuageFacts,
        nuageTerms(december(20)),
        changeAt(1),
      );
      await store.series.end(id, today, changeAt(2));
      Future<Set<Currency>> asked() async =>
          (await store.rates.needed(today)).currencies;
      expect(await asked(), {eur, tnd, usd});
      await store.series.skip(id, december(20), changeAt(3));
      expect(await asked(), {eur, tnd});
    });

    test('needed start at the first transfer between two currencies, while it '
        'is one', () async {
      final id = await save(transfer(day: 5));
      expect((await store.rates.needed(today)).since, december(5));
      await save(
        transfer(id: id, day: 5, to: livret, received: Money(50000, eur)),
      );
      expect((await store.rates.needed(today)).since, today);
    });

    test('needed start at the first repayment in another currency', () async {
      Payment paid(int day, int minor, {bool isAtTunis = false, String? id}) {
        final money = Money(minor, isAtTunis ? tnd : eur);
        return Payment(
          id: id,
          accountId: isAtTunis ? tunis : paris,
          day: december(day),
          amount: money,
          splits: [Split(amount: money)],
        );
      }

      final lunch = await save(paid(2, -5000));
      final (near, far) = (
        await save(paid(4, 700)),
        await save(paid(6, 34000, isAtTunis: true)),
      );
      Future<(Day, Day?, Day?)> asked() async => (
        (await store.rates.needed(today)).since,
        await store.rates.oldestWaiting(eur, tnd),
        await store.rates.oldestWaiting(tnd, usd),
      );
      await store.repayments.link(lunch, near, changeAt(3));
      expect(await asked(), (today, null, null));
      await store.repayments.link(lunch, far, changeAt(3));
      expect(await asked(), (december(6), december(6), null));
      // A table of a later day says nothing of it; one from before does.
      await store.rates.keep([rate('EUR', 'TND', '3.4', 7)], changeAt(4));
      expect(await asked(), (december(6), december(6), null));
      await store.rates.keep([rate('EUR', 'TND', '3.4', 5)], changeAt(5));
      expect(await asked(), (december(6), null, null));
      // Money that went out repays nothing: its link sleeps.
      await save(paid(6, -34000, isAtTunis: true, id: far), 6);
      expect(await asked(), (today, null, null));
      await save(paid(6, 34000, isAtTunis: true, id: far), 7);
      expect(await asked(), (december(6), null, null));
      await store.entries.delete(far, changeAt(8));
      expect(await asked(), (today, null, null));
    });

    test('the oldest is no repayment that two rates convert', () async {
      final york = await account('New York', usd);
      Payment paid(String account, Money money, int day) => Payment(
        accountId: account,
        day: december(day),
        amount: money,
        splits: [Split(amount: money)],
      );
      final lunch = await save(paid(york, Money(-5000, usd), 2));
      final back = await save(paid(tunis, Money(34000, tnd), 6));
      await store.repayments.link(lunch, back, changeAt(3));
      Future<Day?> oldest() => store.rates.oldestWaiting(tnd, usd);
      expect(await oldest(), december(6));
      await store.rates.keep([rate('EUR', 'TND', '3.4', 5)], changeAt(4));
      expect(await oldest(), december(6));
      await store.rates.keep([
        rate('EUR', 'USD', '1.1', 5, provider: FxProvider.ecb),
      ], changeAt(5));
      expect(await oldest(), isNull);
      // An earlier day still waits, and the older of the two goes first.
      await store.entries.delete(back, changeAt(6));
      final early = await save(paid(tunis, Money(34000, tnd), 3));
      await store.repayments.link(lunch, early, changeAt(7));
      expect(await oldest(), december(3));
      Future<void> buy(int day) => save(
        Payment(
          accountId: tunis,
          day: december(day),
          amount: Money.zero(tnd),
          splits: [Split(amount: Money.zero(tnd))],
          foreign: ForeignAmount(
            original: Money(-700, usd),
            status: FxStatus.unconverted,
          ),
        ),
      );
      await buy(4);
      expect(await oldest(), december(3));
      await buy(1);
      expect(await oldest(), december(1));
    });

    test('needed include the currency everything is seen in', () async {
      await store.identity.reportIn(usd, changeAt(1));
      expect((await store.rates.needed(today)).currencies, {eur, tnd, usd});
    });

    test('needed forget what is deleted', () async {
      final id = await save(
        Payment(
          accountId: paris,
          day: december(3),
          amount: Money(-100, eur),
          splits: [Split(amount: Money(-100, eur))],
          foreign: ForeignAmount(
            original: Money(-120, usd),
            status: FxStatus.realised,
          ),
        ),
      );
      await store.entries.delete(id, changeAt(3));
      await db.customStatement(
        "UPDATE account SET deleted_at = 1 WHERE name = 'Tunis'",
      );
      final needed = await store.rates.needed(today);
      expect(needed.currencies, {eur});
      expect(needed.since, today);
    });

    test('that apply on a day are the latest tables before it, enough of them '
        'to join two', () async {
      await store.rates.keep([
        for (final day in [1, 2, 16, 18, 21])
          rate('EUR', 'USD', '1.$day', day, provider: FxProvider.ecb),
        rate('EUR', 'JPY', '180', 16, provider: FxProvider.ecb),
      ], changeAt(1));
      final rates = await store.rates.on(december(20));
      expect(rates.any((rate) => rate.day > december(20)), isFalse);
      final found = selectRate(
        from: usd,
        to: Currency.of('JPY'),
        rates: rates,
        day: december(20),
      );
      expect(found!.day, december(16));
    });

    test('typed by the user are kept, and replaced when typed again', () async {
      final typed = FxRate(
        base: eur,
        quote: tnd,
        value: Decimal.parse('3.4'),
        day: today,
        provider: FxProvider.user,
      );
      await store.rates.type(typed, changeAt(1));
      await store.rates.type(
        FxRate(
          base: eur,
          quote: tnd,
          value: Decimal.parse('3.5'),
          day: today,
          provider: FxProvider.user,
        ),
        changeAt(2),
      );
      expect(await column('SELECT rate FROM fx_rate'), ['3.5']);
      final rates = await store.rates.on(today);
      expect(rates.single.provider, FxProvider.user);
    });
  });
}
