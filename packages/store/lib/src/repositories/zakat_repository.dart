import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/joining.dart';
import 'package:store/src/repositories/rate_repository.dart';
import 'package:store/src/repositories/setting_repository.dart';
import 'package:store/src/tables/zakat.dart' show ZakatItemKind;

export 'package:store/src/tables/zakat.dart' show ZakatItemKind;

/// The countries whose threshold can be typed, each with its currency.
final Map<String, Currency> zakatCurrencies = {
  'FR': Currency.of('EUR'),
  'TN': Currency.of('TND'),
};

/// A threshold that the user typed.
final class TypedThreshold {
  const new({
    required this.country,
    required this.amount,
    required this.from,
    this.id,
    this.note,
  });

  /// Null until it is saved.
  final String? id;
  final String country;
  final Money amount;
  final Day from;

  /// Where the figure comes from.
  final String? note;

  /// Whether nothing of it changed since [before] was read.
  bool isStill(TypedThreshold before) => _all == before._all;

  Object get _all => (id, country, amount, from, note);
}

/// What the user typed that is in no account.
final class ZakatItem {
  const new({
    required this.label,
    required this.kind,
    required this.amount,
    required this.from,
    this.id,
    this.until,
  });

  /// Null until it is saved.
  final String? id;
  final String label;
  final ZakatItemKind kind;

  /// Above zero, also for what is owed.
  final Money amount;
  final Day from;

  /// The last day it counts.
  final Day? until;

  Money get _counted => kind == .owed ? -amount : amount;

  /// Whether nothing of it changed since it was [before].
  bool isStill(ZakatItem before) => _all == before._all;

  Object get _all => (id, label, kind, amount, from, until);

  bool countsOn(Day day) => from <= day && (until == null || day <= until!);
}

/// What one unit of a currency was worth in that of a record, on a day.
typedef ZakatRate = ({Currency from, Decimal value, Day day});

/// What was due on a day, as it was kept.
final class ZakatRecord {
  const new({
    required this.id,
    required this.startedOn,
    required this.dueOn,
    required this.threshold,
    required this.total,
    required this.due,
    this.rates = const [],
    this.paidId,
    this.paidOn,
  });

  final String id;
  final Day startedOn;
  final Day dueOn;
  final Money threshold;
  final Money total;
  final Money due;

  /// Those the [total] rests on. Empty: it is no estimate.
  final List<ZakatRate> rates;

  /// The entry that paid it. Null as well once that entry was deleted.
  final String? paidId;
  final Day? paidOn;
}

/// All that the page needs.
final class ZakatBook {
  const new({
    required this.accounts,
    required this.counted,
    required this.country,
    required this.rule,
    required this.typedStart,
    required this.thresholds,
    required this.items,
    required this.records,
    required this.zakat,
  });

  /// Every account, the archived ones last, and the identifiers of those that
  /// count.
  final List<Account> accounts;
  final Set<String> counted;

  /// Those that count and whose first balance nobody gave: it is taken as
  /// zero.
  List<Account> get withoutOpening => [
    for (final one in accounts)
      if (counted.contains(one.id) && !one.isOpeningKnown) one,
  ];

  /// Whose threshold applies. Null until the user says so.
  final String? country;
  final BelowRule rule;
  final Day? typedStart;

  /// Of both countries, the newest first.
  final List<TypedThreshold> thresholds;

  /// The newest first.
  final List<ZakatItem> items;
  final List<ZakatRecord> records;

  /// Null while no account counts, or no threshold of the [country] is typed.
  final Zakat? zakat;
}

/// Zakat on money (`ZAK-001`). Only what the user chose or typed is kept, and
/// the years they asked to keep.
final class ZakatRepository {
  const new(this._db);

  final StoreDatabase _db;

  $ZakatThresholdTableTable get _thresholds => _db.zakatThresholdTable;
  $ZakatItemTableTable get _items => _db.zakatItemTable;
  $ZakatRecordTableTable get _records => _db.zakatRecordTable;
  $TransactionTableTable get _entries => _db.transactionTable;

