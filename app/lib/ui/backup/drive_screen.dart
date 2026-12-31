import 'dart:async';

import 'package:expense_manager/backup/drive_backups.dart';
import 'package:expense_manager/platform/drive_client.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/backup/backup_words.dart';
import 'package:expense_manager/ui/backup/drive_form.dart';
import 'package:expense_manager/ui/backup/drive_list_screen.dart';
import 'package:expense_manager/ui/backup/drive_words.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:expense_manager/ui/backup/restore_screen.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Connects the account the user picks. Null when it is done or nobody looks
/// any more, or why not.
Future<String?> connectDrive(
  BuildContext context,
  WidgetRef ref,
  DriveBackups drive,
) async {
  // The page may be left meanwhile, and the account is connected all the same.
  final app = ProviderScope.containerOf(context, listen: false);
  try {
    await drive.connect(ref.read(storeProvider));
    app.invalidate(driveAccountProvider);
    return null;
    // Whatever Google or the phone answered, nothing is connected.
    // ignore: avoid_catches_without_on_clauses
  } catch (error) {
    if (!context.mounted) return null;
    return error is DriveRefused && error.problem == .connect
        ? context.texts.driveNotAllowed
        : context.driveProblem(error);
  }
}

/// Lets the user bring a backup back: from Drive, or from a file. Where there
/// is no way to Drive, nothing is asked.
Future<void> openBackup(BuildContext context, WidgetRef ref) async {
  final drive = ref.read(driveBackupsProvider);
  if (drive == null) return await pickBackup(context, ref);
  final texts = context.texts;
  final fromDrive = await showSheet<bool>(
    context,
    ListView(
      shrinkWrap: true,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: FormTitle(texts.restoreWhere),
        ),
        for (final (isDrive, icon, name) in [
          (true, Icons.cloud_outlined, texts.driveTitle),
          (false, Icons.insert_drive_file_outlined, texts.restoreFromFile),
        ])
          Builder(
            builder: (context) => ListTile(
              leading: Icon(icon),
              title: Text(name),
              onTap: () => Navigator.of(context).pop(isDrive),
            ),
          ),
      ],
    ),
  );
  if (fromDrive == null || !context.mounted) return;
  if (!fromDrive) return await pickBackup(context, ref);
  final messenger = ScaffoldMessenger.of(context);
  if (await drive.account() == null) {
    if (!context.mounted) return;
    final problem = await connectDrive(context, ref, drive);
    if (problem != null) {
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(problem)));
      return;
    }
  }
  if (context.mounted) await openPage(context, const DriveListScreen());
}

/// The backups that go to Google Drive by themselves.
class DriveScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<DriveScreen> createState() => _DriveScreenState();
}

class _DriveScreenState extends ConsumerState<DriveScreen> {
  String? _work;
  String? _problem;

  Future<void> _run(String work, Future<String?> Function() what) async {
    if (_work != null) return;
    setState(() {
      _work = work;
      _problem = null;
    });
    String? problem;
    try {
      problem = await what();
      // The network, the phone and the ledger can each refuse.
      // ignore: avoid_catches_without_on_clauses
    } catch (error) {
      if (mounted) problem = context.driveProblem(error);
    }
    if (!mounted) return;
    setState(() {
      _work = null;
      _problem = problem;
    });
  }

  Future<void> _connect(DriveBackups drive) =>
      _run(context.texts.driveConnecting, () async {
        final problem = await connectDrive(context, ref, drive);
        if (problem != null || !mounted) return problem;
        final store = ref.read(storeProvider);
        // Nothing of value here: perhaps it is over there.
        if (!await store.backup.hasSomething()) {
          final files = await drive.list(store);
          if (files.isNotEmpty && mounted) {
            unawaited(openPage(context, const DriveListScreen()));
          }
          return null;
        }
        // What waited for this can go.
        await drive.sendWhenDue(store);
        return null;
      });

