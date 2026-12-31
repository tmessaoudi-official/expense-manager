import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ui/foresight/afford_screen.dart';
import 'package:expense_manager/ui/foresight/horizon_chart.dart';
import 'package:expense_manager/ui/foresight/safe_figure.dart';
import 'package:expense_manager/ui/foresight/shortfall_screen.dart';
import 'package:expense_manager/ui/rates/rates_screen.dart';
import 'package:expense_manager/ui/series/series_form.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import '../rates/network.dart';
import 'screens.dart';
import 'steps.dart';

/// A purchase that is tried before it is made (`ASK-001`). Today is Tuesday 22
/// December 2026.
void main() {
  const tall = Size(412, 2600);
  final page = find.byType(AffordScreen);

  Future<Store> open(
    WidgetTester tester, {
    Future<void> Function(Store) ledger = fillAhead,
    DateTime Function()? clock,
    RecordingNetwork? network,
  }) async {
    final store = await showApp(
      tester,
      phone: tall,
      ledger: ledger,
      clock: clock,
      network: network,
    );
    await tapAndSettle(tester, find.byType(SafeFigure).first);
    await tapAndSettle(tester, find.byType(AffordTile));
    return store;
  }

  Future<void> price(WidgetTester tester, String amount) async {
    await tapAndSettle(tester, find.text('Montant'));
    await answer(tester, amount);
  }

  Future<void> on(WidgetTester tester, String day, {bool isNext = true}) async {
    await tapAndSettle(tester, find.text('Date de l’achat'));
    if (isNext) {
      await tapAndSettle(tester, find.byIcon(Icons.chevron_right).last);
    }
    await tester.tap(find.text(day).last);
    await tester.pump();
    await tapAndSettle(tester, find.text('OK'));
  }

  Future<void> currency(WidgetTester tester, String name) async {
    await tapAndSettle(tester, find.text('Devise'));
    await pickInList(tester, name);
  }

  LineChartData drawn(WidgetTester tester) =>
      tester.widget<LineChart>(find.byType(LineChart)).data;

  testWidgets('nothing is said before there is an amount', (tester) async {
    await open(tester);
    expect(find.text('Puis-je l’acheter\u00a0?'), findsOneWidget);
    expect(linesOf(tester, page), contains(startsWith('Entrez un montant')));
    expect(find.byType(HorizonChart), findsNothing);
    expect(find.text('Prévoir cet achat'), findsNothing);
    // One currency: nothing to choose.
    expect(find.text('Payé avec'), findsNothing);
  });

  testWidgets('says what can be spent and the lowest day, with and without', (
    tester,
  ) async {
    final store = await open(tester);
    await price(tester, '120');
    expect(
      linesOf(tester, page),
      containsAllInOrder([
        'Avec cet achat',
        'Assez pour tout ce qui est prévu',
        'À dépenser',
        'Jusqu’au 15 janv. 2027 : Employeur',
        '458,60 € sans cet achat',
        '338,60 €',
        'Par jour',
        '19,10 € sans cet achat',
        '14,10 €',
        'Au plus bas, le 14 janv. 2027',
        '232,00 € le 14 janv. 2027 sans cet achat',
        '112,00 €',
        'Sans cet achat',
        // The day of the purchase, until another one is asked for.
        'Aujourd’hui',
        endsWith('sans cet achat'),
      ]),
    );
    expect(await entries(tester, store), hasLength(27));
    expect(await readLedger(tester, store.series.watch(testDay).first), [
      for (var known = 0; known < 4; known++) anything,
    ]);
  });

  testWidgets('one that comes after the income changes nothing before it, and '
      'leaves less for a day', (tester) async {
    await open(tester);
    await price(tester, '120');
    await on(tester, '20');
    const same = 'Ne change pas : l’achat vient après';
    expect(
      linesOf(tester, page),
      containsAllInOrder([
        same,
        '458,60 €',
        // 458,60 + 840,00 - 410,00 - 120,00, over the days until 5 February.
        'Pour 46 jours, aujourd’hui compris',
        '19,10 € sans cet achat',
        '16,70 €',
        // 232,00 + 840,00 - 410,00 - 22 days of 99,40 a week, less the 120,00.
        'Au plus bas, le 5 févr. 2027',
        '232,00 € le 14 janv. 2027 sans cet achat',
        '229,60 €',
      ]),
    );
  });

  testWidgets('a small one comes before the income all the same', (
    tester,
  ) async {
    await open(tester);
    await price(tester, '0,01');
    final lines = linesOf(tester, page);
    expect(
      lines,
      containsAllInOrder(['458,59 €', '19,10 € sans cet achat', '19,10 €']),
    );
  });

  testWidgets('money that would be missing is said, with the day', (
    tester,
  ) async {
    await open(tester);
    await price(tester, '400');
    // 400,00 less the 232,00 of the lowest day.
    expect(says('Il manquerait 168,00 € le 14 janv. 2027'), findsOneWidget);
    expect(
      linesOf(tester, page),
      contains('Serré par rapport à vos habitudes'),
    );
    // What could be done there is worked out without this purchase.
    expect(find.byType(ShortfallButton), findsNothing);
  });

  testWidgets('a day of the chart is told with and without', (tester) async {
    await open(tester);
    await price(tester, '120');
    expect(drawn(tester).lineBarsData.length, 4);
    await tester.tapAt(tester.getCenter(find.byType(LineChart)));
    await letLedgerWork(tester);
    expect(
      linesOf(tester, page),
      containsAllInOrder([
        '11 janv. 2027',
        '154,60 € attendus en fin de journée, entre 135,74 € et 182,31 €',
        '274,60 € sans cet achat',
      ]),
    );
  });

  testWidgets('the days are read one by one without touching the chart', (
    tester,
  ) async {
    await open(tester);
    await price(tester, '120');
    final earlier = find.byTooltip('Jour précédent');
    bool isOff(Finder button) =>
        tester
            .widget<IconButton>(
              find.ancestor(of: button, matching: find.byType(IconButton)),
            )
            .onPressed ==
        null;
    expect(isOff(find.byIcon(Icons.chevron_left)), isTrue);
    await tapAndSettle(tester, find.byTooltip('Jour suivant'));
    expect(linesOf(tester, page), contains('23 déc.'));
    await tapAndSettle(tester, earlier);
    expect(linesOf(tester, page), isNot(contains('23 déc.')));
  });

  testWidgets('a screen reader hears the day that was gone to', (tester) async {
    await open(tester);
    await price(tester, '120');
    await tapAndSettle(tester, find.byTooltip('Jour suivant'));
    final told = tester.getSemantics(
      find.descendant(of: page, matching: find.textContaining('attendus en')),
    );
    expect(told.flagsCollection.isLiveRegion, isTrue);
    expect(told.label, startsWith('23 déc.\n'));
  });

  testWidgets('a day that is out of sight once the date went back is left', (
    tester,
  ) async {
    var now = testNow;
    await open(tester, clock: () => now);
    await price(tester, '120');
    final chart = tester.getRect(find.byType(LineChart));
    await tester.tapAt(Offset(chart.right - 1, chart.center.dy));
    await letLedgerWork(tester);
    expect(linesOf(tester, page), contains('5 févr. 2027'));
    now = now.subtract(const Duration(days: 1));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await letLedgerWork(tester);
    expect(tester.takeException(), isNull);
    expect(linesOf(tester, page), isNot(contains('5 févr. 2027')));
  });

  testWidgets('the two lines are not told apart by colour alone', (
    tester,
  ) async {
    await open(tester);
    await price(tester, '120');
    final lines = drawn(tester).lineBarsData;
    expect(lines.first.dashArray, isNull);
    expect(lines.last.dashArray, isNotNull);
  });

  testWidgets('a payment whose rate is missing is said', (tester) async {
    await open(tester, ledger: _withoutRate);
    await price(tester, '120');
    expect(
      linesOf(tester, page),
      containsAllInOrder([
        'Avec cet achat',
        'Sans 1 paiement dont le taux manque',
        '338,60 €',
      ]),
    );
  });

  testWidgets('another currency is an estimate, with its rate', (tester) async {
    await open(tester, ledger: _withRate);
    await price(tester, '100');
    await currency(tester, 'Dinar tunisien');
    // 100,00 is not 100,000.
    expect(find.byType(HorizonChart), findsNothing);
    await price(tester, '100');
    expect(
      linesOf(tester, page),
      containsAllInOrder([
        '29,98 € environ, estimé à 1 € = 3,3353 TND',
        '458,60 € sans cet achat',
        '428,62 €',
      ]),
    );
    await currency(tester, 'Franc suisse');
    await price(tester, '100');
    expect(linesOf(tester, page), contains(startsWith('Aucun taux connu')));
    expect(find.text('Avec cet achat'), findsNothing);
    expect(find.text('Prévoir cet achat'), findsNothing);
    // The way to go on is there.
    await tapAndSettle(tester, find.text('Saisir un taux'));
    expect(find.byType(RateForm), findsOneWidget);
  });

  for (final (amount, isEnough) in [('2700', true), ('2800', false)]) {
    testWidgets('$amount says what the least of a salary covers', (
      tester,
    ) async {
      await open(tester, ledger: fillUnsure);
      // 600,00 and 2 400,00 as a rule, 2 100,00 at the least.
      await price(tester, amount);
      expect(
        find.text('Assez pour tout ce qui est prévu'),
        isEnough ? findsOneWidget : findsNothing,
      );
      expect(
        says('Il peut manquer 100,00 € d’ici au'),
        isEnough ? findsNothing : findsOneWidget,
      );
    });
  }

  testWidgets('what only takes some of the reserve is not missing', (
    tester,
  ) async {
    await open(
      tester,
      ledger: (store) async {
        await fillUnsure(store);
        await store.foresight.keepAside(
          Money(20000, Currency.of('EUR')),
          testChange(),
        );
      },
    );
    // At the least 100,00 is left of the 200,00 that are kept aside.
    await price(tester, '2600');
    expect(
      says('Il peut rester moins que votre réserve de 200,00 € d’ici au'),
      findsOneWidget,
    );
    expect(says('Il peut manquer'), findsNothing);
    expect(linesOf(tester, page), isNot(contains('Par jour')));
  });

  testWidgets('what the reserve could pay is no part of what may be missing', (
    tester,
  ) async {
    await open(
      tester,
      ledger: (store) async {
        await fillUnsure(store);
        await store.foresight.keepAside(
          Money(20000, Currency.of('EUR')),
          testChange(),
        );
      },
    );
    // 600,00 and at the least 2 100,00.
    await price(tester, '2750');
    expect(says('Il peut manquer 50,00 € d’ici au'), findsOneWidget);
  });

  testWidgets('what may be missing is said before what the reserve pays', (
    tester,
  ) async {
    await open(
      tester,
      ledger: (store) async {
        await fillUnsure(store);
        await store.foresight.keepAside(
          Money(20000, Currency.of('EUR')),
          testChange(),
        );
      },
    );
    // 150,00 are left with the usual salary, and none with the least of it.
    await price(tester, '2850');
    expect(says('Il peut manquer 150,00 € d’ici au'), findsOneWidget);
    expect(says('Moins que votre réserve'), findsNothing);
  });

  testWidgets('what was spent today is said beside the amount a day', (
    tester,
  ) async {
    await open(
      tester,
      ledger: (store) async {
        await fillUnsure(store);
        final account = (await store.accounts.watch().first).first.id!;
        await store.entries.save([
          Payment(
            accountId: account,
            day: testDay,
            amount: Money(-1000, Currency.of('EUR')),
            splits: [Split(amount: Money(-1000, Currency.of('EUR')))],
          ),
        ], testChange());
      },
    );
    await price(tester, '100');
    expect(
      linesOf(tester, page),
      containsAllInOrder([
        'Par jour',
        'Calculé avec les 10,00 € dépensés aujourd’hui',
      ]),
    );
  });

  testWidgets('a currency that is new to the phone gets its rate at once', (
    tester,
  ) async {
    final network = RecordingNetwork()
      ..answer = ratesOf({'EURUSD': '1.25'}, ['2026-12-21']);
    await open(tester, network: network);
    await price(tester, '100');
    network.asked.clear();
    await currency(tester, 'Dollar des États-Unis');
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(network.asked, isNotEmpty);
    expect(
      linesOf(tester, page),
      contains(r'80,00 € environ, estimé à 1 € = 1,2500 $US'),
    );
  });

  testWidgets('the money that pays can be chosen', (tester) async {
    await open(tester, ledger: fillShort);
    await price(tester, '10');
    // Short already: it says by how much more.
    expect(says('Il manquerait 728,00 €'), findsOneWidget);
    expect(says('-718,00 €'), findsOneWidget);
    expect(find.text('Payé avec'), findsOneWidget);
    await tapAndSettle(tester, chip('Dinar tunisien'));
    expect(says('Aucun taux connu entre'), findsOneWidget);
  });

  testWidgets('it can be planned, and then it is counted once', (tester) async {
    final store = await open(tester);
    await price(tester, '120');
    await on(tester, '20');
    await tapAndSettle(tester, find.text('Prévoir cet achat'));
    final form = find.byType(SeriesForm);
    expect(
      linesOf(tester, form),
      containsAllInOrder(['120,00 €', 'Euro', 'Mercredi 20 janvier 2027']),
    );
    await tester.enterText(find.byType(TextField).first, 'Vélo');
    await tester.pump();
    await save(tester);
    expect(form, findsNothing);
    expect(page, findsNothing);
    final planned = (await readLedger(
      tester,
      store.series.watch(testDay).first,
    )).singleWhere((one) => one.facts.name == 'Vélo' || one.payee == 'Vélo');
    final terms = planned.series.terms.single;
    expect(terms.recurrence, isA<Once>());
    expect(
      (terms.price, planned.dates.single.day),
      (Money(12000, Currency.of('EUR')), Day(2027, 1, 20)),
    );
    // The page that opened the first one counts it from now on.
    expect(linesOf(tester, find.byType(ListView)), contains('458,60 €'));
  });

  testWidgets('leaving its form keeps the purchase that was tried', (
    tester,
  ) async {
    await open(tester);
    await price(tester, '120');
    await tapAndSettle(tester, find.text('Prévoir cet achat'));
    await tapAndSettle(tester, find.byType(CloseButton));
    expect(linesOf(tester, page), contains('338,60 €'));
  });
}

