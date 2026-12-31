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
    return UsualRows._(
      entries: await entriesBetween(first, today, until: today),
      leftOut: {
        ..._settling(all),
        ...await _elsewhere(household, first, [
          for (final AccountBalance(:account, :balance) in accounts)
            if (!AccountState(
              balance: balance,
              type: account.type,
              convertibility: account.convertibility,
              isOnBudget: account.isOnBudget,
              isArchived: account.isArchived,
            ).isSpendable)
              ?account.id,
        ]),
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
