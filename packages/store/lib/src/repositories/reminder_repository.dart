import 'package:drift/drift.dart';
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/budget_repository.dart';
import 'package:store/src/repositories/card_use_repository.dart';
import 'package:store/src/repositories/category_repository.dart';
import 'package:store/src/repositories/check_repository.dart';
import 'package:store/src/repositories/foresight_repository.dart';
import 'package:store/src/repositories/running_limits.dart';
import 'package:store/src/repositories/series_repository.dart';
import 'package:store/src/repositories/setting_repository.dart';
import 'package:store/src/repositories/zakat_repository.dart';

/// The hours of the wall, where the phone is now.
class WallClock {
  const new();

  DateTime at(Moment moment) {
    final (day: Day(:year, :month, :day), :minute) = moment;
    return DateTime(year, month, day, minute ~/ 60, minute % 60);
  }

  Moment of(DateTime at) {
    final DateTime(:year, :month, :day, :hour, :minute) = at.toLocal();
    return (day: Day(year, month, day), minute: hour * 60 + minute);
  }
}

/// What the user chose for all reminders.
typedef ReminderChoices = ({ReminderRules rules, bool showsAmounts});

/// What a reminder speaks of.
sealed class ReminderSubject {
  const new();
}

/// What comes back: a bill, a subscription, a transfer or an income.
final class AboutSeries extends ReminderSubject {
  const new(this.of);

  final Followed of;
}

/// A limit that will not last until its period ends.
final class AboutLimit extends ReminderSubject {
  const new(this.line, this.category);

  final BudgetLine line;
  final Category category;
}

/// A pocket that is expected to run short.
final class AboutShortfall extends ReminderSubject {
  const new(this.currency);

  final Currency currency;
}

/// Money of an account that can not be used after a date (`LED-015`).
final class AboutLastDay extends ReminderSubject {
  const new(this.of);

  final LimitedToday of;

  /// What is left to use until [day], or was when it passed.
  Money? leftUntil(Day day) => [
    for (final (:on, :left, keptBefore: _) in [
      ...of.days.open,
      ...of.days.passed,
    ])
      if (on == day) left,
  ].firstOrNull;
}

/// The lunar year of what is saved is complete (`ZAK-001`).
final class AboutLunarYear extends ReminderSubject {
  const new();
}

/// An account whose card was not used yet in a month (`LED-018`).
final class AboutCardUse extends ReminderSubject {
  const new(this.of, {required this._today});

  final UsedCard of;
  final Day _today;

  /// Whether a payment of the month that ends on [last] may have been by card:
  /// nobody said it.
  bool isUnsure(Day last) =>
      of.unknown.isNotEmpty && Month.of(last) == Month.of(_today);
}

/// The accounts that are to be checked this month (`LED-022`).
final class AboutAccountsToCheck extends ReminderSubject {
  const new();
}

/// One that the phone is to show, with what it speaks of.
final class HandedReminder {
  const new({
    required this.id,
    required this.number,
    required this.kind,
    required this.about,
    required this.at,
    required this.of,
  });

  /// Of its row. The phone gives it back when the user comes by it.
  final String id;

  /// What the phone knows it by.
  final int number;
  final ReminderKind kind;
  final Day about;
  final DateTime at;
  final ReminderSubject of;
}

/// One that is to come, whether the phone was given it yet or not.
typedef ComingReminder = ({Reminder reminder, ReminderSubject of});

/// What may never have been shown, about one date.
typedef MissedReminder = ({
  List<String> ids,
  ReminderKind kind,
  Day about,
  ReminderSubject of,
});

/// What a reminder was about: a series, an account, or the currency of a
/// pocket. None of them when it was a limit, the lunar year, or all the
/// accounts.
typedef RemindedOf = ({
  ReminderKind kind,
  String? seriesId,
  String? accountId,
  String? currency,
  Day about,
});

/// What the phone is to hold from now on.
typedef HandedOver = ({
  /// Those that are still to come.
  List<HandedReminder> waiting,

  /// Of those that it shows, the ones that have nothing more to say.
  Set<String> over,
});

/// What the phone tells, by the rows it was given: see [OnPhone].
typedef PhoneTells = ({Set<String> waiting, Set<String> shown});

