import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Divides one purchase between several categories (`LED-004`). It answers with
/// the parts once nothing is left to assign.
class PartsScreen extends ConsumerStatefulWidget {
  const new({required this.form, required this.currency, super.key});

  final EntryForm form;
  final Currency currency;

  @override
  ConsumerState<PartsScreen> createState() => _PartsScreenState();
}

class _PartsScreenState extends ConsumerState<PartsScreen> {
  late List<FormPart> _parts = widget.form.parts.isEmpty
      ? [
          FormPart(
            amount: widget.form.amount,
            categoryId: widget.form.categoryId,
          ),
          const FormPart(),
        ]
      : widget.form.parts;

  Money get _left =>
      widget.form.copyWith(parts: _parts).leftToAssign(widget.currency);

  void _set(int index, FormPart part) => setState(
    () => _parts = [..._parts.take(index), part, ..._parts.skip(index + 1)],
  );

  void _shareEqually() => setState(() {
    final shares = widget.form.amount
        .money(widget.currency)
        .split(_parts.length);
    _parts = [
      for (final (i, part) in _parts.indexed)
        FormPart(
          amount: TypedAmount.of(shares[i]),
          categoryId: part.categoryId,
          memo: part.memo,
        ),
    ];
  });

  Future<void> _typeAmount(int index) async {
    final part = _parts[index];
    final amount = await askAmount(
      context,
      title: context.texts.partAmount(index + 1),
      currency: widget.currency,
      // An empty part starts with what is left.
      start: part.amount.isEmpty && _left.minor > 0
          ? TypedAmount.of(_left)
          : part.amount,
    );
    if (amount == null) return;
    _set(
      index,
      FormPart(amount: amount, categoryId: part.categoryId, memo: part.memo),
    );
  }

  Future<void> _pickCategory(int index) async {
    final part = _parts[index];
    final picked = await pickCategory(
      context,
      kinds: widget.form.kind == EntryKind.income
          ? const [CategoryKind.income, CategoryKind.expense]
          : const [CategoryKind.expense],
      selected: part.categoryId,
    );
    if (picked == null) return;
    _set(
      index,
      FormPart(amount: part.amount, categoryId: picked, memo: part.memo),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final names = {
      for (final category
          in ref.watch(categoriesProvider).value ?? <Category>[])
        category.id: category.nameIn(context.language),
    };
    final left = _left;
    final hasEmpty = _parts.any(
      (part) => part.amount.money(widget.currency).isZero,
    );
    return Scaffold(
      appBar: AppBar(title: PageTitle(texts.divide)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final (index, part) in _parts.indexed)
                    Card.outlined(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: 16,
                          top: 4,
                          bottom: 4,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  TextButton(
                                    style: _flat,
                                    onPressed: () => _typeAmount(index),
                                    child: TypedAmountText(
                                      amount: part.amount,
                                      currency: widget.currency,
                                      style: theme.textTheme.titleLarge,
                                    ),
                                  ),
                                  TextButton(
                                    style: _flat,
                                    onPressed: () => _pickCategory(index),
                                    child: Text(
                                      names[part.categoryId] ??
                                          texts.pickCategory,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_parts.length > 1)
                              IconButton(
                                tooltip: texts.removePart(index + 1),
                                icon: const Icon(Icons.close),
                                onPressed: () => setState(
                                  () => _parts = [..._parts]..removeAt(index),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.add),
                        label: Text(texts.addPart),
                        onPressed: () => setState(
                          () => _parts = [..._parts, const FormPart()],
                        ),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.balance),
                        label: Text(texts.shareEqually),
                        onPressed: _shareEqually,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      left.isZero
                          ? texts.nothingLeft
                          : left.isNegative
                          ? texts.tooMuch(context.money(-left))
                          : texts.gapParts(context.money(left)),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: left.isZero && !hasEmpty
                        ? () => Navigator.of(context).pop(_parts)
                        : null,
                    child: Text(texts.done),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final ButtonStyle _flat = TextButton.styleFrom(
  minimumSize: const Size(48, 48),
  padding: EdgeInsets.zero,
  alignment: AlignmentDirectional.centerStart,
);
