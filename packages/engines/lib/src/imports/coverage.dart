import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';

/// What the ledger had of a line of a statement before the file came in.
enum HeldLine {
  /// Nothing, or not in this account.
  missing,

  /// The user had written it, or a message had.
  written,

  /// An earlier file had brought it: it says nothing of what was written.
  imported,
}

/// What share of the money of a statement the user had written before it came
/// in, in basis points (`ENG-007` rule 1). Null when there is no money to
/// measure.
///
/// It is cut, not rounded: 10000 says that nothing was missing.
int? coverageOf(Iterable<({Money amount, HeldLine held})> lines) {
  var (written, all) = (BigInt.zero, BigInt.zero);
  Currency? currency;
  for (final (:amount, :held) in lines) {
    currency ??= amount.currency;
    if (amount.currency.code != currency.code) {
      throw CurrencyMismatch(currency, amount.currency);
    }
    if (held == HeldLine.imported) continue;
    final minor = BigInt.from(amount.minor).abs();
    all += minor; // one currency: compared just before
    if (held == HeldLine.written) written += minor; // one currency: as above
  }
  if (all == BigInt.zero) return null;
  return (written * BigInt.from(10000) ~/ all).toInt();
}
