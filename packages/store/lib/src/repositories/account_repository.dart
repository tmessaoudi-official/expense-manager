import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';

/// Where money is held: a bank account, a card, a drawer (`LED-001`).
final class Account {
  const new({
    required this.name,
    required this.type,
    required this.country,
    required this.opening,
    required this.openingDay,
    this.id,
    this.convertibility = Convertibility.unknown,
    this.isOnBudget = true,
    this.institution,
    this.isOpeningKnown = true,
    this.isArchived = false,
  });

  /// Null until it is saved.
  final String? id;
  final String name;
  final AccountType type;

  /// Of the institution, or where the cash is spent.
  final String country;

  /// What was on it at the end of the day before anything was recorded.
  final Money opening;
  final Day openingDay;

  /// False when the user gave no balance: it counts as zero, and the screen
  /// says so.
  final bool isOpeningKnown;
  final Convertibility convertibility;
  final bool isOnBudget;
  final String? institution;
  final bool isArchived;

  Currency get currency => opening.currency;
}

/// An account and what is on it.
final class AccountBalance {
  const new({
    required this.account,
    required this.balance,
    this.estimated = 0,
    this.unconverted = 0,
  });

  final Account account;
  final Money balance;

  /// How many purchases in another currency are in [balance] for a guess, and
  /// how many are not in it because no rate is known (`CUR-003`).
  final int estimated;
  final int unconverted;
}

/// The currency of an account that has a transaction cannot change.
final class CurrencyIsFixed implements Exception {
  const new();

  @override
  String toString() => 'CurrencyIsFixed';
}

final class AccountRepository {
  const new(this._db);

  final StoreDatabase _db;

  $AccountTableTable get _accounts => _db.accountTable;

  /// Every account in the user's order, the archived ones last.
  Stream<List<Account>> watch() =>
      _db.watching({_accounts}, () async => (await _rows()).map(_of).toList());

  /// Every account with its balance at the end of [day] (`ENG-001`).
  Stream<List<AccountBalance>> watchBalances(Day day) =>
      _db.watching({_accounts, _db.transactionTable}, () async {
        final moved = await _movedUntil(day);
        return [
          for (final row in await _rows())
            AccountBalance(
              account: _of(row),
              balance: balanceOn(
                day,
                opening: _of(row).opening,
                movements: [?moved[row.id]?.total],
              ),
              estimated: moved[row.id]?.estimated ?? 0,
              unconverted: moved[row.id]?.unconverted ?? 0,
            ),
        ];
      });

  /// Once it has a transaction, deleted ones included: an undo brings them back
  /// in the currency they had.
  Future<bool> isCurrencyFixed(String id) async {
    final query = _db.select(_db.transactionTable)
      ..where((row) => row.accountId.equals(id))
      ..limit(1);
    return (await query.get()).isNotEmpty;
  }

  /// Creates the account, or changes it when it has an identifier. The first
  /// account in a currency opens its pocket.
  Future<String> save(Account account, Change change) =>
      _db.transaction(() async {
        if (!account.currency.isAccountable) {
          throw ArgumentError.value(account.currency, 'currency');
        }
        if (account.opening.minor.abs() > largestAmount) {
          throw ArgumentError.value(account.opening.minor, 'opening');
        }
        final household = await _db.household();
        final id = account.id ?? change.newId();
        final values = AccountTableCompanion(
          name: Value(account.name),
          type: Value(account.type),
          currency: Value(account.currency.code),
          jurisdiction: Value(account.country),
          convertibility: Value(account.convertibility),
          openingBalanceMinor: Value(account.opening.minor),
          openingDate: Value(account.openingDay),
          isOpeningKnown: Value(account.isOpeningKnown),
          isOnBudget: Value(account.isOnBudget),
          institutionName: Value(account.institution),
          updatedAt: Value(change.at),
        );
        if (account.id == null) {
          await _db
              .into(_accounts)
              .insert(
                values.copyWith(
                  id: Value(id),
                  householdId: Value(household),
                  createdAt: Value(change.at),
                  sortOrder: Value(await _next(_accounts, _accounts.sortOrder)),
                ),
              );
        } else {
          final before = await _row(id);
          if (before.currency != account.currency.code &&
              await isCurrencyFixed(id)) {
            throw const CurrencyIsFixed();
          }
          await _change(id, values);
        }
        await _openPocket(account.currency, household, change);
        return id;
      });

