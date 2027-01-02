import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/categoriser.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/habits.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/payee_repository.dart';
import 'package:store/src/whole_json.dart';

/// Parts whose category the app found by itself, and the user did not confirm
/// yet: those of one payee, or of one text of the bank, with one category
/// (`SCR-008`).
final class Guess {
  const new _({
    required this.payeeId,
    required this.payee,
    required this.label,
    required this.categoryId,
    required this.source,
    required this.confidence,
    required this.words,
    required this._parts,
  });

  /// Null when nobody said whose text it is.
  final String? payeeId;
  final String? payee;

  /// The text of the bank, without what changes from one day to the next.
  final String label;
  final String categoryId;

  /// Why, for the newest of them.
  final CategorySource source;

  /// In basis points.
  final int? confidence;
  final Set<String> words;

  /// As the user saw them.
  final List<TransactionSplitRow> _parts;

  int get count => _parts.length;
}

/// What the user said about categories, to take it back.
final class Categorisation {
  const new _(this._parts, [this._usual]);

  final List<({TransactionSplitRow before, TransactionSplitRow after})> _parts;

  /// The usual category of a payee.
  final ({String payeeId, String? before, String after})? _usual;

  /// How many parts were changed.
  int get count => _parts.length;
}

/// The word of the user on the categories that the app found (`RUL-002`,
/// `RUL-004`).
final class GuessRepository {
  const new(this._db);

  final StoreDatabase _db;

  $TransactionSplitTableTable get _splits => _db.transactionSplitTable;
  $TransactionTableTable get _entries => _db.transactionTable;
  $PayeeTableTable get _payees => _db.payeeTable;

  static final Iterable<CategorySource> _guessed = CategorySource.values.where(
    isGuess,
  );

  Expression<bool> get _isWaiting =>
      _splits.deletedAt.isNull() &
      _entries.deletedAt.isNull() &
      _splits.categoryId.isNotNull() &
      _splits.categorySource.isInValues(_guessed) &
      _splits.confirmedAt.isNull();

  /// What waits for the word of the user, the most frequent first.
  Stream<List<Guess>> watch() => _db.watching(
    {_splits, _entries, _payees},
    () async {
      final query =
          _db.select(_splits).join([
              innerJoin(_entries, _entries.id.equalsExp(_splits.transactionId)),
              leftOuterJoin(_payees, _payees.id.equalsExp(_entries.payeeId)),
            ])
            ..where(_isWaiting)
            ..orderBy([
              OrderingTerm.desc(_entries.date),
              OrderingTerm.desc(_splits.id),
            ]);
      final groups = <(String?, String, String), List<TypedResult>>{};
      for (final row in await query.get()) {
        final payee = row.readTableOrNull(_payees);
        final text = row.readTable(_entries).descriptionRaw ?? '';
        (groups[(
                  payee?.id,
                  payee == null ? cleanLabel(text) : '',
                  row.readTable(_splits).categoryId!,
                )] ??=
                [])
            .add(row);
      }
      final found = [
        for (final MapEntry(key: (_, _, category), value: rows)
            in groups.entries)
          _guess(category, rows),
      ];
      String name(Guess guess) => foldName(guess.payee ?? guess.label);
      return found..sort(
        (a, b) => switch (b.count - a.count) {
          0 => name(a).compareTo(name(b)),
          final more => more,
        },
      );
    },
  );

  Guess _guess(String categoryId, List<TypedResult> rows) {
    final newest = rows.first.readTable(_splits);
    final payee = rows.first.readTableOrNull(_payees);
    return Guess._(
      payeeId: payee?.id,
      payee: payee?.displayName,
      label: cleanLabel(rows.first.readTable(_entries).descriptionRaw ?? ''),
      categoryId: categoryId,
      source: newest.categorySource,
      confidence: newest.confidenceBp,
      words: readTexts(newest.evidence),
      parts: [for (final row in rows) row.readTable(_splits)],
    );
  }

  /// What an entry that is being typed would be given (`CAP-001`). Its amount
  /// may be missing yet, so its [kind] is said apart.
  Future<Categorised> suggest(
    RuleSubject entry, {
    required CategoryKind kind,
    required Day today,
  }) => _db.transaction(() async {
    final name = foldName(entry.payee ?? '');
    final payees = await (_db.select(
      _payees,
    )..where((row) => row.deletedAt.isNull())).get();
    final found = await Categoriser.read(
      _db,
      today: today,
      labels: [entry.description ?? entry.payee ?? ''],
    );
    return found.find(
      entry,
      payeeId: payees
          .where((row) => foldName(row.displayName) == name)
          .firstOrNull
          ?.id,
      kind: kind,
    );
  });

