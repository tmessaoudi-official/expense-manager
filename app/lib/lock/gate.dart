import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/lock/lock_keeper.dart';
import 'package:expense_manager/platform/uptime.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

final uptimeProvider = Provider<Duration Function()>((ref) => readUptime);

final lockKeeperProvider = Provider<LockKeeper>(
  (ref) => LockKeeper(
    uptime: ref.watch(uptimeProvider),
    clock: () => ref.read(clockProvider)().toUtc(),
  ),
);

/// Whether the app locks at all (`TRU-001`).
final lockIsOnProvider = Provider<bool>(
  (ref) =>
      ref.watch(settingsProvider).value?.containsKey(SettingKey.lockPin) ??
      false,
);

/// How long the app may be left before it locks.
enum LockDelay {
  none(.zero),
  minute(Duration(minutes: 1)),
  fiveMinutes(Duration(minutes: 5)),
  quarter(Duration(minutes: 15));

  new(this.time);

  final Duration time;

  static LockDelay of(Map<SettingKey, String> settings) {
    final seconds = int.tryParse(settings[SettingKey.lockTimeout] ?? '');
    return values.firstWhere(
      (delay) => delay.time.inSeconds == seconds,
      orElse: () => minute,
    );
  }
}

/// What stands between the user and the open ledger.
enum Gate {
  /// Nobody knows yet whether there is a lock.
  reading,

  /// Nobody can know. The ledger stays out of sight.
  notRead,
  locked,
  open,
}

final gateProvider = NotifierProvider<Gatekeeper, Gate>(Gatekeeper.new);

/// Closes the screen when the app starts, and when it was left for longer than
/// the user allows. Without a PIN it never does.
final class Gatekeeper extends Notifier<Gate> {
  /// Since the app was started, or since it last locked.
  bool _isOpened = false;

  /// The uptime when the app was last left.
  Duration? _left;

  /// How long it was left for, until that was judged.
  Duration? _away;

  @override
  Gate build() {
    if (ref.watch(startViewProvider) != StartView.ready) return .reading;
    final settings = ref.watch(settingsProvider);
    if (settings.isLoading) return .reading;
    final known = settings.value;
    return known == null ? .notRead : _judge(known);
  }

  Gate _judge(Map<SettingKey, String> settings) {
    final away = _away;
    _away = null;
    if (!settings.containsKey(SettingKey.lockPin)) {
      _isOpened = true;
    } else if (away != null && away >= LockDelay.of(settings).time) {
      _isOpened = false;
    }
    return _isOpened ? .open : .locked;
  }

  void wasLeft() => _left = ref.read(uptimeProvider)();

  /// Before anything is drawn again.
  void cameBack() {
    final left = _left;
    if (left == null) return;
    _left = null;
    final away = ref.read(uptimeProvider)() - left;
    if (_away case final before? when before < away) {
      // Left twice before anyone knew of the lock: the longest one counts.
    } else {
      _away = away;
    }
    if (state case .reading || .notRead) return;
    state = _judge(ref.read(settingsProvider).value ?? const {});
  }

  /// The user is who they are.
  void unlock() {
    _isOpened = true;
    _away = null;
    if (state == .locked) state = .open;
  }
}
