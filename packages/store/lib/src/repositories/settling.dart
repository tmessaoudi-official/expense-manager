import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/rate_repository.dart';

/// Brings what rests on a rate up to date: an estimate follows the rate of its
/// day, a purchase that waited gets its amount, and a conversion its yardstick.
/// What is realised never moves.
///
/// It is part of the write that makes it necessary, never a step after it: the
/// app can be killed between two writes.
final class Settling {
  new(this._db, this._change);

  final StoreDatabase _db;
  final Change _change;
  final _rates = <Day, List<FxRate>>{};

  /// [ids], and what was taken for them: each rests on the rate of its day.
  Future<void> entries(Iterable<String> ids) async {
    final all = [...ids, ...await _db.feesUnder(ids)];
    final table = _db.transactionTable;
    final purchases = _db.select(table)
      ..where(
        (row) =>
            row.id.isIn(all) &
            row.deletedAt.isNull() &
            row.fxStatus.equalsValue(FxStatus.none).not(),
      );
    for (final row in await purchases.get()) {
      await _purchase(row);
    }
    await _conversions('x.leg_out_id IN (SELECT value FROM json_each(?1))', [
      Variable(jsonEncode(all)),
    ]);
  }

  /// Everything the rates that just came in can change, however old it is: a
  /// table between the one it rests on and its own day, that one included.
  /// Before a rate the user typed, or one made of two, any table of the pair
  /// comes first, an older one too.
  Future<void> all() async {
    const fresh =
        // Worked out once. Without the word it is, for each row.
        'WITH fresh AS MATERIALIZED (SELECT DISTINCT published_date AS day '
        'FROM fx_rate '
        "WHERE fetched_at = ?1 AND rate_kind <> 'derived') ";
    const waiting =
        '(r.id IS NULL OR EXISTS (SELECT 1 FROM fresh WHERE day <= t.date '
        "AND (day >= r.published_date OR r.provider = 'user' "
        "OR r.rate_kind = 'derived')))";
    final now = [Variable(_change.at.millisecondsSinceEpoch)];
    final purchases = await _db
        .customSelect(
          '${fresh}SELECT t.* FROM "transaction" t '
          'LEFT JOIN fx_rate r ON r.id = t.reference_rate_id '
          "WHERE t.deleted_at IS NULL AND t.fx_status <> 'none' "
          'AND $waiting',
          variables: now,
        )
        .asyncMap(_db.transactionTable.mapFromRow)
        .get();
    for (final row in purchases) {
      await _purchase(row);
    }
    await _conversions(waiting, now, fresh);
  }

  /// A statement holds [rows]. What was estimated of them is what the bank
  /// took: no rate moves it any more.
  Future<void> confirm(List<TransactionRow> rows) async {
    final table = _db.transactionTable;
    final now = Value(_change.at);
    for (var i = 0; i < rows.length; i += 900) {
      await (_db.update(table)..where(
            (row) =>
                row.id.isIn([for (final one in rows.skip(i).take(900)) one.id]),
          ))
          .write(
            TransactionTableCompanion(
              status: const Value(EntryStatus.reconciled),
              updatedAt: now,
            ),
          );
    }
    for (final row in rows) {
      if (row.fxStatus != FxStatus.estimated) continue;
      final rate = realisedRate(
        from: Money(
          row.originalAmountMinor!,
          Currency.of(row.originalCurrency!),
        ),
        to: Money(row.amountMinor, Currency.of(row.currency)),
      );
      await (_db.update(
        table,
      )..where((other) => other.id.equals(row.id))).write(
        TransactionTableCompanion(
          fxStatus: const Value(FxStatus.realised),
          fxSource: const Value(FxSource.statement),
          fxRate: Value('$rate'),
          fxRateDate: const Value(null),
        ),
      );
    }
  }

  Future<void> _conversions(
    String where,
    List<Variable> variables, [
    String known = '',
  ]) async {
    final conversions = await _db
        .customSelect(
          '${known}SELECT x.id, x.reference_rate_id AS reference, t.date, '
          't.currency AS sent, i.currency AS arrived '
          'FROM conversion x JOIN "transaction" t ON t.id = x.leg_out_id '
          'JOIN "transaction" i ON i.id = x.leg_in_id '
          'LEFT JOIN fx_rate r ON r.id = x.reference_rate_id '
          'WHERE x.deleted_at IS NULL AND $where',
          variables: variables,
        )
        .get();
    for (final row in conversions) {
      final found = await _yardstick(
        row.read<String>('sent'),
        row.read<String>('arrived'),
        Day.parse(row.read<String>('date')),
      );
      if (found?.id == row.read<String?>('reference')) continue;
      final id = row.read<String>('id');
      await (_db.update(_db.conversionTable)
            ..where((other) => other.id.equals(id)))
          .write(ConversionTableCompanion(referenceRateId: Value(found?.id)));
    }
  }

