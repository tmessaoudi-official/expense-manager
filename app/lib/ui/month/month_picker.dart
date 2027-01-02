import 'package:engines/engines.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:material_ui/material_ui.dart';

/// The month that is looked at, between the one before and the one after.
class MonthPicker extends StatelessWidget {
  const new(
    this.month, {
    required this.onPrevious,
    required this.onNext,
    super.key,
  });

  final Month month;
  final VoidCallback onPrevious;

  /// Null in the month that runs: no month comes after it.
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          IconButton(
            tooltip: texts.monthPrevious,
            icon: const Icon(Icons.chevron_left),
            onPressed: onPrevious,
          ),
          Expanded(
            child: Semantics(
              header: true,
              liveRegion: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  context.month(month),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
          ),
          if (onNext case final onNext?)
            IconButton(
              tooltip: texts.monthNext,
              icon: const Icon(Icons.chevron_right),
              onPressed: onNext,
            )
          else
            const SizedBox(width: 48),
        ],
      ),
    );
  }
}
