import 'dart:async';

import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/foresight/horizon_chart.dart';
import 'package:expense_manager/ui/foresight/horizon_screen.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import '../reminders/bills.dart';
import 'screens.dart';
import 'steps.dart';

/// The 45 days ahead of a pocket (`FOR-002`, `FOR-003`). Today is Tuesday 22
/// December 2026.
void main() {
  const tall = Size(412, 2400);
  final glance = find.byType(HorizonGlance);
  final page = find.byType(HorizonScreen);
  final chart = find.byType(HorizonChart);

  Future<void> bank(Store store, [int minor = 100000]) async {
    await fillOwner(store);
    final eur = Currency.of('EUR');
    await store.accounts.save(
      Account(
        name: 'Compte courant',
        type: AccountType.current,
        country: 'FR',
        opening: Money(minor, eur),
        openingDay: Day(2026, 1, 1),
      ),
      testChange(),
    );
  }

  LineChartData drawn(WidgetTester tester) =>
      tester.widget<LineChart>(find.byType(LineChart)).data;

  /// The middle of the day that is [ahead] days after today.
  Offset dayOnChart(WidgetTester tester, int ahead) {
    final box = tester.getRect(find.byType(LineChart));
    final labels = drawn(tester).titlesData.leftTitles.sideTitles.reservedSize;
    final wide = box.width - labels;
    return Offset(box.left + labels + wide * ahead / 45, box.center.dy);
  }

  testWidgets('without anything planned the line is flat, and says so', (
    tester,
  ) async {
    await showApp(tester, phone: tall, ledger: bank);
    expect(linesOf(tester, glance), [
      'Aujourd’hui',
      '5 févr. 2027',
      'Au plus bas : 1 000,00 € aujourd’hui',
    ]);
    await tapAndSettle(tester, glance);
    final lines = linesOf(tester, page);
    expect(lines, contains('Assez pour tout ce qui est prévu'));
    expect(lines, contains('Rien de prévu dans les 45 prochains jours'));
    expect(
      lines,
      contains(
        'Seulement ce qui est prévu : l’application apprend vos dépenses '
        'habituelles (0 semaine sur 4, 0 achat sur 20)',
      ),
    );
    // Nothing to tell apart: no key.
    expect(lines, isNot(contains('Fourchette habituelle')));
  });

  testWidgets('the lowest point is told between a bill and an income', (
    tester,
  ) async {
    await showApp(tester, phone: tall, ledger: fillAhead);
    final sentence = linesOf(tester, glance).last;
    expect(
      sentence,
      // 1 030,60 € less 472,00 € of bills and 23 days of a week of 99,40 €.
      'Au plus bas : 232,00 € le 14 janv. 2027, '
      'après Loyer et avant Employeur',
    );
    await tapAndSettle(tester, glance);
    final lines = linesOf(tester, page);
    expect(lines, contains(sentence));
    expect(
      lines,
      containsAllInOrder([
        'Fourchette habituelle',
        'Réserve · 100,00 €',
        'Revenu possible, non compté',
      ]),
    );
    expect(lines, containsAllInOrder(['Loyer', 'Assurance', 'Employeur']));
    expect(lines, containsAllInOrder(['Cours particuliers', 'non compté']));
    final data = drawn(tester);
    expect(data.betweenBarsData, hasLength(1));
    // The reserve, the zero, and the income that is not in the figures.
    expect(data.extraLinesData.horizontalLines, hasLength(2));
    expect(data.extraLinesData.verticalLines, hasLength(1));
    expect(data.minY, lessThanOrEqualTo(0));
  });

  testWidgets('what is usual says what it leaves out, until it is counted', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        await fillAhead(store);
        final amount = Money(-30000, Currency.of('EUR'));
        await store.entries.save([
          Payment(
            accountId: (await store.accounts.watch().first).single.id!,
            day: Day(2026, 12, 16),
            amount: amount,
            splits: [Split(amount: amount)],
            isOccasional: true,
          ),
        ], testChange());
      },
    );
    const leftOut = 'Dépenses occasionnelles laissées de côté : 300,00 €';
    String range() => linesOf(
      tester,
      page,
    ).singleWhere((line) => line.contains('par semaine'));
    await tapAndSettle(tester, glance);
    expect(linesOf(tester, page), contains(leftOut));
    final before = range();
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    final choice = find.widgetWithText(
      SwitchListTile,
      'Les laisser hors des dépenses habituelles',
    );
    expect(tester.widget<SwitchListTile>(choice).value, isTrue);
    await tapAndSettle(tester, choice);
    expect(tester.widget<SwitchListTile>(choice).value, isFalse);
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, glance);
    expect(linesOf(tester, page), isNot(contains(leftOut)));
    expect(range(), isNot(before));
  });

  testWidgets('what has no rate is not said to be covered', (tester) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        await bank(store);
        final account = (await store.accounts.watch().first).single.id!;
        await remindedBill(
          store,
          account,
          testDay.addDays(5),
          price: Money(90000, Currency.of('USD')),
        );
      },
    );
    await tapAndSettle(tester, glance);
    final lines = linesOf(tester, page);
    expect(
      lines,
      containsAllInOrder([
        'Assez pour ce qui est compté',
        'Sans 1 paiement dont le taux manque',
      ]),
    );
    expect(lines, isNot(contains('Assez pour tout ce qui est prévu')));
    await tapAndSettle(tester, find.byType(BackButton));
    expect(find.text('Ce qui est compté est couvert'), findsOneWidget);
  });

  testWidgets('what has no rate is no part of what may suffice', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        // 7,00 are left after the usual weeks, and nothing after dear ones.
        await fillAhead(store, bank: 167500);
        final eur = Currency.of('EUR');
        await store.foresight.keepAside(Money.zero(eur), testChange());
        await remindedBill(
          store,
          (await store.accounts.watch().first).single.id!,
          testDay.addDays(5),
          price: Money(90000, Currency.of('USD')),
        );
      },
    );
    await tapAndSettle(tester, glance);
    const usual =
        'Assez pour ce qui est compté si vos dépenses restent habituelles, '
        'pas si elles sont élevées';
    final lines = linesOf(tester, page);
    expect(
      lines,
      containsAllInOrder([usual, 'Sans 1 paiement dont le taux manque']),
    );
  });

  testWidgets('a day that is touched is shown alone, until all are asked for', (
    tester,
  ) async {
    await showApp(tester, phone: tall, ledger: fillAhead);
    await tapAndSettle(tester, glance);
    // 3 January, the day of the rent.
    await tester.tapAt(dayOnChart(tester, 12));
    await tester.pumpAndSettle();
    expect(find.text('3 janv. 2027'), findsOneWidget);
    expect(find.text('Loyer'), findsOneWidget);
    expect(find.text('Assurance'), findsNothing);
    expect(
      find.textContaining(RegExp('attendus en fin de journée, entre .* et ')),
      findsOneWidget,
    );
    await tester.tapAt(dayOnChart(tester, 14));
    await tester.pumpAndSettle();
    expect(find.text('Rien de prévu ce jour-là'), findsOneWidget);
    await tapAndSettle(tester, find.text('Voir tous les jours'));
    expect(find.text('Assurance'), findsOneWidget);
    // And a payment opens what can be done about it.
    await tapAndSettle(tester, find.text('Assurance'));
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('a day that the clock left outside is let go', (tester) async {
    var now = testNow;
    await showApp(tester, phone: tall, ledger: fillAhead, clock: () => now);
    await tapAndSettle(tester, glance);
    final line = tester.getRect(chart);
    await tester.tapAt(Offset(line.right - 1, line.center.dy));
    await tester.pumpAndSettle();
    expect(find.text('Voir tous les jours'), findsOneWidget);
    expect(find.text('5 févr. 2027'), findsWidgets);
    now = now.subtract(const Duration(days: 1));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await letLedgerWork(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Voir tous les jours'), findsNothing);
  });

  testWidgets('a finger that scrolls past the chart chooses no day', (
    tester,
  ) async {
    await showApp(tester, phone: const Size(412, 700), ledger: fillAhead);
    await tapAndSettle(tester, glance);
    final all = find.text('Voir tous les jours');
    final before = tester.getTopLeft(chart).dy;
    await tester.dragFrom(dayOnChart(tester, 12), const Offset(0, -120));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(chart).dy, lessThan(before));
    expect(all, findsNothing);
    // One that goes along it does.
    final finger = await tester.startGesture(dayOnChart(tester, 4));
    for (var day = 5; day <= 12; day++) {
      await finger.moveTo(dayOnChart(tester, day));
    }
    await finger.up();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      all,
      100,
      scrollable: find
          .descendant(of: page, matching: find.byType(Scrollable))
          .first,
    );
    expect(find.text('3 janv. 2027', skipOffstage: false), findsOneWidget);
  });

  testWidgets('a transfer to come is seen from the pocket', (tester) async {
    final (eur, tnd) = (Currency.of('EUR'), Currency.of('TND'));
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        await bank(store);
        final euros = (await store.accounts.watch().first).single.id!;
        Future<String> open(String name, AccountType type, Money opening) =>
            store.accounts.save(
              Account(
                name: name,
                type: type,
                country: 'FR',
                isOnBudget: type == .current,
                opening: opening,
                openingDay: Day(2026, 1, 1),
              ),
              testChange(),
            );
        final savings = await open('Livret A', .savings, Money(0, eur));
        final dinars = await open('Dinars', .current, Money(0, tnd));
        await store.entries.save([
          Transfer(
            fromId: euros,
            toId: savings,
            day: testDay.addDays(3),
            sent: Money(5000, eur),
            received: Money(5000, eur),
          ),
          Transfer(
            fromId: euros,
            toId: dinars,
            day: testDay.addDays(4),
            sent: Money(10000, eur),
            received: Money(330000, tnd),
          ),
        ], testChange());
      },
    );
    expect(
      linesOf(tester, glance.first).last,
      'Au plus bas : 850,00 € le 26 déc., après Virement',
    );
    await tapAndSettle(tester, glance.first);
    expect(
      linesOf(tester, page),
      containsAllInOrder(['Virement', '-50,00 €', 'Virement', '-100,00 €']),
    );
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, glance.last);
    expect(linesOf(tester, page), contains('+330,000 TND'));
  });

  testWidgets('a payment that was recorded ahead is named', (tester) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        await bank(store);
        final eur = Currency.of('EUR');
        await store.entries.save([
          Payment(
            accountId: (await store.accounts.watch().first).single.id!,
            day: testDay.addDays(5),
            amount: Money(-30000, eur),
            splits: [Split(amount: Money(-30000, eur))],
            payee: 'Voyage',
          ),
        ], testChange());
      },
    );
    expect(
      linesOf(tester, glance).last,
      'Au plus bas : 700,00 € le 27 déc., après Voyage',
    );
  });

  testWidgets('an account that is put away while its page is open is said', (
    tester,
  ) async {
    final store = await showApp(tester, phone: tall, ledger: bank);
    await tapAndSettle(tester, glance);
    final id = (await readLedger(
      tester,
      store.accounts.watch().first,
    )).single.id!;
    await tester.runAsync(() => store.accounts.archive(id, testChange()));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(
      linesOf(tester, page),
      contains('Aucun compte ouvert dans cette devise ne sert aux dépenses'),
    );
  });

  testWidgets('what could not be read again is not shown as it was', (
    tester,
  ) async {
    late StreamController<List<PocketAhead>> read;
    await showApp(
      tester,
      phone: tall,
      ledger: fillAhead,
      overrides: [
        aheadProvider.overrideWith((ref) {
          read = StreamController();
          final real = ref
              .watch(storeProvider)
              .foresight
              .watch(testDay)
              .listen(read.add);
          ref.onDispose(real.cancel);
          return read.stream;
        }),
      ],
    );
    expect(glance, findsOneWidget);
    read.addError(StateError('no'));
    await tester.pumpAndSettle();
    expect(glance, findsNothing);
    expect(find.text('Compte courant'), findsOneWidget);
  });

  testWidgets('money that will be missing is told with its day', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) => fillAhead(store, bank: 145000),
    );
    await tapAndSettle(tester, glance);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(says('Il manquerait 218,00 € ce jour-là'), findsOneWidget);
  });

  testWidgets('hidden amounts leave the line without its scale', (
    tester,
  ) async {
    final store = await showApp(tester, phone: tall, ledger: fillAhead);
    await tapAndSettle(tester, glance);
    final scale = find.descendant(
      of: find.byType(LineChart),
      matching: find.byType(Text),
    );
    expect(scale, findsWidgets);
    await tester.runAsync(
      () => store.settings.write(.amountsHidden, 'yes', now: testNow),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(scale, findsNothing);
    expect(chart, findsOneWidget);
  });
}
