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
      await settle(container);
      final arrival = container.read(arrivalProvider.notifier).take();
      expect(arrival?.of.kind, ReminderKind.pace);
      expect(arrival?.of.seriesId, isNull);
    });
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
    await settle(container);
    final arrivals = container.read(arrivalProvider.notifier);
    final arrival = arrivals.take();
    expect(arrival?.of.seriesId, id);
    expect(arrival?.of.about, due);
    expect(arrival?.button, ReminderButton.paid);
    expect(arrivals.take(), isNull);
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
    final arrivals = container.read(arrivalProvider.notifier);
    expect(arrivals.take()?.of.about, due);
    // The look did not go to its end, and the next one begins anew.
    phone.refused.clear();
    await settle(container);
    expect(arrivals.take(), isNull);

    // Android ends the app, and brings it back days later by the same thing.
    final back = app();
    await settle(back);
    expect(back.read(arrivalProvider.notifier).take(), isNull);
  });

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
