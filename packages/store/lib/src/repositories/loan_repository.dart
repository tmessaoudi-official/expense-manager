import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/joining.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/series_repository.dart';
import 'package:store/src/tables/ledger.dart';

/// What was given to somebody as a gift, and when.
typedef Gift = ({String entryId, Day day, Money amount});

/// What one person owes in one currency, and why (`LED-020`).
final class LoansOf {
  const new({
    required this.personId,
    required this.name,
    required this.moves,
    required this.trail,
    required this.notes,
    required this.gifts,
  });

  final String personId;
  final String name;

  /// What the [trail] is made of: what would be owed after one more is asked
  /// of the engine with them.
  final List<LoanMove> moves;
  final LoanTrail trail;

  /// What the user wrote about the entries, by entry.
  final Map<String, String> notes;

  /// What was bought or given to them as a gift, the newest first.
  final List<Gift> gifts;

  Currency get currency => trail.now.currency;

  /// All that the entries gave so far, and all that they brought, above zero.
  /// What was owed before the app and what was settled is in neither.
  Money get given => _sum((amount) => !amount.isNegative);
  Money get received => -_sum((amount) => amount.isNegative);

  Money _sum(bool Function(Money amount) isAsked) => moves.fold(
    Money.zero(currency),
    (sum, move) =>
        move.from == .entry && !_isComing(move) && isAsked(move.amount)
        ? sum + move.amount
        : sum,
  );

  bool _isComing(LoanMove move) => switch (trail.coming) {
    final first? => move.day >= first.day,
    null => false,
  };
}

/// What was lent and borrowed (`LED-020`).
final class LoanRepository {
  const new(this._db);

  final StoreDatabase _db;

  $LoanChangeTableTable get _changes => _db.loanChangeTable;

  /// Why the entry [id] cannot become a loan: nothing when it can. One that
  /// settles a bill by itself cannot either (`ENG-008` rule 4): the bill would
  /// wait again. Only the one who asks is told: the save does not refuse it, or
  /// no undo could make a loan again of what became an expense.
  Future<Set<LoanBar>> whyNot(String id, Day today) =>
      _db.transaction(() async {
        final bars = await _db.whyNoLoan(id);
        if (bars.contains(LoanBar.bill)) return bars;
        final all = await SeriesRepository(_db).all(today);
        return {
          ...bars,
          if (all.any((of) => of.dates.any((one) => one.paidBy?.id == id)))
            LoanBar.bill,
        };
      });

  /// What [watch] tells, once.
  Future<List<LoansOf>> all(Day today) => _read(today);

  /// Each person in each currency, by name: those who owe or are owed
  /// something, those who do not any more, and those who only had gifts.
  Stream<List<LoansOf>> watch(Day today) => _db.watching({
    _changes,
    _db.personTable,
    _db.transactionTable,
    _db.transactionSplitTable,
    _db.categoryTable,
  }, () => _read(today));

  Future<List<LoansOf>> _read(Day today, {String? personId}) async {
    if (await _db.householdOrNull() == null) return const [];
    final only = [if (personId != null) Variable(personId)];
    String isAsked(String row) => personId == null ? '1' : '$row.person_id = ?';
    final moves = <(String, String), List<LoanMove>>{};
    final notes = <(String, String), Map<String, String>>{};
    final gifts = <(String, String), List<Gift>>{};
    for (final row in await _db.customSelect(
      '''
SELECT t.id, t.date, t.created_at AS at, s.person_id, t.note,
  coalesce(t.original_amount_minor, t.amount_minor) AS amount,
  coalesce(t.original_currency, t.currency) AS currency
FROM transaction_split s JOIN "transaction" t ON t.id = s.transaction_id
WHERE s.person_id IS NOT NULL AND s.deleted_at IS NULL
  AND t.deleted_at IS NULL AND ${isLoan('t')} AND ${isAsked('s')}''',
      variables: only,
    ).get()) {
      final key = (row.read<String>('person_id'), row.read<String>('currency'));
      final id = row.read<String>('id');
      (moves[key] ??= []).add((
        id: id,
        day: Day.parse(row.read<String>('date')),
        at: row.read<int>('at'),
        // What left the account is owed to the user.
        amount: -Money(row.read<int>('amount'), Currency.of(key.$2)),
        from: .entry,
      ));
      if (row.read<String?>('note') case final note?) {
        (notes[key] ??= {})[id] = note;
      }
    }
    final ofChanges = _db.select(_changes)
      ..where(
        (row) =>
            row.deletedAt.isNull() &
            (personId == null
                ? const Constant(true)
                : row.personId.equals(personId)),
      );
    for (final row in await ofChanges.get()) {
      (moves[(row.personId, row.currency)] ??= []).add((
        id: row.id,
        day: row.day,
        at: row.createdAt.millisecondsSinceEpoch,
        amount: Money(row.amountMinor, Currency.of(row.currency)),
        from: switch (row.reason) {
          LoanReason.start => .start,
          LoanReason.settled => .settled,
        },
      ));
    }
    for (final row
        in await _db
            .customSelect(
              '''
SELECT t.id, t.date, s.person_id,
  -coalesce(s.original_amount_minor, t.original_amount_minor, s.amount_minor)
    AS amount,
  coalesce(t.original_currency, t.currency) AS currency
FROM transaction_split s JOIN "transaction" t ON t.id = s.transaction_id
WHERE s.person_id IS NOT NULL AND s.deleted_at IS NULL
  AND ${isOutgoing('t')} AND s.category_id = ? AND ${isAsked('s')}
ORDER BY t.date DESC, t.created_at DESC, t.id DESC''',
              variables: [Variable(await _giftsId()), ...only],
            )
            .get()) {
      final key = (row.read<String>('person_id'), row.read<String>('currency'));
      (gifts[key] ??= []).add((
        entryId: row.read<String>('id'),
        day: Day.parse(row.read<String>('date')),
        amount: Money(row.read<int>('amount'), Currency.of(key.$2)),
      ));
    }
    final names = {
      for (final row in await _db.select(_db.personTable).get())
        row.id: row.name,
    };
    return [
      for (final key in {...moves.keys, ...gifts.keys})
        LoansOf(
          personId: key.$1,
          name: names[key.$1]!,
          moves: moves[key] ?? const [],
          trail: loansOf(
            moves[key] ?? const [],
            currency: Currency.of(key.$2),
            today: today,
          ),
          notes: notes[key] ?? const {},
          gifts: gifts[key] ?? const [],
        ),
    ]..sort(
      (a, b) => switch (foldName(a.name).compareTo(foldName(b.name))) {
        0 => a.currency.code.compareTo(b.currency.code),
        final order => order,
      },
    );
  }