/// By [_heldAs].
typedef _AllReminded = Map<String, (Reminded, ReminderSubject)>;

/// An account speaks of its money that passes and of the use of its card: each
/// has its place.
String _heldAs(ReminderKind kind, String id) =>
    kind == .cardUse ? 'use of $id' : id;

/// The reminders of bills, trials, dates to cancel by, limits, pockets that run
/// short, money or a card to use before a date, the lunar year and the accounts
/// to check (`ENG-012`). They are worked out from the ledger each time; what
/// this phone was given is kept.
final class ReminderRepository {
  new(this._db, {this._clock = const WallClock()});

  final StoreDatabase _db;
  final WallClock _clock;

  $ScheduledNotificationTableTable get _given => _db.scheduledNotificationTable;
  $SnoozeTableTable get _snoozes => _db.snoozeTable;

  static const _series = 'series';
  static const _line = 'budget_line';
  static const _pocket = 'pocket';
  static const _account = 'account';

  /// In the place of an account: all of them.
  static const _every = 'every';
  static const _zakat = 'zakat';
  static const _occurrence = 'occurrence';
  static const _lastDay = 'last_day';

  /// The items of docs/spec/05-ux.md.
  static const Map<ReminderKind, String> _codes = {
    .due: 'NTF-001',
    .trialEnds: 'NTF-002',
    .lastDay: 'NTF-003',
    .missed: 'NTF-004',
    .shortfall: 'NTF-005',
    .pace: 'NTF-007',
    .plannedEnd: 'NTF-008',
    .expires: 'NTF-009',
    .check: 'NTF-010',
    .expired: 'NTF-011',
    .lunarYear: 'NTF-012',
    .cardUse: 'NTF-013',
    .accounts: 'NTF-014',
  };

  static final Map<String, ReminderKind> _kinds = {
    for (final MapEntry(:key, :value) in _codes.entries) value: key,
  };

  /// How long what became of a reminder is kept.
  static const Duration kept = Duration(days: 400);

  Future<ReminderChoices> choices() async {
    final settings = SettingRepository(_db);
    final quiet = (await settings.read(SettingKey.reminderQuiet) ?? '')
        .split('-')
        .map(int.tryParse)
        .toList();
    const rules = ReminderRules();
    return (
      rules: ReminderRules(
        minute:
            int.tryParse(
              await settings.read(SettingKey.reminderMinute) ?? '',
            ) ??
            rules.minute,
        quiet: switch (quiet) {
          [final from?, final to?] => QuietHours(from: from, to: to),
          _ => rules.quiet,
        },
        off: _switched(rules.off, {
          for (final code
              in (await settings.read(SettingKey.remindersOff) ?? '').split(
                ',',
              ))
            ?_kinds[code],
        }),
      ),
      showsAmounts: await settings.read(SettingKey.reminderAmounts) != null,
    );
  }

  /// Those of one of the two only. What is kept is what the user changed, so
  /// that a kind that comes later is as it ships for everybody.
  static Set<ReminderKind> _switched(
    Set<ReminderKind> one,
    Set<ReminderKind> other,
  ) => one.union(other).difference(one.intersection(other));

  /// Keeps what the user chose. What is as it ships is not kept.
  Future<void> choose(ReminderChoices chosen, {required DateTime now}) {
    const ships = ReminderRules();
    final ReminderRules(:minute, :quiet, :off) = chosen.rules;
    final switched = _switched(ships.off, off);
    return SettingRepository(_db).writeAll({
      SettingKey.reminderMinute: minute == ships.minute ? null : '$minute',
      SettingKey.reminderQuiet:
          (quiet.from, quiet.to) == (ships.quiet.from, ships.quiet.to)
          ? null
          : '${quiet.from}-${quiet.to}',
      SettingKey.remindersOff: switched.isEmpty
          ? null
          : [for (final kind in switched) _codes[kind]!].join(','),
      SettingKey.reminderAmounts: chosen.showsAmounts ? 'yes' : null,
    }, now: now);
  }

