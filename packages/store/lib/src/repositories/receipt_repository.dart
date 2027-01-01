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

/// The line is a part of the entry: what it cost is corrected there. Nothing
/// was written.
final class LineInEntry implements Exception {
  const new();

  @override
  String toString() => 'LineInEntry';
}

/// A line that was printed, and the category it was moved to.
typedef KeptLine = ({
  /// The name the user gave it, or else [known], or else [read].
  String label,

  /// The name that the user gave it. Null when they said nothing.
  String? said,

  /// The name that the user gave to the same text on another receipt of the
  /// shop that the entry is at (`CAP-007` acceptance 13). Null when there is
  /// none, when it is what was read, and when they named this one.
  String? known,

  /// The name as it was read; then as it is printed, with what cannot be one.
  String read,
  String printed,
  Money amount,

  /// What was read, when the user said another amount.
  Money? amountRead,
  int? quantityMilli,

  /// What is counted, and the price of one: null once the amount is another.
  ReceiptUnit? unit,
  Decimal? unitPrice,
  String? categoryId,
});

const ItemSaid _nothingSaid = (name: null, amount: null);

/// What the user said of a line that prints this, and was read as that.
typedef _Said = ({String printed, Money? read, ItemSaid said});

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
  /// that was made of them, in place of those of an earlier try. What the user
  /// said of a line stays with the one that prints the same: its name, and its
  /// amount when the same was read.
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
    final now = await _saidOf(row);
    final said = [
      ...now,
      ...await _namedBefore(row, {for (final one in now) one.printed}),
    ];
    await _dropLines(id, change);
    await _db.batch((batch) {
      for (final (order, item) in draft.items.indexed) {
        final own = _takeSaid(said, item);
        final amount = own?.amount;
        batch.insert(
          _lines,
          ReceiptLineRow(
            householdId: row.householdId,
            id: change.newId(),
            createdAt: change.at,
            updatedAt: change.at,
            receiptId: id,
            sortOrder: order,
            labelRaw: item.printed,
            label: item.label == item.printed ? null : item.label,
            labelSaid: own?.name,
            quantityMilli: item.quantityMilli,
            amountMinor: (amount ?? item.amount).minor,
            amountReadMinor: amount == null ? null : item.amount.minor,
            unit: switch (item.unit) {
              final unit? => ReceiptLineUnit.values[unit.index],
              null => null,
            },
            unitPrice: item.unitPrice?.toString(),
            kind: item.amount.isNegative
                ? ReceiptLineKind.discount
                : ReceiptLineKind.item,
          ),
        );
      }
    });
  });

  /// The names that the user gave to lines that [receipt] had before, those of
  /// [now] left out: read in another currency it has fewer of them, or none,
  /// and then it is read in its own again. What they cost was of a currency
  /// that is not known any more.
  Future<List<_Said>> _namedBefore(ReceiptRow receipt, Set<String> now) async {
    final gone =
        await (_db.select(_lines)
              ..where(
                (row) =>
                    row.receiptId.equals(receipt.id) &
                    row.deletedAt.isNotNull(),
              )
              ..orderBy([
                (row) => OrderingTerm.desc(row.deletedAt),
                (row) => OrderingTerm(expression: row.sortOrder),
              ]))
            .get();
    // Of each text, the last time that it was read.
    final last = <String, DateTime>{};
    for (final row in gone) {
      last.putIfAbsent(row.labelRaw, () => row.deletedAt!);
    }
    return [
      for (final row in gone)
        if (!now.contains(row.labelRaw) && last[row.labelRaw] == row.deletedAt)
          (
            printed: row.labelRaw,
            read: null,
            said: (name: row.labelSaid, amount: null),
          ),
    ];
  }

  /// What the user said of the lines of [receipt], in their order.
  Future<List<_Said>> _saidOf(ReceiptRow receipt) async => [
    if (receipt.currency case final code?)
      for (final row in await _linesIn(receipt.id))
        (
          printed: row.labelRaw,
          read: Money(
            row.amountReadMinor ?? row.amountMinor,
            Currency.of(code),
          ),
          said: (
            name: row.labelSaid,
            amount: row.amountReadMinor == null
                ? null
                : Money(row.amountMinor, Currency.of(code)),
          ),
        ),
  ];

  /// The first of [some] that prints what [item] does, which is then taken:
  /// the next line of that name has its own.
  static ItemSaid? _takeSaid(List<_Said> some, ReceiptItem item) {
    final at = some.indexWhere((one) => one.printed == item.printed);
    if (at < 0) return null;
    final (printed: _, :read, :said) = some.removeAt(at);
    return read == item.amount ? said : (name: said.name, amount: null);
  }

  Future<List<ReceiptLineRow>> _linesIn(String id) =>
      (_db.select(_lines)
            ..where((row) => row.receiptId.equals(id) & row.deletedAt.isNull())
            ..orderBy([(row) => OrderingTerm(expression: row.sortOrder)]))
          .get();

  /// What the user said of the lines of [id], each by its order.
  Future<Map<int, ItemSaid>> saidOf(String id) => _db.transaction(() async {
    final receipt = await (_db.select(
      _receipts,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
    return {
      if (receipt != null)
        for (final (order, one) in (await _saidOf(receipt)).indexed)
          if (one.said != _nothingSaid) order: one.said,
    };
  });

  /// Keeps what the user [said] of the line of that [order], in place of what
  /// they said before: a draft or not. Throws [LineInEntry], and writes
  /// nothing, where the entry holds what it cost.
  Future<void> say(String id, int order, ItemSaid said, Change change) =>
      _db.transaction(() async {
        final receipt =
            await (_db.select(_receipts)
                  ..where((row) => row.id.equals(id) & row.deletedAt.isNull()))
                .getSingleOrNull();
        final row = (await _linesIn(id))
            .where((row) => row.sortOrder == order)
            .firstOrNull;
        if (receipt == null || row == null) throw const ReceiptGone();
        final read = row.amountReadMinor ?? row.amountMinor;
        final amount = said.amount?.minor ?? read;
        if (amount != row.amountMinor && row.categoryId != null) {
          throw const LineInEntry();
        }
        await (_db.update(
          _lines,
        )..where((line) => line.id.equals(row.id))).write(
          ReceiptLineTableCompanion(
            labelSaid: Value(said.name),
            amountMinor: Value(amount),
            amountReadMinor: Value(amount == read ? null : read),
            updatedAt: Value(change.at),
          ),
        );
      });

  /// The names that the user gave to lines that print one of [printed], on
  /// other receipts of the payee [payeeId] than [of]. The last one said wins.
  Future<Map<String, String>> namesAt(
    String payeeId,
    Iterable<String> printed, {
    String? of,
  }) async {
    final entries = _db.transactionTable;
    final query =
        _db.select(_lines).join([
            innerJoin(
              _receipts,
              _receipts.id.equalsExp(_lines.receiptId) &
                  _receipts.deletedAt.isNull() &
                  _receipts.state.equalsValue(ReceiptState.saved),
              useColumns: false,
            ),
            innerJoin(
              entries,
              entries.id.equalsExp(_receipts.transactionId) &
                  entries.deletedAt.isNull() &
                  entries.payeeId.equals(payeeId),
              useColumns: false,
            ),
          ])
          ..where(
            _lines.deletedAt.isNull() &
                _lines.labelSaid.isNotNull() &
                (of == null
                    ? const Constant(true)
                    : _lines.receiptId.equals(of).not()),
          )
          ..orderBy([OrderingTerm.asc(_lines.updatedAt)]);
    final known = {
      for (final result in await query.get())
        printedKey(result.readTable(_lines).labelRaw): result
            .readTable(_lines)
            .labelSaid!,
    };
    return {for (final one in printed) one: ?known[printedKey(one)]};
  }

  /// The names said before of [lines], at the payee of the entry of [receipt]:
  /// none for a draft, whose payee may still be another.
  Future<Map<String, String>> _namesAtItsShop(
    ReceiptRow receipt,
    List<ReceiptLineRow> lines,
  ) async {
    final entryId = receipt.transactionId;
    if (receipt.state != ReceiptState.saved || entryId == null) return const {};
    final entry = await (_db.select(
      _db.transactionTable,
    )..where((row) => row.id.equals(entryId))).getSingleOrNull();
    return switch (entry?.payeeId) {
      final payeeId? => await namesAt(payeeId, [
        for (final one in lines) one.labelRaw,
      ], of: receipt.id),
      null => const {},
    };
  }

  /// The payee of the shop that prints [keys], as the user named it on an
  /// earlier receipt (`ENG-025` rule 18).
  Future<String?> payeeOf(List<ShopKey> keys, {required bool isNamed}) =>
      _db.transaction(() async {
        if (keys.isEmpty) return null;
        const digits =
            "instr(replace(replace(replace(replace(r.text_raw, ' ', ''), "
            "char(160), ''), '.', ''), '-', ''), ?)";
        final rows = await _db
            .customSelect(
              'SELECT r.text_raw, r.payee_text, p.id, '
              'p.display_name AS name '
              'FROM receipt r '
              'JOIN "transaction" t ON t.id = r.transaction_id '
              'AND t.deleted_at IS NULL '
              'JOIN payee p ON p.id = t.payee_id AND p.deleted_at IS NULL '
              "WHERE r.state = 'saved' AND r.deleted_at IS NULL AND ("
              "${List.filled(keys.length, '$digits > 0').join(' OR ')}) "
              'ORDER BY r.created_at DESC, r.id DESC',
              variables: [
                // "+33 4 67" and "04 67" are one telephone.
                for (final key in keys)
                  Variable(
                    key.kind == ShopKeyKind.phone && key.digits.startsWith('0')
                        ? key.digits.substring(1)
                        : key.digits,
                  ),
              ],
              readsFrom: {_receipts, _db.transactionTable, _db.payeeTable},
            )
            .get();
        return shopSaidBefore(keys, [
          for (final row in rows)
            (
              keys: shopKeysOf(row.read<String>('text_raw').split('\n')),
              read: row.read<String?>('payee_text'),
              payeeId: row.read<String>('id'),
              payee: row.read<String>('name'),
            ),
        ], isNamed: isNamed);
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
      final rows = await _linesIn(id);
      final names = await _namesAtItsShop(receipt!, rows);
      String? known(ReceiptLineRow row) => switch (names[row.labelRaw]) {
        final name?
            when row.labelSaid == null && name != (row.label ?? row.labelRaw) =>
          name,
        _ => null,
      };
      return [
        for (final row in rows)
          (
            label: row.labelSaid ?? known(row) ?? row.label ?? row.labelRaw,
            said: row.labelSaid,
            known: known(row),
            read: row.label ?? row.labelRaw,
            printed: row.labelRaw,
            amount: Money(row.amountMinor, currency),
            amountRead: switch (row.amountReadMinor) {
              final minor? => Money(minor, currency),
              null => null,
            },
            quantityMilli: row.quantityMilli,
            unit: switch (row.unit) {
              final unit? when row.amountReadMinor == null =>
                ReceiptUnit.values[unit.index],
              _ => null,
            },
            unitPrice: switch (row.unitPrice) {
              final price? when row.amountReadMinor == null => Decimal.parse(
                price,
              ),
              _ => null,
            },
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
