import 'package:drift/drift.dart';
import 'package:engines/engines.dart' hide Series;
import 'package:engines/engines.dart'
    as engines
    show Series, betterUsual, newPrice, rateEffect;
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/budget_repository.dart';
import 'package:store/src/repositories/count_repository.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/joining.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/tables/series.dart';

export 'package:store/src/tables/series.dart' show SeriesKind;

/// What a series is, whatever it costs and whenever it comes back.
typedef SeriesFacts = ({
  SeriesKind kind,

  /// Null for the name of who is paid, or of the account it goes to.
  String? name,
  String? categoryId,
  bool isAutopay,
  int? noticeDays,
  Day? commitmentEndsOn,

  /// The day the user means to cancel by. Nothing changes until it is ended.
  Day? plannedEndOn,

  /// Whether its dates are announced, and how long before when the user pays by
  /// hand.
  bool isReminderOn,
  int leadDays,

  /// Whether what can be spent waits for this income.
  bool isCountedOn,

  /// Whether the balance counts the usual amount until the real one is told,
  /// when it varies.
  bool isEstimateCounted,

  /// Whether it is asked how much a subscription is used (`WTH-002`).
  bool isUseAsked,
});

/// Until when a trial lasts, and what it costs.
typedef Trial = ({Day endsOn, Money price});

/// What is agreed, as a form shows it.
typedef Agreed = ({
  /// The next date to be paid.
  Day first,
  Recurrence recurrence,

  /// The one that lasts, in the currency it is charged in.
  Money price,
  String accountId,

  /// For a transfer, and for nothing else.
  String? toAccountId,

  /// The name of who is paid, or of who pays. For everything but a transfer.
  String? payee,
  bool isAmountVariable,

  /// The least of an income, or the most of a bill, when the amount varies.
  Money? careful,
  bool isChargeUnknown,
  Trial? trial,
});

/// Why a change of a series is refused.
enum SeriesProblem {
  /// The amount is zero, or below.
  noAmount,

  /// Nobody is paid, or a transfer goes nowhere or to its own account.
  nobody,

  /// The least of an income is not below the usual amount, or the most of a
  /// bill not above it.
  oddCareful,

  /// The trial is in another currency, or costs less than nothing.
  oddTrial,

  /// The next date is not after the last one that was settled.
  alreadySettled,

  /// Such a payment is not there.
  noPayment,

  /// There is nothing left to change: it was said a moment before.
  alreadySaid,

  /// An undo comes after another change.
  changedSince,
}

final class SeriesRefused implements Exception {
  const new(this.problem);

  final SeriesProblem problem;

  @override
  String toString() => 'SeriesRefused: ${problem.name}';
}

/// A series with each of its dates, as they are today.
final class Followed {
  const new({
    required this.facts,
    required this.dates,
    required this.today,
    required this.series,
    required this.isAccountClosed,
    required this.recordedOn,
    this.toCheck = const [],
    this.putOff = const {},
    this.keepsPast = false,
    this.endedOn,
    this.payee,
    this.cancelUrl,
    this.cancelNotes,
  });

  String get id => series.id;
  final SeriesFacts facts;
  final engines.Series series;

  /// The oldest first.
  final List<DueDate> dates;
  final Day today;

  /// Those whose amount is asked for now (`ENG-035`), the oldest first.
  final List<ToCheck> toCheck;

  /// "Later": the day it comes back, for some of the dates.
  final Map<Day, Day> putOff;

  /// The day the user wrote it down.
  final Day recordedOn;

  /// The last day that something is expected. The user said so.
  final Day? endedOn;

  /// Nothing is expected of an account that is closed.
  final bool isAccountClosed;

  /// Its dates begin the periods of a budget: those that are over stay.
  final bool keepsPast;

  /// Who is paid now, with what the user keeps to cancel.
  final String? payee;
  final String? cancelUrl;
  final String? cancelNotes;

  bool get isIncome => series.isIncome;

  /// The next date to be paid, after everything that was settled.
  DueDate? get next => firstOpen(dates, today: today);

  /// Those that hold for the [next] date.
  Terms get terms => series.termsOn(next?.day ?? today);

  /// What is still to be paid and whose day has come, the oldest first.
  Iterable<DueDate> get waiting =>
      dates.where((date) => date.isOpen && date.day <= today);

  /// A better guess of an amount that varies.
  BetterUsual? get betterUsual => engines.betterUsual(dates, today: today);

  NewPrice? get newPrice => engines.newPrice(dates, today: today);

  /// What the rate alone changed for the last payment (`INS-005`).
  RateEffect? get rateEffect => engines.rateEffect(dates);

  /// The last day to cancel it. Null when nobody knows, and when nothing comes.
  Day? get cancelBefore => next == null
      ? null
      : cancelBy(
          terms.recurrence,
          anchor: terms.anchor,
          today: today,
          noticeDays: facts.noticeDays,
          commitmentEndsOn: facts.commitmentEndsOn,
        );

  /// The first day that can be the next date: what was settled stays.
  Day? get earliest => lastSettled(dates, today: today)?.addDays(1);

  /// What a form of it shows. When nothing comes, its first date is the first
  /// day that could be one from today on.
  Agreed get agreed => (
    first:
        next?.day ??
        switch (earliest) {
          final day? when day > today => day,
          _ => today,
        },
    recurrence: terms.recurrence,
    price: terms.price,
    accountId: terms.accountId,
    toAccountId: terms.toAccountId,
    payee: payee,
    isAmountVariable: terms.isAmountVariable,
    careful: terms.careful,
    isChargeUnknown: terms.isChargeUnknown,
    trial: switch (terms.trialEndsOn) {
      final end? => (endsOn: end, price: terms.trialPrice!),
      null => null,
    },
  );

  /// What the dates become with [next] in the place of [agreed]. None depends
  /// on who is paid.
  TermsChange change(Agreed next, {required bool keepsOpen}) =>
      _change(next, keepsOpen: keepsOpen, payeeId: terms.payeeId);

  TermsChange _change(
    Agreed next, {
    required bool keepsOpen,
    required String? payeeId,
  }) => changeTerms(
    series,
    dates,
    _termsOf(next, payeeId, toleranceBp: terms.toleranceBp),
    today: today,
    keepsOpen: keepsOpen,
    keepsPast: keepsPast,
    // What fell due after the account was closed was not to be paid.
    overSince:
        isAccountClosed &&
            (next.accountId, next.toAccountId) !=
                (terms.accountId, terms.toAccountId)
        ? series.endedOn
        : null,
  );
}