  /// Keeps what [become] makes of the choices that are there, so that two that
  /// are made one after the other both hold.
  Future<void> change(
    ReminderChoices Function(ReminderChoices kept) become, {
    required DateTime now,
  }) => _db.transaction(
    () async => await choose(become(await choices()), now: now),
  );

  /// Compares what is wanted now with what the phone was given, and keeps what
  /// became of each.
  Future<HandedOver> settle(PhoneTells phone, Change change) => _db.transaction(
    () async {
      final now = change.at;
      final today = _clock.of(now).day;
      final rules = (await choices()).rules;
      final all = await _reminded(today);
      final rows = {
        for (final row in await _db.select(_given).get()) ?_keyOf(row): row,
      };
      final standing = await _standing(today, rules, rows, now);
      final told = _toldOf(rows, now);
      final next = planReminders(
        wanted: {
          for (final one in wantedReminders(
            [for (final (one, _) in all.values) one],
            today: today,
            since: today.addDays(-1),
            rules: rules,
          ))
            one.same: _clock.at(one.at),
          for (final same in standing.keys)
            if (_momentOf(same, rows, rules, now) case final at
                when told.contains(same) || _isInTime(same, at))
              same: _clock.at(at),
        },
        plan: {
          for (final MapEntry(:key, value: row) in rows.entries)
            key: (at: row.fireAt, state: row.state),
        },
        phone: OnPhone(
          waiting: _those(rows, phone.waiting),
          shown: _those(rows, phone.shown),
        ),
        now: now,
        atOnce: (had) => _clock.at(_atOnce(had, rules, now)),
      );
      final least = now.subtract(kept);
      var number = rows.values.fold(
        0,
        (most, row) => row.platformId > most ? row.platformId : most,
      );
      final handed = <HandedReminder>[];
      for (final MapEntry(:key, value: row) in rows.entries) {
        final one = next[key];
        if (one == null || !one.at.isAfter(least)) {
          await (_db.delete(_given)..where((it) => it.id.equals(row.id))).go();
        } else if (one.state != row.state ||
            !one.at.isAtSameMomentAs(row.fireAt)) {
          await (_db.update(_given)..where((it) => it.id.equals(row.id))).write(
            ScheduledNotificationTableCompanion(
              fireAt: Value(one.at),
              state: Value(one.state),
              checkedAt: Value(now),
            ),
          );
        }
      }
      for (final MapEntry(:key, value: one) in next.entries) {
        if (one.state != .scheduled) continue;
        final (kind, target, about, step) = key;
        final row = rows[key];
        final id = row?.id ?? change.newId();
        if (row == null) {
          await _db
              .into(_given)
              .insert(
                ScheduledNotificationTableCompanion.insert(
                  id: id,
                  platformId: ++number,
                  notificationKind: _codes[kind]!,
                  targetType: _typeOf(kind),
                  targetId: target,
                  aboutOn: about,
                  step: step,
                  fireAt: one.at,
                  state: .scheduled,
                ),
              );
        }
        // One that is late may be of something that is gone since.
        if (standing[key] ?? all[_heldAs(kind, target)]?.$2 case final of?) {
          handed.add(
            HandedReminder(
              id: id,
              number: row?.platformId ?? number,
              kind: kind,
              about: about,
              at: one.at,
              of: of,
            ),
          );
        }
      }
      final stillTrue = {
        for (final MapEntry(:key, value: row) in rows.entries)
          if (next.containsKey(key) &&
              (standing.containsKey(key) ||
                  _isTold(key, all[_heldAs(key.$1, key.$2)], today)))
            row.id,
      };
      return (waiting: handed, over: phone.shown.difference(stillTrue));
    },
  );

  /// Whether one that is shown still says something true.
  static bool _isTold(
    ReminderKey key,
    (Reminded, ReminderSubject)? held,
    Day today,
  ) {
    final (kind, _, about, _) = key;
    if (held case (final one, _)?) {
      if (!isStillOpen(one, kind: kind, about: about, today: today)) {
        return false;
      }
      final later = one.snoozed[about];
      return kind != .due && kind != .check || later == null || later <= today;
    }
    return false;
  }

  static Set<ReminderKey> _those(
    Map<ReminderKey, ScheduledNotificationRow> rows,
    Set<String> ids,
  ) => {
    for (final MapEntry(:key, :value) in rows.entries)
      if (ids.contains(value.id)) key,
  };

