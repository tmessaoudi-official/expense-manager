import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Whether amounts can be read under it (`TRU-004`). Above every page, sheet
/// and dialog; without one, they can.
class AmountsScope extends InheritedWidget {
  const new({
    required this.isOn,
    required this.isShown,
    required this.onToggle,
    required super.child,
    super.key,
  });

  /// The user wants them hidden.
  final bool isOn;

  /// And asked to see them for now.
  final bool isShown;
  final VoidCallback onToggle;

  /// What stands in the place of a figure.
  static const mask = '•••';

  static AmountsScope? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AmountsScope>();

  static bool hides(BuildContext context) => switch (_of(context)) {
    AmountsScope(:final isOn, :final isShown) => isOn && !isShown,
    null => false,
  };

  @override
  bool updateShouldNotify(AmountsScope old) =>
      isOn != old.isOn || isShown != old.isShown;
}

/// A figure that stands alone. While it is hidden, a touch shows the amounts
/// and opens nothing. A screen reader has the eye for it.
class Touchable extends StatelessWidget {
  const new({required this.isHidden, required this.child, super.key});

  final bool isHidden;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    // The same tree either way: nothing below loses what it holds.
    excludeFromSemantics: true,
    behavior: HitTestBehavior.translucent,
    onTap: isHidden ? AmountsScope._of(context)?.onToggle : null,
    child: child,
  );
}

/// In the place of something that shows amounts and cannot be masked: a touch
/// shows all of them.
class AmountsCover extends StatelessWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainerHigh,
    child: Semantics(
      button: true,
      hint: AppLocalizations.of(context).showAmounts,
      child: InkWell(
        onTap: AmountsScope._of(context)?.onToggle,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.visibility_outlined, size: 32),
              const SizedBox(height: 8),
              Text(text, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Words in a dialog, with the eye under them once they hid a figure: the one
/// of the page is out of reach.
class SaidWithAmounts extends StatefulWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  State<SaidWithAmounts> createState() => _SaidWithAmountsState();
}

class _SaidWithAmountsState extends State<SaidWithAmounts> {
  bool _hidOne = false;

  @override
  Widget build(BuildContext context) {
    _hidOne |= widget.text.contains(AmountsScope.mask);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [Text(widget.text), if (_hidOne) const AmountsEye()],
    );
  }
}

/// Shows the amounts, and hides them again. Nothing where they always show.
class AmountsEye extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AmountsScope._of(context);
    if (scope == null || !scope.isOn) return const SizedBox.shrink();
    final texts = AppLocalizations.of(context);
    return IconButton(
      tooltip: scope.isShown ? texts.hideAmounts : texts.showAmounts,
      icon: Icon(
        scope.isShown
            ? Icons.visibility_off_outlined
            : Icons.visibility_outlined,
      ),
      onPressed: scope.onToggle,
    );
  }
}
