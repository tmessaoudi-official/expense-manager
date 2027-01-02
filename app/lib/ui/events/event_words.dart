import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// The picture and the colour of each kind of event.
({IconData icon, LookColour colour}) lookOf(EventKind kind) => switch (kind) {
  .trip => (icon: Icons.luggage_outlined, colour: LookColour.indigo),
  .party => (icon: Icons.celebration_outlined, colour: LookColour.pink),
  .move => (icon: Icons.local_shipping_outlined, colour: LookColour.brown),
  .other => (icon: Icons.event_outlined, colour: LookColour.teal),
};

String eventKindName(AppLocalizations texts, EventKind kind) => switch (kind) {
  .trip => texts.eventTrip,
  .party => texts.eventParty,
  .move => texts.eventMove,
  .other => texts.eventOther,
};

class EventBadge extends StatelessWidget {
  const new(this.kind, {super.key});

  final EventKind kind;

  @override
  Widget build(BuildContext context) {
    final (:icon, :colour) = lookOf(kind);
    return IconBadge(icon: icon, colour: colour);
  }
}

extension EventWords on BuildContext {
  /// "Du 19 déc. au 3 janv. 2027", or its only day.
  String eventDates(EventFacts facts, {required Day today}) {
    final (:first, :last) = (first: facts.first, last: facts.last);
    final from = dayInside(first, today: today);
    return first == last
        ? from
        : texts.daysBetween(from, dayInside(last, today: today));
  }

  /// "Jour 4 sur 16". Null before its first day, and after the last one.
  String? eventDay(EventFacts facts, {required Day today}) =>
      today < facts.first || today > facts.last
      ? null
      : texts.eventDay(
          today.daysSince(facts.first) + 1,
          facts.last.daysSince(facts.first) + 1,
        );

  /// What is left of what was planned, or by how much it is above it. Null when
  /// nothing was planned.
  String? eventRest(EventCost cost) => switch (cost) {
    EventCost(:final above?) => texts.eventAbove(money(above)),
    EventCost(:final left?, :final perDay?, :final daysLeft) =>
      texts.eventLeftPerDay(money(left), money(perDay), daysLeft),
    EventCost(:final left?) => texts.budgetLeft(money(left)),
    _ => null,
  };
}
