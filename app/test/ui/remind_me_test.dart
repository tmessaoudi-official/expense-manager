import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations_fr.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../phone.dart';
import '../reminders/bills.dart';
import '../reminders/fake_reminders.dart';
import 'screens.dart';
import 'steps.dart';

const _tall = Size(412, 4000);

/// "Remind me", on what comes back (`OBL-003`).
void main() {
  final texts = AppLocalizationsFr();
  final due = Day(2027, 1, 5);
  late FakeReminders phone;
  setUp(() => phone = FakeReminders());

  Future<Store> open(
    WidgetTester tester, {
    Future<void> Function(Store, String bank)? bills,
  }) async {
    final store = await showApp(
      tester,
      reminders: phone,
      phone: _tall,
      ledger: (store) async {
        final bank = await oneBank(store);
        await bills?.call(store, bank);
      },
    );
    await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
    return store;
  }

  /// A new bill, up to its last question.
  Future<void> fill(WidgetTester tester) async {
    await tapAndSettle(tester, find.text(texts.seriesAdd));
    await tester.enterText(find.byType(TextField).first, 'Agence');
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text(texts.limitAmount));
    await answer(tester, '640');
    await tapAndSettle(tester, find.text(texts.seriesNextDate));
    await tapAndSettle(tester, find.text('31'));
    await tapAndSettle(tester, find.text('OK'));
  }

  Future<SeriesFacts> facts(WidgetTester tester, Store store) async =>
      (await readLedger(
        tester,
        store.series.watch(testDay).first,
      )).single.facts;

  bool isOn(WidgetTester tester, String title) => tester
      .widget<SwitchListTile>(find.widgetWithText(SwitchListTile, title))
      .value;

  group('a new one', () {
    testWidgets('paid by hand is announced three days before', (tester) async {
      final store = await open(tester);
      await fill(tester);
      expect(isOn(tester, texts.seriesRemind), isTrue);
      expect(
        tester
            .widget<ChoiceChip>(
              find.widgetWithText(ChoiceChip, '3 jours avant'),
            )
            .selected,
        isTrue,
      );
      await save(tester);
      await letLedgerWork(tester);
      final kept = await facts(tester, store);
      expect((kept.isReminderOn, kept.leadDays), (true, 3));
      expect(phone.held, isNotEmpty);
      expect(says('avec rappel'), findsOneWidget);
    });

    testWidgets('is announced when the user says', (tester) async {
      final store = await open(tester);
      await fill(tester);
      expect(find.text(texts.seriesRemindAgain), findsOneWidget);
      await tapAndSettle(tester, chip('Le jour même'));
      expect(find.text(texts.seriesRemindAgain), findsNothing);
      await save(tester);
      expect((await facts(tester, store)).leadDays, 0);
      await tapAndSettle(tester, find.text('Agence').last);
      expect(find.text('Rappel le jour même'), findsOneWidget);
    });

    testWidgets('charged by itself, its absence is announced all the same', (
      tester,
    ) async {
      phone.allowance = (toShow: false, isExact: true);
      await open(tester);
      await fill(tester);
      await tapAndSettle(tester, find.text(texts.seriesAutopay));
      await save(tester);
      await waitFor(tester, find.text(texts.remindersAsk));
    });

    testWidgets('charged by itself is announced when asked only', (
      tester,
    ) async {
      final store = await open(tester);
      await fill(tester);
      await tapAndSettle(tester, find.text(texts.seriesAutopay));
      expect(isOn(tester, texts.seriesRemind), isFalse);
      expect(chip('3 jours avant'), findsNothing);
      await tapAndSettle(tester, find.text(texts.seriesRemind));
      expect(find.text(texts.seriesRemindCharge), findsOneWidget);
      expect(chip('3 jours avant'), findsNothing);
      await save(tester);
      expect((await facts(tester, store)).isReminderOn, isTrue);
      await tapAndSettle(tester, find.text('Agence').last);
      expect(find.text('Rappel la veille'), findsOneWidget);
    });

    testWidgets('of an income asks nothing', (tester) async {
      phone.allowance = (toShow: false, isExact: true);
      await open(tester);
      await tapAndSettle(tester, find.text(texts.seriesAdd));
      await tapAndSettle(tester, chip(texts.kindIncome));
      expect(find.text(texts.seriesRemind), findsNothing);
    });
  });

  testWidgets('what was chosen stays, unless the way it is paid changes', (
    tester,
  ) async {
    final store = await open(
      tester,
      bills: (store, bank) => remindedBill(store, bank, due, isAutopay: true),
    );
    await tapAndSettle(tester, find.text('Énergie').last);
    await tapAndSettle(tester, find.byTooltip(texts.seriesEdit));
    expect(isOn(tester, texts.seriesRemind), isTrue);
    await tapAndSettle(tester, find.text(texts.seriesRemind));
    await tapAndSettle(tester, find.text(texts.seriesAutopay));
    // The answer of the user holds.
    expect(isOn(tester, texts.seriesRemind), isFalse);
    await save(tester);
    final kept = await facts(tester, store);
    expect((kept.isAutopay, kept.isReminderOn), (false, false));
  });

  group('a phone that shows none yet', () {
    setUp(() {
      phone
        ..allowance = (toShow: false, isExact: true)
        ..answer = (toShow: true, isExact: true);
    });

    testWidgets('is asked once the user knows why', (tester) async {
      await open(tester);
      await fill(tester);
      await save(tester);
      expect(find.text(texts.remindersAsk), findsOneWidget);
      expect(phone.told, isNot(contains('ask to show')));
      await tapAndSettle(tester, find.text(texts.remindersAskYes));
      expect(phone.told, contains('ask to show'));
      expect(find.text(texts.remindersRefused), findsNothing);
      // The bill can still be taken back.
      expect(find.text(texts.seriesAdded), findsOneWidget);
      await tapAndSettle(tester, find.text('Annuler'));
      expect(says('Agence'), findsNothing);
    });

    testWidgets('is left alone when the user says later, and the question '
        'does not come back', (tester) async {
      await open(tester);
      await fill(tester);
      await save(tester);
      await tapAndSettle(tester, find.text(texts.remindersAskLater));
      expect(phone.told, isNot(contains('ask to show')));
      expect(find.text(texts.remindersRefused), findsOneWidget);
      await tapAndSettle(tester, find.text('Agence').last);
      await tapAndSettle(tester, find.byTooltip(texts.seriesEdit));
      await tapAndSettle(tester, chip('La veille'));
      await save(tester);
      expect(find.text(texts.remindersAsk), findsNothing);
    });

    testWidgets('is asked for a bill whose absence alone is announced', (
      tester,
    ) async {
      await open(tester);
      await fill(tester);
      await tapAndSettle(tester, find.text(texts.seriesRemind));
      await save(tester);
      expect(find.text(texts.remindersAsk), findsOneWidget);
    });

    testWidgets('is asked once a day to leave is kept', (tester) async {
      await open(
        tester,
        bills: (store, bank) => remindedBill(
          store,
          bank,
          due,
          noticeDays: 10,
          commitmentEndsOn: Day(2027, 3, 1),
        ),
      );
      await tapAndSettle(tester, find.text('Énergie').last);
      await tester.scrollUntilVisible(find.text(texts.seriesPlanToLeave), 200);
      await tapAndSettle(tester, find.text(texts.seriesPlanToLeave));
      expect(find.text(texts.remindersAsk), findsNothing);
      await tapAndSettle(tester, find.text('OK'));
      expect(find.text(texts.seriesPlanKept), findsOneWidget);
      expect(find.text(texts.remindersAsk), findsOneWidget);
    });
  });
}
