import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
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
    // A key would show the whole of an amount that is hidden: like a password,
    // it is written anew.
    final typed = amount.isKept && AmountsScope.hides(context)
        ? const TypedAmount()
        : amount;
    return DigitPad(
      onDigit: (digit) => onChanged(typed.digit(digit, currency)),
      onErase: () => onChanged(typed.erase()),
      onEraseAll: () => onChanged(const TypedAmount()),
      corner: currency.storageExponent == 0
          ? null
          : _Key(
              label: separator,
              meaning: texts.decimalKey,
              onTap: () => onChanged(typed.point(currency)),
            ),
    );
  }
}

/// Ten digits and a key that erases, at the places of a telephone.
class DigitPad extends StatelessWidget {
  const new({
    required this.onDigit,
    required this.onErase,
    required this.onEraseAll,
    this.corner,
    super.key,
  });

  final ValueChanged<int> onDigit;
  final VoidCallback onErase;
  final VoidCallback onEraseAll;

  /// What stands at the left of the zero.
  final Widget? corner;

  @override
  Widget build(BuildContext context) {
    Widget digit(int digit) =>
        _Key(label: '$digit', onTap: () => onDigit(digit));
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
              corner ?? const Expanded(child: SizedBox(height: _Key.height)),
              digit(0),
              _Key(
                icon: Icons.backspace_outlined,
                meaning: context.texts.eraseKey,
                onTap: onErase,
                onLongPress: onEraseAll,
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
    // What was there before anyone typed can be hidden, not what is typed.
    final isHidden = amount.isKept && AmountsScope.hides(context);
    final said = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        format.around(
          isHidden ? AmountsScope.mask : amount.written(locale, currency),
        ),
        semanticsLabel: isHidden ? context.texts.amountIsHidden : null,
        // Read from left to right in every language.
        textDirection: TextDirection.ltr,
        maxLines: 1,
        style: (style ?? theme.textTheme.displayMedium)?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
          color: amount.isEmpty
              ? theme.colorScheme.outline
              : theme.colorScheme.onSurface,
        ),
      ),
    );
    return Touchable(isHidden: isHidden, child: said);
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
          Row(
            children: [
              Expanded(
                child: TypedAmountText(
                  amount: _amount,
                  currency: widget.currency,
                ),
              ),
              if (_amount.isKept) const AmountsEye(),
            ],
          ),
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