Terms _termsOf(
  Agreed agreed,
  String? payeeId, {
  int toleranceBp = defaultToleranceBp,
}) => Terms(
  from: agreed.first,
  anchor: agreed.first,
  recurrence: agreed.recurrence,
  price: agreed.price,
  accountId: agreed.accountId,
  toAccountId: agreed.toAccountId,
  payeeId: payeeId,
  isAmountVariable: agreed.isAmountVariable,
  careful: agreed.careful,
  isChargeUnknown: agreed.isChargeUnknown,
  toleranceBp: toleranceBp,
  trialEndsOn: agreed.trial?.endsOn,
  trialPrice: agreed.trial?.price,
);

/// A row as it was read, that can be written again.
final class _Kept<T extends Table, D extends DataClass> {
  const new(this.table, this.row);

  final TableInfo<T, D> table;
  final D row;

  /// What it says, whenever it was written.
  String get text => '${row.toJson()..remove('updatedAt')}';

  Map<String, Expression> get values => (row as Insertable<D>).toColumns(false);

  /// Writes it again as it was, or as a row that is gone.
  Future<void> putBack(StoreDatabase db, DateTime at, {required bool isGone}) {
    final now = Variable(at.millisecondsSinceEpoch);
    return db
        .update(table)
        .replace(
          RawValuesInsertable({
            ...values,
            'updated_at': now,
            if (isGone) 'deleted_at': now,
          }),
        );
  }
}

typedef _Rows = Map<String, _Kept<Table, DataClass>>;

/// What a change replaced: [SeriesRepository.undo] puts it back.
final class SeriesUndo {
  const new _(
    this._before,
    this._after, {
    required this.at,
    this.entryId,
    this._explained = const [],
  });

  final _Rows _before;
  final _Rows _after;
  final DateTime at;

  /// The entry that the change wrote.
  final String? entryId;

  /// The counts that held that entry already.
  final List<ExplainedCount> _explained;
}

/// What comes back (`OBL-001`): bills, subscriptions, income and transfers.
/// Only what the user said is kept; the rest is worked out at each read
/// (`ENG-008`).
final class SeriesRepository {
  const new(this._db);

  final StoreDatabase _db;

  $SeriesTableTable get _series => _db.seriesTable;
  $SeriesTermsTableTable get _terms => _db.seriesTermsTable;
  $OccurrenceTableTable get _occurrences => _db.occurrenceTable;
  $SeriesRefusalTableTable get _refusals => _db.seriesRefusalTable;

  Stream<T> _watching<T>(Future<T> Function() read) =>
      _db.watching(readTables, read);

  /// What a series is worked out from.
  Set<TableInfo<Table, Object?>> get readTables => {
    ...EntryRepository(_db).readTables,
    _series,
    _terms,
    _occurrences,
    _refusals,
    _db.snoozeTable,
    _db.cashCountTable,
    _db.accountTable,
    _db.budgetTable,
    _db.budgetCycleTable,
  };

  /// Every series with its dates, in the order they were made, now and after
  /// each change.
  Stream<List<Followed>> watch(Day today) =>
      _watching(() async => [...(await _read(today)).values]);

  /// The same, once. The dates go on [until] a later day when it is given.
  Future<List<Followed>> all(Day today, {Day? until}) async => [
    ...(await _read(today, until: until)).values,
  ];

  Future<Map<String, Followed>> _read(Day today, {Day? until}) async {
    if (await _db.householdOrNull() == null) return const {};
    final rows =
        await (_db.select(_series)
              ..where((row) => row.deletedAt.isNull())
              ..orderBy([
                (row) => OrderingTerm(expression: row.createdAt),
                (row) => OrderingTerm(expression: row.id),
              ]))
            .get();
    if (rows.isEmpty) return const {};
    final terms = <String, List<SeriesTermsRow>>{};
    for (final row in await (_db.select(
      _terms,
    )..where((row) => row.deletedAt.isNull())).get()) {
      (terms[row.seriesId] ??= []).add(row);
    }
    final said = <String, Map<Day, Said>>{};
    for (final row in await (_db.select(
      _occurrences,
    )..where((row) => row.deletedAt.isNull())).get()) {
      (said[row.seriesId] ??= {})[row.dueOn] = switch (row) {
        OccurrenceRow(decision: .skipped) => const Skipped(),
        OccurrenceRow(decision: .matched, matchedTransactionId: final id?) =>
          PaidBy(id),
        OccurrenceRow(matchedTransactionId: final id?) => SettledBefore(id),
        _ => throw StateError('A decision without its payment'),
      };
    }
    final refused = <String, Set<String>>{};
    for (final row in await (_db.select(
      _refusals,
    )..where((row) => row.deletedAt.isNull())).get()) {
      (refused[row.seriesId] ??= {}).add(row.transactionId);
    }
    final accounts = {
      for (final row in await _db.select(_db.accountTable).get()) row.id: row,
    };
    final closed = {
      for (final row in accounts.values)
        if (row.archivedAt case final at?) row.id: _dayOf(at),
    };
    final all = [
      for (final row in rows)
        if (terms[row.id] case final its?)
          engines.Series(
            id: row.id,
            isIncome: row.kind == SeriesKind.income,
            terms: its.map(termsOfRow),
            said: said[row.id] ?? const {},
            refused: refused[row.id] ?? const {},
            endedOn: _earliest([row.endedOn, ..._closing(its, closed)]),
            askedFrom: row.askedFrom,
          ),
    ];
    final payments = await this.payments();
    final dates = follow(all, payments, today: today, until: until);
    final settling = {
      for (final its in dates.values)
        for (final date in its) ?date.paidBy?.id,
    };
    final free = [
      for (final one in payments)
        if (!settling.contains(one.id)) one,
    ];
    final putOff = await _putOff();
    final proven = await _provenOn(accounts.values);
    final payees = {
      for (final row in await (_db.select(
        _db.payeeTable,
      )..where((row) => row.deletedAt.isNull())).get())
        row.id: row,
    };
    final series = {for (final one in all) one.id: one};
    final followed = await _db.followedIncomes();
    final stood = Stood();
    return {
      for (final row in rows)
        if (series[row.id] case final one?)
          row.id: _followed(
            row,
            one,
            dates[row.id]!,
            today,
            payees,
            isAccountClosed: _closing(terms[row.id]!, closed).isNotEmpty,
            putOff: putOff[row.id] ?? const {},
            toCheck: _closing(terms[row.id]!, closed).isNotEmpty
                ? const []
                : toCheck(
                    dates[row.id]!,
                    today: today,
                    putOff: putOff[row.id] ?? const {},
                    codeOf: (id) => accounts[id]?.currency,
                    isCounted: row.isEstimateCounted,
                    isSure: row.isIncomeGuaranteed,
                    free: free,
                    stood: stood,
                    provenOn: (id) => proven[id],
                    categoryId: row.categoryId,
                  ),
            // What was typed wrong a moment ago is put right everywhere.
            keepsPast:
                followed.contains(row.id) && _dayOf(row.createdAt) != today,
          ),
    };
  }

