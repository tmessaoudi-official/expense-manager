import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/rate_repository.dart';

/// An entry that cannot be saved. The forms find out before; this is the last
/// guard, for every way in.
final class EntryRefused implements Exception {
  const new(this.problems);

  final Set<EntryProblem> problems;

  @override
  String toString() =>
      'EntryRefused: ${problems.map((problem) => problem.name).join(', ')}';
}

/// The transactions (`LED-002`, `LED-004`, `LED-005`, `LED-008`). A transfer is
/// two rows and one [Entry]; its identifier is the one of the row that left.
final class EntryRepository {
  const new(this._db);

  final StoreDatabase _db;

  $TransactionTableTable get _rows => _db.transactionTable;
  $TransactionSplitTableTable get _splits => _db.transactionSplitTable;

  /// The [limit] latest entries, newest first. With an [accountId], those that
  /// touch it.
  Stream<List<Entry>> watchLatest({required int limit, String? accountId}) =>
      _db.watching(_read, () async {
        final household = await _db.householdOrNull();
        if (household == null) return const [];
        final query = _db.select(_rows)
          ..where((row) => row.deletedAt.isNull())
          // One of the two conditions, so that its index gives the order.
          ..where(
            (row) => accountId == null
                // The leg that arrived is shown with the one that left.
                ? row.householdId.equals(household) &
                      (row.transferPeerId.isNull() |
                          row.amountMinor.isSmallerThanValue(0))
                : row.accountId.equals(accountId),
          )
          ..orderBy([
            (row) => OrderingTerm.desc(row.date),
            (row) => OrderingTerm.desc(row.createdAt),
            (row) => OrderingTerm.desc(row.id),
          ])
          ..limit(limit);
        return await _entries(await query.get());
      });

  Set<TableInfo<Table, Object?>> get _read => {
    _rows,
    _splits,
    _db.tagTable,
    _db.transactionTagTable,
    _db.payeeTable,
    _db.conversionTable,
    _db.fxRateTable,
  };

  /// The transfers between two currencies and the purchases in another one,
  /// newest first (`CUR-005`).
  Stream<List<Entry>> watchConversions({int limit = 200}) =>
      _db.watching(_read, () async {
        final out = _db.conversionTable;
        final legs = _db.selectOnly(out)
          ..addColumns([out.legOutId])
          ..where(out.deletedAt.isNull());
        final query = _db.select(_rows)
          ..where((row) => row.deletedAt.isNull())
          ..where(
            (row) =>
                row.fxStatus.equalsValue(FxStatus.none).not() |
                row.id.isInQuery(legs),
          )
          ..orderBy([
            (row) => OrderingTerm.desc(row.date),
            (row) => OrderingTerm.desc(row.createdAt),
          ])
          ..limit(limit);
        return await _entries(await query.get());
      });

  /// Null when there is no such entry or it was deleted.
  Future<Entry?> read(String id) => _db.transaction(() async {
    final row = await _live(id);
    return row == null ? null : (await _entries([row])).single;
  });

  /// The one way in: typed, imported, scanned or captured, every entry is
  /// written here, and all of [entries] or none. Returns their identifiers.
  Future<List<String>> save(List<Entry> entries, Change change) =>
      _db.transaction(() async {
        final writer = _Writer(_db, change, await _db.household());
        await writer.prepare();
        final ids = [
          for (final entry in entries)
            switch (entry) {
              Payment() => await writer.payment(entry),
              Transfer() => await writer.transfer(entry),
            },
        ];
        await writer.finish();
        return ids;
      });

  /// Hides the entry from every figure. A transfer goes with both its rows, and
  /// a purchase with its fees (docs/spec/02-data-model.md §1.2).
  Future<void> delete(String id, Change change) => _db.transaction(() async {
    final row = await _live(id);
    if (row == null) return;
    await _mark(row, was: null, becomes: change.at, at: change.at);
  });

