import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/count_repository.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/settling.dart';
import 'package:store/src/repositories/statement_gap.dart';

/// An account, and whether it is to be checked this month.
final class AccountToCheck {
  const new({
    required this.held,
    required this.state,
    required this.checkedOn,
    required this.agrees,
  });

  final AccountBalance held;
  final CheckState state;

  /// False once what its last statement, or its last count, found was changed.
  final bool agrees;

  /// The day of its last statement or count, or of the opening balance that the
  /// user gave.
  final Day? checkedOn;
}

/// What a check wrote, for its undo.
final class Checked {
  const new _({
    required this._account,
    required this._rows,
    required this._at,
    required this._stated,
    this._countId,
    this._gapId,
  });

  /// The account and its entries as they were.
  final AccountRow _account;
  final List<TransactionRow> _rows;

  /// When it was written.
  final DateTime _at;

  /// What the account has now. Null of cash, which has no statement.
  final ({Day day, int minor})? _stated;
  final String? _countId;
  final String? _gapId;

  /// How many rows were not confirmed yet.
  int get confirmed => _rows.length;
}

/// The accounts checked once a month (`LED-022`).
final class CheckRepository {
  const new(this._db);

  final StoreDatabase _db;

  /// Every account in use and where it is this month (`ENG-044`), in the order
  /// of the user.
  Stream<List<AccountToCheck>> watch(Day today) => _db.watching({
    _db.accountTable,
    _db.transactionTable,
    _db.cashCountTable,
  }, () => on(today));

  /// What [watch] gives, once.
  Future<List<AccountToCheck>> on(Day today) => _db.transaction(() async {
    // One day more: a journey west puts the clock back.
    final last = today.addDays(1);
    final moved = await _moved(today, last);
    final changed = await _changed(last);
    final written = {
      for (final row in await _db.select(_db.accountTable).get())
        row.id: _dayOf(row.createdAt),
    };
    return [
      for (final held in await AccountRepository(_db).balancesOn(today))
        if (!held.account.isArchived)
          if ((
                _lastOf(held, last),
                (held.agrees || (held.statement?.day ?? today) > last) &&
                    !changed.contains(held.account.id),
              )
              case (final checkedOn, final agrees))
            AccountToCheck(
              held: held,
              checkedOn: checkedOn,
              agrees: agrees,
              state: checkState(
                checkedOn: checkedOn,
                agrees: agrees,
                isEmpty: held.balance.isZero,
                moved: moved[held.account.id] ?? 0,
                writtenOn: written[held.account.id]!,
                today: today,
              ),
            ),
    ];
  });

  /// What is dated after [until] was written while the clock was ahead, and
  /// checked nothing.
  static Day? _lastOf(AccountBalance held, Day until) => [
    if (held.statement?.day case final day? when day <= until) day,
    ?held.count?.day,
    ?held.account.since,
  ].fold(null, (last, day) => last == null || day > last ? day : last);

  static Day _dayOf(DateTime at) => switch (at.toLocal()) {
    DateTime(:final year, :final month, :final day) => Day(year, month, day),
  };

  /// How many entries of each account nothing confirmed up to [today]. A count
  /// of the cash, up to [until], holds those that were there when it was made.
  Future<Map<String, int>> _moved(Day today, Day until) async {
    final rows = await _db
        .customSelect(
          'SELECT t.account_id AS id, count(*) AS moved '
          'FROM "transaction" t JOIN account a ON a.id = t.account_id '
          'WHERE t.deleted_at IS NULL AND t.date <= ?1 AND t.is_history = 0 '
          "AND t.fx_status <> 'unconverted' "
          'AND NOT (a.is_opening_known AND t.date < a.opening_date) '
          "AND CASE WHEN a.type = 'cash' THEN NOT EXISTS "
          '(SELECT 1 FROM cash_count c WHERE c.account_id = a.id '
          'AND c.deleted_at IS NULL AND c.counted_on >= t.date '
          'AND c.counted_on <= ?2 '
          'AND c.created_at >= t.created_at) '
          "ELSE t.status <> 'reconciled' END "
          'GROUP BY t.account_id',
          variables: [Variable('$today'), Variable('$until')],
        )
        .get();
    return {for (final row in rows) row.read('id'): row.read('moved')};
  }

  /// The cash accounts whose last count does not hold any more: an entry that
  /// was there then, or the opening balance, was changed.
  ///
  /// An entry that was found since may have taken its part of what a count
  /// added ([CountRepository.explain]): what was there is off by that much, and
  /// the count still holds. So it is off by no more than what the counts gave
  /// up, and by all that was written since of the days before it. Of its own
  /// day, nothing tells what came before the count and what came after.
  Future<Set<String>> _changed(Day until) async {
    final rows = await _db
        .customSelect(_counted, variables: [Variable('$until')])
        .get();
    final changed = <String>{};
    for (final row in rows) {
      final currency = Currency.of(row.read('currency'));
      Money of(String column) => Money(row.read(column), currency);
      final found = of('counted') - of('opening') - of('held');
      final left = found - of('older');
      if (found < of('less') ||
          found > of('more') ||
          left < of('paid') ||
          left > of('got')) {
        changed.add(row.read('id'));
      }
    }
    return changed;
  }

