import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/search.dart';
import 'package:store/src/repositories/settling.dart';
import 'package:store/src/whole_json.dart';

/// Here its name is that of a method.
const StartingCategory _unexplained = unexplainedCategory;

const _fee =
    't.id IN (SELECT fee_of_id FROM "transaction" '
    'WHERE fee_of_id IS NOT NULL AND deleted_at IS NULL)';
const _repays =
    'EXISTS (SELECT 1 FROM "transaction" o '
    'WHERE o.id = t.repays_transaction_id AND o.deleted_at IS NULL)';
const _repaid =
    't.id IN (SELECT repays_transaction_id FROM "transaction" '
    'WHERE repays_transaction_id IS NOT NULL AND deleted_at IS NULL)';
const _counted =
    't.id IN (SELECT adjustment_transaction_id FROM cash_count '
    'WHERE adjustment_transaction_id IS NOT NULL)';
const _ofSeries =
    't.id IN (SELECT m.matched_transaction_id FROM occurrence m '
    'JOIN series s ON s.id = m.series_id AND s.deleted_at IS NULL '
    'WHERE m.matched_transaction_id IS NOT NULL AND m.deleted_at IS NULL)';
const _mayBeOfSeries =
    'EXISTS (SELECT 1 FROM series_terms a '
    'JOIN series s ON s.id = a.series_id AND s.deleted_at IS NULL '
    'WHERE a.payee_id = t.payee_id AND a.account_id = t.account_id '
    'AND a.deleted_at IS NULL)';

const _covered =
    'EXISTS (SELECT 1 FROM "transaction" c WHERE c.rest_of_id = t.id '
    'AND c.deleted_at IS NULL)';

final String _inEvent = isInEvent('t');

const _takesOff = '(t.expires_on IS NOT NULL AND t.amount_minor < 0)';

/// What the row `t` may have that a transfer can not hold: a fee, a repayment,
/// a count of the cash that wrote it, a date of a series, given by the user or
/// that it can settle by itself, another account that covers a part of it,
/// money that nobody used in time and that it takes off (`ENG-006` rule 8), or
/// an event.
final List<String> held = [
  _fee,
  _repays,
  _repaid,
  _counted,
  _ofSeries,
  _mayBeOfSeries,
  _covered,
  _takesOff,
  _inEvent,
];

/// Whether the row `t` has something of [held].
final String holdsMore = '(${held.join(' OR ')})';

const _paidZakat =
    't.id IN (SELECT paid_transaction_id FROM zakat_record '
    'WHERE paid_transaction_id IS NOT NULL AND deleted_at IS NULL)';

/// What an entry is, or is linked to, that no loan can be (`LED-020`).
enum LoanBar { repayment, bill, covered, fee, zakat, counted, passed }

const Map<LoanBar, String> _bars = {
  LoanBar.repayment: '($_repays OR $_repaid)',
  LoanBar.bill: _ofSeries,
  LoanBar.covered: '(t.rest_of_id IS NOT NULL OR $_covered)',
  LoanBar.fee: '(t.fee_of_id IS NOT NULL OR $_fee)',
  LoanBar.zakat: _paidZakat,
  LoanBar.counted: _counted,
  LoanBar.passed: _takesOff,
};

const _peer = 'transfer_peer_id';

/// The words of each of two entries, when joining them made both have those of
/// both.
const keptNote = 'note';
const keptTags = 'tags';

/// Whether the user wanted to come back to each, and how it was paid.
const _review = 'is_to_review';
const _card = 'is_by_card';

/// The account that what was said of the card was about.
const _cardOf = 'card_account_id';

/// The row that [merge] made the other side of its row. Null when it completed
/// the row, and joined nothing.
String? peerJoinedBy(ImportMergeRow merge) =>
    readWholeJson(merge.written)[_peer] as String?;

/// Two rows of the ledger made one transfer, and two again. Each keeps its row
/// and what its bank said of it. A transfer has no parts: they are hidden, and
/// remembered.
extension JoinedRows on StoreDatabase {
  /// Whether the row [id] was lent or borrowed.
  Future<bool> isOfLoan(String id) async {
    final row = await customSelect(
      'SELECT 1 FROM "transaction" t WHERE t.id = ? AND ${isLoan('t')}',
      variables: [Variable(id)],
    ).getSingleOrNull();
    return row != null;
  }

  /// What is linked to the row [id] and keeps it from being a loan. A date of
  /// a series that it settles by itself is written nowhere: it is not told.
  Future<Set<LoanBar>> whyNoLoan(String id) async {
    final bars = [
      for (final MapEntry(:key, :value) in _bars.entries)
        '$value AS ${key.name}',
    ];
    final row = await customSelect(
      'SELECT ${bars.join(', ')} FROM "transaction" t WHERE t.id = ?',
      variables: [Variable(id)],
    ).getSingleOrNull();
    return {
      for (final bar in LoanBar.values)
        if (row?.read<bool>(bar.name) ?? false) bar,
    };
  }

