import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the add sheet (`SCR-003`), from the bar or from an empty screen.
Future<void> showAddSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (context) => const _AddSheet(),
);

class _AddSheet extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final styles = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(texts.addSheetTitle, style: styles.titleLarge),
            const SizedBox(height: 8),
            Text(texts.addSheetNotReady, style: styles.bodyLarge),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(texts.close),
            ),
          ],
        ),
      ),
    );
  }
}