  /// The dates of each series that the user put off, and to which day.
  Future<Map<String, Map<Day, Day>>> _putOff() async {
    final all = <String, Map<Day, Day>>{};
    for (final row
        in await (_db.select(_db.snoozeTable)..where(
              (row) =>
                  row.targetType.equals('occurrence') & row.deletedAt.isNull(),
            ))
            .get()) {
      final [id, day] = row.targetId.split('/');
      (all[id] ??= {})[Day.parse(day)] = row.untilOn;
    }
    return all;
  }

  /// The last day until which the user or the bank said what each account
  /// holds: its last statement or count, or the day before its opening balance.
  Future<Map<String, Day>> _provenOn(Iterable<AccountRow> accounts) async {
    final counted = {
      for (final row
          in await _db
              .customSelect(
                'SELECT account_id, max(counted_on) AS day FROM cash_count '
                'WHERE deleted_at IS NULL GROUP BY account_id',
              )
              .get())
        row.read<String>('account_id'): Day.parse(row.read<String>('day')),
    };
    return {
      for (final row in accounts)
        row.id: ?_latest([
          row.lastReconciledOn,
          counted[row.id],
          if (row.isOpeningKnown) row.openingDate.addDays(-1),
        ]),
    };
  }

  static Day? _latest(Iterable<Day?> days) => days.nonNulls.fold(
    null,
    (last, day) => last == null || last < day ? day : last,
  );

  Followed _followed(
    SeriesRow row,
    engines.Series series,
    List<DueDate> dates,
    Day today,
    Map<String, PayeeRow> payees, {
    required bool isAccountClosed,
    required bool keepsPast,
    required List<ToCheck> toCheck,
    required Map<Day, Day> putOff,
  }) {
    final next = firstOpen(dates, today: today)?.day ?? today;
    final payee = payees[series.termsOn(next).payeeId];
    return Followed(
      facts: (
        kind: row.kind,
        name: row.name,
        categoryId: row.categoryId,
        isAutopay: row.isAutopay,
        noticeDays: row.noticePeriodDays,
        commitmentEndsOn: row.commitmentEndsOn,
        plannedEndOn: row.plannedEndOn,
        isReminderOn: row.isReminderOn,
        leadDays: row.reminderLeadDays,
        isCountedOn: row.isIncomeGuaranteed,
        isEstimateCounted: row.isEstimateCounted,
        isUseAsked: row.isUseAsked,
      ),
      series: series,
      dates: dates,
      today: today,
      recordedOn: _dayOf(row.createdAt),
      endedOn: row.endedOn,
      isAccountClosed: isAccountClosed,
      keepsPast: keepsPast,
      toCheck: toCheck,
      putOff: putOff,
      payee: payee?.displayName,
      cancelUrl: payee?.cancelUrl,
      cancelNotes: payee?.cancelNotes,
    );
  }

  /// The days that the accounts of the last terms were closed.
  static Iterable<Day> _closing(
    List<SeriesTermsRow> terms,
    Map<String, Day> closed,
  ) {
    final last = terms.reduce(
      (a, b) => a.effectiveFrom < b.effectiveFrom ? b : a,
    );
    return [?closed[last.accountId], ?closed[last.toAccountId]];
  }

  static Day _dayOf(DateTime at) => switch (at.toLocal()) {
    DateTime(:final year, :final month, :final day) => Day(year, month, day),
  };

  static Day? _earliest(Iterable<Day?> days) => days.nonNulls.fold(
    null,
    (least, day) => least == null || day < least ? day : least,
  );

  /// Money that comes back for a purchase.
  static final _paysBack =
      'EXISTS (SELECT 1 FROM "transaction" o '
      'WHERE o.id = b.repays_transaction_id AND ${isOutgoing('o')})';

  /// What a count of the cash could not explain is no entry of anybody.
  static const _isGap =
      'EXISTS (SELECT 1 FROM cash_count k '
      'WHERE k.adjustment_transaction_id = b.id AND k.deleted_at IS NULL)';

  /// Entries as what can settle a date: see [_settlementOf].
  static const _payments =
      'SELECT t.id, t.date, t.account_id, t.amount_minor AS amount, '
      't.currency, t.original_amount_minor AS original, '
      't.original_currency, t.is_history, '
      "t.fx_status = 'unconverted' AS is_waiting, "
      "t.fx_status = 'estimated' AS is_estimated, t.payee_id, "
      'p.account_id AS to_id, p.amount_minor AS arrived, '
      'p.currency AS arrived_currency, '
      // Two parts may be of one category, each for someone.
      '(SELECT CASE WHEN count(c.category_id) = count(*) '
      'AND count(DISTINCT c.category_id) = 1 THEN max(c.category_id) END '
      'FROM transaction_split c WHERE c.transaction_id = t.id '
      'AND c.deleted_at IS NULL) AS category '
      'FROM "transaction" t '
      'LEFT JOIN "transaction" p ON p.id = t.transfer_peer_id '
      // A fee is no payment of a bill (rule 4 of `ENG-008`).
      'WHERE t.deleted_at IS NULL AND t.fee_of_id IS NULL ';

