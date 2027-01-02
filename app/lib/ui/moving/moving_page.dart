import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/moving/moving_desk.dart';
import 'package:expense_manager/moving/moving_draft.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps what the user said of the file.
typedef MovingSay = void Function(MovingDraft draft);

/// What can be done with several lines of a page at once.
typedef MovingDeed = ({
  String name,

  /// How many lines it needs.
  int atLeast,

  /// Why it cannot be done with those. Null when it can.
  String? refusal,

  /// What the draft becomes. Null when the user gave up.
  Future<MovingDraft?> Function() make,
});

/// A page on one part of the file of another app (`SCR-012`). What the user
/// says there is kept at once: it has nothing to save.
class MovingPage extends ConsumerStatefulWidget {
  const new({
    required this.title,
    required this.parts,
    this.several,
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

  /// What can be done with the lines that are [MovingLine]s and have the
  /// chosen identifiers. Null when they are not chosen together.
  final List<MovingDeed> Function(
    BuildContext context,
    MovingDraft draft,
    Set<String> chosen,
  )?
  several;

  @override
  ConsumerState<MovingPage> createState() => _MovingPageState();
}

class _MovingPageState extends ConsumerState<MovingPage> {
  /// The lines that are ticked. Null while each of them opens.
  Set<String>? _chosen;

  void _say(MovingDraft next) => unawaited(
    tryToSave(
      context,
      () => ref.read(movingDeskProvider.notifier).change(next),
    ),
  );

  void _turn(String id) => setState(() {
    final chosen = _chosen ?? const {};
    _chosen = chosen.contains(id) ? chosen.difference({id}) : {...chosen, id};
  });

  Future<void> _make(MovingDeed deed) async {
    final next = await deed.make();
    if (next == null || !mounted) return;
    setState(() => _chosen = null);
    _say(next);
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final draft = ref.watch(movingDeskProvider);
    final chosen = _chosen;
    final several = widget.several;
    return PopScope(
      canPop: chosen == null,
      // The way back ends the choice first.
      onPopInvokedWithResult: (isGone, _) {
        if (!isGone) setState(() => _chosen = null);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: chosen == null
              ? null
              : IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: texts.movingSeveralEnd,
                  onPressed: () => setState(() => _chosen = null),
                ),
          title: PageTitle(widget.title),
          actions: [
            if (several != null && chosen == null && draft != null)
              IconButton(
                icon: const Icon(Icons.checklist),
                tooltip: texts.movingSeveral,
                onPressed: () => setState(() => _chosen = const {}),
              ),
            if (widget.hasAmounts) const AmountsEye(),
            const SizedBox(width: 8),
          ],
        ),
        body: draft == null
            ? null
            : SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: _Choice(
                        chosen: chosen,
                        onTurned: _turn,
                        child: Builder(
                          builder: (context) => ListView(
                            padding: const EdgeInsets.only(bottom: 24),
                            children: widget.parts(context, draft, _say),
                          ),
                        ),
                      ),
                    ),
                    if (chosen != null && several != null)
                      _Deeds(
                        count: chosen.length,
                        deeds: several(context, draft, chosen),
                        onMade: (deed) => unawaited(_make(deed)),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// The lines of a page while several are chosen.
class _Choice extends InheritedWidget {
  const new({
    required this.chosen,
    required this.onTurned,
    required super.child,
  });

  final Set<String>? chosen;
  final ValueChanged<String> onTurned;

  @override
  bool updateShouldNotify(_Choice old) => old.chosen != chosen;
}

/// Whether the lines of this page have boxes now: then nothing else answers.
bool isChoosing(BuildContext context) =>
    context.dependOnInheritedWidgetOfExactType<_Choice>()?.chosen != null;

/// What becomes of the lines that are ticked.
class _Deeds extends StatelessWidget {
  const new({required this.count, required this.deeds, required this.onMade});

  final int count;
  final List<MovingDeed> deeds;
  final ValueChanged<MovingDeed> onMade;

  @override
  Widget build(BuildContext context) {
    final refusal = deeds
        .where((one) => count >= one.atLeast)
        .map((one) => one.refusal)
        .nonNulls
        .firstOrNull;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(refusal ?? context.texts.movingPicked(count)),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final one in deeds)
                  FilledButton.tonal(
                    onPressed: count < one.atLeast || one.refusal != null
                        ? null
                        : () => onMade(one),
                    child: Text(one.name),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A line that opens what can be said of one thing of the file, or that is
/// ticked while several are chosen.
class MovingLine extends StatelessWidget {
  const new({
    required this.title,
    required this.onTap,
    this.id,
    this.said = const [],
    this.money,
    this.leading,
    super.key,
  });

  /// Null for one that is not chosen with others.
  final String? id;
  final String title;
  final List<String> said;
  final Money? money;
  final Widget? leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final choice = context.dependOnInheritedWidgetOfExactType<_Choice>();
    final chosen = choice?.chosen;
    final (id, money) = (this.id, this.money);
    if (chosen != null && id != null) {
      return CheckboxListTile(
        controlAffinity: ListTileControlAffinity.leading,
        value: chosen.contains(id),
        title: Text(title),
        subtitle: Text(
          [if (money != null) context.money(money), ...said].join(' · '),
        ),
        onChanged: (_) => choice!.onTurned(id),
      );
    }
    return LedgerTile(
      leading: leading,
      title: title,
      subtitle: said.isEmpty ? null : said.join(' · '),
      money: money,
      onTap: chosen == null ? onTap : null,
    );
  }
}

/// The name of a part of a page.
class MovingHeading extends StatelessWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: FormTitle(text),
  );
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