  /// What it is worked out from.
  Set<TableInfo<Table, Object?>> get readTables => {
    _thresholds, _items, _records, _entries, //
    _db.accountTable, _db.fxRateTable, _db.settingTable,
  };

  Stream<ZakatBook> watch(Day today) =>
      _db.watching(readTables, () => on(today));

  Future<ZakatBook> on(Day today) => _db.transaction(() async {
    final settings = SettingRepository(_db);
    final rows = await _accountRows();
    final country = await settings.read(SettingKey.zakatCountry);
    final typedStart = _dayIn(await settings.read(SettingKey.zakatStart));
    final rule = await settings.read(SettingKey.zakatRule) == _ends
        ? BelowRule.startAndEnd
        : BelowRule.startAgain;
    final thresholds = await _allThresholds();
    final items = await _allItems();
    final records = await _allRecords();
    final counted = [
      for (final row in rows)
        if (row.isZakatCounted) row,
    ];
    final applied = [
      for (final one in thresholds)
        if (one.country == country) (amount: one.amount, from: one.from),
    ];
    return ZakatBook(
      accounts: await AccountRepository(_db).watch().first,
      counted: {for (final row in counted) row.id},
      country: country,
      rule: rule,
      typedStart: typedStart,
      thresholds: thresholds,
      items: items,
      records: records,
      zakat: counted.isEmpty || applied.isEmpty
          ? null
          : await _workedOut(
              today,
              counted,
              applied,
              items: items,
              records: records,
              rule: rule,
              typedStart: typedStart,
              calendar: HijriCalendar.parse(
                await settings.read(SettingKey.hijriStarts) ?? '',
              ),
            ),
    );
  });

  /// The currencies that need a rate for it, and since when. Null when nothing
  /// is worked out.
  Future<({Set<Currency> currencies, Day since})?> needed(Day today) async {
    final book = await on(today);
    final zakat = book.zakat;
    if (zakat == null) return null;
    return (
      currencies: {
        zakat.threshold.currency,
        for (final one in book.items) one.amount.currency,
      },
      since: zakat.lookedFrom,
    );
  }

  Future<Zakat> _workedOut(
    Day today,
    List<AccountRow> counted,
    List<ZakatThreshold> thresholds, {
    required List<ZakatItem> items,
    required List<ZakatRecord> records,
    required BelowRule rule,
    required Day? typedStart,
    required HijriCalendar calendar,
  }) async {
    final moves = await _movesOf([for (final row in counted) row.id]);
    final kept = [
      for (final one in records) (startedOn: one.startedOn, dueOn: one.dueOn),
    ];
    final holdings = [
      for (final row in counted)
        ZakatHolding.account(
          row.id,
          opening: Money(row.openingBalanceMinor, Currency.of(row.currency)),
          since: row.isOpeningKnown ? row.openingDate : null,
          movements: moves[row.id] ?? const [],
          closedOn: switch (row.archivedAt) {
            final at? => _dayOf(at),
            null => null,
          },
        ),
      for (final one in items)
        ZakatHolding.item(
          one.id!,
          one._counted,
          from: one.from,
          until: one.until,
        ),
    ];
    final first = zakatFrom(
      today,
      holdings,
      typedStart: typedStart,
      kept: kept,
    );
    return zakatOn(
      today,
      holdings: holdings,
      thresholds: thresholds,
      rates: await _db.ratesBetween(first, today),
      calendar: calendar,
      rule: rule,
      typedStart: typedStart,
      kept: kept,
    );
  }

  /// Null as well for what an app of another version wrote.
  static Day? _dayIn(String? written) {
    if (written == null) return null;
    try {
      return Day.parse(written);
    } on FormatException {
      return null;
    }
  }

  static Day _dayOf(DateTime at) => switch (at.toLocal()) {
    DateTime(:final year, :final month, :final day) => Day(year, month, day),
  };

  Future<List<AccountRow>> _accountRows() => (_db.select(
    _db.accountTable,
  )..where((row) => row.deletedAt.isNull())).get();

