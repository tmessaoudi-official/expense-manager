import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/categoriser.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/search.dart';
import 'package:store/src/repositories/settling.dart';
import 'package:store/src/tables/columns.dart';
import 'package:store/src/tables/imports.dart';
import 'package:store/src/whole_json.dart';

/// This very file came in before.
final class FileImported implements Exception {
  const new(this.at);

  final DateTime at;

  @override
  String toString() => 'FileImported';
}

/// What the user was shown of the file is no longer true: nothing was written,
/// and it is to be looked at again.
final class LedgerMoved implements Exception {
  const new();

  @override
  String toString() => 'LedgerMoved';
}

/// What becomes of a line that came in for the first time.
sealed class LineChoice {
  const new();
}

final class CreateEntry extends LineChoice {
  const new();
}

/// Money taken from a machine: it goes to a cash account.
final class CreateWithdrawal extends LineChoice {
  const new(this.cashAccountId, {this.received});

  final String cashAccountId;

  /// What came out, when the cash is in another currency.
  final Money? received;
}

/// The line is the entry [id], which the guard named.
final class CompleteEntry extends LineChoice {
  const new(this.id);

  final String id;
}

/// The line is the other side of the entry [peerId], which the guard named: the
/// two are one transfer (`ENG-006` rule 8).
final class JoinTransfer extends LineChoice {
  const new(this.peerId);

  final String peerId;
}

final class LeaveOut extends LineChoice {
  const new();
}

/// A line as the user saw it, and what they chose. A [KnownLine] has no choice.
typedef ChosenLine = ({LineVerdict seen, LineChoice? choice});

/// The movements of one account, from one file of a bank.
final class StatementImport {
  const new({
    required this.accountId,
    required this.fileName,
    required this.sha256,
    required this.lines,
    this.unreadable = 0,
    this.profileId,
  });

  final String accountId;
  final String fileName;

  /// Of the bytes of the file.
  final String sha256;
  final List<ChosenLine> lines;

  /// How many lines could not be read.
  final int unreadable;
  final String? profileId;
}

/// An import that was not undone.
final class ImportRecord {
  const new({
    required this.id,
    required this.accountId,
    required this.fileName,
    required this.at,
    required this.period,
    required this.rows,
    required this.created,
    required this.known,
    required this.completed,
    required this.leftOut,
    required this.coverage,
  });

  final String id;
  final String? accountId;
  final String fileName;
  final DateTime at;

  /// Null when no line could be read.
  final ({Day first, Day last})? period;
  final int rows;
  final int created;
  final int known;
  final int completed;
  final int leftOut;

  /// What share of the money the ledger held before, in basis points. Null when
  /// it was not measured.
  final int? coverage;
}

/// The files of the banks (`ENG-015`, `ENG-006`). An import is one write, and
/// its undo another.
final class ImportRepository {
  const new(this._db);

  final StoreDatabase _db;

  $ImportBatchTableTable get _batches => _db.importBatchTable;
  $ImportMergeTableTable get _merges => _db.importMergeTable;

  /// The imports, newest first.
  Stream<List<ImportRecord>> watch() => _db.watching({_batches}, () async {
    final query = _db.select(_batches)
      ..where((row) => row.deletedAt.isNull())
      ..orderBy([
        (row) => OrderingTerm.desc(row.importedAt),
        (row) => OrderingTerm.desc(row.id),
      ]);
    return [
      for (final row in await query.get())
        ImportRecord(
          id: row.id,
          accountId: row.accountId,
          fileName: row.fileName,
          at: row.importedAt,
          period: switch ((row.periodStart, row.periodEnd)) {
            (final first?, final last?) => (first: first, last: last),
            _ => null,
          },
          rows: row.rowCount,
          created: row.createdCount,
          known: row.duplicateCount,
          completed: row.matchedCount,
          leftOut: row.leftOutCount,
          coverage: row.coverageBp,
        ),
    ];
  });

  /// The last import of each account, by its identifier: how complete the
  /// account was is what that one says (`ENG-007` rule 2).
  Stream<Map<String, ImportRecord>> watchLatest() => watch().map((records) {
    final latest = <String, ImportRecord>{};
    for (final record in records) {
      if (record.accountId case final id?) {
        latest.putIfAbsent(id, () => record);
      }
    }
    return latest;
  });

