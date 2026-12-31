import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/repayment_repository.dart';
import 'package:store/src/repositories/series_repository.dart';

/// What the user said of a suggestion.
enum Answer { accepted, dismissed, snoozed }

/// What takes an answer back.
final class AnswerUndo {
  const new _(this._id, this._before);

  final String _id;

  /// Null when it was not kept before the user answered.
  final SuggestionRow? _before;
}

enum SavingKind { ended, price, refund }

/// Something the user did to pay less, and what the payments say of it.
final class Saving {
  const new({
    required this.kind,
    required this.proof,
    this.of,
    this.refund,
    this.estimate,
  });

  final SavingKind kind;
  final Proof proof;

  /// Null for money that was charged twice.
  final Followed? of;

  /// The purchase that was charged twice.
  final Payment? refund;

  /// What was thought of a year, the last time the app proposed it.
  final Money? estimate;
}

/// What was proposed, and what came of it (`COA-001` to `COA-003`).
final class SuggestionRepository {
  const new(this._db);

  final StoreDatabase _db;

  $SuggestionTableTable get _rows => _db.suggestionTable;

  Future<List<SuggestionRow>> _all() =>
      (_db.select(_rows)
            ..where((row) => row.deletedAt.isNull())
            ..orderBy([
              (row) => OrderingTerm(expression: row.decidedAt),
              (row) => OrderingTerm(expression: row.createdAt),
              (row) => OrderingTerm(expression: row.id),
            ]))
          .get();

  /// Everything that was shown, in the order the user answered, now and after
  /// each change.
  Stream<List<KeptSuggestion>> watch() => _db.watching({
    _rows,
  }, () async => [for (final row in await _all()) ?_kept(row)]);

  /// Null for a kind that this version does not know.
  static KeptSuggestion? _kept(SuggestionRow row) {
    final kind = SuggestionKind.values
        .where((one) => one.key == row.suggestionType)
        .firstOrNull;
    if (kind == null) return null;
    return KeptSuggestion(
      id: row.id,
      key: '${row.suggestionType}|${row.targetId}',
      kind: kind,
      impact: _impactOf(row),
      shownOn: row.shownOn,
      wasUrgent: row.wasUrgent,
      state: row.state,
      decidedOn: row.decidedOn,
      until: row.untilOn,
      isForgiven: row.isForgiven,
    );
  }

  static Money? _impactOf(SuggestionRow row) => switch (row) {
    SuggestionRow(:final currency?, :final estimatedImpactMinor?) => Money(
      estimatedImpactMinor,
      Currency.of(currency),
    ),
    _ => null,
  };

  /// Those that were [shown] for the first time are kept, those that hold no
  /// more are [over]. It says nothing of the user: a second call does nothing.
  Future<void> settle({
    required Iterable<Candidate> shown,
    required Iterable<String> over,
    required Change change,
  }) => _db.transaction(() async {
    for (final id in over) {
      await (_db.update(_rows)..where(
            (row) =>
                row.id.equals(id) &
                row.state.isInValues(const [.shown, .snoozed]),
          ))
          .write(
            SuggestionTableCompanion(
              state: const Value(.expired),
              decidedOn: Value(change.today),
              updatedAt: Value(change.at),
            ),
          );
    }
    for (final one in shown) {
      if (await _open(one) == null) await _add(one, change);
    }
  });

  Future<SuggestionRow?> _open(Candidate one) =>
      (_db.select(_rows)..where(
            (row) =>
                row.deletedAt.isNull() &
                row.suggestionType.equals(one.kind.key) &
                row.targetId.equals(one.target) &
                row.state.isInValues(const [.shown, .snoozed]),
          ))
          .getSingleOrNull();

  Future<String> _add(Candidate one, Change change) async {
    final id = change.newId();
    await _db
        .into(_rows)
        .insert(
          SuggestionTableCompanion.insert(
            id: id,
            householdId: await _db.household(),
            createdAt: change.at,
            updatedAt: change.at,
            suggestionType: one.kind.key,
            targetId: one.target,
            currency: Value(one.impact?.currency.code),
            estimatedImpactMinor: Value(one.impact?.minor),
            shownOn: change.today,
            wasUrgent: isUrgent(one, change.today),
            state: .shown,
            isForgiven: false,
          ),
        );
    return id;
  }

  /// The user answered [one]: it is not said again for a while, or until the
  /// day [until] when it is put off.
  Future<AnswerUndo> answer(
    Candidate one,
    Answer answer,
    Change change, {
    Day? until,
  }) {
    if ((answer == Answer.snoozed) != (until != null)) {
      throw ArgumentError.value(until, 'until');
    }
    return _db.transaction(() async {
      final before = await _open(one);
      final id = before?.id ?? await _add(one, change);
      await _write(
        id,
        SuggestionTableCompanion(
          state: Value(switch (answer) {
            .accepted => .accepted,
            .dismissed => .dismissed,
            .snoozed => .snoozed,
          }),
          // What it was thought to change when the user answered.
          currency: Value(one.impact?.currency.code),
          estimatedImpactMinor: Value(one.impact?.minor),
          decidedOn: Value(change.today),
          decidedAt: Value(change.at),
          untilOn: Value(until),
        ),
        change,
      );
      return AnswerUndo._(id, before);
    });
  }

