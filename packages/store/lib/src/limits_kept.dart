import 'dart:convert';

import 'package:engines/engines.dart';
import 'package:store/src/repositories/running_limits.dart';
import 'package:store/src/whole_json.dart';

/// What the lines said before a change of the periods, and what it made of
/// them.
typedef LimitsKept = Map<LineKey, ({Limits before, Limits after})>;

String writeLimitsKept(LimitsKept kept) => jsonEncode({
  'lines': [
    for (final MapEntry(:key, value: (:before, :after)) in kept.entries)
      {
        'category': key.categoryId,
        'currency': key.currency.code,
        'before': _written(before),
        'after': _written(after),
      },
  ],
});

/// Throws a [FormatException] for what [writeLimitsKept] never wrote.
LimitsKept readLimitsKept(String json) => switch (readWholeJson(json)) {
  {'lines': final List<Object?> lines} => {
    for (final line in lines)
      ...switch (line) {
        {
          'category': final String category,
          'currency': final String code,
          'before': final List<Object?> before,
          'after': final List<Object?> after,
        } =>
          {
            (
              categoryId: category,
              currency: Currency.of(code),
              span: LimitSpan.period,
            ): (
              before: _read(before, Currency.of(code)),
              after: _read(after, Currency.of(code)),
            ),
          },
        _ => throw const FormatException('no line'),
      },
  },
  _ => throw const FormatException('no lines'),
};

List<Object?> _written(Limits limits) => [
  for (final (:from, :amount, :basis, :carry) in limits.all)
    {
      'from': '$from',
      'minor': amount?.minor,
      'basis': basis.name,
      'carry': carry.name,
    },
];

Limits _read(List<Object?> all, Currency currency) => Limits([
  for (final one in all)
    switch (one) {
      {
        'from': final String from,
        'minor': final int? minor,
        'basis': final String basis,
        'carry': final String carry,
      } =>
        (
          from: Day.parse(from),
          amount: minor == null ? null : Money(minor, currency),
          basis: _named(CountBasis.values, basis),
          carry: _named(CarryOver.values, carry),
        ),
      _ => throw const FormatException('no limit'),
    },
]);

T _named<T extends Enum>(List<T> values, String name) =>
    values.asNameMap()[name] ?? (throw FormatException('unknown: $name'));
