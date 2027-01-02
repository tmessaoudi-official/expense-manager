import 'package:drift/drift.dart';
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/entry_repository.dart';

/// What the user said of money that had passed cannot be kept so any more: it
/// was used, or answered, in the meantime.
final class PassedChanged implements Exception {
  const new();

  @override
  String toString() => 'PassedChanged';
}

/// What an answer wrote, for its undo.
final class PassedUndo {
  const new _({
    this.keptId,
    this.entryId,
    this.namedId,
    this.wasUntil,
    this.isKeptGone = false,
  });

  /// The decision that was made, changed or taken back.
  final String? keptId;

  /// The expense that takes the rest off.
  final String? entryId;

  /// The entry that was said to have taken it off already.
  final String? namedId;

  /// The day [keptId] had before it was changed.
  final Day? wasUntil;
  final bool isKeptGone;
}

/// What a rule would date of what is on an account (`LED-015` acceptance 8).
final class ToDate {
  const new _({
    required this.undated,
    required this.redated,
    required this.passed,
    required this._dates,
    required this._opening,
  });

  /// What is left without a day, and with one of the rule of before.
  final Money undated;
  final Money redated;

  /// How much of both would have passed already.
  final Money passed;

  /// The new day of what arrived on a day and had another one, or none.
  final Map<({Day day, Day? until}), Day> _dates;
  final Day? _opening;

  bool get isNothing => undated.isZero && redated.isZero;
}

/// What each amount had before a rule dated it, by its row.
final class DatedUndo {
  const new _(this._before, this._after, {required this._opening});

  final Map<String, Day?> _before;
  final Map<String, Day> _after;
  final ({Day? before, Day after})? _opening;
}

/// What became of money that has passed its last day, and the days that the
/// rule of an account gives (`LED-015`).
final class ExpiryRepository {
  const new(this._db);

  final StoreDatabase _db;

  $KeptAmountTableTable get _kept => _db.keptAmountTable;
  $TransactionTableTable get _rows => _db.transactionTable;

  /// The user could still use [kept] of what had passed on [expiredOn], until a
  /// new day, and the rest is gone: one expense takes it off. Without [kept] it
  /// is all of it.
  Future<PassedUndo> answer(
    String accountId,
    Day expiredOn, {
    required String note,
    required Change change,
    Money? kept,
    Day? until,
  }) => _db.transaction(() async {
    final of = await _limited(accountId, change.today);
    final left = _passedOn(of, expiredOn);
    final keeps = kept ?? left;
    if (keeps.isNegative || (until == null) != keeps.isZero) {
      throw ArgumentError.value(kept, 'kept', 'needs its day');
    }
    if (until != null && until < change.today) {
      throw ArgumentError.value(until, 'until', 'has passed');
    }
    if (keeps > left) throw const PassedChanged();
    String? keptId;
    if (until != null) {
      keptId = change.newId();
      await _db
          .into(_kept)
          .insert(
            KeptAmountRow(
              id: keptId,
              householdId: await _db.household(),
              createdAt: change.at,
              updatedAt: change.at,
              accountId: accountId,
              expiredOn: expiredOn,
              keptOn: change.today,
              amountMinor: keeps.minor,
              untilOn: until,
            ),
          );
    }
    final gone = keeps - left;
    if (gone.isZero) return PassedUndo._(keptId: keptId);
    final [entryId] = await EntryRepository(_db).save([
      Payment(
        accountId: accountId,
        day: await _goneOn(of.account, expiredOn, change.today),
        amount: gone,
        splits: [Split(amount: gone)],
        expiresOn: expiredOn,
        note: note,
      ),
    ], change);
    return PassedUndo._(keptId: keptId, entryId: entryId);
  });

  /// The day after, as a bank would book it, or the first one that no statement
  /// and no count has confirmed.
  Future<Day> _goneOn(Account account, Day expiredOn, Day today) async {
    final AccountBalance(:statement, :count) = (await AccountRepository(
      _db,
    ).balancesOn(today)).singleWhere((one) => one.account.id == account.id);
    var day = expiredOn.addDays(1);
    for (final sure in [
      ?account.since,
      ?statement?.day.addDays(1),
      ?count?.day.addDays(1),
    ]) {
      if (sure > day) day = sure;
    }
    return day > today ? today : day;
  }

