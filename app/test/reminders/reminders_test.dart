import 'dart:ui';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/phone_reminders.dart';
import 'package:expense_manager/reminders/reminders.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../phone.dart';
import 'bills.dart';
import 'fake_reminders.dart';

/// What the phone is given to hold, and what comes back from it (`ENG-012`).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Store store;
  late FakeReminders phone;
  late DateTime now;
  late String bank;
  late StartView view;
  late List<Locale> locales;

  setUp(() async {
    store = memoryStore();
    addTearDown(store.close);
    phone = FakeReminders();
    now = testNow;
    view = .ready;
    locales = const [Locale('fr', 'FR')];
    bank = await oneBank(store);
  });

  ProviderContainer app() {
    final container = ProviderContainer(
      overrides: [
        startViewProvider.overrideWith((ref) => view),
        storeProvider.overrideWithValue(store),
        clockProvider.overrideWithValue(() => now),
        phoneRemindersProvider.overrideWithValue(phone),
        phoneLocalesProvider.overrideWithValue(() => locales),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<void> settle(ProviderContainer app) =>
      app.read(reminderKeeperProvider.notifier).settle();

  Future<String> bill(
    Day first, {
    String payee = 'Énergie',
    bool isAutopay = false,
  }) => remindedBill(store, bank, first, payee: payee, isAutopay: isAutopay);

  /// What the ledger tells by itself takes a moment.
  Future<void> waitUntil(bool Function() isSo) async {
    for (var i = 0; i < 200 && !isSo(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(isSo(), isTrue);
  }

  final due = Day(2027, 1, 5);

  test('it holds what comes, with a date and no amount', () async {
    await bill(due);
    await settle(app());
    final [one, ...] = phone.held.values.toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    expect(one.title, 'Énergie');
    expect(one.body, 'À payer le mardi 5 janvier.');
    expect(one.buttons, ReminderButtons.due);
    expect(one.isExact, isTrue);
    expect(one.at.isAfter(now), isTrue);
  });

  test('an amount only when the user wants it, and hides none', () async {
    await bill(due);
    final container = app();
    await store.settings.write(.reminderAmounts, 'yes', now: now);
    await settle(container);
    Iterable<String> bodies() => phone.held.values.map((one) => one.body);
    expect(
      bodies(),
      contains('À payer le mardi 5 janvier\u00a0: 84,50\u00a0€.'),
    );
    await store.settings.write(.amountsHidden, 'yes', now: now);
    await settle(container);
    expect(bodies().where((body) => body.contains('84')), isEmpty);
  });

  test('what is there with an amount goes when amounts are hidden', () async {
    await bill(due);
    await bill(Day(2027, 1, 6), payee: 'Eau');
    final container = app();
    await store.settings.write(.reminderAmounts, 'yes', now: now);
    await settle(container);
    final [first, second, ...] = phone.held.values.toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    // The hour of both came. The phone is late with one of them.
    now = second.at.toLocal().add(const Duration(minutes: 5));
    phone.show(first.number);
    await settle(container);
    expect(phone.tray.keys, [first.number]);
    expect(phone.held.keys, contains(second.number));

    await store.settings.write(.amountsHidden, 'yes', now: now);
    await settle(container);
    expect(phone.tray, isEmpty);
    expect(phone.held.keys, isNot(contains(second.number)));
    expect(phone.held, isNotEmpty);
    // The user may have seen neither.
    await settle(container);
    final missed = await store.reminders.watchMissed(dayOf(now)).first;
    expect(missed.map((one) => one.about), [due, Day(2027, 1, 6)]);
  });

  test('what is there without an amount stays', () async {
    await bill(due);
    final container = app();
    await settle(container);
    final [first, ...] = phone.held.values.toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    now = first.at.toLocal().add(const Duration(minutes: 5));
    phone.show(first.number);
    await store.settings.write(.amountsHidden, 'yes', now: now);
    await settle(container);
    expect(phone.tray.keys, [first.number]);
  });

  test('money that did not come was not to be paid', () async {
    await remindedBill(store, bank, due, kind: .income);
    await settle(app());
    final one = phone.held.values.single;
    expect(one.body, startsWith('Prévu le'));
    expect(one.buttons, ReminderButtons.missedIncome);
    expect(phone.names?.buttons[ReminderButton.received], 'Reçu');
  });

  test('what is right already is left alone', () async {
    await bill(due);
    final container = app();
    await settle(container);
    phone.told.clear();
    await settle(container);
    expect(phone.told, isEmpty);
  });

  test('an app that starts hands all over again', () async {
    await bill(due);
    await settle(app());
    final before = phone.held.length;
    phone.told.clear();
    await settle(app());
    expect(phone.told.where((one) => one == 'hold Énergie'), hasLength(before));
    expect(phone.held, hasLength(before));
  });

  test('it lets go of a bill that is no more', () async {
    final id = await bill(due);
    final container = app();
    await settle(container);
    expect(phone.held, isNotEmpty);
    await store.series.delete(id, testChange());
    await settle(container);
    expect(phone.held, isEmpty);
  });

  test('what it shows goes once it is settled', () async {
    final id = await bill(due);
    final container = app();
    await settle(container);
    final [first, ...] = phone.held.values.toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    now = first.at.toLocal().add(const Duration(minutes: 1));
    phone.show(first.number);
    await settle(container);
    expect(phone.tray, isNotEmpty);
    await store.series.skip(id, due, testChange());
    await settle(container);
    expect(phone.tray, isEmpty);
  });

  test('what another version left there goes', () async {
    phone.tray[7] = (
      number: 7,
      title: 'Ancien',
      body: '',
      mark: 'old',
      at: now,
      buttons: .none,
      isExact: false,
    );
    await settle(app());
    expect(phone.tray, isEmpty);
  });

  test('late rather than never where the hour is not kept', () async {
    await bill(due);
    final container = app();
    await settle(container);
    phone.allowance = (toShow: true, isExact: false);
    await settle(container);
    expect(phone.held.values.map((one) => one.isExact), everyElement(isFalse));
    phone.allowance = (toShow: true, isExact: true);
    await settle(container);
    expect(phone.held.values.map((one) => one.isExact), everyElement(isTrue));
  });

  test('another language, another text and other buttons', () async {
    await bill(due);
    final container = app();
    await settle(container);
    expect(phone.names?.buttons[ReminderButton.tomorrow], 'Demain');
    await store.settings.write(.language, 'english', now: now);
    await settle(container);
    expect(phone.names?.buttons[ReminderButton.tomorrow], 'Tomorrow');
    expect(
      phone.held.values.map((one) => one.body),
      contains('Due on Tuesday, January 5.'),
    );
  });

  test('an amount that changes is asked for on its day', () async {
    await remindedBill(store, bank, due, isVariable: true);
    await remindedBill(
      store,
      bank,
      due,
      payee: 'Employeur',
      kind: .income,
      isVariable: true,
    );
    final container = app();
    await settle(container);
    Iterable<(String, String, ReminderButtons)> onTheDay() => [
      for (final one in phone.held.values)
        if (dayOf(one.at.toLocal()) == due) (one.title, one.body, one.buttons),
    ];
    const asked = 'Prévu le mardi 5 janvier. Quel est le montant\u202f?';
    expect(
      onTheDay(),
      containsAll([
        ('Énergie', asked, ReminderButtons.check),
        ('Employeur', asked, ReminderButtons.checkIncome),
      ]),
    );
    await store.settings.write(.reminderAmounts, 'yes', now: now);
    await settle(container);
    expect(
      [for (final (_, body, _) in onTheDay()) body],
      contains(
        'Prévu le mardi 5 janvier, environ 84,50\u00a0€. '
        'Quel est le montant\u202f?',
      ),
    );
  });

  test('what comes by itself has nothing to pay', () async {
    await bill(due, isAutopay: true);
    await settle(app());
    expect({
      for (final one in phone.held.values) (one.body, one.buttons),
    }, contains(('Prélèvement le mardi 5 janvier.', ReminderButtons.none)));
  });

  test('one that the phone refuses keeps no other from it', () async {
    await bill(due);
    await bill(Day(2027, 1, 6), payee: 'Eau');
    final container = app();
    await settle(container);
    final [lost, ...] = phone.held.keys.toList();
    final all = phone.held.length;
    phone
      ..held.clear()
      ..refused.add(lost);
    await settle(container);
    expect(phone.held, hasLength(all - 1));
    expect(container.read(reminderKeeperProvider), isTrue);
    phone.refused.clear();
    await settle(container);
    expect(phone.held, hasLength(all));
    expect(container.read(reminderKeeperProvider), isFalse);
  });

  test('what changes meanwhile is seen by one more look', () async {
    await bill(due);
    final container = app();
    phone.beforeHold = () async {
      phone.beforeHold = null;
      await bill(Day(2027, 1, 6), payee: 'Eau');
      final again = settle(container);
      expect(again, isNotNull);
    };
    await settle(container);
    expect(phone.held.values.map((one) => one.title), contains('Eau'));
  });

  test('a look that fails does not lose what was asked meanwhile', () async {
    await bill(due);
    final container = app();
    phone.beforeHold = () async {
      phone.beforeHold = null;
      final again = settle(container);
      expect(again, isNotNull);
      throw StateError('closed');
    };
    await settle(container);
    expect(phone.held, isNotEmpty);
    expect(container.read(reminderKeeperProvider), isFalse);
  });

  group('a limit that will not last', () {
    test('is said without an amount, once it was asked for', () async {
      await shortLimit(store, bank);
      final container = app();
      await settle(container);
      expect(phone.held, isEmpty);
      await askForLimits(store);
      await store.settings.write(.reminderAmounts, 'yes', now: now);
      await settle(container);
      final one = phone.held.values.single;
      expect(one.title, 'Courses');
      expect(
        one.body,
        'Au rythme de ce mois, la limite sera atteinte le samedi 26 décembre.',
      );
      expect(one.buttons, ReminderButtons.none);
      expect(one.at.toLocal(), DateTime(2026, 12, 23, 9));
    });

    test('follows what the budget leaves out', () async {
      await shortLimit(store, bank, isOccasional: true);
      await askForLimits(store);
      final container = app()..listen(remindersFollowedProvider, (_, _) {});
      await waitUntil(() => phone.held.length == 1);
      await store.settings.write(.budgetsOccasionalOut, 'yes', now: now);
      await waitUntil(() => phone.held.isEmpty);
      expect(container.read(reminderKeeperProvider), isFalse);
    });

    test('is known without a series when it is touched', () async {
      await shortLimit(store, bank);
      await askForLimits(store);
      final container = app();
      await settle(container);
      phone.tap!((mark: phone.held.values.single.mark, button: null));
      final [arrival] = container.read(arrivalsProvider);
      final of = await store.reminders.open(arrival.id, now: now);
      expect((of?.kind, of?.seriesId), (ReminderKind.pace, null));
    });
  });

  test('the end of a lunar year, without what it is for', () async {
    await lunarYear(store);
    // The amounts of the others may be said, never this one.
    await store.settings.write(.reminderAmounts, 'yes', now: now);
    final container = app()..listen(remindersFollowedProvider, (_, _) {});
    await settle(container);
    final one = phone.held.values.single;
    expect(one.title, 'Une année lunaire est complète');
    expect(
      one.body,
      'Elle s’achève le samedi 26 décembre. Le détail est dans l’application.',
    );
    expect(one.buttons, ReminderButtons.none);
    expect(one.at.toLocal(), DateTime(2026, 12, 26, 9));
    phone.tap!((mark: one.mark, button: null));
    final [arrival] = container.read(arrivalsProvider);
    final of = await store.reminders.open(arrival.id, now: now);
    expect(of?.kind, ReminderKind.lunarYear);
  });

  test('accounts to check, without a name nor an amount', () async {
    await accountToCheck(store);
    final container = app()..listen(remindersFollowedProvider, (_, _) {});
    await settle(container);
    final one =
        (phone.held.values.toList()..sort((a, b) => a.at.compareTo(b.at)))
            .first;
    expect(one.title, 'Vérifiez vos comptes');
    expect(
      one.body,
      'L’application dit-elle la même chose que votre banque\u00a0?',
    );
    expect(one.buttons, ReminderButtons.none);
    expect(one.at.toLocal(), DateTime(2027, 1, 3, 9));
    phone.tap!((mark: one.mark, button: null));
    final [arrival] = container.read(arrivalsProvider);
    final of = await store.reminders.open(arrival.id, now: now);
    expect(of?.kind, ReminderKind.accounts);
    // Put off, nothing is said of that month.
    await store.settings.write(.checkPutOff, '2027-01', now: now);
    await waitUntil(
      () => phone.held.values.every((one) => one.at.toLocal().month == 2),
    );
  });

  group('a card to use each month', () {
    List<PhoneReminder> held() =>
        phone.held.values.toList()..sort((a, b) => a.at.compareTo(b.at));

    test('is said near the end of it, until it paid', () async {
      final card = await cardToUse(store);
      final container = app()..listen(remindersFollowedProvider, (_, _) {});
      await settle(container);
      final [one, next, ...] = held();
      expect((one.title, one.buttons), ('En ligne', ReminderButtons.none));
      expect(one.body, 'Aucun paiement par carte noté en décembre.');
      expect(one.at.toLocal(), DateTime(2026, 12, 26, 9));
      expect(next.body, 'Aucun paiement par carte noté en janvier.');
      expect(next.at.toLocal(), DateTime(2027, 1, 20, 9));
      // One that nobody told may have been by card.
      final paid = Money(-1200, Currency.of('EUR'));
      final [id] = await store.entries.save([
        Payment(
          accountId: card,
          day: testDay,
          amount: paid,
          splits: [Split(amount: paid)],
        ),
      ], testChange());
      await waitUntil(() => held().first.body.contains('L’un des'));
      expect(
        held().first.body,
        'Aucun paiement par carte noté en décembre. '
        'L’un des paiements du mois était-il par carte\u00a0?',
      );
      await store.cards.answer(id, testChange(), isByCard: true);
      await waitUntil(() => held().first.body.contains('janvier'));
      phone.tap!((mark: next.mark, button: null));
      final [arrival] = container.read(arrivalsProvider);
      final opened = await store.reminders.open(arrival.id, now: now);
      expect((opened?.kind, opened?.accountId), (ReminderKind.cardUse, card));
    });

    test('with its cost when amounts are said', () async {
      await cardToUse(store, use: .purchaseOrWithdrawal);
      await store.settings.write(.reminderAmounts, 'yes', now: now);
      await settle(app());
      expect(
        held().first.body,
        'Aucun paiement par carte ni retrait noté en décembre. '
        'Sinon, 9,00\u00a0€ de frais.',
      );
    });
  });

  test('money to use before a day', () async {
    final card = await giftCard(store, Day(2027, 1, 20));
    final container = app()..listen(remindersFollowedProvider, (_, _) {});
    await settle(container);
    PhoneReminder of(String text) =>
        phone.held.values.singleWhere((one) => one.body.contains(text));
    var one = of('Dernier jour');
    expect((one.title, one.buttons), ('Amazon', ReminderButtons.none));
    expect(
      one.body,
      'Dernier jour pour utiliser cet argent\u00a0: mercredi 20 janvier. '
      'Utilisez-le, ou vérifiez s’il peut être gardé après.',
    );
    expect(one.at.toLocal(), DateTime(2027, 1, 13, 9));
    final after = of('était utilisable');
    expect(
      after.body,
      'Cet argent était utilisable jusqu’au mercredi 20 janvier. '
      'Qu’est-il devenu\u202f?',
    );
    expect(after.at.toLocal(), DateTime(2027, 1, 21, 9));
    await store.settings.write(.reminderAmounts, 'yes', now: now);
    await waitUntil(
      () => phone.held.values.any((one) => one.body.contains('40,00')),
    );
    one = of('Dernier jour');
    expect(
      of('Qu’est-il devenu').body,
      'Argent à utiliser jusqu’au mercredi 20 janvier\u00a0: 40,00\u00a0€. '
      'Qu’est-il devenu\u202f?',
    );
    expect(
      one.body,
      'Dernier jour pour utiliser 40,00\u00a0€\u00a0: mercredi 20 janvier. '
      'Utilisez-les, ou vérifiez s’ils peuvent être gardés après.',
    );
    phone.tap!((mark: one.mark, button: null));
    final [arrival] = container.read(arrivalsProvider);
    final opened = await store.reminders.open(arrival.id, now: now);
    expect((opened?.kind, opened?.accountId), (ReminderKind.expires, card));
    // Once it is used, nothing is said.
    await store.entries.save([
      Payment(
        accountId: card,
        day: testDay,
        amount: Money(-4000, Currency.of('EUR')),
        splits: [Split(amount: Money(-4000, Currency.of('EUR')))],
      ),
    ], testChange());
    await waitUntil(() => phone.held.isEmpty);
  });

  test('no ledger, no reminder', () async {
    await bill(due);
    view = .locked;
    final container = app();
    await settle(container);
    expect(phone.told, isEmpty);
    // It opens, and the keeper has not stopped for good.
    view = .ready;
    container.invalidate(startViewProvider);
    await settle(container);
    expect(phone.held, isNotEmpty);
  });

  test('one whose hour comes meanwhile keeps no other from it', () async {
    await bill(due);
    await bill(Day(2027, 1, 6), payee: 'Eau');
    final container = app();
    await settle(container);
    final all = phone.held.length;
    phone.tooLate.add(phone.held.keys.first);
    phone.held.clear();
    await settle(container);
    expect(phone.held, hasLength(all - 1));
  });

  test('a touched one is known once, with its button', () async {
    final id = await bill(due);
    final container = app();
    await settle(container);
    final one = phone.held.values.first;
    phone.tap!((mark: one.mark, button: .paid));
    final arrivals = container.read(arrivalsProvider.notifier);
    final [arrival] = arrivals.take();
    expect(arrival.button, ReminderButton.paid);
    expect(arrivals.take(), isEmpty);
    final of = await store.reminders.open(arrival.id, now: now);
    expect((of?.seriesId, of?.about), (id, due));
  });

  test('the app that was started by one says so once', () async {
    await bill(due);
    await settle(app());
    final one = phone.held.values.first;
    phone
      ..launchedBy = (mark: one.mark, button: null)
      ..refused.addAll(phone.held.keys);
    final container = app();
    await settle(container);
    final arrivals = container.read(arrivalsProvider.notifier);
    expect(arrivals.take(), hasLength(1));
    // The look did not go to its end, and the next one begins anew.
    phone.refused.clear();
    await settle(container);
    expect(arrivals.take(), isEmpty);
  });

  test(
    'one whose amount is hidden goes before the phone has another',
    () async {
      await bill(due);
      final container = app();
      await store.settings.write(.reminderAmounts, 'yes', now: now);
      await settle(container);
      phone.refused.addAll(phone.held.keys);
      await store.settings.write(.amountsHidden, 'yes', now: now);
      await settle(container);
      expect(phone.held.values.where((one) => one.body.contains('€')), isEmpty);
    },
  );

  test('what left no trace may have been missed', () async {
    await bill(due);
    final container = app();
    await settle(container);
    final [first, ...] = phone.held.values.toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    now = first.at.toLocal().add(const Duration(hours: 3));
    phone.held.remove(first.number);
    await settle(container);
    final missed = await store.reminders.watchMissed(dayOf(now)).first;
    expect(missed.map((one) => one.about), [due]);
  });
}