  /// As if the user had not answered yet.
  Future<void> undo(AnswerUndo undo, Change change) => _db.transaction(
    () => _write(undo._id, switch (undo._before) {
      final before? => SuggestionTableCompanion(
        state: Value(before.state),
        currency: Value(before.currency),
        estimatedImpactMinor: Value(before.estimatedImpactMinor),
        decidedOn: Value(before.decidedOn),
        decidedAt: Value(before.decidedAt),
        untilOn: Value(before.untilOn),
      ),
      null => const SuggestionTableCompanion(
        state: Value(.shown),
        decidedOn: Value(null),
        decidedAt: Value(null),
        untilOn: Value(null),
      ),
    }, change),
  );

  Future<void> _write(
    String id,
    SuggestionTableCompanion values,
    Change change,
  ) => (_db.update(_rows)..where((row) => row.id.equals(id))).write(
    values.copyWith(updatedAt: Value(change.at)),
  );

  /// The user wants this [kind] again: what they dismissed no longer keeps it
  /// quiet. What it changed is for [resent].
  Future<List<String>> forgive(SuggestionKind kind, Change change) =>
      _db.transaction(() async {
        final ids = [
          for (final row in await _all())
            if (row.suggestionType == kind.key &&
                row.state == .dismissed &&
                !row.isForgiven)
              row.id,
        ];
        await _forgive(ids, change, isForgiven: true);
        return ids;
      });

  /// Takes back what [forgive] did.
  Future<void> resent(List<String> ids, Change change) =>
      _forgive(ids, change, isForgiven: false);

  Future<void> _forgive(
    List<String> ids,
    Change change, {
    required bool isForgiven,
  }) => (_db.update(_rows)..where((row) => row.id.isIn(ids))).write(
    SuggestionTableCompanion(
      isForgiven: Value(isForgiven),
      updatedAt: Value(change.at),
    ),
  );

  /// Everything the user did to pay less, the newest first (`COA-003`). It is
  /// read from the payments each time (`ENG-019`).
  Stream<List<Saving>> watchSavings(Day today) => _db.watching({
    ...SeriesRepository(_db).readTables,
    _rows,
    _db.fxRateTable,
  }, () => _savings(today));

  Future<List<Saving>> _savings(Day today) async {
    final series = SeriesRepository(_db);
    final followed = await series.all(today);
    final payments = await series.payments();
    final accepted = [
      for (final row in await _all())
        if (row.state == .accepted) row,
    ];
    final all = <Saving>[];
    for (final of in followed) {
      if (of.isIncome || of.facts.kind == SeriesKind.transfer) continue;
      final estimate = accepted
          .where((row) => row.targetId == of.id && _isAboutEnding(row))
          .map(_impactOf)
          .lastOrNull;
      for (final one in proofsOfPrice(of.series, of.dates, today: today)) {
        all.add(Saving(kind: .price, proof: one, of: of));
      }
      // An account that was closed says nothing of what the user cancelled.
      if (of.endedOn != null) {
        // One company may hold two contracts: what pays the other one says
        // nothing of this one. One made since is the same thing taken again.
        final others = {
          for (final other in followed)
            if (other.id != of.id &&
                other.series.terms.first.from <= of.endedOn!)
              for (final date in other.dates)
                if (date.paidBy case final one?) one.id,
        };
        if (proofOfEnd(of.series, of.dates, [
              for (final one in payments)
                if (!others.contains(one.id)) one,
            ], today: today)
            case final one?) {
          all.add(Saving(kind: .ended, proof: one, of: of, estimate: estimate));
        }
      }
    }
    for (final row in accepted) {
      if (row.suggestionType != SuggestionKind.doubled.key) continue;
      if (await _refund(row) case final one?) all.add(one);
    }
    return [
      for (final (_, one)
          in [...all.indexed]..sort((a, b) {
            final days = b.$2.proof.startedOn.compareTo(a.$2.proof.startedOn);
            return days != 0 ? days : a.$1.compareTo(b.$1);
          }))
        one,
    ];
  }

  /// Those whose estimate is what is spared by ending a series.
  static bool _isAboutEnding(SuggestionRow row) => const [
    SuggestionKind.trial,
    SuggestionKind.cancelBy,
    SuggestionKind.unused,
  ].any((kind) => kind.key == row.suggestionType);

  /// Null when the user no longer expects it back, or deleted it.
  Future<Saving?> _refund(SuggestionRow row) async {
    final back = (await _db.paidBack('p.id = ? AND p.is_reimbursable = 1', [
      Variable(row.targetId),
    ])).values.firstOrNull;
    final purchase = await RepaymentRepository(_db).purchase(row.targetId);
    if (back == null || purchase == null) return null;
    final isBack = back.sum?.missing.isZero ?? false;
    return Saving(
      kind: .refund,
      refund: purchase,
      estimate: _impactOf(row),
      proof: proofOfRefund(
        -purchase.amount,
        on: row.decidedOn!,
        backOn: isBack ? back.last?.day : null,
      ),
    );
  }
}