  /// When the file with this [sha256] came in, null when it did not or was
  /// undone since.
  Future<DateTime?> importedAt(String sha256) async {
    final query = _db.select(_batches)
      ..where((row) => row.fileSha256.equals(sha256) & row.deletedAt.isNull())
      ..limit(1);
    return (await query.getSingleOrNull())?.importedAt;
  }

  /// What the guard says of each of [lines], in their order (`ENG-006`).
  Future<List<LineVerdict>> judge(
    String accountId,
    List<StatementLine> lines,
  ) => _db.transaction(() async {
    if (lines.isEmpty) return const [];
    return guardLines(
      lines,
      accountId: accountId,
      known: await _known(accountId, lines),
      payeeOf: (await _finder()).payeeOf,
    );
  });

  /// Writes the whole file or nothing of it, and returns the identifier of the
  /// import. Throws [FileImported] when it is there already, and [LedgerMoved]
  /// when the guard would no longer say what the user saw.
  Future<String> save(StatementImport file, Change change) =>
      _db.transaction(() async {
        if (await importedAt(file.sha256) case final at?) {
          throw FileImported(at);
        }
        final taken = <String>{};
        for (final (:seen, :choice) in file.lines) {
          final id = switch (choice) {
            CompleteEntry(:final id) || JoinTransfer(peerId: final id) => id,
            _ => null,
          };
          if (!_isAnswer(seen, choice) || id != null && !taken.add(id)) {
            throw ArgumentError.value(choice, 'choice', 'of another line');
          }
        }
        final account =
            await (_db.select(_db.accountTable)..where(
                  (row) =>
                      row.id.equals(file.accountId) & row.deletedAt.isNull(),
                ))
                .getSingle();
        final now = await judge(account.id, [
          for (final line in file.lines) line.seen.line,
        ]);
        for (final (i, line) in file.lines.indexed) {
          // The same words may be about an entry that was confirmed meanwhile.
          if (_said(now[i]) != _said(line.seen) ||
              !_isAnswer(now[i], line.choice)) {
            throw const LedgerMoved();
          }
        }
        final batch = change.newId();
        await _insertBatch(batch, file, change);
        await _create(batch, file, change);
        for (final (:seen, :choice) in file.lines) {
          if (choice case CompleteEntry(:final id)) {
            await _complete(batch, seen, id, change);
          }
        }
        return batch;
      });

  /// What the ledger had of a line before this file.
  static HeldLine _heldBefore(LineVerdict seen, LineChoice? choice) {
    final entry = switch ((seen, choice)) {
      (KnownLine(:final entry), _) => entry,
      (MergeLine(:final entry), CompleteEntry()) => entry,
      (AskLine(:final entries), CompleteEntry(:final id)) => entries.firstWhere(
        (entry) => entry.id == id,
      ),
      _ => null,
    };
    if (entry == null) return HeldLine.missing;
    return entry.importHash == null && !entry.isFromFile
        ? HeldLine.written
        : HeldLine.imported;
  }

  static bool _isAnswer(LineVerdict seen, LineChoice? choice) => switch ((
    seen,
    choice,
  )) {
    (KnownLine(), final choice) => choice == null,
    (_, null) => false,
    (_, CreateEntry() || LeaveOut()) => true,
    (final seen, CreateWithdrawal()) => seen.line.amount.isNegative,
    (MergeLine(:final entry), CompleteEntry(:final id)) => entry.id == id,
    (AskLine(:final entries, :final line), CompleteEntry(:final id)) =>
      entries.any((entry) => entry.id == id && entry.canTake(line)),
    (NewLine(:final peerId), JoinTransfer(peerId: final id)) => peerId == id,
    (NewLine(), CompleteEntry()) || (_, JoinTransfer()) => false,
  };

