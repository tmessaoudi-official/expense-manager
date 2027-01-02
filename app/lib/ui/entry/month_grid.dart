import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/worth.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

/// The days of a month in weeks, each with what it cost and brought in whole
/// units. A screen reader hears the exact amounts.
class MonthGrid extends ConsumerWidget {
  const new(
    this.month, {
    required this.days,
    required this.currency,
    required this.today,
    required this.chosen,
    required this.onDay,
    super.key,
  });

  final Month month;

  /// Null while they are read: the days stand there without a figure.
  final MonthDays? days;
  final Currency? currency;
  final Day today;
  final Day? chosen;
  final ValueChanged<Day> onDay;

  /// Larger letters would leave no room for the figures of a day, and they are
  /// told in full once it is touched.
  static const _largest = 1.3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final first = ref.watch(firstWeekdayProvider);
    // As the platform counts them: Sunday is the first.
    final names = MaterialLocalizations.of(context).narrowWeekdays;
    final start = month.first.addDays(-((month.first.weekday - first) % 7));
    final weeks = [
      for (var day = start; day <= month.last; day = day.addDays(7)) day,
    ];
    MonthDay? of(Day day) => switch ((days, currency)) {
      (final days?, final currency?) => days.on(day, currency),
      _ => null,
    };
    double heightOf(BuildContext context, Day week) {
      var most = 2;
      for (var index = 0; index < 7; index++) {
        final day = week.addDays(index);
        if (Month.of(day) != month) continue;
        final count = _figuresOf(of(day)).length;
        if (count > most) most = count;
      }
      return heightOfDay(most, MediaQuery.textScalerOf(context));
    }