  /// Undoes a [delete], and only what it hid.
  Future<void> bringBack(String id, Change change) => _db.transaction(() async {
    final query = _db.select(_rows)..where((row) => row.id.equals(id));
    final row = await query.getSingleOrNull();
    if (row?.deletedAt == null) return;
    await _mark(row!, was: row.deletedAt, becomes: null, at: change.at);
  });

  /// Brings what rests on a rate up to date once new ones came in: an estimate
  /// follows the rate of its day, a purchase that waited gets its amount, and
  /// a conversion its yardstick. What is realised never moves.
  Future<void> settle(Change change) => _db.transaction(() async {
    if (await _db.householdOrNull() == null) return;
    await _Settling(_db, change).run();
  });

  Future<void> _mark(
    TransactionRow row, {
    required DateTime? was,
    required DateTime? becomes,
    required DateTime at,
  }) async {
    final legs = [row.id, ?row.transferPeerId];
    await (_db.update(_db.conversionTable)..where(
          (other) =>
              other.legOutId.isIn(legs) &
              other.deletedAt.equalsNullable(was?.millisecondsSinceEpoch),
        ))
        .write(
          ConversionTableCompanion(
            deletedAt: Value(becomes),
            updatedAt: Value(at),
          ),
        );
    await (_db.update(_rows)..where(
          (other) =>
              (other.id.isIn(legs) | other.feeOfId.isIn(legs)) &
              other.deletedAt.equalsNullable(was?.millisecondsSinceEpoch),
        ))
        .write(
          TransactionTableCompanion(
            deletedAt: Value(becomes),
            updatedAt: Value(at),
          ),
        );
  }

  Future<TransactionRow?> _live(String id) =>
      (_db.select(_rows)
            ..where((row) => row.id.equals(id) & row.deletedAt.isNull()))
          .getSingleOrNull();

  Future<List<Entry>> _entries(List<TransactionRow> rows) async {
    final ids = [for (final row in rows) row.id];
    final peers = {
      for (final row in await _in(
        [for (final row in rows) ?row.transferPeerId],
        (some) => (_db.select(
          _rows,
        )..where((row) => row.id.isIn(some) & row.deletedAt.isNull())).get(),
      ))
        row.id: row,
    };
    final splits = <String, List<TransactionSplitRow>>{};
    for (final row in await _in(
      ids,
      (some) =>
          (_db.select(_splits)
                ..where(
                  (row) =>
                      row.transactionId.isIn(some) & row.deletedAt.isNull(),
                )
                ..orderBy([(row) => OrderingTerm(expression: row.sortOrder)]))
              .get(),
    )) {
      splits.putIfAbsent(row.transactionId, () => []).add(row);
    }
    final payees = {
      for (final row in await _in(
        {for (final row in rows) ?row.payeeId}.toList(),
        (some) => (_db.select(
          _db.payeeTable,
        )..where((row) => row.id.isIn(some))).get(),
      ))
        row.id: row.displayName,
    };
    final tags = await _tagsOf(ids);
    final fees = await _feesOf([...ids, ...peers.keys]);
    final conversions = {
      for (final row in await _in(
        [...ids, ...peers.keys],
        (some) =>
            (_db.select(_db.conversionTable)..where(
                  (row) => row.legOutId.isIn(some) & row.deletedAt.isNull(),
                ))
                .get(),
      ))
        row.legOutId: row,
    };
    final rates = {
      for (final row in await _in(
        {
          for (final row in rows) ?row.referenceRateId,
          for (final row in conversions.values) ?row.referenceRateId,
        }.toList(),
        (some) => (_db.select(
          _db.fxRateTable,
        )..where((row) => row.id.isIn(some))).get(),
      ))
        row.id: _db.rateOf(row),
    };
    return [
      for (final row in rows)
        if (row.transferPeerId case final peer?)
          _transfer(row, peers[peer]!, tags, fees, conversions, rates)
        else
          _payment(
            row,
            splits[row.id] ?? const [],
            payees,
            tags,
            fees[row.id] ?? const [],
            rates[row.referenceRateId],
          ),
    ];
  }

