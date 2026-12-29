import 'dart:async';

import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/lock/gate.dart';
import 'package:expense_manager/platform/biometrics.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/backup/backup_form.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/lock/pin_pad.dart';
import 'package:expense_manager/ui/lock/who_is_there.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// The lock of the app: what it does, and its choices (`TRU-001`). What makes
/// it weaker is asked of the one who knows the PIN, not of who holds the phone.
class LockSettings extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<LockSettings> createState() => _LockSettingsState();
}

class _LockSettingsState extends ConsumerState<LockSettings> {
  /// Whether the phone knows a finger or a face.
  bool _hasFinger = false;

  @override
  void initState() {
    super.initState();
    unawaited(_lookForFinger());
  }

  Future<void> _lookForFinger() async {
    final hasFinger = await ref.read(biometricsProvider).isThere();
    if (mounted) setState(() => _hasFinger = hasFinger);
  }

  void _say(String sentence) => undoMessenger(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(sentence)));

  Future<bool> _write(Map<SettingKey, String?> values) => tryToSave(
    context,
    () => ref
        .read(storeProvider)
        .settings
        .writeAll(values, now: ref.read(clockProvider)().toUtc()),
  );

  /// Takes a PIN, typed twice. False when the page was closed.
  Future<bool> _choosePin(String title) async {
    final keeper = ref.read(lockKeeperProvider);
    final store = ref.read(storeProvider);
    final isKept = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => Scaffold(
          appBar: AppBar(),
          body: SafeArea(
            child: NewPin(
              title: title,
              onChosen: (pin) async {
                final isKept = await tryToSave(
                  context,
                  () => keeper.switchOn(store, pin),
                );
                if (isKept && context.mounted) Navigator.of(context).pop(true);
              },
            ),
          ),
        ),
      ),
    );
    return (isKept ?? false) && mounted;
  }

  Future<void> _switchOn() async {
    final texts = context.texts;
    if (!await _choosePin(texts.lockChoose) || !mounted) return;
    _say(texts.lockOnDone);
    if (!_hasFinger) return;
    final isWanted = await ask(
      context,
      title: texts.lockFingerAsk,
      body: texts.lockFingerAskBody,
      yes: texts.lockFingerYes,
      no: texts.lockFingerLater,
    );
    if ((isWanted ?? false) && mounted) await _allowFinger();
  }

  /// It has to be recognised once before it is counted on.
  Future<void> _allowFinger() async {
    final answer = await ref
        .read(biometricsProvider)
        .recognise(fingerWords(context));
    if (!mounted) return;
    if (answer == .yes) {
      await _write(const {.lockBiometrics: '1'});
    } else {
      _say(context.texts.lockFingerNot);
    }
  }

  Future<void> _changeFinger({required bool isOn}) async {
    if (!isOn) {
      await _write(const {.lockBiometrics: null});
    } else if (await isKnown(context) && mounted) {
      await _allowFinger();
    }
  }

  Future<void> _changeDelay(LockDelay chosen, LockDelay now) async {
    if (chosen.time > now.time && !await isKnown(context)) return;
    if (mounted) await _write({.lockTimeout: '${chosen.time.inSeconds}'});
  }

  Future<void> _changePin() async {
    final texts = context.texts;
    if (!await isKnown(context) || !mounted) return;
    if (await _choosePin(texts.lockChooseOther)) _say(texts.lockChanged);
  }

  Future<void> _switchOff() async {
    final texts = context.texts;
    final keeper = ref.read(lockKeeperProvider);
    final store = ref.read(storeProvider);
    if (!await isKnown(context) || !mounted) return;
    if (await tryToSave(context, () => keeper.switchOff(store)) && mounted) {
      _say(texts.lockOffDone);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final read = ref.watch(settingsProvider);
    final settings = read.value;
    final isOn = ref.watch(lockIsOnProvider);
    return Scaffold(
      appBar: AppBar(title: PageTitle(texts.lockTitle)),
      body: SafeArea(
        child: settings == null
            ? read.hasError
                  ? Message(sentence: texts.notRead)
                  : const SizedBox.shrink()
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Text(texts.lockWhat),
                  const SizedBox(height: 12),
                  ...isOn ? _whenOn(settings) : _whenOff(settings),
                  const SizedBox(height: 24),
                  Text(
                    defaultTargetPlatform == TargetPlatform.iOS
                        ? texts.lockShotsPhone
                        : texts.lockShots,
                  ),
                ],
              ),
      ),
    );
  }

  /// What helps once the PIN is forgotten, and what does not yet.
  List<Widget> _whenForgotten(
    Map<SettingKey, String> settings, {
    bool usesFinger = false,
  }) {
    final texts = context.texts;
    return [
      Text(usesFinger ? texts.lockForgottenSayFinger : texts.lockForgottenSay),
      if (!settings.containsKey(SettingKey.lockPassphrase)) ...[
        const SizedBox(height: 12),
        Text(
          ref.watch(lastBackupProvider) == null
              ? texts.lockNoBackup
              : texts.lockOldBackup,
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => openPage(context, const BackupForm()),
          child: Text(texts.backupNow, textAlign: TextAlign.center),
        ),
      ],
    ];
  }

  List<Widget> _whenOff(Map<SettingKey, String> settings) {
    final texts = context.texts;
    return [
      ..._whenForgotten(settings),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: () => unawaited(_switchOn()),
        child: Text(texts.lockChoose, textAlign: TextAlign.center),
      ),
    ];
  }

  List<Widget> _whenOn(Map<SettingKey, String> settings) {
    final texts = context.texts;
    final delay = LockDelay.of(settings);
    final usesFinger = settings[SettingKey.lockBiometrics] == '1';
    return [
      if (_hasFinger || usesFinger)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(texts.lockFinger),
          value: usesFinger,
          onChanged: (isOn) => unawaited(_changeFinger(isOn: isOn)),
        ),
      FormTitle(texts.lockWhen),
      Chips(
        children: [
          for (final one in LockDelay.values)
            ChoiceChip(
              showCheckmark: false,
              label: ChipText(
                one == .none
                    ? texts.lockAtOnce
                    : texts.lockMinutes(one.time.inMinutes),
              ),
              selected: one == delay,
              onSelected: (_) => unawaited(_changeDelay(one, delay)),
            ),
        ],
      ),
      const SizedBox(height: 20),
      OutlinedButton(
        onPressed: () => unawaited(_changePin()),
        child: Text(texts.lockChooseOther, textAlign: TextAlign.center),
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => unawaited(_switchOff()),
        child: Text(texts.lockOff, textAlign: TextAlign.center),
      ),
      const SizedBox(height: 12),
      ..._whenForgotten(settings, usesFinger: usesFinger),
    ];
  }
}
