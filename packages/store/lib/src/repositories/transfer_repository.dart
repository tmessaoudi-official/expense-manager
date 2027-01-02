import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/joining.dart';
import 'package:store/src/repositories/moved.dart';

/// Two entries that may be one transfer.
typedef ProposedTransfer = ({Payment outgoing, Payment incoming});

/// What parting a transfer did, for its undo.
final class Parted {
  const new _(
    this._sides,
    this._words,
    this._conversions,
    this._persons,
    this._events,
    this._held,
    this._at,
  );

  final Map<String, String> _sides;

  /// The note and the tags that each had as a transfer.
  final Map<String, ({String? note, Set<String> tags})> _words;
  final List<String> _conversions;

  /// For whom the parts of each were paid, and the event each was in: one that
  /// is money in since its transfer was turned round loses them.
  final Map<String, String> _persons;
  final Map<String, String> _events;

  /// What each already had that a transfer has no place for.
  final Set<(String, int)> _held;
  final DateTime _at;
}

/// The two entries of the ledger that are one transfer (`ENG-006` rule 8,
/// `LED-005`).
final class TransferRepository {
  const new(this._db);

  final StoreDatabase _db;

  $TransactionTableTable get _rows => _db.transactionTable;
  $DeclinedTransferTableTable get _declined => _db.declinedTransferTable;
  EntryRepository get _entries => EntryRepository(_db);

  /// The pairs that wait for the word of the user, the newest first. None has
  /// an entry of the past that was written down late (`is_history`).
  Stream<List<ProposedTransfer>> watchProposed() => _db.watching(
    {..._entries.readTables, ..._proposing},
    () async => [
      for (final (:outgoing, :incoming) in await _proposed())
        (
          outgoing: (await _entries.read(outgoing))! as Payment,
          incoming: (await _entries.read(incoming))! as Payment,
        ),
    ],
  );

  /// How many of them there are.
  Stream<int> count() =>
      _db.watching(_proposing, () async => (await _proposed()).length);

  /// What the pairs rest on.
  Set<TableInfo<Table, Object?>> get _proposing => {
    _rows,
    _declined,
    _db.cashCountTable,
    _db.occurrenceTable,
    _db.seriesTable,
    _db.seriesTermsTable,
    _db.eventTable,
  };

  /// The engine chooses. Here only what can be of use to it is read.
  /// The no that was said of [but] is left out.
  Future<List<({String outgoing, String incoming})>> _proposed({
    ({String outgoing, String incoming})? but,
  }) async {
    final pairs = await _db
        .customSelect(
          'WITH alone AS MATERIALIZED ' // one currency: that of both sides
          '(SELECT t.id, t.account_id, t.date, t.amount_minor, '
          't.currency FROM "transaction" t WHERE t.household_id = ?1 '
          'AND t.deleted_at IS NULL AND t.is_history = 0 '
          'AND t.transfer_peer_id IS NULL AND t.fee_of_id IS NULL '
          "AND t.fx_status = 'none' AND t.is_reimbursable = 0 "
          'AND t.is_occasional = 0 AND t.amount_minor <> 0 '
          'AND NOT $holdsMore AND NOT ${isAside('t')}) '
          'SELECT o.id AS o_id, o.account_id AS o_account, o.date AS o_date, '
          'o.amount_minor AS o_amount, o.currency AS currency, '
          'i.id AS i_id, i.account_id AS i_account, i.date AS i_date, '
          'EXISTS (SELECT 1 FROM declined_transfer d '
          'WHERE d.outgoing_id = o.id AND d.incoming_id = i.id '
          'AND d.deleted_at IS NULL) AS is_declined '
          'FROM alone o JOIN alone i ON i.amount_minor = -o.amount_minor '
          'AND i.currency = o.currency AND i.account_id <> o.account_id '
          'AND abs(julianday(i.date) - julianday(o.date)) <= $transferReach '
          'WHERE o.amount_minor < 0',
          variables: [Variable(await _db.household())],
        )
        .get();
    final known = <String, KnownEntry>{};
    final declined = <(String, String)>{};
    for (final pair in pairs) {
      KnownEntry entry(String side, {required bool isIn}) {
        final amount = Money(
          pair.read<int>('o_amount'),
          Currency.of(pair.read<String>('currency')),
        );
        return KnownEntry(
          id: pair.read<String>('${side}_id'),
          accountId: pair.read<String>('${side}_account'),
          day: Day.parse(pair.read<String>('${side}_date')),
          amount: isIn ? -amount : amount,
        );
      }

      final (out, into) = (entry('o', isIn: false), entry('i', isIn: true));
      known[out.id] = out;
      known[into.id] = into;
      if (pair.read<bool>('is_declined') &&
          but != (outgoing: out.id, incoming: into.id)) {
        declined.add((out.id, into.id));
      }
    }
    return [
      for (final (:outgoing, :incoming) in proposeTransfers([
        ...known.values,
      ], declined: declined))
        (outgoing: outgoing.id, incoming: incoming.id),
    ];
  }