  /// The entry that may have taken it off already, a line of a bank file say:
  /// it left after [expiredOn], and is all that would have been left without
  /// it. What had not passed was taken first, so less may be left now.
  Future<Payment?> takenOffBy(String accountId, Day expiredOn, Day today) =>
      _db.transaction(() async {
        final of = await _limited(accountId, today);
        final left = _passedOn(of, expiredOn);
        final rows =
            await (_db.select(_rows)
                  ..where(
                    (row) =>
                        row.accountId.equals(accountId) &
                        row.currency.equals(left.currency.code) &
                        row.amountMinor.isSmallerOrEqualValue(-left.minor) &
                        row.date.isBiggerThanValue('$expiredOn') &
                        row.date.isSmallerOrEqualValue('$today') &
                        row.deletedAt.isNull() &
                        row.expiresOn.isNull() &
                        row.transferPeerId.isNull() &
                        row.restOfId.isNull() &
                        row.feeOfId.isNull(),
                  )
                  ..orderBy([(row) => OrderingTerm(expression: row.date)]))
                .get();
        for (final TransactionRow(:id, :date, :amountMinor) in rows) {
          final gone = Money(amountMinor, left.currency);
          final without = _daysOf(
            of,
            today,
            moves: [
              for (final one in of.moves)
                // All that left on one day is one move.
                if (one.day == date &&
                    one.amount.isNegative &&
                    one.expiresOn == null)
                  (day: date, amount: one.amount - gone, expiresOn: null)
                else
                  one,
            ],
            balance: of.balance - gone,
          );
          if (!without.passed.any(
            (one) => one.on == expiredOn && one.left == -gone,
          )) {
            continue;
          }
          final entry = await EntryRepository(_db).read(id);
          // Bought with another account too, or abroad: it is a purchase. One
          // that was lent is no less.
          if (entry is Payment &&
              !entry.isAside &&
              entry.cover == null &&
              entry.foreign == null) {
            return entry;
          }
        }
        return null;
      });

  /// What would be left if [moves] were what moved on the account.
  static LastDays _daysOf(
    LimitedToday of,
    Day today, {
    required List<Moved> moves,
    Money? balance,
  }) => .of(
    moves,
    balance: balance ?? of.balance,
    today: today,
    kept: [
      // As they were said: what was kept twice needs the first.
      for (final KeptOn(:expiredOn, :keptOn, :amount, :until)
          in of.kept.reversed)
        (day: keptOn, expiredOn: expiredOn, amount: amount, until: until),
    ],
  );

  /// It is what [takenOffBy] found. Its amount does not change, so what a
  /// statement confirmed stays.
  Future<PassedUndo> nameTakenOff(
    String entryId,
    Day expiredOn,
    Change change,
  ) => _db.transaction(() async {
    await _name(entryId, was: null, becomes: expiredOn, change: change);
    return PassedUndo._(namedId: entryId, wasUntil: expiredOn);
  });

  Future<void> _name(
    String entryId, {
    required Day? was,
    required Day? becomes,
    required Change change,
  }) async {
    final query = _db.update(_rows)
      ..where(
        (row) =>
            row.id.equals(entryId) &
            row.deletedAt.isNull() &
            row.expiresOn.equalsNullable(was == null ? null : '$was'),
      );
    final written = await query.write(
      TransactionTableCompanion(
        expiresOn: Value(becomes),
        updatedAt: Value(change.at),
      ),
    );
    if (written != 1) throw const PassedChanged();
  }

  /// Another last day for what was kept.
  Future<PassedUndo> changeKept(String id, Day until, Change change) =>
      _db.transaction(() async {
        final before = await _keptRow(id);
        if (until < before.keptOn) {
          throw ArgumentError.value(until, 'until', 'before it was kept');
        }
        await _writeKept(
          id,
          KeptAmountTableCompanion(
            untilOn: Value(until),
            updatedAt: Value(change.at),
          ),
        );
        return PassedUndo._(keptId: id, wasUntil: before.untilOn);
      });

  /// It was not kept: what is left of it has passed as before.
  Future<PassedUndo> forgetKept(String id, Change change) =>
      _db.transaction(() async {
        await _keptRow(id);
        await _writeKept(
          id,
          KeptAmountTableCompanion(
            deletedAt: Value(change.at),
            updatedAt: Value(change.at),
          ),
        );
        return PassedUndo._(keptId: id, isKeptGone: true);
      });

