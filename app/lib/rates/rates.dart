import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/network.dart';
import 'package:expense_manager/platform/rate_client.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// The rates that apply on a day, as they are on the phone.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final ratesProvider = StreamProvider.autoDispose.family<List<FxRate>, Day>(
  (ref, day) => ref.watch(storeProvider).rates.watchOn(day),
  retry: (_, _) => null,
);

extension KnownRates on AsyncValue<List<FxRate>> {
  /// Null while they are read. When they cannot be, none is known: what was
  /// typed can still be saved.
  List<FxRate>? get known => value ?? (hasError ? const [] : null);
}

/// The transfers between two currencies and the purchases abroad, as many as
/// asked for.
// The type of a provider that goes away is not exported.
// ignore: specify_nonobvious_property_types
final conversionsProvider = StreamProvider.autoDispose.family<List<Entry>, int>(
  (ref, limit) =>
      ref.watch(storeProvider).entries.watchConversions(limit: limit),
  retry: (_, _) => null,
);

/// Every currency of an account, of a purchase, and the common one.
// The type of a provider that goes away is not exported.
// ignore: specify_nonobvious_property_types
final currenciesInUseProvider = FutureProvider.autoDispose<Set<Currency>>((
  ref,
) async {
  ref
    ..watch(accountsProvider)
    ..watch(ownerProvider);
  final today = ref.watch(todayProvider);
  final needed = await ref.watch(storeProvider).rates.needed(today);
  return needed.currencies;
}, retry: (_, _) => null);

/// The day of the oldest purchase that waits for a rate of these two
/// currencies, whichever way round.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final oldestWaitingProvider = FutureProvider.autoDispose
    .family<Day?, (Currency, Currency)>(
      (ref, pair) =>
          ref.watch(storeProvider).rates.oldestWaiting(pair.$1, pair.$2),
      retry: (_, _) => null,
    );

/// Preferences of this phone.
final settingsProvider = StreamProvider<Map<SettingKey, String>>(
  (ref) => ref.watch(storeProvider).settings.watchAll(),
  retry: (_, _) => null,
);

/// Whether the accounts are also shown in the common currency. Off until it is
/// asked for (`CUR-001`).
final seesAllInOneProvider = Provider<bool>(
  (ref) =>
      ref.watch(settingsProvider).value?[SettingKey.accountsCombined] == 'yes',
);

Future<void> showAllInOne(WidgetRef ref, {required bool isOn}) => ref
    .read(storeProvider)
    .settings
    .write(
      SettingKey.accountsCombined,
      isOn ? 'yes' : 'no',
      now: ref.read(clockProvider)().toUtc(),
    );

/// The codes of the currencies of the accounts, such as "EUR,TND".
final currenciesProvider = Provider<String>((ref) {
  final accounts = ref.watch(accountsProvider).value ?? const [];
  final codes = {for (final held in accounts) held.balance.currency.code};
  return (codes.toList()..sort()).join(',');
});

final rateRefresherProvider = Provider<RateRefresher>(
  (ref) => RateRefresher(
    store: ref.watch(storeProvider),
    client: RateClient(ref.watch(networkProvider)),
    clock: ref.watch(clockProvider),
    change: ref.watch(changeProvider),
  ),
);

/// Asks for the rates that are missing (`ENG-013`): when the app comes to the
/// front, and when a currency comes into use. Nothing waits for it, and it
/// never complains: without a connection the stored rates go on working.
final class RateRefresher {
  new({
    required this._store,
    required this._client,
    required this._clock,
    required this._change,
  });

  final Store _store;
  final RateClient _client;
  final DateTime Function() _clock;
  final Change Function() _change;

  /// When each question was answered since the app started. It is asked again
  /// once new tables are due, and not before.
  final Map<String, DateTime> _answered = {};
  Future<void> _last = Future.value();

  /// [also] is a currency of an entry that is still being typed, for [day].
  /// Nothing is waited for longer than [within], all questions together.
  Future<void> refresh({Currency? also, Day? day, Duration? within}) =>
      // One at a time: two would ask the same questions.
      _last = _last.then((_) => _refresh(also, day, within)).onError((_, _) {
        // The ledger was closed while it ran, or it refuses to write: what the
        // user does next says so better than this can.
      });

  Future<void> _refresh(Currency? also, Day? day, Duration? within) async {
    final spent = Stopwatch()..start();
    final now = _clock();
    final today = dayOf(now);
    // First: a ledger that takes the place of this one from here on is noticed.
    final known = await _store.rates.known(now.toUtc());
    final (:currencies, :since) = await _store.rates.needed(today);
    final asked = ratesToAsk(
      inUse: {...currencies, ?also},
      held: known.held,
      since: day != null && day < since ? day : since,
      now: now.toUtc(),
      today: today,
    );
    for (final request in asked) {
      if (_answered['$request'] case final before?
          when isStillAnswered(request.provider, answered: before, now: now)) {
        continue;
      }
      final left = within == null
          ? RateClient.patience
          : within - spent.elapsed;
      if (left <= Duration.zero) return;
      switch (await _client.ask(request, within: left)) {
        case Rates(:final rates):
          final isKept = await _store.rates.keepAnswer(
            rates,
            _change(),
            of: known,
          );
          // A backup took the place of the ledger: other days are missing.
          if (!isKept) return;
          _answered['$request'] = now;
        case NoProvider():
          _answered['$request'] = now;
        case NoAnswer():
          // This one only: another bank may answer.
          break;
        case NoConnection():
          // Nor for the others. Each would be waited for in turn.
          return;
      }
    }
  }
}
