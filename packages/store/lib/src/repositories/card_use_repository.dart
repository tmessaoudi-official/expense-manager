import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/series_repository.dart';
import 'package:store/src/tables/columns.dart';

/// An account whose card must be used in the month, and what was done so far.
final class UsedCard {
  const new({
    required this.account,
    required this.use,
    required this.by,
    required this.unknown,
  });

  final Account account;
  final CardUse use;

  /// The entry that made it done.
  final Entry? by;

  /// Those of the month of which nobody knows whether the card paid them, the
  /// oldest first.
  final List<Entry> unknown;
}

/// An account that can pay, and how it stands without the purchase
/// (`ENG-040`).
typedef CanPay = ({Account account, PayingAccount pays});

/// The cards that must be used each month (`LED-018`), and which one to pay
/// with (`LED-019`).
final class CardUseRepository {
  const new(this._db);

  final StoreDatabase _db;

  AccountRepository get _accounts => AccountRepository(_db);
  SeriesRepository get _series => SeriesRepository(_db);

  /// What all of it is worked out from.
  Set<TableInfo<Table, Object?>> get readTables => {
    ..._series.readTables,
    _db.categoryTable,
    _db.keptAmountTable,
  };

  /// Every account in use that must be used in the month of [today], and
  /// whether it was.
  Stream<List<UsedCard>> watchUsed(Day today) =>
      _db.watching(readTables, () => usedOn(today));

  /// What [watchUsed] gives, once. The [series] are read when they are not
  /// given.
  Future<List<UsedCard>> usedOn(Day today, {List<Followed>? series}) =>
      _db.transaction(() async {
        final asking = [
          for (final account in await _accounts.all())
            if (account.monthlyUse != null && !account.isArchived) account,
        ];
        if (asking.isEmpty) return const [];
        final settled = _settledBy(series ?? await _series.all(today));
        final found = <UsedCard>[];
        for (final account in asking) {
          final use = _useOf(
            account,
            await _payments(account.id!, until: today, settled: settled),
            today,
          );
          final entries = {
            for (final one in await EntryRepository(
              _db,
            ).readThese([?use.by, ...use.unknown]))
              one.id: one,
          };
          found.add(
            UsedCard(
              account: account,
              use: use,
              by: entries[use.by],
              unknown: [for (final id in use.unknown) ?entries[id]],
            ),
          );
        }
        return found;
      });

  static CardUse _useOf(
    Account account,
    List<CardPayment> payments,
    Day today,
  ) => cardUse(
    payments,
    rule: account.monthlyUse!,
    saidOn: account.saidUsedOn,
    month: Month.of(today),
    today: today,
  );

  /// The user says whether the card paid the purchase [id], or takes back what
  /// they said. What a statement holds of it does not change.
  Future<void> answer(String id, Change change, {required bool? isByCard}) =>
      _db.customUpdate(
        'UPDATE "transaction" AS t SET is_by_card = ?1, updated_at = ?2 '
        'WHERE t.id = ?3 AND t.fee_of_id IS NULL AND ${isOutgoing('t')}',
        variables: [
          Variable(isByCard),
          Variable(const InstantConverter().toSql(change.at)),
          Variable(id),
        ],
        updates: {_db.transactionTable},
      );

  /// What the user last said, until the day [on], of a payment from
  /// [accountId]: of the same series when it is for one, or else to the same
  /// [payee]. Null when they said nothing for a year. The entry [but] is the
  /// one that is changed.
  Future<bool?> lastAnswer(
    String accountId, {
    required Day on,
    required Day today,
    String? payee,
    String? seriesId,
    String? but,
  }) => _db.transaction(() async {
    final name = seriesId == null
        ? _toPayee(await _payeeId(payee))
        : _ofSeries(seriesId);
    if (name == null) return null;
    return lastSaid(
      await _payments(
        accountId,
        until: on,
        settled: _settledBy(await _series.all(today)),
        but: but,
      ),
      name: name,
      on: on,
    );
  });

  /// The accounts that can pay a purchase instead of [accountId], itself among
  /// them, in the order of the user. [whichCard] says which one to use first:
  /// it takes the amount, which changes at each key.
  Future<List<CanPay>> paying({
    required String accountId,
    required Day day,
    required Day today,
    String? payee,
    Set<String> categoryIds = const {},
    String? but,
  }) => _db.transaction(() async {
    final all = await _accounts.payingOn(accountId, day, but: but);
    final payeeId = await _payeeId(payee);
    final settled = all.any((one) => one.account.monthlyUse != null)
        ? _settledBy(await _series.all(today))
        : const <String, String>{};
    return [
      for (final (:account, :balance, :limits, :spent, :untils) in all)
        (
          account: account,
          pays: PayingAccount(
            id: account.id!,
            type: account.type,
            spent: spent,
            balance: balance,
            limits: limits,
            hasRest: limits?.beyond == .rest,
            untils: untils,
            mustBeUsed:
                account.monthlyUse != null &&
                !_useOf(
                  account,
                  await _payments(
                    account.id!,
                    until: today,
                    settled: settled,
                    but: but,
                  ),
                  today,
                ).isDone,
            fee: account.monthlyFee,
            hasPaidSuch:
                limits != null &&
                await _hasPaidSuch(
                  account.id!,
                  day,
                  payeeId: payeeId,
                  categoryIds: categoryIds,
                  isOfPlaces: limits.onlyAt != null,
                  but: but,
                ),
          ),
        ),
    ];
  });

  /// What [paying] gives, each time something of it changes.
  Stream<List<CanPay>> watchPaying({
    required String accountId,
    required Day day,
    required Day today,
    String? payee,
    Set<String> categoryIds = const {},
    String? but,
  }) => _db.watching(
    readTables,
    () => paying(
      accountId: accountId,
      day: day,
      today: today,
      payee: payee,
      categoryIds: categoryIds,
      but: but,
    ),
  );

