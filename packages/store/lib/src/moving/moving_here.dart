import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';

/// What the entry of this app goes with, and no entry of the other app can
/// take: it is told before the import, and comes back with the undo.
enum MovingLoss { rating, zakat, cover, fee, repayment, receipt }

/// Whether an entry of this app is one of the file: one that takes its place,
/// one that the user removed, several that could be it, or none.
enum HereFound { once, removed, several, never }

/// An entry of this app, which an import from another app takes out.
typedef EntryHere = ({Entry entry, HereFound found, Set<MovingLoss> losses});

/// What is between the user and somebody: above zero, they owe the user.
typedef PersonOwes = ({String name, Money sum});

/// What an import would do to the ledger that is here.
final class MovingHere {
  const new({
    required this.entries,
    required this.staying,
    required this.later,
    required this.waiting,
    required this.others,
    required this.owed,
    required this.unsaid,
    required this.stamp,
  });

  /// Those that go, the newest first. What was taken for one goes with it.
  final List<EntryHere> entries;

  /// Those that are later than the file, and stay (`ENG-043` rule 22).
  final List<Entry> staying;

  /// What these moved up to today, by the account of the file.
  final Map<String, Money> later;

  /// The accounts here where one of these waits for its rate: what they hold
  /// changes once it is known.
  final Set<String> waiting;

  /// What each account here that is none of the file will hold, by its
  /// identifier.
  final Map<String, Money> others;

  /// What will be between the user and each person, by name, in each currency
  /// where that is something.
  final List<PersonOwes> owed;

  /// What the user had said that somebody owed before the app, and that goes:
  /// the file says it (`ENG-043` rule 9).
  final List<PersonOwes> unsaid;

  /// What the ledger was when the user saw this: the import asks for it.
  final String stamp;
}

/// The accounts here of the file, by their identifier there. Each account that
/// is still to be made goes by its old one.
typedef AccountsOfFile = String Function(String formerId);

/// What each entry here is for the file.
final class HereInFile {
  const new({
    required this.of,
    required this.removed,
    required this.several,
    required this.later,
  });

  /// The row that takes the place of each.
  final Map<String, String> of;

  /// The row that each is, which the user does not want.
  final Map<String, String> removed;

  /// Those that could be more than one.
  final Set<String> several;

  /// Those that the file could not know.
  final Set<String> later;
}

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

  /// Which entry of the file each of [here] is, and by what it is written. The
  /// file ends on [lastDay], and was first read at [readAt]: what is later is
  /// none of it, unless it is a row of the last day that was typed here too.
  Future<HereInFile> matchesOf(
    List<Entry> here,
    MovingPlan plan,
    AccountsOfFile accountOf, {
    required Day? lastDay,
    required DateTime readAt,
  }) async {
    final written = {
      for (final row in await customSelect(
        'SELECT id, created_at AS at, EXISTS (SELECT 1 FROM cash_count c '
        'WHERE c.adjustment_transaction_id = t.id) AS of_count '
        'FROM "transaction" t '
        'WHERE id IN (SELECT value FROM json_each(?1))',
        variables: [
          Variable(jsonEncode([for (final one in here) one.id])),
        ],
      ).get())
        row.read<String>('id'): (
          at: row.read<int>('at'),
          isOfCount: row.read<bool>('of_count'),
        ),
    };
    final read = readAt.millisecondsSinceEpoch;
    bool isSince(Entry one) => written[one.id]!.at > read;
    bool isAfter(Entry one) => lastDay == null || one.day > lastDay;
    final asked = [
      for (final one in here)
        // What another account paid a part of is no single line there.
        if (one is! Payment || one.cover == null)
          if (!isAfter(one) || !isSince(one))
            (id: one.id!, key: _keyOf(one), day: one.day),
    ];
    WrittenEntry ofPayment(FormerPayment one) => (
      id: one.ref,
      key: (accountOf(one.row.accountId), one.amount),
      day: one.day,
    );
    WrittenEntry ofMove(FormerMove one) => (
      id: one.out.id,
      key: (
        accountOf(one.out.accountId),
        accountOf(one.into.accountId),
        one.sent,
        one.received,
      ),
      day: one.day,
    );
    final first = matchWritten(asked, [
      for (final one in plan.payments)
        if (one.target is! ToCorrection) ofPayment(one.payment),
      for (final one in plan.moves) ofMove(one),
    ]);
    final second = matchWritten(
      [
        for (final one in asked)
          if (!first.of.containsKey(one.id) && !first.several.contains(one.id))
            one,
      ],
      [
        for (final one in [
          ...plan.leftPayments,
          // One that was there twice.
          for (final one in plan.payments)
            if (one.target is ToCorrection) one,
        ])
          if (!one.payment.isCorrection) ofPayment(one.payment),
        for (final one in plan.leftMoves) ofMove(one),
      ],
    );
    final several = {...first.several, ...second.several};
    return HereInFile(
      of: first.of,
      removed: second.of,
      several: several,
      later: {
        for (final one in here)
          // It said what the ledger here did not know, and nothing of what the
          // account holds by the file.
          if (!(written[one.id]!.isOfCount ||
              one is Payment && one.isUnexplained))
            if (isAfter(one) && isSince(one) ||
                (isAfter(one) || one.day == lastDay && isSince(one)) &&
                    !first.of.containsKey(one.id) &&
                    !second.of.containsKey(one.id) &&
                    !several.contains(one.id))
              one.id!,
      },
    );
  }

  /// Those of [ids] that only [later] entries pay back: their row is paid back
  /// by these once it takes their place.
  Future<Set<String>> repaidBy(Set<String> later, Iterable<String> ids) async =>
      {
        for (final row in await customSelect(
          'SELECT t.id FROM "transaction" t '
          'WHERE t.id IN (SELECT value FROM json_each(?1)) '
          'AND t.repays_transaction_id IS NULL AND NOT EXISTS (SELECT 1 '
          'FROM "transaction" o WHERE o.repays_transaction_id = t.id '
          'AND o.deleted_at IS NULL '
          'AND o.id NOT IN (SELECT value FROM json_each(?2)))',
          variables: [
            Variable(jsonEncode([...ids])),
            Variable(jsonEncode([...later])),
          ],
        ).get())
          row.read<String>('id'),
      };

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
