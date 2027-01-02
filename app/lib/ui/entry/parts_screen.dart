import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/entry/why.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Divides one purchase in parts, each with its category (`LED-004`) and, for
/// an expense, its name (`LED-016`). It answers with the parts once nothing is
/// left to assign.
class PartsScreen extends ConsumerStatefulWidget {
  const new({
    required this.form,
    required this.currency,
    required this.onChanged,
    super.key,
  });

  final EntryForm form;
  final Currency currency;

  /// Told of each change, so that nothing is lost when the app is closed.
  final ValueChanged<List<FormPart>> onChanged;

  @override
  ConsumerState<PartsScreen> createState() => _PartsScreenState();
}

class _PartsScreenState extends ConsumerState<PartsScreen> {
  late List<FormPart> _parts = widget.form.parts.isEmpty
      ? [
          FormPart(
            amount: widget.form.amount,
            categoryId: widget.form.categoryId,
            isGuess: widget.form.isGuess,
            proposal: widget.form.proposal,
            person: widget.form.person,
          ),
          const FormPart(),
        ]
      : widget.form.parts;

  /// What is typed with the parts as they are here.
  EntryForm get _divided => widget.form.copyWith(parts: _parts);

  Money get _left => _divided.leftToAssign(widget.currency);

  void _change(List<FormPart> parts) {
    setState(() => _parts = parts);
    widget.onChanged(parts);
  }

  void _set(int index, FormPart part) =>
      _change([..._parts.take(index), part, ..._parts.skip(index + 1)]);

  void _shareEqually() {
    final shares = widget.form.amount
        .money(widget.currency)
        .split(_parts.length);
    _change([
      for (final (i, part) in _parts.indexed)
        part.withAmount(
          TypedAmount.of(shares[i], isKept: widget.form.amount.isKept),
        ),
    ]);
  }

  Future<void> _typeAmount(int index) async {
    final part = _parts[index];
    final amount = await askAmount(
      context,
      title: context.texts.partAmount(index + 1),
      currency: widget.currency,
      // An empty part starts with what is left.
      start: part.amount.isEmpty && _left.minor > 0
          ? TypedAmount.of(_left, isKept: _divided.isLeftKept)
          : part.amount,
    );
    if (amount == null) return;
    _set(index, part.withAmount(amount));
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
    _set(index, part.withCategory(picked));
  }

  Future<void> _pickPerson(int index) async {
    final picked = await pickPerson(
      context,
      ref,
      payee: widget.form.payee,
      chosen: _parts[index].person,
      typed: [for (final part in _parts) ?part.person],
    );
    if (picked == null || !mounted) return;
    _set(index, _parts[index].withPerson(picked.name));
  }

  @override
  Widget build(BuildContext context) {
    // Read when a name is asked for.
    ref
      ..watch(peopleProvider)
      ..watch(payeesProvider);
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
      appBar: AppBar(
        title: PageTitle(texts.divide),
        actions: const [AmountsEye()],
      ),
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
                                  // The user knows what they just picked.
                                  if (widget.form.whyOf(part, index)
                                      case final why
                                      when widget.form.saved != null ||
                                          why.source != CategorySource.user)
                                    WhyLine(why),
                                  if (widget.form.isForSomeone)
                                    TextButton(
                                      style: _flat,
                                      onPressed: () => _pickPerson(index),
                                      child: Text(
                                        part.person == null
                                            ? texts.forWhom
                                            : texts.forName(part.person!),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (_parts.length > 1)
                              IconButton(
                                tooltip: texts.removePart(index + 1),
                                icon: const Icon(Icons.close),
                                onPressed: () =>
                                    _change([..._parts]..removeAt(index)),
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
                        onPressed: () => _change([..._parts, const FormPart()]),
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
                          ? hasEmpty
                                ? texts.gapEmptyPart
                                : texts.nothingLeft
                          : left.isNegative
                          ? texts.tooMuch(
                              context.money(
                                -left,
                                isTyped: !_divided.isLeftKept,
                              ),
                            )
                          : texts.gapParts(
                              context.money(
                                left,
                                isTyped: !_divided.isLeftKept,
                              ),
                            ),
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
