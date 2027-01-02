import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/covering.dart';
import 'package:store/src/repositories/moved.dart';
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
    this.limits,
    this.openingExpiresOn,
    this.monthlyUse,
    this.monthlyFee,
    this.saidUsedOn,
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

  /// How much it pays in a day, when it pays nothing (`LED-014`), and where its
  /// money works (`LED-015`). Null when it has none.
  final AccountLimits? limits;

  /// The last day on which what it started with can be used. It counts while
  /// the account has [limits].
  final Day? openingExpiresOn;

  /// What must happen once in each month for it to cost nothing, and what a
  /// month without it costs when the user knows it (`LED-018`).
  final MonthlyUse? monthlyUse;
  final Money? monthlyFee;

  /// The day the user said that it was done, without an entry. A form of the
  /// account does not write it: see [AccountRepository.sayUsed].
  final Day? saidUsedOn;

  /// Whether an account of that [type] can ask for it.
  static bool canAskUse(AccountType type) => switch (type) {
    .current || .card || .wallet => true,
    .cash || .savings || .loan => false,
  };

  /// What it is called wherever it is shown: the same bank may hold one for
  /// each of the family.
  String get title => owner == null ? name : '$name · $owner';

  Currency get currency => opening.currency;

  /// The day [opening] is of. Null while nobody gave it.
  Day? get since => isOpeningKnown ? openingDay : null;

  /// The last day of what arrives on it on [arrival], unless the user says
  /// otherwise.
  Day? lastDayOf(Day arrival) => limits?.expiry?.of(arrival);

  /// Whether nothing of it changed since it was [before].
  bool isStill(Account before) => _all == before._all;

  Object get _all => (
    (id, name, type, country, opening, openingDay, isOpeningKnown),
    (convertibility, isOnBudget, institution, owner, isArchived),
    (limits, openingExpiresOn, monthlyUse, monthlyFee),
  );

  /// Whether a purchase can be paid from it.
  bool get pays =>
      !isArchived &&
      convertibility != Convertibility.blocked &&
      switch (type) {
        .cash || .current || .card || .wallet => true,
        .savings || .loan => false,
      };

  /// Whether it can cover what [other] does not pay.
  bool covers(Account other) =>
      id != other.id &&
      currency.code == other.currency.code &&
      type != AccountType.loan &&
      convertibility != Convertibility.blocked &&
      !isArchived;
}

/// What limits an account on one day.
final class LimitsOnDay {
  const new({
    required this.account,
    required this.limits,
    required this.spent,
    required this.balance,
  });

  final Account account;

  /// Those of the account. They stop when the account that takes the rest can
  /// not do it any more.
  final AccountLimits limits;

  /// What its purchases of that day took from it.
  final Money spent;

  /// What it holds at the end of that day. Null when its opening balance is not
  /// known.
  final Money? balance;

  String? get restAccountId => limits.restAccountId;

  LimitShare shareOf(Money amount, Day day) =>
      limits.shareOf(amount, day: day, spent: spent, balance: balance);
}

/// What the user could still use of an account after its last day.
final class KeptOn {
  const new({
    required this.id,
    required this.expiredOn,
    required this.keptOn,
    required this.amount,
    required this.until,
  });

  final String id;
  final Day expiredOn;
  final Day keptOn;
  final Money amount;
  final Day until;
}

/// What an account that has limits still pays today.
final class LimitedToday {
  const new({
    required this.account,
    required this.balance,
    required this.left,
    required this.closed,
    required this.days,
    this.moves = const [],
    this.kept = const [],
    this.putOff = const {},
  });

  final Account account;
  final Money balance;

  /// Never more than it holds. Null when no most of the day limits it.
  final Money? left;

  /// Why it pays nothing at all today.
  final LimitReason? closed;

  /// What is left to use before a date (`ENG-034`).
  final LastDays days;

  /// What [days] was worked out from.
  final List<Moved> moves;

  /// What was kept after its day, the newest first.
  final List<KeptOn> kept;