  Future<Map<String, List<Fee>>> _feesOf(List<String> ids) async {
    final found = <String, List<Fee>>{};
    for (final row in await _in(
      ids,
      (some) =>
          (_db.select(_rows)
                ..where(
                  (row) => row.feeOfId.isIn(some) & row.deletedAt.isNull(),
                )
                ..orderBy([(row) => OrderingTerm(expression: row.createdAt)]))
              .get(),
    )) {
      found
          .putIfAbsent(row.feeOfId!, () => [])
          .add(
            Fee(
              id: row.id,
              accountId: row.accountId,
              amount: -Money(row.amountMinor, Currency.of(row.currency)),
            ),
          );
    }
    return found;
  }

  Future<Map<String, Set<String>>> _tagsOf(List<String> ids) async {
    final (links, names) = (_db.transactionTagTable, _db.tagTable);
    final found = <String, Set<String>>{};
    for (final row in await _in(
      ids,
      (some) =>
          (_db.select(links).join([
                  innerJoin(names, names.id.equalsExp(links.tagId)),
                ])
                ..where(
                  links.transactionId.isIn(some) & links.deletedAt.isNull(),
                )
                ..orderBy([OrderingTerm(expression: names.name)]))
              .get(),
    )) {
      found
          .putIfAbsent(row.readTable(links).transactionId, () => {})
          .add(row.readTable(names).name);
    }
    return found;
  }

  /// SQLite takes a limited number of values in one statement.
  Future<List<T>> _in<T>(
    List<String> ids,
    Future<List<T>> Function(List<String> some) read,
  ) async => [
    for (var i = 0; i < ids.length; i += _most)
      ...await read(ids.skip(i).take(_most).toList()),
  ];

  static const _most = 900;

  Payment _payment(
    TransactionRow row,
    List<TransactionSplitRow> splits,
    Map<String, String> payees,
    Map<String, Set<String>> tags,
    List<Fee> fees,
    FxRate? reference,
  ) {
    final currency = Currency.of(row.currency);
    return Payment(
      id: row.id,
      accountId: row.accountId,
      day: row.date,
      amount: Money(row.amountMinor, currency),
      splits: [
        for (final split in splits)
          Split(
            amount: Money(split.amountMinor, currency),
            categoryId: split.categoryId,
            memo: split.memo,
            source: split.categorySource,
          ),
      ],
      payee: payees[row.payeeId],
      rawText: row.descriptionRaw,
      note: row.note,
      tags: tags[row.id] ?? const {},
      occurredAt: row.occurredAt,
      status: row.status,
      source: row.source,
      fees: fees,
      feeOfId: row.feeOfId,
      country: row.jurisdictionOverride,
      foreign: row.originalCurrency == null
          ? null
          : ForeignAmount(
              original: Money(
                row.originalAmountMinor!,
                Currency.of(row.originalCurrency!),
              ),
              status: row.fxStatus,
              source: row.fxSource,
              rate: row.fxRate == null ? null : Decimal.parse(row.fxRate!),
              rateDay: row.fxRateDate,
              reference: reference,
            ),
    );
  }

  Transfer _transfer(
    TransactionRow row,
    TransactionRow peer,
    Map<String, Set<String>> tags,
    Map<String, List<Fee>> fees,
    Map<String, ConversionRow> conversions,
    Map<String, FxRate> rates,
  ) {
    final (left, arrived) = row.amountMinor < 0 ? (row, peer) : (peer, row);
    final conversion = conversions[left.id];
    return Transfer(
      id: left.id,
      fromId: left.accountId,
      toId: arrived.accountId,
      day: left.date,
      arrivalDay: arrived.date == left.date ? null : arrived.date,
      sent: -Money(left.amountMinor, Currency.of(left.currency)),
      received: Money(arrived.amountMinor, Currency.of(arrived.currency)),
      note: left.note,
      tags: tags[row.id] ?? const {},
      source: left.source,
      fees: fees[left.id] ?? const [],
      method: conversion?.methodLabel,
      reference: rates[conversion?.referenceRateId],
    );
  }
}