  /// Every payment that could settle a date, in the order they were made:
  /// those of the payees and of the ways between accounts that a series has,
  /// and those that the user named. The incomes that an income to check may be
  /// are among them, whoever paid, and the ones of the category of a bill to
  /// check, whoever was paid.
  Future<List<Settlement>> payments() async {
    final rows = await _db
        .customSelect(
          'WITH agreed AS (SELECT t.payee_id, t.account_id, t.to_account_id '
          'FROM series_terms t WHERE t.deleted_at IS NULL), '
          'since AS (SELECT date(min(anchor_date), ?1) AS day '
          'FROM series_terms WHERE deleted_at IS NULL) '
          '$_payments AND t.id IN ( '
          'SELECT b.id FROM "transaction" b '
          'WHERE b.payee_id IN (SELECT payee_id FROM agreed) '
          'AND b.date >= (SELECT day FROM since) '
          'AND NOT $_paysBack '
          'UNION ALL SELECT b.id FROM "transaction" b '
          'WHERE b.account_id IN (SELECT account_id FROM agreed '
          'WHERE to_account_id IS NOT NULL) '
          'AND b.date >= (SELECT day FROM since) '
          'AND b.transfer_peer_id IS NOT NULL AND b.amount_minor < 0 '
          'AND b.rest_of_id IS NULL '
          'UNION ALL SELECT b.id FROM series s '
          'JOIN series_terms a ON a.series_id = s.id '
          'AND a.deleted_at IS NULL AND a.is_amount_variable '
          'JOIN "transaction" b ON b.account_id = a.account_id '
          "WHERE s.deleted_at IS NULL AND s.kind = 'income' "
          'AND b.date >= date(s.asked_from, ?1) AND ${isIncoming('b')} '
          'AND NOT $_paysBack AND NOT $_isGap '
          'UNION ALL SELECT b.id FROM series s '
          'JOIN series_terms a ON a.series_id = s.id '
          'AND a.deleted_at IS NULL AND a.is_amount_variable '
          'JOIN "transaction" b ON b.account_id = a.account_id '
          'JOIN transaction_split c ON c.transaction_id = b.id '
          'AND c.category_id = s.category_id AND c.deleted_at IS NULL '
          "WHERE s.deleted_at IS NULL AND s.kind IN ('bill', 'subscription') "
          'AND b.date >= date(s.asked_from, ?1) AND ${isOutgoing('b')} '
          'AND NOT $_isGap '
          'UNION ALL SELECT b.id FROM occurrence c '
          'JOIN "transaction" b ON b.id = c.matched_transaction_id '
          'WHERE c.deleted_at IS NULL '
          "AND (c.decision = 'matched' OR NOT $_paysBack)) "
          'ORDER BY t.date, t.created_at, t.id',
          variables: [const Variable('-$daysEarly days')],
        )
        .get();
    return [for (final row in rows) _settlementOf(row)];
  }

  static Settlement _settlementOf(QueryRow row) {
    Money? money(String amount, String currency) =>
        switch (row.read<int?>(amount)) {
          final minor? => Money(minor, Currency.of(row.read(currency))),
          null => null,
        };
    final to = row.read<String?>('to_id');
    final own = money('amount', 'currency')!;
    final original = money('original', 'original_currency');
    return Settlement(
      id: row.read('id'),
      day: Day.parse(row.read('date')),
      accountId: row.read('account_id'),
      toAccountId: to,
      payeeId: row.read('payee_id'),
      categoryId: row.read('category'),
      isIncome: to == null && !(original ?? own).isNegative,
      isHistory: row.read('is_history'),
      isEstimated: row.read('is_estimated'),
      // One that waits for its rate cost nobody knows what.
      amount: (row.read<bool>('is_waiting') ? original! : own).abs(),
      charged: to == null
          ? original?.abs()
          : money('arrived', 'arrived_currency')!.abs(),
    );
  }

  /// What the series [id] cost through time (`OBL-010`), and again after each
  /// change. Null when it is gone.
  Stream<BillPrices?> watchPrices(String id, Day today) => _watching(
    () => _db.transaction(() async {
      final all = await _read(today);
      final of = all[id];
      if (of == null) return null;
      final settling = {
        for (final one in all.values)
          for (final date in one.dates) ?date.paidBy?.id,
      };
      return billPrices(
        of.dates,
        earlier: [
          for (final one in await _ofCategory(of, today))
            if (!settling.contains(one.id) &&
                !of.series.refused.contains(one.id))
              one,
        ],
      );
    }),
  );

  /// The payments until [today] of the category and the direction of a series,
  /// on the accounts it has had.
  Future<List<Settlement>> _ofCategory(Followed of, Day today) async {
    final category = of.facts.categoryId;
    if (category == null || of.facts.kind == SeriesKind.transfer) {
      return const [];
    }
    final accounts = {for (final one in of.series.terms) one.accountId};
    final any = [for (var at = 0; at < accounts.length; at++) '?${at + 3}'];
    final rows = await _db
        .customSelect(
          '$_payments AND t.id IN ( '
          'SELECT b.id FROM transaction_split c '
          'JOIN "transaction" b ON b.id = c.transaction_id '
          'WHERE c.category_id = ?1 AND c.deleted_at IS NULL '
          'AND b.date <= ?2 AND b.account_id IN (${any.join(', ')}) '
          'AND ${of.isIncome ? isIncoming('b') : isOutgoing('b')} '
          'AND NOT $_paysBack AND NOT $_isGap) '
          'ORDER BY t.date, t.created_at, t.id',
          variables: [
            Variable(category),
            Variable('$today'),
            for (final one in accounts) Variable(one),
          ],
        )
        .get();
    return [
      for (final row in rows)
        if (_settlementOf(row) case final one when one.categoryId == category)
          one,
    ];
  }

  /// Something new that comes back. With [paidBy], the first date was settled
  /// by that payment.
  Future<({String id, SeriesUndo undo})> create(
    SeriesFacts facts,
    Agreed agreed,
    Change change, {
    String? paidBy,
  }) async {
    final id = change.newId();
    final undo = await _write(change, () async {
      _check(facts, agreed);
      await _keepMatches(agreed.first, change);
      await _db
          .into(_series)
          .insert(
            _factsOf(facts, change).copyWith(
              id: Value(id),
              householdId: Value(await _db.household()),
              createdAt: Value(change.at),
              askedFrom: Value(change.today),
            ),
          );
      await _writeTerms(id, [
        _termsOf(agreed, await _payee(agreed, change)),
      ], change);
      if (paidBy != null) await _link(id, agreed.first, paidBy, change);
      return null;
    });
    return (id: id, undo: undo);
  }

