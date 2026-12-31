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
    var left = Duration.zero;
    try {
      left = await ref
          .read(lockKeeperProvider)
          .waitLeft(ref.read(storeProvider));
    } on StoreFailure {
      // The next try says it.
    }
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

/// Asks for the finger or the PIN (`SCR-024`).
class WhoIsThere extends ConsumerStatefulWidget {
  const new({
    required this.onKnown,
    this.isTheLock = false,
    this.asksByItself = true,
    this.action,
    this.under = const [],
    super.key,
  });

  final VoidCallback onKnown;

  /// Whether it stands for the lock itself, and not on a page below it.
  final bool isTheLock;

  /// Whether the finger is asked for as soon as the page is there.
  final bool asksByItself;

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

  /// The phone asks once by itself each time the app is there again. One who
  /// said no is not asked again and again.
  late bool _isArmed = widget.asksByItself;

  @override
  void initState() {
    super.initState();
    _biometrics = ref.read(biometricsProvider);
    _lifecycle = AppLifecycleListener(
      // Below the lock, whoever comes back did not ask this question.
      onShow: () => _isArmed = widget.isTheLock,
      onResume: _askByItself,
      onHide: _putAway,
    );
    unawaited(lookAtWait());
    unawaited(_lookForFinger());
  }

  /// Whoever takes the phone next finds nothing half done.
  void _putAway() {
    if (_isAsking) unawaited(_biometrics.stop());
    setState(() {
      _pin = '';
      _problem = null;
      _isBlocked = false;
    });
  }

  /// The question is not the user's to answer while the lock stands over it.
  bool get _isCovered => !widget.isTheLock && ref.read(gateProvider) != .open;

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
    if (!_isArmed || !_hasFinger || _isCovered) return;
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
    if (!mounted || _isCovered) return;
    if (answer != .yes) {
      setState(() => _isBlocked = answer == .notAsked);
      return;
    }
    try {
      await ref.read(lockKeeperProvider).wasOpened(ref.read(storeProvider));
    } on StoreFailure {
      // Known all the same.
    }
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
          if (!mounted) return;
          if (!_isCovered) return widget.onKnown();
        case LockTry.wrong:
          problem = texts.lockWrong;
        case LockTry.waiting || LockTry.busy:
      }
    } on StoreFailure {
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

/// In the place of [child] until the user was recognised, when the app has a
/// lock, and again once the app was left. For what would let someone else in
/// later.
class OnlyOnceKnown extends ConsumerStatefulWidget {
  const new({required this.child, this.isBusy = false, super.key});

  final Widget child;

  /// What was asked for is being done. A page of the phone may stand before the
  /// app for it, and nothing is left to choose.
  final bool isBusy;

  @override
  ConsumerState<OnlyOnceKnown> createState() => _OnlyOnceKnownState();
}

class _OnlyOnceKnownState extends ConsumerState<OnlyOnceKnown> {
  late bool _isKnown = !ref.read(lockIsOnProvider);
  bool _wasLeft = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () {
        if (widget.isBusy) return;
        setState(() {
          _isKnown = !ref.read(lockIsOnProvider);
          _wasLeft = true;
        });
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _isKnown
      ? widget.child
      : Scaffold(
          appBar: AppBar(),
          body: SafeArea(
            child: WhoIsThere(
              action: context.texts.next,
              asksByItself: !_wasLeft,
              onKnown: () => setState(() => _isKnown = true),
            ),
          ),
        );
}

/// Asks who is there on a page of its own. False when it was closed.
Future<bool> isKnown(BuildContext context) => openBriefly(
  context,
  (context, close) => WhoIsThere(action: context.texts.next, onKnown: close),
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