  /// The day on which some of what has passed is asked about again.
  final Map<Day, Day> putOff;

  /// What has passed and is to be asked about [today].
  List<LeftUntil> askedOn(Day today) => [
    for (final one in days.passed)
      if ((putOff[one.on] ?? today) <= today) one,
  ];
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

  /// What [watch] gives, once.
  Future<List<Account>> all() async => (await _rows()).map(_of).toList();

  /// Null when there is no such account or it was deleted.
  Future<Account?> read(String id) async =>
      (await _rows()).where((row) => row.id == id).map(_of).firstOrNull;

  /// Every account with its balance at the end of [day] (`ENG-001`).
  Stream<List<AccountBalance>> watchBalances(Day day) => _db.watching({
    _accounts,
    _db.transactionTable,
    _db.cashCountTable,
  }, () => balancesOn(day));

  /// What limits the account [id] on [day], without the purchase [but] and what
  /// covers it. Null when nothing does.
  Future<LimitsOnDay?> limitsOn(String id, Day day, {String? but}) =>
      _db.transaction(() async {
        final account = await read(id);
        final limits = account?.limits;
        if (account == null || limits == null) return null;
        final own = await _ownOf(id, but);
        final balance = (await balancesOn(day))
            .firstWhere((one) => one.account.id == id)
            .balance;
        final isIn = but == null || !await _isAfter(account, but, day);
        return LimitsOnDay(
          account: account,
          limits: await _holding(account, limits),
          spent: await _spentOn(account, day, but: but),
          balance: !account.isOpeningKnown
              ? null
              : isIn
              ? balance - own
              : balance,
        );
      });

  /// What [limitsOn] gives, each time something of it changes.
  Stream<LimitsOnDay?> watchLimitsOn(String id, Day day, {String? but}) =>
      _db.watching({
        _accounts,
        _db.transactionTable,
        _db.cashCountTable,
      }, () => limitsOn(id, day, but: but));

  /// Every account with limits that is in use, and what it still pays on [day].
  Stream<List<LimitedToday>> watchLimited(Day day) => _db.watching({
    _accounts,
    _db.transactionTable,
    _db.cashCountTable,
    _db.keptAmountTable,
    _db.snoozeTable,
  }, () => limitedOn(day));

  /// What [watchLimited] gives, once.
  Future<List<LimitedToday>> limitedOn(Day day) => _db.transaction(() async {
    final kept = await _keptBy();
    final putOff = await _putOffBy();
    return [
      for (final AccountBalance(:account, :balance) in await balancesOn(day))
        if (account.limits case final limits? when !account.isArchived)
          _limited(
            account,
            balance,
            limits,
            day,
            await _spentOn(account, day),
            moves: await _moves(account, day),
            kept: kept[account.id] ?? const [],
            putOff: putOff[account.id] ?? const {},
          ),
    ];
  });

  /// The accounts that can pay on [day] instead of the account [id], itself
  /// among them when it can: of the same currency and the same person. Each is
  /// as it stands without the entry [but] and what covers it (`ENG-040`).
  Future<
    List<
      ({
        Account account,
        Money? balance,
        AccountLimits? limits,
        Money spent,
        List<({Day until, Money left})> untils,
      })
    >
  >
  payingOn(String id, Day day, {String? but}) => _db.transaction(() async {
    final like = await read(id);
    if (like == null) return const [];
    final kept = await _keptBy();
    return [
      for (final AccountBalance(:account, balance: after) in await balancesOn(
        day,
      ))
        if (account.pays &&
            account.currency.code == like.currency.code &&
            account.owner == like.owner)
          if (but == null || await _isAfter(account, but, day)
                  ? after
                  : after - await _ownOf(account.id!, but)
              case final balance)
            if (await _spentOn(account, day, but: but) case final spent)
              (
                account: account,
                balance: account.isOpeningKnown ? balance : null,
                limits: account.limits == null
                    ? null
                    : await _holding(account, account.limits!),
                spent: spent,
                untils: [
                  if (account.limits case final limits?)
                    for (final one in _limited(
                      account,
                      balance,
                      limits,
                      day,
                      spent,
                      moves: await _moves(account, day, but: but),
                      kept: kept[account.id] ?? const [],
                      putOff: const {},
                    ).days.open)
                      (until: one.on, left: one.left),
                ],
              ),
    ];
  });

