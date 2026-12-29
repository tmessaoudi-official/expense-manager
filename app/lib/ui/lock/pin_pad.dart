import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// How many digits a PIN may have.
const pinShortest = 4;
const pinLongest = 12;

/// Where a PIN is typed: on keys of the app, so that no keyboard sees it, or on
/// a real keyboard.
class PinPad extends StatefulWidget {
  const new({
    required this.pin,
    required this.onChanged,
    required this.action,
    required this.onDone,
    super.key,
  });

  final String pin;
  final ValueChanged<String> onChanged;

  /// The words of the button under the keys.
  final String action;

  /// Null while a PIN cannot be taken.
  final VoidCallback? onDone;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  final _keyboard = FocusNode();

  /// Two keys can come before the page is drawn again: none is lost.
  late String _pin = widget.pin;

  @override
  void didUpdateWidget(PinPad old) {
    super.didUpdateWidget(old);
    _pin = widget.pin;
  }

  @override
  void initState() {
    super.initState();
    // What was under it may still hold the keyboard.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _keyboard.requestFocus();
    });
  }

  @override
  void dispose() {
    _keyboard.dispose();
    super.dispose();
  }

  void _add(String digit) {
    if (_pin.length < pinLongest) widget.onChanged(_pin += digit);
  }

  void _erase() {
    if (_pin.isEmpty) return;
    widget.onChanged(_pin = _pin.substring(0, _pin.length - 1));
  }

  VoidCallback? get _done => _pin.length < pinShortest ? null : widget.onDone;

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return .ignored;
    final typed = event.character ?? '';
    if (typed.length == 1 && '0123456789'.contains(typed)) {
      _add(typed);
    } else if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _erase();
    } else if (_keyboard.hasPrimaryFocus &&
        (event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.numpadEnter)) {
      // On a key or a button, it presses that one.
      _done?.call();
    } else {
      return .ignored;
    }
    return .handled;
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _keyboard,
    onKeyEvent: _onKey,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Dots(widget.pin.length),
        const SizedBox(height: 16),
        DigitPad(
          onDigit: (digit) => _add('$digit'),
          onErase: _erase,
          onEraseAll: () => widget.onChanged(_pin = ''),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _done,
          child: Text(widget.action, textAlign: TextAlign.center),
        ),
      ],
    ),
  );
}

/// One for each digit, and never which.
class _Dots extends StatelessWidget {
  const new(this.count);

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      label: context.texts.lockDigits(count),
      child: SizedBox(
        height: 16,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < count || i < pinShortest; i++)
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < count ? colors.primary : null,
                  border: Border.all(
                    color: i < count ? colors.primary : colors.outline,
                    width: 2,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Asks for a new PIN twice.
class NewPin extends StatefulWidget {
  const new({required this.title, required this.onChosen, super.key});

  final String title;

  /// Keeps it. When that fails, the user is still here and may try again.
  final Future<void> Function(String pin) onChosen;

  @override
  State<NewPin> createState() => _NewPinState();
}

class _NewPinState extends State<NewPin> {
  String _pin = '';

  /// The one that was typed first.
  String? _first;
  bool _differed = false;
  bool _isKeeping = false;

  Future<void> _next() async {
    final first = _first;
    if (first == null) {
      setState(() {
        _first = _pin;
        _pin = '';
        _differed = false;
      });
      return;
    }
    if (first != _pin) {
      setState(() {
        _first = null;
        _pin = '';
        _differed = true;
      });
      return;
    }
    setState(() => _isKeeping = true);
    await widget.onChosen(first);
    if (mounted) setState(() => _isKeeping = false);
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final isAgain = _first != null;
    return LockPage(
      title: isAgain ? texts.lockAgain : widget.title,
      isTitleSaid: true,
      sentence: _differed ? texts.lockDiffers : texts.lockChooseHelp,
      isProblem: _differed,
      children: [
        PinPad(
          pin: _pin,
          action: isAgain ? texts.save : texts.next,
          onChanged: (pin) => setState(() => _pin = pin),
          onDone: _isKeeping ? null : _next,
        ),
      ],
    );
  }
}

/// A title, a sentence and what is done with them. The keys stay where they are
/// when a sentence or a button comes: a finger is on its way to them.
class LockPage extends StatelessWidget {
  const new({
    required this.title,
    required this.children,
    this.sentence,
    this.said,
    this.isProblem = false,
    this.isTitleSaid = false,
    super.key,
  });

  final String title;

  /// Whether a screen reader says the title once it is another one.
  final bool isTitleSaid;
  final String? sentence;

  /// What a screen reader says of it, when that must not change with it.
  final String? said;
  final bool isProblem;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sentence = this.sentence;
    return LayoutBuilder(
      builder: (context, room) => SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Padding(
          // What is left of the height, when there is some, is shared.
          padding: EdgeInsets.only(
            top: ((room.maxHeight - 560) / 2).clamp(0, double.infinity),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    liveRegion: isTitleSaid,
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.4,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ExcludeSemantics(
                    excluding: sentence == null,
                    child: Semantics(
                      liveRegion: isProblem,
                      child: Text(
                        sentence ?? ' ',
                        semanticsLabel: said,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: isProblem ? theme.colorScheme.error : null,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