  Future<void> _send(DriveBackups drive) =>
      _run(context.texts.driveSending, () async {
        final store = ref.read(storeProvider);
        final messenger = undoMessenger(context);
        final run = await drive.send(store, asked: true);
        final trouble = await store.settings.read(SettingKey.driveTrouble);
        final frequency = await store.settings.read(SettingKey.driveFrequency);
        if (!mounted) return null;
        final said = context.driveRun(run, DriveTrouble.of(trouble));
        // It stands on the page already, unless the user wants no news of it.
        if (run == .trouble) {
          return DriveFrequency.of(frequency)?.days == null ? said : null;
        }
        if (run != .sent && run != .empty) return said;
        messenger
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(said)));
        return null;
      });

  Future<void> _choose(DriveBackups drive, DriveFrequency frequency) async {
    final store = ref.read(storeProvider);
    if (!await tryToSave(
          context,
          () => drive.chooseFrequency(store, frequency),
        ) ||
        !mounted) {
      return;
    }
    await _run(context.texts.driveSending, () async {
      await drive.sendWhenDue(store);
      return null;
    });
  }

  Future<void> _disconnect(DriveBackups drive) async {
    final texts = context.texts;
    final isAgreed = await confirm(
      context,
      title: texts.driveDisconnectAsk,
      body: texts.driveDisconnectBody,
      action: texts.driveDisconnect,
    );
    if (!isAgreed || !mounted) return;
    // The page may be left meanwhile.
    final app = ProviderScope.containerOf(context, listen: false);
    await _run(texts.driveWorking, () async {
      try {
        await drive.disconnect(ref.read(storeProvider));
      } finally {
        app
          ..invalidate(driveAccountProvider)
          ..invalidate(driveKeyProvider);
      }
      return null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final drive = ref.watch(driveBackupsProvider);
    final (account, key) = (
      ref.watch(driveAccountProvider),
      ref.watch(driveKeyProvider),
    );
    final isRead = account.hasValue && key.hasValue && drive != null;
    return Scaffold(
      appBar: AppBar(title: PageTitle(texts.driveTitle)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ref.watch(settingsProvider).hasError
                  ? Message(sentence: texts.notRead)
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        if (isRead)
                          ...switch (account.value) {
                            null => _toConnect(context, drive),
                            final address => _connected(
                              context,
                              drive,
                              address,
                              hasKey: key.value!,
                            ),
                          },
                      ],
                    ),
            ),
            if (_work case final work?) WorkProgress(sentence: work),
          ],
        ),
      ),
    );
  }

  List<Widget> _toConnect(BuildContext context, DriveBackups drive) {
    final texts = context.texts;
    return [
      Text(texts.driveWhat),
      if (_problem case final problem?) Trouble(problem),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _work == null ? () => unawaited(_connect(drive)) : null,
        child: Text(texts.driveConnect, textAlign: TextAlign.center),
      ),
    ];
  }

  List<Widget> _connected(
    BuildContext context,
    DriveBackups drive,
    String address, {
    required bool hasKey,
  }) {
    final texts = context.texts;
    final settings = ref.watch(driveSettingsProvider);
    final (:frequency, :sentAt, awaitedSince: _, :trouble) = settings;
    final notice = ref.watch(driveNoticeProvider).value;
    final isFree = _work == null;
    return [
      Headline(
        sentAt == null
            ? texts.driveNeverSent
            : texts.driveLastSent(context.instant(sentAt)),
      ),
      const SizedBox(height: 4),
      // A long address may go to a second line there, and not in a word.
      Text(texts.driveAccount(address.replaceFirst('@', '\u200b@'))),
      if (notice != null && notice != .off)
        Trouble(context.driveNotice(notice)),
      if (_problem case final problem?) Trouble(problem),
      const SizedBox(height: 16),
      if (notice == .connect || trouble == .connect)
        FilledButton(
          onPressed: isFree ? () => unawaited(_connect(drive)) : null,
          child: Text(texts.driveConnect, textAlign: TextAlign.center),
        )
      else if (!hasKey) ...[
        Text(texts.driveNoPassphrase),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: isFree
              ? () => openPage(context, const DriveForm(isAnother: false))
              : null,
          child: Text(texts.driveChoosePassphrase, textAlign: TextAlign.center),
        ),
      ] else if (frequency == null)
        Text(texts.driveOffHere)
      else
        FilledButton(
          onPressed: isFree ? () => unawaited(_send(drive)) : null,
          child: Text(texts.driveSendNow, textAlign: TextAlign.center),
        ),
      if (hasKey) ...[
        FormTitle(texts.driveHowOften),
        Chips(
          children: [
            for (final one in DriveFrequency.values)
              ChoiceChip(
                showCheckmark: false,
                label: ChipText(context.frequencyName(one)),
                selected: one == frequency,
                onSelected: isFree
                    ? (_) => unawaited(_choose(drive, one))
                    : null,
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(texts.driveOnlyChanges(DriveBackups.kept)),
      ],
      const SizedBox(height: 16),
      for (final (icon, name, onTap) in [
        (
          Icons.cloud_outlined,
          texts.driveList,
          () => unawaited(openPage(context, const DriveListScreen())),
        ),
        if (hasKey)
          (
            Icons.key_outlined,
            texts.driveOtherPassphrase,
            () =>
                unawaited(openPage(context, const DriveForm(isAnother: true))),
          ),
        (
          Icons.link_off,
          texts.driveDisconnect,
          () => unawaited(_disconnect(drive)),
        ),
      ])
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon),
          title: Text(name),
          onTap: isFree ? onTap : null,
        ),
    ];
  }
}
