import 'package:expense_manager/backup/backup_file.dart';
import 'package:expense_manager/backup/backup_header.dart';
import 'package:expense_manager/backup/passphrase_mark.dart';
import 'package:store/store.dart';

/// What came of one try.
enum LockTry {
  right,
  wrong,

  /// Not looked at: too many wrong ones before it, or another one is being
  /// looked at.
  waiting,
  busy,
}

/// The PIN of the app, and how often it may be tried (`TRU-001`). It closes the
/// screen; what closes the ledger is another key.
///
/// All of it is in the ledger, which only this phone can open: what was written
/// there is on the disk before the next line runs.
final class LockKeeper {
  new({required this._uptime, required this._clock, this._cost = usualCost});

  /// Time that no setting moves: a wait of 15 minutes is not one that the hour
  /// of the phone can end.
  final Duration Function() _uptime;
  final DateTime Function() _clock;
  final KeyCost _cost;
  bool _isBusy = false;

  static const _free = 4; // not money: a number of tries
  static const _first = Duration(seconds: 30);
  static const _longest = Duration(minutes: 15);

  Future<bool> isOn(Store store) async =>
      await store.settings.read(.lockPin) != null;

  /// With this [pin] from now on, and nothing wrong yet.
  Future<void> switchOn(Store store, String pin) async {
    if (pin.isEmpty) throw ArgumentError.value('', 'pin');
    final known = await sharedKeyOf(pin, cost: _cost);
    await store.settings.writeAll({
      .lockPin: known.write(),
      .lockFailures: null,
      .lockWaitsSince: null,
    }, now: _clock());
  }

  Future<void> switchOff(Store store) => store.settings.writeAll({
    .lockPin: null,
    .lockFailures: null,
    .lockWaitsSince: null,
    .lockBiometrics: null,
    .lockTimeout: null,
  }, now: _clock());

  Future<bool> hasPassphrase(Store store) async =>
      SharedKey.read(await store.settings.read(.lockPassphrase)) != null;

  Future<LockTry> tryPin(Store store, String pin) => _tried(store, () async {
    final known = SharedKey.read(await store.settings.read(.lockPin));
    return known != null && await opensWith(known, pin);
  });

  /// The passphrase of the last backup, wherever it went: whoever knows it may
  /// choose another PIN.
  Future<LockTry> tryPassphrase(Store store, String passphrase) => _tried(
    store,
    () async => await PassphraseMark.fits(
      await store.settings.read(.lockPassphrase),
      passphrase,
    ),
  );

  /// The user was recognised in another way.
  Future<void> wasOpened(Store store) => store.settings.writeAll({
    .lockFailures: null,
    .lockWaitsSince: null,
  }, now: _clock());

  /// How long until the next try.
  Future<Duration> waitLeft(Store store) async {
    final wait = _waitAfter(await _failures(store));
    if (wait == .zero) return wait;
    final now = _uptime();
    final since = Duration(
      milliseconds:
          int.tryParse(await store.settings.read(.lockWaitsSince) ?? '') ?? -1,
    );
    if (since.isNegative || since > now) {
      // The phone was restarted: how long it was off, nobody knows.
      await store.settings.write(
        .lockWaitsSince,
        '${now.inMilliseconds}',
        now: _clock(),
      );
      return wait;
    }
    final left = wait - (now - since);
    return left.isNegative ? .zero : left;
  }

  static Duration _waitAfter(int failures) {
    if (failures <= _free) return .zero;
    // Six times 30 seconds doubled is beyond the longest already.
    final doubled = _first * (1 << (failures - _free - 1).clamp(0, 6));
    return doubled < _longest ? doubled : _longest;
  }

  Future<int> _failures(Store store) async =>
      int.tryParse(await store.settings.read(.lockFailures) ?? '') ?? 0;

  Future<LockTry> _tried(Store store, Future<bool> Function() isRight) async {
    if (_isBusy) return .busy;
    _isBusy = true;
    try {
      if (await waitLeft(store) > .zero) return .waiting;
      // Before it is looked at: closing the app in between spares nobody a try.
      await store.settings.writeAll({
        .lockFailures: '${await _failures(store) + 1}',
        .lockWaitsSince: '${_uptime().inMilliseconds}',
      }, now: _clock());
      if (!await isRight()) return .wrong;
      try {
        await wasOpened(store);
      } on StoreFailure {
        // Right all the same: the next one that is right forgets them.
      }
      return .right;
    } finally {
      _isBusy = false;
    }
  }
}
