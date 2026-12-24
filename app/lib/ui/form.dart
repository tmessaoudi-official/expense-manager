import 'package:expense_manager/ui/formats.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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

  /// Runs [change], then closes the form. False when it is still open.
  Future<bool> saveAndClose(Future<void> Function() change) async {
    if (_isSaving) return false;
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context)!;
    setState(() => _isSaving = true);
    final isSaved = await tryToSave(context, change);
    if (!isSaved) {
      if (mounted) setState(() => _isSaving = false);
      return false;
    }
    if (route.isCurrent) {
      navigator.pop();
    } else if (route.isActive) {
      navigator.removeRoute(route);
    }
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
    child: form,
  );

  /// Asks before what was typed is dropped.
  Future<bool> mayLeave() async =>
      !_isTouched ||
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
  const new({required this.onSave, this.label, super.key});

  final VoidCallback? onSave;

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
        child: Text(label ?? context.texts.save, textAlign: TextAlign.center),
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
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.texts.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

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
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth:
          context.dependOnInheritedWidgetOfExactType<_Room>()?.width ??
          double.infinity,
    ),
    child: Text(text, softWrap: true, maxLines: 4),
  );
}
