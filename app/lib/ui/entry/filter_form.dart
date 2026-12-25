import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

String statusName(AppLocalizations texts, EntryStatus status) =>
    switch (status) {
      EntryStatus.pending => texts.statusPending,
      EntryStatus.cleared => texts.statusCleared,
      EntryStatus.reconciled => texts.statusReconciled,
    };

/// Each part of [filter] but its text: in words, and the filter without it.
List<({String words, EntryFilter without})> filterWords(
  BuildContext context,
  WidgetRef ref,
  EntryFilter filter,
) {
  final texts = context.texts;
  final today = ref.watch(todayProvider);
  String day(Day day) => context.dayInside(day, today: today);
  final accounts = ref.watch(accountsProvider).value ?? const [];
  final categories = ref.watch(categoriesProvider).value ?? const [];
  return [
    if ((filter.from, filter.to) case (final from, final to)
        when from != null || to != null)
      (
        words: switch ((from, to)) {
          (final from?, final to?) when from == to => day(from),
          (final from?, final to?) => texts.daysBetween(day(from), day(to)),
          (final from?, _) => texts.daysSince(day(from)),
          _ => texts.daysUntil(day(to!)),
        },
        without: filter.copyWith(from: () => null, to: () => null),
      ),
    if ((filter.least, filter.most) case (final least, final most)
        when least != null || most != null)
      (
        words: switch ((least, most)) {
          (final least?, final most?) when least == most => context.number(
            least,
          ),
          (final least?, final most?) => texts.amountBetween(
            context.number(least),
            context.number(most),
          ),
          (final least?, _) => texts.amountFrom(context.number(least)),
          _ => texts.amountUpTo(context.number(most!)),
        },
        without: filter.copyWith(least: () => null, most: () => null),
      ),
    if (filter.accountId case final id?)
      (
        words: [
          for (final held in accounts)
            if (held.account.id == id) held.account.name,
        ].join(),
        without: filter.copyWith(accountId: () => null),
      ),
    if (filter.categoryId case final id?)
      (
        words: [
          for (final category in categories)
            if (category.id == id) category.nameIn(context.language),
        ].join(),
        without: filter.copyWith(categoryId: () => null),
      ),
    if (filter.tag case final tag?)
      (words: tag, without: filter.copyWith(tag: () => null)),
    if (filter.status case final status?)
      (
        words: statusName(texts, status),
        without: filter.copyWith(status: () => null),
      ),
    if (filter.isAwaited)
      (words: texts.awaited, without: filter.copyWith(isAwaited: false)),
    if (filter.currency case final currency?)
      (
        words: context.currencyName(currency),
        without: filter.copyWith(currency: () => null),
      ),
  ];
}

/// Everything entries can be filtered by, besides their text.
class FilterForm extends ConsumerStatefulWidget {
  const new({required this.filter, required this.onChosen, super.key});

  final EntryFilter filter;
  final ValueChanged<EntryFilter> onChosen;

  @override
  ConsumerState<FilterForm> createState() => _FilterFormState();
}