  Future<({String id, AppliedRate rate})?> _yardstick(
    String from,
    String to,
    Day day,
  ) async => await _db.yardstick(
    from: Currency.of(from),
    to: Currency.of(to),
    day: day,
    rates: _rates[day] ??= await _db.ratesOn(day),
    change: _change,
  );

  Future<void> _purchase(TransactionRow row) async {
    final found = await _yardstick(
      row.originalCurrency!,
      row.currency,
      row.date,
    );
    // It never rested on a rate that is kept here: there is none to follow.
    if (found == null && row.referenceRateId == null) return;
    final isRealised = row.fxStatus == FxStatus.realised;
    final (:amount, :foreign, rate: _) = estimate(
      Money(row.originalAmountMinor!, Currency.of(row.originalCurrency!)),
      Currency.of(row.currency),
      rates: _rates[row.date]!,
      day: row.date,
    );
    // The stored rate keeps its identifier when its value is replaced, so the
    // identifier alone does not say whether anything moved.
    if (found?.id == row.referenceRateId &&
        (isRealised ||
            (amount.minor == row.amountMinor &&
                foreign.status == row.fxStatus &&
                foreign.source == row.fxSource &&
                foreign.rate?.toString() == row.fxRate &&
                foreign.rateDay == row.fxRateDate))) {
      return;
    }
    // Its date of change stays: the user did not touch it.
    var values = TransactionTableCompanion(referenceRateId: Value(found?.id));
    if (!isRealised) {
      values = values.copyWith(
        amountMinor: Value(amount.minor),
        fxStatus: Value(foreign.status),
        fxSource: Value(foreign.source),
        fxRate: Value(foreign.rate?.toString()),
        fxRateDate: Value(foreign.rateDay),
      );
      if (amount.minor != row.amountMinor) {
        await _db.rescaleSplits(
          row.id,
          amount,
          original: foreign.original.currency,
        );
      }
    }
    await (_db.update(
      _db.transactionTable,
    )..where((other) => other.id.equals(row.id))).write(values);
  }
}

extension Parts on StoreDatabase {
  /// What was taken for [ids] or covers a part of them, and in turn for that:
  /// shown, or hidden at [was].
  Future<Set<String>> feesUnder(Iterable<String> ids, {DateTime? was}) async {
    final table = transactionTable;
    final found = <String>{};
    var above = ids.toList();
    while (above.isNotEmpty) {
      final query = selectOnly(table)
        ..addColumns([table.id])
        ..where(
          (table.feeOfId.isIn(above) | table.restOfId.isIn(above)) &
              table.deletedAt.equalsNullable(was?.millisecondsSinceEpoch),
        );
      above = [
        for (final row in await query.get())
          if (found.add(row.read(table.id)!)) row.read(table.id)!,
      ];
    }
    return found;
  }

  /// The parts of [transaction] once its amount is [total], see [rescale].
  /// [original] is the currency they were typed in, null when there is none any
  /// more. Without a [change] of the user, their date of change stays.
  Future<void> rescaleSplits(
    String transaction,
    Money total, {
    required Currency? original,
    Change? change,
  }) async {
    final table = transactionSplitTable;
    final query = select(table)
      ..where(
        (row) => row.transactionId.equals(transaction) & row.deletedAt.isNull(),
      )
      ..orderBy([(row) => OrderingTerm(expression: row.sortOrder)]);
    final rows = await query.get();
    final parts = rescale([
      for (final row in rows)
        Split(
          amount: Money(row.amountMinor, total.currency),
          original: original == null || row.originalAmountMinor == null
              ? null
              : Money(row.originalAmountMinor!, original),
        ),
    ], total);
    for (final (index, row) in rows.indexed) {
      await (update(table)..where((other) => other.id.equals(row.id))).write(
        TransactionSplitTableCompanion(
          amountMinor: Value(parts[index].amount.minor),
          originalAmountMinor: Value(parts[index].original?.minor),
          updatedAt: change == null ? const Value.absent() : Value(change.at),
        ),
      );
    }
  }
}
