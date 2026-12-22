import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The keys of an amount, with the decimals of its currency
/// (docs/spec/05-ux.md §1.1). Every place that takes an amount uses them.
class Keypad extends StatelessWidget {
  const new({
    required this.amount,
    required this.currency,
    required this.onChanged,
    super.key,
  });

  final TypedAmount amount;
  final Currency currency;
  final ValueChanged<TypedAmount> onChanged;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final separator = CurrencyFormat.of(
      context.moneyLocale,
      currency,
    ).decimalSeparator;
    Widget digit(int digit) => _Key(
      label: '$digit',
      onTap: () => onChanged(amount.digit(digit, currency)),
    );
    // Digits stand in the same places in every language.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in const [
            [1, 2, 3],
            [4, 5, 6],
            [7, 8, 9],
          ])
            Row(children: [for (final number in row) digit(number)]),
          Row(
            children: [
              if (currency.storageExponent == 0)
                const Expanded(child: SizedBox(height: _Key.height))
              else
                _Key(
                  label: separator,
                  meaning: texts.decimalKey,
                  onTap: () => onChanged(amount.point(currency)),
                ),
              digit(0),
              _Key(
                icon: Icons.backspace_outlined,
                meaning: texts.eraseKey,
                onTap: () => onChanged(amount.erase()),
                onLongPress: () => onChanged(const TypedAmount()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const new({
    required this.onTap,
    this.label,
    this.icon,
    this.meaning,
    this.onLongPress,
  });

  static const height = 50.0;

  final String? label;
  final IconData? icon;
  final String? meaning;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = this.label;
    return Expanded(
      child: Semantics(
        button: true,
        label: meaning ?? label,
        excludeSemantics: true,
        onTap: onTap,
        child: InkWell(
          onTap: () {
            unawaited(HapticFeedback.selectionClick());
            onTap();
          },
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: height,
            child: Center(
              child: label == null
                  ? Icon(icon, color: theme.colorScheme.onSurfaceVariant)
                  : MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.3,
                      child: Text(
                        label,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The amount being typed, large, with its currency.
class TypedAmountText extends StatelessWidget {
  const new({
    required this.amount,
    required this.currency,
    this.style,
    super.key,
  });

  final TypedAmount amount;
  final Currency currency;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.moneyLocale;
    final format = CurrencyFormat.of(locale, currency);
    final number = amount.written(locale, currency);
    final isAfter = format.symbolPosition == SymbolPosition.after;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        isAfter
            ? '$number\u00a0${format.symbol}'
            : '${format.symbol}\u00a0$number',
        maxLines: 1,
        style: (style ?? theme.textTheme.displayMedium)?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
          color: amount.isEmpty
              ? theme.colorScheme.outline
              : theme.colorScheme.onSurface,
        ),
      ),
    );
  }
}

/// Asks for an amount in a sheet. Null when it is closed without an answer.
Future<TypedAmount?> askAmount(
  BuildContext context, {
  required String title,
  required Currency currency,
  TypedAmount start = const TypedAmount(),
}) => showModalBottomSheet<TypedAmount>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (context) =>
      _AmountSheet(title: title, currency: currency, start: start),
);

class _AmountSheet extends StatefulWidget {
  const new({required this.title, required this.currency, required this.start});

  final String title;
  final Currency currency;
  final TypedAmount start;

  @override
  State<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<_AmountSheet> {
  late TypedAmount _amount = widget.start;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TypedAmountText(amount: _amount, currency: widget.currency),
          const SizedBox(height: 8),
          Keypad(
            amount: _amount,
            currency: widget.currency,
            onChanged: (amount) => setState(() => _amount = amount),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(_amount),
              child: Text(context.texts.done),
            ),
          ),
        ],
      ),
    ),
  );
}
