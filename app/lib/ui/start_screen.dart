import 'dart:async';

import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/backup/restore_screen.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/start_over.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shown instead of the app while the ledger is not open
/// (docs/spec/06-architecture.md §5.2, "Start-up states").
class StartScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = AppLocalizations.of(context);
    final view = ref.watch(startViewProvider);
    // After a restore, "nothing was changed" would be false.
    final sinceRestore = switch (ref.watch(restoreNewsProvider)) {
      BackupDidNotComeBack() => texts.recoveryErased,
      BackupCameBack() => texts.recoveryRestored,
      LedgerStartedOver() => texts.recoveryStartedOver,
      null => null,
    };

    Widget problem(String sentence, {bool canStartOver = false}) => Message(
      title: texts.recoveryTitle,
      sentence: sentence,
      more: canStartOver ? texts.recoveryKept : null,
      actions: [
        const _TryAgain(),
        if (canStartOver) ...[
          TextButton(
            onPressed: () =>
                unawaited(pickBackup(context, ref, isRecovery: true)),
            child: Text(texts.restoreTitle),
          ),
          TextButton(
            onPressed: () => unawaited(_startOver(context, ref)),
            child: Text(texts.startOver),
          ),
        ],
      ],
    );

    return Scaffold(
      body: SafeArea(
        child: switch (view) {
          StartView.opening || StartView.ready => const _Progress(),
          StartView.locked => Message(
            title: texts.lockedTitle,
            sentence: texts.lockedBody,
            actions: const [_TryAgain()],
          ),
          StartView.newer => Message(
            title: texts.newerTitle,
            sentence: texts.newerBody,
          ),
          StartView.keyAbsent => problem(
            texts.recoveryKeyAbsent,
            canStartOver: true,
          ),
          StartView.keyUnreadable => problem(
            texts.recoveryKeyUnreadable,
            canStartOver: true,
          ),
          StartView.doesNotOpen => problem(
            texts.recoveryDoesNotOpen,
            canStartOver: true,
          ),
          StartView.halfRestored => problem(
            texts.recoveryHalfRestored,
            canStartOver: true,
          ),
          StartView.keyNotKept => problem(
            sinceRestore ?? texts.recoveryKeyNotKept,
          ),
          StartView.notErased => problem(texts.recoveryNotErased),
          StartView.startedOver => problem(
            sinceRestore ?? texts.recoveryStartedOver,
          ),
          StartView.failed => problem(sinceRestore ?? texts.recoveryFailed),
        },
      ),
    );
  }

  Future<void> _startOver(BuildContext context, WidgetRef ref) async {
    // Read now: this page may be gone when they are needed.
    final opening = ref.read(openingProvider.notifier);
    final news = ref.read(restoreNewsProvider.notifier);
    if (!await agreeToErase(context)) return;
    // A backup that came before was erased with the rest.
    if (await opening.startOver() == StartedOver.done) {
      news.tell(const LedgerStartedOver());
    }
  }
}

class _TryAgain extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) => FilledButton(
    onPressed: () => ref.read(openingProvider.notifier).tryAgain(),
    child: Text(AppLocalizations.of(context).tryAgain),
  );
}

/// Appears only when the opening takes longer than usual.
class _Progress extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Center(
    child: TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(seconds: 1),
      curve: const Interval(0.6, 1),
      builder: (context, shown, child) => Opacity(opacity: shown, child: child),
      child: CircularProgressIndicator(
        semanticsLabel: AppLocalizations.of(context).opening,
      ),
    ),
  );
}