  /// What moved on each account, by day, the oldest first. An amount in another
  /// currency than its account counts for nothing, as in its balance.
  Future<Map<String, List<DayTotal>>> _movesOf(List<String> ids) async {
    final account = _db.accountTable;
    final sum = _entries.amountMinor.sum(); // one currency: its account's
    final query =
        _db.selectOnly(_entries).join([
            innerJoin(account, account.id.equalsExp(_entries.accountId)),
          ])
          ..addColumns([_entries.accountId, _entries.date, account.currency])
          ..addColumns([sum])
          ..where(
            _entries.accountId.isIn(ids) &
                _entries.deletedAt.isNull() &
                _entries.currency.equalsExp(account.currency),
          )
          ..groupBy([_entries.accountId, _entries.date])
          ..orderBy([OrderingTerm.asc(_entries.date)]);
    final found = <String, List<DayTotal>>{};
    for (final row in await query.get()) {
      final id = row.read<String>(_entries.accountId)!;
      (found[id] ??= []).add(
        DayTotal(
          row.readWithConverter(_entries.date)!,
          Money(row.read(sum)!, Currency.of(row.read(account.currency)!)),
        ),
      );
    }
    return found;
  }

  Future<List<TypedThreshold>> _allThresholds() async => [
    for (final row
        in await (_db.select(_thresholds)
              ..where((row) => row.deletedAt.isNull())
              ..orderBy([(row) => OrderingTerm.desc(row.validFrom)]))
            .get())
      TypedThreshold(
        id: row.id,
        country: row.country,
        amount: Money(row.amountMinor, Currency.of(row.currency)),
        from: row.validFrom,
        note: row.note,
      ),
  ];

  Future<List<ZakatItem>> _allItems() async => [
    for (final row
        in await (_db.select(_items)
              ..where((row) => row.deletedAt.isNull())
              ..orderBy([
                (row) => OrderingTerm.desc(row.heldFrom),
                (row) => OrderingTerm.desc(row.createdAt),
                (row) => OrderingTerm.desc(row.id),
              ]))
            .get())
      ZakatItem(
        id: row.id,
        label: row.label,
        kind: row.kind,
        amount: Money(row.amountMinor, Currency.of(row.currency)),
        from: row.heldFrom,
        until: row.heldUntil,
      ),
  ];

  Future<List<ZakatRecord>> _allRecords() async {
    final query =
        _db.select(_records).join([
            leftOuterJoin(
              _entries,
              _entries.id.equalsExp(_records.paidTransactionId) &
                  _entries.deletedAt.isNull(),
            ),
          ])
          ..where(_records.deletedAt.isNull())
          ..orderBy([OrderingTerm.desc(_records.dueOn)]);
    return [
      for (final joined in await query.get())
        if (joined.readTable(_records) case final row)
          if (Currency.of(row.currency) case final currency)
            ZakatRecord(
              id: row.id,
              startedOn: row.startedOn,
              dueOn: row.dueOn,
              threshold: Money(row.thresholdMinor, currency),
              total: Money(row.totalMinor, currency),
              due: Money(row.dueMinor, currency),
              rates: _ratesIn(row.rates),
              paidId: joined.readTableOrNull(_entries)?.id,
              paidOn: joined.readTableOrNull(_entries)?.date,
            ),
    ];
  }

  /// Those of [ids] count from now on, for the days before too, and no other.
  Future<void> count(Set<String> ids, Change change) =>
      (_db.update(_db.accountTable)..where(
            (row) =>
                row.deletedAt.isNull() &
                row.isZakatCounted.equalsExp(row.id.isIn(ids)).not(),
          ))
          .write(
            AccountTableCompanion.custom(
              isZakatCounted: _db.accountTable.isZakatCounted.not(),
              updatedAt: Variable(change.at.millisecondsSinceEpoch),
            ),
          );

  /// The account [id] counts from now on, or not. The others stay as they are.
  Future<void> countOne(String id, Change change, {required bool isOn}) =>
      (_db.update(
        _db.accountTable,
      )..where((row) => row.deletedAt.isNull() & row.id.equals(id))).write(
        AccountTableCompanion(
          isZakatCounted: Value(isOn),
          updatedAt: Value(change.at),
        ),
      );

