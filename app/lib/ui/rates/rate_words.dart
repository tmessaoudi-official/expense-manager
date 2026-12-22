import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter/widgets.dart';
import 'package:store/store.dart';

/// What rates and conversions are called on the screens. Nothing here ranks a
/// way to convert or says when to do it (`CUR-005`).
extension RateWords on BuildContext {
  /// "1 € = 3,3353 DT", in the direction that is easy to read.
  String rate(Currency from, Currency to, AppliedRate rate) =>
      rateOf(from, to, value: rate.value, opposite: rate.opposite);

  String rateOf(
    Currency from,
    Currency to, {
    required Decimal value,
    required Decimal opposite,
  }) => value >= Decimal.one
      ? _equal(from, to, value)
      : _equal(to, from, opposite);

  String _equal(Currency one, Currency other, Decimal value) {
    final format = CurrencyFormat.of(moneyLocale, other);
    // Four digits after the point tell a dinar rate; a large rate needs none.
    final written = value
        .toStringAsFixed(value >= Decimal.fromInt(1000) ? 0 : 4)
        .replaceAll('.', format.decimalSeparator);
    return together(
      '${CurrencyFormat.of(moneyLocale, one).around('1')}'
      ' = ${format.around(written)}',
    );
  }

  /// "Banque centrale de Tunisie, 18 déc., 4 jours avant".
  String sourceAndDay(AppliedRate rate, {required Day today}) => [
    source(rate),
    shortDay(rate.day, today: today),
    if (rate.isCarriedForward) texts.rateAge(rate.ageInDays),
  ].join(', ');

  String source(AppliedRate rate) {
    final name = sourceName(texts, rate.provider);
    return rate.isDerived ? texts.sourceDerived(name) : name;
  }

  /// The cost, then what it was measured against, a line each.
  List<String> cost(
    ConversionCost cost, {
    required Currency from,
    required Currency to,
    required Day today,
  }) => [
    ...switch (cost) {
      UnknownCost() => [texts.costUnknown],
      KnownCost(:final amount, :final total, :final rate) => [
        if (amount.isZero)
          texts.costNone
        else if (amount.isNegative)
          texts.costBetter(money(-amount), _percent(cost))
        else
          texts.costIs(money(amount), _percent(cost)),
        if (total != amount) texts.costWithFees(money(total)),
        texts.referenceRate(
          this.rate(from, to, rate),
          source(rate),
          [
            shortDay(rate.day, today: today),
            if (rate.isCarriedForward) texts.rateAge(rate.ageInDays),
          ].join(', '),
        ),
      ],
    },
    for (final fee in cost.otherFees) texts.feesAre(money(fee)),
  ];

  String _percent(KnownCost cost) =>
      Decimal.fromInt((cost.basisPoints ?? 0).abs())
          .shift(-2)
          .toStringAsFixed(2)
          .replaceAll(
            '.',
            CurrencyFormat.of(
              moneyLocale,
              cost.amount.currency,
            ).decimalSeparator,
          );
}

String sourceName(AppLocalizations texts, FxProvider provider) =>
    switch (provider) {
      FxProvider.bct => texts.sourceBct,
      FxProvider.ecb => texts.sourceEcb,
      FxProvider.blend => texts.sourceBlend,
      FxProvider.user => texts.sourceUser,
    };

/// What is not sure in a balance, a line each.
List<String> doubtsOf(AppLocalizations texts, Iterable<AccountBalance> held) {
  var (estimated, unconverted) = (0, 0);
  for (final one in held) {
    estimated += one.estimated;
    unconverted += one.unconverted;
  }
  return [
    if (estimated > 0) texts.holdsEstimates(estimated),
    if (unconverted > 0) texts.holdsUnconverted(unconverted),
  ];
}
