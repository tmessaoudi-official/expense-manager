import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/rate_repository.dart';

/// A purchase, and what came back for it. That is null while the purchase
/// waits for a rate: nobody knows what it cost.
typedef Owed = ({Payment purchase, CameBack? sum});

/// A purchase that is still expected back, and the last day something of it
/// moved: its own, or that of the last repayment.
typedef StillOwed = ({Payment purchase, CameBack? sum, Day since});

/// Money that came in: what it is worth in the currency of a purchase, and
/// whether it repays it.
typedef CameIn = ({Payment payment, Returned returned, bool isLinked});

/// What came back for a purchase of a day, as the results of the months need
/// it: the last repayment whose worth is known, and those that lower nothing
/// for want of a rate. The sum is null while the purchase waits for a rate.
typedef PaidBack = ({
  Day day,
  Currency currency,
  CameBack? sum,
  ({String id, Day day})? last,
  List<String> withoutRate,
  List<Day> days,
});

/// A link counts while both of its rows are what it was made for. Worked out
/// from the rows each time: whatever happens to either, a purchase is never
/// repaid by something that is gone.
extension Repaid on StoreDatabase {
  /// What came back for the purchases that [which] holds for, oldest first.
  /// It names them `p`. [without] is a repayment that is left out.
  Future<Map<String, CameBack?>> cameBack(
    String which, [
    List<Variable> variables = const [],
    String? without,
  ]) async => {
    for (final MapEntry(key: id, value: back) in (await paidBack(
      which,
      variables,
      without: without,
    )).entries)
      id: back.sum,
  };

  /// The same, with the repayments themselves. None dated after [until].
  Future<Map<String, PaidBack>> paidBack(
    String which,
    List<Variable> variables, {
    String? without,
    Day? until,
  }) async {
    final rows = await customSelect(
      'SELECT p.id, p.date AS paid_on, p.currency, p.amount_minor AS cost, '
      'p.fx_status AS status, r.id AS back_id, r.date, '
      'r.currency AS back_currency, '
      'r.amount_minor AS back, r.fx_status AS back_status '
      'FROM "transaction" p LEFT JOIN "transaction" r '
      'ON r.repays_transaction_id = p.id AND ${isIncoming('r')} '
      'AND r.id IS NOT ? AND (? IS NULL OR r.date <= ?) '
      'WHERE ${isOutgoing('p')} AND $which '
      'ORDER BY p.date, p.created_at, p.id, r.date, r.created_at, r.id',
      variables: [
        Variable(without),
        Variable(until?.toString()),
        Variable(until?.toString()),
        ...variables,
      ],
    ).get();
    final kinds = transactionTable.fxStatus.converter;
    final purchases = <String, ({Money cost, FxStatus status, Day day})>{};
    final returned = <String, List<({String id, Day day, Returned worth})>>{};
    final worth = Worth(this);
    for (final row in rows) {
      final id = row.read<String>('id');
      final into = Currency.of(row.read<String>('currency'));
      purchases[id] = (
        cost: Money(-row.read<int>('cost'), into),
        status: kinds.fromSql(row.read<String>('status')),
        day: Day.parse(row.read<String>('paid_on')),
      );
      if (row.read<String?>('back_currency') case final code?) {
        final day = Day.parse(row.read<String>('date'));
        (returned[id] ??= []).add((
          id: row.read<String>('back_id'),
          day: day,
          worth: await worth.of(
            Money(row.read<int>('back'), Currency.of(code)),
            kinds.fromSql(row.read<String>('back_status')),
            day,
            into,
          ),
        ));
      }
    }
    return {
      for (final MapEntry(key: id, value: (:cost, :status, :day))
          in purchases.entries)
        if (returned[id] ?? const [] case final all)
          id: (
            day: day,
            currency: cost.currency,
            sum: status == FxStatus.unconverted
                ? null
                : CameBack.of(cost, [
                    for (final one in all) one.worth,
                  ], isEstimated: status == FxStatus.estimated),
            last: [
              for (final one in all)
                if (one.worth.value is Converted) (id: one.id, day: one.day),
            ].lastOrNull,
            withoutRate: [
              for (final one in all)
                if (one.worth.value is Unconverted) one.id,
            ],
            days: [for (final one in all) one.day],
          ),
    };
  }

