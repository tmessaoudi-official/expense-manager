import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';

/// What comes back, as the screens group it (`OBL-006`).
void main() {
  final today = testDay;

  Future<List<ComingWeek>> weeks(int count) async {
    final store = memoryStore();
    addTearDown(store.close);
    await fillSeries(store);
    return weeksOf(
      await store.series.watch(today).first,
      today: today,
      weeks: count,
    );
  }

  List<String> told(ComingWeek week) => [
    for (final (:of, :date) in week.rows)
      '${of.facts.name ?? of.payee ?? of.facts.kind.name} ${date.day}',
  ];

  test('what is due is told by week, from Monday on', () async {
    final all = await weeks(2);
    expect(all.map((week) => week.monday), [
      null,
      Day(2026, 12, 21),
      Day(2026, 12, 28),
      Day(2027, 1, 4),
    ]);
    expect(all.map(told), [
      ['Mobile Nord 2026-12-12'],
      ['Énergie du Port 2026-12-23', 'Réseau Carthage 2026-12-26'],
      ['Atelier Moreau 2026-12-31', 'Loyer 2027-01-03'],
      ['transfer 2027-01-05', 'Nuage 2027-01-07', 'Ciné+ 2027-01-10'],
    ]);
  });

  test('a week has a total for each currency, and none for what moves '
      'between two accounts', () async {
    final all = await weeks(2);
    final (eur, tnd) = (Currency.of('EUR'), Currency.of('TND'));
    expect(all[1].toPay, [Money(8500, eur), Money(45000, tnd)]);
    expect(all[1].toGet, isEmpty);
    expect(all[2].toPay, [Money(75000, eur)]);
    expect(all[2].toGet, [Money(231400, eur)]);
    expect(all[3].toPay, [Money(299 + 1599, eur)]);
  });

  test('no more weeks than were asked for', () async {
    expect((await weeks(0)).map((week) => week.monday), [
      null,
      Day(2026, 12, 21),
    ]);
  });

  test('each choice of the form is found again in what it made', () {
    for (final schedule in Schedule.values) {
      expect(scheduleOf(recurrenceOf(schedule, Day(2026, 12, 31))), schedule);
    }
    expect(
      recurrenceOf(Schedule.quarter, Day(2026, 12, 31), isLastDay: true),
      const Monthly(day: lastDayOfMonth, every: 3),
    );
    expect(
      recurrenceOf(Schedule.twoWeeks, Day(2026, 12, 31)),
      Weekly(weekdays: const [DateTime.thursday], every: 2),
    );
    expect(
      recurrenceOf(Schedule.year, Day(2026, 12, 31)),
      const Yearly(month: 12, day: 31),
    );
    expect(scheduleOf(const Monthly(day: 3, every: 4)), isNull);
  });
}