  /// The built-in category of what only changes pocket, and of a loan.
  Future<String> transferCategory() async {
    final row =
        await (select(categoryTable)..where(
              (row) =>
                  row.systemKey.equalsValue(SystemCategory.transfer) &
                  row.deletedAt.isNull(),
            ))
            .getSingle();
    return row.id;
  }

  /// The built-in category of what only corrected a balance. Null until there
  /// is such a thing.
  Future<String?> unexplainedCategory() async {
    final row =
        await (select(categoryTable)..where(
              (row) =>
                  row.systemKey.equalsValue(SystemCategory.unexplained) &
                  row.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    return row?.id;
  }

  /// Makes [unexplainedCategory], which no list offers: it stands beside that
  /// of transfers.
  Future<String> makeUnexplained(
    Change change, {
    required String language,
  }) async {
    final beside = await transferCategory();
    final transfer = await (select(
      categoryTable,
    )..where((row) => row.id.equals(beside))).getSingle();
    const made = _unexplained;
    final id = change.newId();
    await into(categoryTable).insert(
      CategoryRow(
        id: id,
        householdId: transfer.householdId,
        createdAt: change.at,
        updatedAt: change.at,
        parentId: transfer.parentId,
        name: startingCategoryName(made.key, language)!,
        nameKey: made.key,
        kind: transfer.kind,
        nature: made.nature,
        icon: 'other',
        colour: transfer.colour,
        sortOrder: transfer.sortOrder,
        systemKey: made.system,
      ),
    );
    return id;
  }

  Future<void> insertMerge(
    String id, {
    required Map<String, Object?> former,
    required Map<String, Object?> written,
    required Change change,
    String? batch,
    String? previousId,
  }) async {
    await into(importMergeTable).insert(
      ImportMergeRow(
        id: change.newId(),
        householdId: await household(),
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

  /// What was changed in the row [id], by imports and by joining it.
  Future<List<ImportMergeRow>> mergesOf(String id) =>
      (select(importMergeTable)..where(
            (row) => row.transactionId.equals(id) & row.deletedAt.isNull(),
          ))
          .get();

  /// The parts of the row [id].
  Future<List<Map<String, Object?>>> partsOf(String id) async {
    final parts = await customSelect(
      'SELECT id, amount_minor AS amount, original_amount_minor AS original '
      'FROM transaction_split WHERE transaction_id = ? '
      'AND deleted_at IS NULL ORDER BY id',
      variables: [Variable(id)],
    ).get();
    return [for (final part in parts) part.data];
  }

  /// [former] and [written] are what else was changed in the two, by row.
  Future<void> joinRows(
    String id,
    String peerId, {
    required Change change,
    String? batch,
    Map<String, Map<String, Object?>> former = const {},
    Map<String, Object?> written = const {},
  }) async {
    final rows = {
      for (final row in await (select(
        transactionTable,
      )..where((row) => row.id.isIn([id, peerId]))).get())
        row.id: row,
    };
    final isToReview = rows.values.any((row) => row.isToReview);
    for (final (row, other) in [(id, peerId), (peerId, id)]) {
      await insertMerge(
        row,
        batch: batch,
        former: {
          _peer: null,
          'splits': await partsOf(row),
          _review: rows[row]!.isToReview,
          _card: rows[row]!.isByCard,
          _cardOf: rows[row]!.accountId,
          ...?former[row],
        },
        written: {
          _peer: other,
          'splits': const <Object?>[],
          _review: isToReview,
          ...written,
        },
        change: change,
      );
      await putPartsAside(row, change);
      await setPeer(row, other, change, isToReview: isToReview);
    }
  }

  Future<void> putPartsAside(String id, Change change) =>
      (update(transactionSplitTable)..where(
            (part) => part.transactionId.equals(id) & part.deletedAt.isNull(),
          ))
          .write(
            TransactionSplitTableCompanion(
              deletedAt: Value(change.at),
              updatedAt: Value(change.at),
            ),
          );

  /// No card pays a side of a transfer.
  Future<void> setPeer(
    String id,
    String? peer,
    Change change, {
    bool? isToReview,
    bool? isByCard,
  }) => (update(transactionTable)..where((row) => row.id.equals(id))).write(
    TransactionTableCompanion(
      transferPeerId: Value(peer),
      isToReview: Value.absentIfNull(isToReview),
      isByCard: Value(peer == null ? isByCard : null),
      updatedAt: Value(change.at),
    ),
  );

  /// Each of [sides], both rows of each transfer, is a payment again. Both keep
  /// the mark of the transfer, unless this [isUndo] and nobody changed it.
  Future<void> partRows(
    Set<String> sides,
    Change change, {
    required bool isUndo,
  }) async {
    for (final side in sides) {
      final merge = (await mergesOf(side))
          .singleWhere((merge) => peerJoinedBy(merge) != null);
      final (former, written) = (
        readWholeJson(merge.former),
        readWholeJson(merge.written),
      );
      for (final part in former['splits']! as List<Object?>) {
        final {'id': id!} = part! as Map<String, Object?>;
        await (update(
          transactionSplitTable,
        )..where((row) => row.id.equals(id as String))).write(
          TransactionSplitTableCompanion(
            deletedAt: const Value(null),
            updatedAt: Value(change.at),
          ),
        );
      }
      final row = await (select(
        transactionTable,
      )..where((row) => row.id.equals(side))).getSingle();
      // The user may have corrected the transfer since.
      await rescaleSplits(
        side,
        Money(row.amountMinor, Currency.of(row.currency)),
        change: change,
        original: null,
      );
      await setPeer(
        side,
        null,
        change,
        isToReview: isUndo && row.isToReview == written[_review]
            ? former[_review] as bool?
            : null,
        // The user may have turned it round since, or changed its account.
        isByCard: row.amountMinor < 0 && row.accountId == former[_cardOf]
            ? former[_card] as bool?
            : null,
      );
      if (row.amountMinor > 0) await _forNobody(side, change);
      await _giveBackWords(merge, change);
      // Those deleted with the row too: they must not come back with it.
      await (update(
        conversionTable,
      )..where((row) => row.legOutId.equals(side))).write(
        ConversionTableCompanion(
          deletedAt: Value(change.at),
          updatedAt: Value(change.at),
        ),
      );
      await (update(
        importMergeTable,
      )..where((row) => row.id.equals(merge.id))).write(
        ImportMergeTableCompanion(
          deletedAt: Value(change.at),
          updatedAt: Value(change.at),
        ),
      );
    }
  }

  /// The expense [id] is money that came in since its transfer was turned
  /// round: it was paid for no one (`LED-016`), and is in no event (`LED-021`).
  Future<void> _forNobody(String id, Change change) async {
    await (update(transactionSplitTable)..where(
          (part) =>
              part.transactionId.equals(id) &
              part.personId.isNotNull() &
              part.deletedAt.isNull(),
        ))
        .write(
          TransactionSplitTableCompanion(
            personId: const Value(null),
            updatedAt: Value(change.at),
          ),
        );
    await (update(transactionTable)..where((row) => row.id.equals(id))).write(
      const TransactionTableCompanion(eventId: Value(null)),
    );
  }

  /// Its own note, and its own tags, unless the user changed that of the
  /// transfer.
  Future<void> _giveBackWords(ImportMergeRow merge, Change change) async {
    final (former, written) = (
      readWholeJson(merge.former),
      readWholeJson(merge.written),
    );
    if (!former.containsKey(keptNote)) return;
    final now = await wordsOf(merge.transactionId);
    final hasItsNote = now.note == written[keptNote];
    final hasItsTags =
        jsonEncode([...now.tags]..sort()) ==
        jsonEncode(_texts(written[keptTags])..sort());
    if (!hasItsNote && !hasItsTags) return;
    await writeWords(
      merge.transactionId,
      hasItsNote ? former[keptNote] as String? : now.note,
      hasItsTags ? _texts(former[keptTags]).toSet() : now.tags,
      change,
    );
  }

  static List<String> _texts(Object? list) => [
    for (final text in list! as List<Object?>) text! as String,
  ];

  /// The note and the tags of the row [id], deleted or not.
  Future<({String? note, Set<String> tags})> wordsOf(String id) async {
    final row = await (select(
      transactionTable,
    )..where((row) => row.id.equals(id))).getSingle();
    final tags = await customSelect(
      'SELECT g.name FROM transaction_tag l JOIN tag g ON g.id = l.tag_id '
      'WHERE l.transaction_id = ? AND l.deleted_at IS NULL',
      variables: [Variable(id)],
    ).get();
    return (
      note: row.note,
      tags: {for (final tag in tags) tag.read<String>('name')},
    );
  }

  /// Gives the row [id] this note and these tags, and nothing else.
  Future<void> writeWords(
    String id,
    String? note,
    Set<String> tags,
    Change change,
  ) async {
    final row = await (select(
      transactionTable,
    )..where((row) => row.id.equals(id))).getSingle();
    await (update(transactionTable)..where((row) => row.id.equals(id))).write(
      TransactionTableCompanion(
        note: Value(note),
        searchText: Value(
          searchTextOf(
            note: note,
            rawText: row.descriptionRaw,
            formerCategory: row.formerCategory,
          ),
        ),
        updatedAt: Value(change.at),
      ),
    );
    await EntryRepository(this).writeTags(id, tags, change);
  }
}
