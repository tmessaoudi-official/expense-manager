import 'package:drift/drift.dart';
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/series_repository.dart';
import 'package:store/src/repositories/setting_repository.dart';
import 'package:store/src/repositories/settling.dart';
import 'package:store/src/repositories/zakat_repository.dart';

/// The rates that were fetched, and which ledger they are in: null until one
/// took the place of another.
typedef KnownRates = ({List<HeldRates> held, String? ledger});

/// The reference rates kept on this phone (`CUR-002`, `ENG-013`).
final class RateRepository {
  const new(this._db);

  final StoreDatabase _db;

  $FxRateTableTable get _rates => _db.fxRateTable;

  /// What came in, in another currency than the purchase it repays: `r`.
  static final _repaidAbroad =
      'FROM "transaction" r JOIN "transaction" p '
      'ON p.id = r.repays_transaction_id AND p.currency <> r.currency '
      'WHERE ${isIncoming('r')} AND ${isOutgoing('p')}';

  /// The currencies that need a rate, and the first day one is needed for.
  Future<({Set<Currency> currencies, Day since})> needed(Day today) =>
      _db.transaction(() async {
        final rows = await _db
            .customSelect(
              'SELECT currency AS code FROM account WHERE deleted_at IS NULL '
              'UNION SELECT reporting_currency FROM member '
              'WHERE deleted_at IS NULL '
              'UNION SELECT original_currency FROM "transaction" '
              'WHERE original_currency IS NOT NULL AND deleted_at IS NULL '
              'UNION SELECT currency FROM event WHERE deleted_at IS NULL '
              // What is planned is shown in the money that will pay it.
              'UNION SELECT t.charge_currency FROM series_terms t '
              'JOIN series s ON s.id = t.series_id '
              'WHERE t.deleted_at IS NULL AND s.deleted_at IS NULL '
              'AND (s.ended_on IS NULL OR s.ended_on > ?)',
              variables: [Variable('$today')],
            )
            .get();
        final asked = {
          for (final row in rows) Currency.of(row.read<String>('code')),
        };
        final first = await _db
            .customSelect(
              'SELECT min(date) AS day FROM (SELECT date FROM "transaction" '
              "WHERE deleted_at IS NULL AND (fx_status <> 'none' OR id IN "
              '(SELECT leg_out_id FROM conversion WHERE deleted_at IS NULL)) '
              'UNION ALL SELECT r.date $_repaidAbroad '
              'UNION ALL SELECT t.date FROM "transaction" t JOIN event v '
              'ON v.id = t.event_id AND v.currency <> t.currency '
              'AND v.deleted_at IS NULL WHERE t.deleted_at IS NULL)',
            )
            .getSingle();
        final bought = switch (first.read<String?>('day')) {
          final day? => Day.parse(day),
          null => today,
        };
        final zakat = await ZakatRepository(_db).needed(today);
        return (
          currencies: {
            ...asked,
            ...await _stillOwed(asked, today),
            ...?zakat?.currencies,
          },
          since: zakat == null || bought < zakat.since ? bought : zakat.since,
        );
      });

  /// Those of the dates that are not settled once their series has ended, but
  /// for the ones that are [asked] for already.
  Future<Set<Currency>> _stillOwed(Set<Currency> asked, Day today) async {
    final ended = await _db
        .customSelect(
          'SELECT DISTINCT t.charge_currency AS code FROM series_terms t '
          'JOIN series s ON s.id = t.series_id '
          'WHERE t.deleted_at IS NULL AND s.deleted_at IS NULL '
          'AND s.ended_on <= ?',
          variables: [Variable('$today')],
        )
        .get();
    // Its dates are read only when they can add something.
    if (ended.every(
      (row) => asked.contains(Currency.of(row.read<String>('code'))),
    )) {
      return const {};
    }
    return {
      for (final one in await SeriesRepository(_db).all(today))
        if (!one.isAccountClosed)
          for (final date in one.dates)
            if (date.isOpen && date.day <= today) date.price.currency,
    };
  }

