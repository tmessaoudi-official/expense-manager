import 'dart:async';

import 'package:expense_manager/moving/moving_desk.dart';
import 'package:expense_manager/moving/moving_draft.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps what the user said of the file.
typedef MovingSay = void Function(MovingDraft draft);

/// A page on one part of the file of another app (`SCR-012`). What the user
/// says there is kept at once: it has nothing to save.
class MovingPage extends ConsumerWidget {
  const new({
    required this.title,
    required this.parts,
    this.hasAmounts = true,
    super.key,
  });

  final String title;
  final bool hasAmounts;
  final List<Widget> Function(
    BuildContext context,
    MovingDraft draft,
    MovingSay say,
  )
  parts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(movingDeskProvider);
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(title),
        actions: [if (hasAmounts) const AmountsEye(), const SizedBox(width: 8)],
      ),
      body: draft == null
          ? null
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: parts(
                  context,
                  draft,
                  (next) => unawaited(
                    tryToSave(
                      context,
                      () => ref.read(movingDeskProvider.notifier).change(next),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

/// Words above or between the lines of a page.
class MovingNote extends StatelessWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: Text(text),
  );
}

/// A button under the words it is about.
class MovingAction extends StatelessWidget {
  const new(this.text, {required this.onPressed, super.key});

  final String text;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      // Blue words alone would look like the name of a group.
      child: OutlinedButton(onPressed: onPressed, child: Text(text)),
    ),
  );
}

/// Ticks all of a group, or none of it.
class MovingTickAll extends StatelessWidget {
  const new({required this.isAll, required this.onChanged, super.key});

  /// Whether each of them is ticked.
  final bool isAll;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MovingAction(
    isAll ? context.texts.movingTickNone : context.texts.movingTickAll,
    onPressed: () => onChanged(!isAll),
  );
}

/// One of the things to choose between.
typedef MovingOption<T> = ({T value, String name, String? more, bool isChosen});

/// Lets the user choose one of a few things. Null when they chose none.
Future<T?> pickOption<T extends Object>(
  BuildContext context, {
  required String title,
  required List<MovingOption<T>> options,
  bool hasAmounts = false,
}) => showSheet<T>(
  context,
  Builder(
    builder: (context) => ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        SheetTitle(title, hasAmounts: hasAmounts),
        for (final (:value, :name, :more, :isChosen) in options)
          ListTile(
            title: Text(name),
            subtitle: more == null ? null : Text(more),
            selected: isChosen,
            trailing: isChosen ? const Icon(Icons.check) : null,
            onTap: () => Navigator.of(context).pop(value),
          ),
      ],
    ),
  ),
);