class _FilterFormState extends ConsumerState<FilterForm> {
  late EntryFilter _filter = widget.filter;
  final _least = TextEditingController();
  final _most = TextEditingController();
  bool _isFilled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isFilled) return;
    _isFilled = true;
    String written(Decimal? value) =>
        value == null ? '' : context.number(value);
    _least.text = written(_filter.least);
    _most.text = written(_filter.most);
  }

  @override
  void dispose() {
    _least.dispose();
    _most.dispose();
    super.dispose();
  }

  void _change(EntryFilter filter) => setState(() => _filter = filter);

  /// Without the spaces and the marks a number is written with.
  Decimal? _number(TextEditingController field) => parseNumber(
    field.text.replaceAll(RegExp('[\\s\u2066\u2069]'), ''),
    commaPartsThousands: context.language == 'en', // not shown: a code
  );

  bool _isWrong(TextEditingController field) =>
      field.text.trim().isNotEmpty && _number(field) == null;

  void _show() {
    var (least, most) = (_number(_least), _number(_most));
    if (least != null && most != null && least > most) {
      (least, most) = (most, least);
    }
    var (from, to) = (_filter.from, _filter.to);
    if (from != null && to != null && from > to) (from, to) = (to, from);
    widget.onChosen(
      _filter.copyWith(
        least: () => least,
        most: () => most,
        from: () => from,
        to: () => to,
      ),
    );
    Navigator.of(context).pop();
  }

  Future<void> _pickDay(Day? now, void Function(Day) onPicked) async {
    final today = ref.read(todayProvider);
    final day = now ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(day.year, day.month, day.day),
      firstDate: DateTime(1990),
      lastDate: DateTime(today.year + 5, 12, 31),
    );
    if (picked != null && mounted) onPicked(dayOf(picked));
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final tags = ref.watch(tagNamesProvider).value ?? const [];
    final accounts = ref.watch(accountsProvider).value ?? const [];
    // The one that is chosen is offered, even once nothing is in it.
    final currencies = {
      ...?ref.watch(currenciesInUseProvider).value,
      ?_filter.currency,
    }.toList()..sort((a, b) => a.code.compareTo(b.code));
    final isWrong = _isWrong(_least) || _isWrong(_most);
    return Scaffold(
      appBar: AppBar(title: PageTitle(texts.filterButton)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          FormTitle(texts.filterDays),
          Chips(children: _periods(texts, today)),
          Chips(children: _days(texts, today)),
          FormTitle(texts.amount),
          Text(texts.filterAmountHelp),
          const SizedBox(height: 8),
          _amountField(texts.amountLeast, _least),
          const SizedBox(height: 8),
          _amountField(texts.amountMost, _most),
          FormTitle(texts.filterAccount),
          _choices(
            {for (final held in accounts) held.account.id!: held.account.name},
            _filter.accountId,
            (id) => _filter.copyWith(accountId: () => id),
          ),
          FormTitle(texts.filterCategory),
          _category(texts),
          if (tags.isNotEmpty) ...[
            FormTitle(texts.tagName),
            _choices(
              {for (final tag in tags) tag: tag},
              _filter.tag,
              (tag) => _filter.copyWith(tag: () => tag),
            ),
          ],
          if (currencies.length > 1 || _filter.currency != null) ...[
            FormTitle(texts.accountCurrency),
            _choices(
              {for (final one in currencies) one: context.currencyName(one)},
              _filter.currency,
              (one) => _filter.copyWith(currency: () => one),
            ),
          ],
          FormTitle(texts.filterStatus),
          _choices(
            {for (final one in EntryStatus.values) one: statusName(texts, one)},
            _filter.status,
            (one) => _filter.copyWith(status: () => one),
          ),
          Chips(
            children: [
              ChoiceChip(
                showCheckmark: false,
                label: ChipText(texts.awaited),
                selected: _filter.isAwaited,
                onSelected: (isOn) =>
                    _change(_filter.copyWith(isAwaited: isOn)),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: SaveBar(
          label: isWrong ? texts.gapFilterAmount : texts.filterShow,
          onSave: isWrong ? null : _show,
        ),
      ),
    );
  }

  List<Widget> _periods(AppLocalizations texts, Day today) => [
    for (final (name, from, to) in [
      (
        texts.periodMonth,
        Day(today.year, today.month, 1),
        Day(today.year, today.month + 1, 0),
      ),
      (
        texts.periodLastMonth,
        Day(today.year, today.month - 1, 1),
        Day(today.year, today.month, 0),
      ),
      (texts.periodYear, Day(today.year, 1, 1), Day(today.year, 12, 31)),
    ])
      ChoiceChip(
        showCheckmark: false,
        label: ChipText(name),
        selected: _filter.from == from && _filter.to == to,
        onSelected: (isOn) => _change(
          _filter.copyWith(
            from: () => isOn ? from : null,
            to: () => isOn ? to : null,
          ),
        ),
      ),
  ];

  List<Widget> _days(AppLocalizations texts, Day today) => [
    for (final (day, unset, set, change) in [
      (
        _filter.from,
        texts.dayFirst,
        texts.daysSince,
        (Day? day) => _filter.copyWith(from: () => day),
      ),
      (
        _filter.to,
        texts.dayLast,
        texts.daysUntil,
        (Day? day) => _filter.copyWith(to: () => day),
      ),
    ])
      InputChip(
        avatar: const Icon(Icons.event_outlined, size: 18),
        label: ChipText(
          day == null ? unset : set(context.dayInside(day, today: today)),
        ),
        deleteButtonTooltipMessage: texts.removeFilter(unset),
        onDeleted: day == null ? null : () => _change(change(null)),
        onPressed: () => _pickDay(day, (picked) => _change(change(picked))),
      ),
  ];

  Widget _amountField(String label, TextEditingController field) => TextField(
    controller: field,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: label,
      errorText: _isWrong(field) ? context.texts.filterAmountWrong : null,
      errorMaxLines: 4,
    ),
    onChanged: (_) => setState(() {}),
  );

  Widget _category(AppLocalizations texts) {
    final chosen = [
      for (final one in ref.watch(categoriesProvider).value ?? <Category>[])
        if (one.id == _filter.categoryId) one.nameIn(context.language),
    ].firstOrNull;
    return Chips(
      children: [
        InputChip(
          label: ChipText(chosen ?? texts.allCategories),
          deleteButtonTooltipMessage: texts.removeFilter(chosen ?? ''),
          onDeleted: chosen == null
              ? null
              : () => _change(_filter.copyWith(categoryId: () => null)),
          onPressed: () async {
            final picked = await pickCategory(
              context,
              kinds: const [CategoryKind.expense, CategoryKind.income],
              selected: _filter.categoryId,
              isToFind: true,
            );
            if (picked == null || !mounted) return;
            _change(_filter.copyWith(categoryId: () => picked));
          },
        ),
      ],
    );
  }

  /// One of [all], or none: a second tap takes it back.
  Widget _choices<T extends Object>(
    Map<T, String> all,
    T? chosen,
    EntryFilter Function(T?) change,
  ) => Chips(
    children: [
      for (final MapEntry(:key, :value) in all.entries)
        ChoiceChip(
          showCheckmark: false,
          label: ChipText(value),
          selected: key == chosen,
          onSelected: (isOn) => _change(change(isOn ? key : null)),
        ),
    ],
  );
}