  Future<KeptAmountRow> _keptRow(String id) async {
    final row =
        await (_db.select(_kept)
              ..where((row) => row.id.equals(id) & row.deletedAt.isNull()))
            .getSingleOrNull();
    return row ?? (throw const PassedChanged());
  }

  Future<void> _writeKept(String id, KeptAmountTableCompanion values) =>
      (_db.update(_kept)..where((row) => row.id.equals(id))).write(values);

  /// Takes one answer back, all of it or nothing.
  Future<void> undo(PassedUndo undo, Change change) =>
      _db.transaction(() async {
        final PassedUndo(:keptId, :entryId, :namedId, :wasUntil, :isKeptGone) =
            undo;
        if (namedId != null) {
          await _name(namedId, was: wasUntil, becomes: null, change: change);
        } else if (keptId != null) {
          await _writeKept(
            keptId,
            KeptAmountTableCompanion(
              deletedAt: wasUntil != null
                  ? const Value.absent()
                  : Value(isKeptGone ? null : change.at),
              untilOn: Value.absentIfNull(wasUntil),
              updatedAt: Value(change.at),
            ),
          );
        }
        if (entryId != null) await EntryRepository(_db).delete(entryId, change);
      });

  /// The expense that [answer] wrote, when it can give back [tooMuch] of what
  /// it took off: no bank said its amount.
  Future<Payment?> _written(String accountId, TooMuch tooMuch) async {
    final rows =
        await (_db.select(_rows)
              ..where(
                (row) =>
                    row.accountId.equals(accountId) &
                    row.expiresOn.equals('${tooMuch.on}') &
                    row.amountMinor.isSmallerOrEqualValue(
                      -tooMuch.amount.minor,
                    ) &
                    row.source.equalsValue(EntrySource.manual) &
                    row.importBatchId.isNull() &
                    row.status.equalsValue(EntryStatus.reconciled).not() &
                    row.deletedAt.isNull() &
                    row.transferPeerId.isNull() &
                    row.restOfId.isNull() &
                    row.feeOfId.isNull(),
              )
              ..orderBy([(row) => OrderingTerm.desc(row.createdAt)]))
            .get();
    for (final row in rows) {
      final entry = await EntryRepository(_db).read(row.id);
      if (entry is Payment && entry.isPlain) return entry;
    }
    return null;
  }

  /// What was taken off beyond what was left, and that [giveBack] can correct.
  Future<List<TooMuch>> tooMuchOn(String accountId, Day today) =>
      _db.transaction(() async {
        final of = await _limited(accountId, today);
        return [
          for (final one in of.days.tooMuch)
            if (await _written(accountId, one) != null) one,
        ];
      });

  /// The expense that took off too much takes that much less. Gives it as it
  /// was, for the undo: saving it again, or bringing it back.
  Future<Payment> giveBack(String accountId, TooMuch tooMuch, Change change) =>
      _db.transaction(() async {
        final of = await _limited(accountId, change.today);
        final entry = of.days.tooMuch.contains(tooMuch)
            ? await _written(accountId, tooMuch)
            : null;
        if (entry == null) throw const PassedChanged();
        final entries = EntryRepository(_db);
        final amount = entry.amount + tooMuch.amount;
        if (amount.isZero) {
          await entries.delete(entry.id!, change);
        } else {
          await entries.save([entry.of(amount)], change);
        }
        return entry;
      });

  /// Undoes [giveBack].
  Future<void> takeBack(Payment was, Change change) =>
      _db.transaction(() async {
        final entries = EntryRepository(_db);
        await entries.bringBack(was.id!, change);
        await entries.save([was], change);
      });

