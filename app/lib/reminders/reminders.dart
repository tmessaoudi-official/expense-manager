import 'dart:async';
import 'dart:ui' show Locale;

import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/phone_reminders.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/reminders/reminder_words.dart';
import 'package:expense_manager/start/language.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// The one that the user touched, as the ledger names it, and the button.
typedef Arrival = ({String id, ReminderButton? button});

/// The reminders that were touched, until a page answers them. One that waits
/// behind the lock is not answered yet: the ledger learns of it then.
final arrivalsProvider = NotifierProvider<Arrivals, List<Arrival>>(
  Arrivals.new,
);

final class Arrivals extends Notifier<List<Arrival>> {
  @override
  List<Arrival> build() => const [];

  void came(ReminderTap tap) {
    if (_idOf(tap.mark) case final id?) {
      state = [...state, (id: id, button: tap.button)];
    }
  }

  /// Whoever takes them is alone to answer them.
  List<Arrival> take() {
    final all = state;
    if (all.isNotEmpty) state = const [];
    return all;
  }
}

/// How the ledger names the one that carries this [mark]. Null for what is of
/// another version of the app.
String? _idOf(String? mark) => switch (mark?.split('|')) {
  [final id, _, ...] => id,
  _ => null,
};

/// The languages of the phone, the first one first.
final phoneLocalesProvider = Provider<List<Locale> Function()>(
  (ref) =>
      () => SchedulerBinding.instance.platformDispatcher.locales,
);

/// Makes the phone hold the reminders that the ledger asks for (`ENG-012`),
/// whatever became of those it was given before. True when the last look did
/// not go to its end.
final reminderKeeperProvider = NotifierProvider<ReminderKeeper, bool>(
  ReminderKeeper.new,
);

base class ReminderKeeper extends Notifier<bool> {
  Future<void>? _running;
  bool _isAsked = false;

  /// Nothing was handed over since the app started. What the phone says it
  /// holds may be lost: some stop all that waits when the app is swept away.
  bool _isFirst = true;

  bool _isStartKnown = false;

  /// The language in which the phone was told the names of the buttons.
  String? _toldIn;

  @override
  bool build() => false;

  /// Never throws, and never twice at a time: what is asked meanwhile is seen
  /// by one more look at the end.
  Future<void> settle() {
    _isAsked = true;
    return _running ??= _untilQuiet();
  }

  Future<void> _untilQuiet() async {
    // Never at its end before `settle` has noted that it runs.
    await null;
    // A background task can do the same at the same time: the last look must
    // find nothing to do. Each one that does something makes less to do.
    for (var looks = 0; _isAsked && looks < 5; looks++) {
      _isAsked = false;
      try {
        final store = _store;
        if (store == null) break;
        final (:didSomething, :isWhole) = await _look(store);
        if (!ref.mounted) break;
        if (didSomething && isWhole) _isAsked = true;
        state = !isWhole;
        // Whatever it is, such as a ledger that was closed meanwhile, the next
        // look begins anew.
        // ignore: avoid_catches_without_on_clauses
      } catch (_) {
        if (!ref.mounted) break;
        state = true;
      }
    }
    _running = null;
  }

  /// Null while no ledger is open.
  Store? get _store => ref.read(startViewProvider) == StartView.ready
      ? ref.read(storeProvider)
      : null;

  Future<({bool didSomething, bool isWhole})> _look(Store store) async {
    final phone = ref.read(phoneRemindersProvider);
    final settings = await store.settings.watchAll().first;
    final (:rules, :showsAmounts) = await store.reminders.choices();
    final locales = ref.read(phoneLocalesProvider)();
    final words = await ReminderWords.read(
      Language.ofSetting(settings[SettingKey.language]).locale ??
          resolveLocale(locales, const []),
      phone: locales,
      showsAmounts: showsAmounts && settings[SettingKey.amountsHidden] != 'yes',
    );
    if (_toldIn != words.texts.localeName) {
      final arrivals = ref.read(arrivalsProvider.notifier);
      await phone.begin(words.names, arrivals.came);
      _toldIn = words.texts.localeName;
    }
    if (!_isStartKnown) {
      if (await phone.startedBy() case final tap?) {
        ref.read(arrivalsProvider.notifier).came(tap);
      }
      _isStartKnown = true;
    }

    // In that order: one that comes meanwhile is in sight before it stops
    // waiting.
    final (waiting, shown, allowed) = await (
      phone.waiting(),
      phone.shown(),
      phone.allowed(),
    ).wait;
    final change = ref.read(changeProvider)();
    final next = await store.reminders.settle((
      waiting: _idsOf(waiting),
      shown: _idsOf(shown),
    ), change);

    final held = {for (final one in waiting) one.number: one};
    final wanted = {for (final one in next.waiting) one.number};
    final isFirst = _isFirst;
    var didSomething = false;
    var isWhole = true;
    Future<void> each(Future<void> Function() act) async {
      // The ledger may go meanwhile, and all that it asked for with it.
      if (!ref.mounted || !identical(_store, store)) return;
      didSomething = true;
      try {
        await act();
        // One that does not go through keeps none of the others from it: the
        // phone refused it, or its hour came meanwhile, which is an error for
        // the package.
        // ignore: avoid_catches_without_on_clauses
      } catch (_) {
        isWhole = false;
      }
    }

    for (final one in waiting) {
      if (!wanted.contains(one.number)) await each(() => phone.drop(one));
    }
    // Amounts are hidden since. One whose hour has come cannot be written
    // again.
    bool saysTooMuch(HeldReminder one) =>
        !words.showsAmounts && (one.mark?.endsWith(_amount) ?? false);
    for (final one in shown) {
      final id = _idOf(one.mark);
      if (id == null || next.over.contains(id) || saysTooMuch(one)) {
        await each(() => phone.drop(one));
      }
    }
    for (final one in next.waiting) {
      // Before another is given, which the phone may refuse.
      if (held[one.number] case final before? when saysTooMuch(before)) {
        await each(() => phone.drop(before));
      }
      // Its hour is past, and the phone may still be about to show it.
      if (!one.at.isAfter(change.at)) continue;
      final given = _phoneOf(one, words, isExact: allowed.isExact);
      if (isFirst || !_isSame(held[one.number], given)) {
        await each(() => phone.hold(given));
      }
    }
    if (isWhole) _isFirst = false;
    return (didSomething: didSomething, isWhole: isWhole);
  }

  static PhoneReminder _phoneOf(
    HandedReminder one,
    ReminderWords words, {
    required bool isExact,
  }) {
    final buttons = ReminderWords.buttonsOf(one.kind, one.of);
    return (
      number: one.number,
      title: words.titleOf(one.of),
      body: words.bodyOf(one.kind, one.about, one.of),
      // With all that the phone does not tell of what it holds.
      mark: [
        one.id,
        one.at.millisecondsSinceEpoch,
        if (isExact) 'exact' else 'about',
        words.texts.localeName,
        buttons.name,
        if (words.saysAmount(one.kind)) _amount,
      ].join('|'),
      at: one.at,
      buttons: buttons,
      isExact: isExact,
    );
  }

  /// The end of the mark of one that says how much.
  static const _amount = 'amount';

  static bool _isSame(HeldReminder? held, PhoneReminder wanted) =>
      held != null &&
      held.mark == wanted.mark &&
      held.title == wanted.title &&
      held.body == wanted.body;

  static Set<String> _idsOf(List<HeldReminder> held) => {
    for (final one in held) ?_idOf(one.mark),
  };
}