  Future<LoansOf> _of(String personId, Currency currency, Day today) async =>
      (await _read(today, personId: personId)).firstWhere(
        (one) => one.currency == currency,
        orElse: () => throw StateError('Nothing was lent or borrowed'),
      );

  /// Writes what the person called [name] owed on [day], before the app: below
  /// zero when the user owed it to them.
  Future<String> start(String name, Money amount, Day day, Change change) =>
      _db.transaction(() async {
        final clean = name.trim();
        if (clean.isEmpty) throw ArgumentError.value(name, 'name');
        if (amount.isZero || amount.abs().minor > largestAmount) {
          throw ArgumentError.value(amount, 'amount');
        }
        final people = _db.select(_db.personTable)
          ..where((row) => row.deletedAt.isNull());
        final known = (await people.get())
            .where((row) => foldName(row.name) == foldName(clean))
            .firstOrNull
            ?.id;
        final person = known ?? change.newId();
        if (known == null) {
          await _db
              .into(_db.personTable)
              .insert(
                PersonRow(
                  id: person,
                  householdId: await _db.household(),
                  createdAt: change.at,
                  updatedAt: change.at,
                  name: clean,
                ),
              );
        }
        return await _insert(person, amount, day, .start, change);
      });

  /// Undoes a [start]. One of a day before what was settled too, which
  /// [takeBack] would leave. A name that was written with it goes too.
  Future<void> undoStart(String id, Change change) => _db.transaction(() async {
    await _write(id, change.at, change);
    await _db.customUpdate(
      'UPDATE person SET deleted_at = ?2, updated_at = ?2 WHERE id IN '
      '(SELECT c.person_id FROM loan_change c '
      'WHERE c.id = ?1 AND c.created_at = person.created_at) '
      'AND NOT EXISTS (SELECT 1 FROM transaction_split s '
      'WHERE s.person_id = person.id) '
      'AND NOT EXISTS (SELECT 1 FROM loan_change o '
      'WHERE o.person_id = person.id AND o.id <> ?1)',
      variables: [Variable(id), Variable(change.at.millisecondsSinceEpoch)],
      updates: {_db.personTable},
    );
  });

  /// Nothing is owed any more between the user and [personId] in [currency]
  /// (`LED-020` acceptance 6). Throws a [StateError] when nothing is, or when a
  /// loan or a return has a day to come.
  Future<String> settle(String personId, Currency currency, Change change) =>
      _db.transaction(() async {
        final trail = (await _of(personId, currency, change.today)).trail;
        if (!trail.canSettle) throw StateError('Nothing to settle');
        return await _insert(
          personId,
          -trail.now,
          change.today,
          .settled,
          change,
        );
      });

  /// The [sum] between the user and [personId] was over on [day], whatever
  /// came after it.
  Future<void> settleOn(String personId, Money sum, Day day, Change change) =>
      _insert(personId, -sum, day, .settled, change);

