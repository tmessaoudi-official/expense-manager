import 'dart:async';

import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/backup/drive_backups.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/backup/backup_form.dart';
import 'package:expense_manager/ui/backup/backup_words.dart';
import 'package:expense_manager/ui/backup/drive_screen.dart';
import 'package:expense_manager/ui/backup/drive_words.dart';
import 'package:expense_manager/ui/backup/export_screen.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:expense_manager/ui/backup/photos_stay.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/health_screen.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Whether something in the ledger keeps a backup from being made.
// The type of an automatically disposed provider is not exported.
// ignore: specify_nonobvious_property_types
final backupBlockedProvider = FutureProvider.autoDispose<bool>((ref) async {
  // Looked at again once an entry was corrected.
  ref.watch(accountsProvider);
  final store = ref.watch(storeProvider);
  return (await store.backup.blocking(ref.watch(changeProvider)())).isNotEmpty;
}, retry: (_, _) => null);

/// The backup of the ledger, and the way back from one (`SCR-023`).
class BackupScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    if (ref.watch(settingsProvider).hasError) {
      return Scaffold(
        appBar: AppBar(title: PageTitle(texts.backupTitle)),
        body: SafeArea(child: Message(sentence: texts.notRead)),
      );
    }
    final last = ref.watch(lastBackupProvider);
    final isBlocked = ref.watch(backupBlockedProvider).value ?? false;
    final chosen = ref.watch(backupReminderProvider);
    return Scaffold(
      appBar: AppBar(title: PageTitle(texts.backupTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Headline(
              last == null
                  ? texts.backupNever
                  : texts.backupLast(context.instant(last.at)),
            ),
            if (last != null) ...[
              const SizedBox(height: 4),
              Text(texts.backupSize(context.fileSize(last.bytes))),
            ],
            if (ref.watch(backupDueProvider).value ?? false) ...[
              const SizedBox(height: 12),
              const BackupDue(),
            ],
            if (ref.watch(unfinishedBackupProvider) case final at?)
              Trouble(texts.backupUnfinished(context.instant(at))),
            const SizedBox(height: 16),
            Text(texts.backupWhat),
            const PhotosStay(),
            if (isBlocked) ...[
              Trouble(texts.backupBlocked),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => openPage(context, const HealthScreen()),
                  child: Text(texts.healthTitle),
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: isBlocked
                  ? null
                  : () => openPage(context, const BackupForm()),
              child: Text(texts.backupNow, textAlign: TextAlign.center),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => unawaited(openBackup(context, ref)),
              child: Text(texts.restoreTitle, textAlign: TextAlign.center),
            ),
            if (ref.watch(driveBackupsProvider) != null) const _DriveTile(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.table_view_outlined),
              title: Text(texts.exportTitle),
              subtitle: Text(texts.exportHint),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openPage(context, const ExportScreen()),
            ),
            FormTitle(texts.backupRemind),
            Chips(
              children: [
                for (final one in BackupReminder.values)
                  ChoiceChip(
                    showCheckmark: false,
                    label: ChipText(switch (one) {
                      BackupReminder.week => texts.remindWeek,
                      BackupReminder.month => texts.remindMonth,
                      BackupReminder.quarter => texts.remindQuarter,
                      BackupReminder.never => texts.remindNever,
                    }),
                    selected: one == chosen,
                    onSelected: (_) => tryToSave(
                      context,
                      () => ref
                          .read(storeProvider)
                          .settings
                          .write(
                            SettingKey.backupReminder,
                            one.name,
                            now: ref.read(clockProvider)().toUtc(),
                          ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The way to the backups that go by themselves, and how they are doing.
class _DriveTile extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final (:frequency, :sentAt, awaitedSince: _, trouble: _) = ref.watch(
      driveSettingsProvider,
    );
    final notice = ref.watch(driveNoticeProvider).value;
    final isOn = ref.watch(driveAccountProvider).value != null;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.cloud_outlined),
        title: Text(texts.driveTitle),
        subtitle: Text(
          notice != null
              ? context.driveNotice(notice)
              : !isOn || frequency == null
              ? texts.driveWhatShort
              : sentAt == null
              ? texts.driveNeverSent
              : texts.driveLastSent(context.instant(sentAt)),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => openPage(context, const DriveScreen()),
      ),
    );
  }
}

/// Says that the last backup is old and that something was written since, or
/// that there is none.
class BackupDue extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Semantics(
    liveRegion: true,
    child: WholeWords(
      ref.watch(lastBackupProvider) == null
          ? context.texts.backupNone
          : context.texts.backupDue,
    ),
  );
}
