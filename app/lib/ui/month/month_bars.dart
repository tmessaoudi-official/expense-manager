import 'package:engines/engines.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:material_ui/material_ui.dart';

/// Told apart by people who see colours otherwise, in light and in dark.
const _inLight = Color(0xFF1B5A94);
const _inDark = Color(0xFF5C9BE0);
const _outLight = Color(0xFFA84C06);
const _outDark = Color(0xFFD97B3F);

/// The colour of what came in, or of what went out.
Color barColour(BuildContext context, {required bool isIn}) =>
    switch ((Theme.of(context).brightness, isIn)) {
      (Brightness.light, true) => _inLight,
      (Brightness.light, false) => _outLight,
      (Brightness.dark, true) => _inDark,
      (Brightness.dark, false) => _outDark,
    };

typedef MonthLine = ({Month month, MonthResult? result});

/// One line for each month: its difference in figures, and two bars, money in
/// over money out, on one scale for the currency. A touch chooses the month.
class MonthBars extends StatelessWidget {
  const new({
    required this.currency,
    required this.isAlone,
    required this.months,
    required this.chosen,
    required this.isWithoutOccasional,
    required this.onChosen,
    super.key,
  });

  final Currency currency;

  /// No other currency has a list like it.
  final bool isAlone;
  final List<MonthLine> months;
  final Month chosen;
  final bool isWithoutOccasional;
  final ValueChanged<Month> onChosen;

  MonthFigures? _figuresOf(MonthResult? result) =>
      isWithoutOccasional ? result?.withoutOccasional : result?.all;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final longest = [
      Money.zero(currency),
      for (final (month: _, :result) in months)
        if (_figuresOf(result) case final figures?) ...[
          figures.moneyIn,
          figures.moneyOut,
        ],
    ].reduce((one, other) => one < other ? other : one);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormTitle(
          isAlone
              ? texts.monthByMonth
              : [
                  texts.monthByMonth,
                  context.currencyName(currency),
                ].join(' · '),
        ),
        ExcludeSemantics(
          child: Wrap(
            spacing: 16,
            children: [
              for (final isIn in [true, false])
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: barColour(context, isIn: isIn),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(isIn ? texts.moneyIn : texts.moneyOut),
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        for (final (:month, :result) in months)
          _Line(
            month,
            _figuresOf(result),
            notes: [
              if (result != null) ...[
                if (isWithoutOccasional && result.hasOccasional)
                  texts.monthLeftOut(context.money(result.occasional)),
                if (result.unknown > 0) texts.holdsUnconverted(result.unknown),
              ],
            ],
            longest: longest,
            isChosen: month == chosen,
            onTap: () => onChosen(month),
          ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const new(
    this.month,
    this.figures, {
    required this.notes,
    required this.longest,
    required this.isChosen,
    required this.onTap,
  });

  final Month month;
  final MonthFigures? figures;

  /// What the figures do not hold, in words.
  final List<String> notes;
  final Money longest;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final figures = this.figures;
    final name = context.month(month);
    final style = theme.textTheme.bodyLarge?.copyWith(
      fontWeight: isChosen ? FontWeight.w700 : null,
    );
    return Semantics(
      container: true,
      button: true,
      selected: isChosen,
      label: [
        if (figures == null)
          '$name, ${texts.monthNothing}'
        else
          texts.monthSpoken(
            name,
            context.money(figures.moneyIn),
            context.money(figures.moneyOut),
            context.money(figures.difference),
          ),
        ...notes,
      ].join('. '),
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Ink(
            // Room for a finger, on the line of a month without an entry too.
            decoration: BoxDecoration(
              color: isChosen ? theme.colorScheme.surfaceContainer : null,
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48 - 2 * 10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 16,
                    children: [
                      Text(name, style: style),
                      if (figures == null)
                        Text(texts.monthNothing, style: style)
                      else
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: MoneyText(
                            figures.difference,
                            withSign: true,
                            style: style,
                          ),
                        ),
                    ],
                  ),
                  for (final note in notes) Text(note),
                  if (figures != null) ...[
                    const SizedBox(height: 6),
                    _Bar(figures.moneyIn, longest, isIn: true),
                    const SizedBox(height: 2),
                    _Bar(figures.moneyOut, longest, isIn: false),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const new(this.money, this.longest, {required this.isIn});

  static const _steps = 500;

  final Money money;
  final Money longest;
  final bool isIn;

  @override
  Widget build(BuildContext context) {
    final length = barOf(money, longest, steps: _steps);
    return SizedBox(
      height: 6,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (length > 0)
            Expanded(
              flex: length,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: barColour(context, isIn: isIn),
                  // Flat where it starts, round where it ends.
                  borderRadius: const BorderRadiusDirectional.horizontal(
                    end: Radius.circular(3),
                  ),
                ),
              ),
            ),
          if (length < _steps) Spacer(flex: _steps - length),
        ],
      ),
    );
  }
}
