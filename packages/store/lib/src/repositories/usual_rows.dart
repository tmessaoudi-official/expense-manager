import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/database.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/habits.dart';
import 'package:store/src/repositories/month_repository.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/series_repository.dart';
import 'package:store/src/repositories/setting_repository.dart';
import 'package:store/src/tables/identity.dart';

/// What was spent in the last weeks and today, to tell what is usual
/// (`ENG-016`).
final class UsualRows {
  new _({
    required this._entries,
    required this._settling,
    required this._leftOut,
    required this._since,
    required this._weekStart,
    required this._isWithoutOccasional,
    required this._today,
  });

  final List<MonthEntry> _entries;

  /// What settled a date of a series.
  final Set<String> _settling;

  /// That, and what was spent from money that is put aside.
  final Set<String> _leftOut;
  final Day? _since;
  final int _weekStart;
  final bool _isWithoutOccasional;
  final Day _today;

  late final List<BoughtOn> _bought = boughtOn(_entries, settling: _settling);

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
    bought: _bought,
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
    final variable = variableOf(
      _entries,
      currency: currency,
      leftOut: _leftOut,
    );
    final looked = Week.lookedAtOn(
      _today,
      since: _since,
      currency: currency,
      weekStart: _weekStart,
      bought: _isWithoutOccasional ? _bought : const [],
    );
    return variable.any(
      (one) =>
          ids.contains(one.id) &&
          Week.holds(looked, one.day) &&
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
    // The weeks that are over, and the one that runs. One that holds an event
    // may leave its place to an older one, which must then be read too.
    final farthest = today.addDays(-7 * (Week.farthestWeek + 1));
    final first = await _hasEventsSince(household, farthest)
        ? farthest
        : today.addDays(-7 * (Week.mostWeeks + 1));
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
      settling: {...all.settling},
      leftOut: {
        ...all.settling,
        // What was bought today was bought, whatever it says.
        ...await outOfHabits(first, today.addDays(-1)),
        ...(await _elsewhere(
          household,
          first,
          apart,
        )).difference({...paid.keys}),
      },
      since: await firstDay(isOfHabit: true),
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

  /// Whether an expense since the day [first] is in an event that is out of
  /// what is usual.
  Future<bool> _hasEventsSince(String household, Day first) async {
    final row = await customSelect(
      'SELECT EXISTS (SELECT 1 FROM "transaction" t '
      'WHERE t.household_id = ? AND t.event_id IS NOT NULL AND t.date >= ? '
      'AND ${isOfEvent('t')} AND ${isOutgoing('t')}) AS has',
      variables: [Variable(household), Variable('$first')],
    ).getSingle();
    return row.read<bool>('has');
  }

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
