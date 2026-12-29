import 'dart:async';

import 'package:expense_manager/backup/drive_backups.dart';
import 'package:expense_manager/platform/drive_client.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/backup/backup_words.dart';
import 'package:expense_manager/ui/backup/drive_words.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:expense_manager/ui/backup/restore_screen.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What the app put on the Drive of the user, asked for each time.
// The type of an automatically disposed provider is not exported.
// ignore: specify_nonobvious_property_types
final driveFilesProvider = FutureProvider.autoDispose<List<DriveFile>>(
  (ref) async =>
      await ref.watch(driveBackupsProvider)?.list(ref.watch(storeProvider)) ??
      const [],
  retry: (_, _) => null,
);

/// The backups on Google Drive: one is put back, another deleted.
class DriveListScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<DriveListScreen> createState() => _DriveListScreenState();
}

class _DriveListScreenState extends ConsumerState<DriveListScreen> {
  /// What is being done now, and how far it is.
  String? _work;
  double? _done;
  String? _problem;

  Future<void> _run(String work, Future<void> Function() what) async {
    if (_work != null) return;
    setState(() {
      _work = work;
      _done = null;
      _problem = null;
    });
    try {
      await what();
      // The network, Drive and the phone can each refuse.
      // ignore: avoid_catches_without_on_clauses
    } catch (error) {
      if (mounted) _problem = context.driveProblem(error);
    }
    if (mounted) setState(() => _work = null);
  }

  Future<void> _open(DriveBackups drive, DriveFile file) =>
      _run(context.texts.driveDownloading, () async {
        final bytes = await drive.download(
          file,
          onProgress: (done) {
            if (mounted) setState(() => _done = done.clamp(0, 1));
          },
        );
        if (!mounted) return;
        unawaited(
          openPage(context, RestoreScreen(file: bytes, isRecovery: false)),
        );
      });

  Future<void> _delete(DriveBackups drive, DriveFile file) async {
    final texts = context.texts;
    final isAgreed = await confirm(
      context,
      title: texts.driveDeleteAsk,
      body: texts.driveDeleteBody(context.instant(_dateOf(file))),
      action: texts.delete,
    );
    if (!isAgreed || !mounted) return;
    await _run(texts.driveWorking, () async {
      if (!await drive.trash(file) && mounted) _problem = texts.driveLastOne;
      ref.invalidate(driveFilesProvider);
    });
  }

  static DateTime _dateOf(DriveFile file) => file.madeAt ?? file.storedAt;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final drive = ref.watch(driveBackupsProvider);
    final files = ref.watch(driveFilesProvider);
    return PopScope(
      canPop: _work == null,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: _work == null,
          title: PageTitle(texts.driveTitle),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: switch (files) {
                  _ when drive == null => const SizedBox.shrink(),
                  AsyncValue(:final error?, isLoading: false) => Message(
                    sentence: context.driveProblem(error),
                    actions: [
                      FilledButton(
                        onPressed: () => ref.invalidate(driveFilesProvider),
                        child: Text(texts.tryAgain),
                      ),
                    ],
                  ),
                  AsyncValue(value: []) => Message(
                    sentence: texts.driveListEmpty,
                  ),
                  AsyncValue(:final value?) => ListView(
                    padding: const EdgeInsets.only(bottom: 24),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        child: Text(
                          value.length == 1
                              ? '${texts.driveListHelp} ${texts.driveLastOne}'
                              : texts.driveListHelp,
                        ),
                      ),
                      for (final file in value)
                        _FileTile(
                          file,
                          date: context.instant(_dateOf(file)),
                          onOpen: _work == null
                              ? () => unawaited(_open(drive, file))
                              : null,
                          onDelete: _work == null && value.length > 1
                              ? () => unawaited(_delete(drive, file))
                              : null,
                        ),
                    ],
                  ),
                  _ => const Center(child: CircularProgressIndicator()),
                },
              ),
              if (_problem case final problem?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Trouble(problem),
                ),
              if (_work case final work?)
                WorkProgress(sentence: work, done: _done),
            ],
          ),
        ),
      ),
    );
  }
}

class _FileTile extends StatelessWidget {
  const new(
    this.file, {
    required this.date,
    required this.onOpen,
    required this.onDelete,
  });

  final DriveFile file;
  final String date;
  final VoidCallback? onOpen;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final size = context.fileSize(file.bytes);
    return ListTile(
      title: Text(date),
      subtitle: Text(switch (file.phone) {
        final phone? => context.texts.driveFileFrom(size, phone),
        null => size,
      }),
      onTap: onOpen,
      trailing: onDelete == null
          ? null
          : IconButton(
              tooltip: context.texts.driveDelete(date),
              icon: const Icon(Icons.delete_outline),
              onPressed: onDelete,
            ),
    );
  }
}
