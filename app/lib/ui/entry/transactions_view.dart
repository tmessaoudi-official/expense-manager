import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/filter_form.dart';
import 'package:expense_manager/ui/entry/to_confirm_screen.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Every entry, and the search among them (`SCR-006`, `LED-009`).
class TransactionsView extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<TransactionsView> createState() => _TransactionsViewState();
}

class _TransactionsViewState extends ConsumerState<TransactionsView> {
  /// Long enough not to search at each letter, too short to be waited for.
  static const _pause = Duration(milliseconds: 250);

  final _text = TextEditingController();
  EntryFilter _filter = const EntryFilter();
  Timer? _later;

  @override
  void dispose() {
    _later?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _typed(String text) {
    _later?.cancel();
    _later = Timer(_pause, () => _look(_filter.copyWith(text: text)));
    // The cross to clear it comes and goes.
    setState(() {});
  }

  void _look(EntryFilter filter) {
    _later?.cancel();
    setState(() => _filter = filter);
  }

  void _clear() {
    _text.clear();
    _look(const EntryFilter());
  }

  void _openFilters() {
    // The keyboard would come back over what is found.
    FocusScope.of(context).unfocus();
    unawaited(
      openPage(
        context,
        FilterForm(filter: _asTyped(_filter), onChosen: _look),
        isForm: true,
      ),
    );
  }

  /// What was typed a moment ago is not forgotten.
  EntryFilter _asTyped(EntryFilter filter) => filter.copyWith(text: _text.text);

  /// Without a category that was merged into another one since, or a name that
  /// was joined to another one or removed.
  EntryFilter _held(EntryFilter filter) {
    final categories = ref.watch(categoriesProvider).value;
    final people = ref.watch(peopleProvider).value;
    final EntryFilter(:categoryId, :personId) = filter;
    final isCategoryGone =
        categoryId != null &&
        categories != null &&
        !categories.any((category) => category.id == categoryId);
    final isPersonGone =
        personId != null &&
        people != null &&
        !people.any((one) => one.id == personId);
    return isCategoryGone || isPersonGone
        ? filter.copyWith(
            categoryId: isCategoryGone ? () => null : null,
            personId: isPersonGone ? () => null : null,
          )
        : filter;
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    _filter = _held(_filter);
    final chosen = filterWords(context, ref, _filter);
    final isWhole = _filter.isEmpty;
    final waiting = isWhole ? ref.watch(waitingProvider).value ?? 0 : 0;
    final pairs = isWhole ? ref.watch(pairsCountProvider).value ?? 0 : 0;
    final toConfirm = [
      if (waiting > 0) texts.toConfirmCount(waiting),
      if (pairs > 0) texts.pairsCount(pairs),
    ];
    final search = Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    labelText: texts.search,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _text.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: texts.clearSearch,
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _text.clear();
                              _look(_filter.copyWith(text: ''));
                            },
                          ),
                  ),
                  onChanged: _typed,
                  onSubmitted: (text) => _look(_filter.copyWith(text: text)),
                ),
              ),
              IconButton(
                tooltip: texts.filterButton,
                icon: const Icon(Icons.tune),
                onPressed: _openFilters,
              ),
            ],
          ),
          if (chosen.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Chips(
                children: [
                  for (final (:words, :without) in chosen)
                    InputChip(
                      label: ChipText(words),
                      deleteButtonTooltipMessage: texts.removeFilter(words),
                      onPressed: _openFilters,
                      onDeleted: () => _look(_asTyped(without)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
    return EntryListView(
      filter: _filter,
      // The field stays where it is in the tree when the banner comes and goes:
      // it would lose the keyboard.
      header: Column(
        children: [
          search,
          if (toConfirm.isNotEmpty)
            LedgerTile(
              leading: const Icon(Icons.auto_awesome_outlined),
              leadingWidth: 24,
              title: toConfirm.first,
              subtitle: toConfirm.length > 1 ? toConfirm.last : null,
              onTap: () => openPage(context, const ToConfirmScreen()),
            ),
        ],
      ),
      whenNoneFound: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              liveRegion: true,
              child: Headline(
                texts.foundNone(
                  [
                    if (_filter.words.isNotEmpty) _filter.text.trim(),
                    for (final one in chosen) one.words,
                  ].join(' · '),
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _clear, child: Text(texts.clearSearch)),
          ],
        ),
      ),
    );
  }
}