  /// The day of the oldest purchase, or repayment, that waits for a rate
  /// between the two.
  Future<Day?> oldestWaiting(Currency one, Currency other) =>
      _db.transaction(() async {
        final pair = [Variable<String>(one.code), Variable<String>(other.code)];
        final row = await _db
            .customSelect(
              'SELECT min(date) AS day FROM "transaction" '
              "WHERE deleted_at IS NULL AND fx_status = 'unconverted' "
              'AND (original_currency = ?1 AND currency = ?2 '
              'OR original_currency = ?2 AND currency = ?1)',
              variables: pair,
            )
            .getSingle();
        final bought = switch (row.read<String?>('day')) {
          final day? => Day.parse(day),
          null => null,
        };
        final repaid = await _db
            .customSelect(
              'SELECT DISTINCT r.date $_repaidAbroad '
              'AND (r.currency = ?1 AND p.currency = ?2 '
              'OR r.currency = ?2 AND p.currency = ?1) ORDER BY r.date',
              variables: pair,
            )
            .get();
        for (final row in repaid) {
          final day = Day.parse(row.read<String>('date'));
          if (bought != null && bought <= day) break;
          // Two rates can make one: only the calculation itself knows.
          final worth = convert(
            Money(1, one),
            other,
            rates: await _db.ratesOn(day),
            day: day,
          );
          if (worth is Unconverted) return day;
        }
        return bought;
      });

