import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations_fr.dart';
import 'package:expense_manager/ui/accounts/accounts_screen.dart';
import 'package:expense_manager/ui/accounts/check_screen.dart';
import 'package:expense_manager/ui/budget/budget_screen.dart';
import 'package:expense_manager/ui/home_screen.dart';
import 'package:expense_manager/ui/reminders/reminder_tile.dart';
import 'package:expense_manager/ui/reminders/reminders_screen.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:expense_manager/ui/zakat/zakat_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../phone.dart';
import '../reminders/bills.dart';
import '../reminders/fake_reminders.dart';
import 'screens.dart';
import 'steps.dart';

const _tall = Size(412, 4000);

/// The choices of the reminders, those to come, and those that may have been
/// missed (`OBL-003`, `ENG-012`).
void main() {
  final texts = AppLocalizationsFr();
  final due = Day(2027, 1, 5);
  late FakeReminders phone;
  late DateTime now;
  setUp(() {
    phone = FakeReminders();
    now = testNow;
  });

  Future<Store> show(
    WidgetTester tester, {
    Future<void> Function(Store, String bank)? bills,
  }) => showApp(
    tester,
    reminders: phone,
    clock: () => now,
    phone: _tall,
    ledger: (store) async {
      final bank = await oneBank(store);
      await (bills?.call(store, bank) ?? remindedBill(store, bank, due));
    },
  );

  Future<Store> open(
    WidgetTester tester, {
    Future<void> Function(Store, String bank)? bills,
  }) async {
    final store = await show(tester, bills: bills);
    await openSetting(tester, Icons.notifications_outlined);
    expect(find.byType(RemindersScreen), findsOneWidget);
    return store;
  }

  Future<void> work(WidgetTester tester) async {
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  /// The hours of what the phone holds.
  Set<(int, int)> hours() => {
    for (final one in phone.held.values)
      if (one.at.toLocal() case final at) (at.hour, at.minute),
  };

  Future<void> choose(
    WidgetTester tester,
    String title,
    String hour,
    String minute,
  ) async {
    await tapAndSettle(tester, find.text(title));
    await tapAndSettle(tester, find.byIcon(Icons.keyboard_outlined));
    final fields = find.descendant(
      of: find.byType(TimePickerDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.first, hour);
    await tester.enterText(fields.last, minute);
    await tapAndSettle(tester, find.text('OK'));
    await work(tester);
  }

  group('the page', () {
    testWidgets('lists the next ones, and opens what they are about', (
      tester,
    ) async {
      await open(tester);
      final lines = find.byType(ReminderTile);
      expect(linesOf(tester, lines.first), [
        'Énergie',
        'À payer le mardi 5 janvier.',
        '-84,50 €',
      ]);
      expect(find.text('Le samedi 2 janvier à 09:00'), findsOneWidget);
      expect(find.text('Le mardi 5 janvier à 09:00'), findsOneWidget);
      await tapAndSettle(tester, lines.first);
      expect(find.text(texts.reminderLater), findsOneWidget);
      expect(find.text(texts.seriesPaid), findsOneWidget);
    });

    testWidgets('says that a limit will not last, once asked to', (
      tester,
    ) async {
      final store = await open(tester, bills: shortLimit);
      expect(find.byType(ReminderTile), findsNothing);
      final line = find.widgetWithText(SwitchListTile, texts.reminderKindPace);
      expect(tester.widget<SwitchListTile>(line).value, isFalse);
      await tapAndSettle(tester, line);
      await work(tester);
      expect(tester.widget<SwitchListTile>(line).value, isTrue);
      expect(find.text('Le mercredi 23 décembre à 09:00'), findsOneWidget);
      expect(linesOf(tester, find.byType(ReminderTile)), [
        'Courses',
        'Au rythme de ce mois, la limite sera atteinte le samedi 26 décembre.',
      ]);
      expect(phone.held.values.single.title, 'Courses');
      await tapAndSettle(tester, find.byType(ReminderTile));
      expect(find.byType(BudgetScreen), findsOneWidget);
      await tapAndSettle(tester, find.byType(BackButton));
      await tapAndSettle(tester, line);
      await work(tester);
      expect(phone.held, isEmpty);
      expect(
        (await readLedger(
          tester,
          store.settings.watchAll().first,
        )).containsKey(SettingKey.remindersOff),
        isFalse,
      );
    });

    testWidgets('says which money is to use before a day', (tester) async {
      await open(
        tester,
        bills: (store, _) => giftCard(store, Day(2027, 1, 20)),
      );
      final line = find.widgetWithText(
        SwitchListTile,
        texts.reminderKindExpires,
      );
      expect(tester.widget<SwitchListTile>(line).value, isTrue);
      const lastDay =
          'Dernier jour pour utiliser cet argent : mercredi 20 janvier. '
          'Utilisez-le, ou vérifiez s’il peut être gardé après.';
      const dayAfter =
          'Cet argent était utilisable jusqu’au mercredi 20 janvier. '
          'Qu’est-il devenu ?';
      expect(linesOf(tester, find.byType(ReminderTile)), [
        'Amazon',
        lastDay,
        '40,00 €',
        // The day after, in case it was not used.
        'Amazon',
        dayAfter,
        '40,00 €',
      ]);
      await tapAndSettle(tester, find.byType(ReminderTile).first);
      expect(find.byType(AccountScreen), findsOneWidget);
    });

    testWidgets('says that a lunar year ends, and opens its page', (
      tester,
    ) async {
      await open(tester, bills: (store, _) => lunarYear(store));
      const ends =
          'Elle s’achève le samedi 26 décembre. '
          'Le détail est dans l’application.';
      expect(linesOf(tester, find.byType(ReminderTile)), [
        'Une année lunaire est complète',
        ends,
      ]);
      await tapAndSettle(tester, find.byType(ReminderTile));
      expect(find.byType(ZakatScreen), findsOneWidget);
      await tapAndSettle(tester, find.byType(BackButton));
      final line = find.widgetWithText(SwitchListTile, texts.reminderKindLunar);
      await findAndTap(tester, line);
      await work(tester);
      expect(phone.held, isEmpty);
    });

    testWidgets('says that accounts are to be checked, and opens their page', (
      tester,
    ) async {
      await open(tester, bills: (store, _) => accountToCheck(store));
      expect(linesOf(tester, find.byType(ReminderTile).first), [
        'Vérifiez vos comptes',
        'L’application dit-elle la même chose que votre banque ?',
      ]);
      await tapAndSettle(tester, find.byType(ReminderTile).first);
      expect(find.byType(CheckScreen), findsOneWidget);
      await tapAndSettle(tester, find.byType(BackButton));
      await findAndTap(
        tester,
        find.widgetWithText(SwitchListTile, texts.reminderKindAccounts),
      );
      await work(tester);
      expect(phone.held, isEmpty);
    });

    testWidgets('says which card is to be used, with a switch', (tester) async {
      await open(tester, bills: (store, _) => cardToUse(store));
      expect(linesOf(tester, find.byType(ReminderTile).first), [
        'En ligne',
        // What it costs is on the page of the account.
        'Aucun paiement par carte noté en décembre.',
      ]);
      await tapAndSettle(tester, find.byType(ReminderTile).first);
      expect(find.byType(AccountScreen), findsOneWidget);
      await tapAndSettle(tester, find.byType(BackButton));
      final line = find.widgetWithText(SwitchListTile, texts.reminderKindCard);
      await findAndTap(tester, line);
      await work(tester);
      expect(phone.held, isEmpty);
    });

    testWidgets('says that there is none', (tester) async {
      await open(tester, bills: (_, _) async {});
      expect(
        find.text('Aucun rappel n’est prévu dans les 60 prochains jours.'),
        findsOneWidget,
      );
    });

    testWidgets('shows ten, and the others when asked', (tester) async {
      await open(
        tester,
        bills: (store, bank) async {
          for (final name in [
            'Eau',
            'Gaz',
            'Internet',
            'Loyer',
            'Taxe',
            'Vélo',
          ]) {
            await remindedBill(store, bank, due, payee: name);
          }
        },
      );
      expect(find.byType(ReminderTile), findsNWidgets(10));
      // Two moments, whatever the number of bills.
      expect(find.textContaining('à 09:00'), findsNWidgets(2));
      await tapAndSettle(tester, find.text('Afficher 2 autres'));
      expect(find.byType(ReminderTile), findsNWidgets(12));
    });

    testWidgets('moves them all to another hour', (tester) async {
      await open(tester);
      expect(hours(), {(9, 0)});
      await choose(tester, texts.reminderHour, '18', '30');
      expect(find.text('18:30'), findsOneWidget);
      expect(hours(), {(18, 30)});
    });

    testWidgets('keeps two choices that are made one after the other', (
      tester,
    ) async {
      final store = await open(tester);
      final kinds = find.byType(SwitchListTile);
      await tester.scrollUntilVisible(find.text(texts.reminderKindMissed), 200);
      await tester.pumpAndSettle();
      final before = await readLedger(tester, store.reminders.choices());
      expect(before.rules.off, {ReminderKind.pace, ReminderKind.accounts});
      // Before the first one is written.
      for (final title in [texts.reminderKindDue, texts.reminderKindMissed]) {
        await tester.tap(find.ancestor(of: find.text(title), matching: kinds));
      }
      await work(tester);
      final after = await readLedger(tester, store.reminders.choices());
      expect(after.rules.off, {
        ReminderKind.pace,
        ReminderKind.accounts,
        ReminderKind.due,
        ReminderKind.missed,
      });
    });

    testWidgets('says when an hour is a quiet one', (tester) async {
      await open(tester);
      await choose(tester, texts.reminderHour, '07', '15');
      expect(
        says('Cette heure est calme : ils arrivent à 08:00.'),
        findsOneWidget,
      );
      expect(hours(), {(8, 0)});
      await choose(tester, texts.quietTo, '07', '00');
      expect(says('Cette heure est calme'), findsNothing);
      expect(hours(), {(7, 15)});
    });

    testWidgets('lets them ring at any hour', (tester) async {
      await open(tester);
      await choose(tester, texts.reminderHour, '23', '00');
      expect(hours(), {(8, 0)});
      await tapAndSettle(tester, find.text(texts.quietHours));
      await work(tester);
      expect(find.text(texts.quietFrom), findsNothing);
      expect(hours(), {(23, 0)});
      await tapAndSettle(tester, find.text(texts.quietHours));
      await work(tester);
      expect(find.text(texts.quietFrom), findsOneWidget);
      expect(hours(), {(8, 0)});
    });

    testWidgets('a kind that is switched off is not announced', (tester) async {
      await open(tester);
      expect(find.byType(ReminderTile), findsNWidgets(2));
      await tapAndSettle(tester, find.text(texts.reminderKindDue));
      await work(tester);
      // Whether it will be absent is not known yet.
      expect(find.byType(ReminderTile), findsNothing);
      expect(phone.held.values.single.body, contains('absent'));
      await tapAndSettle(tester, find.text(texts.reminderKindMissed));
      await work(tester);
      expect(phone.held, isEmpty);
      await tapAndSettle(tester, find.text(texts.reminderKindDue));
      await work(tester);
      expect(phone.held, hasLength(2));
    });

    testWidgets('the amount is said when the user wants it, and the app does '
        'not hide it', (tester) async {
      await open(tester);
      bool saysAmount() =>
          phone.held.values.any((one) => one.body.contains('84,50'));
      expect(saysAmount(), isFalse);
      await tapAndSettle(tester, find.text(texts.reminderAmounts));
      await work(tester);
      expect(saysAmount(), isTrue);
      expect(find.text(texts.reminderAmountsNote), findsOneWidget);
      await tapAndSettle(tester, find.byType(BackButton));
      await findAndTap(tester, find.text(texts.hideAmounts));
      await work(tester);
      expect(saysAmount(), isFalse);
      await findAndTap(tester, find.text(texts.remindersTitle));
      expect(find.text(texts.reminderAmountsHidden), findsOneWidget);
    });
  });

  group('a phone that shows none', () {
    testWidgets('is said, and asked again', (tester) async {
      phone
        ..allowance = (toShow: false, isExact: true)
        ..answer = (toShow: true, isExact: true);
      await open(tester);
      expect(find.text(texts.remindersRefused), findsOneWidget);
      // The list is there all the same.
      expect(find.byType(ReminderTile), findsNWidgets(2));
      await tapAndSettle(tester, find.text(texts.remindersAllow));
      expect(phone.told, contains('ask to show'));
      expect(phone.told, isNot(contains('settings')));
      expect(find.text(texts.remindersRefused), findsNothing);
    });

    testWidgets('and asks no more: its own page opens', (tester) async {
      phone.allowance = (toShow: false, isExact: true);
      await open(tester);
      await tapAndSettle(tester, find.text(texts.remindersAllow));
      expect(phone.told, containsAllInOrder(['ask to show', 'settings']));
      // The user comes back from it.
      phone.allowance = (toShow: true, isExact: true);
      tester.binding
        ..handleAppLifecycleStateChanged(.inactive)
        ..handleAppLifecycleStateChanged(.resumed);
      await work(tester);
      expect(find.text(texts.remindersRefused), findsNothing);
    });

    testWidgets('one that does not keep to the hour is said too', (
      tester,
    ) async {
      phone
        ..allowance = (toShow: true, isExact: false)
        ..answer = (toShow: true, isExact: true);
      await open(tester);
      expect(find.text(texts.remindersLate), findsOneWidget);
      await tapAndSettle(tester, find.text(texts.remindersAllow));
      expect(phone.told, contains('ask to be exact'));
      expect(find.text(texts.remindersLate), findsNothing);
    });

    testWidgets('is said where the bills are, and nowhere else', (
      tester,
    ) async {
      phone.allowance = (toShow: false, isExact: true);
      await show(tester);
      expect(find.text(texts.remindersRefused), findsNothing);
      await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
      await tapAndSettle(tester, find.text(texts.remindersRefused));
      expect(find.byType(RemindersScreen), findsOneWidget);
    });

    testWidgets('matters to nobody without a reminder', (tester) async {
      phone.allowance = (toShow: false, isExact: true);
      await show(
        tester,
        bills: (store, bank) async {
          await store.reminders.choose((
            rules: const ReminderRules(off: {.due, .missed, .accounts}),
            showsAmounts: false,
          ), now: testNow.toUtc());
          await remindedBill(store, bank, due);
        },
      );
      await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
      expect(find.text(texts.remindersRefused), findsNothing);
    });
  });

  group('"You may have missed"', () {
    /// The hour of the first one passes, and the phone showed nothing.
    Future<Store> miss(
      WidgetTester tester, {
      Future<void> Function(Store, String bank)? bills,
    }) async {
      phone.allowance = (toShow: false, isExact: true);
      final store = await show(tester, bills: bills);
      expect(find.byType(ReminderTile), findsNothing);
      now = DateTime(2027, 1, 2, 12);
      tester.binding
        ..handleAppLifecycleStateChanged(.inactive)
        ..handleAppLifecycleStateChanged(.resumed);
      await work(tester);
      await work(tester);
      return store;
    }

    testWidgets('lists what is still to do, until the user has seen it', (
      tester,
    ) async {
      await miss(tester);
      expect(find.text(texts.missedTitle), findsOneWidget);
      expect(linesOf(tester, find.byType(ReminderTile)), [
        'Énergie',
        'À payer le mardi 5 janvier.',
        '-84,50 €',
      ]);
      await tapAndSettle(tester, find.text(texts.missedClose));
      expect(find.text(texts.missedTitle), findsNothing);
    });

    testWidgets('goes with what was paid', (tester) async {
      await miss(tester);
      await tapAndSettle(tester, find.byType(ReminderTile));
      await tapAndSettle(tester, find.text(texts.seriesPaid));
      expect(find.byType(HomeView), findsOneWidget);
      expect(find.text(texts.missedTitle), findsNothing);
    });

    testWidgets('opens the page of a trial that ends', (tester) async {
      await miss(
        tester,
        bills: (store, bank) => remindedBill(
          store,
          bank,
          Day(2027, 2, 20),
          payee: 'Séries',
          kind: .subscription,
          trial: (endsOn: due, price: Money(0, Currency.of('EUR'))),
        ),
      );
      await tapAndSettle(tester, find.text('Séries').first);
      expect(find.byType(SeriesScreen), findsOneWidget);
    });

    testWidgets('shows three, and the others when asked', (tester) async {
      await miss(
        tester,
        bills: (store, bank) async {
          for (final name in ['Eau', 'Gaz', 'Internet', 'Loyer', 'Taxe']) {
            await remindedBill(store, bank, due, payee: name);
          }
        },
      );
      expect(find.byType(ReminderTile), findsNWidgets(3));
      await tapAndSettle(tester, find.text('Afficher 2 autres'));
      expect(find.byType(ReminderTile), findsNWidgets(5));
      await tapAndSettle(tester, find.text(texts.missedClose));
      expect(find.byType(ReminderTile), findsNothing);
    });
  });
}
