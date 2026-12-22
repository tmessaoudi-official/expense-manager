import 'dart:async';

import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/message.dart';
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

    Widget problem(String sentence, {bool canStartOver = false}) => Message(
      title: texts.recoveryTitle,
      sentence: sentence,
      more: canStartOver ? texts.recoveryKept : null,
      actions: [
        const _TryAgain(),
        if (canStartOver)
          TextButton(
            onPressed: () => unawaited(_startOver(context, ref)),
            child: Text(texts.startOver),
          ),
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
          StartView.keyNotKept => problem(texts.recoveryKeyNotKept),
          StartView.failed => problem(texts.recoveryFailed),
        },
      ),
    );
  }

  Future<void> _startOver(BuildContext context, WidgetRef ref) async {
    final isSure = await showDialog<bool>(
      context: context,
      builder: (context) => const _StartOverDialog(),
    );
    if (isSure ?? false) await ref.read(openingProvider.notifier).startOver();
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

class _StartOverDialog extends StatefulWidget {
  const new();

  @override
  State<_StartOverDialog> createState() => _StartOverDialogState();
}

class _StartOverDialogState extends State<_StartOverDialog> {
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
          // The label stands above the field: inside, large text cuts it.
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(texts.startOverField),
                const SizedBox(height: 4),
                TextField(
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (text) => setState(() => _typed = text),
                ),
              ],
            ),
          ),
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
