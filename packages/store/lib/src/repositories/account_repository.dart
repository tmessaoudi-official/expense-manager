import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/settling.dart';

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
    this.owner,
    this.isOpeningKnown = true,
    this.isArchived = false,
  });

  /// Null until it is saved.
  final String? id;
  final String name;
  final AccountType type;

  /// Of the institution, or where the cash is spent.
  final String country;

  /// What was on it when [openingDay] began. What is older is in it already
  /// (`ENG-001` rule 1).
  final Money opening;
  final Day openingDay;

  /// False when the user gave no balance: it counts as zero, and the screen
  /// says so.
  final bool isOpeningKnown;
  final Convertibility convertibility;
  final bool isOnBudget;
  final String? institution;

  /// Whom it belongs to, as the user names them. Null for their own. It says so
  /// and changes no figure.
  final String? owner;
  final bool isArchived;

  /// What it is called wherever it is shown: the same bank may hold one for
  /// each of the family.
  String get title => owner == null ? name : '$name · $owner';

  Currency get currency => opening.currency;

  /// The day [opening] is of. Null while nobody gave it.
  Day? get since => isOpeningKnown ? openingDay : null;
}

/// An account and what is on it.
final class AccountBalance {
  const new({
    required this.account,
    required this.balance,
    this.estimated = 0,
    this.unconverted = 0,
    this.statement,
    this.count,
    this._confirmed,
  });

  final Account account;
  final Money balance;

  /// How many purchases in another currency are in [balance] for a guess, and
  /// how many are not in it because no rate is known (`CUR-003`).
  final int estimated;
  final int unconverted;

  /// The last closing balance the ledger agreed with (`LED-010`).
  final ({Day day, Money balance})? statement;

  /// What the user held the last time they counted this cash account
  /// (`ENG-007` rule 5).
  final ({Day day, Money counted})? count;

  final Money? _confirmed;

  /// The opening balance and what statements confirmed since.
  Money get confirmed => _confirmed ?? account.opening;

  /// False once what the last [statement] confirmed was changed.
  bool get agrees => switch (statement) {
    (day: _, :final balance) => balance == confirmed,
    null => true,
  };
}

typedef _Moved = ({
  DayTotal total,
  int estimated,
  int unconverted,
  DayTotal reconciled,
});

