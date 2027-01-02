import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/moved.dart';
import 'package:expense_manager/ledger/places.dart';
import 'package:expense_manager/ledger/zakat.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/calendar.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/entry/repayment.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/rates/rate_words.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/zakat/zakat_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Which accounts count (`ZAK-001`). Each touch is kept at once, and also
/// counts for the days before.
class ZakatAccountsSheet extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final book = ref.watch(zakatProvider).value;
    if (book == null) return const SizedBox.shrink();
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        SheetTitle(texts.zakatChooseAccounts),
        if (book.accounts.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Text(texts.needsAccount),
          ),
        for (final one in book.accounts)
          CheckboxListTile(
            key: ValueKey(one.id),
            title: Text(one.title),
            subtitle: Text(
              [
                context.currencyName(one.currency),
                if (one.isArchived) texts.accountArchived,
              ].join(' · '),
            ),
            value: book.counted.contains(one.id),
            onChanged: (isOn) => tryToSave(
              context,
              // Another one may have been touched just before.
              () => ref
                  .read(storeProvider)
                  .zakat
                  .countOne(one.id!, ref.read(changeProvider)(), isOn: isOn!),
            ),
          ),
      ],
    );
  }
}

/// A choice among a few, kept by the touch that makes it.
class _ChoiceSheet<T> extends StatelessWidget {
  const new({
    required this.title,
    required this.selected,
    required this.choices,
    required this.onChosen,
  });

  final String title;
  final T? selected;
  final List<(T, String, String?)> choices;
  final Future<void> Function(T) onChosen;

  @override
  Widget build(BuildContext context) => ListView(
    shrinkWrap: true,
    padding: const EdgeInsets.only(bottom: 16),
    children: [
      SheetTitle(title),
      RadioGroup<T>(
        groupValue: selected,
        onChanged: (choice) async {
          final close = closing(context);
          final isDone = await tryToSave(context, () => onChosen(choice as T));
          if (isDone) close();
        },
        child: Column(
          children: [
            for (final (value, name, note) in choices)
              RadioListTile(
                value: value,
                title: Text(name),
                subtitle: note == null ? null : Text(note),
              ),
          ],
        ),
      ),
    ],
  );
}

/// Whose threshold applies.
class ZakatCountrySheet extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => _ChoiceSheet<String>(
    title: context.texts.zakatCountry,
    selected: ref.watch(zakatProvider).value?.country,
    choices: [
      for (final MapEntry(key: code, value: currency)
          in zakatCurrencies.entries)
        (
          code,
          context.placeName(Place.of(code)),
          context.currencyName(currency),
        ),
    ],
    onChosen: (code) => ref
        .read(storeProvider)
        .zakat
        .chooseCountry(code, now: ref.read(clockProvider)().toUtc()),
  );
}

/// What a fall below the threshold does (`ENG-032` rule 5).
class ZakatRuleSheet extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    return _ChoiceSheet<BelowRule>(
      title: texts.zakatRule,
      selected: ref.watch(zakatProvider).value?.rule,
      choices: [
        (.startAgain, texts.zakatRuleAgain, texts.zakatRuleAgainNote),
        (.startAndEnd, texts.zakatRuleEnds, texts.zakatRuleEndsNote),
      ],
      onChosen: (rule) => ref
          .read(storeProvider)
          .zakat
          .chooseRule(rule, now: ref.read(clockProvider)().toUtc()),
    );
  }
}

/// A line of a form that opens something.
class _Line extends StatelessWidget {
  const new(this.title, this.said, this.onTap, {this.icon});

  final String title;
  final String said;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(title),
    subtitle: Text(said),
    trailing: onTap == null ? null : Icon(icon ?? Icons.chevron_right),
    onTap: onTap,
  );
}

/// The nisab of a country from a day on, as the user read it somewhere. The app
/// proposes none.
class ThresholdForm extends ConsumerStatefulWidget {
  const new(this.threshold, {super.key});

  /// Null for a new one.
  final TypedThreshold? threshold;

  @override
  ConsumerState<ThresholdForm> createState() => _ThresholdFormState();
}

class _ThresholdFormState extends ConsumerState<ThresholdForm> with SavingForm {
  late final TypedThreshold? _before = widget.threshold;
  late final _note = TextEditingController(text: _before?.note);
  late TypedAmount _amount = switch (_before) {
    final one? => TypedAmount.of(one.amount),
    null => const TypedAmount(),
  };
  late String _country =
      _before?.country ??
      ref.read(zakatProvider).value?.country ??
      zakatCurrencies.keys.first;
  late Day _from = _before?.from ?? ref.read(todayProvider);