  /// The category of the last purchase at a payee, for the money that comes
  /// back from there (`RUL-004` acceptance 9). Of several, that of the largest
  /// part. One that can not be picked any more is passed over.
  Future<String?> lastBought(String payeeId) async {
    final row = await _db
        .customSelect(
          'SELECT s.category_id FROM transaction_split s '
          'JOIN "transaction" t ON t.id = s.transaction_id '
          'JOIN category c ON c.id = s.category_id '
          'WHERE t.payee_id = ?1 AND t.deleted_at IS NULL '
          'AND s.deleted_at IS NULL AND ${isOfHabits('t')} '
          // What waits for a rate took nothing yet, and says what was typed.
          'AND COALESCE(NULLIF(t.amount_minor, 0), '
          't.original_amount_minor) < 0 '
          "AND c.kind = 'expense' "
          'AND c.deleted_at IS NULL AND c.archived_at IS NULL '
          'ORDER BY t.date DESC, t.created_at DESC, t.id DESC, '
          'COALESCE(NULLIF(s.amount_minor, 0), s.original_amount_minor), '
          's.sort_order LIMIT 1',
          variables: [Variable(payeeId)],
        )
        .getSingleOrNull();
    return row?.read<String>('category_id');
  }

  /// How many parts wait.
  Stream<int> count() => _db.watching({_splits, _entries}, () async {
    final count = countAll();
    final query =
        _db.selectOnly(_splits).join([
            innerJoin(_entries, _entries.id.equalsExp(_splits.transactionId)),
          ])
          ..addColumns([count])
          ..where(_isWaiting);
    return await query.map((row) => row.read(count)!).getSingle();
  });

  /// The user agrees. Nothing that a statement holds changes: it never asks.
  Future<Categorisation> confirm(Guess guess, Change change) =>
      _db.transaction(() async {
        final parts = await _asSeen(guess);
        final agreed = TransactionSplitTableCompanion(
          confirmedAt: Value(change.at),
        );
        return Categorisation._(await _say(parts, agreed, change));
      });

  /// The user says [categoryId] instead.
  Future<Categorisation> correct(
    Guess guess,
    String categoryId,
    Change change, {
    bool evenReconciled = false,
  }) => _db.transaction(() async {
    await _category(categoryId);
    final parts = await _asSeen(guess);
    if (!evenReconciled) await _refuseReconciled(parts);
    return Categorisation._(
      await _say(
        parts,
        TransactionSplitTableCompanion(
          categoryId: Value(categoryId),
          categorySource: const Value(CategorySource.user),
          confirmedAt: Value(change.at),
          confidenceBp: const Value(null),
          evidence: const Value(null),
        ),
        change,
      ),
    );
  });

  /// Whether to ask "always this category for this payee?" (`ENG-005` rule 9).
  Future<bool> asksAlways(String payeeId, String categoryId) =>
      _db.transaction(() async {
        final payee = await _payee(payeeId);
        if (payee == null) return false;
        return asksForAlways(
          categoryId: categoryId,
          timesChosen: await _db.timesChosen(payeeId, categoryId),
          defaultCategoryId: payee.defaultCategoryId,
          wasAsked: readTexts(payee.declinedCategoryIds).contains(categoryId),
        );
      });

  /// The user said no: it is not asked again.
  Future<void> decline(String payeeId, String categoryId, Change change) =>
      _db.transaction(() async {
        final payee = await _payee(payeeId);
        if (payee == null) return;
        await (_db.update(
          _payees,
        )..where((row) => row.id.equals(payeeId))).write(
          PayeeTableCompanion(
            declinedCategoryIds: Value(
              writeTexts({...readTexts(payee.declinedCategoryIds), categoryId}),
            ),
            updatedAt: Value(change.at),
          ),
        );
      });

  /// The user said yes: it is the usual category of the payee, and that of the
  /// past parts of theirs that have none (`RUL-002`).
  Future<Categorisation> always(
    String payeeId,
    String categoryId,
    Change change, {
    bool evenReconciled = false,
  }) => _db.transaction(() async {
    final kind = (await _category(categoryId)).kind;
    final before = (await _payee(payeeId))?.defaultCategoryId;
    await PayeeRepository(_db).setUsualCategory(payeeId, categoryId, change);
    final query =
        _db.select(_splits).join([
          innerJoin(_entries, _entries.id.equalsExp(_splits.transactionId)),
        ])..where(
          _splits.deletedAt.isNull() &
              _entries.deletedAt.isNull() &
              _entries.payeeId.equals(payeeId) &
              _splits.categoryId.isNull(),
        );
    final parts = [
      for (final row in await query.get())
        if (_directionOf(row.readTable(_entries)) == kind)
          row.readTable(_splits),
    ];
    if (!evenReconciled) await _refuseReconciled(parts);
    return Categorisation._(
      await _say(
        parts,
        TransactionSplitTableCompanion(
          categoryId: Value(categoryId),
          categorySource: const Value(CategorySource.payeeDefault),
        ),
        change,
      ),
      (payeeId: payeeId, before: before, after: categoryId),
    );
  });

