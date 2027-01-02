import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/habits.dart';
import 'package:store/src/repositories/month_repository.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/rate_repository.dart';
import 'package:store/src/repositories/series_repository.dart';

/// What the user says of an event (`LED-021`).
typedef EventFacts = ({
  String name,
  EventKind kind,
  Day first,
  Day last,

  /// That of its total.
  Currency currency,

  /// Above zero, in that currency. Null when nothing was planned.
  Money? planned,

  /// Its expenses are occasional (`LED-013`).
  bool isOutOfUsual,

  /// It is proposed for the new expenses of its dates.
  bool isProposed,
});

final class Event {
  const new({required this.id, required this.facts, required this.writtenAt});

  final String id;
  final EventFacts facts;
  final DateTime writtenAt;

  bool holds(Day day) => facts.first <= day && day <= facts.last;

  /// As an entry has it.
  InEvent get inEntry =>
      (id: id, name: facts.name, isOutOfUsual: facts.isOutOfUsual);

  /// How many days [day] is from the nearest of its own.
  int daysFrom(Day day) => day < facts.first
      ? facts.first.daysSince(day)
      : day > facts.last
      ? day.daysSince(facts.last)
      : 0;
}

/// An event and what it cost so far.
final class EventSpent {
  const new({required this.event, required this.cost, required this.expenses});

  final Event event;
  final EventCost cost;

  /// How many are in it. What was taken for one is a part of it.
  final int expenses;
}

/// The one of [all] that [day] is most likely of: that began last, and of two
/// that began together, that was written last (`LED-021` acceptance 3).
Event? eventOn(Day day, Iterable<Event> all) {
  Event? found;
  for (final one in all) {
    if (!one.holds(day)) continue;
    if (found == null || _isAfter(one, found)) found = one;
  }
  return found;
}

/// That began later, or was written later.
bool _isAfter(Event one, Event other) {
  final byDay = one.facts.first.compareTo(other.facts.first);
  if (byDay != 0) return byDay > 0;
  final byTime = one.writtenAt.compareTo(other.writtenAt);
  return byTime != 0 ? byTime > 0 : one.id.compareTo(other.id) > 0;
}

/// Trips, parties and moves, with the expenses that are in them (`LED-021`).
final class EventRepository {
  const new(this._db);

  final StoreDatabase _db;

  $EventTableTable get _events => _db.eventTable;
  $TransactionTableTable get _rows => _db.transactionTable;

  /// Every event, the one that began last first.
  Stream<List<Event>> watch() => _db.watching({_events}, all);

  /// The same, once.
  Future<List<Event>> all() async => [
    for (final row in await (_db.select(
      _events,
    )..where((row) => row.deletedAt.isNull())).get())
      _of(row),
  ]..sort((a, b) => _isAfter(a, b) ? -1 : 1);

  static Event _of(EventRow row) {
    final currency = Currency.of(row.currency);
    return Event(
      id: row.id,
      writtenAt: row.createdAt,
      facts: (
        name: row.name,
        kind: row.kind,
        first: row.firstDay,
        last: row.lastDay,
        currency: currency,
        planned: switch (row.plannedMinor) {
          final minor? => Money(minor, currency),
          null => null,
        },
        isOutOfUsual: row.isOutOfUsual,
        isProposed: row.isProposed,
      ),
    );
  }

  /// Every event with what it cost (`ENG-042`), now and after each change.
  Stream<List<EventSpent>> watchSpent(Day today) => _db.watching(
    {...EntryRepository(_db).readTables, _db.categoryTable},
    () => _db.transaction(() async {
      final of = await _db.entriesOfEvents(until: today);
      final rates = <Day, List<FxRate>>{};
      return [
        for (final event in await all())
          EventSpent(
            event: event,
            expenses: of[event.id]?.expenses.length ?? 0,
            cost: costOfEvent(
              EventTerms(
                first: event.facts.first,
                last: event.facts.last,
                currency: event.facts.currency,
                planned: event.facts.planned,
              ),
              of[event.id]?.entries ?? const [],
              rates: {
                for (final entry
                    in of[event.id]?.entries ?? const <MonthEntry>[])
                  if (_needsRate(entry, event.facts.currency))
                    ...rates[entry.day] ??= await _db.ratesOn(entry.day),
              },
              today: today,
            ),
          ),
      ];
    }),
  );

  static bool _needsRate(MonthEntry entry, Currency into) =>
      entry.currency.code != into.code &&
      entry.original?.currency.code != into.code;

  /// Writes a new event, or the one [id] again. Gives its identifier.
  Future<String> save(EventFacts facts, Change change, {String? id}) =>
      _db.transaction(() async {
        final name = facts.name.trim();
        if (name.isEmpty) throw ArgumentError.value(facts.name, 'name');
        // It refuses what no event can be.
        EventTerms(
          first: facts.first,
          last: facts.last,
          currency: facts.currency,
          planned: facts.planned,
        );
        final values = EventTableCompanion(
          name: Value(name),
          kind: Value(facts.kind),
          firstDay: Value(facts.first),
          lastDay: Value(facts.last),
          currency: Value(facts.currency.code),
          plannedMinor: Value(facts.planned?.minor),
          isOutOfUsual: Value(facts.isOutOfUsual),
          isProposed: Value(facts.isProposed),
          updatedAt: Value(change.at),
        );
        if (id != null) {
          await _write(id, values);
          return id;
        }
        final newId = change.newId();
        await _db
            .into(_events)
            .insert(
              values.copyWith(
                id: Value(newId),
                householdId: Value(await _db.household()),
                createdAt: Value(change.at),
              ),
            );
        return newId;
      });