  /// What the rule of the account would date: all that is left without a day,
  /// or with one that the rule [before] gave and that has not passed.
  Future<ToDate> toDate(
    String accountId, {
    required Day today,
    ExpiryRule? before,
  }) => _db.transaction(() async {
    final of = await _limited(accountId, today);
    final LimitedToday(:account, :days, :moves) = of;
    final nothing = Money.zero(account.currency);
    final rule = account.limits!.expiry;
    var (undated, redated) = (nothing, nothing);
    final dates = <({Day day, Day? until}), Day>{};
    for (final (:day, :until, :left) in days.arrived) {
      if (rule == null || left.isZero) continue;
      final isOld = until != null && until >= today && until == before?.of(day);
      final becomes = rule.of(day);
      if (until != null && !isOld || becomes == until) continue;
      dates[(day: day, until: until)] = becomes;
      if (until == null) {
        undated += left;
      } else {
        redated += left;
      }
    }
    Money passedOf(LastDays days) =>
        [for (final (on: _, :left, keptBefore: _) in days.passed) left]
            .fold(nothing, (all, one) => all + one);
    final then = _daysOf(
      of,
      today,
      moves: [
        for (final (:day, :amount, :expiresOn) in moves)
          (
            day: day,
            amount: amount,
            expiresOn: amount.isNegative
                ? expiresOn
                : dates[(day: day, until: expiresOn)] ?? expiresOn,
          ),
      ],
    );
    final more = passedOf(then) - passedOf(days);
    final since = account.since;
    return ToDate._(
      undated: undated,
      redated: redated,
      passed: more.isNegative ? nothing : more,
      dates: dates,
      opening: since == null || account.opening.minor <= 0
          ? null
          : dates[(day: since, until: account.openingExpiresOn)],
    );
  });

  /// Gives each of [what] its day.
  Future<DatedUndo> date(String accountId, ToDate what, Change change) =>
      _db.transaction(() async {
        final (before, after) = (<String, Day?>{}, <String, Day>{});
        for (final MapEntry(key: (:day, :until), value: becomes)
            in what._dates.entries) {
          final query = _db.select(_rows)
            ..where(
              (row) =>
                  row.accountId.equals(accountId) &
                  row.date.equals('$day') &
                  row.amountMinor.isBiggerThanValue(0) &
                  row.restOfId.isNull() &
                  row.deletedAt.isNull() &
                  row.expiresOn.equalsNullable(until == null ? null : '$until'),
            );
          for (final row in await query.get()) {
            before[row.id] = until;
            after[row.id] = becomes;
          }
        }
        for (final MapEntry(key: id, value: day) in after.entries) {
          await _dateRow(id, day, change);
        }
        final account = (await AccountRepository(_db).read(accountId))!;
        final opening = what._opening;
        if (opening != null) await _dateOpening(accountId, opening, change);
        return DatedUndo._(
          before,
          after,
          opening: opening == null
              ? null
              : (before: account.openingExpiresOn, after: opening),
        );
      });

  /// Puts back the days of before, but of what was changed since.
  Future<void> undate(String accountId, DatedUndo undo, Change change) =>
      _db.transaction(() async {
        for (final MapEntry(key: id, value: day) in undo._before.entries) {
          await _dateRow(id, day, change, was: undo._after[id]);
        }
        final account = await AccountRepository(_db).read(accountId);
        if (undo._opening case (:final before, :final after)
            when account?.openingExpiresOn == after) {
          await _dateOpening(accountId, before, change);
        }
      });

  Future<void> _dateRow(String id, Day? day, Change change, {Day? was}) =>
      (_db.update(_rows)..where(
            (row) =>
                row.id.equals(id) &
                (was == null
                    ? const Constant(true)
                    : row.expiresOn.equals('$was')),
          ))
          .write(
            TransactionTableCompanion(
              expiresOn: Value(day),
              updatedAt: Value(change.at),
            ),
          );

  Future<void> _dateOpening(String accountId, Day? day, Change change) =>
      (_db.update(
        _db.accountTable,
      )..where((row) => row.id.equals(accountId))).write(
        AccountTableCompanion(
          openingExpiresOn: Value(day),
          updatedAt: Value(change.at),
        ),
      );

  Future<LimitedToday> _limited(String accountId, Day today) async =>
      (await AccountRepository(_db).limitedOn(today)).singleWhere(
        (one) => one.account.id == accountId,
        orElse: () => throw const PassedChanged(),
      );

  static Money _passedOn(LimitedToday of, Day day) =>
      [
        for (final (:on, :left, keptBefore: _) in of.days.passed)
          if (on == day) left,
      ].firstOrNull ??
      (throw const PassedChanged());
}

extension on Payment {
  /// It is of one amount, and nothing else goes with it.
  bool get isPlain =>
      foreign == null &&
      fees.isEmpty &&
      cover == null &&
      splits.length == 1 &&
      feeOfId == null;
}