  /// What waits for a rate took nothing yet, and says what was typed.
  static CategoryKind _directionOf(TransactionRow row) =>
      (row.amountMinor == 0 ? row.originalAmountMinor ?? 0 : row.amountMinor) <
          0
      ? CategoryKind.expense
      : CategoryKind.income;

  /// Takes back what was [said]. What the user changed since stays, and a
  /// category that was merged since is the one it went into.
  Future<void> undo(Categorisation said, Change change) => _db.transaction(
    () async {
      for (final (:before, :after) in said._parts) {
        final now = await _part(before.id);
        final isAsSaid =
            now.categoryId == await _present(after.categoryId) &&
            now.categorySource == after.categorySource &&
            now.confirmedAt == after.confirmedAt;
        if (!isAsSaid) continue;
        final category = await _present(before.categoryId);
        await _write(
          before.id,
          TransactionSplitTableCompanion(
            categoryId: Value(category),
            categorySource: Value(before.categorySource),
            confidenceBp: Value(before.confidenceBp),
            evidence: Value(before.evidence),
            confirmedAt: Value(before.confirmedAt),
            proposedCategoryId: before.proposedCategoryId == before.categoryId
                ? Value(category)
                : const Value.absent(),
            updatedAt: Value(change.at),
          ),
        );
      }
      if (said._usual case (:final payeeId, :final before, :final after)) {
        final payee = await _payee(payeeId);
        if (payee == null || payee.defaultCategoryId != await _present(after)) {
          return;
        }
        await PayeeRepository(_db)
            .setUsualCategory(payeeId, await _present(before), change);
      }
    },
  );

  /// What [kept] says, now and after each change.
  Stream<({int kept, int all})> watchKept() =>
      _db.watching({_splits, _entries}, kept);

  /// Of the [last] proposals that the user answered, how many were [kept]
  /// (`RUL-004`).
  Future<({int kept, int all})> kept({
    int last = 100, // not money: a number of proposals
  }) async {
    final query =
        _db.select(_splits).join([
            innerJoin(_entries, _entries.id.equalsExp(_splits.transactionId)),
          ])
          ..where(
            _splits.deletedAt.isNull() &
                _entries.deletedAt.isNull() &
                _splits.proposedCategoryId.isNotNull() &
                // One that became a loan is no answer about a category.
                CustomExpression('NOT ${isAside('"transaction"')}') &
                _isWaiting.not(),
          )
          ..orderBy([
            OrderingTerm.desc(_splits.createdAt),
            OrderingTerm.desc(_splits.id),
          ])
          ..limit(last);
    final rows = [for (final row in await query.get()) row.readTable(_splits)];
    return (
      kept: rows
          .where((row) => row.categoryId == row.proposedCategoryId)
          .length,
      all: rows.length,
    );
  }

  /// The parts of [guess] that still say what the user saw.
  Future<List<TransactionSplitRow>> _asSeen(Guess guess) async => [
    for (final seen in guess._parts)
      if (await _part(seen.id) case final now
          when now.deletedAt == null &&
              now.categoryId == seen.categoryId &&
              now.categorySource == seen.categorySource &&
              now.confirmedAt == null)
        now,
  ];

  Future<List<({TransactionSplitRow before, TransactionSplitRow after})>> _say(
    List<TransactionSplitRow> parts,
    TransactionSplitTableCompanion values,
    Change change,
  ) async {
    final said = values.copyWith(updatedAt: Value(change.at));
    for (final part in parts) {
      await _write(part.id, said);
    }
    // Read back: the clock of the phone is finer than what is kept.
    return [
      for (final part in parts) (before: part, after: await _part(part.id)),
    ];
  }

  Future<void> _refuseReconciled(List<TransactionSplitRow> parts) async {
    final entries = {for (final part in parts) part.transactionId};
    if (await EntryRepository(_db).isAnyReconciled([...entries])) {
      throw const EntryReconciled();
    }
  }

  Future<TransactionSplitRow> _part(String id) =>
      (_db.select(_splits)..where((row) => row.id.equals(id))).getSingle();

  Future<void> _write(String id, TransactionSplitTableCompanion values) =>
      (_db.update(_splits)..where((row) => row.id.equals(id))).write(values);

  Future<PayeeRow?> _payee(String id) =>
      (_db.select(_payees)
            ..where((row) => row.id.equals(id) & row.deletedAt.isNull()))
          .getSingleOrNull();

  Future<CategoryRow> _category(String id) async {
    final row =
        await (_db.select(_db.categoryTable)
              ..where((row) => row.id.equals(id) & row.deletedAt.isNull()))
            .getSingleOrNull();
    return row ?? (throw const EntryRefused({EntryProblem.unknownCategory}));
  }

  /// The category that [id] became.
  Future<String?> _present(String? id) async {
    var at = id;
    while (at != null) {
      final query = _db.select(_db.categoryTable)
        ..where((row) => row.id.equals(at!));
      final into = (await query.getSingle()).mergedIntoId;
      if (into == null) break;
      at = into;
    }
    return at;
  }
}