/// The currency of an account that has a figure in it cannot change.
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

  /// Null when there is no such account or it was deleted.
  Future<Account?> read(String id) async =>
      (await _rows()).where((row) => row.id == id).map(_of).firstOrNull;

  /// Every account with its balance at the end of [day] (`ENG-001`).
  Stream<List<AccountBalance>> watchBalances(Day day) => _db.watching({
    _accounts,
    _db.transactionTable,
    _db.cashCountTable,
  }, () => balancesOn(day));

  /// What [watchBalances] gives, once.
  Future<List<AccountBalance>> balancesOn(Day day) async {
    final moved = await _movedUntil(day);
    final counts = await _lastCounts();
    return [
      for (final row in await _rows())
        _balance(_of(row), day, moved[row.id], _statement(row), counts[row.id]),
    ];
  }

  /// The newest count of each cash account that has one.
  Future<Map<String, CashCountRow>> _lastCounts() async {
    final query = _db.select(_db.cashCountTable)
      ..where((row) => row.deletedAt.isNull())
      ..orderBy([
        (row) => OrderingTerm(expression: row.countedOn),
        (row) => OrderingTerm(expression: row.createdAt),
        (row) => OrderingTerm(expression: row.id),
      ]);
    return {for (final row in await query.get()) row.accountId: row};
  }

  AccountBalance _balance(
    Account account,
    Day day,
    _Moved? moved,
    ({Day day, Money balance})? statement,
    CashCountRow? count,
  ) => AccountBalance(
    account: account,
    balance: _balanceOn(day, account, [?moved?.total]),
    estimated: moved?.estimated ?? 0,
    unconverted: moved?.unconverted ?? 0,
    statement: statement,
    count: count == null
        ? null
        : (
            day: count.countedOn,
            counted: Money(count.countedMinor, account.currency),
          ),
    confirmed: _balanceOn(day, account, [?moved?.reconciled]),
  );

  static Money _balanceOn(
    Day day,
    Account account,
    Iterable<DayTotal> movements,
  ) => balanceOn(
    day,
    opening: account.opening,
    since: account.since,
    movements: movements,
  );

  ({Day day, Money balance})? _statement(AccountRow row) =>
      switch ((row.lastReconciledOn, row.lastReconciledBalanceMinor)) {
        (final day?, final minor?) => (
          day: day,
          balance: Money(minor, Currency.of(row.currency)),
        ),
        _ => null,
      };

  /// Compares the ledger at the end of [day] with what the bank [stated], and
  /// gives the gap. When there is none, everything up to that day is confirmed.
  /// Otherwise nothing changes (`ENG-007` rules 3 and 4).
  ///
  /// [without] are the transactions the user says are not on the statement yet.
  /// A purchase without a rate is never confirmed: what it took is not known.
  Future<Money> reconcile(
    String id, {
    required Day day,
    required Money stated,
    required Change change,
    Set<String> without = const {},
  }) => _db.transaction(() async {
    final row = await _row(id);
    final account = _of(row);
    final last = row.lastReconciledOn ?? account.since;
    if (day > change.today || (last != null && day < last)) {
      throw ArgumentError.value(day, 'day', 'after $last and not to come');
    }
    final table = _db.transactionTable;
    final query = _db.select(table)
      ..where(
        (other) =>
            other.accountId.equals(id) &
            other.deletedAt.isNull() &
            _db.isOpenedWith(other).not() &
            other.date.isSmallerOrEqualValue('$day'),
      );
    final held = [
      for (final other in await query.get())
        if (other.status == EntryStatus.reconciled ||
            !without.contains(other.id))
          other,
    ];
    final gap = gapBetween(
      stated: stated,
      computed: _balanceOn(day, account, [
        for (final other in held)
          DayTotal(
            other.date,
            Money(other.amountMinor, Currency.of(other.currency)),
          ),
      ]),
    );
    if (!gap.isZero) return gap;
    await Settling(_db, change).confirm([
      for (final other in held)
        if (other.status != EntryStatus.reconciled &&
            other.fxStatus != FxStatus.unconverted)
          other,
    ]);
    await _change(
      id,
      AccountTableCompanion(
        lastReconciledOn: Value(day),
        lastReconciledBalanceMinor: Value(stated.minor),
        updatedAt: Value(change.at),
      ),
    );
    return gap;
  });

  /// Once a figure is kept in it: the balance of a statement, a count of cash,
  /// or a transaction. Deleted ones are included: an undo brings them back in
  /// the currency they had.
  Future<bool> isCurrencyFixed(String id) async {
    if ((await _row(id)).lastReconciledBalanceMinor != null) return true;
    final moved = _db.select(_db.transactionTable)
      ..where((row) => row.accountId.equals(id))
      ..limit(1);
    if ((await moved.get()).isNotEmpty) return true;
    final counted = _db.select(_db.cashCountTable)
      ..where((row) => row.accountId.equals(id))
      ..limit(1);
    return (await counted.get()).isNotEmpty;
  }

  /// Creates the account, or changes it when it has an identifier. The first
  /// account in a currency opens its pocket.
  Future<String> save(Account account, Change change) =>
      _db.transaction(() async {
        if (!account.currency.isAccountable) {
          throw ArgumentError.value(account.currency, 'currency');
        }
        _checkOpening(account.opening);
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
          ownerName: Value(account.owner),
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

  /// Gives the account the balance nobody had typed: what it held before the
  /// first thing recorded on it.
  Future<void> startFrom(String id, Money opening, Change change) =>
      _db.transaction(() async {
        _checkOpening(opening);
        final account = _of(await _row(id));
        final table = _db.transactionTable;
        final first = table.date.min();
        final query = _db.selectOnly(table)
          ..addColumns([first])
          ..where(table.accountId.equals(id) & table.deletedAt.isNull());
        final day = switch ((await query.getSingle()).read(first)) {
          final day? => Day.parse(day),
          null => account.openingDay,
        };
        await _change(
          id,
          AccountTableCompanion(
            openingBalanceMinor: Value(opening.minor),
            openingDate: Value(
              day < account.openingDay ? day : account.openingDay,
            ),
            isOpeningKnown: const Value(true),
            updatedAt: Value(change.at),
          ),
        );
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

  void _checkOpening(Money opening) {
    if (opening.minor.abs() > largestAmount) {
      throw ArgumentError.value(opening.minor, 'opening');
    }
  }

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

  /// What moved on each account between the day its opening balance is of and
  /// [day], as one total. An amount in another currency than its account, which
  /// `ENG-014` tells about, counts for nothing and marks the balance as not
  /// complete, as a purchase without a rate does.
  Future<Map<String, _Moved>> _movedUntil(Day day) async {
    final table = _db.transactionTable;
    final isOwn = table.currency.equalsExp(_accounts.currency);
    final sum = table.amountMinor.sum(filter: isOwn); // one currency: isOwn
    final estimated = table.id.count(
      filter: table.fxStatus.equalsValue(FxStatus.estimated) & isOwn,
    );
    final unconverted = table.id.count(
      filter: table.fxStatus.equalsValue(FxStatus.unconverted) | isOwn.not(),
    );
    final isSure = table.status.equalsValue(EntryStatus.reconciled);
    final isOwnSure = isSure & isOwn;
    final sure = table.amountMinor.sum(filter: isOwnSure); // one currency: own
    // All on the same side of the opening day, so any of them says which.
    final last = table.date.max();
    final isOlder =
        _accounts.isOpeningKnown &
        table.date.isSmallerThan(_accounts.openingDate);
    final query =
        _db.selectOnly(table).join([
            innerJoin(_accounts, _accounts.id.equalsExp(table.accountId)),
          ])
          ..addColumns([
            table.accountId, _accounts.currency, sum, estimated, unconverted,
            sure, last, //
          ])
          ..where(
            table.deletedAt.isNull() &
                table.date
                    .isSmallerOrEqualValue('$day')
                    .equalsExp(isOlder)
                    .not(),
          )
          ..groupBy([table.accountId]);
    return {
      for (final row in await query.get())
        row.read(table.accountId)!: (
          total: DayTotal(
            Day.parse(row.read(last)!),
            Money(
              row.read(sum) ?? 0,
              Currency.of(row.read(_accounts.currency)!),
            ),
          ),
          estimated: row.read(estimated)!,
          unconverted: row.read(unconverted)!,
          reconciled: DayTotal(
            Day.parse(row.read(last)!),
            Money(
              row.read(sure) ?? 0,
              Currency.of(row.read(_accounts.currency)!),
            ),
          ),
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
    owner: row.ownerName,
    isArchived: row.archivedAt != null,
  );
}

extension Openings on StoreDatabase {
  /// Whether [row] is older than the opening balance of its account, which then
  /// holds it already (`ENG-001` rule 1).
  Expression<bool> isOpenedWith($TransactionTableTable row) => existsQuery(
    select(accountTable)..where(
      (account) =>
          account.id.equalsExp(row.accountId) &
          account.isOpeningKnown &
          row.date.isSmallerThan(account.openingDate),
    ),
  );
}
