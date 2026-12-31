import 'dart:async';

import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/lock/gate.dart';
import 'package:expense_manager/lock/lock_keeper.dart';
import 'package:expense_manager/platform/biometrics.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/app.dart';
import 'package:expense_manager/ui/backup/backup_words.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/lock/pin_pad.dart';
import 'package:expense_manager/ui/lock/who_is_there.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/start_over.dart';
import 'package:expense_manager/ui/tabs.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

enum _Page { pin, forgotten, newPin, erase }

/// What is seen of the app while it is locked (`SCR-024`).
class LockScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<LockScreen> createState() => LockScreenState();
}

class LockScreenState extends ConsumerState<LockScreen> {
  _Page _page = .pin;

  /// Counts those who were here. What one began is not there for the next.
  int _visit = 0;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _forget);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Who was recognised is not who comes next.
  void _forget() => setState(() {
    _visit++;
    _page = .pin;
  });

  /// One page back. False on the first one.
  bool goBack() {
    final before = switch (_page) {
      _Page.pin => null,
      _Page.forgotten || _Page.newPin => _Page.pin,
      _Page.erase => _Page.forgotten,
    };
    if (before != null) _show(before);
    return before != null;
  }

  void _show(_Page page) => setState(() => _page = page);

  void _unlock() => ref.read(gateProvider.notifier).unlock();

  Future<void> _keep(String pin) async {
    final keeper = ref.read(lockKeeperProvider);
    final store = ref.read(storeProvider);
    final visit = _visit;
    if (await tryToSave(context, () => keeper.switchOn(store, pin)) &&
        mounted &&
        visit == _visit) {
      _unlock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final visit = _visit;
    // An answer can come late, when someone else may be there.
    VoidCallback here(VoidCallback next) => () {
      if (visit == _visit) next();
    };
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: Scaffold(
        appBar: _page == .pin
            ? null
            : AppBar(leading: BackButton(onPressed: goBack)),
        body: SafeArea(
          child: KeyedSubtree(
            key: ValueKey(_visit),
            child: switch (_page) {
              _Page.pin => WhoIsThere(
                onKnown: here(_unlock),
                under: [
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => _show(.forgotten),
                    child: Text(texts.lockForgotten),
                  ),
                ],
              ),
              _Page.forgotten => _Forgotten(
                onKnown: here(() => _show(.newPin)),
                onErase: () => _show(.erase),
              ),
              _Page.newPin => NewPin(
                title: texts.lockChooseOther,
                onChosen: _keep,
              ),
              _Page.erase => const _Erase(),
            },
          ),
        ),
      ),
    );
  }
}

/// The ways in for one who forgot the PIN.
class _Forgotten extends ConsumerStatefulWidget {
  const new({required this.onKnown, required this.onErase});

  final VoidCallback onKnown;
  final VoidCallback onErase;

  @override
  ConsumerState<_Forgotten> createState() => _ForgottenState();
}