  /// What `zakat.rule` holds when only the start and the end count.
  static const _ends = 'start_and_end';

  Future<void> chooseCountry(String country, {required DateTime now}) {
    if (!zakatCurrencies.containsKey(country)) {
      throw ArgumentError.value(country, 'country');
    }
    return SettingRepository(_db)
        .write(SettingKey.zakatCountry, country, now: now);
  }

  Future<void> chooseRule(BelowRule rule, {required DateTime now}) =>
      SettingRepository(_db).writeAll({
        SettingKey.zakatRule: rule == .startAndEnd ? _ends : null,
      }, now: now);

  /// The day the year starts, as the user knows it. Null: as it is found.
  Future<void> startOn(Day? day, {required DateTime now}) =>
      SettingRepository(_db)
          .writeAll({SettingKey.zakatStart: day?.toString()}, now: now);

  /// Keeps a threshold. One of the same country and of the same day gives it
  /// its place. While the chosen country has none, it also says which one
  /// applies.
  Future<void> saveThreshold(TypedThreshold typed, Change change) =>
      _db.transaction(() async {
        final amount = typed.amount;
        if (zakatCurrencies[typed.country] != amount.currency ||
            !_isAmount(amount)) {
          throw ArgumentError.value(amount, 'amount');
        }
        await (_db.update(_thresholds)..where(
              (row) =>
                  row.deletedAt.isNull() &
                  row.country.equals(typed.country) &
                  row.validFrom.equalsValue(typed.from) &
                  row.id.equals(typed.id ?? '').not(),
            ))
            .write(
              ZakatThresholdTableCompanion(
                deletedAt: Value(change.at),
                updatedAt: Value(change.at),
              ),
            );
        final values = ZakatThresholdTableCompanion(
          country: Value(typed.country),
          currency: Value(amount.currency.code),
          amountMinor: Value(amount.minor),
          validFrom: Value(typed.from),
          note: Value(_words(typed.note)),
          updatedAt: Value(change.at),
        );
        if (typed.id case final id?) {
          await (_db.update(
            _thresholds,
          )..where((row) => row.id.equals(id))).write(values);
        } else {
          await _db
              .into(_thresholds)
              .insert(
                values.copyWith(
                  id: Value(change.newId()),
                  householdId: Value(await _db.household()),
                  createdAt: Value(change.at),
                ),
              );
        }
        final settings = SettingRepository(_db);
        final country = await settings.read(SettingKey.zakatCountry);
        final typedOnes = await _allThresholds();
        if (!typedOnes.any((one) => one.country == country)) {
          await chooseCountry(typed.country, now: change.at);
        }
      });

  /// Keeps an item, or corrects it for all its days.
  Future<void> saveItem(ZakatItem item, Change change) =>
      _db.transaction(() async {
        final (:label, :until) = (label: _words(item.label), until: item.until);
        if (label == null ||
            !_isAmount(item.amount) ||
            until != null && until < item.from) {
          throw ArgumentError.value(item.amount, 'item');
        }
        final values = ZakatItemTableCompanion(
          label: Value(label),
          kind: Value(item.kind),
          currency: Value(item.amount.currency.code),
          amountMinor: Value(item.amount.minor),
          heldFrom: Value(item.from),
          heldUntil: Value(until),
          updatedAt: Value(change.at),
        );
        if (item.id case final id?) {
          await (_db.update(
            _items,
          )..where((row) => row.id.equals(id))).write(values);
          return;
        }
        await _db
            .into(_items)
            .insert(
              values.copyWith(
                id: Value(change.newId()),
                householdId: Value(await _db.household()),
                createdAt: Value(change.at),
              ),
            );
      });

