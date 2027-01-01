import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/whole_json.dart';

/// A shop or a person (`LED-007`).
final class Payee {
  const new({
    required this.id,
    required this.name,
    this.usualCategoryId,
    this.aliases = const [],
  });

  final String id;
  final String name;
  final String? usualCategoryId;

  /// How the bank writes it.
  final List<String> aliases;
}

/// The new name of a payee is the one of another: they can only be merged.
final class NameTaken implements Exception {
  const new(this.by);

  /// The one that has it.
  final String by;

  @override
  String toString() => 'NameTaken';
}

final class PayeeRepository {
  const new(this._db);

  final StoreDatabase _db;

  $PayeeTableTable get _payees => _db.payeeTable;
  $PayeeAliasTableTable get _aliases => _db.payeeAliasTable;

  /// Every payee, by name.
  Stream<List<Payee>> watch() => _db.watching({_payees, _aliases}, () async {
    final aliases = <String, List<String>>{};
    final query = _db.select(_aliases)
      ..where((row) => row.deletedAt.isNull())
      ..orderBy([(row) => OrderingTerm(expression: row.id)]);
    for (final row in await query.get()) {
      aliases.putIfAbsent(row.payeeId, () => []).add(row.pattern);
    }
    return [
      for (final row in await _rows())
        Payee(
          id: row.id,
          name: row.displayName,
          usualCategoryId: row.defaultCategoryId,
          aliases: aliases[row.id] ?? const [],
        ),
    ]..sort((a, b) => foldName(a.name).compareTo(foldName(b.name)));
  });