/// Writes the entries of one change. The names already known are read once, so
/// that a file of thousands of rows stays fast.
final class _Writer {
  new(this._db, this._change, this._household);

  final StoreDatabase _db;
  final Change _change;
  final String _household;

  late final Map<String, AccountRow> _accounts;
  late final Set<String> _categories;
  late final String _feeCategory;
  final _rates = <Day, List<FxRate>>{};
  late final Map<String, String> _payees;
  late final Map<String, String> _tags;

  // New rows are sent together at the end: one trip to the database instead of
  // one for each row.
  final _newRows = <Insertable<TransactionRow>>[];
  final _newSplits = <Insertable<TransactionSplitRow>>[];
  final _newTags = <Insertable<TransactionTagRow>>[];
  final _newConversions = <Insertable<ConversionRow>>[];

  Future<void> finish() => _db.batch((batch) {
    batch
      ..insertAll(_db.transactionTable, _newRows)
      ..insertAll(_db.transactionSplitTable, _newSplits)
      ..insertAll(_db.transactionTagTable, _newTags)
      ..insertAll(_db.conversionTable, _newConversions);
  });

  Future<void> prepare() async {
    _accounts = {
      for (final row in await _db.select(_db.accountTable).get()) row.id: row,
    };
    final categories = _db.select(_db.categoryTable)
      ..where((row) => row.deletedAt.isNull());
    final shown = await categories.get();
    _categories = {for (final row in shown) row.id};
    _feeCategory = shown
        .singleWhere((row) => row.systemKey == SystemCategory.fxAndFees)
        .id;
    final payees = _db.select(_db.payeeTable)
      ..where((row) => row.deletedAt.isNull());
    _payees = {
      for (final row in await payees.get()) foldName(row.displayName): row.id,
    };
    final tags = _db.select(_db.tagTable)
      ..where((row) => row.deletedAt.isNull());
    _tags = {for (final row in await tags.get()) foldName(row.name): row.id};
  }

  Future<String> payment(Payment entry) async {
    _check(entry);
    _money(entry.accountId, entry.amount);
    if (entry.splits.any(
      (split) =>
          split.categoryId != null && !_categories.contains(split.categoryId),
    )) {
      throw const EntryRefused({EntryProblem.unknownCategory});
    }
    final foreign = entry.foreign;
    final yardstick = foreign == null
        ? null
        : await _yardstick(
            foreign.original.currency,
            entry.amount.currency,
            entry.day,
          );
    final values = _shared(entry).copyWith(
      accountId: Value(entry.accountId),
      date: Value(entry.day),
      occurredAt: Value(entry.occurredAt),
      amountMinor: Value(entry.amount.minor),
      currency: Value(entry.amount.currency.code),
      payeeId: Value(await _payee(entry.payee)),
      descriptionRaw: Value(entry.rawText),
      status: Value(entry.status),
      jurisdictionOverride: Value(_elsewhere(entry)),
      originalAmountMinor: Value(foreign?.original.minor),
      originalCurrency: Value(foreign?.original.currency.code),
      fxStatus: Value(foreign?.status ?? FxStatus.none),
      fxSource: Value(foreign?.source),
      fxRate: Value(foreign?.rate?.toString()),
      fxRateDate: Value(foreign?.rateDay),
      referenceRateId: Value(yardstick),
    );
    final id = entry.id ?? _change.newId();
    if (entry.id == null) {
      _insert(id, entry, values);
    } else {
      final before = await _existing(id, isTransfer: false);
      await _update(before, values);
    }
    await _writeSplits(id, entry.splits, isNew: entry.id == null);
    await _writeTags(id, entry.tags, isNew: entry.id == null);
    await _writeFees(id, entry, [if (entry.id != null) id]);
    return id;
  }

