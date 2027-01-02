import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/habits.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/repayment_repository.dart';
import 'package:store/src/repositories/search.dart';
import 'package:store/src/repositories/setting_repository.dart';

/// What the insights rest on (`COA-004`). Worked out from the rows each time:
/// what was corrected since is never told again.
final class InsightRepository {
  const new(this._db);

  final StoreDatabase _db;

  /// What is odd among the last payments (`INS-007`, `INS-008`), now and after
  /// each change.
  Stream<List<OddCharge>> watchOdd(Day today) =>
      _watching(() async => await _odd(today));

  /// How many entries wait for a category (`INS-011`).
  Stream<int> watchUncategorised() =>
      _watching(() => _db.countOf(const EntryFilter(isUncategorised: true)));

  /// What the user usually pays to a payee in a [currency] (`ENG-016`), before
  /// a [day]. The entry [without] is left out: it is the one that is written.
  Stream<UsualBefore> watchUsual(
    String payeeId,
    Currency currency, {
    required Day day,
    String? without,
  }) => _watching(() async {
    final isWithout = await _leavesOccasionalOut();
    // One recorded after the entry that is changed is not before it.
    final charges = await _charges(
      // The payee is asked for twice: without it, each payment is looked at.
      't.payee_id = ? AND t.id IN ${_lastOf('b.payee_id = ? AND b.currency = ? '
      'AND b.id IS NOT ? AND (b.date < ? OR b.date = ? AND NOT EXISTS '
      '(SELECT 1 FROM "transaction" w WHERE w.id = ? '
      'AND (w.created_at, w.id) < (b.created_at, b.id)))', isWithout)}',
      isWithout,
      [
        Variable(payeeId),
        Variable(payeeId),
        Variable(currency.code),
        Variable(without),
        Variable('$day'),
        Variable('$day'),
        Variable(without),
      ],
    );
    return usualBefore(charges);
  });

  /// Among the ordinary payments [which] holds for, enough of each payee in
  /// each currency to hold the last [Usual.mostPayments] that cost something.
  /// One that something came back of may have cost nothing in the end: it is
  /// brought, and takes the place of none. It names them `b`.
  /// An occasional one is no ordinary one when [isWithout]: it is brought too.
  static String _lastOf(String which, bool isWithout) =>
      '(SELECT id FROM (SELECT b.id, count(*) FILTER (WHERE '
      'b.amount_minor <> 0 AND NOT EXISTS (SELECT 1 FROM "transaction" r '
      'WHERE r.repays_transaction_id = b.id)'
      '${isWithout ? ' AND NOT ${isOccasional('b')}' : ''}) '
      'OVER (PARTITION BY b.payee_id, b.currency '
      'ORDER BY b.date DESC, b.created_at DESC, b.id DESC '
      'ROWS UNBOUNDED PRECEDING) AS place FROM "transaction" b '
      "WHERE $which AND ${isOutgoing('b')} AND ${isOfHabits('b')}) "
      'WHERE place <= ${Usual.mostPayments})';

  Stream<T> _watching<T>(Future<T> Function() read) => _db.watching({
    ...EntryRepository(_db).readTables,
    _db.settingTable,
    // Nothing is waited for in one that is closed.
    _db.accountTable,
  }, read);

  Future<bool> _leavesOccasionalOut() =>
      SettingRepository(_db).leavesOccasionalOutOfUsual();

  Future<List<OddCharge>> _odd(Day today) => _db.transaction(() async {
    final since = today.addDays(1 - daysTold);
    final habits = since.addDays(-daysOfHabit);
    // The history of a file alone has nothing to tell: its payees are not read.
    const recent =
        'SELECT o.payee_id FROM "transaction" o '
        'WHERE o.payee_id IS NOT NULL AND o.is_history = 0 '
        'AND o.date BETWEEN ? AND ?';
    final isWithout = await _leavesOccasionalOut();
    // Of what is older, only what [Usual] looks at is brought here.
    final charges = await _charges(
      't.date <= ? AND t.payee_id IN ($recent) AND (t.date >= ? OR t.id IN '
      '${_lastOf('b.payee_id IN ($recent) AND b.date < ?', isWithout)})',
      isWithout,
      [
        Variable('$today'),
        Variable('$since'), Variable('$today'), //
        Variable('$habits'),
        Variable('$since'), Variable('$today'), //
        Variable('$habits'),
      ],
    );
    return oddCharges(charges, today: today);
  });

  /// The payments to somebody that [which] holds for, in the order they were
  /// made. It names them `t`. A fee is paid to nobody.
  /// One that waits for its rate cost nothing yet, and nothing is what one that
  /// came back whole did.
  Future<List<Charge>> _charges(
    String which,
    bool isWithout,
    List<Variable> variables,
  ) async {
    final household = await _db.householdOrNull();
    if (household == null) return const [];
    final rows = await _db
        .customSelect(
          'SELECT t.id, t.date, t.currency, t.amount_minor AS amount, '
          't.payee_id, t.account_id, t.is_history, '
          '${isOccasional('t')} AS is_occasional '
          'FROM "transaction" t WHERE t.household_id = ? '
          "AND t.payee_id IS NOT NULL AND ${isOutgoing('t')} "
          "AND ${isOfHabits('t')} AND $which "
          'ORDER BY t.date, t.created_at, t.id',
          variables: [Variable(household), ...variables],
        )
        .get();
    final back = await _db.paidBack(
      'p.id IN (SELECT value FROM json_each(?)) AND r.id IS NOT NULL',
      [
        Variable(jsonEncode([for (final row in rows) row.read<String>('id')])),
      ],
    );
    return [
      for (final row in rows)
        if (back[row.read<String>('id')]?.sum?.missing ??
                Money(
                  -row.read<int>('amount'),
                  Currency.of(row.read<String>('currency')),
                )
            case final cost when !cost.isZero)
          Charge(
            id: row.read<String>('id'),
            day: Day.parse(row.read<String>('date')),
            cost: cost,
            payeeId: row.read<String>('payee_id'),
            accountId: row.read<String>('account_id'),
            isHistory: row.read<bool>('is_history'),
            isOccasional: isWithout && row.read<bool>('is_occasional'),
          ),
    ];
  }
}