  /// What a verdict says, to be compared with another.
  static String _said(LineVerdict verdict) => [
    verdict.importHash,
    ...switch (verdict) {
      NewLine(:final peerId, :final isWithdrawal) => [
        'new', '$peerId', '$isWithdrawal', //
      ],
      KnownLine(:final entry) => ['known', entry.id],
      MergeLine(:final entry) => ['merge', entry.id],
      AskLine(:final entries) => [
        'ask', for (final entry in entries) entry.id, //
      ],
    },
  ].join(' ');

  Future<void> _insertBatch(
    String id,
    StatementImport file,
    Change change,
  ) async {
    final days = [for (final line in file.lines) line.seen.line.day]..sort();
    int count(bool Function(ChosenLine line) test) =>
        file.lines.where(test).length;
    await _db
        .into(_batches)
        .insert(
          ImportBatchRow(
            id: id,
            householdId: await _db.household(),
            createdAt: change.at,
            updatedAt: change.at,
            profileId: file.profileId,
            kind: ImportKind.statement,
            accountId: file.accountId,
            fileName: file.fileName,
            fileSha256: file.sha256,
            importedAt: change.at,
            periodStart: days.firstOrNull,
            periodEnd: days.lastOrNull,
            rowCount: file.lines.length + file.unreadable,
            createdCount: count(
              (line) => switch (line.choice) {
                CreateEntry() || CreateWithdrawal() || JoinTransfer() => true,
                CompleteEntry() || LeaveOut() || null => false,
              },
            ),
            duplicateCount: count((line) => line.seen is KnownLine),
            matchedCount: count((line) => line.choice is CompleteEntry),
            leftOutCount:
                count((line) => line.choice is LeaveOut) + file.unreadable,
            createdAccountCount: 0,
            createdCategoryCount: 0,
            coverageBp: coverageOf([
              for (final (:seen, :choice) in file.lines)
                (amount: seen.line.amount, held: _heldBefore(seen, choice)),
            ]),
          ),
        );
  }

  Future<void> _create(
    String batch,
    StatementImport file,
    Change change,
  ) async {
    final payees = {
      for (final row in await _db.select(_db.payeeTable).get()) row.id: row,
    };
    final finder = await _finder();
    final categoriser = await Categoriser.read(
      _db,
      today: change.today,
      labels: [
        for (final (:seen, :choice) in file.lines)
          if (choice is CreateEntry || choice is JoinTransfer) seen.line.label,
      ],
    );
    final verdicts = <LineVerdict>[];
    final entries = <Entry>[];
    final peers = <int, String>{};
    for (final (:seen, :choice) in file.lines) {
      final line = seen.line;
      final entry = switch (choice) {
        CreateEntry() || JoinTransfer() => _payment(
          file.accountId,
          line,
          categoriser,
          payees,
          finder.payeeOf(line.label),
        ),
        CreateWithdrawal(:final cashAccountId, :final received) => Transfer(
          fromId: file.accountId,
          toId: cashAccountId,
          day: line.day,
          sent: -line.amount,
          received: received ?? -line.amount,
          source: EntrySource.import,
        ),
        CompleteEntry() || LeaveOut() || null => null,
      };
      if (entry == null) continue;
      if (choice case JoinTransfer(:final peerId)) {
        peers[entries.length] = peerId;
      }
      verdicts.add(seen);
      entries.add(entry);
    }
    final ids = await EntryRepository(_db).save(entries, change);
    final table = _db.transactionTable;
    await _db.batch((writes) {
      for (final (i, id) in ids.indexed) {
        final line = verdicts[i].line;
        writes
          ..update(
            table,
            TransactionTableCompanion(
              status: const Value(EntryStatus.cleared),
              importBatchId: Value(batch),
              importHash: Value(verdicts[i].importHash),
              externalRef: Value(line.reference),
              bookedOn: Value(line.day),
              balanceAfterMinor: Value(line.balance?.minor),
              descriptionRaw: Value(line.label),
              searchText: Value(searchTextOf(note: null, rawText: line.label)),
            ),
            where: (row) => row.id.equals(id),
          )
          // What the machine gave came with it, and no file showed it.
          ..update(
            table,
            TransactionTableCompanion(importBatchId: Value(batch)),
            where: (row) => row.transferPeerId.equals(id),
          );
      }
    });
    for (final MapEntry(key: place, value: peer) in peers.entries) {
      await _join(batch, ids[place], peer, change);
    }
  }