  /// The purchases of the user that are expected back, and have not come back
  /// whole. Those that [which] holds for, when it is given.
  Future<Map<String, CameBack?>> awaited([
    String which = '1',
    List<Variable> variables = const [],
    String? without,
  ]) async => {
    ...await cameBack('p.is_reimbursable = 1 AND $which', variables, without),
  }..removeWhere((_, sum) => sum != null && sum.missing.isZero);
}

/// What money of one day is in the currency of a purchase (`ENG-002`).
final class Worth {
  new(this._db);

  final StoreDatabase _db;
  final _rates = <Day, List<FxRate>>{};

  Future<Returned> of(
    Money money,
    FxStatus status,
    Day day,
    Currency into,
  ) async {
    // The amount of one that waits for a rate says nothing.
    if (status == FxStatus.unconverted) {
      return (value: Unconverted(money), isEstimated: false);
    }
    final rates = money.currency.code == into.code
        ? const <FxRate>[]
        : _rates[day] ??= await _db.ratesOn(day);
    return (
      value: convert(money, into, rates: rates, day: day),
      isEstimated: status == FxStatus.estimated,
    );
  }
}

/// What repaid the purchases of the user (`LED-011`). It moves no money, and
/// changes nothing a statement confirms.
final class RepaymentRepository {
  const new(this._db);

  final StoreDatabase _db;

  EntryRepository get _entries => EntryRepository(_db);

  /// The purchase [id]. Null when it was deleted.
  Future<Payment?> purchase(String id) async =>
      switch (await _entries.read(id)) {
        final Payment one when !one.isAside => one,
        _ => null,
      };

  Stream<T> _watching<T>(Future<T> Function() read) =>
      _db.watching(_entries.readTables, read);

  Future<Payment> _payment(String id) async =>
      (await _entries.read(id))! as Payment;

  Future<List<Owed>> _owed(Map<String, CameBack?> sums) async => [
    for (final MapEntry(key: id, value: sum) in sums.entries)
      (purchase: await _payment(id), sum: sum),
  ];

  /// The purchases of which [money], that comes in on a [day], is just what is
  /// missing: oldest first. Never one that was recorded late (`GRD-016`).
  Stream<List<Owed>> watchMatching(Money money, Day day) => _watching(
    () async => await _owed(
      await _db.awaited('p.is_history = 0 AND p.currency = ? AND p.date <= ?', [
          Variable(money.currency.code),
          Variable('$day'),
        ])
        ..removeWhere((_, sum) => sum?.missing != money),
    ),
  );

  /// All that is still expected back, the one that waits longest first. What
  /// was written down long after is no news (`GRD-016`).
  Stream<List<StillOwed>> watchOpen() => _watching(() async {
    final all =
        await _db.paidBack(
            'p.is_reimbursable = 1 AND p.is_history = 0',
            const [],
          )
          ..removeWhere((_, one) => one.sum?.missing.isZero ?? false);
    return [
      for (final MapEntry(key: id, value: one) in all.entries)
        (
          purchase: await _payment(id),
          sum: one.sum,
          since: one.days.lastOrNull ?? one.day,
        ),
    ]..sort((a, b) => a.since.compareTo(b.since));
  });

  /// The purchase, while it is still expected back.
  Stream<Owed?> watchAwaited(String purchaseId) => _watching(
    () async =>
        (await _owed(await _db.awaited('p.id = ?', [Variable(purchaseId)])))
            .firstOrNull,
  );

  /// The purchase that [repaymentId] names, and what the others brought back
  /// for it. It repays it while it is money that came in: a form that makes it
  /// that again shows the link it brings back.
  Stream<Owed?> watchRepaid(String repaymentId) => _watching(
    () async => (await _owed(
      await _db.cameBack(
        'p.id = (SELECT r.repays_transaction_id FROM "transaction" r '
        'WHERE r.id = ?)',
        [Variable(repaymentId)],
        repaymentId,
      ),
    )).firstOrNull,
  );

  /// What [money] of a [day] is worth in the currency of a purchase.
  Stream<Returned> watchWorth(Money money, Day day, Currency into) =>
      _db.watching({
        _db.fxRateTable,
      }, () => Worth(_db).of(money, FxStatus.none, day, into));

