import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/places.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/calendar.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/events/event_screen.dart';
import 'package:expense_manager/ui/events/event_words.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// What a new event is filled with: that of another one, or a stay.
typedef EventStart = ({
  String name,
  EventKind kind,
  Day? first,
  Day? last,
  Currency? currency,
  Money? planned,
});

Future<void> openEventForm(
  BuildContext context, {
  Event? event,
  EventStart? start,
}) => openPage(context, EventForm(event: event, start: start), isForm: true);

/// Writes an event, or changes one (`LED-021`).
class EventForm extends ConsumerStatefulWidget {
  const new({this.event, this.start, super.key});

  /// Null for a new one.
  final Event? event;
  final EventStart? start;

  @override
  ConsumerState<EventForm> createState() => _EventFormState();
}

class _EventFormState extends ConsumerState<EventForm> with SavingForm {
  late final EventStart? _start = switch (widget.event?.facts) {
    final facts? => (
      name: facts.name,
      kind: facts.kind,
      first: facts.first,
      last: facts.last,
      currency: facts.currency,
      planned: facts.planned,
    ),
    null => widget.start,
  };
  late final _name = TextEditingController(text: _start?.name);
  late EventKind _kind = _start?.kind ?? EventKind.trip;
  late Day? _first = _start?.first;
  late Day? _last = _start?.last;
  late Currency _currency =
      _start?.currency ??
      ref.read(ownerProvider).value?.reportingCurrency ??
      usualCurrencies.first;
  late TypedAmount _planned = switch (_start?.planned) {
    final planned? => TypedAmount.of(planned),
    null => const TypedAmount(),
  };
  late bool _isProposed = widget.event?.facts.isProposed ?? true;

  /// An event of more years than that is a slip of the finger.
  static const _farthest = 3650;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickFirst(Day today) async {
    final picked = await pickDay(
      context,
      start: _first ?? today,
      last: today.addDays(_farthest),
    );
    if (picked == null || !mounted) return;
    touch(() {
      _first = picked;
      // It is asked again, rather than guessed.
      if (_last case final last? when last < picked) _last = null;
    });
  }

  Future<void> _pickLast(Day today) async {
    final picked = await pickDay(
      context,
      start: _last ?? _first ?? today,
      first: _first,
      last: (_first ?? today).addDays(_farthest),
    );
    if (picked != null && mounted) touch(() => _last = picked);
  }

  Future<void> _pickCurrency() async {
    final picked = await pickCurrency(context, selected: _currency);
    if (picked == null || !mounted || picked.code == _currency.code) return;
    touch(() {
      _currency = picked;
      // So many euros are not so many dinars.
      _planned = const TypedAmount();
    });
  }

  Future<void> _type() async {
    final typed = await askAmount(
      context,
      title: context.texts.eventPlanned,
      currency: _currency,
      start: _planned,
    );
    if (typed != null && mounted) touch(() => _planned = typed);
  }

  Future<void> _save(Day first, Day last) async {
    final texts = context.texts;
    final messenger = undoMessenger(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    final (store, change) = (ref.read(storeProvider), ref.read(changeProvider));
    final before = widget.event;
    final planned = _planned.money(_currency);
    final facts = (
      name: _name.text,
      kind: _kind,
      first: first,
      last: last,
      currency: _currency,
      planned: planned.isZero ? null : planned,
      isOutOfUsual: before?.facts.isOutOfUsual ?? true,
      isProposed: _isProposed,
    );
    String? id;
    final isDone = await saveAndClose(
      () async => id = await store.events.save(facts, change(), id: before?.id),
    );
    if (!isDone) return;
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.eventSaved,
      onUndo: () async {
        if (before == null) {
          await store.events.delete(id!, change());
        } else {
          // Its page turns this one by itself, maybe since.
          final now = (await store.events.all())
              .where((one) => one.id == before.id)
              .firstOrNull;
          final was = before.facts;
          await store.events.save(
            (
              name: was.name,
              kind: was.kind,
              first: was.first,
              last: was.last,
              currency: was.currency,
              planned: was.planned,
              isOutOfUsual: (now?.facts ?? was).isOutOfUsual,
              isProposed: was.isProposed,
            ),
            change(),
            id: before.id,
          );
        }
      },
    );
    // What was paid already is added from its page.
    if (before == null && navigator.mounted) {
      unawaited(openPage(navigator.context, EventScreen(id!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    // The currency of the user is read while the form is open.
    ref.watch(ownerProvider);
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final (first, last) = (_first, _last);
    final planned = _planned.money(_currency);
    final gap = _name.text.trim().isEmpty
        ? texts.gapEventName
        : first == null
        ? texts.gapEventFirst
        : last == null
        ? texts.gapEventLast
        : null;
    String day(Day? day) =>
        day == null ? texts.toFillIn : context.dayInside(day, today: today);
    return guarded(
      Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: PageTitle(
            widget.event == null ? texts.eventNew : texts.eventChange,
          ),
          actions: const [AmountsEye(), SizedBox(width: 8)],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(top: 8, bottom: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _name,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(
                              labelText: texts.eventName,
                            ),
                            onChanged: (_) => touch(() {}),
                          ),
                          const SizedBox(height: 16),
                          Chips(
                            children: [
                              for (final kind in EventKind.values)
                                ChoiceChip(
                                  avatar: Icon(lookOf(kind).icon, size: 18),
                                  showCheckmark: false,
                                  label: ChipText(eventKindName(texts, kind)),
                                  selected: kind == _kind,
                                  onSelected: (_) => touch(() => _kind = kind),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    ListTile(
                      title: Text(texts.eventFirst),
                      subtitle: Text(day(first)),
                      trailing: const Icon(Icons.event_outlined),
                      onTap: () => _pickFirst(today),
                    ),
                    ListTile(
                      title: Text(texts.eventLast),
                      subtitle: Text(day(last)),
                      trailing: const Icon(Icons.event_outlined),
                      onTap: () => _pickLast(today),
                    ),
                    ListTile(
                      title: Text(texts.eventCurrency),
                      subtitle: Text(context.currencyName(_currency)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _pickCurrency,
                    ),
                    ListTile(
                      title: Text(texts.eventPlanned),
                      subtitle: Text(
                        planned.isZero
                            ? texts.eventPlannedNone
                            : context.money(planned, isTyped: !_planned.isKept),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _type,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Text(texts.eventPlannedHelp),
                    ),
                    SwitchListTile(
                      title: Text(texts.eventPropose),
                      subtitle: Text(texts.eventProposeHelp),
                      value: _isProposed,
                      onChanged: (isOn) => touch(() => _isProposed = isOn),
                    ),
                  ],
                ),
              ),
              SaveBar(
                label: gap,
                onSave: first == null || last == null || gap != null || isSaving
                    ? null
                    : () => _save(first, last),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
