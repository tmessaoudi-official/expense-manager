import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/settling.dart';

/// The reference rates kept on this phone (`CUR-002`, `ENG-013`).
final class RateRepository {
  const new(this._db);

  final StoreDatabase _db;

  $FxRateTableTable get _rates => _db.fxRateTable;

  /// The currencies that need a rate, and the first day one is needed for.
  Future<({Set<Currency> currencies, Day since})> needed(Day today) =>
      _db.transaction(() async {
        final rows = await _db
            .customSelect(
              'SELECT currency AS code FROM account WHERE deleted_at IS NULL '
              'UNION SELECT reporting_currency FROM member '
              'WHERE deleted_at IS NULL '
              'UNION SELECT original_currency FROM "transaction" '
              'WHERE original_currency IS NOT NULL AND deleted_at IS NULL',
            )
            .get();
        final first = await _db
            .customSelect(
              'SELECT min(date) AS day FROM "transaction" '
              "WHERE deleted_at IS NULL AND (fx_status <> 'none' OR id IN "
              '(SELECT leg_out_id FROM conversion WHERE deleted_at IS NULL))',
            )
            .getSingle();
        final day = first.read<String?>('day');
        return (
          currencies: {
            for (final row in rows) Currency.of(row.read<String>('code')),
          },
          since: day == null ? today : Day.parse(day),
        );
      });

  /// What was fetched so far, one line for each pair.
  Future<List<HeldRates>> held() async {
    final (oldest, newest, fetched) = (
      _rates.publishedDate.min(),
      _rates.publishedDate.max(),
      _rates.fetchedAt.max(),
    );
    final query = _db.selectOnly(_rates)
      ..addColumns([
        _rates.provider, _rates.base, _rates.quote, //
        oldest, newest, fetched,
      ])
      ..where(_rates.rateKind.isNotInValues([RateKind.derived, RateKind.user]))
      ..groupBy([_rates.provider, _rates.base, _rates.quote]);
    return [
      for (final row in await query.get())
        HeldRates(
          provider: row.readWithConverter(_rates.provider)!,
          base: Currency.of(row.read(_rates.base)!),
          quote: Currency.of(row.read(_rates.quote)!),
          oldest: Day.parse(row.read(oldest)!),
          newest: Day.parse(row.read(newest)!),
          fetchedAt: DateTime.fromMillisecondsSinceEpoch(
            row.read(fetched)!,
            isUtc: true,
          ),
        ),
    ];
  }

  /// Keeps an answer of the service. A day that had to take an older table gets
  /// its own when it comes out, never the reverse. What waited for these rates
  /// is settled with them.
  Future<void> keep(List<DatedRate> rates, Change change) =>
      _db.transaction(() async {
        for (final rate in rates) {
          await _db.putRate(rate, change);
        }
        await Settling(_db, change).all();
      });

  /// Keeps a rate the user typed for a day. It fills a gap (`ENG-013` rule 6).
  Future<void> type(FxRate rate, Change change) => keep([
    DatedRate(
      day: rate.day,
      rate: FxRate(
        base: rate.base,
        quote: rate.quote,
        value: rate.value,
        day: rate.day,
        provider: FxProvider.user,
      ),
    ),
  ], change);

  /// What converts an amount of [day], for `convert` and `estimate`.
  Future<List<FxRate>> on(Day day) => _db.ratesOn(day);

  Stream<List<FxRate>> watchOn(Day day) =>
      _db.watching({_rates}, () => _db.ratesOn(day));
}

extension Rates on StoreDatabase {
  /// The latest tables of each pair on or before [day]. A few of them: two
  /// pairs are only joined on a day both have.
  Future<List<FxRate>> ratesOn(Day day) async {
    final rows = await customSelect(
      'SELECT r.* FROM fx_rate r JOIN '
      '(SELECT provider, base, quote, max(published_date) AS latest '
      "FROM fx_rate WHERE published_date <= ?1 AND rate_kind <> 'derived' "
      'GROUP BY provider, base, quote) l '
      'ON r.provider = l.provider AND r.base = l.base AND r.quote = l.quote '
      'WHERE r.published_date <= ?1 '
      "AND r.published_date >= date(l.latest, '-15 days') "
      "AND r.rate_kind <> 'derived'",
      variables: [Variable('$day')],
      readsFrom: {fxRateTable},
    ).asyncMap(fxRateTable.mapFromRow).get();
    return [for (final row in rows) rateOf(row)];
  }

  FxRate rateOf(FxRateRow row) => FxRate(
    id: row.id,
    base: Currency.of(row.base),
    quote: Currency.of(row.quote),
    value: Decimal.parse(row.rate),
    day: row.publishedDate,
    provider: row.provider,
    kind: row.rateKind,
  );

  /// Writes the rate of a day over the one that is there, which keeps its
  /// identifier, unless that one is from a newer table. Returns the identifier.
  Future<String> putRate(DatedRate dated, Change change) async {
    final DatedRate(:day, :rate) = dated;
    final query = select(fxRateTable)
      ..where(
        (row) =>
            row.rateDate.equalsValue(day) &
            row.base.equals(rate.base.code) &
            row.quote.equals(rate.quote.code) &
            row.provider.equalsValue(rate.provider) &
            row.rateKind.equalsValue(rate.kind),
      );
    final before = await query.getSingleOrNull();
    if (before != null && before.publishedDate > rate.day) return before.id;
    final id = before?.id ?? change.newId();
    await into(fxRateTable).insertOnConflictUpdate(
      FxRateRow(
        id: id,
        rateDate: day,
        publishedDate: rate.day,
        base: rate.base.code,
        quote: rate.quote.code,
        rate: '${rate.value}',
        publishedValue: dated.printedValue?.toString(),
        publishedUnit: dated.printedUnit,
        provider: rate.provider,
        rateKind: rate.kind,
        fetchedAt: change.at,
        isCarriedForward: dated.isCarriedForward,
      ),
    );
    return id;
  }

  /// The stored rate a conversion of [day] is measured against, null when none
  /// is known. One that takes two rates is stored as one.
  Future<({String id, AppliedRate rate})?> yardstick({
    required Currency from,
    required Currency to,
    required Day day,
    required List<FxRate> rates,
    required Change change,
  }) async {
    final rate = selectRate(from: from, to: to, rates: rates, day: day);
    if (rate == null) return null;
    final id =
        rate.id ??
        await putRate(
          DatedRate(
            day: day,
            rate: FxRate.derived(rate, from: from, to: to),
          ),
          change,
        );
    return (id: id, rate: rate);
  }
}
