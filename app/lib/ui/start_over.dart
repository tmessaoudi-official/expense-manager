import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:material_ui/material_ui.dart';

/// Asks before all that is on the phone is erased: a word has to be typed.
Future<bool> agreeToErase(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => const _EraseDialog(),
    ) ??
    false;

/// Where the word is typed that says yes to erasing.
class ConfirmationWord extends StatelessWidget {
  const new({required this.onChanged, super.key});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) =>
      // The label stands above the field: inside, large text cuts it.
      MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppLocalizations.of(context).startOverField),
            const SizedBox(height: 4),
            TextField(
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              onChanged: onChanged,
            ),
          ],
        ),
      );
}

class _EraseDialog extends StatefulWidget {
  const new();

  @override
  State<_EraseDialog> createState() => _EraseDialogState();
}

class _EraseDialogState extends State<_EraseDialog> {
  var _typed = '';

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final word = texts.startOverWord;
    final isSure = _typed.trim().toUpperCase() == word;
    return AlertDialog(
      scrollable: true,
      title: Headline(texts.startOverTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(texts.startOverBody(word)),
          const SizedBox(height: 16),
          ConfirmationWord(onChanged: (text) => setState(() => _typed = text)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(texts.cancel),
        ),
        TextButton(
          onPressed: isSure ? () => Navigator.of(context).pop(true) : null,
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          child: Text(texts.startOverConfirm),
        ),
      ],
    );
  }
}
