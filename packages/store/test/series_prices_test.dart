import 'package:drift/native.dart';
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// What a bill cost through time, as the store reads it (`OBL-010`).
late StoreDatabase _db;
late Store _store;
late String _bank;
late String _power;
int _minute = 0;

final Currency _eur = Currency.of('EUR');

Money _euros(int minor) => Money(minor, _eur);

Change _change() => changeAt(++_minute);

/// What is paid is below zero.
Future<String> _write(
  Day day,
  int minor, {
  String? payee,
  String? category,
  String? account,
}) async {
  final amount = _euros(minor);
  return (await _store.entries.save([
    Payment(
      accountId: account ?? _bank,
      day: day,
      amount: amount,
      splits: [
        Split(
          amount: amount,
          categoryId: category ?? _power,
          source: CategorySource.user,
        ),
      ],
      payee: payee,
    ),
  ], _change())).single;
}

Future<String> _follow(
  Day first,
  int minor, {
  SeriesKind kind = .bill,
  String payee = 'Énergie',
  String? category,
  bool isVariable = false,
}) async => (await _store.series.create(
  (
    kind: kind,
    name: null,
    categoryId: category ?? _power,
    isAutopay: true,
    noticeDays: null,
    commitmentEndsOn: null,
    plannedEndOn: null,
    isReminderOn: false,
    leadDays: 3,
    isCountedOn: true,
    isEstimateCounted: true,
    isUseAsked: false,
  ),
  (
    first: first,
    recurrence: Monthly(day: first.day),
    price: _euros(minor),
    accountId: _bank,
    toAccountId: null,
    payee: payee,
    isAmountVariable: isVariable,
    careful: null,
    isChargeUnknown: false,
    trial: null,
  ),
  _change(),
)).id;

Future<BillPrices> _prices(String id) async =>
    (await _store.series.watchPrices(id, today).first)!;

List<String> _said(BillPrices of) => [
  for (final (:since, :price, change: _, :isFound) in of.steps)
    '$since ${price.minor}${isFound ? ' ?' : ''}',
];

void main() {
  setUp(() async {
    _minute = 0;
    _db = StoreDatabase(NativeDatabase.memory());
    _store = Store(_db);
    await _store.identity.createOwner(owner, _change());
    Future<String> account(String name) => _store.accounts.save(
      Account(
        name: name,
        type: AccountType.current,
        country: 'FR',
        opening: _euros(1000000),
        openingDay: Day(2025, 1, 1),
      ),
      _change(),
    );
    _bank = await account('Banque');
    await account('Autre');
    _power = (await _store.categories.all())
        .firstWhere((one) => one.parentId != null)
        .id!;
  });
  tearDown(() => _db.close());

  test('its prices, and those that were paid before it was followed', () async {
    await _write(Day(2026, 8, 5), -7336);
    await _write(Day(2026, 9, 6), -7336);
    final id = await _follow(Day(2026, 10, 5), 8420);
    for (final month in [10, 11, 12]) {
      await _write(Day(2026, month, 5), -8420, payee: 'Énergie');
    }
    final of = await _prices(id);
    expect(_said(of), ['2026-10-05 8420', '2026-08-05 7336 ?']);
    expect((of.found, of.isWorthTelling), (2, true));
  });

  test('what cannot be it is not taken for it', () async {
    final [other, ...] = [
      for (final one in await _store.categories.all())
        if (one.parentId != null && one.id != _power) one.id!,
    ];
    final id = await _follow(Day(2026, 10, 5), 8420);
    await _write(Day(2026, 10, 5), -8420, payee: 'Énergie');
    Future<int> found() async => (await _prices(id)).found;

    // Of another category, or money that came in.
    await _write(Day(2026, 9, 5), -7336, category: other);
    await _write(Day(2026, 9, 5), 7336);
    expect(await found(), 0);
    final it = await _write(Day(2026, 9, 5), -7336);
    expect(await found(), 1);

    // The user said that it is none of this bill, then takes it back.
    final undo = await _store.series.refuse(id, it, _change());
    expect(await found(), 0);
    await _store.series.undo(undo, _change());
    expect(await found(), 1);

    // Another bill has it.
    final water = await _follow(Day(2026, 9, 5), 7336, payee: 'Eau');
    await _store.series.link(water, Day(2026, 9, 5), it, _change());
    expect(await found(), 0);
  });

  test('an income, whoever paid it', () async {
    final id = await _follow(Day(2026, 11, 28), 250000, kind: .income);
    await _write(Day(2026, 11, 28), 250000, payee: 'Énergie');
    await _write(Day(2026, 10, 28), 240000);
    await _write(Day(2026, 10, 28), -240000);
    expect(_said(await _prices(id)), [
      '2026-11-28 250000',
      '2026-10-28 240000 ?',
    ]);
  });

  test('one that varies says how far it goes', () async {
    final id = await _follow(Day(2026, 11, 5), 5500, isVariable: true);
    await _write(Day(2026, 10, 5), -4000);
    await _write(Day(2026, 11, 5), -5500, payee: 'Énergie');
    await _write(Day(2026, 12, 5), -7000, payee: 'Énergie');
    final (:least, :most, :average, :count) = (await _prices(id)).range!;
    expect(
      (least, most, average, count),
      (_euros(4000), _euros(7000), _euros(5500), 3),
    );
  });

  test('of what is gone, nothing', () async {
    final id = await _follow(Day(2026, 11, 5), 5500);
    await _store.series.delete(id, _change());
    expect(await _store.series.watchPrices(id, today).first, isNull);
  });
}
