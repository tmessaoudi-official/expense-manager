import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/payee_repository.dart';

/// Money was lent to this one or borrowed from them: without the name, nobody
/// would know who owes what (`LED-020` acceptance 11).
final class NameInLoans implements Exception {
  const new();

  @override
  String toString() => 'NameInLoans';
}

/// Someone an expense was paid for (`LED-016`), and where that was.
final class PaidFor {
  const new({
    required this.id,
    required this.name,
    this.entries = 0,
    this.isInLoans = false,
    this.lastDay,
    this.lastDayAt = const {},
  });

  final String id;
  final String name;

  /// How many expenses have a part with this name.
  final int entries;

  /// Something was lent to or borrowed from them (`LED-020`), deleted or not:
  /// the name cannot be removed.
  final bool isInLoans;

  /// The last day one was paid, and the last one at each payee.
  final Day? lastDay;
  final Map<String, Day> lastDayAt;
}

/// The names of [all] in the order they are offered: those used at [payeeId]
/// first, the latest first, then the others in the same way.
List<PaidFor> offeredAt(String? payeeId, List<PaidFor> all) {
  int latestFirst(Day? a, Day? b) => switch ((a, b)) {
    (null, null) => 0,
    (null, _) => 1,
    (_, null) => -1,
    (final a?, final b?) => b.compareTo(a),
  };
  return [...all]..sort((a, b) {
    final here = latestFirst(a.lastDayAt[payeeId], b.lastDayAt[payeeId]);
    if (here != 0) return here;
    final anywhere = latestFirst(a.lastDay, b.lastDay);
    if (anywhere != 0) return anywhere;
    return foldName(a.name).compareTo(foldName(b.name));
  });
}

final class PeopleRepository {
  const new(this._db);

  final StoreDatabase _db;

  $PersonTableTable get _people => _db.personTable;

  /// Every name, in alphabetical order.
  Stream<List<PaidFor>> watch() => _db.watching(
    {
      _people,
      _db.transactionSplitTable,
      _db.transactionTable,
      _db.loanChangeTable,
    },
    () async {
      final uses = await _db.customSelect('''
SELECT s.person_id AS id, t.payee_id AS payee, max(t.date) AS day,
  count(DISTINCT t.id) FILTER (WHERE NOT ${isLoan('t')}) AS n
FROM transaction_split s JOIN "transaction" t ON t.id = s.transaction_id
WHERE s.person_id IS NOT NULL AND s.deleted_at IS NULL AND t.deleted_at IS NULL
GROUP BY s.person_id, t.payee_id''').get();
      final inLoans = await _inLoans();
      final counts = <String, int>{};
      final days = <String, Map<String?, Day>>{};
      for (final row in uses) {
        final id = row.read<String>('id');
        counts[id] = (counts[id] ?? 0) + row.read<int>('n');
        (days[id] ??= {})[row.read<String?>('payee')] = Day.parse(
          row.read<String>('day'),
        );
      }
      return [
        for (final row in await _rows())
          PaidFor(
            id: row.id,
            name: row.name,
            entries: counts[row.id] ?? 0,
            isInLoans: inLoans.contains(row.id),
            lastDay: days[row.id]?.values.reduce((a, b) => a > b ? a : b),
            lastDayAt: {
              for (final MapEntry(key: payee, value: day)
                  in (days[row.id] ?? const <String?, Day>{}).entries)
                ?payee: day,
            },
          ),
      ]..sort((a, b) => foldName(a.name).compareTo(foldName(b.name)));
    },
  );

  /// Throws [NameTaken] when another one has it: the two can only be joined.
  Future<void> rename(String id, String name, Change change) =>
      _db.transaction(() async {
        final clean = name.trim();
        if (clean.isEmpty) throw ArgumentError.value(name, 'name');
        for (final row in await _rows()) {
          if (row.id != id && foldName(row.name) == foldName(clean)) {
            throw NameTaken(row.id);
          }
        }
        await _write(
          id,
          PersonTableCompanion(name: Value(clean), updatedAt: Value(change.at)),
        );
      });

  /// Everything noted for [from] is for [into], and [from] is gone.
  Future<void> merge({
    required String from,
    required String into,
    required Change change,
  }) => _db.transaction(() async {
    if (from == into) throw ArgumentError.value(into, 'into', 'the same one');
    if (!(await _rows()).any((row) => row.id == into)) {
      throw ArgumentError.value(into, 'into', 'no such name');
    }
    await _move(from, into, change);
  });

  /// What was noted for this one is for nobody. The expenses stay. Throws
  /// [NameInLoans] when it is one that money was lent to or borrowed from.
  Future<void> remove(String id, Change change) => _db.transaction(() async {
    if ((await _inLoans()).contains(id)) throw const NameInLoans();
    await _move(id, null, change);
  });

  /// The deleted ones too: an undo brings them back.
  Future<Set<String>> _inLoans() async => {
    for (final row in await _db.customSelect('''
SELECT s.person_id AS id FROM transaction_split s
JOIN category c ON c.id = s.category_id AND c.system_key = 'transfer'
WHERE s.person_id IS NOT NULL
UNION SELECT person_id FROM loan_change''').get())
      row.read<String>('id'),
  };

  /// The deleted entries follow, so that an undo finds them right.
  Future<void> _move(String from, String? into, Change change) async {
    await (_db.update(
      _db.transactionSplitTable,
    )..where((row) => row.personId.equals(from))).write(
      TransactionSplitTableCompanion(
        personId: Value(into),
        updatedAt: Value(change.at),
      ),
    );
    if (into != null) {
      await (_db.update(
        _db.loanChangeTable,
      )..where((row) => row.personId.equals(from))).write(
        LoanChangeTableCompanion(
          personId: Value(into),
          updatedAt: Value(change.at),
        ),
      );
      // Who the file of another app calls by the first name is this one now.
      await (_db.update(_db.importTouchedTable)..where(
            (row) =>
                row.touchedTable.equals('person') &
                row.rowId.equals(from) &
                row.formerRef.isNotNull(),
          ))
          .write(
            ImportTouchedTableCompanion(
              rowId: Value(into),
              updatedAt: Value(change.at),
            ),
          );
    }
    await _write(
      from,
      PersonTableCompanion(
        deletedAt: Value(change.at),
        updatedAt: Value(change.at),
      ),
    );
  }

  Future<List<PersonRow>> _rows() =>
      (_db.select(_people)..where((row) => row.deletedAt.isNull())).get();

  Future<void> _write(String id, PersonTableCompanion values) async {
    final query = _db.update(_people)
      ..where((row) => row.id.equals(id) & row.deletedAt.isNull());
    if (await query.write(values) != 1) {
      throw ArgumentError.value(id, 'id', 'no such name');
    }
  }
}
