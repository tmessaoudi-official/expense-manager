import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/repayment_repository.dart';
import 'package:store/src/tables/coach.dart';

/// What the user said of a purchase. A judgement of null: they passed.
typedef Judged = ({Judgement? judgement});

/// What the user said of a month of a subscription. A use of null: they passed.
typedef Used = ({Use? use});

/// A purchase that can be asked about, what it cost once what came back is
/// taken off, and what was said of it already. Its cost is null while a rate is
/// missing: only one that has its answer is among them then.
typedef Purchase = ({Payment payment, Money? cost, Judged? judged});

/// What takes an answer back.
final class RatingUndo {
  const new _(this._id, this._before);

  final String _id;

  /// Null when nothing was said before.
  final RatingRow? _before;
}

/// Was it worth it, and is it used (`WTH-001`, `WTH-002`). Only answers are
/// kept: what is asked about is worked out from the rows each time.
final class RatingRepository {
  const new(this._db);

  final StoreDatabase _db;

  $RatingTableTable get _rows => _db.ratingTable;

  EntryRepository get _entries => EntryRepository(_db);

  /// The purchases of the days [from] to [to] of which every part is of a
  /// category that is a choice (`GRD-008`). Never one that was recorded late
  /// (`GRD-016`), nor one of which nobody knows yet what it cost, or what came
  /// back of it, unless it has its answer. Those that settle a date of a series
  /// are among them: only its dates tell.
  Stream<List<Purchase>> watchPurchases(Day from, Day to) => _db.watching(
    {..._entries.readTables, _db.categoryTable, _rows},
    () async {
      final costs = await _db.cameBack(
        'p.date BETWEEN ? AND ? AND p.is_history = 0 '
        // Neither a fee, nor money that nobody used in time.
        'AND p.fee_of_id IS NULL AND p.expires_on IS NULL '
        'AND EXISTS (SELECT 1 FROM transaction_split s '
        'WHERE s.transaction_id = p.id AND s.deleted_at IS NULL) '
        'AND NOT EXISTS (SELECT 1 FROM transaction_split s '
        'LEFT JOIN category c ON c.id = s.category_id '
        'WHERE s.transaction_id = p.id AND s.deleted_at IS NULL '
        "AND c.nature IS NOT 'discretionary')",
        [Variable('$from'), Variable('$to')],
      );
      final said = {
        for (final row in await _of(RatingTarget.transaction, [...costs.keys]))
          row.targetId: (judgement: row.value),
      };
      return [
        for (final MapEntry(key: id, value: sum) in costs.entries)
          // One that has an answer keeps its place among the others.
          if (sum != null && sum.unconverted == 0 || said.containsKey(id))
            if (await _entries.read(id) case final Payment payment)
              (
                payment: payment,
                cost: sum?.unconverted == 0 ? sum?.missing : null,
                judged: said[id],
              ),
      ];
    },
  );

  /// What was said of the purchase [id]. Null when nothing was.
  Stream<Judged?> watchJudged(String id) => _db.watching({_rows}, () async {
    final row = (await _of(RatingTarget.transaction, [id])).firstOrNull;
    return row == null ? null : (judgement: row.value);
  });

  /// What was said of the use of each subscription, by month.
  Stream<Map<String, Map<Month, Used>>> watchUses() =>
      _db.watching({_rows}, () async {
        final all = <String, Map<Month, Used>>{};
        final rows =
            await (_db.select(_rows)..where(
                  (row) =>
                      row.deletedAt.isNull() &
                      row.targetType.equalsValue(RatingTarget.series),
                ))
                .get();
        for (final row in rows) {
          (all[row.targetId] ??= {})[Month.of(row.periodStart!)] = (
            use: _useOf(row),
          );
        }
        return all;
      });

  static Use? _useOf(RatingRow row) => switch (row) {
    RatingRow(:final useCount?) => Use.times(useCount),
    RatingRow(:final useLevel?) => Use.level(useLevel),
    _ => null,
  };

  Future<List<RatingRow>> _of(RatingTarget type, List<String> ids) =>
      (_db.select(_rows)..where(
            (row) =>
                row.deletedAt.isNull() &
                row.targetType.equalsValue(type) &
                row.targetId.isIn(ids),
          ))
          .get();

  /// Whether it was worth it, or null to pass.
  Future<RatingUndo> judge(
    String purchaseId,
    Judgement? judgement,
    Change change, {
    required Day askedOn,
  }) => _say(
    RatingTarget.transaction,
    purchaseId,
    null,
    RatingTableCompanion(value: Value(judgement)),
    change,
    askedOn: askedOn,
  );

  /// How much a subscription was used in a [month], or null to pass.
  Future<RatingUndo> tellUse(
    String seriesId,
    Month month,
    Use? use,
    Change change,
  ) {
    if (use?.times case final times? when times < 0) {
      throw ArgumentError.value(times, 'use');
    }
    return _say(
      RatingTarget.series,
      seriesId,
      month.first,
      RatingTableCompanion(
        useLevel: Value(use?.level),
        useCount: Value(use?.times),
      ),
      change,
      askedOn: month.next.first,
    );
  }

  Future<RatingUndo> _say(
    RatingTarget type,
    String targetId,
    Day? periodStart,
    RatingTableCompanion said,
    Change change, {
    required Day askedOn,
  }) => _db.transaction(() async {
    final before =
        await (_db.select(_rows)..where(
              (row) =>
                  row.deletedAt.isNull() &
                  row.targetType.equalsValue(type) &
                  row.targetId.equals(targetId) &
                  (periodStart == null
                      ? row.periodStart.isNull()
                      : row.periodStart.equalsValue(periodStart)),
            ))
            .getSingleOrNull();
    if (before != null) {
      await _write(before.id, said.copyWith(ratedAt: Value(change.at)), change);
      return RatingUndo._(before.id, before);
    }
    final id = change.newId();
    await _db
        .into(_rows)
        .insert(
          RatingTableCompanion.insert(
            id: id,
            householdId: await _db.household(),
            createdAt: change.at,
            updatedAt: change.at,
            targetType: type,
            targetId: targetId,
            periodStart: Value(periodStart),
            value: said.value,
            useLevel: said.useLevel,
            useCount: said.useCount,
            promptOn: askedOn,
            ratedAt: change.at,
          ),
        );
    return RatingUndo._(id, null);
  });

  /// As if the user had not answered, or had answered as before.
  Future<void> undo(RatingUndo undo, Change change) => _db.transaction(
    () => _write(undo._id, switch (undo._before) {
      final before? => RatingTableCompanion(
        value: Value(before.value),
        useLevel: Value(before.useLevel),
        useCount: Value(before.useCount),
        ratedAt: Value(before.ratedAt),
      ),
      null => RatingTableCompanion(deletedAt: Value(change.at)),
    }, change),
  );

  Future<void> _write(String id, RatingTableCompanion values, Change change) =>
      (_db.update(_rows)..where((row) => row.id.equals(id))).write(
        values.copyWith(updatedAt: Value(change.at)),
      );
}
