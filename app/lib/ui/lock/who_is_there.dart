import 'dart:async';

import 'package:expense_manager/lock/gate.dart';
import 'package:expense_manager/lock/lock_keeper.dart';
import 'package:expense_manager/platform/biometrics.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/lock/pin_pad.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// The wait after too many wrong tries, counted down on the screen.
mixin WaitsAfterWrong<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  Timer? _tick;
  Duration _until = .zero;
  Duration _left = .zero;
  String? _said;

  bool get mustWait => _left > .zero;

  /// What is left, rounded up. A screen reader hears the first one only, not
  /// one for each second.
  ({String shown, String said})? get waiting {
    if (!mustWait) return null;
    final texts = context.texts;
    final seconds = (_left.inMilliseconds / 1000).ceil();
    final shown = seconds < 60
        ? texts.lockWaitSeconds(seconds)
        : texts.lockWaitMinutes((seconds / 60).ceil());
    return (shown: shown, said: _said ??= shown);
  }

  /// Asks how long is left, and counts.
  Future<void> lookAtWait() async {
    // The page can be gone by the time an answer comes.
    if (!mounted) return;
    var left = Duration.zero;
    try {
      left = await ref
          .read(lockKeeperProvider)
          .waitLeft(ref.read(storeProvider));
      // Whatever failed, the next try says it.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {}
    if (!mounted) return;
    _tick?.cancel();
    _until = ref.read(uptimeProvider)() + left;
    _said = null;
    setState(() => _left = left);
    if (!mustWait) return;
    _tick = Timer.periodic(const Duration(seconds: 1), (tick) {
      final left = _until - ref.read(uptimeProvider)();
      setState(() => _left = left);
      if (!mustWait) tick.cancel();
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }
}

/// Whether a finger or a face may be asked for: the user wants it, and the
/// phone knows one.
Future<bool> mayAskFinger(WidgetRef ref) async =>
    ref.read(settingsProvider).value?[SettingKey.lockBiometrics] == '1' &&
    await ref.read(biometricsProvider).isThere();

BiometricWords fingerWords(BuildContext context) => (
  title: context.texts.appName,
  reason: context.texts.lockFingerReason,
  cancel: context.texts.lockFingerNo,
);

/// Asks for the finger or the PIN (`SCR-024`). It is made anew for whoever
/// comes back to the app: nothing half done is left in it.
class WhoIsThere extends ConsumerStatefulWidget {
  const new({
    required this.onKnown,
    this.action,
    this.under = const [],
    super.key,
  });

  final VoidCallback onKnown;

  /// The words of the button. "Open" when there are none.
  final String? action;
  final List<Widget> under;

  @override
  ConsumerState<WhoIsThere> createState() => _WhoIsThereState();
}

class _WhoIsThereState extends ConsumerState<WhoIsThere>
    with WaitsAfterWrong<WhoIsThere> {
  late final AppLifecycleListener _lifecycle;
  late final Biometrics _biometrics;
  String _pin = '';
  String? _problem;
  bool _isBlocked = false;
  bool _isTrying = false;
  bool _hasFinger = false;
  bool _isAsking = false;

  /// The phone asks once by itself. One who said no is not asked again and
  /// again.
  bool _isArmed = true;

  @override
  void initState() {
    super.initState();
    _biometrics = ref.read(biometricsProvider);
    _lifecycle = AppLifecycleListener(
      onResume: _askByItself,
      onHide: () {
        // The one made for whoever comes back asks for itself.
        _isArmed = false;
        if (_isAsking) unawaited(_biometrics.stop());
      },
    );
    unawaited(lookAtWait());
    unawaited(_lookForFinger());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    // Another page may be asking by now: its question is not ours to end.
    if (_isAsking) unawaited(_biometrics.stop());
    super.dispose();
  }

  Future<void> _lookForFinger() async {
    final hasFinger = await mayAskFinger(ref);
    if (!mounted || !hasFinger) return;
    setState(() => _hasFinger = true);
    _askByItself();
  }

  void _askByItself() {
    final state = WidgetsBinding.instance.lifecycleState;
    if (!_isArmed || !_hasFinger) return;
    if (state != null && state != AppLifecycleState.resumed) return;
    unawaited(_askFinger());
  }

  Future<void> _askFinger() async {
    _isArmed = false;
    if (_isAsking) return;
    _isAsking = true;
    setState(() => _isBlocked = false);
    final answer = await _biometrics.recognise(fingerWords(context));
    _isAsking = false;
    if (!mounted) return;
    if (answer != .yes) {
      setState(() => _isBlocked = answer == .notAsked);
      return;
    }
    try {
      await ref.read(lockKeeperProvider).wasOpened(ref.read(storeProvider));
      // Whatever failed, they are known all the same.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {}
    if (mounted) widget.onKnown();
  }

  Future<void> _try() async {
    if (_isTrying) return;
    // What was said goes, so that the same words are heard again.
    setState(() {
      _isTrying = true;
      _problem = null;
    });
    final texts = context.texts;
    String? problem;
    try {
      switch (await ref
          .read(lockKeeperProvider)
          .tryPin(ref.read(storeProvider), _pin)) {
        case LockTry.right:
          if (mounted) widget.onKnown();
          return;
        case LockTry.wrong:
          problem = texts.lockWrong;
        case LockTry.waiting || LockTry.busy:
      }
      // Whatever failed, the button must not stay without an answer.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      problem = texts.lockNotTried;
    }
    await lookAtWait();
    if (!mounted) return;
    setState(() {
      _isTrying = false;
      _pin = '';
      // The wait says it, and once it is over nothing is wrong.
      _problem = mustWait ? null : problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final wait = waiting;
    return LockPage(
      title: texts.lockHello,
      sentence: wait?.shown ?? _problem,
      said: wait?.said,
      isProblem: true,
      children: [
        PinPad(
          pin: _pin,
          action: widget.action ?? texts.lockOpen,
          onChanged: (pin) => setState(() => _pin = pin),
          onDone: _isTrying || mustWait ? null : _try,
        ),
        if (_hasFinger) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => unawaited(_askFinger()),
            icon: Icon(
              defaultTargetPlatform == TargetPlatform.iOS
                  ? Icons.face_outlined
                  : Icons.fingerprint,
            ),
            label: Text(texts.lockFinger, textAlign: TextAlign.center),
          ),
          if (_isBlocked) Trouble(texts.lockFingerNotAsked),
        ],
        ...widget.under,
      ],
    );
  }
}

/// Asks who is there, on a page of its own, when the app has a lock. For what
/// would let someone else in later, at the moment it is about to be done: a
/// page can stay open for whoever comes next. False when it was closed.
Future<bool> isKnown(BuildContext context, WidgetRef ref) async =>
    !ref.read(lockIsOnProvider) ||
    await openBriefly(
      context,
      (context, close) =>
          WhoIsThere(action: context.texts.next, onKnown: close),
    );

/// Opens a page for whoever holds the phone now: it closes when the app is
/// left. True when it closed itself, with what it was opened for done.
Future<bool> openBriefly(
  BuildContext context,
  Widget Function(BuildContext context, VoidCallback close) page,
) async =>
    await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => _Brief(page: page),
      ),
    ) ??
    false;

class _Brief extends StatefulWidget {
  const new({required this.page});

  final Widget Function(BuildContext context, VoidCallback close) page;

  @override
  State<_Brief> createState() => _BriefState();
}

class _BriefState extends State<_Brief> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: () => _close(isDone: false));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Once only: the page below is not this one's to close.
  void _close({required bool isDone}) {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    Navigator.of(context).pop(isDone);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SafeArea(child: widget.page(context, () => _close(isDone: true))),
  );
}
