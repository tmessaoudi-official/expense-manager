import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations_fr.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/phone_reminders.dart';
import 'package:expense_manager/ui/accounts/accounts_screen.dart';
import 'package:expense_manager/ui/accounts/check_screen.dart';
import 'package:expense_manager/ui/budget/budget_screen.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/series/series_form.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:expense_manager/ui/zakat/zakat_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../lock/fake_lock.dart';
import '../phone.dart';
import '../reminders/bills.dart';
import '../reminders/fake_reminders.dart';
import 'screens.dart';
import 'steps.dart';

final _none = Money(0, Currency.of('EUR'));

/// The user comes by a reminder, or by one of its buttons (`OBL-003`).
void main() {
  late FakeReminders phone;
  late DateTime now;
  setUp(() {
    phone = FakeReminders();
    now = testNow;
  });

  final due = Day(2027, 1, 5);

  Future<Store> open(
    WidgetTester tester, {
    Future<void> Function(Store, String bank)? bills,
    TestLock? lock,
  }) {
    Future<void> fill(Store store) async {
      final bank = await oneBank(store);
      await (bills?.call(store, bank) ?? remindedBill(store, bank, due));
    }

    return showApp(
      tester,
      reminders: phone,
      clock: () => now,
      ledger: lock?.on(ledger: fill) ?? fill,
      overrides: lock?.overrides ?? const [],
    );
  }

  /// Touches the one that says [body].
  Future<void> touch(
    WidgetTester tester,
    String body, [
    ReminderButton? button,
  ]) async {
    final one = phone.held.values.firstWhere((one) => one.body.contains(body));
    phone.tap!((mark: one.mark, button: button));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  Future<DueDate> date(WidgetTester tester, Store store) async =>
      (await readLedger(
        tester,
        store.series.watch(testDay).first,
      )).single.dates.singleWhere((date) => date.day == due);

  testWidgets('a touch shows the bill, and what to say of the date', (
    tester,
  ) async {
    await open(tester);
    await touch(tester, 'À payer');
    expect(find.byType(SeriesScreen), findsOneWidget);
    expect(find.text('Me le rappeler plus tard'), findsOneWidget);
    expect(find.text('Payé'), findsOneWidget);
  });

  testWidgets('a touch on money to use shows its account', (tester) async {
    await open(tester, bills: (store, _) => giftCard(store, Day(2027, 1, 20)));
    await touch(tester, 'Dernier jour pour utiliser');
    expect(find.byType(AccountScreen), findsOneWidget);
    expect(says('40,00 € à utiliser jusqu’au 20 janv. 2027'), findsOneWidget);
  });

  testWidgets('"paid" writes it, and that is taken back', (tester) async {
    final store = await open(tester);
    await touch(tester, 'À payer', .paid);
    expect((await date(tester, store)).isOpen, isFalse);
    expect(await entries(tester, store), hasLength(1));
    await tapAndSettle(tester, find.text('Annuler'));
    expect((await date(tester, store)).isOpen, isTrue);
  });

  testWidgets('"paid" a second time writes nothing more', (tester) async {
    final store = await open(tester);
    final one = phone.held.values.first;
    await touch(tester, 'À payer', .paid);
    phone.tap!((mark: one.mark, button: .paid));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(await entries(tester, store), hasLength(1));
  });

  testWidgets('"tomorrow" brings it back the day after, unless that is taken '
      'back', (tester) async {
    await open(tester);
    Set<Day> days() => {
      for (final one in phone.held.values) dayOf(one.at.toLocal()),
    };
    // Its hour comes: three days before.
    final first = phone.held.values.firstWhere(
      (one) => dayOf(one.at.toLocal()) == Day(2027, 1, 2),
    );
    now = first.at.toLocal().add(const Duration(minutes: 5));
    phone
      ..show(first.number)
      ..tap!((mark: first.mark, button: .tomorrow));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.text('Rappel remis au 3 janv.'), findsOneWidget);
    expect(days(), contains(Day(2027, 1, 3)));
    expect(phone.tray, isEmpty);
    await tapAndSettle(tester, find.text('Annuler'));
    await letLedgerWork(tester);
    expect(days(), isNot(contains(Day(2027, 1, 3))));
  });

  testWidgets('an amount that is asked for is typed next', (tester) async {
    final store = await open(
      tester,
      bills: (store, bank) => remindedBill(store, bank, due, isVariable: true),
    );
    await touch(tester, 'Quel est le montant', .amount);
    expect(find.byType(EntryScreen), findsOneWidget);
    await save(tester);
    expect((await date(tester, store)).charged, isNotNull);
  });

  testWidgets('"not paid" asks again the day after', (tester) async {
    await open(
      tester,
      bills: (store, bank) => remindedBill(store, bank, due, isVariable: true),
    );
    final one = phone.held.values.firstWhere(
      (one) => one.body.contains('Quel est le montant'),
    );
    now = one.at.toLocal().add(const Duration(minutes: 5));
    phone
      ..show(one.number)
      ..tap!((mark: one.mark, button: .notPaid));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.text('La question revient demain'), findsOneWidget);
    expect(phone.tray, isEmpty);
    expect({
      for (final one in phone.held.values) dayOf(one.at.toLocal()),
    }, contains(due.addDays(1)));
  });

  testWidgets('what a button did is said over the form that is open', (
    tester,
  ) async {
    final store = await open(tester);
    await add(tester);
    await touch(tester, 'À payer', .paid);
    expect((await date(tester, store)).isOpen, isFalse);
    expect(find.byType(AlertDialog), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    expect((await date(tester, store)).isOpen, isTrue);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(EntryScreen), findsOneWidget);
  });

  testWidgets('an amount typed from a button is said over the form that is '
      'open', (tester) async {
    final store = await open(
      tester,
      bills: (store, bank) => remindedBill(store, bank, due, isVariable: true),
    );
    await add(tester);
    await touch(tester, 'Quel est le montant', .amount);
    expect(find.byType(EntryScreen, skipOffstage: false), findsNWidgets(2));
    await save(tester);
    expect((await date(tester, store)).charged, isNotNull);
    expect(find.byType(AlertDialog), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    expect((await date(tester, store)).charged, isNull);
    expect(find.byType(EntryScreen), findsOneWidget);
  });

  testWidgets('an older form of a series does not undo what a button said', (
    tester,
  ) async {
    final store = await open(
      tester,
      bills: (store, bank) => remindedBill(
        store,
        bank,
        Day(2027, 1, 20),
        kind: .subscription,
        trial: (endsOn: Day(2027, 1, 20), price: _none),
      ),
    );
    await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
    await tapAndSettle(tester, find.text('Énergie').last);
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    expect(find.byType(SeriesForm), findsOneWidget);
    // Its reminder leads to the same series, over the form.
    final leaving = Day(2027, 1, 18);
    await readLedger(tester, () async {
      final [one] = await store.series.all(testDay);
      return await store.series.planEnd(one.id, leaving, testChange());
    }());
    Future<Day?> planned() async => (await readLedger(
      tester,
      store.series.all(testDay),
    )).single.facts.plannedEndOn;
    await save(tester);
    expect(find.text(AppLocalizationsFr().formMovedOn), findsOneWidget);
    expect(find.byType(SeriesForm), findsOneWidget);
    expect(await planned(), leaving);
  });

  testWidgets('an older form of a series is still good when only a date was '
      'paid', (tester) async {
    final store = await open(tester);
    await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
    await tapAndSettle(tester, find.text('Énergie').last);
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    await touch(tester, 'À payer', .paid);
    // What was paid is said over the form.
    await tapAndSettle(tester, find.text(AppLocalizationsFr().done));
    Future<Followed> of() async =>
        (await readLedger(tester, store.series.all(testDay))).single;
    expect((await of()).next!.day, Day(2028, 1, 5));
    final name = find.widgetWithText(
      TextField,
      'Pour distinguer deux contrats chez le même.',
    );
    await findAndTap(tester, find.text(AppLocalizationsFr().moreFields));
    await tester.ensureVisible(name);
    await tester.pumpAndSettle();
    await tester.enterText(name, 'Maison');
    await tester.pump();
    await save(tester);
    expect(find.byType(SeriesForm), findsNothing);
    expect((await of()).facts.name, 'Maison');
    expect((await of()).next!.day, Day(2028, 1, 5));
    expect(await entries(tester, store), hasLength(1));
  });

  testWidgets('a series that is deleted over an open form can be brought '
      'back', (tester) async {
    final store = await open(tester);
    await add(tester);
    await touch(tester, 'À payer');
    final delete = find.text('Supprimer cette échéance');
    // What to say of the date comes first.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tapAndSettle(tester, delete);
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(await readLedger(tester, store.series.all(testDay)), isEmpty);
    expect(find.byType(EntryScreen), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    await tapAndSettle(tester, find.text('Annuler'));
    await letLedgerWork(tester);
    expect(await readLedger(tester, store.series.all(testDay)), hasLength(1));
  });

  testWidgets('what goes wrong after a page is gone is said over the form that '
      'is open', (tester) async {
    await open(tester);
    await add(tester);
    // What is asked once a page closed has no page of its own.
    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    await tryToSave(navigator.context, () => throw StateError('full'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(AppLocalizationsFr().notSaved), findsOneWidget);
  });

  testWidgets('what a button could not write is said over the form that is '
      'open', (tester) async {
    final store = await open(tester);
    await tester.runAsync(
      () => breakLedger(
        store,
        'CREATE TRIGGER full BEFORE INSERT ON snooze '
        "BEGIN SELECT RAISE(ABORT, 'full'); END",
      ),
    );
    await add(tester);
    await touch(tester, 'À payer', .tomorrow);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(AppLocalizationsFr().notSaved), findsOneWidget);
  });

  testWidgets('a contract is left from its own reminder', (tester) async {
    await open(
      tester,
      bills: (store, bank) => remindedBill(
        store,
        bank,
        Day(2027, 3, 20),
        kind: .subscription,
        plannedEndOn: Day(2027, 1, 20),
      ),
    );
    await touch(tester, 'Vous aviez prévu', .ended);
    expect(find.byType(SeriesScreen), findsOneWidget);
    expect(find.text('Un autre jour…'), findsOneWidget);
  });

  testWidgets('a limit that will not last opens the budget', (tester) async {
    await open(
      tester,
      bills: (store, bank) async {
        await shortLimit(store, bank);
        await askForLimits(store);
      },
    );
    await touch(tester, 'la limite sera atteinte');
    expect(find.byType(BudgetScreen), findsOneWidget);
  });

  testWidgets('a lunar year that ends opens zakat', (tester) async {
    await open(tester, bills: (store, _) => lunarYear(store));
    await touch(tester, 'Elle s’achève le samedi 26 décembre');
    expect(find.byType(ZakatScreen), findsOneWidget);
  });

  testWidgets('accounts to check open their page', (tester) async {
    await open(tester, bills: (store, _) => accountToCheck(store));
    await touch(tester, 'la même chose que votre banque');
    expect(find.byType(CheckScreen), findsOneWidget);
  });

  testWidgets('a card to use opens its account', (tester) async {
    await open(tester, bills: (store, _) => cardToUse(store));
    await touch(tester, 'noté en décembre');
    expect(find.byType(AccountScreen), findsOneWidget);
    expect(find.text('Déjà fait ce mois-ci'), findsOneWidget);
  });

  testWidgets('a bill that is gone is said to be gone', (tester) async {
    final store = await open(tester);
    final one = phone.held.values.first;
    final [of] = await readLedger(tester, store.series.watch(testDay).first);
    await readLedger(tester, store.series.delete(of.id, testChange()));
    phone.tap!((mark: one.mark, button: .paid));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SeriesScreen), findsNothing);
    expect(await entries(tester, store), isEmpty);
  });

  testWidgets('nothing is shown or written before the lock opens', (
    tester,
  ) async {
    final lock = TestLock();
    final store = await open(tester, lock: lock);
    await touch(tester, 'À payer', .paid);
    expect((await date(tester, store)).isOpen, isTrue);
    await tapPin(tester, 'Ouvrir');
    await waitFor(tester, find.text('Annuler'));
    expect((await date(tester, store)).isOpen, isFalse);
  });

  testWidgets('each one touched before the lock opens is answered', (
    tester,
  ) async {
    final lock = TestLock();
    final store = await open(
      tester,
      lock: lock,
      bills: (store, bank) async {
        await remindedBill(store, bank, due);
        await remindedBill(store, bank, due, payee: 'Eau');
      },
    );
    for (final payee in ['Énergie', 'Eau']) {
      final one = phone.held.values.firstWhere((one) => one.title == payee);
      phone.tap!((mark: one.mark, button: .paid));
    }
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(await entries(tester, store), isEmpty);
    await tapPin(tester, 'Ouvrir');
    await waitFor(tester, find.text('Annuler'));
    await letLedgerWork(tester);
    expect(await entries(tester, store), hasLength(2));
  });

  testWidgets('what Android brings back was answered', (tester) async {
    // It gives the app again what had started it, days later.
    late String mark;
    final store = await open(
      tester,
      bills: (store, bank) async {
        await remindedBill(store, bank, due);
        final given = await store.reminders.settle((
          waiting: const {},
          shown: const {},
        ), testChange());
        final one = given.waiting.first;
        await store.reminders.open(one.id, now: now);
        mark = '${one.id}|0|exact';
        phone.launchedBy = (mark: mark, button: .paid);
      },
    );
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(await entries(tester, store), isEmpty);
    expect(find.byType(SeriesScreen), findsNothing);
  });

  testWidgets('"later" is asked from the page of a date', (tester) async {
    await open(tester);
    await touch(tester, 'À payer');
    await tapAndSettle(tester, find.text('Me le rappeler plus tard'));
    expect(says('Mercredi 23 décembre'), findsOneWidget);
    await tapAndSettle(tester, says('Mercredi 23 décembre'));
    expect(find.textContaining('Rappel remis'), findsOneWidget);
  });
}
