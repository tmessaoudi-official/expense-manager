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

  /// The rate typed as [value] of [other] for one [one], the other way round.
  String turnedRate(Currency one, Currency other, Decimal value) =>
      _equal(other, one, turned(value));

  String _equal(Currency one, Currency other, Decimal value) {
    final format = CurrencyFormat.of(moneyLocale, other);
    // Four digits after the point tell a dinar rate; a large rate needs none,
    // and a tiny one needs more.
    final written = value >= Decimal.fromInt(1000)
        ? groupDigits(value.toStringAsFixed(0), format.groupSeparator)
        : value
              .toStringAsFixed(value < Decimal.parse('0.01') ? 8 : 4)
              .replaceAll('.', format.decimalSeparator);
    return together(
      '${CurrencyFormat.of(moneyLocale, one).around('1')}'
      ' = ${format.around(written)}',
    );
  }

  /// "Banque centrale de Tunisie, 18 déc., 4 jours avant".
  String sourceAndDay(AppliedRate rate, {required Day today}) =>
      '${source(rate)}, ${_dayOf(rate, today: today)}';

  /// "aujourd'hui", "hier", or the day with how long before the conversion it
  /// was: "yesterday, the day before" would say one thing twice.
  String _dayOf(AppliedRate rate, {required Day today}) {
    final isNear = rate.day == today || rate.day == today.addDays(-1);
    final day = shortDay(rate.day, today: today);
    return [
      if (isNear) day.toLowerCase() else day,
      if (rate.isCarriedForward && !(isNear && rate.ageInDays == 1))
        texts.rateAge(rate.ageInDays),
    ].join(', ');
  }

  String source(AppliedRate rate) {
    // Two banks, or a bank and an average: no one of them gave this rate.
    if (rate.isDerived && rate.provider == FxProvider.blend) {
      return texts.sourceTwo;
    }
    final name = sourceName(texts, rate.provider);
    return rate.isDerived ? texts.sourceDerived(name) : name;
  }

  /// The cost, then what it was measured against, a line each. When all of it
  /// comes from what was typed now, it [isTyped] too, and so are its fees when
  /// [areFeesTyped].
  List<String> cost(
    ConversionCost cost, {
    required Currency from,
    required Currency to,
    required Day today,
    bool isTyped = false,
    bool areFeesTyped = false,
    bool areFeesEstimated = false,
  }) {
    String said(Money money) => this.money(money, isTyped: isTyped);
    String withFees(Money money) =>
        this.money(money, isTyped: isTyped && areFeesTyped);
    return [
      ...switch (cost) {
        UnknownCost() => [texts.costUnknown],
        KnownCost(:final amount, :final total, :final rate) => [
          if (amount.isZero)
            texts.costNone
          else if (amount.isNegative)
            switch (_percent(cost)) {
              final share? => texts.costBetter(said(-amount), share),
              null => texts.costBetterAlone(said(-amount)),
            }
          else
            switch (_percent(cost)) {
              final share? => texts.costIs(said(amount), share),
              null => texts.costIsAlone(said(amount)),
            },
          if (total != amount)
            if (total.isZero)
              texts.costWithFeesNone
            else if (total.isNegative)
              texts.costWithFeesBetter(withFees(-total))
            else if (amount.isNegative)
              // The line above says a gain: this one says which way it went.
              texts.costWithFeesMore(withFees(total))
            else
              texts.costWithFees(withFees(total)),
          texts.referenceRate(
            this.rate(from, to, rate),
            source(rate),
            _dayOf(rate, today: today),
          ),
        ],
      },
      for (final fee in cost.otherFees)
        feesSaid(fee, isTyped: areFeesTyped, isEstimated: areFeesEstimated),
    ];
  }

  /// "Frais : 2,50 €", and that it was worked out when it was.
  String feesSaid(
    Money fee, {
    bool isTyped = false,
    bool isEstimated = false,
  }) => [
    texts.feesAre(money(fee, isTyped: isTyped)),
    if (isEstimated) texts.estimated,
  ].join(', ');

  /// Null when the reference rounds to nothing: there is no share of nothing.
  String? _percent(KnownCost cost) => switch (cost.basisPoints) {
    null => null,
    final points =>
      Decimal.fromInt(points.abs())
          .shift(-2)
          .toStringAsFixed(2)
          .replaceAll(
            '.',
            CurrencyFormat.of(
              moneyLocale,
              cost.amount.currency,
            ).decimalSeparator,
          ),
  };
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
