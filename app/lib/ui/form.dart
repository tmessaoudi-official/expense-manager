import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/loans.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/loans/loan_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Closes the page or the sheet of [context], and nothing else: another one may
/// have opened above it, from a reminder say, and the user may have closed it.
/// Taken before the work that it waits for.
VoidCallback closing(BuildContext context) {
  final navigator = Navigator.of(context);
  final route = ModalRoute.of(context)!;
  return () {
    if (route.isCurrent) {
      navigator.pop();
    } else if (route.isActive) {
      navigator.removeRoute(route);
    }
  };
}

/// What every form does: it saves once however often it is tapped, closes
/// itself and nothing under it, and asks before it drops what was typed.
mixin SavingForm<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool _isTouched = false;
  bool _isSaving = false;

  bool get isTouched => _isTouched;
  bool get isSaving => _isSaving;

  /// Something was typed or picked.
  void touch(VoidCallback change) => setState(() {
    change();
    _isTouched = true;
  });

  /// Runs [change], then closes the form. False when it is still open. [asks]
  /// comes before, and keeps it open with a no.
  Future<bool> saveAndClose(
    Future<void> Function() change, {
    Future<bool> Function()? asks,
  }) async {
    if (_isSaving) return false;
    final close = closing(context);
    setState(() => _isSaving = true);
    var isAgreed = true;
    final isSaved =
        // A question that cannot be asked is told like a change that fails.
        (asks == null ||
            await tryToSave(context, () async => isAgreed = await asks())) &&
        isAgreed &&
        mounted &&
        await tryToSave(context, change);
    if (!isSaved) {
      if (mounted) setState(() => _isSaving = false);
      return false;
    }
    close();
    return true;
  }

  /// Around the whole form.
  Widget guarded(Widget form, {bool asks = true}) => PopScope(
    canPop: !_isSaving && (!asks || !_isTouched),
    onPopInvokedWithResult: (didPop, _) async {
      // It closes by itself once saved. When that fails, the user is still here
      // to read it, and what they typed too.
      if (didPop || _isSaving) return;
      final navigator = Navigator.of(context);
      if (await mayLeave() && mounted) navigator.pop();
    },
    // What is changed while it is being saved would not be, by a keyboard too.
    child: ExcludeFocus(
      excluding: _isSaving,
      child: AbsorbPointer(absorbing: _isSaving, child: form),
    ),
  );

  /// Asks before what was typed is dropped. [isLost] is for something that is
  /// kept already, and would go too.
  Future<bool> mayLeave({bool isLost = false}) async =>
      !_isTouched && !isLost ||
      await confirm(
        context,
        title: context.texts.leaveTitle,
        body: context.texts.leaveBody,
        action: context.texts.leave,
      );
}

/// The name of a part of a form.
class FormTitle extends StatelessWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

/// The one button that saves, always in sight at the bottom.
class SaveBar extends StatelessWidget {
  const new({required this.onSave, this.label, this.also, super.key});

  final VoidCallback? onSave;

  /// What it writes that may be out of sight.
  final String? also;

  /// What is missing before it can save.
  final String? label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
    child: SizedBox(
      width: double.infinity,
      child: FilledButton(
        // The words of a button that is off are too pale to be an instruction.
        style: label == null
            ? null
            : FilledButton.styleFrom(
                disabledForegroundColor: Theme.of(context)
                    .colorScheme
                    .onSurface,
              ),
        onPressed: onSave,
        child: switch ((label, also)) {
          (null, final also?) when also.isNotEmpty => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.texts.save, textAlign: TextAlign.center),
              // Larger still, the amount that is typed has no room left.
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: Text(
                  also,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: onSave == null
                        ? null
                        : Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
              ),
            ],
          ),
          _ => Text(label ?? context.texts.save, textAlign: TextAlign.center),
        },
      ),
    ),
  );
}

/// Asks before something that has no undo.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async =>
    await ask(
      context,
      title: title,
      body: (context) => body,
      yes: action,
      no: context.texts.cancel,
    ) ??
    false;

/// Asks a question. Null when it was closed without an answer.
Future<bool?> ask(
  BuildContext context, {
  required String title,
  required String Function(BuildContext context) body,
  required String yes,
  required String no,
}) => showDialog<bool>(
  context: context,
  builder: (context) => AlertDialog(
    // Large already, it grows less with the text size of the phone.
    title: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Text(title),
    ),
    content: SingleChildScrollView(child: SaidWithAmounts(body(context))),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(false),
        child: Text(no),
      ),
      FilledButton(
        // A long word in large letters needs the room of the sides.
        style: FilledButton.styleFrom(
          padding: ButtonStyleButton.scaledPadding(
            const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            MediaQuery.textScalerOf(context).scale(1),
          ),
        ),
        onPressed: () => Navigator.of(context).pop(true),
        child: Text(yes),
      ),
    ],
  ),
);

/// Asks before an entry that a statement confirmed is changed. With a yes, the
/// ledger is told that it was asked.
typedef Agreement = ({bool isGiven, bool evenReconciled});

