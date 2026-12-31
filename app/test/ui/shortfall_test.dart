import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ui/foresight/horizon_screen.dart';
import 'package:expense_manager/ui/foresight/safe_screen.dart';
import 'package:expense_manager/ui/foresight/shortfall_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import '../reminders/fake_reminders.dart';
import 'screens.dart';
import 'steps.dart';

/// A pocket that will run short (`FOR-004`, `SCR-015`). Today is Tuesday 22
/// December 2026.
void main() {
  const tall = Size(412, 3200);
  final page = find.byType(ShortfallScreen);
  const lowest =
      'Au plus bas : -718,00 € le 14 janv. 2027, '
      'après Loyer et avant Employeur';
  final button = find.text('Voir quoi faire');

  Future<Store> short(WidgetTester tester, {FakeReminders? reminders}) =>
      showApp(tester, phone: tall, ledger: fillShort, reminders: reminders);

  testWidgets(
    'the first page says it with the day, the amount and one button',
    (tester) async {
      await short(tester);
      final card = find.byType(HorizonGlance).first;
      expect(
        linesOf(tester, card),
        containsAllInOrder([lowest, 'Voir quoi faire']),
      );
      expect(
        find.descendant(of: card, matching: find.byIcon(Icons.error_outline)),
        findsOneWidget,
      );
      // The dinars are short of nothing.
      expect(button, findsOneWidget);
    },
  );

  testWidgets('its page adds up to what will be missing', (tester) async {
    await short(tester);
    await tapAndSettle(tester, button);
    final lines = linesOf(tester, page);
    expect(
      lines,
      containsAllInOrder([
        'Il manquerait 718,00 € le 14 janv. 2027',
        'Sous zéro le 29 déc., si rien ne change',
        'Touchez un paiement s’il est déjà fait, ou pour le sauter',
      ]),
    );
    // 130,60 - 50,00 - 410,00 - 62,00 - 326,60 = -718,00.
    expect(
      lines,
      containsAllInOrder([
        'Sur vos comptes',
        '130,60 €',
        'Vers : Livret A',
        '-50,00 €',
        'Loyer',
        '-410,00 €',
        'Assurance',
        '-62,00 €',
        'Dépenses habituelles',
        'Pendant 23 jours',
        '-326,60 €',
        'Au plus bas',
        '-718,00 €',
        'Ce qui peut aider',
        '29 déc. · à sauter ou à réduire',
        'Mutuelle',
        '19 déc. · attendu, pas encore arrivé',
        'Dinar tunisien',
        'Jusqu’à 340,000 TND à convertir sans manquer dans les 45 jours',
        '900,000 TND restent en Tunisie',
        'Prochain revenu',
        'Employeur',
      ]),
    );
    // It opens the days that say so.
    await tapAndSettle(tester, find.text('Dinar tunisien'));
    expect(find.byType(HorizonScreen), findsOneWidget);
    // 340,000 and the 900,000 that stay.
    expect(
      linesOf(tester, find.byType(HorizonScreen)),
      contains(contains('1 240,000 TND')),
    );
  });

  testWidgets('dinars that are to be checked can be converted too', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        await fillShort(store);
        await store.series.create(
          (
            kind: SeriesKind.income,
            name: null,
            categoryId: null,
            isAutopay: false,
            noticeDays: null,
            commitmentEndsOn: null,
            plannedEndOn: null,
            isReminderOn: true,
            leadDays: 3,
            isCountedOn: true,
            isEstimateCounted: true,
            isUseAsked: true,
          ),
          (
            first: testDay,
            recurrence: const Once(),
            price: Money(500000, Currency.of('TND')),
            accountId: (await store.accounts.watch().first)
                .firstWhere((one) => one.name == 'Compte Tunis')
                .id!,
            toAccountId: null,
            payee: 'Client',
            isAmountVariable: true,
            careful: null,
            isChargeUnknown: false,
            trial: null,
          ),
          testChange(),
        );
      },
    );
    await tapAndSettle(tester, button);
    // 340,000 and the 500,000 that count until the answer.
    expect(
      linesOf(tester, page),
      containsAllInOrder([
        'Jusqu’à 840,000 TND à convertir sans manquer dans les 45 jours',
        '900,000 TND restent en Tunisie',
      ]),
    );
  });

  testWidgets('money of another currency that it needs itself is not offered', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        await fillShort(store);
        final tnd = Currency.of('TND');
        await store.entries.save([
          Payment(
            accountId: (await store.accounts.watch().first)
                .firstWhere((one) => one.name == 'Compte Tunis')
                .id!,
            // After the days that its own figure looks at.
            day: testDay.addDays(40),
            amount: Money(-1100000, tnd),
            splits: [Split(amount: Money(-1100000, tnd))],
          ),
        ], testChange());
      },
    );
    await tapAndSettle(tester, button);
    // 340,000 + 900,000 - 1 100,000.
    expect(
      linesOf(tester, page),
      contains(
        'Jusqu’à 140,000 TND à convertir sans manquer dans les 45 jours',
      ),
    );
  });

  testWidgets('the reserve of another currency is not offered', (tester) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        await fillShort(store);
        final tnd = Currency.of('TND');
        await store.foresight.keepAside(Money(1000000, tnd), testChange());
      },
    );
    await tapAndSettle(tester, button);
    // 1 240,000 - 1 000,000.
    expect(
      linesOf(tester, page),
      containsAllInOrder([
        'Jusqu’à 240,000 TND à convertir sans manquer dans les 45 jours',
        'Sans la réserve de 1 000,000 TND',
      ]),
    );
  });

  testWidgets('what waits for an income of another currency says so', (
    tester,
  ) async {
    await showApp(
      tester,
      phone: tall,
      ledger: (store) async {
        await fillShort(store);
        final tnd = Currency.of('TND');
        final tunis = (await store.accounts.watch().first)
            .firstWhere((one) => one.name == 'Compte Tunis')
            .id!;
        for (final (kind, who, minor) in [
          (SeriesKind.bill, 'Syndic', 1000000),
          (SeriesKind.income, 'Locataire', 500000),
        ]) {
          await store.series.create(
            (
              kind: kind,
              name: null,
              categoryId: null,
              isAutopay: false,
              noticeDays: null,
              commitmentEndsOn: null,
              plannedEndOn: null,
              isReminderOn: true,
              leadDays: 3,
              isCountedOn: true,
              isEstimateCounted: true,
              isUseAsked: true,
            ),
            (
              first: testDay,
              recurrence: const Yearly(month: 12, day: 22),
              price: Money(minor, tnd),
              accountId: tunis,
              toAccountId: null,
              payee: who,
              isAmountVariable: false,
              careful: null,
              isChargeUnknown: false,
              trial: null,
            ),
            testChange(),
          );
        }
      },
    );
    await tapAndSettle(tester, button);
    // 1 240,000 - 1 000,000: the 500,000 are not there yet.
    final line = find.textContaining('Jusqu’à 240,000');
    expect(line, findsOneWidget);
    await tapAndSettle(tester, line);
    expect(
      linesOf(tester, find.byType(SafeScreen)),
      containsAllInOrder(['Syndic', '-1 000,000 TND', '240,000 TND']),
    );
  });

  testWidgets('a transfer that is skipped is asked for no more', (
    tester,
  ) async {
    await short(tester);
    await tapAndSettle(tester, button);
    await tapAndSettle(tester, find.text('29 déc. · à sauter ou à réduire'));
    await tapAndSettle(tester, find.text('Sauter cette fois'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(page, findsOneWidget);
    expect(
      linesOf(tester, page),
      contains('Il manquerait 668,00 € le 14 janv. 2027'),
    );
    expect(find.textContaining('à sauter ou'), findsNothing);
  });

  testWidgets('what is clear again says so, and the warning goes', (
    tester,
  ) async {
    final store = await short(tester);
    await tapAndSettle(tester, button);
    final eur = Currency.of('EUR');
    final bank = (await readLedger(
      tester,
      store.accounts.watch().first,
    )).first.id!;
    await tester.runAsync(
      () => store.entries.save([
        Payment(
          accountId: bank,
          day: testDay,
          amount: Money(90000, eur),
          splits: [Split(amount: Money(90000, eur))],
        ),
      ], testChange()),
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(
      find.text('Aucun manque prévu dans les 45 prochains jours'),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.byType(BackButton));
    expect(button, findsNothing);
  });

  testWidgets('the reminder names the pocket and opens the page', (
    tester,
  ) async {
    final phone = FakeReminders();
    await short(tester, reminders: phone);
    final one = phone.held.values.firstWhere(
      (one) => one.body.contains('sous zéro'),
    );
    expect(one.title, 'Euro');
    expect(
      one.body,
      'Vos comptes devraient passer sous zéro le mardi 29 décembre.',
    );
    phone.tap!((mark: one.mark, button: null));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(page, findsOneWidget);
  });
}