  /// What the user says of a series now. With [agreed], from its next date on:
  /// what comes before stays, the open dates before it too when [keepsOpen].
  Future<SeriesUndo> change(
    String id,
    SeriesFacts facts,
    Change change, {
    Agreed? agreed,
    bool keepsOpen = true,
  }) => _write(change, mayBeSame: true, () async {
    final now = await _one(id, change);
    await _writeFacts(id, _factsOf(facts, change));
    if (agreed == null) return null;
    _check(facts, agreed);
    final settled = lastSettled(now.dates, today: change.today);
    if (settled != null && agreed.first <= settled) {
      throw const SeriesRefused(SeriesProblem.alreadySettled);
    }
    final next = now._change(
      agreed,
      keepsOpen: keepsOpen,
      payeeId: await _payee(agreed, change),
    );
    await _keepMatches(
      [
        for (final one in next.terms)
          if (!now.series.terms.contains(one)) one.from,
      ].fold(agreed.first, (least, day) => day < least ? day : least),
      change,
    );
    await _writeTerms(id, next.terms, change);
    await _db.movePlannedPeriods(id, change);
    for (final day in next.dropped) {
      await _forget(id, day, change);
    }
    for (final day in next.passed) {
      await _say(id, day, .skipped, null, change);
    }
    for (final MapEntry(key: was, value: becomes) in next.skips.entries) {
      await _forget(id, was, change);
      if (becomes != null) await _say(id, becomes, .skipped, null, change);
    }
    return null;
  });

  /// The new price is the agreed one from the next date on (`INS-004`).
  Future<SeriesUndo> keepPrice(String id, Change change) async {
    final now = await _db.transaction(() => _one(id, change));
    final (price, was) = (now.newPrice, now.agreed);
    if (price == null) throw const SeriesRefused(SeriesProblem.alreadySaid);
    return await this.change(
      id,
      now.facts,
      change,
      agreed: _priced(was, price.now, was.careful),
    );
  }

  /// The series of a ledger from before amounts were asked for are asked about
  /// from [today] on (`ENG-035` rule 1). It does nothing to the others.
  Future<void> askFrom(Day today) =>
      (_db.update(_series)..where((row) => row.askedFrom.isNull())).write(
        SeriesTableCompanion(askedFrom: Value(today)),
      );

  /// The usual amount is what the last payments say, from the next date on
  /// (`ENG-035` rule 6). An amount to be careful with that it passes is
  /// dropped.
  Future<SeriesUndo> keepUsual(String id, Change change) async {
    final now = await _db.transaction(() => _one(id, change));
    final (better, was) = (now.betterUsual, now.agreed);
    if (better == null) throw const SeriesRefused(SeriesProblem.alreadySaid);
    final careful = was.careful;
    return await this.change(
      id,
      now.facts,
      change,
      agreed: _priced(
        was,
        better.now,
        careful != null &&
                _isCareful(careful, better.now, isIncome: now.isIncome)
            ? careful
            : null,
      ),
    );
  }

  static Agreed _priced(Agreed was, Money price, Money? careful) => (
    first: was.first,
    recurrence: was.recurrence,
    price: price,
    accountId: was.accountId,
    toAccountId: was.toAccountId,
    payee: was.payee,
    isAmountVariable: was.isAmountVariable,
    careful: careful,
    isChargeUnknown: was.isChargeUnknown,
    trial: was.trial,
  );

  /// Whether [careful] is the least of an income, or the most of a bill, that
  /// is usually of [price].
  static bool _isCareful(
    Money careful,
    Money price, {
    required bool isIncome,
  }) =>
      careful.currency.code == price.currency.code &&
      careful.minor > 0 &&
      (isIncome ? careful < price : careful > price);

  /// Nothing is to be paid on [day].
  Future<SeriesUndo> skip(String id, Day day, Change change) =>
      _write(change, () async {
        await _say(id, day, .skipped, null, change);
        return null;
      });

  /// The user takes back what they said of [day].
  Future<SeriesUndo> unsay(String id, Day day, Change change) =>
      _write(change, () async {
        await _forget(id, day, change);
        return null;
      });

  /// The user says that [paymentId] settled [day]. It settles no other date
  /// from then on.
  Future<SeriesUndo> link(
    String id,
    Day day,
    String paymentId,
    Change change,
  ) => _write(change, () async {
    await _link(id, day, paymentId, change);
    return null;
  });

  /// The user says that [paymentId] is no payment of this series.
  Future<SeriesUndo> refuse(String id, String paymentId, Change change) =>
      _write(change, () async {
        for (final row in await _saidOf(paymentId)) {
          if (row.seriesId == id) await _forget(id, row.dueOn, change);
        }
        final row =
            await (_db.select(_refusals)..where(
                  (row) =>
                      row.seriesId.equals(id) &
                      row.transactionId.equals(paymentId),
                ))
                .getSingleOrNull();
        await _put(
          _refusals,
          row,
          SeriesRefusalTableCompanion(
            seriesId: Value(id),
            transactionId: Value(paymentId),
          ),
          change,
        );
        return null;
      });

  /// Writes the payment of [day], dated [on], at the price of that day, and
  /// says that it settled it. Only when the account is in the currency of the
  /// price: nobody knows what it cost otherwise. The user said that the counts
  /// [explained] held it already.
  Future<SeriesUndo> pay(
    String id,
    Day day, {
    required Day on,
    required Change change,
    List<ExplainedCount> explained = const [],
  }) => _write(change, explained: explained, () async {
    final entry = await _entryOf(id, day, on: on, change: change);
    final [paymentId] = await EntryRepository(_db).save([entry], change);
    for (final count in explained) {
      await CountRepository(_db).explain(count, change, by: paymentId);
    }
    await _link(id, day, paymentId, change);
    return paymentId;
  });

  /// The counts of the cash that may hold what [pay] would write: a question
  /// for the user, before it (`LED-010` acceptance 5).
  Future<List<ExplainedCount>> explainedBy(
    String id,
    Day day, {
    required Day on,
    required Change change,
  }) => _db.transaction(
    () async =>
        await CountRepository(_db)
            .explainedBy(await _entryOf(id, day, on: on, change: change)),
  );

