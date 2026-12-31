import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:store/src/database.dart';

/// What another account covers of the purchase `t` (`LED-014`): what arrived on
/// its own account for it, zero when nothing did. A purchase that was deleted
/// keeps what was deleted with it.
const coveredOf =
    '(SELECT ifnull(sum(c.amount_minor), 0) ' // one currency: that of t
    'FROM "transaction" c WHERE c.rest_of_id = t.id '
    'AND c.deleted_at IS t.deleted_at AND c.amount_minor > 0)';

/// What covers a part of a purchase is a transfer of its own, that nobody sees:
/// both its rows name the purchase.
extension Covering on StoreDatabase {
  /// [ids], where the purchase stands for each row that covers a part of it.
  Future<Set<String>> coveredBy(Iterable<String> ids) async => {
    for (final row in await customSelect(
      'SELECT ifnull(t.rest_of_id, i.value) AS id FROM json_each(?) i '
      'LEFT JOIN "transaction" t ON t.id = i.value',
      variables: [
        Variable(jsonEncode([...ids])),
      ],
    ).get())
      row.read<String>('id'),
  };

  /// Both rows of what covers each purchase of [ids], by purchase: the one that
  /// left, then the one that arrived.
  Future<Map<String, (TransactionRow, TransactionRow)>> coversOf(
    Iterable<String> ids,
  ) async {
    final rows = await customSelect(
      'SELECT * FROM "transaction" WHERE deleted_at IS NULL '
      'AND rest_of_id IN (SELECT value FROM json_each(?)) '
      'ORDER BY amount_minor',
      variables: [
        Variable(jsonEncode([...ids])),
      ],
    ).asyncMap(transactionTable.mapFromRow).get();
    final found = <String, List<TransactionRow>>{};
    for (final row in rows) {
      (found[row.restOfId!] ??= []).add(row);
    }
    return {
      for (final MapEntry(:key, value: legs) in found.entries)
        if (legs case [final left, final arrived]) key: (left, arrived),
    };
  }

  /// What arrived for the purchase [id] is on the statement of its own account,
  /// in one line with it: they are confirmed together.
  Future<void> followStatus(String id) => customUpdate(
    'UPDATE "transaction" SET status = '
    '(SELECT t.status FROM "transaction" t WHERE t.id = ?1) '
    'WHERE rest_of_id = ?1 AND amount_minor > 0 AND deleted_at IS NULL',
    variables: [Variable(id)],
    updates: {transactionTable},
  );
}
