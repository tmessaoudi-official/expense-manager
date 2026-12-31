import 'package:expense_manager/ui/month/month_bars.dart';
import 'package:material_ui/material_ui.dart';

enum ChartMark { line, before, range, reserve, other }

/// What a mark of the chart stands for.
class ChartKey extends StatelessWidget {
  const new(this.text, this.mark, {super.key});

  final String text;
  final ChartMark mark;

  @override
  Widget build(BuildContext context) {
    final grey = Theme.of(context).colorScheme.onSurfaceVariant;
    Widget dash(double width, double height, [Color? colour]) => SizedBox(
      width: width,
      height: height,
      child: ColoredBox(color: colour ?? grey),
    );
    return ExcludeSemantics(
      excluding: mark == ChartMark.range,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 16,
            height: 12,
            child: switch (mark) {
              .line => Center(
                child: dash(16, 2, barColour(context, isIn: true)),
              ),
              .before => Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [for (var dot = 0; dot < 4; dot++) dash(2, 2)],
              ),
              .range => DecoratedBox(
                decoration: BoxDecoration(
                  color: barColour(context, isIn: true).withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              .reserve => Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [dash(6, 1.5), dash(6, 1.5)],
              ),
              .other => Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [dash(1.5, 3), dash(1.5, 3)],
              ),
            },
          ),
          const SizedBox(width: 8),
          Flexible(child: Text(text)),
        ],
      ),
    );
  }
}
