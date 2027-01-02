import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/months.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/month/month_entries_screen.dart';
import 'package:expense_manager/ui/month/month_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// What was noted for each name in a month and a currency (`SCR-035`,
/// `ENG-038`).
class PeopleScreen extends ConsumerStatefulWidget {
  const new({required this.month, required this.currency, super.key});

  final Month month;
  final Currency currency;

  @override
  ConsumerState<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends ConsumerState<PeopleScreen> {
  late Month _month = widget.month;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final running = Month.of(today);
    final months = ref.watch(monthsProvider((first: _month, last: _month)));
    final people = ref.watch(peopleProvider);
    void show(Month month) => setState(() => _month = month);
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.peopleTitle),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: months.hasError || people.hasError
            ? Message(sentence: texts.notRead)
            : ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  if (people.value case final people?)
                    if (people.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(texts.peopleEmpty),
                      )
                    else ...[
                      MonthPicker(
                        _month,
                        onPrevious: () => show(_month.previous),
                        onNext: _month < running
                            ? () => show(_month.next)
                            : null,
                      ),
                      if (months.value case final months?)
                        ..._sums(
                          context,
                          people,
                          months.results[(_month, widget.currency.code)],
                          until: today,
                        ),
                    ],
                ],
              ),
      ),
    );
  }

  List<Widget> _sums(
    BuildContext context,
    List<PaidFor> people,
    MonthResult? result, {
    required Day until,
  }) {
    final texts = context.texts;
    final byId = {for (final one in people) one.id: one};
    final unknown = result?.unknown ?? 0;
    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FormTitle(context.currencyName(widget.currency)),
            Text(texts.peopleHelp),
            const SizedBox(height: 8),
          ],
        ),
      ),
      for (final (:personId, :paid) in paidFor(result, {
        for (final one in people) one.id: one.name,
      }, widget.currency))
        if (byId[personId] case final person?)
          Row(
            children: [
              Expanded(child: _tile(person.name, personId, paid, until: until)),
              IconButton(
                tooltip: texts.changePerson(person.name),
                icon: const Icon(Icons.edit_outlined),
                onPressed: () =>
                    openPage(context, PersonForm(person), isForm: true),
              ),
            ],
          )
        else
          Padding(
            // Its amount stands under the others.
            padding: const EdgeInsetsDirectional.only(end: 48),
            child: _tile(texts.withoutName, personId, paid, until: until),
          ),
      if (unknown > 0)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(texts.holdsUnconverted(unknown)),
        ),
    ];
  }

  Widget _tile(
    String title,
    String? personId,
    Money paid, {
    required Day until,
  }) => LedgerTile(
    title: title,
    money: paid,
    onTap: () => unawaited(
      openPage(
        context,
        MonthEntriesScreen(
          title: personId == null ? title : context.texts.forName(title),
          figure: MonthFigure(
            month: _month,
            until: until,
            currency: widget.currency,
            side: MonthSide.paidFor,
            personId: personId,
          ),
        ),
      ),
    ),
  );
}

/// Another name for someone, or none any more.
class PersonForm extends ConsumerStatefulWidget {
  const new(this.person, {super.key});

  final PaidFor person;

  @override
  ConsumerState<PersonForm> createState() => _PersonFormState();
}

class _PersonFormState extends ConsumerState<PersonForm> with SavingForm {
  late final _name = TextEditingController(text: widget.person.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final folded = foldName(name);
    final same = (ref.read(peopleProvider).value ?? const <PaidFor>[]).where(
      (one) => one.id != widget.person.id && foldName(one.name) == folded,
    );
    // Two never have one name: they are one.
    if (same.firstOrNull case final other?) return await _joinTo(other);
    final (store, change) = (ref.read(storeProvider), ref.read(changeProvider));
    await saveAndClose(
      () => store.people.rename(widget.person.id, name, change()),
    );
  }

  Future<void> _joinTo(PaidFor other) async {
    final texts = context.texts;
    final (store, change) = (ref.read(storeProvider), ref.read(changeProvider));
    final isSure = await confirm(
      context,
      title: texts.mergeTitle(widget.person.name, other.name),
      body: texts.personMergeBody(widget.person.name, other.name),
      action: texts.merge,
    );
    if (!isSure) return;
    await saveAndClose(
      () => store.people.merge(
        from: widget.person.id,
        into: other.id,
        change: change(),
      ),
    );
  }

  Future<void> _remove() async {
    final texts = context.texts;
    final (store, change) = (ref.read(storeProvider), ref.read(changeProvider));
    final isSure = await confirm(
      context,
      title: texts.removePersonTitle(widget.person.name),
      body: texts.removePersonBody(widget.person.entries),
      action: texts.removeAction,
    );
    if (!isSure) return;
    await saveAndClose(() => store.people.remove(widget.person.id, change()));
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return guarded(
      Scaffold(
        appBar: AppBar(title: PageTitle(widget.person.name)),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: [
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(labelText: texts.personName),
                      onChanged: (_) => touch(() {}),
                    ),
                    const SizedBox(height: 16),
                    if (widget.person.isInLoans)
                      Text(texts.personInLoans(widget.person.name))
                    else
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: isSaving ? null : _remove,
                          child: Text(texts.removePerson),
                        ),
                      ),
                  ],
                ),
              ),
              SaveBar(
                onSave: _name.text.trim().isEmpty || isSaving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
