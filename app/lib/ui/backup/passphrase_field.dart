import 'package:expense_manager/ui/formats.dart';
import 'package:material_ui/material_ui.dart';

/// Where a passphrase is typed. The keyboard learns nothing from it.
class PassphraseField extends StatefulWidget {
  const new({
    required this.label,
    required this.controller,
    required this.onChanged,
    this.isEnabled = true,
    this.onDone,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final VoidCallback onChanged;
  final bool isEnabled;

  /// The key of the keyboard that ends the typing.
  final VoidCallback? onDone;

  @override
  State<PassphraseField> createState() => _PassphraseFieldState();
}

class _PassphraseFieldState extends State<PassphraseField> {
  bool _isShown = false;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    // The label stands above the field: inside, large text cuts it.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: Text(widget.label)),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Semantics(
                label: widget.label,
                child: TextField(
                  controller: widget.controller,
                  enabled: widget.isEnabled,
                  obscureText: !_isShown,
                  autocorrect: false,
                  enableSuggestions: false,
                  enableIMEPersonalizedLearning: false,
                  // Nothing offers to keep it: it is for no website.
                  autofillHints: null,
                  textInputAction: widget.onDone == null
                      ? TextInputAction.next
                      : TextInputAction.done,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => widget.onChanged(),
                  onSubmitted: widget.onDone == null
                      ? null
                      : (_) => widget.onDone!(),
                ),
              ),
            ),
            IconButton(
              tooltip: _isShown ? texts.passphraseHide : texts.passphraseShow,
              icon: Icon(
                _isShown
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              onPressed: () => setState(() => _isShown = !_isShown),
            ),
          ],
        ),
      ],
    );
  }
}

/// How far a work of a few seconds is. Without an end in sight at first.
class WorkProgress extends StatelessWidget {
  const new({required this.sentence, this.done, super.key});

  final String sentence;

  /// From 0 to 1, or null while nobody knows.
  final double? done;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(liveRegion: true, child: Text(sentence)),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: done, semanticsLabel: sentence),
      ],
    ),
  );
}

/// What went wrong, read out when it appears.
class Trouble extends StatefulWidget {
  const new(this.sentence, {this.said, this.comesIntoView = false, super.key});

  final String sentence;

  /// What a screen reader says of it, when that must not change with it.
  final String? said;

  /// Moves the page to it: large text can leave it under the button.
  final bool comesIntoView;

  @override
  State<Trouble> createState() => _TroubleState();
}

class _TroubleState extends State<Trouble> {
  @override
  void initState() {
    super.initState();
    if (!widget.comesIntoView) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context, alignment: 1);
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Semantics(
      liveRegion: true,
      child: Text(
        widget.sentence,
        semanticsLabel: widget.said,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    ),
  );
}
