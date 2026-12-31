import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/database.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/month_repository.dart';
import 'package:store/src/repositories/series_repository.dart';
import 'package:store/src/repositories/setting_repository.dart';
import 'package:store/src/tables/identity.dart';

/// What was spent in the last weeks and today, to tell what is usual
/// (`ENG-016`).
final class UsualRows {
  const new _({
    required this._entries,
    required this._leftOut,
    required this._since,
    required this._weekStart,
    required this._isWithoutOccasional,
    required this._today,
  });

  final List<MonthEntry> _entries;
  final Set<String> _leftOut;
  final Day? _since;
  final int _weekStart;
  final bool _isWithoutOccasional;
  final Day _today;

  /// A usual week in this [currency], [without] some categories.
  Week of(
    Currency currency, {
    Set<String?> without = const {},
    int enough = Week.enoughPurchases,
  }) => .of(
    variableOf(
      _entries,
      currency: currency,
      leftOut: _leftOut,
      without: without,
    ),
    currency: currency,
    since: _since,
    today: _today,
    weekStart: _weekStart,
    isWithoutOccasional: _isWithoutOccasional,
    enough: enough,
  );

  /// Whether a usual week in this [currency] is known, and holds one of the
  /// entries [ids].
  bool holdsOneOf(Set<String> ids, Currency currency) {
    if (ids.isEmpty || of(currency) is! UsualWeek) return false;
    final (weeks: _, :first, :thisWeek) = Week.lookedAtOn(
      _today,
      since: _since,
      weekStart: _weekStart,
    );
    return variableOf(_entries, currency: currency, leftOut: _leftOut).any(
      (one) =>
          ids.contains(one.id) &&
          one.day >= first &&
          one.day < thisWeek &&
          !one.amount.isZero &&
          !(_isWithoutOccasional && one.isOccasional),
    );
  }

  /// What was bought today and was not planned.
  Money spentToday(Currency currency) => Money.sum(
    variableOf(
      _entries.where((one) => one.day == _today),
      currency: currency,
      leftOut: _leftOut,
    ).map((one) => one.amount),
    currency,
  );
}

extension UsualRead on StoreDatabase {
  /// [all] tells what settled a date of a series, and the [accounts] which ones
  /// hold money to spend.
  Future<UsualRows> usualRowsOn(
    String household,
    Day today,
    List<Followed> all,
    List<AccountBalance> accounts,
  ) async {
    // The weeks that are over, and the one that runs.
    final first = today.addDays(-7 * (Week.mostWeeks + 1));
    final apart = [
      for (final AccountBalance(:account, :balance) in accounts)
        if (!AccountState(
          balance: balance,
          type: account.type,
          convertibility: account.convertibility,
          isOnBudget: account.isOnBudget,
          isArchived: account.isArchived,
        ).isSpendable)
          ?account.id,
    ];
    final paid = await _paidOf(household, first, today, apart);
    return UsualRows._(
      entries: [
        for (final one in await entriesBetween(first, today, until: today))
          switch (paid[one.id]) {
            final minor? => one.reduced(Money(minor, one.currency)),
            null => one,
          },
      ],
      leftOut: {
        ..._settling(all),
        ...(await _elsewhere(
          household,
          first,
          apart,
        )).difference({...paid.keys}),
      },
      since: await firstDay(),
      weekStart: await _weekStart(household),
      isWithoutOccasional: await SettingRepository(this)
          .leavesOccasionalOutOfUsual(),
      today: today,
    );
  }

  Future<int> _weekStart(String household) async {
    final owner =
        await (select(memberTable)..where(
              (row) =>
                  row.householdId.equals(household) &
                  row.role.equalsValue(MemberRole.owner) &
                  row.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    return owner?.weekStart ?? DateTime.monday;
  }

  /// The entries that paid a date of a series.
  static Set<String> _settling(List<Followed> all) => {
    for (final one in all) ...[
      for (final date in one.dates) ?date.paidBy?.id,
      for (final said in one.series.said.values)
        ...switch (said) {
          PaidBy(:final paymentId) ||
          SettledBefore(:final paymentId) => [paymentId],
          Skipped() => const [],
        },
    ],
  };

  /// What accounts to spend from paid of the purchases from [first] to [until]
  /// that one of [apart], or what covers it, is not.
  Future<Map<String, int>> _paidOf(
    String household,
    Day first,
    Day until,
    List<String> apart,
  ) async {
    if (apart.isEmpty) return const {};
    const isApart = 'IN (SELECT value FROM json_each(?1))';
    final rows = await customSelect(
      'SELECT t.id, ' // one currency: a cover has that of its purchase
      'CASE WHEN t.account_id $isApart THEN -c.amount_minor '
      'ELSE t.amount_minor + c.amount_minor END AS paid '
      'FROM "transaction" c JOIN "transaction" l ON l.id = c.transfer_peer_id '
      'JOIN "transaction" t ON t.id = c.rest_of_id '
      'WHERE c.household_id = ?2 AND c.deleted_at IS NULL '
      'AND c.rest_of_id IS NOT NULL AND c.amount_minor > 0 '
      'AND t.date BETWEEN ?3 AND ?4 '
      'AND (t.account_id $isApart) <> (l.account_id $isApart)',
      variables: [
        Variable(jsonEncode(apart)),
        Variable(household),
        Variable('$first'),
        Variable('$until'),
      ],
    ).get();
    return {
      for (final row in rows) row.read<String>('id'): row.read<int>('paid'),
    };
  }

  /// What was spent from one of these [accounts], whose money is not to be
  /// spent: it is in no usual week.
  Future<Set<String>> _elsewhere(
    String household,
    Day first,
    List<String> accounts,
  ) async {
    if (accounts.isEmpty) return const {};
    final table = transactionTable;
    final query = selectOnly(table)
      ..addColumns([table.id])
      ..where(
        table.householdId.equals(household) &
            table.accountId.isIn(accounts) &
            table.date.isBiggerOrEqualValue('$first'),
      );
    return {for (final row in await query.get()) row.read(table.id)!};
  }
}
