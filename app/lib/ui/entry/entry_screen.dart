import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ledger/entry_memory.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/accounts/account_form.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/entry/parts_screen.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Opens the form on a new entry, with the keypad up (`SCR-003`, `SCR-004`).
Future<void> addEntry(BuildContext context) => _open(context, null);

/// Opens an entry that exists (`SCR-007`).
Future<void> openEntry(BuildContext context, Entry entry) =>
    _open(context, EntryForm.of(entry));

Future<void> _open(BuildContext context, EntryForm? form) =>
    openPage(context, EntryScreen(form: form), isForm: true);

class EntryScreen extends ConsumerStatefulWidget {
  const new({this.form, super.key});

  /// Null for a new entry: it starts from the draft when there is one.
  final EntryForm? form;

  @override
  ConsumerState<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends ConsumerState<EntryScreen> with SavingForm {
  EntryForm? _form;
  bool _isDraft = false;
  bool _showsMore = false;
  final _payee = TextEditingController();
  final _note = TextEditingController();
  final _payeeFocus = FocusNode();
  final _otherFocus = FocusNode();

  bool get _isNew => widget.form?.saved == null;

  /// A copy of another entry leaves the draft alone.
  bool get _hasDraft => widget.form == null;

  @override
  void initState() {
    super.initState();
    _payeeFocus.addListener(_focusChanged);
    _otherFocus.addListener(_focusChanged);
    if (widget.form case final form?) {
      _start(form);
    } else {
      unawaited(_startNew());
    }
  }

  @override
  void dispose() {
    _payee.dispose();
    _note.dispose();
    _payeeFocus.dispose();
    _otherFocus.dispose();
    super.dispose();
  }

  void _focusChanged() => setState(() {});

  void _start(EntryForm form) {
    _form = form;
    _payee.text = form.payee;
    _note.text = form.note;
    _showsMore =
        form.note.isNotEmpty || form.tags.isNotEmpty || form.parts.isNotEmpty;
  }

  Future<void> _startNew() async {
    final memory = ref.read(entryMemoryProvider);
    EntryForm? draft;
    String? account;
    try {
      draft = await memory.draft();
      account = await memory.lastAccount();
      // Without what it remembers, the form starts empty. When the ledger
      // itself cannot be read, the screen says so.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _isDraft = draft != null;
      _start(draft ?? EntryForm(kind: EntryKind.expense, accountId: account));
    });
  }

  void _change(EntryForm form) {
    touch(() => _form = form);
    if (_hasDraft) ref.read(entryMemoryProvider).keep(form).ignore();
  }

  void _startOver() {
    final account = _form!.accountId;
    ref.read(entryMemoryProvider).forget().ignore();
    setState(() {
      _isDraft = false;
      _start(EntryForm(kind: EntryKind.expense, accountId: account));
    });
  }

  /// Fills the usual category of a payee that is known, unless the user picked
  /// one (`CAP-001` acceptance 3).
  void _payeeChanged(String name) {
    final form = _form!.copyWith(payee: name);
    if (form.kind == EntryKind.transfer ||
        form.parts.isNotEmpty ||
        (form.categoryId != null && !form.isGuess)) {
      return _change(form);
    }
    final folded = foldName(name);
    final known = ref
        .read(payeesProvider)
        .value
        ?.where((payee) => foldName(payee.name) == folded)
        .firstOrNull;
    final usual = known == null
        ? null
        : quickCategories(
            recent: (ref.read(entriesProvider(recentEntries)).value ?? [])
                .whereType<Payment>()
                .where(
                  (entry) =>
                      entry.payee != null && foldName(entry.payee!) == folded,
                ),
            among: _categoryIds(),
            payee: name,
            usual: known.usualCategoryId,
            most: 1,
          ).firstOrNull;
    _change(form.copyWith(categoryId: () => usual, isGuess: usual != null));
  }

  Set<String> _categoryIds() => {
    for (final category in categoriesToPick(
      ref.read(categoriesProvider).value ?? const [],
    ))
      if (_fits(category)) category.id!,
  };

  bool _fits(Category category) => switch (_form!.kind) {
    EntryKind.income => category.kind == CategoryKind.income,
    _ => category.kind == CategoryKind.expense,
  };

  Future<void> _save(Map<String, Account> accounts) async {
    final form = _form!;
    final messenger = undoMessenger(context);
    final texts = context.texts;
    final (store, change, memory) = (
      ref.read(storeProvider),
      ref.read(changeProvider),
      ref.read(entryMemoryProvider),
    );
    final entry = form.toEntry(
      accounts,
      now: ref.read(clockProvider)(),
      today: ref.read(todayProvider),
    );
    late final String id;
    final (isNew, hasDraft) = (_isNew, _hasDraft);
    final isSaved = await saveAndClose(
      () async => [id] = await store.entries.save([entry], change()),
    );
    if (!isSaved) return;
    if (isNew) {
      // The entry is there. That the form remembers wrongly is no reason to say
      // it is not, or it would be saved twice.
      if (hasDraft) memory.forget().ignore();
      memory.rememberAccount(form.accountId!).ignore();
      offerUndo(
        messenger,
        texts,
        done: texts.entrySaved,
        onUndo: () => store.entries.delete(id, change()),
      );
    }
  }