  Currency get _currency => zakatCurrencies[_country]!;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _type() async {
    final typed = await askAmount(
      context,
      title: context.texts.amount,
      currency: _currency,
      start: _amount,
    );
    if (typed != null && mounted) touch(() => _amount = typed);
  }

  Future<void> _pickFrom() async {
    final today = ref.read(todayProvider);
    final day = await pickDay(
      context,
      start: _from,
      first: Day(1990, 1, 1),
      last: today.addDays(366),
    );
    if (day != null && mounted) touch(() => _from = day);
  }

  Future<void> _save(Money amount) {
    final (store, change) = (ref.read(storeProvider), ref.read(changeProvider));
    final before = _before;
    final typed = TypedThreshold(
      id: before?.id,
      country: _country,
      amount: amount,
      from: _from,
      note: _note.text,
    );
    return saveAndClose(
      () => store.together(() async {
        if (before != null) {
          final now = (await store.zakat.on(change().today)).thresholds
              .where((one) => one.id == before.id)
              .firstOrNull;
          if (now == null || !now.isStill(before)) throw const FormMoved();
        }
        await store.zakat.saveThreshold(typed, change());
      }),
      asks: _mayReplace,
    );
  }

  /// Asks before another of the same country and day goes.
  Future<bool> _mayReplace() async {
    final others = ref.read(zakatProvider).value?.thresholds ?? const [];
    if (!others.any(
      (one) =>
          one.id != _before?.id && one.country == _country && one.from == _from,
    )) {
      return true;
    }
    final texts = context.texts;
    return await confirm(
      context,
      title: texts.zakatThresholdTaken,
      body: texts.zakatThresholdTakenBody(context.wholeDay(_from)),
      action: texts.zakatThresholdReplace,
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final amount = _amount.money(_currency);
    final before = _before;
    return guarded(
      Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: PageTitle(texts.zakatTypeThreshold),
          actions: const [AmountsEye()],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    // One that was typed stays where it is.
                    if (before == null)
                      Chips(
                        children: [
                          for (final code in zakatCurrencies.keys)
                            ChoiceChip(
                              showCheckmark: false,
                              label: ChipText(
                                context.placeName(Place.of(code)),
                              ),
                              selected: code == _country,
                              // The same figure in the other currency would be
                              // another threshold.
                              onSelected: (_) => code == _country
                                  ? null
                                  : touch(() {
                                      _country = code;
                                      _amount = const TypedAmount();
                                    }),
                            ),
                        ],
                      )
                    else
                      Text(context.placeName(Place.of(_country))),
                    _Line(
                      texts.amount,
                      amount.isZero
                          ? texts.toFillIn
                          : context.money(amount, isTyped: !_amount.isKept),
                      _type,
                    ),
                    _Line(
                      texts.zakatFirstDay,
                      context.bothDays(ref, _from),
                      _pickFrom,
                      icon: Icons.event_outlined,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _note,
                      decoration: InputDecoration(labelText: texts.zakatSource),
                      onChanged: (_) => touch(() {}),
                    ),
                    if (before != null)
                      _Delete(
                        delete: (zakat, change, {required isBack}) =>
                            zakat.deleteThreshold(
                              before.id!,
                              change,
                              isBack: isBack,
                            ),
                        close: saveAndClose,
                      ),
                  ],
                ),
              ),
              SaveBar(
                onSave: amount.isZero || isSaving ? null : () => _save(amount),
                label: amount.isZero ? texts.gapAmount : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Something that counts and is in no account.
class ZakatItemForm extends ConsumerStatefulWidget {
  const new(this.item, {super.key});

  /// Null for a new one.
  final ZakatItem? item;

  @override
  ConsumerState<ZakatItemForm> createState() => _ZakatItemFormState();
}

class _ZakatItemFormState extends ConsumerState<ZakatItemForm> with SavingForm {
  late final ZakatItem? _before = widget.item;
  late final _label = TextEditingController(text: _before?.label);
  late ZakatItemKind _kind = _before?.kind ?? .owned;
  late Currency _currency =
      _before?.amount.currency ??
      ref.read(zakatProvider).value?.zakat?.threshold.currency ??
      usualCurrencies.first;
  late TypedAmount _amount = switch (_before) {
    final one? => TypedAmount.of(one.amount),
    null => const TypedAmount(),
  };
  late Day _from = _before?.from ?? ref.read(todayProvider);

  /// The day another amount counts from. Today until the user says which.
  late Day _newFrom = switch ((_before, ref.read(todayProvider))) {
    (ZakatItem(:final until?), final today) when until < today => until,
    (_, final today) => today,
  };

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _type() async {
    final typed = await askAmount(
      context,
      title: context.texts.amount,
      currency: _currency,
      start: _amount,
    );
    if (typed != null && mounted) touch(() => _amount = typed);
  }

  Future<void> _pickCurrency() async {
    final picked = await pickCurrency(context, selected: _currency);
    if (picked == null || picked.code == _currency.code || !mounted) return;
    touch(() {
      _currency = picked;
      _amount = const TypedAmount();
    });
  }

  Future<Day?> _pick(Day start, {Day? first}) => pickDay(
    context,
    start: start,
    first: first ?? Day(1990, 1, 1),
    last: switch (_before?.until) {
      final until? => until,
      null => ref.read(todayProvider).addDays(366),
    },
  );

  Future<void> _save(Money amount) {
    final store = ref.read(storeProvider);
    final (zakat, change) = (store.zakat, ref.read(changeProvider)());
    final before = _before;
    ZakatItem as(Money amount) => ZakatItem(
      id: before?.id,
      label: _label.text,
      kind: _kind,
      amount: amount,
      from: _from,
      until: before?.until,
    );
    Future<void> write() async {
      if (before != null && !await _isStill(zakat, before, change)) {
        throw const FormMoved();
      }
      if (before == null || amount == before.amount || _newFrom <= _from) {
        return await zakat.saveItem(as(amount), change);
      }
      // The name and the first day are of all its days.
      await zakat.saveItem(as(before.amount), change);
      await zakat.changeItem(
        before.id!,
        amount,
        from: _newFrom,
        change: change,
      );
    }

    return saveAndClose(() => store.together(write));
  }

  /// Whether what is kept is what [one] says of it.
  static Future<bool> _isStill(
    ZakatRepository zakat,
    ZakatItem one,
    Change change,
  ) async => (await zakat.on(change.today)).items.any(one.isStill);

  /// It counted until yesterday.
  Future<void> _stop(ZakatItem before, Day today) async {
    final (texts, messenger) = (context.texts, undoMessenger(context));
    final (store, change) = (ref.read(storeProvider), ref.read(changeProvider));
    final zakat = store.zakat;
    ZakatItem until(Day? day) => ZakatItem(
      id: before.id,
      label: before.label,
      kind: before.kind,
      amount: before.amount,
      from: before.from,
      until: day,
    );
    final stopped = until(today.addDays(-1));
    final isDone = await saveAndClose(
      // What was typed is not written: from which day would it count?
      asks: mayLeave,
      () => store.together(() async {
        if (!await _isStill(zakat, before, change())) throw const FormMoved();
        await zakat.saveItem(stopped, change());
      }),
    );
    if (!isDone) return;
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.zakatStopped(before.label),
      onUndo: () => store.together(() async {
        if (!await _isStill(zakat, stopped, change())) {
          throw const UndoTooLate();
        }
        await zakat.saveItem(before, change());
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final amount = _amount.money(_currency);
    final before = _before;
    final gap = _label.text.trim().isEmpty
        ? texts.zakatGapLabel
        : amount.isZero
        ? texts.gapAmount
        : null;
    return guarded(
      Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: PageTitle(texts.zakatItem),
          actions: const [AmountsEye()],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  children: [
                    TextField(
                      controller: _label,
                      decoration: InputDecoration(labelText: texts.accountName),
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) => touch(() {}),
                    ),
                    const SizedBox(height: 8),
                    if (before == null) ...[
                      Text(texts.zakatAddNote),
                      Chips(
                        children: [
                          for (final (kind, name) in [
                            (ZakatItemKind.owned, texts.zakatOwned),
                            (ZakatItemKind.owed, texts.zakatOwed),
                          ])
                            ChoiceChip(
                              showCheckmark: false,
                              label: ChipText(name),
                              selected: kind == _kind,
                              onSelected: (_) => touch(() => _kind = kind),
                            ),
                        ],
                      ),
                      _Line(
                        texts.accountCurrency,
                        context.currencyName(_currency),
                        _pickCurrency,
                      ),
                    ] else
                      Text(_kind == .owed ? texts.zakatOwed : texts.zakatOwned),
                    _Line(
                      texts.amount,
                      amount.isZero
                          ? texts.toFillIn
                          : context.money(amount, isTyped: !_amount.isKept),
                      _type,
                    ),
                    if (before != null && amount != before.amount) ...[
                      _Line(
                        texts.zakatNewFrom,
                        context.wholeDay(_newFrom),
                        () async {
                          final day = await _pick(_newFrom, first: _from);
                          if (day != null && mounted) {
                            touch(() => _newFrom = day);
                          }
                        },
                        icon: Icons.event_outlined,
                      ),
                      if (_newFrom > _from) Text(texts.zakatNewFromNote),
                    ],
                    _Line(
                      texts.zakatFirstDay,
                      context.bothDays(ref, _from),
                      () async {
                        final day = await _pick(_from);
                        if (day != null && mounted) touch(() => _from = day);
                      },
                      icon: Icons.event_outlined,
                    ),
                    if (before != null) ...[
                      if (before.until == null && before.from < today)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            icon: const Icon(Icons.event_busy_outlined),
                            onPressed: () => _stop(before, today),
                            label: Text(texts.zakatStop),
                          ),
                        ),
                      _Delete(
                        delete: (zakat, change, {required isBack}) => zakat
                            .deleteItem(before.id!, change, isBack: isBack),
                        close: saveAndClose,
                      ),
                    ],
                  ],
                ),
              ),
              SaveBar(
                onSave: gap != null || isSaving ? null : () => _save(amount),
                label: gap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The button that deletes what a form is about, with an undo.
class _Delete extends ConsumerWidget {
  const new({required this.delete, required this.close});

  final Future<void> Function(
    ZakatRepository zakat,
    Change change, {
    required bool isBack,
  })
  delete;
  final Future<bool> Function(Future<void> Function() change) close;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton.icon(
      icon: const Icon(Icons.delete_outline),
      label: Text(context.texts.delete),
      onPressed: () async {
        final (texts, messenger) = (context.texts, undoMessenger(context));
        final (zakat, change) = (
          ref.read(storeProvider).zakat,
          ref.read(changeProvider),
        );
        if (!await close(() => delete(zakat, change(), isBack: false))) return;
        offerUndo(
          messenger,
          texts,
          done: (_) => texts.zakatDeleted,
          onUndo: () => delete(zakat, change(), isBack: true),
        );
      },
    ),
  );
}

/// A year that was kept: what paid it, and how to take it away.
class ZakatRecordSheet extends ConsumerWidget {
  const new(this.id, {super.key});

  final String id;

  Future<void> _link(
    BuildContext context,
    WidgetRef ref,
    ZakatRecord record,
  ) async {
    final store = ref.read(storeProvider);
    final texts = context.texts;
    final since = context.wholeDay(record.startedOn);
    List<Payment>? among;
    final isRead = await tryToSave(context, () async {
      among = [
        for (final entry in await store.entries.readAll(from: record.startedOn))
          if (entry is Payment && entry.amount.isNegative && !entry.isAside)
            entry,
      ]..sort((a, b) => b.day.compareTo(a.day));
    });
    if (!isRead || !context.mounted) return;
    if (among!.isEmpty) {
      tell(context, texts.zakatLinkNone(since));
      return;
    }
    final picked = await pickRepayment(
      context,
      among: among!,
      title: texts.zakatLinkPick,
    );
    if (picked == null || !context.mounted) return;
    await tryToSave(
      context,
      () => store.zakat.payWith(id, picked, ref.read(changeProvider)()),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final (texts, messenger) = (context.texts, undoMessenger(context));
    final (zakat, change, close) = (
      ref.read(storeProvider).zakat,
      ref.read(changeProvider),
      closing(context),
    );
    if (!await tryToSave(context, () => zakat.deleteRecord(id, change()))) {
      return;
    }
    close();
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.zakatRecordDeleted,
      onUndo: () => zakat.deleteRecord(id, change(), isBack: true),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final record = ref
        .watch(zakatProvider)
        .value
        ?.records
        .where((one) => one.id == id)
        .firstOrNull;
    if (record == null) return const SizedBox.shrink();
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        SheetTitle(
          texts.zakatComplete(context.bothDays(ref, record.dueOn)),
          more: [
            texts.zakatCompleteFrom(context.bothDays(ref, record.startedOn)),
            for (final (:from, :value, :day) in record.rates)
              [
                texts.estimatedAt(
                  context.rateOf(
                    from,
                    record.total.currency,
                    value: value,
                    opposite: turned(value),
                  ),
                ),
                context.shortDay(day, today: ref.watch(todayProvider)),
              ].join(' · '),
            switch (record.paidOn) {
              final day? => texts.zakatPaid(context.wholeDay(day)),
              null => texts.zakatNotLinked,
            },
          ].join('\n'),
          hasAmounts: true,
        ),
        LedgerTile(
          title: texts.zakatDue(context.money(record.total)),
          money: record.due,
          onTap: null,
        ),
        ListTile(
          leading: const Icon(Icons.link),
          title: Text(texts.zakatLink),
          onTap: () => _link(context, ref, record),
        ),
        if (record.paidId != null)
          ListTile(
            leading: const Icon(Icons.link_off),
            title: Text(texts.zakatUnlink),
            onTap: () => tryToSave(
              context,
              () => ref
                  .read(storeProvider)
                  .zakat
                  .payWith(id, null, ref.read(changeProvider)()),
            ),
          ),
        ListTile(
          leading: const Icon(Icons.delete_outline),
          title: Text(texts.zakatRecordDelete),
          onTap: () => _delete(context, ref),
        ),
      ],
    );
  }
}