    final shown = [
      for (var day = month.first; day <= month.last; day = day.addDays(1))
        (day, of(day)),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: _largest,
            child: Builder(
              builder: (context) => Column(
                children: [
                  ExcludeSemantics(
                    child: Row(
                      children: [
                        for (var index = 0; index < 7; index++)
                          Expanded(
                            child: Text(
                              names[(first + index) % 7],
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final week in weeks)
                    Row(
                      children: [
                        for (var index = 0; index < 7; index++)
                          Expanded(
                            child: switch (week.addDays(index)) {
                              final day when Month.of(day) == month => _Cell(
                                day,
                                of: of(day),
                                today: today,
                                isChosen: day == chosen,
                                height: heightOf(context, week),
                                onTap: () => onDay(day),
                              ),
                              _ => const SizedBox.shrink(),
                            },
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: ExcludeSemantics(
              child: Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  _Key(texts.calendarPast, const _Edge(isDashed: false)),
                  _Key(texts.calendarComing, const _Edge(isDashed: true)),
                  if (shown.any((one) => one.$2?.isMarked ?? false))
                    _Key(texts.calendarOther, const Center(child: _Dot())),
                  if (!AmountsScope.hides(context) &&
                      shown.any((one) => _isPlanned(one.$2)))
                    Text(
                      texts.calendarItalic,
                      style: const TextStyle(fontStyle: FontStyle.italic),
                    ),
                  if (currency case final currency?)
                    Text(
                      texts.calendarRounded(context.currencyInside(currency)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// How high a day is that has so many [figures]: a day of many makes its week
/// higher, rather than their letters smaller. Android enlarges large letters
/// less than small ones, so each line grows as its own letters do.
double heightOfDay(int figures, TextScaler scaler) {
  double grown(double height, {required double letters}) =>
      height * scaler.scale(letters) / letters;
  return grown(26, letters: 14) + grown(16, letters: 11) * figures;
}

/// What was recorded, then what is planned: they are never added up.
List<({Money money, bool isIn, bool isPlanned})> _figuresOf(MonthDay? of) => [
  if (of != null)
    for (final one in [
      (money: of.moneyOut, isIn: false, isPlanned: false),
      (money: of.moneyIn, isIn: true, isPlanned: false),
      (money: of.plannedOut, isIn: false, isPlanned: true),
      (money: of.plannedIn, isIn: true, isPlanned: true),
    ])
      if (!one.money.isZero) one,
];

bool _isPlanned(MonthDay? day) =>
    day != null && !(day.plannedOut.isZero && day.plannedIn.isZero);

class _Cell extends StatelessWidget {
  const new(
    this.day, {
    required this.of,
    required this.today,
    required this.isChosen,
    required this.height,
    required this.onTap,
  });

  final Day day;
  final MonthDay? of;
  final Day today;
  final bool isChosen;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isHidden = AmountsScope.hides(context);
    final figures = _figuresOf(of);
    final ink = isChosen ? colors.onPrimaryContainer : colors.onSurface;
    final small = theme.textTheme.labelSmall?.copyWith(color: ink);
    return Semantics(
      button: true,
      selected: isChosen,
      label: _said(context),
      onTap: onTap,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.all(1),
        child: _Edge(
          isDashed: day > today,
          isChosen: isChosen,
          child: InkWell(
            borderRadius: _Edge.corners,
            onTap: onTap,
            child: SizedBox(
              height: height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(3),
                    child: Column(
                      children: [
                        // Its number is told apart, and the edge is for the
                        // day that is touched: today can be both.
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: day == today
                              ? BoxDecoration(
                                  color: colors.primary,
                                  borderRadius: BorderRadius.circular(10),
                                )
                              : null,
                          child: Text(
                            '${day.day}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: day == today ? colors.onPrimary : ink,
                              fontWeight: day == today ? FontWeight.bold : null,
                            ),
                          ),
                        ),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: isHidden && figures.isNotEmpty
                                ? Text(AmountsScope.mask, style: small)
                                : Column(
                                    children: [
                                      for (final one in figures)
                                        Text(
                                          wholeUnits(
                                            one.money,
                                            context.language,
                                            isIn: one.isIn,
                                          ),
                                          textDirection: TextDirection.ltr,
                                          style: small?.copyWith(
                                            fontWeight: one.isIn
                                                ? FontWeight.bold
                                                : null,
                                            fontStyle: one.isPlanned
                                                ? FontStyle.italic
                                                : null,
                                          ),
                                        ),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (of?.isMarked ?? false)
                    PositionedDirectional(
                      top: 2,
                      end: 1,
                      child: _Dot(isOnToday: day == today),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _said(BuildContext context) {
    final texts = context.texts;
    final figures = _figuresOf(of);
    final isMarked = of?.isMarked ?? false;
    return [
      context.dayAndDate(day, today: today),
      for (final (:money, :isIn, :isPlanned) in figures)
        switch ((isIn, isPlanned)) {
          (false, false) => texts.calendarSaidOut,
          (true, false) => texts.calendarSaidIn,
          (false, true) => texts.calendarSaidToPay,
          (true, true) => texts.calendarSaidToCome,
        }(context.money(money)),
      if (isMarked) texts.calendarSaidOther,
      if (of != null && figures.isEmpty && !isMarked)
        if (day > MonthDays.lastPlanned(today))
          texts.calendarSaidUnknown
        else
          texts.calendarSaidNothing,
    ].join(', ');
  }
}

/// [money] without what comes after the point, and with its way: "-26", or
/// "+2 314". Never nothing for what is not nothing: "-<1".
String wholeUnits(Money money, String language, {required bool isIn}) {
  final unit = BigInt.from(10).pow(money.currency.storageExponent).toInt();
  // What came back can be more than what went out, which turns it round.
  final minor = money.minor.abs();
  final sign = isIn != money.isNegative ? '+' : '-';
  if (minor < unit) return '$sign<1';
  final whole = (minor + unit ~/ 2) ~/ unit; // one currency: its own unit
  return '$sign${NumberFormat.decimalPattern(language).format(whole)}';
}

/// The day holds something that is in none of its figures.
class _Dot extends StatelessWidget {
  const new({this.isOnToday = false});

  /// On a small phone it can touch the filled number of today: a light ring
  /// keeps the two apart.
  final bool isOnToday;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: isOnToday ? 8 : 5,
      height: isOnToday ? 8 : 5,
      margin: isOnToday ? null : const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        color: colors.onSurfaceVariant,
        shape: BoxShape.circle,
        border: isOnToday
            ? Border.all(width: 1.5, color: colors.surface)
            : null,
      ),
    );
  }
}

/// What a mark of the calendar stands for.
class _Key extends StatelessWidget {
  const new(this.text, this.mark);

  final String text;
  final Widget mark;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox.square(dimension: 16, child: mark),
      const SizedBox(width: 8),
      Flexible(child: Text(text)),
    ],
  );
}

/// A day that is over is filled. One to come is not, and its edge is dashed.
class _Edge extends StatelessWidget {
  const new({required this.isDashed, this.isChosen = false, this.child});

  final bool isDashed;
  final bool isChosen;
  final Widget? child;

  static final BorderRadius corners = BorderRadius.circular(6);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return CustomPaint(
      foregroundPainter: _EdgePainter(
        colour: isChosen ? colors.primary : colors.outline,
        width: isChosen ? 2 : 1,
        isDashed: isDashed,
        isShown: isDashed || isChosen,
      ),
      child: Material(
        color: isChosen
            ? colors.primaryContainer
            : isDashed
            ? Colors.transparent
            : colors.surfaceContainerHighest,
        borderRadius: corners,
        child: child ?? const SizedBox.expand(),
      ),
    );
  }
}

class _EdgePainter extends CustomPainter {
  const new({
    required this.colour,
    required this.width,
    required this.isDashed,
    required this.isShown,
  });

  final Color colour;
  final double width;
  final bool isDashed;
  final bool isShown;

  static const double _dash = 3;

  @override
  void paint(Canvas canvas, Size size) {
    if (!isShown) return;
    final paint = Paint()
      ..color = colour
      ..strokeWidth = width
      ..style = PaintingStyle.stroke;
    final edge = Path()
      ..addRRect(
        _Edge.corners.toRRect((Offset.zero & size).deflate(width / 2)),
      );
    if (!isDashed) {
      canvas.drawPath(edge, paint);
      return;
    }
    for (final metric in edge.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 2 * _dash) {
        canvas.drawPath(metric.extractPath(at, at + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_EdgePainter old) =>
      old.colour != colour ||
      old.width != width ||
      old.isDashed != isDashed ||
      old.isShown != isShown;
}