  /// The series that each payment settles a date of.
  static Map<String, String> _settledBy(List<Followed> series) => {
    for (final one in series)
      for (final date in one.dates)
        if (date.paidBy case final paid?) paid.id: one.id,
  };

  // An answer about a bill is none about who else is paid by the same name.
  static String _ofSeries(String id) => 'series $id';
  static String? _toPayee(String? id) => id == null ? null : 'payee $id';

  Future<String?> _payeeId(String? name) async {
    final asked = foldName(name ?? '');
    if (asked.isEmpty) return null;
    final query = _db.select(_db.payeeTable)
      ..where((row) => row.deletedAt.isNull());
    return (await query.get())
        .where((row) => foldName(row.displayName) == asked)
        .firstOrNull
        ?.id;
  }

  /// The days that the answer of a payment can come from, and a month.
  static const _days = 400;

  /// What left the account [id] until a day, in the order it was written:
  /// purchases, its part of those of other accounts, and money taken from a
  /// machine. A fee beside an entry, another transfer, and what takes off money
  /// that has passed are not there (`ENG-039` rule 2).
  Future<List<CardPayment>> _payments(
    String id, {
    required Day until,
    required Map<String, String> settled,
    String? but,
  }) async {
    final rows = await _db
        .customSelect(
          'SELECT ifnull(t.rest_of_id, t.id) AS id, t.date, '
          't.description_raw AS label, '
          'ifnull(p.is_by_card, t.is_by_card) AS is_by_card, '
          'ifnull(p.payee_id, t.payee_id) AS payee, '
          't.transfer_peer_id IS NOT NULL AND t.rest_of_id IS NULL AS is_cash, '
          'EXISTS (SELECT 1 FROM transaction_split s JOIN category c '
          "ON c.id = s.category_id AND c.seed_key = 'money.bank_fees' "
          'WHERE s.transaction_id = t.id AND s.deleted_at IS NULL) '
          'AND NOT EXISTS (SELECT 1 FROM transaction_split s '
          'LEFT JOIN category c ON c.id = s.category_id '
          'WHERE s.transaction_id = t.id AND s.deleted_at IS NULL '
          "AND c.seed_key IS NOT 'money.bank_fees') AS is_fee "
          'FROM "transaction" t '
          'LEFT JOIN "transaction" p ON p.id = t.rest_of_id '
          'LEFT JOIN "transaction" o ON o.id = t.transfer_peer_id '
          'LEFT JOIN account a ON a.id = o.account_id '
          'WHERE t.account_id = ?1 AND t.date >= ?2 AND t.date <= ?3 '
          'AND t.deleted_at IS NULL AND t.fee_of_id IS NULL '
          'AND t.expires_on IS NULL '
          'AND ifnull(t.rest_of_id, t.id) IS NOT ?4 '
          'AND (${isOutgoing('t')} OR t.amount_minor < 0 '
          "AND (t.rest_of_id IS NOT NULL OR a.type = 'cash')) "
          'ORDER BY t.date, t.created_at, t.id',
          variables: [
            Variable(id),
            Variable('${until.addDays(-_days)}'),
            Variable('$until'),
            Variable(but),
          ],
        )
        .get();
    return [
      for (final row in rows)
        if (row.read<String>('id') case final id)
          (
            id: id,
            day: Day.parse(row.read<String>('date')),
            kind: row.read<bool>('is_fee')
                ? UseKind.fee
                : row.read<bool>('is_cash')
                ? .withdrawal
                : .purchase,
            isSaidByCard: row.read<bool?>('is_by_card'),
            way: switch (row.read<String?>('label')) {
              final label? => wayOf(label),
              null => null,
            },
            name: switch (settled[id]) {
              final series? => _ofSeries(series),
              null => _toPayee(row.read<String?>('payee')),
            },
          ),
    ];
  }

  /// Whether the account [id] paid such a purchase in the year before [day]:
  /// one to the same name when its money works in some places only, and one of
  /// the same group of categories otherwise.
  Future<bool> _hasPaidSuch(
    String id,
    Day day, {
    required String? payeeId,
    required Set<String> categoryIds,
    required bool isOfPlaces,
    required String? but,
  }) async {
    if (isOfPlaces ? payeeId == null : categoryIds.isEmpty) return false;
    final row = await _db
        .customSelect(
          'WITH asked AS (SELECT ifnull(c.parent_id, c.id) AS id '
          'FROM category c WHERE c.id IN (SELECT value FROM json_each(?5))) '
          'SELECT EXISTS (SELECT 1 FROM "transaction" t '
          'WHERE t.account_id = ?1 AND t.date >= ?2 AND t.date <= ?3 '
          'AND t.id IS NOT ?4 AND t.fee_of_id IS NULL '
          'AND t.expires_on IS NULL AND ${isOutgoing('t')} '
          'AND ${isOfPlaces ? 't.payee_id = ?6' : 't.id IN ( '
                    'SELECT s.transaction_id FROM transaction_split s '
                    'JOIN category c ON c.id = s.category_id '
                    'WHERE s.deleted_at IS NULL '
                    'AND ifnull(c.parent_id, c.id) IN '
                    '(SELECT id FROM asked))'}) AS has',
          variables: [
            Variable(id),
            Variable('${day.addDays(-365)}'),
            Variable('$day'),
            Variable(but),
            Variable(jsonEncode([...categoryIds])),
            if (isOfPlaces) Variable(payeeId),
          ],
        )
        .getSingle();
    return row.read<bool>('has');
  }
}
