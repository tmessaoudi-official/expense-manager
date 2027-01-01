import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';

/// What the entry of this app goes with, and no entry of the other app can
/// take: it is told before the import, and comes back with the undo.
enum MovingLoss { rating, zakat, cover, fee, repayment, receipt }

/// Whether an entry of this app is one of the file.
enum HereFound { once, several, never }

/// An entry of this app, which an import from another app takes out.
typedef EntryHere = ({Entry entry, HereFound found, Set<MovingLoss> losses});

/// What an import would do to the ledger that is here.
final class MovingHere {
  const new({required this.entries, required this.stamp});

  /// The newest first. What was taken for one goes with it.
  final List<EntryHere> entries;

  /// What the ledger was when the user saw this: the import asks for it.
  final String stamp;
}

/// The accounts here of the file, by their identifier there. Each account that
/// is still to be made goes by its old one.
typedef AccountsOfFile = String Function(String formerId);

const _watched = [
  'account', 'category', 'payee', 'person', 'transaction', //
  'transaction_split', 'transaction_tag', 'event', 'series', //
  'series_terms', 'occurrence', 'series_refusal', 'loan_change', //
  'cash_count', 'kept_amount', 'receipt', 'attachment', 'import_batch',
];

extension MovingMatched on StoreDatabase {
  /// What the ledger holds, in a word that changes with it. What the app keeps
  /// for itself is not in it: nobody typed it.
  Future<String> movingStamp() async {
    final all = [
      for (final table in _watched)
        '''
SELECT '$table' AS name, COUNT(*) AS held, COALESCE(MAX(updated_at), 0) AS at
FROM "$table"''',
    ];
    final rows = await customSelect(all.join(' UNION ALL ')).get();
    return [for (final row in rows) row.data.values.join(':')].join(',');
  }

  /// Which entry of the file each of [here] is, and by what it is written.
  Future<Matches> matchesOf(
    List<Entry> here,
    MovingPlan plan,
    AccountsOfFile accountOf,
  ) async => matchWritten(
    [
      for (final one in here)
        // What another account paid a part of is no single line there.
        if (one is! Payment || one.cover == null)
          (id: one.id!, key: _keyOf(one), day: one.day),
    ],
    [
      for (final one in plan.payments)
        if (one.target is! ToCorrection)
          (
            id: one.payment.ref,
            key: (accountOf(one.payment.row.accountId), one.payment.amount),
            day: one.payment.day,
          ),
      for (final one in plan.moves)
        (
          id: one.out.id,
          key: (
            accountOf(one.out.accountId),
            accountOf(one.into.accountId),
            one.sent,
            one.received,
          ),
          day: one.day,
        ),
    ],
  );

  static Object _keyOf(Entry entry) => switch (entry) {
    Payment(:final accountId, :final amount) => (accountId, amount),
    Transfer(:final fromId, :final toId, :final sent, :final received) => (
      fromId, toId, sent, received, //
    ),
  };

  /// What is tied to each of [entries] and is tied to nothing once they go.
  Future<Map<String, Set<MovingLoss>>> lossesOf(List<Entry> entries) async {
    final rows = await customSelect(
      '''
SELECT t.id,
  EXISTS (SELECT 1 FROM rating r WHERE r.target_type = 'transaction'
    AND r.target_id IN (t.id, t.transfer_peer_id) AND r.deleted_at IS NULL)
    AS rating,
  EXISTS (SELECT 1 FROM zakat_record z WHERE z.paid_transaction_id = t.id
    AND z.deleted_at IS NULL) AS zakat,
  (EXISTS (SELECT 1 FROM receipt c WHERE c.transaction_id = t.id
    AND c.deleted_at IS NULL) OR EXISTS (SELECT 1 FROM attachment a
    WHERE a.transaction_id = t.id AND a.deleted_at IS NULL)) AS receipt,
  (t.repays_transaction_id IS NOT NULL OR EXISTS (SELECT 1
    FROM "transaction" o WHERE o.repays_transaction_id = t.id
    AND o.deleted_at IS NULL)) AS repayment
FROM "transaction" t WHERE t.id IN (SELECT value FROM json_each(?1))''',
      variables: [
        Variable(jsonEncode([for (final one in entries) one.id])),
      ],
    ).get();
    final read = {for (final row in rows) row.read<String>('id'): row};
    return {
      for (final one in entries)
        one.id!: {
          if (read[one.id]?.read<bool>('rating') ?? false) MovingLoss.rating,
          if (read[one.id]?.read<bool>('zakat') ?? false) MovingLoss.zakat,
          if (one case Payment(cover: _?)) MovingLoss.cover,
          if (one.fees.isNotEmpty) MovingLoss.fee,
          if (read[one.id]?.read<bool>('receipt') ?? false) MovingLoss.receipt,
          if (read[one.id]?.read<bool>('repayment') ?? false)
            MovingLoss.repayment,
        },
    };
  }
}
