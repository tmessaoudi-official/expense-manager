import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/tables/receipts.dart';

export 'package:store/src/tables/receipts.dart'
    show ReceiptSource, ReceiptState;

/// The receipt is no draft any more, or the entry it was to go with was
/// deleted: nothing was written.
final class ReceiptGone implements Exception {
  const new();

  @override
  String toString() => 'ReceiptGone';
}

/// The entry has its receipt already: nothing was written.
final class HasReceipt implements Exception {
  const new();

  @override
  String toString() => 'HasReceipt';
}

/// The photo of a receipt. The file itself is sealed, beside the ledger.
typedef ReceiptPhoto = ({
  /// Its name in the folder of the photos.
  String path,
  String mime,

  /// Of the photo before it was sealed.
  String sha256,
  int size,
});

/// A receipt that was photographed.
final class KeptReceipt {
  const new _({
    required this.id,
    required this.state,
    required this.source,
    required this.lines,
    required this.photo,
    required this.isPhotoKept,
    required this.entryId,
    required this.begunAt,
  });

  final String id;
  final ReceiptState state;
  final ReceiptSource source;

  /// As the reader gave them: what is made of them is worked out again
  /// (`ENG-025`), so a better engine reads an old draft better.
  final List<String> lines;

  /// Null when the user keeps no photos.
  final ReceiptPhoto? photo;

  /// The user kept it already, with this entry or with one before.
  final bool isPhotoKept;

  /// Null while it is a draft.
  final String? entryId;
  final DateTime begunAt;
}

/// A line that was printed, and the category it was moved to.
typedef KeptLine = ({
  String label,
  Money amount,
  int? quantityMilli,
  String? categoryId,
});

/// The receipts that were photographed (`CAP-007`, `CAP-011`). A draft holds
/// the photo and what was read of it, so that it outlives the app; the entry is
/// written when the user confirms, and the receipt goes with it.
final class ReceiptRepository {
  const new(this._db);

  final StoreDatabase _db;

  $ReceiptTableTable get _receipts => _db.receiptTable;
  $AttachmentTableTable get _photos => _db.attachmentTable;
  $ReceiptLineTableTable get _lines => _db.receiptLineTable;
  $PaymentNameTableTable get _names => _db.paymentNameTable;

  /// Keeps the [photo] before anything is read of it.
  Future<String> begin(ReceiptPhoto photo, Change change) =>
      _db.transaction(() async {
        final household = await _db.household();
        final photoId = change.newId();
        await _db
            .into(_photos)
            .insert(
              AttachmentRow(
                householdId: household,
                id: photoId,
                createdAt: change.at,
                updatedAt: change.at,
                filePath: photo.path,
                mime: photo.mime,
                sha256: photo.sha256,
                byteSize: photo.size,
                kind: AttachmentKind.receipt,
              ),
            );
        final id = change.newId();
        await _db
            .into(_receipts)
            .insert(
              ReceiptRow(
                householdId: household,
                id: id,
                createdAt: change.at,
                updatedAt: change.at,
                attachmentId: photoId,
                isPhotoKept: false,
                state: ReceiptState.draft,
                reader: ReceiptSource.none,
                totalConfidenceBp: 0,
                unreadLineCount: 0,
              ),
            );
        return id;
      });

  /// Keeps the [lines] that a reader gave for the draft [id], and the [draft]
  /// that was made of them, in place of those of an earlier try.
  Future<void> keepRead(
    String id, {
    required List<String> lines,
    required ReceiptDraft draft,
    required ReceiptSource source,
    required String? languages,
    required Change change,
  }) => _db.transaction(() async {
    final row = await _draft(id);
    await _write(
      id,
      ReceiptTableCompanion(
        reader: Value(source),
        readerLanguages: Value(languages),
        textRaw: Value(lines.join('\n')),
        payeeText: Value(draft.shop),
        receiptDate: Value(draft.day),
        totalMinor: Value(draft.total?.minor.abs()),
        currency: Value(draft.currency.code),
        stampDutyMinor: Value(draft.stampDuty?.minor),
        vatLines: Value(
          _listed([
            for (final one in draft.vat)
              {'rate_bp': one.rateBp, 'amount_minor': one.amount.minor},
          ]),
        ),
        payments: Value(
          _listed([
            for (final one in draft.payments)
              {'label': one.label, 'amount_minor': one.amount.minor},
          ]),
        ),
        totalConfidenceBp: Value(draft.proof.basisPoints),
        unreadLineCount: Value(draft.unread),
        updatedAt: Value(change.at),
      ),
    );
    await _dropLines(id, change);
    await _db.batch((batch) {
      for (final (order, item) in draft.items.indexed) {
        batch.insert(
          _lines,
          ReceiptLineRow(
            householdId: row.householdId,
            id: change.newId(),
            createdAt: change.at,
            updatedAt: change.at,
            receiptId: id,
            sortOrder: order,
            labelRaw: item.label,
            quantityMilli: item.quantityMilli,
            amountMinor: item.amount.minor,
            kind: item.amount.isNegative
                ? ReceiptLineKind.discount
                : ReceiptLineKind.item,
          ),
        );
      }
    });
  });

