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

  /// [ids] and their fees, when they wait for a rate or rest on one.
  Future<void> entries(List<String> ids) async {
    final table = _db.transactionTable;
    final query = _db.select(table)
      ..where(
        (row) =>
            (row.id.isIn(ids) | row.feeOfId.isIn(ids)) &
            row.deletedAt.isNull() &
            row.fxStatus.isInValues([FxStatus.unconverted, FxStatus.estimated]),
      );
    for (final row in await query.get()) {
      await _purchase(row);
    }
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
    final conversions = await _db
        .customSelect(
          '${fresh}SELECT x.id, x.reference_rate_id AS reference, t.date, '
          't.currency AS sent, i.currency AS arrived '
          'FROM conversion x JOIN "transaction" t ON t.id = x.leg_out_id '
          'JOIN "transaction" i ON i.id = x.leg_in_id '
          'LEFT JOIN fx_rate r ON r.id = x.reference_rate_id '
          'WHERE x.deleted_at IS NULL AND $waiting',
          variables: now,
        )
        .get();
    for (final row in conversions) {
      final found = await _yardstick(
        row.read<String>('sent'),
        row.read<String>('arrived'),
        Day.parse(row.read<String>('date')),
      );
      if (found == null || found.id == row.read<String?>('reference')) continue;
      final id = row.read<String>('id');
      await (_db.update(
        _db.conversionTable,
      )..where((other) => other.id.equals(id))).write(
        ConversionTableCompanion(
          referenceRateId: Value(found.id),
          updatedAt: Value(_change.at),
        ),
      );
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
    if (found == null) return;
    final isRealised = row.fxStatus == FxStatus.realised;
    final (:amount, :foreign, rate: _) = estimate(
      Money(row.originalAmountMinor!, Currency.of(row.originalCurrency!)),
      Currency.of(row.currency),
      rates: _rates[row.date]!,
      day: row.date,
    );
    // The stored rate keeps its identifier when its value is replaced, so the
    // identifier alone does not say whether anything moved.
    if (found.id == row.referenceRateId &&
        (isRealised ||
            (amount.minor == row.amountMinor &&
                foreign.status == row.fxStatus &&
                foreign.source == row.fxSource &&
                '${foreign.rate}' == row.fxRate &&
                foreign.rateDay == row.fxRateDate))) {
      return;
    }
    var values = TransactionTableCompanion(
      referenceRateId: Value(found.id),
      updatedAt: Value(_change.at),
    );
    if (!isRealised) {
      values = values.copyWith(
        amountMinor: Value(amount.minor),
        fxStatus: Value(foreign.status),
        fxSource: Value(foreign.source),
        fxRate: Value('${foreign.rate}'),
        fxRateDate: Value(foreign.rateDay),
      );
      if (amount.minor != row.amountMinor) {
        await _db.rescaleSplits(
          row.id,
          amount,
          _change,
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
  /// The parts of [transaction] once its amount is [total], see [rescale].
  /// [original] is the currency they were typed in, null when there is none any
  /// more.
  Future<void> rescaleSplits(
    String transaction,
    Money total,
    Change change, {
    required Currency? original,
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
          updatedAt: Value(change.at),
        ),
      );
    }
  }
}