  /// The item [id] is worth [amount] from the day [from] on. The days before
  /// keep what it was worth. On its first day or before, there are none: it is
  /// corrected.
  Future<void> changeItem(
    String id,
    Money amount, {
    required Day from,
    required Change change,
  }) => _db.transaction(() async {
    final before = (await _allItems()).firstWhere((one) => one.id == id);
    final until = before.until;
    if (until != null && from > until) {
      throw ArgumentError.value(from, 'from', 'after its last day');
    }
    ZakatItem as({String? id, Money? amount, Day? from, Day? until}) =>
        ZakatItem(
          id: id,
          label: before.label,
          kind: before.kind,
          amount: amount ?? before.amount,
          from: from ?? before.from,
          until: until,
        );
    if (from <= before.from) {
      return await saveItem(
        as(id: id, amount: amount, from: from, until: until), //
        change,
      );
    }
    await saveItem(as(id: id, until: from.addDays(-1)), change);
    await saveItem(as(amount: amount, from: from, until: until), change);
  });

  /// Keeps a [year] that is complete, with the entry that paid it. Its last day
  /// is over: until then its sum can still change.
  Future<void> keep(ZakatYear year, Change change, {String? paidId}) async {
    final (total, due) = (year.total, year.due);
    if (total == null || due == null) {
      throw ArgumentError.value(year.missing, 'year', 'its sum is not known');
    }
    if (change.today <= year.dueOn) {
      throw ArgumentError.value(year.dueOn, 'year', 'its last day is not over');
    }
    await _db
        .into(_records)
        .insert(
          ZakatRecordTableCompanion.insert(
            id: change.newId(),
            householdId: await _db.household(),
            createdAt: change.at,
            updatedAt: change.at,
            startedOn: year.startedOn,
            dueOn: year.dueOn,
            currency: total.currency.code,
            thresholdMinor: year.threshold.minor,
            totalMinor: total.minor,
            dueMinor: due.minor,
            rates: Value(_written(year.rates)),
            paidTransactionId: Value(paidId),
          ),
        );
  }

  /// Says which entry paid the record [id], or that none did.
  Future<void> payWith(String id, String? entryId, Change change) =>
      _db.transaction(() async {
        // What is lent is not given.
        if (entryId != null && await _db.isOfLoan(entryId)) {
          throw ArgumentError.value(entryId, 'entryId', 'a loan');
        }
        await (_db.update(_records)..where((row) => row.id.equals(id))).write(
          ZakatRecordTableCompanion(
            paidTransactionId: Value(entryId),
            updatedAt: Value(change.at),
          ),
        );
      });

  Future<void> deleteThreshold(
    String id,
    Change change, {
    bool isBack = false,
  }) => _delete(_thresholds, id, change, isBack: isBack);

  Future<void> deleteItem(String id, Change change, {bool isBack = false}) =>
      _delete(_items, id, change, isBack: isBack);

  Future<void> deleteRecord(String id, Change change, {bool isBack = false}) =>
      _delete(_records, id, change, isBack: isBack);

  /// Deletes the row [id], or brings it back.
  Future<void> _delete(
    TableInfo<Table, Object?> table,
    String id,
    Change change, {
    required bool isBack,
  }) => _db.customUpdate(
    'UPDATE "${table.actualTableName}" SET deleted_at = ?1, updated_at = ?2 '
    'WHERE id = ?3',
    variables: [
      Variable(isBack ? null : change.at.millisecondsSinceEpoch),
      Variable(change.at.millisecondsSinceEpoch),
      Variable(id),
    ],
    updates: {table},
    updateKind: UpdateKind.update,
  );

  static String? _written(Map<String, AppliedRate> rates) => rates.isEmpty
      ? null
      : [
          for (final MapEntry(:key, :value) in rates.entries)
            '$key ${value.value} ${value.day}',
        ].join('\n');

  static List<ZakatRate> _ratesIn(String? written) => [
    for (final line in written?.split('\n') ?? const <String>[])
      if (line.split(' ') case [final code, final value, final day])
        (
          from: Currency.of(code),
          value: Decimal.parse(value),
          day: Day.parse(day),
        ),
  ];

  static bool _isAmount(Money amount) =>
      amount.minor > 0 && amount.minor <= largestAmount;

  static String? _words(String? typed) => switch (typed?.trim()) {
    '' || null => null,
    final words => words,
  };
}