  static const _counted = '''
WITH last AS (
  SELECT * FROM (
    SELECT c.account_id, c.counted_on, c.counted_minor AS counted, c.created_at,
      a.opening_balance_minor AS opening, a.currency, a.is_opening_known,
      a.opening_date,
      row_number() OVER (PARTITION BY c.account_id
        ORDER BY c.counted_on DESC, c.created_at DESC, c.id DESC) AS place
    FROM cash_count c JOIN account a ON a.id = c.account_id
    WHERE c.deleted_at IS NULL AND a.deleted_at IS NULL AND a.type = 'cash'
      AND c.counted_on <= ?1)
  WHERE place = 1 AND NOT (is_opening_known AND opening_date > counted_on)
), given AS (
  SELECT l.account_id, c.counted_minor AS counted,
    c.expected_minor AS expected, t.amount_minor AS made
  FROM last l
  JOIN cash_count c ON c.account_id = l.account_id AND c.deleted_at IS NULL
    AND c.created_at <= l.created_at AND c.adjustment_transaction_id NOT NULL
  LEFT JOIN "transaction" t ON t.id = c.adjustment_transaction_id
    AND t.deleted_at IS NULL AND t.account_id = c.account_id
)
SELECT l.account_id AS id, l.currency, l.opening, l.counted,
  (SELECT coalesce(sum(min(g.counted - g.expected - ifnull(g.made, 0), 0)), 0)
    FROM given g WHERE g.account_id = l.account_id) AS less,
  (SELECT coalesce(sum(max(g.counted - g.expected - ifnull(g.made, 0), 0)), 0)
    FROM given g
    WHERE g.account_id = l.account_id) AS more,
  coalesce(sum(m.amount) FILTER (WHERE NOT m.is_later), 0) AS held,
  coalesce(sum(m.amount) FILTER (WHERE m.is_later AND m.is_older), 0) AS older,
  coalesce(sum(min(m.amount, 0))
    FILTER (WHERE m.is_later AND NOT m.is_older), 0) AS paid,
  coalesce(sum(max(m.amount, 0))
    FILTER (WHERE m.is_later AND NOT m.is_older), 0) AS got
FROM last l LEFT JOIN (
  SELECT t.account_id, t.amount_minor AS amount,
    t.created_at > c.created_at AS is_later,
    t.date < c.counted_on AS is_older
  FROM last c JOIN "transaction" t ON t.account_id = c.account_id
  WHERE t.deleted_at IS NULL AND t.date <= c.counted_on
    AND t.fx_status <> 'unconverted'
    AND NOT (c.is_opening_known AND t.date < c.opening_date)
) m ON m.account_id = l.account_id
GROUP BY l.account_id''';

  /// The bank, or the wallet, says what the user was [shown]: a statement of
  /// today, or a count of it. Throws [BalanceMoved] when the account holds
  /// something else by now: nothing is written then.
  Future<Checked> same(
    String accountId, {
    required Money shown,
    required Change change,
  }) => _db.transaction(() async {
    final account = await _row(accountId);
    if (account.type == AccountType.cash) {
      return Checked._(
        account: account,
        rows: const [],
        at: change.at,
        stated: null,
        countId: await CountRepository(_db)
            .save(accountId, counted: shown, expected: shown, change: change),
      );
    }
    final rows = await _open(accountId, change.today);
    await _confirm(accountId, change.today, shown, change);
    return Checked._(
      account: account,
      rows: rows,
      at: change.at,
      stated: (day: change.today, minor: shown.minor),
    );
  });

  /// Nobody can explain the [gap] the user was shown between the ledger and
  /// what the bank [stated] on [day]: it is written as one entry of that day,
  /// neither spent nor earned, and the statement is confirmed with it. See
  /// [AccountRepository.reconcile] for [without].
  ///
  /// Throws [BalanceMoved] when the gap is another one by now, or when it may
  /// be an amount that only waits for its rate, or that is a guess.
  Future<Checked> difference(
    String accountId, {
    required Day day,
    required Money stated,
    required Money gap,
    required Set<String> without,
    required String language,
    required Change change,
  }) => _db.transaction(() async {
    final account = await _row(accountId);
    if (account.type == AccountType.cash || !account.isOpeningKnown) {
      throw ArgumentError.value(accountId, 'accountId');
    }
    final rows = await _open(accountId, day);
    final isSure = rows.every(
      (row) =>
          without.contains(row.id) ||
          without.contains(row.restOfId) ||
          row.fxStatus != FxStatus.unconverted &&
              row.fxStatus != FxStatus.estimated,
    );
    final now = await AccountRepository(_db).reconcile(
      accountId,
      day: day,
      stated: stated,
      without: without,
      change: change,
    );
    if (!isSure || gap.isZero || now != gap) throw const BalanceMoved();
    final id = await StatementGaps(_db)
        .write(accountId, gap, day: day, language: language, change: change);
    await _confirm(accountId, day, stated, change, without: without);
    return Checked._(
      account: account,
      rows: rows,
      at: change.at,
      stated: (day: day, minor: stated.minor),
      gapId: id,
    );
  });