class _ForgottenState extends ConsumerState<_Forgotten>
    with WaitsAfterWrong<_Forgotten> {
  final _passphrase = TextEditingController();
  late final AppLifecycleListener _lifecycle;
  bool _hasFinger = false;
  bool _isBlocked = false;
  bool _isTrying = false;
  String? _problem;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => unawaited(ref.read(biometricsProvider).stop()),
    );
    unawaited(lookAtWait());
    unawaited(_lookForFinger());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _passphrase.dispose();
    super.dispose();
  }

  Future<void> _lookForFinger() async {
    final hasFinger = await mayAskFinger(ref);
    if (mounted) setState(() => _hasFinger = hasFinger);
  }

  Future<void> _askFinger() async {
    setState(() => _isBlocked = false);
    final answer = await ref
        .read(biometricsProvider)
        .recognise(fingerWords(context));
    if (!mounted) return;
    if (answer == .yes) widget.onKnown();
    setState(() => _isBlocked = answer == .notAsked);
  }

  bool get _canTry => !_isTrying && !mustWait && _passphrase.text.isNotEmpty;

  Future<void> _try() async {
    if (!_canTry) return;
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
          .tryPassphrase(ref.read(storeProvider), _passphrase.text)) {
        case LockTry.right:
          if (mounted) widget.onKnown();
          return;
        case LockTry.wrong:
          problem = texts.lockPassphraseWrong;
        case LockTry.waiting || LockTry.busy:
      }
    } on StoreFailure {
      problem = texts.lockNotTried;
    }
    await lookAtWait();
    if (!mounted) return;
    setState(() {
      _isTrying = false;
      _problem = mustWait ? null : problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final last = ref.watch(lastBackupProvider);
    final settings = ref.watch(settingsProvider).value ?? const {};
    final hasPassphrase =
        last != null && settings.containsKey(SettingKey.lockPassphrase);
    final wait = waiting;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        Semantics(header: true, child: Headline(texts.lockForgotten)),
        const SizedBox(height: 16),
        if (_hasFinger) ...[
          Text(texts.lockForgottenFinger),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => unawaited(_askFinger()),
            child: Text(texts.lockFinger, textAlign: TextAlign.center),
          ),
          if (_isBlocked) Trouble(texts.lockFingerNotAsked),
          const SizedBox(height: 24),
        ],
        if (hasPassphrase) ...[
          Text(texts.lockForgottenPassphrase(context.instant(last.at))),
          const SizedBox(height: 12),
          PassphraseField(
            label: texts.passphrase,
            controller: _passphrase,
            isEnabled: !_isTrying,
            onChanged: () => setState(() {}),
            onDone: () => unawaited(_try()),
          ),
          if (wait != null)
            Trouble(wait.shown, said: wait.said)
          else if (_problem case final problem?)
            Trouble(problem),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _canTry ? () => unawaited(_try()) : null,
            child: Text(texts.lockChooseOther, textAlign: TextAlign.center),
          ),
          const SizedBox(height: 24),
        ],
        Text(
          _hasFinger || hasPassphrase
              ? texts.lockForgottenErase
              : texts.lockForgottenOnly,
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: widget.onErase,
          child: Text(texts.lockErase, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}

/// Erases all that the phone holds, once a word was typed.
class _Erase extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_Erase> createState() => _EraseState();
}

class _EraseState extends ConsumerState<_Erase> {
  String _typed = '';
  bool _isErasing = false;
  bool _hasFailed = false;

  Future<void> _erase() async {
    setState(() {
      _isErasing = true;
      _hasFailed = false;
    });
    // The page of the settings was the one of the ledger that goes.
    ref.read(routerProvider).go(AppTab.home.path);
    // Read now: this page is gone when it is needed.
    final app = ProviderScope.containerOf(context, listen: false);
    try {
      await ref.read(openingProvider.notifier).erase();
      app.invalidate(restoreNewsProvider);
      // Whatever the phone answered, nothing began.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      if (mounted) {
        setState(() {
          _isErasing = false;
          _hasFailed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final last = ref.watch(lastBackupProvider);
    final word = texts.startOverWord;
    final isSure = _typed.trim().toUpperCase() == word;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        Semantics(header: true, child: Headline(texts.startOverTitle)),
        const SizedBox(height: 16),
        Text(
          last == null
              ? texts.lockEraseNone
              : texts.lockEraseLast(context.instant(last.at)),
        ),
        if (last != null) ...[
          const SizedBox(height: 8),
          Text(texts.lockEraseKeeps),
        ],
        const SizedBox(height: 8),
        Text(texts.startOverBody(word)),
        const SizedBox(height: 16),
        ConfirmationWord(onChanged: (text) => setState(() => _typed = text)),
        if (_hasFailed) Trouble(texts.lockNotErased),
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: isSure && !_isErasing ? () => unawaited(_erase()) : null,
          child: Text(texts.lockErase, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}