  Future<String> transfer(Transfer entry) async {
    _check(entry);
    _money(entry.fromId, entry.sent);
    _money(entry.toId, entry.received);
    final TransactionRow? leftRow;
    final TransactionRow? arrivedRow;
    if (entry.id case final id?) {
      final row = await _existing(id, isTransfer: true);
      final peer = await _existing(row.transferPeerId!, isTransfer: true);
      final (out, into) = row.amountMinor < 0 ? (row, peer) : (peer, row);
      // Turned round: each row stays with its account, and so does what its
      // bank said about it.
      final isTurned =
          out.accountId == entry.toId || into.accountId == entry.fromId;
      (leftRow, arrivedRow) = isTurned ? (into, out) : (out, into);
    } else {
      (leftRow, arrivedRow) = (null, null);
    }
    final left = leftRow?.id ?? _change.newId();
    final arrived = arrivedRow?.id ?? _change.newId();
    for (final (id, before, peer, account, day, amount) in [
      (left, leftRow, arrived, entry.fromId, entry.day, -entry.sent),
      (
        arrived,
        arrivedRow,
        left,
        entry.toId,
        entry.arrivalDay ?? entry.day,
        entry.received,
      ),
    ]) {
      final values = _shared(entry).copyWith(
        accountId: Value(account),
        date: Value(day),
        amountMinor: Value(amount.minor),
        currency: Value(amount.currency.code),
        transferPeerId: Value(peer),
      );
      if (before == null) {
        _insert(
          id,
          entry,
          values.copyWith(status: const Value(EntryStatus.pending)),
        );
      } else {
        await _update(before, values);
      }
      await _writeTags(id, entry.tags, isNew: before == null);
    }
    final legs = [
      if (leftRow != null) ...[left, arrived],
    ];
    await _writeConversion(left, arrived, entry, legs);
    await _writeFees(left, entry, legs);
    return left;
  }

  Future<String?> _yardstick(Currency from, Currency to, Day day) async {
    final found = await _db.yardstick(
      from: from,
      to: to,
      day: day,
      rates: _rates[day] ??= await _db.ratesOn(day),
      change: _change,
    );
    return found?.id;
  }

  /// One row for a transfer between two currencies and none otherwise
  /// (invariant 3). [before] are the rows of a transfer that was there.
  Future<void> _writeConversion(
    String left,
    String arrived,
    Transfer entry,
    List<String> before,
  ) async {
    final table = _db.conversionTable;
    final query = _db.select(table)
      ..where((row) => row.legOutId.isIn(before) & row.deletedAt.isNull());
    final row = before.isEmpty ? null : await query.getSingleOrNull();
    final (from, to) = (entry.sent.currency, entry.received.currency);
    if (from.code == to.code) {
      if (row != null) {
        await (_db.update(
          table,
        )..where((other) => other.id.equals(row.id))).write(
          ConversionTableCompanion(
            deletedAt: Value(_change.at),
            updatedAt: Value(_change.at),
          ),
        );
      }
      return;
    }
    final values = ConversionTableCompanion(
      legOutId: Value(left),
      legInId: Value(arrived),
      realisedRate: Value(
        '${realisedRate(from: entry.sent, to: entry.received)}',
      ),
      referenceRateId: Value(await _yardstick(from, to, entry.day)),
      methodLabel: Value(_text(entry.method)),
      updatedAt: Value(_change.at),
    );
    if (row != null) {
      await (_db.update(
        table,
      )..where((other) => other.id.equals(row.id))).write(values);
    } else {
      _newConversions.add(
        values.copyWith(
          id: Value(_change.newId()),
          householdId: Value(_household),
          createdAt: Value(_change.at),
        ),
      );
    }
  }