  static ReminderKey? _keyOf(ScheduledNotificationRow row) =>
      switch (_kinds[row.notificationKind]) {
        final kind? when row.targetType == _typeOf(kind) => (
          kind,
          row.targetId,
          row.aboutOn,
          row.step,
        ),
        _ => null,
      };

  static String _typeOf(ReminderKind kind) => switch (kind) {
    .pace => _line,
    .shortfall => _pocket,
    .expires || .expired || .cardUse || .accounts => _account,
    .due || .trialEnds || .lastDay || .missed || .plannedEnd => _series,
    .check => _series,
    .lunarYear => _zakat,
  };

  /// Those that the phone has shown, or should have. One whose hour has passed
  /// is among them before anything is known of it: the phone shows it by
  /// itself, sometimes late.
  static Set<ReminderKey> _toldOf(
    Map<ReminderKey, ScheduledNotificationRow> rows,
    DateTime now,
  ) => {
    for (final MapEntry(:key, :value) in rows.entries)
      if (value.state != .scheduled || !value.fireAt.isAfter(now)) key,
  };

  /// When one of a limit or of a pocket comes. Its hour may have been moved to
  /// one that is gone: it is late, and not forgotten. The day that it speaks of
  /// can have moved since.
  Moment _momentOf(
    ReminderKey same,
    Map<ReminderKey, ScheduledNotificationRow> rows,
    ReminderRules rules,
    DateTime now,
  ) {
    final (day: today, minute: _) = _clock.of(now);
    final next = rules.next(_clock.of(now));
    final had = [
      for (final MapEntry(:key, :value) in rows.entries)
        if ((key.$1, key.$2) == (same.$1, same.$2) &&
            value.state == .scheduled &&
            value.fireAt.isAfter(now))
          value.fireAt,
    ].firstOrNull;
    if (had == null) return next;
    // It was for today, and no hour of today is left for it.
    if (_clock.of(had).day > today || next.day == today) return next;
    final late = _atOnce(had, rules, now);
    // In the quiet hours of the evening: it is of tomorrow, at its hour. The
    // end of those hours would not say, at the next look, why it was chosen.
    return late.day > today ? next : late;
  }

  /// That money will be missing on a day is not said once this day is over.
  static bool _isInTime(ReminderKey same, Moment at) =>
      same.$1 != .shortfall || at.day <= same.$3;

  /// When a late one comes: at the instant that it [had], or as soon as can be
  /// when that is sooner, and never in the quiet hours.
  Moment _atOnce(DateTime had, ReminderRules rules, DateTime now) {
    final soon = now.add(_handing);
    return rules.quiet.after(_clock.of(had.isBefore(soon) ? had : soon));
  }

  /// A minute is cut, and handing over takes a moment.
  static const _handing = Duration(minutes: 2);

  /// Whether it was given to the phone, for an hour of today that is to come.
  bool _isDueToday(ScheduledNotificationRow row, DateTime now) =>
      row.state == .scheduled &&
      row.fireAt.isAfter(now) &&
      _clock.of(row.fireAt).day == _clock.of(now).day;

  /// The user came by the one with that [id], and it is answered now. Null when
  /// it is not known here: it was of another ledger. Null too when it was
  /// answered before: Android tells an app that it brings back what had started
  /// it days ago, and what a button asked for was done then.
  Future<RemindedOf?> open(String id, {required DateTime now}) =>
      _db.transaction(() async {
        final row = await (_db.select(
          _given,
        )..where((row) => row.id.equals(id))).getSingleOrNull();
        if (row == null || row.state == .opened) return null;
        await (_db.update(_given)..where((it) => it.id.equals(id))).write(
          ScheduledNotificationTableCompanion(
            state: const Value(PlannedState.opened),
            checkedAt: Value(now),
          ),
        );
        return switch (_keyOf(row)) {
          (final kind, final target, final about, _) => (
            kind: kind,
            seriesId: _typeOf(kind) == _series ? target : null,
            accountId: _typeOf(kind) == _account && target != _every
                ? target
                : null,
            currency: kind == .shortfall ? target : null,
            about: about,
          ),
          null => null,
        };
      });

