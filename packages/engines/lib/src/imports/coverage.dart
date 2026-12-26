import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';

/// What share of a statement the ledger held before it came in, in basis
/// points (`ENG-007` rule 1). Null when there is no money to measure.
///
/// It is cut, not rounded: 10000 says that nothing was missing.
int? coverageOf(Iterable<({Money amount, bool wasThere})> lines) {
  var (there, all) = (BigInt.zero, BigInt.zero);
  Currency? currency;
  for (final (:amount, :wasThere) in lines) {
    currency ??= amount.currency;
    if (amount.currency.code != currency.code) {
      throw CurrencyMismatch(currency, amount.currency);
    }
    final minor = BigInt.from(amount.minor).abs();
    all += minor; // one currency: compared just before
    if (wasThere) there += minor; // one currency: compared just before
  }
  if (all == BigInt.zero) return null;
  return (there * BigInt.from(10000) ~/ all).toInt();
}