  /// Each of [ids] still says that nothing was owed any more then, though what
  /// came before it is something else now: it takes what that makes. One that
  /// has nothing left to settle goes.
  Future<void> settleAgain(Set<String> ids, Change change) async {
    if (ids.isEmpty) return;
    for (final one in await _read(change.today)) {
      var after = Money.zero(one.currency);
      for (final LoanLine(:move) in one.trail.lines) {
        if (!ids.contains(move.id)) {
          after += move.amount;
          continue;
        }
        if (after.isZero) {
          await _write(move.id, change.at, change);
        } else if (move.amount != -after) {
          await (_db.update(
            _changes,
          )..where((row) => row.id.equals(move.id))).write(
            LoanChangeTableCompanion(
              amountMinor: Value(-after.minor),
              updatedAt: Value(change.at),
            ),
          );
        }
        after = Money.zero(one.currency);
      }
    }
  }

  Future<String> _insert(
    String personId,
    Money amount,
    Day day,
    LoanReason reason,
    Change change,
  ) async {
    final id = change.newId();
    await _db
        .into(_changes)
        .insert(
          LoanChangeRow(
            id: id,
            householdId: await _db.household(),
            createdAt: change.at,
            updatedAt: change.at,
            personId: personId,
            currency: amount.currency.code,
            day: day,
            amountMinor: amount.minor,
            reason: reason,
          ),
        );
    return id;
  }

  /// Takes back [id], the last thing that was settled or owed before. Throws a
  /// [StateError] when another one came after it.
  Future<void> takeBack(String id, Change change) => _db.transaction(() async {
    final row = await (_db.select(
      _changes,
    )..where((row) => row.id.equals(id) & row.deletedAt.isNull())).getSingle();
    final trail = (await _of(
      row.personId,
      Currency.of(row.currency),
      change.today,
    )).trail;
    if (trail.lastSaid?.id != id) throw StateError('Not the last one');
    await _write(id, change.at, change);
  });

  /// Undoes a [takeBack].
  Future<void> bringBack(String id, Change change) => _write(id, null, change);

  Future<void> _write(String id, DateTime? deletedAt, Change change) =>
      (_db.update(_changes)..where((row) => row.id.equals(id))).write(
        LoanChangeTableCompanion(
          deletedAt: Value(deletedAt),
          updatedAt: Value(change.at),
        ),
      );

  /// The loans [ids] were gifts: each is an expense of its own day, for the
  /// person (`LED-020` acceptance 7). Gives them as they were: saving those
  /// again undoes it.
  Future<List<Payment>> makeGifts(
    String personId,
    Currency currency,
    Set<String> ids,
    Change change, {
    bool evenReconciled = false,
  }) => _db.transaction(() async {
    final trail = (await _of(personId, currency, change.today)).trail;
    if (!trail.canBeGifts(ids)) throw StateError('More than what is owed');
    final entries = EntryRepository(_db);
    final gifts = await _giftsId();
    final before = [for (final id in ids) (await entries.read(id))! as Payment];
    await entries.save(
      [
        for (final one in before)
          one.asExpense([
            Split(
              amount: one.amount,
              categoryId: gifts,
              person: one.splits.single.person,
              source: gifts == null ? .none : .user,
            ),
          ]),
      ],
      change,
      evenReconciled: evenReconciled,
    );
    return before;
  });

  /// The loan [before] once more, which was made something else a moment ago
  /// (`LED-020` acceptance 5). What that linked to it goes with it, since no
  /// loan has any: a repayment, its fees, what another account covers.
  Future<void> restore(
    Payment before,
    Change change, {
    bool evenReconciled = false,
  }) => _db.transaction(() async {
    final id = before.id!;
    final rows = _db.transactionTable;
    final linked = _db.update(rows)
      ..where(
        (row) =>
            row.repaysTransactionId.isNotNull() &
            (row.id.equals(id) | row.repaysTransactionId.equals(id)),
      );
    await linked.write(
      TransactionTableCompanion(
        repaysTransactionId: const Value(null),
        updatedAt: Value(change.at),
      ),
    );
    final bare = before.asExpense([
      Split(amount: before.amount, person: before.splits.single.person),
    ]);
    final entries = EntryRepository(_db);
    for (final one in [bare, before]) {
      await entries.save([one], change, evenReconciled: evenReconciled);
    }
  });

  /// The category of gifts, or the one it was joined to. Null when it is gone.
  Future<String?> _giftsId() async {
    final rows = {
      for (final row in await _db.select(_db.categoryTable).get()) row.id: row,
    };
    var row = rows.values
        .where((row) => row.seedKey == 'family.gifts')
        .firstOrNull;
    final seen = <String>{};
    while (row != null && row.deletedAt != null && seen.add(row.id)) {
      row = rows[row.mergedIntoId];
    }
    return row?.deletedAt == null ? row?.id : null;
  }
}