  /// All that is to come, the nearest first, now and after each change. That a
  /// payment is absent is said once its date is behind: it may still be made.
  Stream<List<ComingReminder>> watchComing(DateTime Function() now) =>
      _watching(() async {
        final at = now();
        final today = _clock.of(at).day;
        final rules = (await choices()).rules;
        final all = await _reminded(today);
        final rows = {
          for (final row in await _db.select(_given).get()) ?_keyOf(row): row,
        };
        final told = _toldOf(rows, at);
        final standing = await _standing(today, rules, rows, at);
        final wanted = [
          ...wantedReminders(
            [for (final (one, _) in all.values) one],
            today: today,
            rules: rules,
          ),
          for (final same in standing.keys)
            if (_momentOf(same, rows, rules, at) case final moment
                when !told.contains(same) && _isInTime(same, moment))
              Reminder(
                kind: same.$1,
                id: same.$2,
                about: same.$3,
                step: same.$4,
                at: moment,
              ),
        ]..sort();
        return [
          for (final one in wanted)
            if (_clock.at(one.at).isAfter(at) &&
                (one.kind != .missed || one.about < today))
              (
                reminder: one,
                of: standing[one.same] ?? all[_heldAs(one.kind, one.id)]!.$2,
              ),
        ];
      });

  /// Those that may never have been shown and that still matter, until the user
  /// closes them. One for each date. A limit or a pocket is not there: the
  /// first page says by itself which ones will not last.
  Stream<List<MissedReminder>> watchMissed(Day today) => _watching(() async {
    final rows =
        await (_db.select(_given)
              ..where(
                (row) =>
                    row.state.equalsValue(PlannedState.missed) &
                    row.acknowledgedAt.isNull(),
              )
              ..orderBy([
                (row) => OrderingTerm(expression: row.aboutOn),
                (row) => OrderingTerm(expression: row.platformId),
              ]))
            .get();
    if (rows.isEmpty) return const [];
    final all = await _reminded(today);
    // Due, then asked about or absent: the same payment, and the last word
    // holds.
    final kinds = <(ReminderKind, String, Day), ReminderKind>{};
    final ids = <(ReminderKind, String, Day), List<String>>{};
    final replaced = <(ReminderKind, String, Day), List<String>>{};
    for (final row in rows) {
      if (_keyOf(row) case (final kind, final id, final about, final step)?) {
        final later = all[_heldAs(kind, id)]?.$1.snoozed[about];
        if ((kind == .due || kind == .check || kind == .expired) &&
            isReplaced(about, step: step, later: later)) {
          (replaced[(kind, id, about)] ??= []).add(row.id);
          continue;
        }
        final isOfDate = kind == .missed || kind == .check;
        final same = (isOfDate ? ReminderKind.due : kind, id, about);
        (ids[same] ??= []).add(row.id);
        if (isOfDate || kinds[same] == null) kinds[same] = kind;
      }
    }
    return [
      for (final MapEntry(key: (_, id, about) && same, :value) in ids.entries)
        if (kinds[same]! case final kind)
          if (all[_heldAs(kind, id)] case (final one, final of)?)
            if (isStillOpen(one, kind: kind, about: about, today: today))
              (
                // Closed with the line: they do not come back without it.
                ids: [...value, ...?replaced[same]],
                kind: kind,
                about: about,
                of: of,
              ),
    ];
  });

  /// The user has seen that they may have missed those.
  Future<void> close(Iterable<String> ids, {required DateTime now}) =>
      (_db.update(_given)..where((row) => row.id.isIn(ids))).write(
        ScheduledNotificationTableCompanion(acknowledgedAt: Value(now)),
      );

  /// "Later": the date [day] of a series is announced again on [until]. Null
  /// takes that back. Gives the day it was put off to before.
  Future<Day?> putOff(
    String seriesId,
    Day day, {
    required Day? until,
    required Change change,
  }) => _putOff(_occurrence, '$seriesId/$day', until: until, change: change);