  /// Makes one transfer of two payments. Each keeps its row, and what its bank
  /// said of it. A transfer has no parts: they are hidden, and the batch
  /// remembers them.
  Future<void> _join(
    String batch,
    String id,
    String peerId,
    Change change,
  ) async {
    final entries = EntryRepository(_db);
    final (one, peer) = (
      (await entries.read(id))! as Payment,
      (await entries.read(peerId))! as Payment,
    );
    // A transfer has one note and one set of tags, whichever row is asked.
    await entries.save([
      Payment(
        id: id,
        accountId: one.accountId,
        day: one.day,
        amount: one.amount,
        splits: one.splits,
        payee: one.payee,
        rawText: one.rawText,
        status: one.status,
        note: peer.note,
        tags: peer.tags,
      ),
    ], change);
    for (final (row, other) in [(id, peerId), (peerId, id)]) {
      final parts = (await _state(row))['splits'];
      await _insertMerge(
        batch,
        row,
        former: {_peer: null, 'splits': parts},
        written: {_peer: other, 'splits': const <Object?>[]},
        change: change,
      );
      await (_db.update(_db.transactionSplitTable)..where(
            (part) => part.transactionId.equals(row) & part.deletedAt.isNull(),
          ))
          .write(
            TransactionSplitTableCompanion(
              deletedAt: Value(change.at),
              updatedAt: Value(change.at),
            ),
          );
      await _setPeer(row, other, change);
    }
  }

  static const _peer = 'transfer_peer_id';

  /// Whether it made a side of a transfer of the row, and changed nothing else.
  static bool _isJoin(ImportMergeRow merge) =>
      readWholeJson(merge.written).containsKey(_peer);

  Future<void> _setPeer(String id, String? peer, Change change) =>
      (_db.update(
        _db.transactionTable,
      )..where((row) => row.id.equals(id))).write(
        TransactionTableCompanion(
          transferPeerId: Value(peer),
          updatedAt: Value(change.at),
        ),
      );

  /// Two payments again, of each transfer that has a row of the import [id],
  /// whichever file joined them: what the other one brought must not go too.
  Future<void> _part(String id, Change change) async {
    final (rows, splits) = (_db.transactionTable, _db.transactionSplitTable);
    final ofBatch = _db.selectOnly(rows)
      ..addColumns([rows.id])
      ..where(rows.importBatchId.equals(id));
    final found =
        await (_db.select(_merges)..where(
              (row) =>
                  row.transactionId.isInQuery(ofBatch) & row.deletedAt.isNull(),
            ))
            .get();
    final sides = {
      for (final merge in found)
        if (_isJoin(merge)) ...[
          merge.transactionId,
          readWholeJson(merge.written)[_peer]! as String,
        ],
    };
    for (final side in sides) {
      final merge = (await _mergesOf(side, areJoins: true)).single;
      for (final part
          in readWholeJson(merge.former)['splits']! as List<Object?>) {
        final {'id': id!} = part! as Map<String, Object?>;
        await (_db.update(
          splits,
        )..where((row) => row.id.equals(id as String))).write(
          TransactionSplitTableCompanion(
            deletedAt: const Value(null),
            updatedAt: Value(change.at),
          ),
        );
      }
      final row = await (_db.select(
        rows,
      )..where((row) => row.id.equals(side))).getSingle();
      // The user may have corrected the transfer since.
      await _db.rescaleSplits(
        side,
        Money(row.amountMinor, Currency.of(row.currency)),
        change: change,
        original: null,
      );
      await _setPeer(side, null, change);
      // Those deleted with the row too: they must not come back with it.
      await (_db.update(
        _db.conversionTable,
      )..where((row) => row.legOutId.equals(side))).write(
        ConversionTableCompanion(
          deletedAt: Value(change.at),
          updatedAt: Value(change.at),
        ),
      );
      await (_db.update(
        _merges,
      )..where((row) => row.id.equals(merge.id))).write(
        ImportMergeTableCompanion(
          deletedAt: Value(change.at),
          updatedAt: Value(change.at),
        ),
      );
    }
  }

