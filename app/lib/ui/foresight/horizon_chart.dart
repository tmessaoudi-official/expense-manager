import 'dart:math';

import 'package:engines/engines.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/month/month_bars.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

/// What a pocket is expected to hold at the end of each day to come, in steps:
/// money moves on a day, not between two (`FOR-002`). Zero is always in it: how
/// far the line stays from it is what matters. Whoever does not see it has the
/// same in words beside it.
class HorizonChart extends StatelessWidget {
  const new(this.horizon, {super.key})
    : reserve = null,
      before = null,
      chosen = null,
      onDay = null;

  /// With its scale, the [reserve], the income that nobody counts on, and days
  /// that can be touched. [before] is what it would be without a purchase that
  /// is tried.
  const new large(
    this.horizon, {
    required Money this.reserve,
    required this.chosen,
    required ValueChanged<Day> this.onDay,
    this.before,
    super.key,
  });

  final Horizon horizon;
  final Horizon? before;
  final Money? reserve;
  final Day? chosen;
  final ValueChanged<Day>? onDay;

  bool get _isLarge => onDay != null;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final line = barColour(context, isIn: true);
    final days = horizon.days;
    final reserve = this.reserve;
    final scale = _Scale.of([
      for (final one in days) ...[one.low.minor, one.high.minor],
      for (final one in before?.days ?? const <HorizonDay>[])
        one.expected.minor,
      if (reserve != null) reserve.minor,
    ], unit: pow(10, days.first.expected.currency.storageExponent).toInt());
    final low = horizon.lowPoint;
    int at(Day day) => day.daysSince(days.first.day);
    LineChartBarData curve(
      Money Function(HorizonDay) of, {
      bool isMain = false,
      List<HorizonDay>? before,
    }) => LineChartBarData(
      // Both corners of each step: the package draws the way back of a range
      // with its steps on the other side.
      spots: [
        for (final (x, one) in (before ?? days).indexed) ...[
          if (x > 0) FlSpot(_across(x), _up(of((before ?? days)[x - 1]).minor)),
          FlSpot(_across(x), _up(of(one).minor)),
        ],
      ],
      color: isMain
          ? line
          : before != null
          ? colors.onSurfaceVariant
          : Colors.transparent,
      barWidth: 2,
      // Told apart by its dots, not by its colour alone.
      dashArray: before == null ? null : const [1, 4],
      isStrokeCapRound: true,
      isStrokeJoinRound: true,
      dotData: FlDotData(
        show: isMain,
        checkToShowDot: (spot, _) =>
            spot.x == at(low.day) && spot.y == low.expected.minor,
        getDotPainter: (_, _, _, _) => FlDotCirclePainter(
          radius: 5,
          color: low.expected.isNegative ? colors.error : line,
          strokeWidth: 2,
          strokeColor: colors.surface,
        ),
      ),
    );
    final hasRange = horizon.week is UsualWeek;
    Widget chart(double labels) => LineChart(
      LineChartData(
        minX: 0,
        maxX: days.length - 1,
        minY: scale.least,
        maxY: scale.most,
        lineBarsData: [
          curve((one) => one.expected, isMain: true),
          if (hasRange) ...[curve((one) => one.low), curve((one) => one.high)],
          if (before case Horizon(:final days))
            curve((one) => one.expected, before: days),
        ],
        betweenBarsData: [
          if (hasRange)
            BetweenBarsData(
              fromIndex: 1,
              toIndex: 2,
              color: line.withValues(alpha: 0.14),
            ),
        ],
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          show: _isLarge,
          drawVerticalLine: false,
          horizontalInterval: scale.step,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: colors.outlineVariant, strokeWidth: 1),
        ),
        extraLinesData: ExtraLinesData(
          extraLinesOnTop: false,
          horizontalLines: [
            HorizontalLine(y: 0, color: colors.outline, strokeWidth: 1),
            if (reserve != null && !reserve.isZero)
              HorizontalLine(
                y: _up(reserve.minor),
                color: colors.onSurfaceVariant,
                strokeWidth: 1.5,
                dashArray: [6, 4],
              ),
          ],
          verticalLines: [
            if (_isLarge)
              for (final one in horizon.flows)
                if (one.kind == FlowKind.otherIncome)
                  VerticalLine(
                    x: _across(at(one.day)),
                    color: colors.onSurfaceVariant,
                    strokeWidth: 1.5,
                    dashArray: [2, 4],
                  ),
            if (chosen case final day?)
              VerticalLine(
                x: _across(at(day)),
                color: colors.onSurface,
                strokeWidth: 1,
              ),
          ],
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          bottomTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: labels > 0,
              reservedSize: labels,
              interval: scale.step,
              minIncluded: scale.least == 0,
              maxIncluded: false,
              getTitlesWidget: (value, _) => Padding(
                padding: const EdgeInsets.only(right: _gap),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    scale.written(value, context.moneyLocale),
                    style: _small(context),
                  ),
                ),
              ),
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          enabled: _isLarge,
          handleBuiltInTouches: false,
          // Wherever the finger is, the nearest day.
          touchSpotThreshold: double.infinity,
          touchCallback: (event, answer) {
            final spot = answer?.lineBarSpots?.firstOrNull;
            // A finger that is put down may be about to scroll the page.
            final isMeant =
                event is FlTapUpEvent ||
                event is FlPanUpdateEvent ||
                event is FlLongPressStart ||
                event is FlLongPressMoveUpdate;
            if (spot == null || !isMeant) return;
            final day = days[spot.x.round()].day;
            if (day != chosen) onDay?.call(day);
          },
        ),
      ),
      duration: Duration.zero,
    );
    return ExcludeSemantics(
      // Time goes from left to right in it, whatever the language.
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: _isLarge
            ? LayoutBuilder(
                builder: (context, room) {
                  final wide = AmountsScope.hides(context)
                      ? 0.0
                      : scale.width(context);
                  // Very large text takes the room of the line: the words
                  // around the chart hold the figures then.
                  final labels = wide > room.maxWidth / 3 ? 0.0 : wide;
                  return _withEnds(context, 220, chart(labels), labels);
                },
              )
            : IgnorePointer(child: _withEnds(context, 96, chart(0), 0)),
      ),
    );
  }

  /// With where it begins and where it ends under it.
  Widget _withEnds(
    BuildContext context,
    double height,
    Widget chart,
    double labels,
  ) {
    final (first, last) = (horizon.days.first.day, horizon.days.last.day);
    final style = _small(context);
    return Column(
      children: [
        SizedBox(height: height, child: chart),
        Padding(
          padding: EdgeInsets.only(
            left: labels,
            // Half of the lowest figure hangs under the line.
            top: labels == 0 ? 4 : MediaQuery.textScalerOf(context).scale(10),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.texts.today, style: style),
              const SizedBox(width: _gap),
              Expanded(
                child: Text(
                  context.dayInside(last, today: first),
                  style: style,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static const _gap = 8.0;

  static double _across(int days) => days.toDouble(); // only drawn: a place

  static double _up(int minor) => minor.toDouble(); // only drawn: a height

  static TextStyle? _small(BuildContext context) =>
      Theme.of(context).textTheme.bodySmall
          ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}

/// Round figures from the least to the most, in the smallest unit of the
/// currency. They only draw: no amount is ever read back from them.
class _Scale {
  const new _(this.least, this.most, this.step, this.unit);

  /// [unit] is how many of the smallest unit make one euro, or one dinar.
  factory of(List<int> values, {required int unit}) {
    final least = HorizonChart._up(min(0, values.reduce(min)));
    final most = HorizonChart._up(max(unit, values.reduce(max)));
    final rough = max((most - least) / 3, HorizonChart._up(unit));
    final power = pow(10.0, (log(rough) / ln10).floor()) as double;
    final step =
        power * const [1, 2, 5, 10].firstWhere((by) => by * power >= rough);
    return ._(
      // Some room, so that no line touches an edge.
      least * 1.05,
      most * 1.05,
      step,
      unit,
    );
  }

  final double least;
  final double most;
  final double step;
  final int unit;

  String written(double value, String locale) =>
      NumberFormat.decimalPattern(locale).format((value / unit).round());

  double width(BuildContext context) {
    var widest = 0.0;
    for (var at = (least / step).ceil(); at * step <= most; at++) {
      final painter = TextPainter(
        text: TextSpan(
          text: written(at * step, context.moneyLocale),
          style: HorizonChart._small(context),
        ),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      widest = max(widest, painter.width);
      painter.dispose();
    }
    return widest.ceil() + 1 + HorizonChart._gap;
  }
}