Future<Agreement> agreeToChange(
  BuildContext context,
  EntryRepository entries,
  List<String> ids,
) async {
  final bool isReconciled;
  try {
    isReconciled = await entries.isAnyReconciled(ids);
  } on StoreFailure {
    // The change itself meets it too, and says so.
    return (isGiven: true, evenReconciled: false);
  }
  if (!isReconciled) return (isGiven: true, evenReconciled: false);
  if (!context.mounted) return (isGiven: false, evenReconciled: false);
  final texts = context.texts;
  final isGiven = await confirm(
    context,
    title: texts.reconciledAsk,
    body: texts.reconciledAskBody,
    action: texts.reconciledChange,
  );
  return (isGiven: isGiven, evenReconciled: isGiven);
}

/// Does something to categories, and asks first when a statement holds one of
/// the entries. Null when it was not done.
Future<Categorisation?> sayOfCategories(
  BuildContext context,
  Future<Categorisation> Function({required bool evenReconciled}) change,
) async {
  Categorisation? said;
  var isHeld = false;
  await tryToSave(context, () async {
    try {
      said = await change(evenReconciled: false);
    } on EntryReconciled {
      isHeld = true;
    }
  });
  if (!isHeld || !context.mounted) return said;
  final texts = context.texts;
  final isGiven = await confirm(
    context,
    title: texts.reconciledAsk,
    body: texts.guessAskBody,
    action: texts.reconciledChange,
  );
  if (!isGiven || !context.mounted) return null;
  await tryToSave(context, () async {
    said = await change(evenReconciled: true);
  });
  return said;
}

/// Deletes an entry and offers to bring it back. False when it is still there.
Future<bool> deleteEntry(
  BuildContext context,
  WidgetRef ref,
  Entry entry,
) async {
  final messenger = undoMessenger(context);
  final texts = context.texts;
  // Read now: the row that asked may be gone when the user changes their mind.
  final (entries, change) = (
    ref.read(storeProvider).entries,
    ref.read(changeProvider),
  );
  final owed = owedWithout(ref, entry);
  final agreed = await agreeToChange(context, entries, [entry.id!]);
  if (!agreed.isGiven || !context.mounted) return false;
  if (!await tryToSave(
    context,
    () => entries.delete(
      entry.id!,
      change(),
      evenReconciled: agreed.evenReconciled,
    ),
  )) {
    return false;
  }
  offerUndoOfDelete(messenger, texts, entries, change, entry, owed: await owed);
  return true;
}

/// What is owed today without [entry], when it is a loan: once it is deleted,
/// what it was owed for may stay (`LED-020` acceptance 10). Null for the rest,
/// and when it cannot be read.
Future<OwedBy?> owedWithout(WidgetRef ref, Entry entry) async {
  if (entry is! Payment || !entry.isLoan) return null;
  final name = entry.splits.single.person;
  if (name == null) return null;
  final today = ref.read(todayProvider);
  try {
    final loans = await ref.read(storeProvider).loans.watch(today).first;
    final around = owedAround(
      loans,
      name: name,
      amount: -entry.typed,
      day: today,
      today: today,
      entryId: entry.id,
    );
    return (name: name, money: around.before);
  } on StoreFailure {
    return null;
  }
}

/// What somebody owes.
typedef OwedBy = ({String name, Money money});

void offerUndoOfDelete(
  UndoPlace messenger,
  AppLocalizations texts,
  EntryRepository entries,
  Change Function() change,
  Entry entry, {
  OwedBy? owed,
}) => offerUndo(
  messenger,
  texts,
  done: (context) => owed == null
      ? texts.entryDeleted
      : '${texts.entryDeleted}. '
            '${context.owed(owed.money, owed.name, say: texts.loanNow)}',
  entryId: entry.id,
  onUndo: () => entries.bringBack(entry.id!, change()),
);

/// Chips side by side. Their words are [ChipText]: they grow with the text size
/// of the phone, and take a second line when one is not enough.
class Chips extends StatelessWidget {
  const new({required this.children, super.key});

  /// What stands beside the words in a chip.
  static const _icon = BoxConstraints.tightFor(width: 20);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, room) => ChipTheme(
      // Left alone, an icon takes as much width as the chip is high.
      data: ChipTheme.of(
        context,
      ).copyWith(avatarBoxConstraints: _icon, deleteIconBoxConstraints: _icon),
      child: _Room(
        // Without an icon and the space around the words.
        width: room.maxWidth - 60,
        child: Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: children,
        ),
      ),
    ),
  );
}

/// The width the words of a chip have at most.
class _Room extends InheritedWidget {
  const new({required this.width, required super.child});

  final double width;

  @override
  bool updateShouldNotify(_Room old) => width != old.width;
}

/// The words of a chip. A chip measures them as if they had its whole width,
/// then hides the lines that do not fit: they are given the width they have.
class ChipText extends StatelessWidget {
  const new(this.text, {this.said, super.key});

  final String text;

  /// What a screen reader says instead, when the words are not enough alone.
  final String? said;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth:
          context.dependOnInheritedWidgetOfExactType<_Room>()?.width ??
          double.infinity,
    ),
    child: Text(text, semanticsLabel: said, softWrap: true, maxLines: 4),
  );
}
