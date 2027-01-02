import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/receipts/receipt_desk.dart';
import 'package:expense_manager/receipts/receipt_form.dart';
import 'package:expense_manager/receipts/receipt_pdf.dart';
import 'package:expense_manager/receipts/receipt_review.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/receipts/receipt_counted.dart';
import 'package:expense_manager/ui/receipts/receipt_line_form.dart';
import 'package:expense_manager/ui/receipts/receipt_photo.dart';
import 'package:expense_manager/ui/receipts/receipt_share_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// At the top of the form of a receipt: its photo, and what is to be known of
/// how it was read (`SCR-005`).
class ReceiptTop extends StatelessWidget {
  const new(
    this.review, {
    required this.isTotalTyped,
    required this.isUnderAmount,
    required this.hasShop,
    super.key,
  });

  final ReceiptReview review;

  /// The user gave another total: nothing is left to say of the one read.
  final bool isTotalTyped;

  /// What it says is about the amount, and stays beside it.
  final bool isUnderAmount;

  /// A shop was found, or typed.
  final bool hasShop;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final ReceiptAtHand(:photo, :draft, :pays) = review.hand;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (photo != null && !isUnderAmount)
          ReceiptStrip(photo, isBeingRead: true),
        const SizedBox(height: 8),
        if (photo == null) ReceiptNote(texts.receiptNoPhoto),
        if (draft == null)
          ReceiptNote(texts.receiptUnread, isToLookAt: true)
        else if (draft.total == null) ...[
          if (!isTotalTyped)
            ReceiptNote(texts.receiptNoTotal, isToLookAt: true),
        ] else if (!isTotalTyped &&
            (draft.proof != TotalProof.proven || draft.isAmbiguous))
          ReceiptNote(texts.receiptCheckTotal, isToLookAt: true),
        if (review.isDayMissing)
          ReceiptNote(texts.receiptNoDay, isToLookAt: true),
        if (draft != null && pays == null && !hasShop)
          ReceiptNote(texts.receiptNoShop, isToLookAt: true),
        if (pays != null)
          ReceiptNote(texts.receiptCompletes(context.money(pays.amount.abs()))),
        if (photo != null && isUnderAmount) ...[
          const SizedBox(height: 8),
          ReceiptStrip(photo, isBeingRead: true),
        ],
      ],
    );
  }
}

/// One sentence about a receipt.
class ReceiptNote extends StatelessWidget {
  const new(this.words, {this.isToLookAt = false, super.key});

  final String words;
  final bool isToLookAt;

  @override
  Widget build(BuildContext context) {
    final colours = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Semantics(
        container: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isToLookAt ? Icons.visibility_outlined : Icons.info_outline,
              size: 20,
              color: isToLookAt ? colours.primary : colours.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(child: WholeWords(words)),
          ],
        ),
      ),
    );
  }
}

/// Which account each of two printed ways to pay is (`CAP-007` acceptance 11).
class ReceiptWays extends StatelessWidget {
  const new({
    required this.ways,
    required this.accounts,
    required this.isFixed,
    required this.areKept,
    required this.onChanged,
    required this.onOne,
    super.key,
  });

  final (PaidWay, PaidWay) ways;
  final Iterable<Account> accounts;

  /// The first one is that of an entry that is there already.
  final bool isFixed;

  /// Their names are known the next time.
  final bool areKept;

  /// By the order of the way to pay.
  final void Function(int order, String accountId) onChanged;