  /// What the payment of [day] is, when it is made [on] a day.
  Future<Entry> _entryOf(
    String id,
    Day day, {
    required Day on,
    required Change change,
  }) async {
    final now = await _one(id, change);
    final date = now.dates.firstWhere((one) => one.day == day);
    if (!date.isOpen) throw const SeriesRefused(SeriesProblem.alreadySaid);
    final terms = date.terms;
    if (terms.toAccountId case final to?) {
      return Transfer(
        fromId: terms.accountId,
        toId: to,
        day: on,
        sent: date.price,
        received: date.price,
        expiresOn: await _lastDay(to, on),
      );
    }
    final amount = now.isIncome ? date.price : -date.price;
    final payee = await (_db.select(
      _db.payeeTable,
    )..where((row) => row.id.equals(terms.payeeId!))).getSingle();
    return Payment(
      accountId: terms.accountId,
      day: on,
      amount: amount,
      splits: [Split(categoryId: now.facts.categoryId, amount: amount)],
      payee: payee.displayName,
      expiresOn: now.isIncome ? await _lastDay(terms.accountId, on) : null,
    );
  }

  /// Until when what arrives there on [day] can be used.
  Future<Day?> _lastDay(String accountId, Day day) async =>
      (await AccountRepository(_db).read(accountId))?.lastDayOf(day);

  /// Nothing is expected after [day]. Null when it goes on.
  Future<SeriesUndo> end(String id, Day? day, Change change) =>
      _facts(id, SeriesTableCompanion(endedOn: Value(day)), change);

  /// The user means to cancel by [day], or does not any more.
  Future<SeriesUndo> planEnd(String id, Day? day, Change change) =>
      _facts(id, SeriesTableCompanion(plannedEndOn: Value(day)), change);

  /// Whether it is asked, once a month, how much it is used (`WTH-002`).
  Future<SeriesUndo> askUse(String id, Change change, {required bool isOn}) =>
      _facts(id, SeriesTableCompanion(isUseAsked: Value(isOn)), change);

  /// It is gone, with all that was said of it. The payments stay.
  Future<SeriesUndo> delete(String id, Change change) =>
      _facts(id, SeriesTableCompanion(deletedAt: Value(change.at)), change);

  Future<SeriesUndo> _facts(
    String id,
    SeriesTableCompanion values,
    Change change,
  ) => _write(change, () async {
    await _writeFacts(id, values.copyWith(updatedAt: Value(change.at)));
    return null;
  });

  /// Puts back what a change replaced, and takes away the entry it wrote.
  /// Refused when something of it changed since.
  Future<void> undo(SeriesUndo undo, Change change) => _db.transaction(
    () async {
      final now = await _kept();
      if (undo.entryId case final id?) {
        final entry = await (_db.select(
          _db.transactionTable,
        )..where((row) => row.id.equals(id))).getSingleOrNull();
        if (entry == null || entry.updatedAt.isAfter(undo.at)) {
          throw const SeriesRefused(SeriesProblem.changedSince);
        }
      }
      final touched = {
        for (final MapEntry(:key, :value) in undo._after.entries)
          if (undo._before[key]?.text != value.text) key: value,
      };
      for (final MapEntry(:key, :value) in touched.entries) {
        if (now[key]?.text != value.text) {
          throw const SeriesRefused(SeriesProblem.changedSince);
        }
      }
      for (final MapEntry(:key, :value) in touched.entries) {
        final before = undo._before[key];
        // As when a series is deleted: a budget can rest on what was agreed.
        if (value.row case SeriesTermsRow(:final seriesId)
            when !undo._before.containsKey(seriesId)) {
          continue;
        }
        await (before ?? value).putBack(_db, change.at, isGone: before == null);
      }
      await _oneDateEach(change);
      if (undo.entryId case final id?) {
        await EntryRepository(_db).delete(
          id,
          change,
          evenReconciled: undo._explained.any((one) => one.isStatement),
        );
      }
      for (final count in undo._explained) {
        await CountRepository(_db).unexplain(count, change);
      }
    },
  );

  /// Does all of [write] or nothing. A change that leaves everything as it was
  /// is refused, unless it [mayBeSame]: its undo would do nothing.
  Future<SeriesUndo> _write(
    Change change,
    Future<String?> Function() write, {
    bool mayBeSame = false,
    List<ExplainedCount> explained = const [],
  }) => _db.transaction(() async {
    final before = await _kept();
    final entryId = await write();
    final after = await _kept();
    final isSame =
        before.length == after.length &&
        after.entries.every((it) => before[it.key]?.text == it.value.text);
    if (isSame && !mayBeSame) {
      throw const SeriesRefused(SeriesProblem.alreadySaid);
    }
    return SeriesUndo._(
      before,
      after,
      at: change.at,
      entryId: entryId,
      explained: explained,
    );
  });

  Future<_Rows> _kept() async => {
    ...await _rowsOf(_series, (row) => row.id),
    ...await _rowsOf(_terms, (row) => row.id),
    ...await _rowsOf(_occurrences, (row) => row.id),
    ...await _rowsOf(_refusals, (row) => row.id),
    // A change of the periods that is to come goes with the paydays.
    ...await _rowsOf(_db.budgetCycleTable, (row) => row.id),
    ...await _rowsOf(_db.budgetLineTable, (row) => row.id),
  };

  Future<_Rows> _rowsOf<T extends Table, D extends DataClass>(
    TableInfo<T, D> table,
    String Function(D row) id,
  ) async => {
    for (final row in await _db.select(table).get())
      id(row): _Kept<T, D>(table, row),
  };

  Future<Followed> _one(String id, Change change) async =>
      (await _read(change.today))[id] ??
      (throw ArgumentError.value(id, 'id', 'no such series'));

  static void _check(SeriesFacts facts, Agreed agreed) {
    final isTransfer = facts.kind == SeriesKind.transfer;
    final hasPayee = agreed.payee?.trim().isNotEmpty ?? false;
    final trial = agreed.trial;
    final problem = agreed.price.minor <= 0
        ? SeriesProblem.noAmount
        : isTransfer != (agreed.toAccountId != null) ||
              isTransfer == hasPayee ||
              agreed.toAccountId == agreed.accountId
        ? SeriesProblem.nobody
        : agreed.careful != null &&
              (!agreed.isAmountVariable ||
                  !_isCareful(
                    agreed.careful!,
                    agreed.price,
                    isIncome: facts.kind == SeriesKind.income,
                  ))
        ? SeriesProblem.oddCareful
        : trial != null &&
              (trial.price.isNegative ||
                  trial.price.currency.code != agreed.price.currency.code)
        ? SeriesProblem.oddTrial
        : null;
    if (problem != null) throw SeriesRefused(problem);
  }