  /// Hides the account from every list it could be picked from, and keeps its
  /// history.
  Future<void> archive(String id, Change change) => _change(
    id,
    AccountTableCompanion(
      archivedAt: Value(change.at),
      updatedAt: Value(change.at),
    ),
  );

  Future<void> bringBack(String id, Change change) => _change(
    id,
    AccountTableCompanion(
      archivedAt: const Value(null),
      updatedAt: Value(change.at),
    ),
  );

  /// Puts the accounts in the order of [ids].
  Future<void> reorder(List<String> ids, Change change) =>
      _db.transaction(() async {
        for (final (index, id) in ids.indexed) {
          await _change(
            id,
            AccountTableCompanion(
              sortOrder: Value(index),
              updatedAt: Value(change.at),
            ),
          );
        }
      });

  Future<List<AccountRow>> _rows() {
    final query = _db.select(_accounts)
      ..where((row) => row.deletedAt.isNull())
      ..orderBy([
        (row) => OrderingTerm(expression: row.archivedAt.isNotNull()),
        (row) => OrderingTerm(expression: row.sortOrder),
        (row) => OrderingTerm(expression: row.id),
      ]);
    return query.get();
  }

  Future<AccountRow> _row(String id) =>
      (_db.select(_accounts)..where((row) => row.id.equals(id))).getSingle();

  Future<void> _change(String id, AccountTableCompanion values) async {
    final query = _db.update(_accounts)..where((row) => row.id.equals(id));
    if (await query.write(values) != 1) {
      throw ArgumentError.value(id, 'id', 'no such account');
    }
  }

  /// What moved on each account up to [day], as one total.
  Future<Map<String, ({DayTotal total, int estimated, int unconverted})>>
  _movedUntil(Day day) async {
    final table = _db.transactionTable;
    final sum = table.amountMinor.sum(); // one currency: grouped by it below
    Expression<int> count(FxStatus status) =>
        table.id.count(filter: table.fxStatus.equalsValue(status));
    final estimated = count(FxStatus.estimated);
    final unconverted = count(FxStatus.unconverted);
    final query = _db.selectOnly(table)
      ..addColumns([
        table.accountId, table.currency, sum, estimated, unconverted, //
      ])
      ..where(
        table.deletedAt.isNull() & table.date.isSmallerOrEqualValue('$day'),
      )
      ..groupBy([table.accountId, table.currency]);
    return {
      for (final row in await query.get())
        row.read(table.accountId)!: (
          total: DayTotal(
            day,
            Money(row.read(sum)!, Currency.of(row.read(table.currency)!)),
          ),
          estimated: row.read(estimated)!,
          unconverted: row.read(unconverted)!,
        ),
    };
  }

  Future<void> _openPocket(
    Currency currency,
    String household,
    Change change,
  ) async {
    final table = _db.pocketSettingTable;
    await _db
        .into(table)
        .insert(
          PocketSettingRow(
            id: change.newId(),
            householdId: household,
            createdAt: change.at,
            updatedAt: change.at,
            currency: currency.code,
            bufferMinor: 0,
            sortOrder: await _next(table, table.sortOrder),
            isHidden: false,
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  Future<int> _next(
    TableInfo<Table, Object?> table,
    GeneratedColumn<int> order,
  ) async {
    final last = order.max();
    final row = await (_db.selectOnly(table)..addColumns([last])).getSingle();
    return (row.read(last) ?? -1) + 1;
  }

  Account _of(AccountRow row) => Account(
    id: row.id,
    name: row.name,
    type: row.type,
    country: row.jurisdiction,
    opening: Money(row.openingBalanceMinor, Currency.of(row.currency)),
    openingDay: row.openingDate,
    isOpeningKnown: row.isOpeningKnown,
    convertibility: row.convertibility,
    isOnBudget: row.isOnBudget,
    institution: row.institutionName,
    isArchived: row.archivedAt != null,
  );
}