  /// What was fetched so far, one line for each pair. A fetch later than [now]
  /// was made while the clock was wrong, and does not count as one.
  Future<List<HeldRates>> held(DateTime now) async {
    final (oldest, newest, fetched) = (
      _rates.publishedDate.min(),
      _rates.publishedDate.max(),
      _rates.fetchedAt.max(
        filter: _rates.fetchedAt.isSmallerOrEqualValue(
          now.millisecondsSinceEpoch,
        ),
      ),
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
            row.read(fetched) ?? 0,
            isUtc: true,
          ),
        ),
    ];
  }

  /// What a question to the service starts from: the rates that are there, and
  /// in which ledger.
  Future<KnownRates> known(DateTime now) => _db.transaction(
    () async => (held: await held(now), ledger: await _ledger()),
  );

  /// Another one after each restore.
  Future<String?> _ledger() =>
      SettingRepository(_db).read(SettingKey.restoredAt);

  /// Keeps the answer to a question that was asked for what was known [of] the
  /// ledger, and returns whether it did. Once a backup took its place, the
  /// days between the rates of the backup and these would never be asked for.
  Future<bool> keepAnswer(
    List<DatedRate> rates,
    Change change, {
    required KnownRates of,
  }) => _db.transaction(() async {
    if (await _ledger() != of.ledger) return false;
    await keep(rates, change);
    return true;
  });

  /// Keeps an answer of the service. A day that had to take an older table gets
  /// its own when it comes out, never the reverse. What waited for these rates
  /// is settled with them.
  Future<void> keep(List<DatedRate> rates, Change change) =>
      _db.transaction(() async {
        await _db.putRates(rates, change);
        await _correct(change);
        await Settling(_db, change).all();
      });

  /// A table is one, whatever the days it stands for. When it comes again with
  /// another figure, the days it was carried to follow.
  Future<void> _correct(Change change) => _db.customUpdate(
    'UPDATE fx_rate AS o SET rate = n.rate, '
    'published_value = n.published_value, published_unit = n.published_unit, '
    'fetched_at = n.fetched_at '
    'FROM fx_rate AS n WHERE n.fetched_at = ?1 AND o.fetched_at <> ?1 '
    "AND n.rate_kind <> 'derived' AND o.rate_kind = n.rate_kind "
    'AND o.provider = n.provider AND o.base = n.base AND o.quote = n.quote '
    'AND o.published_date = n.published_date AND o.rate <> n.rate',
    variables: [Variable(change.at.millisecondsSinceEpoch)],
    updates: {_rates},
    updateKind: UpdateKind.update,
  );

  /// Keeps a rate the user typed for a day. It fills a gap (`ENG-013` rule 6).
  /// The last one typed for a day counts, whichever way round it was.
  Future<void> type(FxRate rate, Change change) => _db.transaction(() async {
    await (_db.delete(_rates)..where(
          (row) =>
              row.rateDate.equalsValue(rate.day) &
              row.provider.equalsValue(FxProvider.user) &
              row.base.equals(rate.quote.code) &
              row.quote.equals(rate.base.code),
        ))
        .go();
    await keep([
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
  });

  /// What converts an amount of [day], for `convert` and `estimate`.
  Future<List<FxRate>> on(Day day) => _db.ratesOn(day);

  Stream<List<FxRate>> watchOn(Day day) =>
      _db.watching({_rates}, () => _db.ratesOn(day));
}

extension Rates on StoreDatabase {
  /// The latest tables of each pair on or before [day], and those of the days
  /// where another pair stops: two pairs are only joined on a day both have.
  ///
  /// A row of a later day may hold a table from before [day] while its own is
  /// not out. It is left alone: that row will change.
  Future<List<FxRate>> ratesOn(Day day) async {
    final rows = await customSelect(
      'WITH known AS (SELECT * FROM fx_rate WHERE rate_date <= ?1 '
      "AND published_date <= ?1 AND rate_kind <> 'derived'), "
      // Worked out once. Without the word it is, for each row.
      'latest AS MATERIALIZED (SELECT DISTINCT max(published_date) AS day '
      'FROM known '
      'GROUP BY provider, base, quote) '
      'SELECT * FROM known r WHERE EXISTS (SELECT 1 FROM latest l '
      "WHERE r.published_date BETWEEN date(l.day, '-15 days') AND l.day)",
      variables: [Variable('$day')],
      readsFrom: {fxRateTable},
    ).asyncMap(fxRateTable.mapFromRow).get();
    return [for (final row in rows) rateOf(row)];
  }

  /// What converts an amount of any day from the [first] to the [last].
  Future<List<FxRate>> ratesBetween(Day first, Day last) async {
    final query = select(fxRateTable)
      ..where(
        (row) =>
            row.publishedDate.isBiggerThanValue('$first') &
            row.rateDate.isSmallerOrEqualValue('$last'),
      );
    return [
      ...await ratesOn(first),
      for (final row in await query.get()) rateOf(row),
    ];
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
  /// identifier, unless that one is from a newer table.
  Future<void> putRates(List<DatedRate> rates, Change change) => batch(
    (batch) => batch.insertAll(
      fxRateTable,
      [
        for (final DatedRate(:day, :rate, :printedValue, :printedUnit) in rates)
          FxRateRow(
            id: change.newId(),
            rateDate: day,
            publishedDate: rate.day,
            base: rate.base.code,
            quote: rate.quote.code,
            rate: '${rate.value}',
            publishedValue: printedValue?.toString(),
            publishedUnit: printedUnit,
            provider: rate.provider,
            rateKind: rate.kind,
            fetchedAt: change.at,
            isCarriedForward: rate.day != day,
          ),
      ],
      onConflict: DoUpdate<$FxRateTableTable, FxRateRow>.withExcluded(
        (before, row) => FxRateTableCompanion.custom(
          publishedDate: row.publishedDate,
          rate: row.rate,
          publishedValue: row.publishedValue,
          publishedUnit: row.publishedUnit,
          fetchedAt: row.fetchedAt,
          isCarriedForward: row.isCarriedForward,
        ),
        target: fxRateTable.uniqueKeys.single.toList(),
        where: (before, row) =>
            row.publishedDate.isBiggerOrEqual(before.publishedDate),
      ),
    ),
  );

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
    if (rate.id case final id?) return (id: id, rate: rate);
    final derived = FxRate.derived(rate, from: from, to: to);
    await putRates([DatedRate(day: day, rate: derived)], change);
    final query = select(fxRateTable)
      ..where(
        (row) =>
            row.rateDate.equalsValue(day) &
            row.base.equals(from.code) &
            row.quote.equals(to.code) &
            row.provider.equalsValue(derived.provider) &
            row.rateKind.equalsValue(derived.kind),
      );
    return (id: (await query.getSingle()).id, rate: rate);
  }
}