  static SeriesTableCompanion _factsOf(SeriesFacts facts, Change change) {
    final name = facts.name?.trim() ?? '';
    return SeriesTableCompanion(
      kind: Value(facts.kind),
      name: Value(name.isEmpty ? null : name),
      categoryId: Value(facts.categoryId),
      isAutopay: Value(facts.isAutopay),
      noticePeriodDays: Value(facts.noticeDays),
      commitmentEndsOn: Value(facts.commitmentEndsOn),
      plannedEndOn: Value(facts.plannedEndOn),
      isReminderOn: Value(facts.isReminderOn),
      reminderLeadDays: Value(facts.leadDays),
      isIncomeGuaranteed: Value(facts.isCountedOn),
      isEstimateCounted: Value(facts.isEstimateCounted),
      isUseAsked: Value(facts.isUseAsked),
      updatedAt: Value(change.at),
    );
  }

  Future<void> _writeFacts(String id, SeriesTableCompanion values) async {
    final query = _db.update(_series)
      ..where((row) => row.id.equals(id) & row.deletedAt.isNull());
    if (await query.write(values) != 1) {
      throw ArgumentError.value(id, 'id', 'no such series');
    }
  }

  /// The payee of that name, a new one when nobody has it.
  Future<String?> _payee(Agreed agreed, Change change) async {
    final name = agreed.payee?.trim();
    if (agreed.toAccountId != null || name == null) return null;
    final rows = await (_db.select(
      _db.payeeTable,
    )..where((row) => row.deletedAt.isNull())).get();
    for (final row in rows) {
      if (foldName(row.displayName) == foldName(name)) return row.id;
    }
    final id = change.newId();
    await _db
        .into(_db.payeeTable)
        .insert(
          PayeeTableCompanion.insert(
            id: id,
            householdId: await _db.household(),
            createdAt: change.at,
            updatedAt: change.at,
            displayName: name,
          ),
        );
    return id;
  }

  /// What a payment had settled by itself stays with it, whatever the terms
  /// from [from] on could take.
  Future<void> _keepMatches(Day from, Change change) async {
    final all = {
      for (final MapEntry(:key, :value) in (await _read(change.today)).entries)
        key: value.dates,
    };
    for (final one in matchesToKeep(all, from: from)) {
      await _say(one.seriesId, one.day, .settled, one.paymentId, change);
    }
  }

  Future<void> _writeTerms(
    String seriesId,
    List<Terms> terms,
    Change change,
  ) async {
    final rows = {
      for (final row in await (_db.select(
        _terms,
      )..where((row) => row.seriesId.equals(seriesId))).get())
        row.effectiveFrom: row,
    };
    for (final one in terms) {
      await _put(
        _terms,
        rows.remove(one.from),
        SeriesTermsTableCompanion(
          seriesId: Value(seriesId),
          effectiveFrom: Value(one.from),
          anchorDate: Value(one.anchor),
          rrule: Value(one.recurrence.rule),
          accountId: Value(one.accountId),
          toAccountId: Value(one.toAccountId),
          payeeId: Value(one.payeeId),
          chargeCurrency: Value(one.price.currency.code),
          isChargeCurrencyUnknown: Value(one.isChargeUnknown),
          amountMinor: Value(one.price.minor),
          isAmountVariable: Value(one.isAmountVariable),
          amountToleranceBp: Value(one.toleranceBp),
          trialEndsOn: Value(one.trialEndsOn),
          trialAmountMinor: Value(one.trialPrice?.minor),
          carefulMinor: Value(one.careful?.minor),
        ),
        change,
      );
    }
    await (_db.update(_terms)..where(
          (row) =>
              row.id.isIn([for (final row in rows.values) row.id]) &
              row.deletedAt.isNull(),
        ))
        .write(
          SeriesTermsTableCompanion(
            deletedAt: Value(change.at),
            updatedAt: Value(change.at),
          ),
        );
  }

  Future<void> _link(
    String id,
    Day day,
    String paymentId,
    Change change,
  ) async {
    final payment = await (_db.select(
      _db.transactionTable,
    )..where((row) => row.id.equals(paymentId))).getSingleOrNull();
    if (payment == null ||
        payment.deletedAt != null ||
        payment.feeOfId != null ||
        await _db.isOfLoan(paymentId)) {
      throw const SeriesRefused(SeriesProblem.noPayment);
    }
    for (final row in await _saidOf(paymentId)) {
      await _forget(row.seriesId, row.dueOn, change);
    }
    await (_db.update(_refusals)..where(
          (row) =>
              row.seriesId.equals(id) &
              row.transactionId.equals(paymentId) &
              row.deletedAt.isNull(),
        ))
        .write(
          SeriesRefusalTableCompanion(
            deletedAt: Value(change.at),
            updatedAt: Value(change.at),
          ),
        );
    await _say(id, day, .matched, paymentId, change);
  }

  Future<List<OccurrenceRow>> _saidOf(String paymentId) =>
      (_db.select(_occurrences)..where(
            (row) =>
                row.matchedTransactionId.equals(paymentId) &
                row.deletedAt.isNull(),
          ))
          .get();

  Future<void> _say(
    String id,
    Day day,
    OccurrenceDecision decision,
    String? paymentId,
    Change change,
  ) async {
    final row =
        await (_db.select(_occurrences)..where(
              (row) => row.seriesId.equals(id) & row.dueOn.equalsValue(day),
            ))
            .getSingleOrNull();
    await _put(
      _occurrences,
      row,
      OccurrenceTableCompanion(
        seriesId: Value(id),
        dueOn: Value(day),
        decision: Value(decision),
        matchedTransactionId: Value(paymentId),
      ),
      change,
    );
  }

  Future<void> _forget(String id, Day day, Change change) =>
      (_db.update(_occurrences)..where(
            (row) =>
                row.seriesId.equals(id) &
                row.dueOn.equalsValue(day) &
                row.deletedAt.isNull(),
          ))
          .write(
            OccurrenceTableCompanion(
              deletedAt: Value(change.at),
              updatedAt: Value(change.at),
            ),
          );

