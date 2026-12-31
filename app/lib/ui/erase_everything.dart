import 'dart:async';

import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/backup/drive_backups.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/app.dart';
import 'package:expense_manager/ui/backup/backup_screen.dart';
import 'package:expense_manager/ui/backup/backup_words.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/lock/who_is_there.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/start_over.dart';
import 'package:expense_manager/ui/tabs.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Erases all that the phone holds (`TRU-006`), from the settings.
class EraseScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: PageTitle(context.texts.lockErase)),
    body: SafeArea(
      child: EraseEverything(
        // Whoever finds the phone open does not erase what is behind the lock.
        isAllowed: () => isKnown(context, ref),
        before: OutlinedButton(
          onPressed: () => openPage(context, const BackupScreen()),
          child: Text(
            context.texts.eraseBackupFirst,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  );
}

/// What would be lost, and the word to type before all of it is erased.
class EraseEverything extends ConsumerStatefulWidget {
  const new({this.isAllowed, this.before, super.key});

  /// Asked last, once the word was typed.
  final Future<bool> Function()? isAllowed;

  /// What to do first.
  final Widget? before;

  @override
  ConsumerState<EraseEverything> createState() => _EraseEverythingState();
}

class _EraseEverythingState extends ConsumerState<EraseEverything> {
  String _typed = '';
  bool _isErasing = false;
  bool _hasFailed = false;

  Future<void> _erase() async {
    if (_isErasing) return;
    setState(() {
      _isErasing = true;
      _hasFailed = false;
    });
    // Read now: this page is gone when they are needed.
    final news = ref.read(restoreNewsProvider.notifier);
    final opening = ref.read(openingProvider.notifier);
    final router = ref.read(routerProvider);
    var isBegun = false;
    try {
      final isAllowed =
          await (widget.isAllowed?.call() ?? Future.syncValue(true));
      if (isAllowed && mounted) {
        await opening.erase();
        isBegun = true;
      }
      // Whatever the phone answered, nothing began.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      _hasFailed = true;
    }
    if (isBegun) {
      // The page that was open was one of the ledger that is gone.
      router.go(AppTab.home.path);
      // Said when the new ledger does not open: it was erased all the same.
      news.tell(const LedgerStartedOver());
    } else if (mounted) {
      setState(() => _isErasing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final last = ref.watch(lastBackupProvider);
    final isOnDrive = ref.watch(driveAccountProvider).value != null;
    final word = texts.startOverWord;
    final isSure = _typed.trim().toUpperCase() == word;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        Semantics(header: true, child: Headline(texts.startOverTitle)),
        const SizedBox(height: 16),
        Text(switch (last) {
          final last? => texts.lockEraseLast(context.instant(last.at)),
          // An older ledger may have sent some there.
          null when isOnDrive => texts.eraseDriveKeeps,
          null => texts.lockEraseNone,
        }),
        if (last != null) ...[
          const SizedBox(height: 8),
          Text(texts.lockEraseKeeps),
        ],
        if (isOnDrive) ...[
          const SizedBox(height: 8),
          Text(texts.eraseDriveAccess),
        ],
        if (widget.before case final before?) ...[
          const SizedBox(height: 16),
          before,
        ],
        const SizedBox(height: 16),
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