Future<void> _withoutRate(Store store) async {
  await fillAhead(store);
  final account = (await store.accounts.watchBalances(testDay).first).first;
  await store.series.create(
    (
      kind: SeriesKind.bill,
      name: 'Dakar',
      categoryId: null,
      isAutopay: true,
      noticeDays: null,
      commitmentEndsOn: null,
      plannedEndOn: null,
      isReminderOn: false,
      leadDays: 3,
      isCountedOn: true,
      isEstimateCounted: true,
      isUseAsked: true,
    ),
    (
      first: Day(2026, 12, 25),
      recurrence: const Once(),
      price: Money(90000, Currency.of('XOF')),
      accountId: account.account.id!,
      toAccountId: null,
      payee: 'Dakar',
      isAmountVariable: false,
      careful: null,
      isChargeUnknown: false,
      trial: null,
    ),
    testChange(),
  );
}

Future<void> _withRate(Store store) async {
  await fillAhead(store);
  final day = Day(2026, 12, 18);
  await store.rates.keep([
    DatedRate(
      day: day,
      rate: FxRate(
        base: Currency.of('EUR'),
        quote: Currency.of('TND'),
        value: Decimal.parse('3.3353'),
        day: day,
        provider: FxProvider.bct,
      ),
    ),
  ], testChange());
}