  /// Writes [values] over [row], back when it was gone, or as a new row.
  Future<void> _put<T extends Table, D extends DataClass>(
    TableInfo<T, D> table,
    D? row,
    UpdateCompanion<D> values,
    Change change,
  ) async {
    final now = Variable(change.at.millisecondsSinceEpoch);
    final all = {
      ...values.toColumns(false),
      'updated_at': now,
      'deleted_at': const Constant<int>(null),
    };
    if (row != null) {
      await _db
          .update(table)
          .replace(RawValuesInsertable({..._Kept(table, row).values, ...all}));
      return;
    }
    await _db
        .into(table)
        .insert(
          RawValuesInsertable({
            ...all,
            'id': Variable(change.newId()),
            'household_id': Variable(await _db.household()),
            'created_at': now,
          }),
        );
  }

  /// A payment settles one date: the one that was said last. What is written
  /// anew sees to it by itself; what comes back knows nothing of the rest.
  Future<void> _oneDateEach(Change change) => _db.customUpdate(
    'UPDATE occurrence SET deleted_at = ?, updated_at = ? WHERE id IN ( '
    'SELECT id FROM (SELECT o.id, row_number() OVER ( '
    'PARTITION BY o.matched_transaction_id '
    'ORDER BY o.updated_at DESC, o.id DESC) AS place '
    'FROM occurrence o WHERE o.deleted_at IS NULL '
    'AND o.matched_transaction_id IS NOT NULL) WHERE place > 1)',
    variables: [
      Variable(change.at.millisecondsSinceEpoch),
      Variable(change.at.millisecondsSinceEpoch),
    ],
    updates: {_occurrences},
  );

  /// The payments that the user may mean for [day]: those of about that time
  /// that no date was given by hand, the ones of the same payee first, then the
  /// nearest. For a transfer, the transfers.
  Stream<List<Entry>> watchCandidates(
    String id,
    Day day, {
    required Day today,
  }) => _watching(() async {
    final now = (await _read(today))[id];
    if (now == null) return const [];
    final terms = now.series.termsOn(day);
    final rows = await _db
        .customSelect(
          'SELECT t.id FROM "transaction" t '
          'WHERE t.household_id = ? AND t.date BETWEEN ? AND ? '
          'AND t.fee_of_id IS NULL AND t.rest_of_id IS NULL '
          'AND ${switch (now.facts.kind) {
            .transfer => 't.deleted_at IS NULL '
                'AND t.transfer_peer_id IS NOT NULL AND t.amount_minor < 0',
            .income => isIncoming('t'),
            .bill || .subscription => isOutgoing('t'),
          }} '
          'AND NOT EXISTS (SELECT 1 FROM occurrence o '
          'JOIN series s ON s.id = o.series_id '
          'WHERE o.matched_transaction_id = t.id '
          "AND o.decision = 'matched' "
          'AND o.deleted_at IS NULL AND s.deleted_at IS NULL) '
          'ORDER BY t.payee_id IS NOT ?, t.account_id IS NOT ?, '
          'abs(julianday(t.date) - julianday(?)), t.date DESC, '
          't.created_at DESC, t.id DESC LIMIT 30',
          variables: [
            Variable(await _db.household()),
            Variable('${day.addDays(-daysAround)}'),
            Variable('${day.addDays(daysAround)}'),
            Variable(terms.payeeId),
            Variable(terms.accountId),
            Variable('$day'),
          ],
        )
        .get();
    final entries = EntryRepository(_db);
    return [
      for (final row in rows) ?await entries.read(row.read<String>('id')),
    ];
  });

  /// How far from its day a payment is offered.
  static const daysAround = 45;
}

Terms termsOfRow(SeriesTermsRow row) {
  final currency = Currency.of(row.chargeCurrency);
  final trial = row.trialAmountMinor;
  final careful = row.carefulMinor;
  return Terms(
    from: row.effectiveFrom,
    anchor: row.anchorDate,
    recurrence: Recurrence.parse(row.rrule),
    price: Money(row.amountMinor, currency),
    accountId: row.accountId,
    toAccountId: row.toAccountId,
    payeeId: row.payeeId,
    isAmountVariable: row.isAmountVariable,
    isChargeUnknown: row.isChargeCurrencyUnknown,
    toleranceBp: row.amountToleranceBp,
    trialEndsOn: row.trialEndsOn,
    trialPrice: trial == null ? null : Money(trial, currency),
    careful: careful == null ? null : Money(careful, currency),
  );
}

/// The entries that paid a date of one of these series.
extension SettledEntries on Iterable<Followed> {
  Set<String> get settling => {
    for (final one in this) ...[
      for (final date in one.dates) ?date.paidBy?.id,
      for (final said in one.series.said.values)
        ...switch (said) {
          PaidBy(:final paymentId) ||
          SettledBefore(:final paymentId) => [paymentId],
          Skipped() => const [],
        },
    ],
  };
}

/// What the amounts to check do to what is ahead, as [pocketFlows] takes it.
extension AmountsToCheck on Iterable<Followed> {
  Iterable<(String, ToCheck)> get _incomes => [
    for (final one in this)
      if (one.isIncome)
        for (final check in one.toCheck) (one.id, check),
  ];

  /// The incomes that the balance holds until their amount is told.
  Set<(String, Day)> get estimated => {
    for (final (id, one) in _incomes)
      if (one.estimate != null) (id, one.date.day),
  };

  /// Those whose day has come, and that it does not hold.
  Set<(String, Day)> get late => {
    for (final (id, one) in _incomes)
      if (one.estimate == null) (id, one.date.day),
    for (final one in this)
      if (one.isIncome)
        for (final MapEntry(key: day, value: later) in one.putOff.entries)
          if (later > one.today && day <= one.today && one.series.isAsked(day))
            (one.id, day),
  };
}

extension SeriesTermsRead on StoreDatabase {
  /// All that was agreed of the series [id], whether it is deleted or not.
  Future<List<Terms>> termsOfSeries(String id) async {
    final query = select(seriesTermsTable)
      ..where((row) => row.seriesId.equals(id) & row.deletedAt.isNull());
    return [...(await query.get()).map(termsOfRow)];
  }

  /// The incomes whose days begin the periods of the budget, or are to.
  Future<Set<String>> followedIncomes() async => {
    for (final row in await customSelect(
      'SELECT b.income_series_id AS id FROM budget b '
      'WHERE b.deleted_at IS NULL AND b.is_active '
      'UNION SELECT c.income_series_id FROM budget_cycle c '
      'JOIN budget b ON b.id = c.budget_id '
      'WHERE c.deleted_at IS NULL AND b.deleted_at IS NULL AND b.is_active',
    ).get())
      ?row.read<String?>('id'),
  };
}