  /// One account paid it all.
  final VoidCallback onOne;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final (first, second) = ways;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReceiptNote(texts.receiptTwoWays),
            _way(context, first, second, isFixed: isFixed),
            _way(context, second, first),
            if (areKept)
              Text(
                texts.receiptWaysKept,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            TextButton(onPressed: onOne, child: Text(texts.receiptOneWay)),
          ],
        ),
      ),
    );
  }

  Widget _way(
    BuildContext context,
    PaidWay one,
    PaidWay other, {
    bool isFixed = false,
  }) {
    final texts = context.texts;
    final (:order, :way, :account) = one;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WholeWords(
            texts.receiptWay(
              way.label,
              context.money(way.amount, isTyped: true),
            ),
          ),
          Chips(
            children: [
              ActionChip(
                avatar: Icon(
                  account == null
                      ? Icons.account_balance_outlined
                      : accountIcon(account.type).icon,
                  size: 18,
                ),
                label: ChipText(account?.title ?? texts.receiptWhichAccount),
                onPressed: isFixed
                    ? null
                    : () async {
                        final id = await pickAccount(
                          context,
                          accounts: [
                            for (final it in accounts)
                              if (it.currency.code ==
                                      way.amount.currency.code &&
                                  it.id != other.account?.id &&
                                  (other.account == null ||
                                      it.covers(other.account!) ||
                                      other.account!.covers(it)))
                                it,
                          ],
                          selected: account?.id,
                        );
                        if (id != null) onChanged(order, id);
                      },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The lines that were read, to send some to another category (`CAP-011`).
class ReceiptLines extends ConsumerStatefulWidget {
  const new({
    required this.review,
    required this.payee,
    required this.total,
    required this.onChanged,
    super.key,
  });

  final ReceiptReview review;

  /// The shop as it stands in the form: the lines have the names that the user
  /// gave them there before.
  final String payee;
  final Money total;
  final ValueChanged<ReceiptReview> onChanged;

  @override
  ConsumerState<ReceiptLines> createState() => _ReceiptLinesState();
}

class _ReceiptLinesState extends ConsumerState<ReceiptLines> {
  bool _isOpen = false;

  /// Why the last lines were not moved.
  String? _refusal;

  ReceiptReview get _review => widget.review;

  void _tick(int order, {required bool isOn}) {
    setState(() => _refusal = null);
    final ReceiptReview(:ticked, :moved, :items) = _review;
    if (isOn) {
      return widget.onChanged(
        _review.copyWith(ticked: {...ticked, ...withDiscounts(items, order)}),
      );
    }
    final own = withDiscounts(items, order);
    final left = {...moved}..removeWhere((at, _) => own.contains(at));
    final sums = movedSums(items, left, currency: widget.total.currency);
    // A discount comes back with what it was given on.
    left.removeWhere((_, id) => sums[id]!.minor <= 0);
    widget.onChanged(
      _review.copyWith(ticked: ticked.difference(own), moved: left),
    );
  }

  Future<void> _move() async {
    final texts = context.texts;
    final id = await pickCategory(context, kinds: const [CategoryKind.expense]);
    if (id == null || !mounted) return;
    final ReceiptReview(:ticked, :moved, :items) = _review;
    final all = {...moved, for (final order in ticked) order: id};
    final sums = movedSums(items, all, currency: widget.total.currency);
    final sum = sums.values.reduce((a, b) => a + b);
    final refusal = sums[id]!.minor <= 0
        ? texts.receiptOnlyDiscount
        : sum > widget.total
        ? texts.receiptTooMuch(
            context.money(sum, isTyped: true),
            context.money(widget.total, isTyped: true),
          )
        : null;
    setState(() => _refusal = refusal);
    if (refusal != null) return;
    widget.onChanged(_review.copyWith(ticked: const {}, moved: all));
  }

  Future<void> _fix(int order) async {
    final ReceiptAtHand(:id, :read, :said) = _review.hand;
    final item = read!.items[order];
    final desk = ref.read(receiptDeskProvider);
    final names = ref
        .read(namesAtShopProvider((id: id, payee: widget.payee)))
        .value;
    await fixLine(
      context,
      (
        printed: item.printed,
        name: item.label,
        amount: item.amount,
        said: said[order] ?? (name: null, amount: null),
        known: names?[item.printed],
        isInEntry: false,
        isSaved: false,
      ),
      canCost: (amount) => canCost(_review.items, order, amount),
      onSaid: (now) async {
        await desk.say(id, order, now);
        if (!mounted) return;
        setState(() => _refusal = null);
        widget.onChanged(_review.saying(order, now));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final ReceiptReview(:items, :ticked, :hand, :arePricesLost) = _review;
    final names =
        ref
            .watch(namesAtShopProvider((id: hand.id, payee: widget.payee)))
            .value ??
        const <String, String>{};
    String? known(int order) =>
        hand.said[order]?.name == null ? names[items[order].printed] : null;
    final unread = hand.draft!.unread;
    // A discount of an article is a part of its line.
    final lines = [
      for (final (order, item) in items.indexed)
        if (item.discountOf == null) (order, item),
    ];
    final many = ticked.where((it) => items[it].discountOf == null).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          expanded: _isOpen,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.format_list_bulleted),
            title: Text(texts.receiptLines(lines.length)),
            subtitle: Text(
              [
                if (unread > 0) texts.receiptLinesUnread(unread),
                texts.receiptLinesHint,
              ].join(' '),
            ),
            trailing: Icon(_isOpen ? Icons.expand_less : Icons.expand_more),
            onTap: () => setState(() => _isOpen = !_isOpen),
          ),
        ),
        if (arePricesLost)
          ReceiptNote(texts.receiptPricesLost, isToLookAt: true),
        if (_isOpen) ...[
          for (final (order, item) in lines) ...[
            _line(context, order, item, known(order)),
            for (final (at, one) in items.indexed)
              if (one.discountOf == order)
                _ownDiscount(context, at, one, known(at)),
          ],
          if (_refusal case final refusal?)
            Semantics(
              liveRegion: true,
              child: WholeWords(
                refusal,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
        if (ticked.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: FilledButton.tonalIcon(
              icon: const Icon(Icons.call_split),
              label: Text(texts.receiptMove(many)),
              onPressed: _move,
            ),
          ),
      ],
    );
  }

  /// Beside the line, which is ticked as a whole.
  Widget _pencil(BuildContext context, int order, String name) => IconButton(
    tooltip: context.texts.receiptFix(name),
    icon: const Icon(Icons.edit_outlined),
    onPressed: () => _fix(order),
  );

  Widget _ownDiscount(
    BuildContext context,
    int order,
    ReceiptItem item,
    String? known,
  ) => ListTile(
    // Under the text of the line that it is of.
    contentPadding: const EdgeInsetsDirectional.only(start: 56),
    title: WholeWords(known ?? item.label),
    trailing: _pencil(context, order, known ?? item.label),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MoneyText(item.amount, isTyped: true, withSign: true),
        Text(context.texts.receiptDiscountOwn),
      ],
    ),
  );

  Widget _line(
    BuildContext context,
    int order,
    ReceiptItem item,
    String? known,
  ) {
    final ReceiptReview(:ticked, :moved) = _review;
    final category = (ref.watch(categoriesProvider).value ?? const <Category>[])
        .where((one) => one.id == moved[order])
        .firstOrNull;
    final counted = countedSaid(
      context,
      quantityMilli: item.quantityMilli,
      unit: item.unit,
      unitPrice: item.unitPrice,
      currency: item.amount.currency,
      isTyped: true,
    );
    final line = CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      value: ticked.contains(order) || moved.containsKey(order),
      onChanged: (isOn) => _tick(order, isOn: isOn!),
      title: WholeWords(known ?? item.label),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The user holds the paper.
          MoneyText(
            item.amount,
            isTyped: true,
            withSign: item.amount.isNegative,
          ),
          if (counted != null) Text(counted),
          if (category != null)
            Text(category.nameIn(context.language))
          else if (item.amount.isNegative)
            Text(context.texts.receiptDiscountWhole),
        ],
      ),
      secondary: category == null
          ? null
          : LookBadge(
              icon: LookIcon.of(category.icon),
              colour: LookColour.of(category.colour),
            ),
    );
    return Row(
      children: [
        Expanded(child: line),
        _pencil(context, order, known ?? item.label),
      ],
    );
  }
}

