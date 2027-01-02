import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/events.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// The expenses of the dates of an event that are in none, to tick (`LED-021`
/// acceptance 5).
class EventGatherForm extends ConsumerStatefulWidget {
  const new(this.event, {required this.isFirst, super.key});

  final Event event;

  /// It holds nothing yet: all of them are ticked.
  final bool isFirst;

  @override
  ConsumerState<EventGatherForm> createState() => _EventGatherFormState();
}

class _EventGatherFormState extends ConsumerState<EventGatherForm>
    with SavingForm {
  /// Those that were ticked, or unticked when all were at first.
  final _turned = <String>{};
  late bool _isAll = widget.isFirst;

  bool _isOn(Entry one) => _isAll != _turned.contains(one.id);

  Future<void> _save(List<String> ids) async {
    final texts = context.texts;
    final messenger = undoMessenger(context);
    final (events, change) = (
      ref.read(storeProvider).events,
      ref.read(changeProvider),
    );
    var before = const <String, String?>{};
    final isDone = await saveAndClose(
      () async => before = await events.put({
        for (final id in ids) id: widget.event.id,
      }, change()),
    );
    if (!isDone) return;
    offerUndo(
      messenger,
      texts,
      entryIds: before.keys.toSet(),
      done: (_) => texts.eventGathered(before.length),
      onUndo: () => events.put(before, change()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final read = ref.watch(leftOutProvider(widget.event.id));
    final all = read.value ?? const <Entry>[];
    final chosen = [
      for (final one in all)
        if (_isOn(one)) one.id!,
    ];
    final isFull = chosen.length == all.length;
    return guarded(
      Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: PageTitle(texts.eventGather),
          actions: const [AmountsEye(), SizedBox(width: 8)],
        ),
        body: SafeArea(
          child: read.hasError
              ? Message(sentence: texts.notRead)
              : !read.hasValue
              ? const SizedBox.shrink()
              : all.isEmpty
              ? Message(sentence: texts.eventNoneLeftOut)
              : Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.only(bottom: 16),
                        itemCount: all.length + 1,
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return _Top(
                              widget.event.facts.name,
                              isFull: isFull,
                              onTurned: () => touch(() {
                                _isAll = !isFull;
                                _turned.clear();
                              }),
                            );
                          }
                          final one = all[index - 1];
                          final isOn = _isOn(one);
                          void turn() => touch(
                            () => _turned.contains(one.id)
                                ? _turned.remove(one.id)
                                : _turned.add(one.id!),
                          );
                          return EntryTile(
                            one,
                            first: [context.dayInside(one.day, today: today)],
                            box: Checkbox(
                              value: isOn,
                              semanticLabel: texts.eventIsOfIt,
                              onChanged: (_) => turn(),
                            ),
                            onTap: turn,
                          );
                        },
                      ),
                    ),
                    SaveBar(
                      label: chosen.isEmpty
                          ? texts.gapEventExpense
                          : texts.eventAdd(chosen.length),
                      onSave: chosen.isEmpty || isSaving
                          ? null
                          : () => _save(chosen),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _Top extends StatelessWidget {
  const new(this.name, {required this.isFull, required this.onTurned});

  final String name;
  final bool isFull;
  final VoidCallback onTurned;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(texts.eventGatherHelp(name)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: TextButton(
            onPressed: onTurned,
            child: Text(isFull ? texts.untickAll : texts.tickAll),
          ),
        ),
      ],
    );
  }
}
