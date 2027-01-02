import 'package:material_ui/material_ui.dart';

/// How much of something is used: [length] of [steps].
class LevelBar extends StatelessWidget {
  const new({
    required this.length,
    required this.colour,
    this.steps = most,
    super.key,
  });

  /// Enough of them for the widest screen.
  static const most = 500;

  final int length;
  final int steps;
  final Color colour;

  @override
  Widget build(BuildContext context) => Container(
    height: 8,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (length > 0)
          Expanded(
            flex: length,
            child: ColoredBox(color: colour),
          ),
        if (length < steps) Spacer(flex: steps - length),
      ],
    ),
  );
}