  /// The same, of money on [accountId] that passed on [day].
  Future<Day?> putOffPassed(
    String accountId,
    Day day, {
    required Day? until,
    required Change change,
  }) => _putOff(_lastDay, '$accountId/$day', until: until, change: change);

  Future<Day?> _putOff(
    String type,
    String target, {
    required Day? until,
    required Change change,
  }) => _db.transaction(() async {
    final row =
        await (_db.select(_snoozes)..where(
              (row) =>
                  row.targetType.equals(type) & row.targetId.equals(target),
            ))
            .getSingleOrNull();
    if (row == null) {
      if (until == null) return null;
      await _db
          .into(_snoozes)
          .insert(
            SnoozeTableCompanion.insert(
              id: change.newId(),
              householdId: await _db.household(),
              createdAt: change.at,
              updatedAt: change.at,
              targetType: type,
              targetId: target,
              untilOn: until,
            ),
          );
      return null;
    }
    await (_db.update(_snoozes)..where((it) => it.id.equals(row.id))).write(
      SnoozeTableCompanion(
        untilOn: until == null ? const Value.absent() : Value(until),
        updatedAt: Value(change.at),
        deletedAt: Value(until == null ? change.at : null),
      ),
    );
    return row.deletedAt == null ? row.untilOn : null;
  });

  /// Something changed that reminders are worked out from.
  late final Stream<void> changes = _db.tableUpdates(.onAllTables(_worksFrom));

  Set<TableInfo<Table, Object?>> get _worksFrom => {
    ...ForesightRepository(_db).readTables,
    _snoozes,
    _db.keptAmountTable,
    // The names of the limits, and what they are.
    _db.categoryTable,
    _db.budgetLineTable,
    _db.cashCountTable,
    ...ZakatRepository(_db).readTables,
    ...CardUseRepository(_db).readTables,
  };

  Stream<T> _watching<T>(Future<T> Function() read) =>
      _db.watching({..._worksFrom, _given, _db.settingTable}, read);

  /// What is true now and has no date of its own: it is said at the next hour,
  /// once. [rows] are those that were given to the phone.
  Future<Map<ReminderKey, ReminderSubject>> _standing(
    Day today,
    ReminderRules rules,
    Map<ReminderKey, ScheduledNotificationRow> rows,
    DateTime now,
  ) async => {
    ...await _limits(today, rules),
    ...await _shortfalls(
      today,
      rules,
      told: _toldOf(rows, now),
      dueToday: {
        for (final MapEntry(:key, :value) in rows.entries)
          if (_isDueToday(value, now)) key,
      },
    ),
  };

  /// The pockets that are expected to run short (`FOR-004`).
  Future<Map<ReminderKey, AboutShortfall>> _shortfalls(
    Day today,
    ReminderRules rules, {
    required Set<ReminderKey> told,
    required Set<ReminderKey> dueToday,
  }) async {
    if (rules.off.contains(ReminderKind.shortfall)) return const {};
    final found = <ReminderKey, AboutShortfall>{};
    for (final PocketAhead(:horizon) in await ForesightRepository(
      _db,
    ).on(today)) {
      final currency = horizon.lowPoint.expected.currency;
      final about = warnedAbout(
        horizon.firstShort,
        today: today,
        told: [
          for (final (kind, target, day, _) in told)
            if (kind == .shortfall && target == currency.code) day,
        ],
        isDueToday: dueToday.any(
          (one) => one.$1 == .shortfall && one.$2 == currency.code,
        ),
      );
      if (about == null) continue;
      found[(.shortfall, currency.code, about, '0')] = AboutShortfall(currency);
    }
    return found;
  }

  /// The limits of today that will not last until their period ends
  /// (`BUD-003`). None when the user did not ask for them.
  Future<Map<ReminderKey, AboutLimit>> _limits(
    Day today,
    ReminderRules rules,
  ) async {
    if (rules.off.contains(ReminderKind.pace)) return const {};
    final budget = await _db.budgetOn(
      today,
      today: today,
      // As the user sees the budget (`LED-013`).
      isWithoutOccasional:
          await SettingRepository(_db).read(.budgetsOccasionalOut) == 'yes',
    );
    final categories = {
      for (final one in await CategoryRepository(_db).all()) one.id: one,
    };
    return {
      for (final line in budget.lines)
        if (line.state.pace.state == .runsOut)
          (.pace, _targetOf(line.key), line.state.period.first, '0'):
              AboutLimit(line, categories[line.key.categoryId]!),
    };
  }