  /// What repaid the purchase, in the order it came. Then what came in since
  /// and repays no other: the amount that is missing first, then the newest.
  /// A purchase that was made an income has them too: a form that makes it a
  /// purchase again brings its links back.
  Stream<List<CameIn>> watchCameIn(String purchaseId) => _watching(() async {
    final held = await _row(purchaseId);
    if (held == null || held.deletedAt != null || held.transferPeerId != null) {
      return const [];
    }
    final sums = await _db.cameBack('p.id = ?', [Variable(purchaseId)]);
    final missing = sums[purchaseId]?.missing;
    final linked = await _ids(
      'SELECT t.id FROM "transaction" t WHERE t.repays_transaction_id = ? '
      'AND ${isIncoming('t')} ORDER BY t.date, t.created_at, t.id',
      [Variable(purchaseId)],
    );
    final others = await _ids(
      'SELECT t.id FROM "transaction" p '
      'JOIN "transaction" t ON t.date >= p.date AND ${isIncoming('t')} '
      'WHERE p.id = ? AND t.id <> p.id AND t.repays_transaction_id IS NOT p.id '
      'AND NOT EXISTS (SELECT 1 FROM "transaction" o '
      'WHERE o.id = t.repays_transaction_id AND ${isOutgoing('o')}) '
      // While nobody knows what is missing, no amount is the one.
      'ORDER BY ifnull(t.currency = p.currency AND t.amount_minor = ?, 0) '
      'DESC, t.date DESC, t.created_at DESC, t.id DESC LIMIT 50',
      [Variable(purchaseId), Variable(missing?.minor)],
    );
    final into = Currency.of(held.currency);
    final worth = Worth(_db);
    return [
      for (final id in [...linked, ...others])
        if (await _payment(id) case final payment)
          (
            payment: payment,
            returned: await worth.of(
              payment.amount,
              payment.foreign?.status ?? FxStatus.none,
              payment.day,
              into,
            ),
            isLinked: linked.contains(id),
          ),
    ];
  });

  Future<List<String>> _ids(String sql, List<Variable> variables) async => [
    for (final row in await _db.customSelect(sql, variables: variables).get())
      row.read<String>('id'),
  ];

  /// Whether the user waits for the money of [purchaseId]. Nothing else of it
  /// changes. Only money that left can be expected back. Gives whether they
  /// waited for it until now.
  Future<bool> expect(
    String purchaseId,
    Change change, {
    required bool isExpected,
  }) => _db.transaction(() async {
    final row = await _row(purchaseId);
    if (row == null ||
        row.feeOfId != null ||
        await purchase(purchaseId) == null ||
        (row.originalAmountMinor ?? row.amountMinor) >= 0) {
      throw ArgumentError.value(purchaseId, 'purchaseId', 'no purchase');
    }
    await (_db.update(
      _db.transactionTable,
    )..where((row) => row.id.equals(purchaseId))).write(
      TransactionTableCompanion(
        isReimbursable: Value(isExpected),
        updatedAt: Value(change.at),
      ),
    );
    return row.isReimbursable;
  });

  /// The user says that [repaymentId] is the money of [purchaseId]. It is not
  /// taken from another purchase: see [assign].
  Future<void> link(String purchaseId, String repaymentId, Change change) =>
      _db.transaction(() async {
        final other = (await _row(repaymentId))?.repaysTransactionId;
        if (other != null &&
            other != purchaseId &&
            (await _db.cameBack('p.id = ?', [Variable(other)])).isNotEmpty) {
          throw ArgumentError.value(
            repaymentId,
            'repaymentId',
            'repaid another',
          );
        }
        await assign(repaymentId, purchaseId, change);
      });

  /// The user says which purchase [repaymentId] is the money of, or that it is
  /// of none. It is the money of no other from then on.
  Future<void> assign(
    String repaymentId,
    String? purchaseId,
    Change change,
  ) => _db.transaction(() async {
    if (purchaseId != null) {
      final purchase = await _db.cameBack('p.id = ?', [Variable(purchaseId)]);
      if (purchase.isEmpty) {
        throw ArgumentError.value(purchaseId, 'purchaseId', 'no purchase');
      }
      final came = await _ids(
        'SELECT t.id FROM "transaction" t WHERE t.id = ? '
        'AND ${isIncoming('t')}',
        [Variable(repaymentId)],
      );
      if (came.isEmpty) {
        throw ArgumentError.value(repaymentId, 'repaymentId', 'came not in');
      }
    }
    await (_db.update(
      _db.transactionTable,
    )..where((row) => row.id.equals(repaymentId))).write(
      TransactionTableCompanion(
        repaysTransactionId: Value(purchaseId),
        updatedAt: Value(change.at),
      ),
    );
  });

  Future<TransactionRow?> _row(String id) => (_db.select(
    _db.transactionTable,
  )..where((row) => row.id.equals(id))).getSingleOrNull();
}