  /// Each fee is a transaction of its own, in the category of the app for them.
  /// [before] are the rows the fees that are there may belong to.
  Future<void> _writeFees(
    String parent,
    Entry entry,
    List<String> before,
  ) async {
    final table = _db.transactionTable;
    final query = _db.select(table)
      ..where((row) => row.feeOfId.isIn(before) & row.deletedAt.isNull());
    final known = {
      if (before.isNotEmpty)
        for (final row in await query.get()) row.id: row,
    };
    for (final fee in entry.fees) {
      _money(fee.accountId, fee.amount);
      final row = known.remove(fee.id);
      final amount = -fee.amount;
      final values = TransactionTableCompanion(
        accountId: Value(fee.accountId),
        date: Value(entry.day),
        amountMinor: Value(amount.minor),
        currency: Value(amount.currency.code),
        feeOfId: Value(parent),
        updatedAt: Value(_change.at),
      );
      final id = row?.id ?? _change.newId();
      if (row == null) {
        _insert(
          id,
          entry,
          values.copyWith(status: const Value(EntryStatus.pending)),
        );
      } else {
        await _update(row, values);
      }
      await _writeSplits(id, [
        Split(
          amount: amount,
          categoryId: _feeCategory,
          source: CategorySource.user,
        ),
      ], isNew: row == null);
    }
    for (final row in known.values) {
      await (_db.update(
        table,
      )..where((other) => other.id.equals(row.id))).write(
        TransactionTableCompanion(
          deletedAt: Value(_change.at),
          updatedAt: Value(_change.at),
        ),
      );
    }
  }

  void _check(Entry entry) {
    final problems = entry.problems;
    if (problems.isNotEmpty) throw EntryRefused(problems);
  }

  /// An amount is always in the currency of its account (invariant 2).
  void _money(String accountId, Money amount) {
    final account = _accounts[accountId];
    if (account == null) {
      throw ArgumentError.value(accountId, 'account', 'no such account');
    }
    if (account.currency != amount.currency.code) {
      throw const EntryRefused({EntryProblem.mixedCurrencies});
    }
  }

  /// The country of a purchase when it is not the one of its account, so that
  /// the others follow an account whose country is corrected.
  String? _elsewhere(Payment entry) {
    final country = entry.country;
    if (country == null) return null;
    if (!_countryCode.hasMatch(country)) {
      throw ArgumentError.value(country, 'country', 'two capital letters');
    }
    return country == _accounts[entry.accountId]!.jurisdiction ? null : country;
  }

  static final _countryCode = RegExp(r'^[A-Z]{2}$');

  TransactionTableCompanion _shared(Entry entry) => TransactionTableCompanion(
    note: Value(_text(entry.note)),
    updatedAt: Value(_change.at),
  );

  Future<TransactionRow> _existing(
    String id, {
    required bool isTransfer,
  }) async {
    final query = _db.select(_db.transactionTable)
      ..where((row) => row.id.equals(id) & row.deletedAt.isNull());
    final row = await query.getSingleOrNull();
    if (row == null || (row.transferPeerId != null) != isTransfer) {
      throw ArgumentError.value(id, 'id', 'no such entry to change');
    }
    return row;
  }

  void _insert(String id, Entry entry, TransactionTableCompanion values) =>
      _newRows.add(
        values.copyWith(
          id: Value(id),
          householdId: Value(_household),
          createdAt: Value(_change.at),
          fxStatus: values.fxStatus.present
              ? values.fxStatus
              : const Value(FxStatus.none),
          source: Value(entry.source),
          isHistory: Value(isHistory(entry.day, recordedOn: _change.today)),
          isReimbursable: const Value(false),
        ),
      );

  Future<void> _update(
    TransactionRow before,
    TransactionTableCompanion values,
  ) {
    // What a bank said about a row is worth nothing on another account.
    final moved = before.accountId != values.accountId.value;
    return (_db.update(
      _db.transactionTable,
    )..where((row) => row.id.equals(before.id))).write(
      moved
          ? values.copyWith(
              status: const Value(EntryStatus.pending),
              bookedOn: const Value(null),
              importHash: const Value(null),
              externalRef: const Value(null),
              balanceAfterMinor: const Value(null),
            )
          : values,
    );
  }