  /// A limit has a row for each amount it had: this names it through them all.
  static String _targetOf(LineKey key) =>
      '${key.categoryId}/${key.currency.code}/${key.span.name}';

  /// Every series, every account whose money has a last day or whose card must
  /// be used, the lunar year, and the accounts to check, as what can remind of
  /// itself.
  Future<_AllReminded> _reminded(Day today) async {
    final series = await SeriesRepository(_db).all(today);
    final month = Month.of(today);
    return {
      for (final of in series) of.id: (_remindedOf(of), AboutSeries(of)),
      for (final of in await AccountRepository(_db).limitedOn(today))
        of.account.id!: (
          Reminded(
            id: of.account.id!,
            lastDays: [for (final one in of.days.open) one.on],
            passed: [for (final one in of.days.passed) one.on],
            snoozed: of.putOff,
          ),
          AboutLastDay(of),
        ),
      for (final of in await CardUseRepository(
        _db,
      ).usedOn(today, series: series))
        _heldAs(.cardUse, of.account.id!): (
          Reminded(
            id: of.account.id!,
            monthsToUse: [
              if (!of.use.isDone) month,
              // For a phone that is not looked at for weeks.
              month.plus(1),
              month.plus(2),
            ],
          ),
          AboutCardUse(of, today: today),
        ),
      if (await _monthsToCheck(today) case final months when months.isNotEmpty)
        _every: (
          Reminded(id: _every, monthsToCheck: months),
          const AboutAccountsToCheck(),
        ),
      if ((await ZakatRepository(_db).on(today)).zakat case final zakat?)
        _zakat: (
          Reminded(
            id: _zakat,
            yearEnds: [
              ?zakat.endsOn,
              for (final year in zakat.waiting) year.dueOn,
            ],
          ),
          const AboutLunarYear(),
        ),
    };
  }

  /// None when the user did not ask for them.
  Future<List<Month>> _monthsToCheck(Day today) async {
    if ((await choices()).rules.off.contains(ReminderKind.accounts)) {
      return const [];
    }
    final checks = CheckRepository(_db);
    final all = await checks.on(today);
    final month = Month.of(today);
    final next = await checks.on(month.next.first.addDays(dayToCheck - 1));
    if (all.every((one) => one.state == .still && one.held.balance.isZero) &&
        next.every((one) => one.state != .toCheck)) {
      return const [];
    }
    final putOff = await SettingRepository(_db).read(.checkPutOff);
    return [
      for (final one in [
        if (all.any((one) => one.state == .toCheck)) month,
        // For a phone that is not looked at for weeks. A check of the last day
        // of a month is that of the next one too (`ENG-044` rule 2), and one
        // written down this month waits for the next (rule 4).
        if (all.every((one) => one.state == .still) ||
            next.any((one) => one.state == .toCheck) ||
            all.any(
              (one) => one.state == .checked && one.checkedOn != month.last,
            ))
          month.plus(1),
        month.plus(2),
      ])
        if ('$one' != putOff) one,
    ];
  }

  static Reminded _remindedOf(Followed of) {
    // Nothing is paid from an account that is closed.
    if (of.isAccountClosed) return Reminded(id: of.id);
    final goesOn = of.endedOn == null && of.next != null;
    return Reminded(
      id: of.id,
      isReminderOn: of.facts.isReminderOn,
      leadDays: of.facts.leadDays,
      isAutopay: of.facts.isAutopay,
      isIncome: of.isIncome,
      open: [
        for (final date in of.dates)
          if (date.isOpen) date.day,
      ],
      asked: {
        for (final date in of.dates)
          if (date.isOpen && of.series.isAsked(date.day)) date.day,
      },
      snoozed: of.putOff,
      trialEndsOn: goesOn ? of.terms.trialEndsOn : null,
      cancelBefore: goesOn ? of.cancelBefore : null,
      plannedEndOn: goesOn ? of.facts.plannedEndOn : null,
    );
  }
}