  /// Makes one transfer of the two. What a transfer has no place for is put
  /// aside; its note is that of both. False when the two are no longer what the
  /// user saw, and nothing was written. Throws [EntryReconciled] unless
  /// [evenReconciled], when a statement confirmed one of the two.
  Future<bool> join(
    ProposedTransfer pair,
    Change change, {
    bool evenReconciled = false,
  }) => _db.transaction(() async {
    final (out, into) = (pair.outgoing.id!, pair.incoming.id!);
    if (!(await _proposed()).contains((outgoing: out, incoming: into))) {
      return false;
    }
    if (!evenReconciled && await _entries.isAnyReconciled([out, into])) {
      throw const EntryReconciled();
    }
    final sides = [
      for (final id in [out, into]) (await _entries.read(id))! as Payment,
    ];
    final notes = {for (final side in sides) ?side.note};
    final note = notes.isEmpty ? null : notes.join('\n');
    final tags = {for (final side in sides) ...side.tags};
    await _db.joinRows(
      out,
      into,
      change: change,
      former: {
        for (final side in sides)
          side.id!: {
            keptNote: side.note,
            keptTags: [...side.tags],
          },
      },
      written: {
        keptNote: note,
        keptTags: [...tags],
      },
    );
    for (final side in [out, into]) {
      await _db.writeWords(side, note, tags, change);
    }
    return true;
  });

  /// Two entries that are not one transfer, and are not proposed again.
  Future<void> decline(ProposedTransfer pair, Change change) =>
      tellApart(pair.outgoing.id!, pair.incoming.id!, change);

  /// The same of the money that went [out] and the money that came [into].
  Future<void> tellApart(String out, String into, Change change) async =>
      await _db
          .into(_declined)
          .insert(
            DeclinedTransferRow(
              id: change.newId(),
              householdId: await _db.household(),
              createdAt: change.at,
              updatedAt: change.at,
              outgoingId: out,
              incomingId: into,
            ),
            onConflict: DoUpdate(
              (_) => DeclinedTransferTableCompanion(
                deletedAt: const Value(null),
                updatedAt: Value(change.at),
              ),
              target: [_declined.outgoingId, _declined.incomingId],
            ),
          );

  /// Undoes a [decline]. False, and nothing is done, when the two would not be
  /// proposed any more.
  Future<bool> forget(ProposedTransfer pair, Change change) =>
      _db.transaction(() async {
        final both = (outgoing: pair.outgoing.id!, incoming: pair.incoming.id!);
        if (!(await _proposed(but: both)).contains(both)) return false;
        await _forget({both.outgoing, both.incoming}, change);
        return true;
      });

  Future<void> _forget(Set<String> sides, Change change) =>
      (_db.update(_declined)..where(
            (row) =>
                row.outgoingId.isIn(sides) &
                row.incomingId.isIn(sides) &
                row.deletedAt.isNull(),
          ))
          .write(
            DeclinedTransferTableCompanion(
              deletedAt: Value(change.at),
              updatedAt: Value(change.at),
            ),
          );

  /// Whether the transfer [id] was made of two entries, by a file or by hand.
  Stream<bool> watchIsJoined(String id) => _db.watching({
    _rows,
    _db.importMergeTable,
  }, () async => await _joinOf(id) != null);

  Future<ImportMergeRow?> _joinOf(String id) async {
    final row =
        await (_db.select(_rows)..where(
              (row) =>
                  row.id.equals(id) &
                  row.deletedAt.isNull() &
                  row.transferPeerId.isNotNull(),
            ))
            .getSingleOrNull();
    if (row == null) return null;
    return (await _db.mergesOf(id))
        .where((merge) => peerJoinedBy(merge) == row.transferPeerId)
        .firstOrNull;
  }