  /// The user says that what the account [id] asks for was done in the month of
  /// [on], without an entry of it. Null takes that back.
  Future<void> sayUsed(String id, Day? on, Change change) => _change(
    id,
    AccountTableCompanion(
      monthlyUseSaidOn: Value(on),
      updatedAt: Value(change.at),
    ),
  );

  /// What was kept on each account, the newest first.
  Future<Map<String, List<KeptOn>>> _keptBy() async {
    final table = _db.keptAmountTable;
    final query =
        _db.select(table).join([
            innerJoin(_accounts, _accounts.id.equalsExp(table.accountId)),
          ])
          ..addColumns([_accounts.currency])
          ..where(table.deletedAt.isNull())
          ..orderBy([
            OrderingTerm.desc(table.keptOn),
            OrderingTerm.desc(table.createdAt),
            OrderingTerm.desc(table.id),
          ]);
    final found = <String, List<KeptOn>>{};
    for (final joined in await query.get()) {
      final row = joined.readTable(table);
      (found[row.accountId] ??= []).add(
        KeptOn(
          id: row.id,
          expiredOn: row.expiredOn,
          keptOn: row.keptOn,
          amount: Money(
            row.amountMinor,
            Currency.of(joined.read(_accounts.currency)!),
          ),
          until: row.untilOn,
        ),
      );
    }
    return found;
  }

  /// "Ask me later", of what has passed on each account.
  Future<Map<String, Map<Day, Day>>> _putOffBy() async {
    final table = _db.snoozeTable;
    final query = _db.select(table)
      ..where(
        (row) => row.targetType.equals('last_day') & row.deletedAt.isNull(),
      );
    final found = <String, Map<Day, Day>>{};
    for (final SnoozeRow(:targetId, :untilOn) in await query.get()) {
      final [account, day] = targetId.split('/');
      (found[account] ??= {})[Day.parse(day)] = untilOn;
    }
    return found;
  }

  /// All that arrived on [account] and left it until [day], but the entry [but]
  /// and what covers it.
  Future<List<Moved>> _moves(Account account, Day day, {String? but}) async {
    final Account(:currency, :since) = account;
    final rows = await _db
        .customSelect(
          // Of a purchase that another one covers in part, its own part.
          'SELECT t.date, t.expires_on, ' // one currency: its account's
          't.amount_minor < 0 AS is_out, '
          'sum(t.amount_minor + ' // one currency: that of the account
          '$coveredOf) AS amount '
          'FROM "transaction" t WHERE t.account_id = ? AND t.currency = ? '
          'AND t.deleted_at IS NULL AND t.date >= ? AND t.date <= ? '
          'AND (t.rest_of_id IS NULL OR t.amount_minor < 0) '
          'AND ifnull(t.rest_of_id, t.id) IS NOT ? '
          'GROUP BY t.date, t.expires_on, is_out ORDER BY min(t.created_at)',
          variables: [
            Variable(account.id),
            Variable(currency.code),
            Variable('${since ?? ''}'),
            Variable('$day'),
            Variable(but),
          ],
        )
        .get();
    return [
      if (since != null && since <= day)
        (
          day: since,
          amount: account.opening,
          expiresOn: account.openingExpiresOn,
        ),
      for (final row in rows)
        (
          day: Day.parse(row.read<String>('date')),
          amount: Money(row.read<int>('amount'), currency),
          expiresOn: switch (row.read<String?>('expires_on')) {
            final until? => Day.parse(until),
            null => null,
          },
        ),
    ];
  }