  /// Puts back what a check changed. Throws [BalanceMoved], and changes
  /// nothing, when another check came since or when its difference was said to
  /// hold something: what the user said then rests on it.
  Future<void> undo(Checked done, Change change) => _db.transaction(() async {
    if (done._countId case final id?) return await _uncount(id, change);
    final now = await _row(done._account.id);
    final stated = done._stated!;
    if (now.lastReconciledOn != stated.day ||
        now.lastReconciledBalanceMinor != stated.minor) {
      throw const BalanceMoved();
    }
    if (done._gapId case final id?) {
      final row = await (_db.select(
        _db.transactionTable,
      )..where((row) => row.id.equals(id))).getSingle();
      if (row.deletedAt != null || row.updatedAt != done._at) {
        throw const BalanceMoved();
      }
      await EntryRepository(_db).delete(id, change, evenReconciled: true);
    }
    await (_db.update(
      _db.accountTable,
    )..where((row) => row.id.equals(now.id))).write(
      AccountTableCompanion(
        lastReconciledOn: Value(done._account.lastReconciledOn),
        lastReconciledBalanceMinor: Value(
          done._account.lastReconciledBalanceMinor,
        ),
        updatedAt: Value(change.at),
      ),
    );
    await _release(done, change);
  });

  /// The entries are as they were. One whose amount was changed since is not
  /// confirmed any more, and stays as it is; a word of it changes nothing of
  /// what the statement said.
  Future<void> _release(Checked done, Change change) async {
    final table = _db.transactionTable;
    Expression<bool> isLeft($TransactionTableTable row) =>
        row.status.equalsValue(EntryStatus.reconciled);
    final guessed = <String>[];
    for (final status in {for (final row in done._rows) row.status}) {
      final ids = [
        for (final row in done._rows)
          if (row.status == status && row.fxStatus != FxStatus.estimated)
            row.id,
      ];
      for (var i = 0; i < ids.length; i += 900) {
        final some = ids.skip(i).take(900);
        await (_db.update(
          table,
        )..where((row) => row.id.isIn(some) & isLeft(row))).write(
          TransactionTableCompanion(
            status: Value(status),
            updatedAt: Value(change.at),
          ),
        );
      }
    }
    for (final former in done._rows) {
      if (former.fxStatus != FxStatus.estimated) continue;
      final count =
          await (_db.update(
            table,
          )..where((row) => row.id.equals(former.id) & isLeft(row))).write(
            TransactionTableCompanion(
              status: Value(former.status),
              fxStatus: Value(former.fxStatus),
              fxSource: Value(former.fxSource),
              fxRate: Value(former.fxRate),
              fxRateDate: Value(former.fxRateDate),
              updatedAt: Value(change.at),
            ),
          );
      if (count > 0) guessed.add(former.id);
    }
    // A rate may have come in since.
    await Settling(_db, change).entries(guessed);
  }

  Future<void> _uncount(String id, Change change) =>
      (_db.update(
        _db.cashCountTable,
      )..where((row) => row.id.equals(id) & row.deletedAt.isNull())).write(
        CashCountTableCompanion(
          deletedAt: Value(change.at),
          updatedAt: Value(change.at),
        ),
      );

  Future<void> _confirm(
    String accountId,
    Day day,
    Money stated,
    Change change, {
    Set<String> without = const {},
  }) async {
    final gap = await AccountRepository(_db).reconcile(
      accountId,
      day: day,
      stated: stated,
      without: without,
      change: change,
    );
    if (!gap.isZero) throw const BalanceMoved();
  }

  /// What a statement of [day] can confirm.
  Future<List<TransactionRow>> _open(String accountId, Day day) =>
      (_db.select(_db.transactionTable)..where(
            (row) =>
                row.accountId.equals(accountId) &
                row.deletedAt.isNull() &
                row.status.equalsValue(EntryStatus.reconciled).not() &
                row.date.isSmallerOrEqualValue('$day') &
                _db.isOpenedWith(row).not(),
          ))
          .get();

  Future<AccountRow> _row(String id) => (_db.select(
    _db.accountTable,
  )..where((row) => row.id.equals(id))).getSingle();
}