  Future<void> _dropLines(String id, Change change) =>
      (_db.update(_lines)..where(
            (line) => line.receiptId.equals(id) & line.deletedAt.isNull(),
          ))
          .write(
            ReceiptLineTableCompanion(
              deletedAt: Value(change.at),
              updatedAt: Value(change.at),
            ),
          );

  static String? _listed(List<Map<String, Object>> some) =>
      some.isEmpty ? null : jsonEncode(some);

  /// Those that wait for the user, the newest first.
  Stream<List<KeptReceipt>> watchDrafts() =>
      _db.watching({_receipts, _photos}, () async {
        final query = _all
          ..where(_receipts.state.equalsValue(ReceiptState.draft))
          ..orderBy([
            OrderingTerm.desc(_receipts.createdAt),
            OrderingTerm.desc(_receipts.id),
          ]);
        return [for (final row in await query.get()) _of(row)];
      });

  /// Null when there is none, or it was thrown away.
  Future<KeptReceipt?> read(String id) async {
    final query = _all..where(_receipts.id.equals(id));
    final row = await query.getSingleOrNull();
    return row == null ? null : _of(row);
  }

  /// The receipt of an entry, the last one when there are several.
  Stream<KeptReceipt?> watchOf(String entryId) =>
      _db.watching({_receipts, _photos}, () async {
        final query = _all
          ..where(_receipts.transactionId.equals(entryId))
          ..orderBy([
            OrderingTerm.desc(_receipts.createdAt),
            OrderingTerm.desc(_receipts.id),
          ])
          ..limit(1);
        final row = await query.getSingleOrNull();
        return row == null ? null : _of(row);
      });