  static Payment _payment(
    String accountId,
    StatementLine line,
    Categoriser categoriser,
    Map<String, PayeeRow> payees,
    String? payeeId,
  ) {
    final found = categoriser.find(
      RuleSubject(
        amount: line.amount,
        accountId: accountId,
        day: line.day,
        source: EntrySource.import,
        payee: payees[payeeId]?.displayName,
        description: line.label,
      ),
      payeeId: payeeId,
    );
    return Payment(
      accountId: accountId,
      day: line.day,
      amount: line.amount,
      splits: [
        Split(
          amount: line.amount,
          categoryId: found.categoryId,
          source: found.source,
          confidence: found.confidence,
          evidence: found.words,
        ),
      ],
      payee: payees[found.payeeId]?.displayName,
      rawText: line.label,
      status: EntryStatus.cleared,
      source: EntrySource.import,
    );
  }

  /// Rules 5 and 6: what the user wrote stays, and the bank's amount is a fact.
  Future<void> _complete(
    String batch,
    LineVerdict verdict,
    String id,
    Change change,
  ) async {
    final table = _db.transactionTable;
    final row = await (_db.select(
      table,
    )..where((row) => row.id.equals(id))).getSingle();
    final former = await _state(id);
    final line = verdict.line;
    final original = row.originalCurrency == null
        ? null
        : Money(row.originalAmountMinor!, Currency.of(row.originalCurrency!));
    final isMoved = row.amountMinor != line.amount.minor;
    var values = TransactionTableCompanion(
      amountMinor: Value(line.amount.minor),
      bookedOn: Value(line.day),
      importHash: Value(verdict.importHash),
      externalRef: Value(line.reference ?? row.externalRef),
      balanceAfterMinor: Value(line.balance?.minor ?? row.balanceAfterMinor),
      descriptionRaw: Value(line.label),
      searchText: Value(searchTextOf(note: row.note, rawText: line.label)),
      status: row.status == EntryStatus.reconciled
          ? const Value.absent()
          : const Value(EntryStatus.cleared),
      updatedAt: Value(change.at),
    );
    if (original != null && (isMoved || row.fxStatus != FxStatus.realised)) {
      values = values.copyWith(
        fxStatus: const Value(FxStatus.realised),
        fxSource: const Value(FxSource.statement),
        fxRate: Value('${realisedRate(from: original, to: line.amount)}'),
        fxRateDate: const Value(null),
      );
    }
    if (isMoved) {
      await _db.rescaleSplits(
        id,
        line.amount,
        change: change,
        original: original?.currency,
      );
    }
    await (_db.update(
      table,
    )..where((other) => other.id.equals(id))).write(values);
    await _insertMerge(
      batch,
      id,
      former: former,
      written: await _state(id),
      previousId: (await _last(id))?.id,
      change: change,
    );
  }

  Future<void> _insertMerge(
    String batch,
    String id, {
    required Map<String, Object?> former,
    required Map<String, Object?> written,
    required Change change,
    String? previousId,
  }) async {
    await _db
        .into(_merges)
        .insert(
          ImportMergeRow(
            id: change.newId(),
            householdId: await _db.household(),
            createdAt: change.at,
            updatedAt: change.at,
            batchId: batch,
            transactionId: id,
            previousId: previousId,
            former: jsonEncode(former),
            written: jsonEncode(written),
          ),
        );
  }

  /// What goes together: the parts add up to the amount, and the rate gives it.
  static const _money = [
    'amount_minor', 'fx_status', 'fx_source', 'fx_rate', 'fx_rate_date', //
  ];

  /// What a merge changes beside it, each for itself.
  static const _facts = [
    'status', 'booked_on', 'description_raw', 'import_hash', //
    'external_ref', 'balance_after_minor',
  ];

