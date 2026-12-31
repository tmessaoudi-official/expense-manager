import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/repayment_repository.dart';

/// What the insights rest on (`COA-004`). Worked out from the rows each time:
/// what was corrected since is never told again.
final class InsightRepository {
  const new(this._db);

  final StoreDatabase _db;

  /// What is odd among the last payments (`INS-007`, `INS-008`), now and after
  /// each change.
  Stream<List<OddCharge>> watchOdd(Day today) =>
      _watching(() async => await _odd(today));

  /// What the user usually pays to a payee in a [currency] (`ENG-016`), before
  /// a [day]. The entry [without] is left out: it is the one that is written.
  Stream<Usual> watchUsual(
    String payeeId,
    Currency currency, {
    required Day day,
    String? without,
  }) => _watching(() async {
    final charges = await _charges(
      't.payee_id = ? AND t.currency = ? AND t.date <= ? AND t.id IS NOT ?',
      [
        Variable(payeeId),
        Variable(currency.code),
        Variable('$day'),
        Variable(without),
      ],
    );
    return Usual.of([
      for (final one in charges)
        if (!one.isOccasional) one.cost,
    ]);
  });

  Stream<T> _watching<T>(Future<T> Function() read) =>
      _db.watching(EntryRepository(_db).readTables, read);

  Future<List<OddCharge>> _odd(Day today) => _db.transaction(() async {
    final charges = await _charges(
      't.date <= ? AND t.payee_id IN (SELECT o.payee_id FROM "transaction" o '
      'WHERE ${isOutgoing('o')} AND o.is_history = 0 '
      'AND o.date BETWEEN ? AND ?)',
      [
        Variable('$today'),
        Variable('${today.addDays(1 - daysTold)}'),
        Variable('$today'),
      ],
    );
    return oddCharges(charges, today: today);
  });

  /// The payments to somebody that [which] holds for, in the order they were
  /// made. It names them `t`.
  Future<List<Charge>> _charges(String which, List<Variable> variables) async {
    final household = await _db.householdOrNull();
    if (household == null) return const [];
    final where =
        'FROM "transaction" t WHERE t.household_id = ? '
        'AND t.payee_id IS NOT NULL AND ${isOutgoing('t')} '
        "AND t.fx_status <> 'unconverted' AND t.fee_of_id IS NULL "
        'AND $which';
    final all = [Variable(household), ...variables];
    final back = await _db.paidBack(
      'p.id IN (SELECT t.id $where) AND EXISTS '
      '(SELECT 1 FROM "transaction" r WHERE r.repays_transaction_id = p.id '
      'AND ${isIncoming('r')})',
      all,
    );
    return [
      for (final row
          in await _db
              .customSelect(
                'SELECT t.id, t.date, t.currency, t.amount_minor AS amount, '
                't.payee_id, t.account_id, t.is_history, t.is_occasional '
                '$where ORDER BY t.date, t.created_at, t.id',
                variables: all,
              )
              .get())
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
            isOccasional: row.read<bool>('is_occasional'),
          ),
    ];
  }
}