  static LimitedToday _limited(
    Account account,
    Money balance,
    AccountLimits limits,
    Day day,
    Money spent, {
    required List<Moved> moves,
    required List<KeptOn> kept,
    required Map<Day, Day> putOff,
  }) {
    final left = limits.leftOn(day, spent: spent);
    final held = balance.isNegative ? Money.zero(balance.currency) : balance;
    return LimitedToday(
      account: account,
      balance: balance,
      left: left != null && account.isOpeningKnown && held < left ? held : left,
      closed: limits.closedOn(day),
      days: LastDays.of(
        moves,
        balance: balance,
        today: day,
        kept: [
          // As they were said: what was kept twice needs the first.
          for (final KeptOn(:expiredOn, :keptOn, :amount, :until)
              in kept.reversed)
            if (keptOn <= day)
              (day: keptOn, expiredOn: expiredOn, amount: amount, until: until),
        ],
      ),
      moves: moves,
      kept: kept,
      putOff: putOff,
    );
  }

  /// The [limits], which stop when nothing takes the rest any more.
  Future<AccountLimits> _holding(Account account, AccountLimits limits) async {
    final rest = limits.restAccountId;
    if (rest == null || ((await read(rest))?.covers(account) ?? false)) {
      return limits;
    }
    return AccountLimits(
      beyond: .stop,
      dayMostMinor: limits.dayMostMinor,
      closedWeekdays: limits.closedWeekdays,
      holidaysOf: limits.holidaysOf,
      onlyAt: limits.onlyAt,
      expiry: limits.expiry,
    );
  }

  /// What the purchases of [day] took from [account], above zero.
  Future<Money> _spentOn(Account account, Day day, {String? but}) async {
    final row = await _db
        .customSelect(
          'SELECT ifnull(sum(t.amount_minor + ' // one currency: its account
          '$coveredOf), 0) AS spent '
          'FROM "transaction" t WHERE t.account_id = ? AND t.date = ? '
          'AND t.currency = ? AND t.fee_of_id IS NULL AND t.id IS NOT ? '
          // What takes off money past its day bought nothing.
          'AND t.expires_on IS NULL '
          'AND ${isOutgoing('t')}',
          variables: [
            Variable(account.id),
            Variable('$day'),
            Variable(account.currency.code),
            Variable(but),
          ],
        )
        .getSingle();
    return -Money(row.read<int>('spent'), account.currency);
  }

  /// What the entry [but] moves on the account [id], with what covers it.
  Future<Money> _ownOf(String id, String? but) async {
    final currency = Currency.of((await _row(id)).currency);
    if (but == null) return Money.zero(currency);
    final row = await _db
        .customSelect(
          'SELECT ifnull(sum(amount_minor), 0) AS own ' // one currency: below
          'FROM "transaction" WHERE (id = ?1 OR rest_of_id = ?1) '
          'AND account_id = ?2 AND currency = ?3 AND deleted_at IS NULL',
          variables: [Variable(but), Variable(id), Variable(currency.code)],
        )
        .getSingle();
    return Money(row.read<int>('own'), currency);
  }

  /// Whether the balance of [day] does not hold the entry [but].
  Future<bool> _isAfter(Account account, String but, Day day) async {
    final row = await (_db.select(
      _db.transactionTable,
    )..where((row) => row.id.equals(but))).getSingleOrNull();
    if (row == null) return true;
    return balanceOn(
      day,
      opening: Money.zero(account.currency),
      since: account.since,
      movements: [DayTotal(row.date, Money(1, account.currency))],
    ).isZero;
  }

  /// What [watchBalances] gives, once.
  Future<List<AccountBalance>> balancesOn(Day day) async {
    final moved = await _movedUntil(day);
    final counts = await _lastCounts(day.addDays(1));
    return [
      for (final row in await _rows())
        _balance(_of(row), day, moved[row.id], _statement(row), counts[row.id]),
    ];
  }

