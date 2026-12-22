/// Whole-number arithmetic shared by the money code. Nothing here is public.
library;

final BigInt _largest = BigInt.parse('7FFFFFFFFFFFFFFF', radix: 16);

BigInt powerOfTen(int exponent) => BigInt.from(10).pow(exponent);

/// [value] as an `int`, or an error: a 64-bit `int` would wrap silently.
int checkedInt(BigInt value) {
  if (value.abs() > _largest) {
    throw RangeError('The amount $value is too large to be stored');
  }
  return value.toInt();
}

/// [numerator] ÷ [denominator], rounded once, half to even.
BigInt divideHalfToEven(BigInt numerator, BigInt denominator) {
  if (denominator <= BigInt.zero) {
    throw ArgumentError.value(denominator, 'denominator', 'must be positive');
  }
  final magnitude = numerator.abs();
  var quotient = magnitude ~/ denominator;
  final twice = (magnitude - quotient * denominator) * BigInt.two;
  if (twice > denominator || (twice == denominator && quotient.isOdd)) {
    quotient += BigInt.one;
  }
  return numerator.isNegative ? -quotient : quotient;
}
