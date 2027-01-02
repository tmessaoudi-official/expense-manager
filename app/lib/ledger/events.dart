import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// Trips, parties and moves, the one that began last first (`LED-021`).
final eventsProvider = StreamProvider<List<Event>>(
  (ref) => ref.watch(storeProvider).events.watch(),
  retry: (_, _) => null,
);

/// The same, each with what it cost so far.
// The type of a provider is not exported.
// ignore: specify_nonobvious_property_types
final eventsSpentProvider = StreamProvider.autoDispose<List<EventSpent>>(
  (ref) => ref.watch(storeProvider).events.watchSpent(ref.watch(todayProvider)),
  retry: (_, _) => null,
);

/// The expenses of the dates of an event that are in none.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final leftOutProvider = StreamProvider.autoDispose.family<List<Entry>, String>(
  (ref, id) => ref
      .watch(storeProvider)
      .events
      .watchLeftOut(id, today: ref.watch(todayProvider)),
  retry: (_, _) => null,
);

/// A stay in another currency that no event holds (`INS-017`).
// The type of a provider is not exported.
// ignore: specify_nonobvious_property_types
final stayProvider = StreamProvider.autoDispose<Stay?>(
  (ref) => ref.watch(storeProvider).events.watchStay(ref.watch(todayProvider)),
  retry: (_, _) => null,
);

/// Whether an expense of [day] at [payeeId] may be what one of [series] waits
/// for: it is proposed for no event then (`LED-021` acceptance 3).
bool mayPaySeries(
  Iterable<Followed> series, {
  required String? payeeId,
  required Day day,
}) {
  if (payeeId == null) return false;
  for (final one in series) {
    for (final date in one.dates) {
      final late = day.daysSince(date.day);
      if (date.isOpen &&
          date.terms.payeeId == payeeId &&
          late >= -daysEarly &&
          late <= daysLate) {
        return true;
      }
    }
  }
  return false;
}

/// [form] with its event as it is now. A new one that says nothing of it takes
/// [proposed]. What was chosen and is gone since was not chosen.
EntryForm withEventOf(
  EntryForm form, {
  required List<Event> events,
  required InEvent? proposed,
}) {
  final chosen = form.event;
  if (form.isEventSaid && chosen != null) {
    final now = [
      for (final one in events)
        if (one.id == chosen.id) one.inEntry,
    ].firstOrNull;
    if (now == chosen) return form;
    if (now != null) return form.copyWith(event: () => now);
  } else if (form.isEventSaid || form.saved?.id != null) {
    return form;
  }
  final saved = form.saved;
  final next = saved?.id == null
      ? proposed
      : saved is Payment
      ? saved.event
      : null;
  return form.copyWith(event: () => next, isEventSaid: false);
}