  /// The values a merge may change, as the table holds them, and the parts.
  Future<Map<String, Object?>> _state(String id) async {
    final row = await _db
        .customSelect(
          'SELECT ${[..._money, ..._facts].join(', ')} '
          'FROM "transaction" WHERE id = ?',
          variables: [Variable(id)],
        )
        .getSingle();
    final splits = await _db
        .customSelect(
          'SELECT id, amount_minor AS amount, original_amount_minor AS '
          'original FROM transaction_split WHERE transaction_id = ? '
          'AND deleted_at IS NULL ORDER BY id',
          variables: [Variable(id)],
        )
        .get();
    return {
      ...row.data,
      'splits': [for (final split in splits) split.data],
    };
  }

  /// Takes back an import: what it created is deleted, what it completed gets
  /// back the values nobody changed since (`ENG-015` rule 5).
  ///
  /// When a statement confirmed something of it, this throws [EntryReconciled]
  /// until the user agreed to it [evenReconciled]. What is confirmed then keeps
  /// its amount.
  Future<void> undo(
    String id,
    Change change, {
    bool evenReconciled = false,
  }) => _db.transaction(() async {
    final live = _db.select(_batches)
      ..where((row) => row.id.equals(id) & row.deletedAt.isNull());
    if (await live.getSingleOrNull() == null) return;
    await _part(id, change);
    final merges = await (_db.select(
      _merges,
    )..where((row) => row.batchId.equals(id) & row.deletedAt.isNull())).get();
    // Another import may have completed the same entry since.
    final later = {for (final merge in merges) merge.id: ?await _next(merge)};
    final states = {
      for (final merge in merges)
        merge.transactionId: await _state(merge.transactionId),
    };
    bool isHeld(ImportMergeRow merge) =>
        !later.containsKey(merge.id) &&
        states[merge.transactionId]!['status'] == 'reconciled' &&
        readWholeJson(merge.written)['status'] != 'reconciled';
    if (!evenReconciled) {
      for (final merge in merges.where(isHeld)) {
        // What the user deleted is on no statement any more.
        if (await _isLive(merge.transactionId)) throw const EntryReconciled();
      }
    }

    final created =
        await (_db.selectOnly(_db.transactionTable)
              ..addColumns([_db.transactionTable.id])
              ..where(
                _db.transactionTable.importBatchId.equals(id) &
                    _db.transactionTable.deletedAt.isNull(),
              ))
            .map((row) => row.read(_db.transactionTable.id)!)
            .get();
    await EntryRepository(_db)
        .deleteAll(created, change, evenReconciled: evenReconciled);
    for (final merge in merges) {
      if (later[merge.id] case final next?) {
        await _handOver(merge, next, change);
        continue;
      }
      await _putBack(
        merge,
        states[merge.transactionId]!,
        isHeld: isHeld(merge),
        change: change,
      );
    }
    // What is an estimate again follows its rate, which moved on meanwhile.
    await Settling(_db, change).entries(states.keys);

    await (_db.update(
      _merges,
    )..where((row) => row.batchId.equals(id) & row.deletedAt.isNull())).write(
      ImportMergeTableCompanion(
        deletedAt: Value(change.at),
        updatedAt: Value(change.at),
      ),
    );
    await (_db.update(_batches)..where((row) => row.id.equals(id))).write(
      ImportBatchTableCompanion(
        deletedAt: Value(change.at),
        updatedAt: Value(change.at),
      ),
    );
  });

  Future<bool> _isLive(String id) async {
    final query = _db.select(_db.transactionTable)
      ..where((row) => row.id.equals(id) & row.deletedAt.isNull());
    return await query.getSingleOrNull() != null;
  }

  /// What imports changed in the row [id]: completed it, or joined it to
  /// another.
  Future<List<ImportMergeRow>> _mergesOf(
    String id, {
    bool areJoins = false,
  }) async {
    final query = _db.select(_merges)
      ..where((row) => row.transactionId.equals(id) & row.deletedAt.isNull());
    return [
      for (final merge in await query.get())
        if (_isJoin(merge) == areJoins) merge,
    ];
  }

  /// The import that completed the entry of [merge] after it. The rows say it:
  /// the clock of a phone may go back.
  Future<ImportMergeRow?> _next(ImportMergeRow merge) async =>
      (await _mergesOf(merge.transactionId))
          .where((row) => row.previousId == merge.id)
          .firstOrNull;