  /// Finds the payee of a text that a bank or a shop wrote (`ENG-006`).
  Future<PayeeFinder> finder() async {
    final (aliases, payees) = (_aliases, _payees);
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

  Future<void> setUsualCategory(String id, String? categoryId, Change change) =>
      _db.transaction(() async {
        if (categoryId != null) {
          final query = _db.select(
            _db.categoryTable,
          )..where((row) => row.id.equals(categoryId) & row.deletedAt.isNull());
          if (await query.getSingleOrNull() == null) {
            throw ArgumentError.value(categoryId, 'categoryId', 'is gone');
          }
        }
        await _change(
          id,
          PayeeTableCompanion(
            defaultCategoryId: Value(categoryId),
            updatedAt: Value(change.at),
          ),
        );
      });

  /// What the user keeps to cancel what this payee takes (`OBL-005`).
  Future<void> setCancelling(
    String id, {
    required String? url,
    required String? notes,
    required Change change,
  }) {
    Value<String?> text(String? typed) {
      final clean = typed?.trim() ?? '';
      return Value(clean.isEmpty ? null : clean);
    }

    return _change(
      id,
      PayeeTableCompanion(
        cancelUrl: text(url),
        cancelNotes: text(notes),
        updatedAt: Value(change.at),
      ),
    );
  }

  /// Gives the payee the name [name].
  Future<void> rename(String id, String name, Change change) =>
      _db.transaction(() async {
        final clean = name.trim();
        if (clean.isEmpty) throw ArgumentError.value(name, 'name');
        for (final row in await _rows()) {
          if (row.id != id && foldName(row.displayName) == foldName(clean)) {
            throw NameTaken(row.id);
          }
        }
        await _change(
          id,
          PayeeTableCompanion(
            displayName: Value(clean),
            updatedAt: Value(change.at),
          ),
        );
      });

  /// Gives every transaction whose bank text is [rawText] to the payee, and
  /// remembers the text for the next ones. Returns how many there are, without
  /// the deleted ones, which follow so that an undo finds them right.
  Future<int> claim(String id, String rawText, Change change) =>
      _db.transaction(() async {
        await _row(id);
        final household = await _db.household();
        final transactions = _db.transactionTable;
        await (_db.update(transactions)..where(
              (row) =>
                  row.descriptionRaw.equals(rawText) &
                  // Nobody is paid by a loan, nor by a correction.
                  CustomExpression('NOT ${isAside('"transaction"')}'),
            ))
            .write(
              TransactionTableCompanion(
                payeeId: Value(id),
                updatedAt: Value(change.at),
              ),
            );
        await (_db.update(_aliases)..where(
              (row) =>
                  row.householdId.equals(household) &
                  row.pattern.equals(rawText) &
                  row.matchKind.equalsValue(AliasMatch.exact) &
                  row.payeeId.equals(id).not() &
                  row.deletedAt.isNull(),
            ))
            .write(
              PayeeAliasTableCompanion(
                payeeId: Value(id),
                origin: const Value(AliasOrigin.user),
                updatedAt: Value(change.at),
              ),
            );
        final known = _db.select(_aliases)
          ..where(
            (row) =>
                row.householdId.equals(household) &
                row.pattern.equals(rawText) &
                row.payeeId.equals(id) &
                row.deletedAt.isNull(),
          );
        if ((await known.get()).isEmpty) {
          await _db
              .into(_aliases)
              .insert(
                PayeeAliasRow(
                  id: change.newId(),
                  householdId: household,
                  createdAt: change.at,
                  updatedAt: change.at,
                  payeeId: id,
                  pattern: rawText,
                  matchKind: AliasMatch.exact,
                  origin: AliasOrigin.user,
                ),
              );
        }
        final count = countAll();
        final query = _db.selectOnly(transactions)
          ..addColumns([count])
          ..where(
            transactions.descriptionRaw.equals(rawText) &
                transactions.deletedAt.isNull(),
          );
        return await query.map((row) => row.read(count)!).getSingle();
      });

  /// Moves the transactions and the aliases of [from] to [into] and deletes it.
  Future<void> merge({
    required String from,
    required String into,
    required Change change,
  }) => _db.transaction(() async {
    if (from == into) throw ArgumentError.value(into, 'into', 'the same payee');
    final (old, kept) = (await _row(from), await _row(into));
    final transactions = _db.transactionTable;
    await (_db.update(
      transactions,
    )..where((row) => row.payeeId.equals(from))).write(
      TransactionTableCompanion(
        payeeId: Value(into),
        updatedAt: Value(change.at),
      ),
    );
    await (_db.update(
      _aliases,
    )..where((row) => row.payeeId.equals(from))).write(
      PayeeAliasTableCompanion(
        payeeId: Value(into),
        updatedAt: Value(change.at),
      ),
    );
    final terms = _db.seriesTermsTable;
    await (_db.update(terms)..where((row) => row.payeeId.equals(from))).write(
      SeriesTermsTableCompanion(
        payeeId: Value(into),
        updatedAt: Value(change.at),
      ),
    );
    await _change(
      into,
      PayeeTableCompanion(
        defaultCategoryId: Value(
          kept.defaultCategoryId ?? old.defaultCategoryId,
        ),
        declinedCategoryIds: Value(
          writeTexts({
            ...readTexts(kept.declinedCategoryIds),
            ...readTexts(old.declinedCategoryIds),
          }),
        ),
        cancelUrl: Value(kept.cancelUrl ?? old.cancelUrl),
        cancelNotes: Value(kept.cancelNotes ?? old.cancelNotes),
        updatedAt: Value(change.at),
      ),
    );
    await _change(
      from,
      PayeeTableCompanion(
        deletedAt: Value(change.at),
        updatedAt: Value(change.at),
      ),
    );
  });

  Future<List<PayeeRow>> _rows() =>
      (_db.select(_payees)..where((row) => row.deletedAt.isNull())).get();

  Future<PayeeRow> _row(String id) => (_db.select(
    _payees,
  )..where((row) => row.id.equals(id) & row.deletedAt.isNull())).getSingle();

  Future<void> _change(String id, PayeeTableCompanion values) async {
    final query = _db.update(_payees)
      ..where((row) => row.id.equals(id) & row.deletedAt.isNull());
    if (await query.write(values) != 1) {
      throw ArgumentError.value(id, 'id', 'no such payee');
    }
  }
}