  /// What was printed on it, in its order.
  Future<List<KeptLine>> linesOf(String id) => _db.transaction(() async {
    final receipt = await (_db.select(
      _receipts,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
    if (receipt?.currency case final code?) {
      final currency = Currency.of(code);
      final query = _db.select(_lines)
        ..where((row) => row.receiptId.equals(id) & row.deletedAt.isNull())
        ..orderBy([(row) => OrderingTerm(expression: row.sortOrder)]);
      return [
        for (final row in await query.get())
          (
            label: row.labelRaw,
            amount: Money(row.amountMinor, currency),
            quantityMilli: row.quantityMilli,
            categoryId: row.categoryId,
          ),
      ];
    }
    return const [];
  });

  /// The payments of the ledger that may be this purchase, the likeliest first
  /// (`ENG-006` rule 9). One that has its receipt is another purchase.
  Future<List<PaidAlready>> alreadyPaid({
    required Day day,
    required Money total,
    String? shop,
    List<Money> ways = const [],
  }) => _db.transaction(() async {
    final entries = await EntryRepository(_db).readAll(
      from: day.addDays(-receiptReach.before),
      to: day.addDays(receiptReach.after),
    );
    final some = paidAlready(
      entries.whereType<Payment>().where((one) => !one.isAside),
      day: day,
      total: total,
      shop: shop,
      ways: ways,
    );
    final taken = await _withReceipt([for (final one in some) one.entry.id!]);
    return [
      for (final one in some)
        if (!taken.contains(one.entry.id)) one,
    ];
  });

  /// The account that each of [labels] stands for, as the user said on an
  /// earlier receipt. A name that says nothing, or an account that was put
  /// away, is left out.
  Future<Map<String, String>> accountsOf(Iterable<String> labels) =>
      _db.transaction(() async {
        final accounts = _db.accountTable;
        final query = _db.select(_names).join([
          innerJoin(
            accounts,
            accounts.id.equalsExp(_names.accountId) &
                accounts.deletedAt.isNull() &
                accounts.archivedAt.isNull(),
            useColumns: false,
          ),
        ])..where(_names.deletedAt.isNull());
        final known = {
          for (final row in await query.get())
            row.readTable(_names).nameKey: row.readTable(_names).accountId,
        };
        return {
          for (final label in labels) label: ?known[paymentNameKey(label)],
        };
      });

  /// Binds the draft [id] to the entry [entryId], which was just written in the
  /// same transaction or was there before. Gives the photo to delete once this
  /// is done, when the user keeps none.
  ///
  /// [day] is the one the user confirmed on the receipt; without it the printed
  /// one stays, for the bank may date the entry later. [accounts] says whose
  /// name each way to pay is, to propose it next time; [moved] which lines, by
  /// their order, went to another category.
  Future<String?> attach(
    String id,
    String entryId,
    Change change, {
    required bool keepsPhoto,
    Day? day,
    Map<String, String> accounts = const {},
    Map<int, String> moved = const {},
  }) => _db.transaction(() async {
    final row = await _draft(id);
    final entry = await EntryRepository(_db).read(entryId);
    if (entry is! Payment) throw const ReceiptGone();
    if ((await _withReceipt([entryId])).isNotEmpty) throw const HasReceipt();
    await _remember(accounts, change);
    // What was moved when it was on another entry is said again, or not.
    await (_db.update(_lines)..where(
          (line) =>
              line.receiptId.equals(id) &
              line.categoryId.isNotNull() &
              line.deletedAt.isNull(),
        ))
        .write(
          ReceiptLineTableCompanion(
            categoryId: const Value(null),
            updatedAt: Value(change.at),
          ),
        );
    for (final MapEntry(key: order, value: categoryId) in moved.entries) {
      await (_db.update(_lines)..where(
            (line) =>
                line.receiptId.equals(id) &
                line.sortOrder.equals(order) &
                line.deletedAt.isNull(),
          ))
          .write(
            ReceiptLineTableCompanion(
              categoryId: Value(categoryId),
              updatedAt: Value(change.at),
            ),
          );
    }
    return await _bind(
      row,
      entry,
      change,
      keepsPhoto: keepsPhoto,
      day: day ?? row.receiptDate ?? entry.day,
    );
  });

  /// Throws the draft [id] away, and gives its photo to delete. Does nothing
  /// when it is no draft any more.
  Future<String?> discard(String id, Change change) =>
      _db.transaction(() async {
        final row = await _draftOrNull(id);
        if (row == null) return null;
        await _write(
          id,
          ReceiptTableCompanion(
            state: const Value(ReceiptState.discarded),
            attachmentId: const Value(null),
            deletedAt: Value(change.at),
            updatedAt: Value(change.at),
          ),
        );
        return await _dropPhoto(row.attachmentId, change);
      });

  /// Makes a draft of [id] again, once the entry it went with is undone: the
  /// paper may be gone. Does nothing while that entry is there.
  Future<void> release(String id, Change change) => _db.transaction(() async {
    final row = await _savedOrNull(id);
    if (row?.transactionId case final entryId?
        when await EntryRepository(_db).read(entryId) == null) {
      await _free(row!, change);
    }
  });

  /// Takes the receipt [id] off its entry, which stays as it is: it waits again
  /// as a draft. Does nothing when it is on none.
  Future<void> detach(String id, Change change) => _db.transaction(() async {
    final row = await _savedOrNull(id);
    if (row != null) await _free(row, change);
  });

  Future<ReceiptRow?> _savedOrNull(String id) =>
      (_db.select(_receipts)..where(
            (row) =>
                row.id.equals(id) &
                row.deletedAt.isNull() &
                row.state.equalsValue(ReceiptState.saved),
          ))
          .getSingleOrNull();

  Future<void> _free(ReceiptRow row, Change change) async {
    await _write(
      row.id,
      ReceiptTableCompanion(
        state: const Value(ReceiptState.draft),
        transactionId: const Value(null),
        updatedAt: Value(change.at),
      ),
    );
    await (_db.update(
      _photos,
    )..where((photo) => photo.id.equalsNullable(row.attachmentId))).write(
      AttachmentTableCompanion(
        transactionId: const Value(null),
        updatedAt: Value(change.at),
      ),
    );
  }

  /// The entries that have a receipt.
  Stream<Set<String>> watchEntries() => _db.watching({_receipts}, () async {
    final query = _db.selectOnly(_receipts)
      ..addColumns([_receipts.transactionId])
      ..where(
        _receipts.deletedAt.isNull() & _receipts.transactionId.isNotNull(),
      );
    return {
      for (final row in await query.get()) row.read(_receipts.transactionId)!,
    };
  });

  Stream<Set<String>> watchPhotosInUse() =>
      _db.watching({_photos}, photosInUse);

  /// The files that a receipt still names: any other one in the folder of the
  /// photos was left behind. An entry that was deleted keeps its own, for its
  /// deletion can be undone.
  Future<Set<String>> photosInUse() async {
    final query = _db.selectOnly(_photos)
      ..addColumns([_photos.filePath])
      ..where(_photos.deletedAt.isNull());
    return {for (final row in await query.get()) row.read(_photos.filePath)!};
  }

  JoinedSelectStatement<HasResultSet, Object?> get _all =>
      _db.select(_receipts).join([
        leftOuterJoin(
          _photos,
          _photos.id.equalsExp(_receipts.attachmentId) &
              _photos.deletedAt.isNull(),
        ),
      ])..where(_receipts.deletedAt.isNull());

  KeptReceipt _of(TypedResult result) {
    final row = result.readTable(_receipts);
    final photo = result.readTableOrNull(_photos);
    return KeptReceipt._(
      id: row.id,
      state: row.state,
      source: row.reader,
      lines: row.textRaw?.split('\n') ?? const [],
      photo: photo == null
          ? null
          : (
              path: photo.filePath,
              mime: photo.mime,
              sha256: photo.sha256,
              size: photo.byteSize,
            ),
      isPhotoKept: row.isPhotoKept,
      entryId: row.transactionId,
      begunAt: row.createdAt,
    );
  }

  Future<ReceiptRow?> _draftOrNull(String id) =>
      (_db.select(_receipts)..where(
            (row) =>
                row.id.equals(id) &
                row.deletedAt.isNull() &
                row.state.equalsValue(ReceiptState.draft),
          ))
          .getSingleOrNull();

  /// Those of [entries] that have a receipt.
  Future<Set<String?>> _withReceipt(List<String> entries) async {
    final query = _db.selectOnly(_receipts)
      ..addColumns([_receipts.transactionId])
      ..where(
        _receipts.deletedAt.isNull() & _receipts.transactionId.isIn(entries),
      );
    return {
      for (final row in await query.get()) row.read(_receipts.transactionId),
    };
  }

  Future<ReceiptRow> _draft(String id) async =>
      await _draftOrNull(id) ?? (throw const ReceiptGone());

  Future<void> _write(String id, ReceiptTableCompanion values) =>
      (_db.update(_receipts)..where((row) => row.id.equals(id))).write(values);

  Future<String?> _bind(
    ReceiptRow row,
    Payment entry,
    Change change, {
    required bool keepsPhoto,
    required Day day,
  }) async {
    final (id, entryId) = (row.id, entry.id!);
    // What the shop asked for is what it printed.
    final total = entry.foreign?.original ?? entry.amount;
    // What was read as euros is no sum of dinars.
    final isOther = row.currency != total.currency.code;
    if (isOther) await _dropLines(id, change);
    await _write(
      id,
      ReceiptTableCompanion(
        state: const Value(ReceiptState.saved),
        transactionId: Value(entryId),
        attachmentId: keepsPhoto ? const Value.absent() : const Value(null),
        isPhotoKept: Value(keepsPhoto),
        totalMinor: Value(total.minor.abs()),
        currency: Value(total.currency.code),
        receiptDate: Value(day),
        stampDutyMinor: isOther ? const Value(null) : const Value.absent(),
        vatLines: isOther ? const Value(null) : const Value.absent(),
        payments: isOther ? const Value(null) : const Value.absent(),
        updatedAt: Value(change.at),
      ),
    );
    if (!keepsPhoto) return await _dropPhoto(row.attachmentId, change);
    await (_db.update(
      _photos,
    )..where((photo) => photo.id.equalsNullable(row.attachmentId))).write(
      AttachmentTableCompanion(
        transactionId: Value(entryId),
        updatedAt: Value(change.at),
      ),
    );
    return null;
  }

  Future<String?> _dropPhoto(String? photoId, Change change) async {
    if (photoId == null) return null;
    final rows =
        await (_db.update(
          _photos,
        )..where((photo) => photo.id.equals(photoId))).writeReturning(
          AttachmentTableCompanion(
            deletedAt: Value(change.at),
            updatedAt: Value(change.at),
          ),
        );
    return rows.firstOrNull?.filePath;
  }

  Future<void> _remember(Map<String, String> accounts, Change change) async {
    final household = await _db.household();
    for (final MapEntry(key: label, value: accountId) in accounts.entries) {
      final key = paymentNameKey(label);
      if (key.isEmpty) continue;
      final known =
          await (_db.update(_names)..where(
                (row) => row.nameKey.equals(key) & row.deletedAt.isNull(),
              ))
              .write(
                PaymentNameTableCompanion(
                  accountId: Value(accountId),
                  updatedAt: Value(change.at),
                ),
              );
      if (known > 0) continue;
      await _db
          .into(_names)
          .insert(
            PaymentNameRow(
              householdId: household,
              id: change.newId(),
              createdAt: change.at,
              updatedAt: change.at,
              nameKey: key,
              accountId: accountId,
            ),
          );
    }
  }
}
