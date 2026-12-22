import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';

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
      _db.watching(
        {_rows, _splits, _db.tagTable, _db.transactionTagTable, _db.payeeTable},
        () async {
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
          return await _read(await query.get());
        },
      );

  /// Null when there is no such entry or it was deleted.
  Future<Entry?> read(String id) => _db.transaction(() async {
    final row = await _live(id);
    return row == null ? null : (await _read([row])).single;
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

  Future<void> _mark(
    TransactionRow row, {
    required DateTime? was,
    required DateTime? becomes,
    required DateTime at,
  }) async {
    final legs = [row.id, ?row.transferPeerId];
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

  Future<List<Entry>> _read(List<TransactionRow> rows) async {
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
    return [
      for (final row in rows)
        if (row.transferPeerId case final peer?)
          _transfer(row, peers[peer]!, tags)
        else
          _payment(row, splits[row.id] ?? const [], payees, tags),
    ];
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
    );
  }

  Transfer _transfer(
    TransactionRow row,
    TransactionRow peer,
    Map<String, Set<String>> tags,
  ) {
    final (left, arrived) = row.amountMinor < 0 ? (row, peer) : (peer, row);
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
  late final Map<String, String> _payees;
  late final Map<String, String> _tags;

  // New rows are sent together at the end: one trip to the database instead of
  // one for each row.
  final _newRows = <Insertable<TransactionRow>>[];
  final _newSplits = <Insertable<TransactionSplitRow>>[];
  final _newTags = <Insertable<TransactionTagRow>>[];

  Future<void> finish() => _db.batch((batch) {
    batch
      ..insertAll(_db.transactionTable, _newRows)
      ..insertAll(_db.transactionSplitTable, _newSplits)
      ..insertAll(_db.transactionTagTable, _newTags);
  });

  Future<void> prepare() async {
    _accounts = {
      for (final row in await _db.select(_db.accountTable).get()) row.id: row,
    };
    final categories = _db.select(_db.categoryTable)
      ..where((row) => row.deletedAt.isNull());
    _categories = {for (final row in await categories.get()) row.id};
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
    final values = _shared(entry).copyWith(
      accountId: Value(entry.accountId),
      date: Value(entry.day),
      occurredAt: Value(entry.occurredAt),
      amountMinor: Value(entry.amount.minor),
      currency: Value(entry.amount.currency.code),
      payeeId: Value(await _payee(entry.payee)),
      descriptionRaw: Value(entry.rawText),
      status: Value(entry.status),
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
    return id;
  }

  Future<String> transfer(Transfer entry) async {
    _check(entry);
    _money(entry.fromId, entry.sent);
    _money(entry.toId, entry.received);
    if (entry.sent.currency.code != entry.received.currency.code) {
      // Its cost needs a row of its own (docs/spec/02-data-model.md, invariant
      // 3): it comes with the currencies, WPK-011.
      throw UnsupportedError('a transfer between two currencies');
    }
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
    return left;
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
          fxStatus: const Value(FxStatus.none),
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