  /// Makes two entries again of the transfer [id]: each gets back what was put
  /// aside. The two are not proposed again. Undoing a [join] is the same,
  /// without the last: [isUndo]. Null when the transfer is not of two entries,
  /// or was changed since it would be undone. Throws [EntryReconciled] unless
  /// [evenReconciled], when a statement confirmed one of the two: who undoes
  /// has said yes before.
  Future<Parted?> part(
    String id,
    Change change, {
    bool isUndo = false,
    bool evenReconciled = false,
  }) => _db.transaction(() async {
    final merge = await _joinOf(id);
    if (merge == null) return null;
    final sides = {id: peerJoinedBy(merge)!};
    sides[sides[id]!] = id;
    if (!isUndo &&
        !evenReconciled &&
        await _entries.isAnyReconciled([...sides.keys])) {
      throw const EntryReconciled();
    }
    if (isUndo) {
      final asJoined =
          await (_db.select(_rows)..where(
                (row) =>
                    row.id.isIn(sides.keys) &
                    row.updatedAt.equalsValue(merge.updatedAt),
              ))
              .get();
      if (asJoined.length != sides.length) return null;
    }
    final conversions =
        await (_db.select(_db.conversionTable)..where(
              (row) => row.legOutId.isIn(sides.keys) & row.deletedAt.isNull(),
            ))
            .get();
    final words = {
      for (final side in sides.keys) side: await _db.wordsOf(side),
    };
    final parts =
        await (_db.select(_db.transactionSplitTable)..where(
              (part) =>
                  part.transactionId.isIn(sides.keys) &
                  part.personId.isNotNull(),
            ))
            .get();
    final inEvents = await (_db.select(
      _rows,
    )..where((row) => row.id.isIn(sides.keys) & row.eventId.isNotNull())).get();
    await _db.partRows(sides.keys.toSet(), change, isUndo: isUndo);
    if (!isUndo) {
      final row = await (_db.select(
        _rows,
      )..where((row) => row.id.equals(id))).getSingle();
      final (out, into) = row.amountMinor < 0
          ? (id, sides[id]!)
          : (sides[id]!, id);
      await tellApart(out, into, change);
    }
    return Parted._(
      sides,
      words,
      [for (final row in conversions) row.id],
      {for (final part in parts) part.id: part.personId!},
      {for (final row in inEvents) row.id: row.eventId!},
      await _heldBy(sides.keys),
      change.at,
    );
  });

  /// What each of [ids] has that a transfer has no place for, by its place in
  /// [held].
  Future<Set<(String, int)>> _heldBy(Iterable<String> ids) async {
    final kinds = [for (final (i, kind) in held.indexed) '$kind AS held$i'];
    final rows = await _db
        .customSelect(
          'SELECT t.id, ${kinds.join(', ')} FROM "transaction" t '
          'WHERE t.id IN (SELECT value FROM json_each(?))',
          variables: [
            Variable(jsonEncode([...ids])),
          ],
        )
        .get();
    return {
      for (final row in rows)
        for (var i = 0; i < held.length; i++)
          if (row.read<bool>('held$i')) (row.read<String>('id'), i),
    };
  }

  /// Undoes a [part]. False, and nothing is done, when one of the two was
  /// changed since, or got what a transfer has no place for.
  Future<bool> joinAgain(Parted parted, Change change) => _db.transaction(
    () async {
      final (sides, at) = (parted._sides, parted._at);
      final rows =
          await (_db.select(_rows)..where(
                (row) =>
                    row.id.isIn(sides.keys) &
                    row.deletedAt.isNull() &
                    row.transferPeerId.isNull() &
                    row.updatedAt.equals(at.millisecondsSinceEpoch),
              ))
              .get();
      final now = await _heldBy(sides.keys);
      if (rows.length != sides.length || !parted._held.containsAll(now)) {
        return false;
      }
      for (final MapEntry(key: side, value: peer) in sides.entries) {
        final merge =
            (await (_db.select(_db.importMergeTable)..where(
                      (row) =>
                          row.transactionId.equals(side) &
                          row.deletedAt.equals(at.millisecondsSinceEpoch),
                    ))
                    .get())
                .singleWhere((merge) => peerJoinedBy(merge) == peer);
        await (_db.update(
          _db.importMergeTable,
        )..where((row) => row.id.equals(merge.id))).write(
          ImportMergeTableCompanion(
            deletedAt: const Value(null),
            updatedAt: Value(change.at),
          ),
        );
        await _db.putPartsAside(side, change);
        await _db.setPeer(side, peer, change);
        final (:note, :tags) = parted._words[side]!;
        await _db.writeWords(side, note, tags, change);
      }
      for (final MapEntry(key: id, value: person) in parted._persons.entries) {
        await (_db.update(
          _db.transactionSplitTable,
        )..where((part) => part.id.equals(id) & part.personId.isNull())).write(
          TransactionSplitTableCompanion(
            personId: Value(person),
            updatedAt: Value(change.at),
          ),
        );
      }
      for (final MapEntry(key: id, value: event) in parted._events.entries) {
        await (_db.update(_rows)..where((row) => row.id.equals(id))).write(
          TransactionTableCompanion(eventId: Value(event)),
        );
      }
      await (_db.update(
        _db.conversionTable,
      )..where((row) => row.id.isIn(parted._conversions))).write(
        ConversionTableCompanion(
          deletedAt: const Value(null),
          updatedAt: Value(change.at),
        ),
      );
      await _forget(sides.keys.toSet(), change);
      return true;
    },
  );
}