  /// Its expenses stay where they are, in no event.
  Future<void> delete(String id, Change change) => _write(
    id,
    EventTableCompanion(
      deletedAt: Value(change.at),
      updatedAt: Value(change.at),
    ),
  );

  /// Undoes a [delete]: its expenses are in it again.
  Future<void> bringBack(String id, Change change) => _write(
    id,
    EventTableCompanion(
      deletedAt: const Value(null),
      updatedAt: Value(change.at),
    ),
  );

  Future<void> _write(String id, EventTableCompanion values) async {
    final query = _db.update(_events)..where((row) => row.id.equals(id));
    if (await query.write(values) != 1) {
      throw ArgumentError.value(id, 'id', 'no such event');
    }
  }

  /// Puts each expense in its event, or in none, and nothing else of it
  /// changes. Gives where each was: that undoes it. What is no expense is left
  /// as it is.
  Future<Map<String, String?>> put(
    Map<String, String?> events,
    Change change,
  ) => _db.transaction(() async {
    final before = <String, String?>{};
    for (final MapEntry(key: id, value: event) in events.entries) {
      final row = await _db
          .customSelect(
            'SELECT t.event_id FROM "transaction" t WHERE t.id = ? '
            'AND $_isExpense',
            variables: [Variable(id)],
          )
          .getSingleOrNull();
      if (row == null) continue;
      before[id] = row.read<String?>('event_id');
      await (_db.update(_rows)..where((row) => row.id.equals(id))).write(
        TransactionTableCompanion(
          eventId: Value(event),
          updatedAt: Value(change.at),
        ),
      );
    }
    return before;
  });

  /// `t` can be in an event: a purchase, and no fee.
  static final _isExpense =
      '${isOutgoing('t')} AND t.fee_of_id IS NULL AND t.rest_of_id IS NULL';

  /// The expenses of the dates of [id] that are in no event, the newest first.
  /// Those that settle a date of a series are left out.
  Stream<List<Entry>> watchLeftOut(String id, {required Day today}) =>
      _db.watching(SeriesRepository(_db).readTables, () async {
        final rows = await _db
            .customSelect(
              'SELECT t.id FROM "transaction" t JOIN event e ON e.id = ? '
              'WHERE t.household_id = e.household_id AND e.deleted_at IS NULL '
              'AND t.date BETWEEN e.first_day AND e.last_day '
              'AND $_isExpense AND NOT ${isInEvent('t')} '
              'ORDER BY t.date DESC, t.created_at DESC, t.id DESC',
              variables: [Variable(id)],
            )
            .get();
        if (rows.isEmpty) return const [];
        final settling = (await SeriesRepository(_db).all(today)).settling;
        return await EntryRepository(_db).readThese([
          for (final row in rows)
            if (!settling.contains(row.read<String>('id')))
              row.read<String>('id'),
        ]);
      });

  /// A stay in another currency that is in no event (`INS-017`).
  Stream<Stay?> watchStay(Day today) =>
      _db.watching(SeriesRepository(_db).readTables, () async {
        final household = await _db.householdOrNull();
        if (household == null) return null;
        final rows = await _db
            .customSelect(
              'SELECT t.id, t.date, t.payee_id, t.is_history, '
              'ifnull(t.original_currency, t.currency) AS currency '
              'FROM "transaction" t WHERE t.household_id = ? '
              'AND t.date BETWEEN ? AND ? AND $_isExpense '
              'AND ${isOfHabits('t')}',
              variables: [
                Variable(household),
                Variable('${today.addDays(-_daysLookedAt)}'),
                Variable('$today'),
              ],
            )
            .get();
        // In one currency nobody is abroad: the series are not read.
        if ({for (final row in rows) row.read<String>('currency')}.length < 2) {
          return null;
        }
        final series = await SeriesRepository(_db).all(today);
        final settling = series.settling;
        final shops = {
          for (final one in series)
            for (final terms in one.series.terms) ?terms.payeeId,
        };
        return stayToTell(
          [
            for (final row in rows)
              (
                day: Day.parse(row.read<String>('date')),
                currency: row.read<String>('currency'),
                isAside:
                    row.read<bool>('is_history') ||
                    settling.contains(row.read<String>('id')) ||
                    shops.contains(row.read<String?>('payee_id')),
              ),
          ],
          events: [
            for (final one in await all())
              (first: one.facts.first, last: one.facts.last),
          ],
          today: today,
        );
      });

  /// A stay that began before them, and the half-year that tells which
  /// currency is the usual one.
  static const _daysLookedAt = 730;
}