/// What the phone lets the app do. Asked again when the user comes back: they
/// may have changed it there.
final remindersAllowedProvider = FutureProvider<Allowed>(
  (ref) => ref.watch(phoneRemindersProvider).allowed(),
  retry: (_, _) => null,
);

// The type of a provider that goes away is not exported.
// ignore: specify_nonobvious_property_types
final reminderChoicesProvider = FutureProvider.autoDispose<ReminderChoices>((
  ref,
) {
  ref.watch(settingsProvider);
  return ref.watch(storeProvider).reminders.choices();
}, retry: (_, _) => null);

/// Those to come, the nearest first.
// The type of a provider that goes away is not exported.
// ignore: specify_nonobvious_property_types
final comingRemindersProvider =
    StreamProvider.autoDispose<List<ComingReminder>>((ref) {
      ref.watch(todayProvider);
      return ref
          .watch(storeProvider)
          .reminders
          .watchComing(ref.watch(clockProvider));
    }, retry: (_, _) => null);

/// Those that may never have been seen, and that still matter.
// The type of a provider that goes away is not exported.
// ignore: specify_nonobvious_property_types
final missedRemindersProvider =
    StreamProvider.autoDispose<List<MissedReminder>>(
      (ref) => ref
          .watch(storeProvider)
          .reminders
          .watchMissed(ref.watch(todayProvider)),
      retry: (_, _) => null,
    );

/// Keeps the phone right for as long as the ledger is open.
final remindersFollowedProvider = Provider<void>((ref) {
  final keeper = ref.watch(reminderKeeperProvider.notifier);
  void look() => unawaited(keeper.settle());
  final changes = ref
      .watch(storeProvider)
      .reminders
      .changes
      .listen((_) => look());
  ref
    ..onDispose(changes.cancel)
    ..listen(todayProvider, (_, _) => look())
    ..listen(
      settingsProvider.select((all) => _chosen(all.value ?? const {})),
      (_, _) => look(),
    );
  look();
});

/// The choices that change what a reminder is or says.
(
  String?,
  String?,
  String?,
  String?,
  String?,
  String?,
  String?,
  String?,
  String?,
)
_chosen(Map<SettingKey, String> all) => (
  all[SettingKey.language],
  all[SettingKey.amountsHidden],
  all[SettingKey.reminderMinute],
  all[SettingKey.reminderQuiet],
  all[SettingKey.remindersOff],
  all[SettingKey.reminderAmounts],
  all[SettingKey.budgetsOccasionalOut],
  all[SettingKey.usualOccasionalOut],
  all[SettingKey.checkPutOff],
);
