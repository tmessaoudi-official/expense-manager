import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/entry_repository.dart';

/// [row] is money that came in from outside, and is still there.
String isIncoming(String row) =>
    '($row.deleted_at IS NULL AND $row.transfer_peer_id IS NULL '
    'AND $row.amount_minor > 0)';

/// [row] is expected back and nothing repaid it. Worked out from both rows each
/// time: whatever happens to either, it is never repaid by something that is
/// gone.
String isAwaited(String row) =>
    '($row.is_reimbursable = 1 AND NOT EXISTS (SELECT 1 FROM "transaction" r '
    'WHERE r.id = $row.reimbursed_transaction_id AND ${isIncoming('r')}))';

/// What repaid the purchases of the user (`LED-011`). It moves no money, and
/// changes nothing a statement confirms.
final class RepaymentRepository {
  const new(this._db);

  final StoreDatabase _db;

  /// The purchases a payment of [money] on a [day] could be the repayment of,
  /// oldest first. Never one that was recorded late (`GRD-016`).
  Stream<List<Payment>> watchMatching(Money money, Day day) => _watch(
    'SELECT t.id FROM "transaction" t WHERE t.deleted_at IS NULL '
    'AND ${isAwaited('t')} AND t.is_history = 0 AND t.amount_minor < 0 '
    'AND t.amount_minor = ? AND t.currency = ? AND t.date <= ? '
    'ORDER BY t.date, t.created_at, t.id',
    [Variable(-money.minor), Variable(money.currency.code), Variable('$day')],
  );

  /// The purchase, while it is still expected back.
  Stream<Payment?> watchAwaited(String purchaseId) => _watch(
    'SELECT t.id FROM "transaction" t WHERE t.id = ? '
    'AND t.deleted_at IS NULL AND ${isAwaited('t')}',
    [Variable(purchaseId)],
  ).map((found) => found.firstOrNull);

  /// What came in since the purchase and repays no other: the same amount
  /// first, then the newest.
  Stream<List<Payment>> watchOffered(String purchaseId) => _watch(
    'SELECT t.id FROM "transaction" p ' // one currency: compared just before
    'JOIN "transaction" t ON t.date >= p.date AND ${isIncoming('t')} '
    // The list inside knows nothing of p: SQLite then makes it once, and not
    // again for each row.
    'WHERE p.id = ? AND (t.id = p.reimbursed_transaction_id OR t.id NOT IN '
    '(SELECT u.reimbursed_transaction_id FROM "transaction" u '
    'WHERE u.reimbursed_transaction_id IS NOT NULL AND u.deleted_at IS NULL)) '
    'ORDER BY t.currency = p.currency AND t.amount_minor = -p.amount_minor '
    'DESC, t.date DESC, t.created_at DESC, t.id DESC LIMIT 50',
    [Variable(purchaseId)],
  );

  /// The other side: what repaid this purchase, or the purchase this repaid.
  Stream<Payment?> watchLink(String id) => _watch(
    'SELECT r.id FROM "transaction" p JOIN "transaction" r '
    'ON r.id = p.reimbursed_transaction_id '
    'WHERE p.id = ?1 AND p.deleted_at IS NULL AND ${isIncoming('r')} '
    'UNION ALL SELECT p.id FROM "transaction" p JOIN "transaction" r '
    'ON r.id = p.reimbursed_transaction_id '
    'WHERE r.id = ?1 AND p.deleted_at IS NULL AND ${isIncoming('r')}',
    [Variable(id)],
  ).map((found) => found.firstOrNull);

  Stream<List<Payment>> _watch(String sql, List<Variable> variables) {
    final entries = EntryRepository(_db);
    return _db.watching(entries.readTables, () async {
      final rows = await _db.customSelect(sql, variables: variables).get();
      return [
        for (final row in rows)
          (await entries.read(row.read<String>('id')))! as Payment,
      ];
    });
  }

  /// The user says that [repaymentId] is the money of [purchaseId].
  Future<void> link(
    String purchaseId,
    String repaymentId,
    Change change,
  ) => _db.transaction(() async {
    final purchase = await _live(purchaseId);
    if (purchase == null || !purchase.isReimbursable) {
      throw ArgumentError.value(purchaseId, 'purchaseId', 'not expected');
    }
    final repayment = await _live(repaymentId);
    if (repayment == null ||
        repayment.amountMinor <= 0 ||
        repayment.transferPeerId != null) {
      throw ArgumentError.value(repaymentId, 'repaymentId', 'came not in');
    }
    final table = _db.transactionTable;
    final others = await (_db.select(
      table,
    )..where((row) => row.reimbursedTransactionId.equals(repaymentId))).get();
    if (others.any((row) => row.deletedAt == null && row.id != purchaseId)) {
      throw ArgumentError.value(repaymentId, 'repaymentId', 'repaid another');
    }
    // One that was deleted may come back: not with this repayment.
    for (final row in others) {
      if (row.id != purchaseId) await _set(row.id, null, change);
    }
    await _set(purchaseId, repaymentId, change);
  });

  Future<void> unlink(String purchaseId, Change change) =>
      _set(purchaseId, null, change);

  /// The user says which purchase [repaymentId] is the money of, or that it is
  /// of none. It is the money of no other from then on.
  Future<void> assign(
    String repaymentId,
    String? purchaseId,
    Change change,
  ) => _db.transaction(() async {
    final table = _db.transactionTable;
    final others = await (_db.select(
      table,
    )..where((row) => row.reimbursedTransactionId.equals(repaymentId))).get();
    for (final row in others) {
      if (row.id != purchaseId) await _set(row.id, null, change);
    }
    if (purchaseId != null) await link(purchaseId, repaymentId, change);
  });

  Future<TransactionRow?> _live(String id) =>
      (_db.select(_db.transactionTable)
            ..where((row) => row.id.equals(id) & row.deletedAt.isNull()))
          .getSingleOrNull();

  Future<void> _set(String id, String? repayment, Change change) =>
      (_db.update(
        _db.transactionTable,
      )..where((row) => row.id.equals(id))).write(
        TransactionTableCompanion(
          reimbursedTransactionId: Value(repayment),
          updatedAt: Value(change.at),
        ),
      );
}
