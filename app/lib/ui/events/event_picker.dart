import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/events/event_words.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// The event picked among [events], those nearest to [day] first. Null when
/// none was.
Future<Event?> pickEvent(
  BuildContext context, {
  required List<Event> events,
  required Day day,
  String? selected,
}) {
  final near = [...events.indexed]
    ..sort((a, b) {
      final nearest = a.$2.daysFrom(day).compareTo(b.$2.daysFrom(day));
      // As they came: the one that began last first.
      return nearest != 0 ? nearest : a.$1.compareTo(b.$1);
    });
  return showSheet(
    context,
    Consumer(
      builder: (context, ref, _) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          for (final (_, event) in near)
            ListTile(
              leading: EventBadge(event.facts.kind),
              title: WholeWords(event.facts.name),
              subtitle: Text(
                context.eventDates(
                  event.facts,
                  today: ref.watch(todayProvider),
                ),
              ),
              selected: event.id == selected,
              trailing: event.id == selected ? const Icon(Icons.check) : null,
              onTap: () => Navigator.of(context).pop(event),
            ),
        ],
      ),
    ),
  );
}
