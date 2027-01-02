import 'package:engines/engines.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter/widgets.dart';

/// "0,175 kg × 6,99 €/kg": how the amount of a printed line is made, as the
/// shop printed it. Null when it did not, or for one piece.
String? countedSaid(
  BuildContext context, {
  required int? quantityMilli,
  required ReceiptUnit? unit,
  required Decimal? unitPrice,
  required Currency currency,
  bool isTyped = false,
}) {
  if (quantityMilli == null || unit == null || unitPrice == null) return null;
  final texts = context.texts;
  final quantity = context.number(Decimal.fromInt(quantityMilli).shift(-3));
  final price = _priceOfOne(context, unitPrice, currency, isTyped: isTyped);
  return switch (unit) {
    ReceiptUnit.piece => texts.receiptByPiece(quantity, price),
    ReceiptUnit.kilogram => texts.receiptByKilo(quantity, price),
    ReceiptUnit.litre => texts.receiptByLitre(quantity, price),
  };
}

/// A price of one can have more decimals than its currency: "1,859 €" for a
/// litre of fuel.
String _priceOfOne(
  BuildContext context,
  Decimal price,
  Currency currency, {
  required bool isTyped,
}) {
  final format = CurrencyFormat.of(context.moneyLocale, currency);
  if (!isTyped && AmountsScope.hides(context)) {
    return context.together(format.around(AmountsScope.mask));
  }
  final [whole, ...rest] = '$price'.split('.');
  final decimals = (rest.firstOrNull ?? '').padRight(
    currency.storageExponent,
    '0',
  );
  return context.together(
    format.around(
      [whole, if (decimals.isNotEmpty) decimals].join(format.decimalSeparator),
    ),
  );
}
