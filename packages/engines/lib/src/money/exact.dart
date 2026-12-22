/// Whole-number arithmetic shared by the money code. Nothing here is public.
library;

import 'package:decimal/decimal.dart';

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

/// The digits of a stored rate that count, whatever its size.
const _rateDigits = 10;

/// [numerator] ÷ [denominator] with the digits a rate needs, for one that is
/// shown or kept beside the two amounts it comes from. Never to convert with.
Decimal significant(BigInt numerator, BigInt denominator) {
  // The power of ten of the first digit, or the one below.
  final size = '$numerator'.length - '$denominator'.length;
  var places = _rateDigits - size;
  while (true) {
    final value = places >= 0
        ? divideHalfToEven(numerator * powerOfTen(places), denominator)
        : divideHalfToEven(numerator, denominator * powerOfTen(-places));
    if ('$value'.length <= _rateDigits) {
      return Decimal.fromBigInt(value).shift(-places);
    }
    places--;
  }
}