  /// The last import that completed the entry [id].
  Future<ImportMergeRow?> _last(String id) async {
    final merges = await _mergesOf(id);
    final followed = {for (final merge in merges) merge.previousId};
    return merges.where((merge) => !followed.contains(merge.id)).firstOrNull;
  }

  static bool _isSame(
    Map<String, Object?> a,
    Map<String, Object?> b,
    List<String> names,
  ) => names.every((name) => jsonEncode(a[name]) == jsonEncode(b[name]));

  /// The entry stays as [next] wrote it. Undone in its turn, [next] gives back
  /// what was there before [merge].
  Future<void> _handOver(
    ImportMergeRow merge,
    ImportMergeRow next,
    Change change,
  ) async {
    final (former, written) = (
      readWholeJson(merge.former),
      readWholeJson(merge.written),
    );
    final found = readWholeJson(next.former);
    const money = [..._money, 'splits'];
    final before = {
      ...found,
      if (_isSame(found, written, money))
        for (final name in money) name: former[name],
      for (final name in _facts)
        if (found[name] == written[name]) name: former[name],
    };
    // What a statement confirmed between the two came after both now, so that
    // undoing [next] asks.
    final after = {
      ...readWholeJson(next.written),
      if (written['status'] != 'reconciled') 'status': written['status'],
    };
    await (_db.update(_merges)..where((row) => row.id.equals(next.id))).write(
      ImportMergeTableCompanion(
        previousId: Value(merge.previousId),
        former: Value(jsonEncode(before)),
        written: Value(jsonEncode(after)),
        updatedAt: Value(change.at),
      ),
    );
  }

  Future<void> _putBack(
    ImportMergeRow merge,
    Map<String, Object?> now, {
    required bool isHeld,
    required Change change,
  }) async {
    final (former, written) = (
      readWholeJson(merge.former),
      readWholeJson(merge.written),
    );
    // Without a rate there is nothing to divide: a purchase that waited and was
    // divided since keeps what the bank took.
    final isDivided =
        former['fx_status'] == 'unconverted' &&
        (now['splits']! as List<Object?>).length > 1;
    final id = merge.transactionId;
    final row = await (_db.select(
      _db.transactionTable,
    )..where((row) => row.id.equals(id))).getSingle();
    // One side of a transfer never changes its amount alone.
    final isMoney =
        !isHeld &&
        !isDivided &&
        row.transferPeerId == null &&
        _isSame(now, written, _money);
    final values = {
      if (isMoney)
        for (final name in _money) name: former[name],
      for (final name in _facts)
        if (now[name] == written[name]) name: former[name],
    };
    if (values.isEmpty) return;
    if (isMoney && former['amount_minor'] != now['amount_minor']) {
      await _putBackParts(
        row,
        former,
        areAsWritten: _isSame(now, written, ['splits']),
        change: change,
      );
    }
    final text = values.containsKey('description_raw')
        ? values['description_raw'] as String?
        : row.descriptionRaw;
    values['search_text'] = searchTextOf(note: row.note, rawText: text);
    values['updated_at'] = const InstantConverter().toSql(change.at);
    await _db.customUpdate(
      'UPDATE "transaction" SET '
      '${[for (final name in values.keys) '$name = ?'].join(', ')} '
      'WHERE id = ?',
      variables: [
        for (final value in values.values) Variable(value),
        Variable(id),
      ],
      updates: {_db.transactionTable},
    );
  }

  /// The parts as they were. When the user divided the entry again since, the
  /// new parts keep their shares.
  Future<void> _putBackParts(
    TransactionRow row,
    Map<String, Object?> former, {
    required bool areAsWritten,
    required Change change,
  }) async {
    if (!areAsWritten) {
      final original = row.originalCurrency;
      await _db.rescaleSplits(
        row.id,
        Money(former['amount_minor']! as int, Currency.of(row.currency)),
        change: change,
        original: original == null ? null : Currency.of(original),
      );
      return;
    }
    final table = _db.transactionSplitTable;
    for (final part in former['splits']! as List<Object?>) {
      final {'id': id!, 'amount': amount!} = part! as Map<String, Object?>;
      await (_db.update(
        table,
      )..where((other) => other.id.equals(id as String))).write(
        TransactionSplitTableCompanion(
          amountMinor: Value(amount as int),
          updatedAt: Value(change.at),
        ),
      );
    }
  }