  /// Keeps the rows that are there, in order, so that a part keeps its
  /// identifier when only its amount changes.
  Future<void> _writeSplits(
    String transaction,
    List<Split> splits, {
    required bool isNew,
  }) async {
    final table = _db.transactionSplitTable;
    final query = _db.select(table)
      ..where(
        (row) => row.transactionId.equals(transaction) & row.deletedAt.isNull(),
      )
      ..orderBy([(row) => OrderingTerm(expression: row.sortOrder)]);
    final before = isNew ? const <TransactionSplitRow>[] : await query.get();
    for (final (index, split) in splits.indexed) {
      final values = TransactionSplitTableCompanion(
        categoryId: Value(split.categoryId),
        amountMinor: Value(split.amount.minor),
        memo: Value(_text(split.memo)),
        categorySource: Value(
          split.categoryId == null ? CategorySource.none : split.source,
        ),
        sortOrder: Value(index),
        updatedAt: Value(_change.at),
      );
      if (index < before.length) {
        final row = before[index];
        final isSame =
            row.categoryId == split.categoryId &&
            row.categorySource == values.categorySource.value;
        await (_db.update(
          table,
        )..where((other) => other.id.equals(row.id))).write(
          // How sure the app was, and the user's word, were about another one.
          isSame
              ? values
              : values.copyWith(
                  confidenceBp: const Value(null),
                  confirmedAt: const Value(null),
                ),
        );
      } else {
        _newSplits.add(
          values.copyWith(
            id: Value(_change.newId()),
            householdId: Value(_household),
            createdAt: Value(_change.at),
            transactionId: Value(transaction),
          ),
        );
      }
    }
    for (final row in before.skip(splits.length)) {
      await (_db.update(
        table,
      )..where((other) => other.id.equals(row.id))).write(
        TransactionSplitTableCompanion(
          deletedAt: Value(_change.at),
          updatedAt: Value(_change.at),
        ),
      );
    }
  }

  Future<void> _writeTags(
    String transaction,
    Set<String> names, {
    required bool isNew,
  }) async {
    final table = _db.transactionTagTable;
    final wanted = {
      for (final name in names)
        if (name.trim().isNotEmpty) await _tag(name.trim()),
    };
    final query = _db.select(table)
      ..where((row) => row.transactionId.equals(transaction));
    final before = {
      if (!isNew)
        for (final row in await query.get()) row.tagId: row,
    };
    for (final tag in {...wanted, ...before.keys}) {
      final row = before[tag];
      final isWanted = wanted.contains(tag);
      if (row == null) {
        _newTags.add(
          TransactionTagRow(
            id: _change.newId(),
            householdId: _household,
            createdAt: _change.at,
            updatedAt: _change.at,
            transactionId: transaction,
            tagId: tag,
          ),
        );
      } else if ((row.deletedAt == null) != isWanted) {
        await (_db.update(
          table,
        )..where((other) => other.id.equals(row.id))).write(
          TransactionTagTableCompanion(
            deletedAt: Value(isWanted ? null : _change.at),
            updatedAt: Value(_change.at),
          ),
        );
      }
    }
  }

  Future<String> _tag(String name) async {
    if (_tags[foldName(name)] case final known?) return known;
    final id = _change.newId();
    await _db
        .into(_db.tagTable)
        .insert(
          TagRow(
            id: id,
            householdId: _household,
            createdAt: _change.at,
            updatedAt: _change.at,
            name: name,
          ),
        );
    return _tags[foldName(name)] = id;
  }

  Future<String?> _payee(String? name) async {
    final clean = _text(name);
    if (clean == null) return null;
    if (_payees[foldName(clean)] case final known?) return known;
    final id = _change.newId();
    await _db
        .into(_db.payeeTable)
        .insert(
          PayeeRow(
            id: id,
            householdId: _household,
            createdAt: _change.at,
            updatedAt: _change.at,
            displayName: clean,
          ),
        );
    return _payees[foldName(clean)] = id;
  }

  String? _text(String? text) =>
      text == null || text.trim().isEmpty ? null : text.trim();
}

/// See [EntryRepository.settle].
final class _Settling {
  new(this._db, this._change);