  Future<void> _delete(Entry entry) async {
    final messenger = undoMessenger(context);
    final texts = context.texts;
    final (entries, change) = (
      ref.read(storeProvider).entries,
      ref.read(changeProvider),
    );
    if (await saveAndClose(() => entries.delete(entry.id!, change()))) {
      offerUndoOfDelete(messenger, texts, entries, change, entry);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final form = _form;
    final (heldAccounts, heldCategories) = (
      ref.watch(accountsProvider),
      ref.watch(categoriesProvider),
    );
    final (all, categories) = (heldAccounts.value, heldCategories.value);
    // Kept open for what the form offers.
    ref
      ..watch(entriesProvider(recentEntries))
      ..watch(payeesProvider)
      ..watch(tagNamesProvider);
    if (form == null || all == null || categories == null) {
      return Scaffold(
        appBar: AppBar(leading: const CloseButton()),
        body: heldAccounts.hasError || heldCategories.hasError
            ? Message(sentence: texts.notRead)
            : null,
      );
    }
    // An archived account cannot be picked, except where it already is.
    final accounts = {
      for (final AccountBalance(:account) in all)
        if (!account.isArchived ||
            (!_isNew &&
                (account.id == form.accountId ||
                    account.id == form.toAccountId)))
          account.id!: account,
    };
    if (accounts.isEmpty) {
      return Scaffold(
        appBar: AppBar(leading: const CloseButton()),
        body: Message(
          sentence: texts.needsAccount,
          actions: [
            FilledButton(
              onPressed: () => openAccountForm(context),
              child: Text(texts.homeEmptyAction),
            ),
          ],
        ),
      );
    }
    var current = form.withOnly({
      for (final category in categories) category.id!,
    });
    // Another account is another amount: only an empty form is given one.
    final known = {for (final held in all) held.account.id: held.account};
    if (!accounts.containsKey(form.accountId) &&
        (form.isEmpty || !known.containsKey(form.accountId))) {
      current = current.withAccount(accounts.values.first);
    }
    _form = current;
    final account = known[current.accountId]!;
    // The keyboard can close and leave the field as it was.
    final isTyping =
        (_payeeFocus.hasFocus || _otherFocus.hasFocus) &&
        MediaQuery.viewInsetsOf(context).bottom > 0;
    final gap = current.gap(accounts);
    final fields = ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        if (_isDraft) _DraftNotice(onStartOver: _startOver),
        if (_isNew || current.kind != EntryKind.transfer)
          _KindChoice(
            kind: current.kind,
            withTransfer: _isNew && accounts.length > 1,
            onChanged: (kind) => _change(
              _form!.withKind(
                kind,
                incomeCategories: {
                  for (final category in categories)
                    if (category.kind == CategoryKind.income) category.id!,
                },
              ),
            ),
          ),
        const SizedBox(height: 8),
        _amount(context, current, account),
        const SizedBox(height: 8),
        _where(context, current, accounts),
        if (current.kind != EntryKind.transfer) ...[
          const SizedBox(height: 8),
          if (current.parts.isEmpty)
            _categoryChips(context, current, categories)
          else
            _partsTile(context, current, account.currency),
          const SizedBox(height: 8),
          _payeeField(context, current),
        ],
        _more(context, current, account.currency),
        const SizedBox(height: 16),
      ],
    );
    final keypad = Keypad(
      amount: current.amount,
      currency: account.currency,
      onChanged: (amount) => _change(_form!.copyWith(amount: amount)),
    );
    final left = current.leftToAssign(account.currency);
    final saving = SaveBar(
      onSave: gap == null && !isSaving ? () => _save(accounts) : null,
      label: switch (gap) {
        null => null,
        FormGap.amount => texts.gapAmount,
        FormGap.account => texts.gapAccount,
        FormGap.destination => texts.gapDestination,
        FormGap.parts when left.isNegative => texts.tooMuch(
          context.money(-left),
        ),
        FormGap.parts => texts.gapParts(context.money(left)),
      },
    );
    return guarded(
      asks: !_hasDraft,
      Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: PageTitle(_isNew ? texts.addSheetTitle : texts.entryTitle),
          actions: _isNew ? null : _actions(context, current),
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, room) =>
                // Held sideways there is no room for both, one over the other.
                isTyping
                ? Column(
                    children: [
                      Expanded(child: fields),
                      saving,
                    ],
                  )
                : room.maxHeight < 440 && room.maxWidth > room.maxHeight
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Expanded(child: fields),
                            saving,
                          ],
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: keypad,
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      Expanded(child: fields),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                        child: keypad,
                      ),
                      saving,
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  List<Widget> _actions(BuildContext context, EntryForm form) => [
    IconButton(
      tooltip: context.texts.duplicate,
      icon: const Icon(Icons.copy_outlined),
      onPressed: () =>
          replaceForm(context, EntryScreen(form: form.duplicate())),
    ),
    IconButton(
      tooltip: context.texts.delete,
      icon: const Icon(Icons.delete_outline),
      onPressed: isSaving ? null : () => _delete(form.saved!),
    ),
    const SizedBox(width: 8),
  ];

  Widget _amount(BuildContext context, EntryForm form, Account account) =>
      Semantics(
        liveRegion: true,
        label: context.texts.amount,
        child: InkWell(
          // Brings the keypad back after a text was typed.
          onTap: FocusScope.of(context).unfocus,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: TypedAmountText(
                amount: form.amount,
                currency: account.currency,
              ),
            ),
          ),
        ),
      );

  /// The account, the other account of a transfer, and the day.
  Widget _where(
    BuildContext context,
    EntryForm form,
    Map<String, Account> accounts,
  ) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final isTransfer = form.kind == EntryKind.transfer;
    final from = accounts[form.accountId];
    final to = accounts[form.toAccountId];
    return Chips(
      children: [
        ActionChip(
          avatar: Icon(
            from == null
                ? Icons.account_balance_outlined
                : accountIcon(from.type).icon,
            size: 18,
          ),
          label: Text(
            from == null
                ? texts.gapAccount
                : isTransfer
                ? texts.fromAccount(from.name)
                : from.name,
          ),
          onPressed: () async {
            final picked = await pickAccount(
              context,
              accounts: [...accounts.values],
              selected: form.accountId,
            );
            if (picked == null) return;
            _change(_form!.withAccount(accounts[picked]!));
          },
        ),
        if (isTransfer)
          ActionChip(
            avatar: Icon(
              to == null ? Icons.south_east : accountIcon(to.type).icon,
              size: 18,
            ),
            label: Text(
              to == null ? texts.pickDestination : texts.toAccount(to.name),
            ),
            onPressed: () async {
              final picked = await pickAccount(
                context,
                accounts: [
                  for (final account in accounts.values)
                    // Two currencies need an amount for each (LED-006).
                    if (account.id != form.accountId &&
                        account.currency.code == from?.currency.code)
                      account,
                ],
                selected: form.toAccountId,
              );
              if (picked != null) {
                _change(_form!.copyWith(toAccountId: picked));
              }
            },
          ),
        ActionChip(
          avatar: const Icon(Icons.event_outlined, size: 18),
          label: Text(context.shortDay(form.day ?? today, today: today)),
          onPressed: () async {
            final day = form.day ?? today;
            final picked = await showDatePicker(
              context: context,
              initialDate: DateTime(day.year, day.month, day.day),
              firstDate: DateTime(1990),
              lastDate: DateTime(today.year + 5, 12, 31),
            );
            if (picked == null) return;
            final chosen = dayOf(picked);
            _change(
              _form!.copyWith(
                day: () => _isNew && chosen == today ? null : chosen,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _categoryChips(
    BuildContext context,
    EntryForm form,
    List<Category> categories,
  ) {
    final texts = context.texts;
    final byId = {for (final category in categories) category.id!: category};
    final payee = ref
        .read(payeesProvider)
        .value
        ?.where((payee) => foldName(payee.name) == foldName(form.payee))
        .firstOrNull;
    final offered = quickCategories(
      recent: ref.read(entriesProvider(recentEntries)).value ?? const [],
      among: _categoryIds(),
      payee: form.payee,
      usual: payee?.usualCategoryId,
    );
    final shown = {
      if (form.categoryId != null && !offered.contains(form.categoryId))
        form.categoryId!,
      ...offered,
    }.take(3);
    return Chips(
      children: [
        for (final id in shown)
          if (byId[id] case final category?)
            ChoiceChip(
              avatar: Icon(
                LookIcon.of(category.icon).icon,
                size: 18,
                color: LookColour.of(category.colour)
                    .on(Theme.of(context).brightness),
              ),
              showCheckmark: false,
              label: Text(
                id == form.categoryId && form.isGuess
                    ? texts.suggested(category.nameIn(context.language))
                    : category.nameIn(context.language),
              ),
              selected: id == form.categoryId,
              // A tap on the one that is suggested accepts it.
              onSelected: (isSelected) => _change(
                form.copyWith(
                  categoryId: () => isSelected || form.isGuess ? id : null,
                ),
              ),
            ),
        ActionChip(
          avatar: const Icon(Icons.apps, size: 18),
          label: Text(texts.allCategories),
          onPressed: () async {
            final picked = await pickCategory(
              context,
              kinds: form.kind == EntryKind.income
                  // Money back for an expense goes to its category (LED-002).
                  ? const [CategoryKind.income, CategoryKind.expense]
                  : const [CategoryKind.expense],
              selected: form.categoryId,
            );
            if (picked != null) {
              _change(_form!.copyWith(categoryId: () => picked));
            }
          },
        ),
      ],
    );
  }

  Widget _partsTile(BuildContext context, EntryForm form, Currency currency) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.call_split),
        title: Text(context.texts.partsCount(form.parts.length)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _divide(form, currency),
      );

  Future<void> _divide(EntryForm form, Currency currency) async {
    void change(List<FormPart> parts) => _change(_form!.withParts(parts));
    final parts = await Navigator.of(context).push(
      MaterialPageRoute<List<FormPart>>(
        builder: (context) =>
            PartsScreen(form: form, currency: currency, onChanged: change),
      ),
    );
    if (parts != null) change(parts);
  }

  Widget _payeeField(BuildContext context, EntryForm form) {
    final texts = context.texts;
    final typed = foldName(form.payee);
    final known = [
      if (_payeeFocus.hasFocus && typed.isNotEmpty)
        for (final payee in ref.watch(payeesProvider).value ?? <Payee>[])
          if (foldName(payee.name).contains(typed) &&
              foldName(payee.name) != typed)
            payee.name,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _payee,
          focusNode: _payeeFocus,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: form.kind == EntryKind.income
                ? texts.payeeOfIncome
                : texts.payee,
          ),
          onChanged: _payeeChanged,
        ),
        if (known.isNotEmpty)
          Chips(
            children: [
              for (final name in known.take(3))
                ActionChip(
                  label: Text(name),
                  onPressed: () {
                    _payee.text = name;
                    _payeeChanged(name);
                    _payeeFocus.unfocus();
                  },
                ),
            ],
          ),
      ],
    );
  }

  Widget _more(BuildContext context, EntryForm form, Currency currency) {
    final texts = context.texts;
    if (!_showsMore) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          icon: const Icon(Icons.expand_more),
          label: Text(texts.moreFields),
          onPressed: () => setState(() => _showsMore = true),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        TextField(
          controller: _note,
          focusNode: _otherFocus,
          textCapitalization: TextCapitalization.sentences,
          minLines: 1,
          maxLines: 4,
          decoration: InputDecoration(labelText: texts.note),
          onChanged: (note) => _change(_form!.copyWith(note: note)),
        ),
        const SizedBox(height: 8),
        Chips(
          children: [
            for (final tag in form.tags)
              InputChip(
                label: Text(tag),
                deleteButtonTooltipMessage: texts.removeTag(tag),
                onDeleted: () =>
                    _change(form.copyWith(tags: {...form.tags}..remove(tag))),
              ),
            ActionChip(
              avatar: const Icon(Icons.sell_outlined, size: 18),
              label: Text(texts.addTag),
              onPressed: () async {
                final tag = await pickTag(
                  context,
                  known: ref.read(tagNamesProvider).value ?? const [],
                  taken: form.tags,
                );
                if (tag != null) {
                  _change(_form!.copyWith(tags: {..._form!.tags, tag}));
                }
              },
            ),
            if (form.kind != EntryKind.transfer && form.parts.isEmpty)
              ActionChip(
                avatar: const Icon(Icons.call_split, size: 18),
                label: Text(texts.divide),
                onPressed: form.amount.money(currency).isZero
                    ? null
                    : () => _divide(form, currency),
              ),
          ],
        ),
      ],
    );
  }
}

class _DraftNotice extends StatelessWidget {
  const new({required this.onStartOver});

  final VoidCallback onStartOver;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(context.texts.draftBack)),
      TextButton(
        onPressed: onStartOver,
        child: Text(context.texts.draftStartOver),
      ),
    ],
  );
}

class _KindChoice extends StatelessWidget {
  const new({
    required this.kind,
    required this.withTransfer,
    required this.onChanged,
  });

  final EntryKind kind;
  final bool withTransfer;
  final ValueChanged<EntryKind> onChanged;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return Chips(
      children: [
        for (final (value, name) in [
          (EntryKind.expense, texts.kindExpense),
          (EntryKind.income, texts.kindIncome),
          if (withTransfer) (EntryKind.transfer, texts.kindTransfer),
        ])
          ChoiceChip(
            label: Text(name),
            showCheckmark: false,
            selected: value == kind,
            onSelected: (_) {
              if (value != kind) onChanged(value);
            },
          ),
      ],
    );
  }
}
