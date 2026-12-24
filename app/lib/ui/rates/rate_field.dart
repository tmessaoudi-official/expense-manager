import 'package:engines/engines.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/rates/rate_words.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Where a rate is typed. It says what a rate looks like once it is wrong.
class RateField extends StatelessWidget {
  const new({
    required this.base,
    required this.quote,
    required this.controller,
    required this.onChanged,
    this.autofocus = false,
    super.key,
  });

  final Currency base;
  final Currency quote;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final value = parseRate(controller.text);
    return TextField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      // Room to see what is under it as well, while it is typed.
      scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
      // Longer than any rate.
      inputFormatters: [LengthLimitingTextInputFormatter(24)],
      decoration: InputDecoration(
        // It shrinks rather than being cut.
        label: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(context.texts.rateFor(base.code, quote.code)),
        ),
        // Read back the other way round, where a rate typed upside down shows.
        helperText: value == null
            ? null
            : context.texts.worth(context.turnedRate(base, quote, value)),
        errorText: controller.text.trim().isEmpty || value != null
            ? null
            : context.texts.rateWrong,
      ),
      onChanged: onChanged,
    );
  }
}

/// Asks for the rate the money was changed at, to work out the second amount
/// (`LED-006` acceptance 1). Null when it is closed without an answer.
Future<AppliedRate?> askRate(
  BuildContext context, {
  required Currency from,
  required Currency to,
  required Day day,
  required bool isLargerOne,
}) => showModalBottomSheet<AppliedRate>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: _RateSheet(
      base: isLargerOne ? from : to,
      quote: isLargerOne ? to : from,
      from: from,
      day: day,
    ),
  ),
);

class _RateSheet extends StatefulWidget {
  const new({
    required this.base,
    required this.quote,
    required this.from,
    required this.day,
  });

  final Currency base;
  final Currency quote;
  final Currency from;
  final Day day;

  @override
  State<_RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends State<_RateSheet> {
  bool _isSwapped = false;
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final value = parseRate(_text.text);
    final (base, quote) = _isSwapped
        ? (widget.quote, widget.base)
        : (widget.base, widget.quote);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              texts.rateTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: RateField(
                    base: base,
                    quote: quote,
                    controller: _text,
                    autofocus: true,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: texts.rateSwap,
                  icon: const Icon(Icons.swap_vert),
                  onPressed: () => setState(() => _isSwapped = !_isSwapped),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: value == null
                    ? null
                    : () => Navigator.of(context).pop(
                        AppliedRate.of(
                          FxRate(
                            base: base,
                            quote: quote,
                            value: value,
                            day: widget.day,
                            provider: FxProvider.user,
                          ),
                          from: widget.from,
                          day: widget.day,
                        ),
                      ),
                child: Text(texts.done),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
