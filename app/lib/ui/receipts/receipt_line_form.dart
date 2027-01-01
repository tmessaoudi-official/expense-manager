import 'package:engines/engines.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A printed line that the user can put right.
typedef LineToFix = ({
  /// As the paper has it, and as it was read: its name and what it cost.
  String printed,
  String name,
  Money amount,

  /// What the user said of it already.
  ItemSaid said,

  /// The name that they gave to the same text of this shop before.
  String? known,

  /// It has a category of its own: the entry holds what it cost.
  bool isInEntry,

  /// The entry is saved.
  bool isSaved,
});

/// Asks for the name and the price of a printed [line] (`CAP-007` acceptance
/// 13). [onSaid] keeps them, and the page stays when it fails.
Future<void> fixLine(
  BuildContext context,
  LineToFix line, {
  required bool Function(Money amount) canCost,
  required Future<void> Function(ItemSaid said) onSaid,
}) => openPage(
  context,
  ReceiptLineForm(line, canCost: canCost, onSaid: onSaid),
  isForm: true,
);

class ReceiptLineForm extends ConsumerStatefulWidget {
  const new(
    this.line, {
    required this.canCost,
    required this.onSaid,
    super.key,
  });

  final LineToFix line;
  final bool Function(Money amount) canCost;
  final Future<void> Function(ItemSaid said) onSaid;

  @override
  ConsumerState<ReceiptLineForm> createState() => _ReceiptLineFormState();
}

class _ReceiptLineFormState extends ConsumerState<ReceiptLineForm>
    with SavingForm {
  late final String _shown =
      widget.line.said.name ?? widget.line.known ?? widget.line.name;
  late final _name = TextEditingController(text: _shown);

  /// What is there goes with the first digit.
  late var _typed = TypedAmount.guess(
    widget.line.said.amount ?? widget.line.amount,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _isDiscount => widget.line.amount.isNegative;

  Money get _amount {
    final typed = _typed.money(widget.line.amount.currency);
    return _isDiscount ? -typed : typed;
  }

  String get _priceTitle => _isDiscount
      ? context.texts.receiptFixDiscount
      : context.texts.receiptFixPrice;

  Future<void> _type() async {
    final typed = await askAmount(
      context,
      title: _priceTitle,
      currency: widget.line.amount.currency,
      start: _typed,
    );
    if (typed != null && mounted) touch(() => _typed = typed);
  }

  Future<void> _keep(ItemSaid said) =>
      saveAndClose(() async => await widget.onSaid(said));

  Future<void> _save() {
    final LineToFix(:name, :amount, :said, :known) = widget.line;
    final typed = _name.text.trim();
    return _keep((
      name: typed == _shown
          ? said.name
          // The name of before would come back in the place of none.
          : typed == name && known == null
          ? null
          : typed,
      amount: _amount == amount ? null : _amount,
    ));
  }

  /// As the paper has it again.
  Future<void> _undo() {
    final LineToFix(:name, :said, :known, :isInEntry) = widget.line;
    return _keep((
      name: known == null ? null : name,
      amount: isInEntry ? said.amount : null,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final LineToFix(:printed, :amount, :said, :known, :isInEntry, :isSaved) =
        widget.line;
    final isSaid =
        said.name != null ||
        known != null ||
        (said.amount != null && !isInEntry);
    final gap = _name.text.trim().isEmpty
        ? texts.receiptFixGapName
        : _amount.isZero
        ? texts.receiptFixGapPrice
        : _amount != (said.amount ?? amount) && !widget.canCost(_amount)
        ? texts.receiptFixGapDiscount
        : null;
    return guarded(
      Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: PageTitle(texts.receiptFixTitle),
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
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: WholeWords(
                        texts.receiptFixPrinted(
                          printed,
                          context.money(amount, isTyped: !isSaved),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        controller: _name,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          labelText: texts.receiptFixName,
                          helperText: texts.receiptFixKept,
                          helperMaxLines: 4,
                        ),
                        onChanged: (_) => touch(() {}),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      title: Text(_priceTitle),
                      subtitle: Text(
                        [
                          context.money(
                            _amount,
                            isTyped: !isSaved || !_typed.isKept,
                          ),
                          if (isInEntry)
                            texts.receiptFixInEntry
                          else if (isSaved)
                            texts.receiptFixTotalStays,
                        ].join('\n'),
                      ),
                      trailing: isInEntry
                          ? null
                          : const Icon(Icons.chevron_right),
                      onTap: isInEntry ? null : _type,
                    ),
                    if (isSaid)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: OutlinedButton(
                            onPressed: isSaving ? null : _undo,
                            child: Text(texts.receiptFixAsRead),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SaveBar(
                label: gap,
                onSave: gap != null || isSaving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
