import 'package:engines/src/money/money.dart';
import 'package:engines/src/series/recurrence.dart';
import 'package:engines/src/time/day.dart';

/// The same amount each month until something is due (`SUG-008`).
final class PutAside {
  const new _({required this.first, required this.times, required this.each});

  /// Null when fewer than two dates are left: there is nothing to spread. The
  /// last one is before the day [due], and the total is never under the
  /// [price].
  static PutAside? of(Money price, {required Day due, required Day today}) {
    final months = Monthly(day: due.day);
    final first = months.after(today.addDays(-1), anchor: today);
    if (first == null) return null;
    // As the series that is made of it counts them.
    final days = Monthly(day: first.day)
        .days(first, until: due.addDays(-1))
        .length;
    if (days < 2) return null;
    final share = price.share(1, days);
    return PutAside._(
      first: first,
      times: days,
      each: share.share(days, 1) < price
          ? share + Money(1, price.currency)
          : share,
    );
  }

  final Day first;
  final int times;
  final Money each;
}