  final StoreDatabase _db;
  final Change _change;
  final _rates = <Day, List<FxRate>>{};

  /// A table can come out late. Past that, a day without one stays so.
  static const _lateness = 30;

  Future<void> run() async {
    final since = _change.today.addDays(-_lateness);
    const waiting =
        '(x.reference_rate_id IS NULL OR (t.date >= ?1 AND t.date > '
        '(SELECT published_date FROM fx_rate WHERE id = x.reference_rate_id)))';
    final purchases = await _db
        .customSelect(
          'SELECT t.* FROM "transaction" t JOIN "transaction" x ON x.id = t.id '
          "WHERE t.deleted_at IS NULL AND t.fx_status <> 'none' "
          'AND $waiting',
          variables: [Variable('$since')],
        )
        .asyncMap(_db.transactionTable.mapFromRow)
        .get();
    for (final row in purchases) {
      await _purchase(row);
    }
    final conversions = await _db
        .customSelect(
          'SELECT x.id, t.date, t.currency AS sent, i.currency AS arrived '
          'FROM conversion x JOIN "transaction" t ON t.id = x.leg_out_id '
          'JOIN "transaction" i ON i.id = x.leg_in_id '
          'WHERE x.deleted_at IS NULL AND $waiting',
          variables: [Variable('$since')],
        )
        .get();
    for (final row in conversions) {
      final found = await _yardstick(
        row.read<String>('sent'),
        row.read<String>('arrived'),
        Day.parse(row.read<String>('date')),
      );
      if (found == null) continue;
      final id = row.read<String>('id');
      await (_db.update(
        _db.conversionTable,
      )..where((other) => other.id.equals(id))).write(
        ConversionTableCompanion(
          referenceRateId: Value(found.id),
          updatedAt: Value(_change.at),
        ),
      );
    }
  }

  Future<({String id, AppliedRate rate})?> _yardstick(
    String from,
    String to,
    Day day,
  ) async => await _db.yardstick(
    from: Currency.of(from),
    to: Currency.of(to),
    day: day,
    rates: _rates[day] ??= await _db.ratesOn(day),
    change: _change,
  );

  Future<void> _purchase(TransactionRow row) async {
    final found = await _yardstick(
      row.originalCurrency!,
      row.currency,
      row.date,
    );
    if (found == null || found.id == row.referenceRateId) return;
    var values = TransactionTableCompanion(
      referenceRateId: Value(found.id),
      updatedAt: Value(_change.at),
    );
    if (row.fxStatus != FxStatus.realised) {
      final (:amount, :foreign, rate: _) = estimate(
        Money(row.originalAmountMinor!, Currency.of(row.originalCurrency!)),
        Currency.of(row.currency),
        rates: _rates[row.date]!,
        day: row.date,
      );
      values = values.copyWith(
        amountMinor: Value(amount.minor),
        fxStatus: Value(foreign.status),
        fxSource: Value(foreign.source),
        fxRate: Value('${foreign.rate}'),
        fxRateDate: Value(foreign.rateDay),
      );
      await _rescale(row.id, amount);
    }
    await (_db.update(
      _db.transactionTable,
    )..where((other) => other.id.equals(row.id))).write(values);
  }

  Future<void> _rescale(String transaction, Money total) async {
    final table = _db.transactionSplitTable;
    final query = _db.select(table)
      ..where(
        (row) => row.transactionId.equals(transaction) & row.deletedAt.isNull(),
      )
      ..orderBy([(row) => OrderingTerm(expression: row.sortOrder)]);
    final rows = await query.get();
    final parts = rescale([
      for (final row in rows)
        Split(amount: Money(row.amountMinor, total.currency)),
    ], total);
    for (final (index, row) in rows.indexed) {
      await (_db.update(
        table,
      )..where((other) => other.id.equals(row.id))).write(
        TransactionSplitTableCompanion(
          amountMinor: Value(parts[index].amount.minor),
          updatedAt: Value(_change.at),
        ),
      );
    }
  }
}
