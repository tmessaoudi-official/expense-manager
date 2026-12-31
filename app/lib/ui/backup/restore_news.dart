import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What became of a restore, over the first page until it was read. Nothing
/// when there was none.
class RestoreNewsBar extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final news = ref.watch(restoreNewsProvider);
    if (news == null || news is LedgerStartedOver) {
      return const SizedBox.shrink();
    }
    final texts = context.texts;
    final colors = Theme.of(context).colorScheme;
    return Card.filled(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      color: colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(switch (news) {
                BackupCameBack(:final entries) => texts.restored(entries),
                BackupDidNotComeBack() => texts.restoredNot,
                LedgerStartedOver() => '',
              }, style: TextStyle(color: colors.onSecondaryContainer)),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: ref.read(restoreNewsProvider.notifier).wasRead,
                child: Text(MaterialLocalizations.of(context).okButtonLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
