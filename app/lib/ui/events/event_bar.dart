import 'package:engines/engines.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/level_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// What an event cost, what is to come included, out of what was planned. The
/// words beside it say the same.
class EventBar extends StatelessWidget {
  const new(this.facts, this.cost, {super.key});

  final EventFacts facts;
  final EventCost cost;

  /// Without a planned amount there is nothing to fill, and its length would
  /// tell of an amount that is hidden.
  static bool isDrawn(BuildContext context, EventFacts facts) =>
      facts.planned != null && !AmountsScope.hides(context);

  @override
  Widget build(BuildContext context) {
    final colours = Theme.of(context).colorScheme;
    final isAbove = cost.above != null;
    return LevelBar(
      length: isAbove
          ? LevelBar.most
          : barOf(
              cost.spent + cost.coming,
              facts.planned!,
              steps: LevelBar.most,
            ),
      colour: isAbove ? colours.error : colours.primary,
    );
  }
}
