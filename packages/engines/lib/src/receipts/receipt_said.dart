import 'package:engines/src/money/money.dart';
import 'package:engines/src/receipts/receipt.dart';

/// What the user said of a printed line. Null where it is as it was read.
typedef ItemSaid = ({String? name, Money? amount});

/// The lines of [read] as the user put them right, each by its order
/// (`ENG-025` rule 16). The price of one is of the amount that was printed: it
/// goes with it.
List<ReceiptItem> itemsSaid(List<ReceiptItem> read, Map<int, ItemSaid> said) =>
    [
      for (final (order, item) in read.indexed)
        switch (said[order]) {
          null => item,
          (:final name, :final amount) => (
            label: name ?? item.label,
            printed: item.printed,
            amount: amount ?? item.amount,
            quantityMilli: item.quantityMilli,
            unit: amount == null ? item.unit : null,
            unitPrice: amount == null ? item.unitPrice : null,
            discountOf: item.discountOf,
          ),
        },
    ];

/// Whether the line of [order] can have cost [amount]: a discount stays one,
/// and is never worth more than what it was given on.
bool canCost(List<ReceiptItem> items, int order, Money amount) {
  final item = items[order];
  if (amount.isZero || amount.isNegative != item.amount.isNegative) {
    return false;
  }
  final of = item.discountOf ?? (item.amount.isNegative ? null : order);
  if (of == null) return true;
  var left = Money.zero(amount.currency);
  for (final (at, one) in items.indexed) {
    if (at == of || one.discountOf == of) {
      left += at == order ? amount : one.amount;
    }
  }
  return !left.isNegative;
}