  Future<PayeeFinder> _finder() async {
    final (aliases, payees) = (_db.payeeAliasTable, _db.payeeTable);
    final query = _db.select(aliases).join([
      innerJoin(payees, payees.id.equalsExp(aliases.payeeId)),
    ])..where(aliases.deletedAt.isNull() & payees.deletedAt.isNull());
    return PayeeFinder([
      for (final row in await query.get())
        if (row.readTable(aliases) case final alias)
          (
            payeeId: alias.payeeId,
            pattern: alias.pattern,
            match: alias.matchKind,
          ),
    ]);
  }

  /// What the ledger holds around the days of [lines], in every account, and
  /// what has the hash of one of them, wherever the user moved it since.
  Future<List<KnownEntry>> _known(
    String accountId,
    List<StatementLine> lines,
  ) async {
    final days = [for (final line in lines) line.day]..sort();
    // What an undone import had created may come in again.
    const isKnown =
        'NOT (t.deleted_at IS NOT NULL AND EXISTS '
        '(SELECT 1 FROM import_batch b '
        'WHERE b.id = t.import_batch_id AND b.deleted_at IS NOT NULL))';
    final rows = await _db
        .customSelect(
          'SELECT t.*, p.display_name AS payee_name, '
          't.id IN (SELECT fee_of_id FROM "transaction" '
          'WHERE fee_of_id IS NOT NULL AND deleted_at IS NULL) OR '
          'EXISTS (SELECT 1 FROM "transaction" o '
          'WHERE o.id = t.repays_transaction_id AND o.deleted_at IS NULL) OR '
          't.id IN (SELECT repays_transaction_id FROM "transaction" '
          'WHERE repays_transaction_id IS NOT NULL AND deleted_at IS NULL) OR '
          't.id IN (SELECT adjustment_transaction_id FROM cash_count '
          'WHERE adjustment_transaction_id IS NOT NULL) AS is_needed '
          'FROM "transaction" t '
          'LEFT JOIN payee p ON p.id = t.payee_id WHERE t.id IN '
          '(SELECT n.id FROM "transaction" n WHERE n.household_id = ?1 '
          'AND n.date BETWEEN ?2 AND ?3 '
          'UNION SELECT h.id FROM "transaction" h '
          'WHERE h.import_hash IN (SELECT value FROM json_each(?4))) '
          'AND $isKnown ORDER BY t.id',
          variables: [
            Variable(await _db.household()),
            Variable('${days.first.addDays(-10)}'),
            Variable('${days.last.addDays(10)}'),
            Variable(jsonEncode(importHashesOf(lines, accountId))),
          ],
        )
        .get();
    return [
      for (final found in rows)
        if (_db.transactionTable.map(found.data) case final row)
          KnownEntry(
            id: row.id,
            accountId: row.accountId,
            day: row.date,
            amount: Money(row.amountMinor, Currency.of(row.currency)),
            names: [
              ?found.readNullable<String>('payee_name'),
              ?row.descriptionRaw,
            ],
            payeeId: row.payeeId,
            bookedOn: row.bookedOn,
            importHash: row.importHash,
            isFromFile: row.source == EntrySource.import,
            externalRef: row.externalRef,
            original: row.originalCurrency == null
                ? null
                : Money(
                    row.originalAmountMinor!,
                    Currency.of(row.originalCurrency!),
                  ),
            fxStatus: row.fxStatus,
            // What could be one side of a transfer, and lose nothing by it.
            isAlone:
                row.transferPeerId == null &&
                row.feeOfId == null &&
                row.fxStatus == FxStatus.none &&
                !row.isReimbursable &&
                !row.isOccasional &&
                !found.read<bool>('is_needed'),
            isFixed:
                row.transferPeerId != null ||
                row.status == EntryStatus.reconciled,
            isDeleted: row.deletedAt != null,
          ),
    ];
  }
}