/// What is printed for information, and whether the photo stays.
class ReceiptFoot extends StatelessWidget {
  const new({
    required this.review,
    required this.keepsPhoto,
    required this.onKept,
    super.key,
  });

  final ReceiptReview review;
  final bool keepsPhoto;
  final ValueChanged<bool> onKept;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final ReceiptAtHand(:photo, :draft) = review.hand;
    final taxes = draft?.vat ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (taxes.isNotEmpty || draft?.stampDuty != null)
          WholeWords(
            [
              if (taxes.isNotEmpty)
                texts.receiptTax(
                  context.money(
                    [for (final tax in taxes) tax.amount]
                        .reduce((a, b) => a + b),
                    isTyped: true,
                  ),
                ),
              if (draft?.stampDuty case final duty?)
                texts.receiptDuty(context.money(duty, isTyped: true)),
            ].join(' '),
            style: theme.textTheme.bodySmall,
          ),
        if (photo != null)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              isPdf(photo) ? texts.receiptKeepPdf : texts.receiptKeep,
            ),
            subtitle: Text(switch ((isPdf(photo), keepsPhoto)) {
              (true, true) => texts.receiptKeptPdf,
              (true, false) => texts.receiptNotKeptPdf,
              (false, true) => texts.receiptKept,
              (false, false) => texts.receiptNotKept,
            }),
            value: keepsPhoto,
            onChanged: onKept,
          ),
        ShareReceipt(review.hand.id),
      ],
    );
  }
}