  /// The newest count of each cash account that has one, up to [until]: one of
  /// a later day was made while the clock was ahead. The newest is the one
  /// written last: a journey west brings the day before back.
  Future<Map<String, CashCountRow>> _lastCounts(Day until) async {
    final query = _db.select(_db.cashCountTable)
      ..where(
        (row) =>
            row.deletedAt.isNull() &
            row.countedOn.isSmallerOrEqualValue('$until'),
      )
      ..orderBy([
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
    // One of a day to come was written while the clock was ahead: no bank says
    // it, and another one takes its place.
    final isLastAhead = switch (row.lastReconciledOn) {
      final last? => last > change.today,
      null => false,
    };
    final last = isLastAhead
        ? account.since
        : row.lastReconciledOn ?? account.since;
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
            !without.contains(other.id) && !without.contains(other.restOfId))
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
    if (isLastAhead) {
      // What only that one confirmed is for a statement to come.
      final early = _db.update(table)
        ..where(
          (other) =>
              other.accountId.equals(id) &
              other.status.equalsValue(EntryStatus.reconciled) &
              other.date.isBiggerThanValue('$day'),
        );
      await early.write(
        TransactionTableCompanion(
          status: const Value(EntryStatus.cleared),
          updatedAt: Value(change.at),
        ),
      );
    }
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
  /// a transaction, or what was kept after its last day. Deleted ones are
  /// included: an undo brings them back in the currency they had.
  Future<bool> isCurrencyFixed(String id) async {
    if ((await _row(id)).lastReconciledBalanceMinor != null) return true;
    final moved = _db.select(_db.transactionTable)
      ..where((row) => row.accountId.equals(id))
      ..limit(1);
    if ((await moved.get()).isNotEmpty) return true;
    final kept = _db.select(_db.keptAmountTable)
      ..where((row) => row.accountId.equals(id))
      ..limit(1);
    if ((await kept.get()).isNotEmpty) return true;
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
        await _checkLimits(account);
        final use = Account.canAskUse(account.type) ? account.monthlyUse : null;
        final fee = use == null ? null : account.monthlyFee;
        if (fee != null &&
            (fee.minor <= 0 ||
                fee.minor > largestAmount ||
                fee.currency.code != account.currency.code)) {
          throw ArgumentError.value(fee, 'monthlyFee');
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
          ownerName: Value(account.owner),
          dayMostMinor: Value(account.limits?.dayMostMinor),
          closedWeekdays: Value(
            (account.limits?.closedWeekdays ?? const {}).fold(
              0,
              (all, day) => all | 1 << day - 1,
            ),
          ),
          holidaysOf: Value(account.limits?.holidaysOf),
          beyond: Value(account.limits?.beyond),
          restAccountId: Value(account.limits?.restAccountId),
          onlyAt: Value(account.limits?.onlyAt?.trim()),
          openingExpiresOn: Value(account.openingExpiresOn),
          monthlyUse: Value(use),
          monthlyFeeMinor: Value(fee?.minor),
          monthlyUseSaidOn: use == null
              ? const Value(null)
              : const Value.absent(),
          expiryUnit: Value(switch (account.limits?.expiry) {
            ExpiresEachYear() => _date,
            ExpiresAfter(:final unit) => unit.name,
            null => null,
          }),
          expiryCount: Value(switch (account.limits?.expiry) {
            ExpiresEachYear(:final yearsAfter) => yearsAfter,
            ExpiresAfter(:final count) => count,
            null => null,
          }),
          expiryOn: Value(switch (account.limits?.expiry) {
            ExpiresEachYear(:final month, :final day) =>
              '${'$month'.padLeft(2, '0')}-${'$day'.padLeft(2, '0')}',
            _ => null,
          }),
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
        final from = day < account.openingDay ? day : account.openingDay;
        await _change(
          id,
          AccountTableCompanion(
            openingBalanceMinor: Value(opening.minor),
            openingDate: Value(from),
            // What is owed has no last day.
            openingExpiresOn: Value(
              opening.minor > 0
                  ? account.openingExpiresOn ?? account.lastDayOf(from)
                  : null,
            ),
            isOpeningKnown: const Value(true),
            updatedAt: Value(change.at),
          ),
        );
      });

  /// The account holds [by] more, today and since its first day: what it began
  /// with was something else. One whose beginning was not known starts from the
  /// first thing recorded on it.
  Future<void> moveStart(String id, Money by, Change change) =>
      _db.transaction(() async {
        final account = _of(await _row(id));
        final opening = account.opening + by;
        if (!account.isOpeningKnown) await startFrom(id, opening, change);
        _checkOpening(opening);
        final day = _of(await _row(id)).openingDay;
        final from = day > change.today ? change.today : day;
        await _change(
          id,
          AccountTableCompanion(
            openingBalanceMinor: Value(opening.minor),
            openingDate: Value(from),
            openingExpiresOn: Value(
              opening.minor > 0
                  ? account.openingExpiresOn ?? account.lastDayOf(from)
                  : null,
            ),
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

  Future<void> _checkLimits(Account account) async {
    final limits = account.limits;
    if (limits == null) return;
    final rest = limits.restAccountId;
    final place = limits.onlyAt?.trim();
    // One that stopped to be of use is kept: the limits stop instead.
    final isKept =
        account.id != null && (await _row(account.id!)).restAccountId == rest;
    final isRight =
        (limits.dayMostMinor ?? 1) > 0 &&
        (limits.dayMostMinor ?? 0) <= largestAmount &&
        limits.closedWeekdays.every((day) => day >= 1 && day <= 7) &&
        (limits.holidaysOf == null ||
            holidayCountries.contains(limits.holidaysOf)) &&
        (limits.dayMostMinor != null ||
            limits.closedWeekdays.isNotEmpty ||
            limits.holidaysOf != null ||
            limits.onlyAt != null ||
            limits.expiry != null) &&
        _isRule(limits.expiry) &&
        (place == null || place.isNotEmpty) &&
        (limits.beyond == BeyondLimit.rest) == (rest != null) &&
        (rest == null ||
            isKept ||
            ((await read(rest))?.covers(account) ?? false));
    if (!isRight) throw ArgumentError.value(limits, 'limits');
  }

  /// What a day of the year is called in the column of the unit.
  static const _date = 'date';

  static bool _isRule(ExpiryRule? rule) => switch (rule) {
    ExpiresEachYear(:final month, :final day, :final yearsAfter) =>
      month >= 1 &&
          month <= 12 &&
          day >= 1 &&
          day <= 31 &&
          yearsAfter >= 0 &&
          yearsAfter <= 20,
    ExpiresAfter(:final count, :final unit) =>
      count > 0 &&
          count <=
              switch (unit) {
                .day => 20 * 366,
                .month => 20 * 12,
                .year => 20,
              },
    null => true,
  };

  static ExpiryRule? _ruleOf(AccountRow row) => switch ((
    row.expiryUnit,
    row.expiryCount,
    row.expiryOn?.split('-').map(int.parse).toList(),
  )) {
    (_date, final after?, [final month, final day]) => ExpiresEachYear(
      month: month,
      day: day,
      yearsAfter: after,
    ),
    (final unit?, final count?, null) => ExpiresAfter(
      count,
      ExpiryUnit.values.byName(unit),
    ),
    _ => null,
  };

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
    limits: switch (row.beyond) {
      null => null,
      final beyond => AccountLimits(
        beyond: beyond,
        dayMostMinor: row.dayMostMinor,
        closedWeekdays: {
          for (var day = 1; day <= 7; day++)
            if (row.closedWeekdays & 1 << day - 1 != 0) day,
        },
        holidaysOf: row.holidaysOf,
        restAccountId: row.restAccountId,
        onlyAt: row.onlyAt,
        expiry: _ruleOf(row),
      ),
    },
    openingExpiresOn: row.openingExpiresOn,
    monthlyUse: row.monthlyUse,
    monthlyFee: switch (row.monthlyFeeMinor) {
      final fee? => Money(fee, Currency.of(row.currency)),
      null => null,
    },
    saidUsedOn: row.monthlyUseSaidOn,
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
