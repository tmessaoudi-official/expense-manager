import 'package:engines/src/money/exact.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/series/expected.dart';
import 'package:engines/src/series/paydays.dart';
import 'package:engines/src/series/recurrence.dart';
import 'package:engines/src/time/day.dart';

/// What is agreed from a day on, until newer ones.
final class Terms {
  new({
    required this.from,
    required this.anchor,
    required this.recurrence,
    required this.price,
    required this.accountId,
    this.toAccountId,
    this.payeeId,
    this.isAmountVariable = false,
    this.careful,
    this.isChargeUnknown = false,
    this.toleranceBp = defaultToleranceBp,
    this.trialEndsOn,
    this.trialPrice,
  }) {
    if (anchor < from) throw ArgumentError.value(anchor, 'anchor');
    if ((toAccountId == null) == (payeeId == null)) {
      throw ArgumentError('a payee, or the account it goes to');
    }
    if ((trialEndsOn == null) != (trialPrice == null)) {
      throw ArgumentError('a trial has an end and a price');
    }
    if (careful?.currency.code case final code?
        when !isAmountVariable || code != price.currency.code) {
      throw ArgumentError.value(careful, 'careful');
    }
  }

  final Day from;

  /// The first date it gives.
  final Day anchor;
  final Recurrence recurrence;

  /// The one that lasts, in the currency it is charged in, above zero.
  final Money price;
  final String accountId;
  final String? toAccountId;
  final String? payeeId;
  final bool isAmountVariable;

  /// The least that an income which varies can be, or the most that a bill can
  /// be (`ENG-035`). Null when the user did not say, and for a fixed price.
  final Money? careful;

  /// Only what the account gives is known: a change of the price cannot be
  /// told from one of the rate.
  final bool isChargeUnknown;
  final int toleranceBp;
  final Day? trialEndsOn;
  final Money? trialPrice;

  bool isTrialOn(Day day) => switch (trialEndsOn) {
    final end? => day <= end,
    null => false,
  };

  Money priceOn(Day day) => isTrialOn(day) ? trialPrice! : price;

  /// What is counted while nobody knows better. The price of a trial is known.
  Money carefulOn(Day day) => isTrialOn(day) ? trialPrice! : careful ?? price;
}

/// What the user said of one date.
sealed class Said {
  const new();
}

/// Nothing is to be paid that time.
final class Skipped extends Said {
  const new();
}

/// This payment settled it.
final class PaidBy extends Said {
  const new(this.paymentId);

  final String paymentId;
}

/// This payment had settled it by itself when other terms came: they do not
/// take it. It holds as long as it would settle it still.
final class SettledBefore extends Said {
  const new(this.paymentId);

  final String paymentId;
}

/// Something that comes back.
final class Series {
  new({
    required this.id,
    required Iterable<Terms> terms,
    this.isIncome = false,
    this.said = const {},
    this.refused = const {},
    this.endedOn,
    this.askedFrom,
  }) : terms = [...terms]..sort((a, b) => a.from.compareTo(b.from)) {
    if (this.terms.isEmpty) throw ArgumentError.value(terms, 'terms');
  }

  final String id;
  final bool isIncome;

  /// The oldest first, at least one.
  final List<Terms> terms;
  final Map<Day, Said> said;

  /// The payments that never settle a date of it by themselves.
  final Set<String> refused;

  /// Nothing is expected after it.
  final Day? endedOn;

  /// The first day that the app asks for an amount that varies (`ENG-035`).
  /// Null when it never does.
  final Day? askedFrom;

  /// Whether the app asks what the amount of [day] was.
  bool isAsked(Day day) {
    final from = askedFrom;
    final one = termsOn(day);
    return from != null &&
        day >= from &&
        one.isAmountVariable &&
        one.toAccountId == null &&
        !one.isTrialOn(day);
  }

  /// What settles the date [day], when nobody said it.
  Expected expectedOn(Day day) {
    final terms = termsOn(day);
    return Expected(
      id: '$id $day',
      dueOn: day,
      amount: terms.priceOn(day),
      accountId: terms.accountId,
      toAccountId: terms.toAccountId,
      payeeId: terms.payeeId,
      isIncome: isIncome,
      isAmountVariable: terms.isAmountVariable,
      careful: terms.careful,
      isBounded: isAsked(day),
      toleranceBp: terms.toleranceBp,
      refused: refused,
    );
  }

  /// Those that hold on [day]. Before the first ones, the first ones.
  Terms termsOn(Day day) =>
      terms.lastWhere((one) => one.from <= day, orElse: () => terms.first);

  /// Its dates until [until], in order. One that the user said something of is
  /// there whatever the terms became.
  List<Day> days({required Day until}) {
    final all = <Day>{...said.keys.where((day) => day <= until)};
    for (final (at, one) in terms.indexed) {
      var last = until;
      if (at + 1 < terms.length && terms[at + 1].from <= last) {
        last = terms[at + 1].from.addDays(-1);
      }
      if (endedOn case final end? when end < last) last = end;
      for (final day in one.recurrence.days(one.anchor, until: last)) {
        // Free for now: nothing is expected.
        if (!one.priceOn(day).isZero) all.add(day);
      }
    }
    return [...all]..sort();
  }

  /// Whether its terms give [day], whatever the user said of it.
  bool gives(Day day) {
    final one = termsOn(day);
    return !(endedOn != null && day > endedOn!) &&
        !one.priceOn(day).isZero &&
        one.recurrence.days(one.anchor, until: day).lastOrNull == day;
  }

  /// The first date after [day] that something is expected of and that the user
  /// said nothing of, however far it is. Null when nothing comes any more.
  Day? after(Day day) {
    for (final (at, one) in terms.indexed) {
      final last = [
        ?endedOn,
        if (at + 1 < terms.length) terms[at + 1].from.addDays(-1),
      ].fold<Day?>(null, (a, b) => a == null || b < a ? b : a);
      var next = one.recurrence.after(day, anchor: one.anchor);
      while (next != null && (last == null || next <= last)) {
        if (!one.priceOn(next).isZero && said[next] == null) return next;
        next = one.recurrence.after(next, anchor: one.anchor);
      }
    }
    return null;
  }
}

/// One date of a series, and where it is today.
final class DueDate {
  const new({
    required this.series,
    required this.day,
    required this.state,
    this.paidBy,
    this.isByHand = false,
  });

  final Series series;
  final Day day;
  final ExpectedState state;
  final Settlement? paidBy;

  /// The user said that [paidBy] settled it.
  final bool isByHand;

  Terms get terms => series.termsOn(day);

  /// In the currency it is charged in.
  Money get price => terms.priceOn(day);

  bool get isInTrial => terms.isTrialOn(day);

  /// Nothing settled it, and the user did not skip it.
  bool get isOpen => switch (state) {
    .upcoming || .due || .missed => true,
    .paid || .skipped => false,
  };

  /// What was charged, when it is known in the currency of [price].
  Money? get charged => [
    ?paidBy?.charged,
    ?paidBy?.amount,
  ].where((one) => one.currency.code == price.currency.code).firstOrNull;
}

/// Every date of [all] until [daysAhead] days after [today], or [until] a later
/// day, and the one after that, by the identifier of its series. What the user
/// said comes first, then what was settled before a change; the [payments] that
/// are left settle what is open. Each one settles a single date (rules 4, 5).
Map<String, List<DueDate>> follow(
  Iterable<Series> all,
  Iterable<Settlement> payments, {
  required Day today,
  Day? until,
}) {
  final left = {for (final one in payments) one.id: one};
  final ids = {...left.keys};
  final least = today.addDays(daysAhead);
  final last = until == null || until < least ? least : until;
  // One that the terms do not give any more is there for its payment alone.
  bool isThere(Series series, Day day) => switch (series.said[day]) {
    PaidBy(:final paymentId) || SettledBefore(:final paymentId) =>
      ids.contains(paymentId) || series.gives(day),
    Skipped() || null => true,
  };
  final dates = [
    for (final series in all)
      for (final day in <Day>{
        ...series.days(until: last),
        ...series.said.keys,
        ?series.after(last),
      }.toList()..sort())
        if (isThere(series, day)) (series: series, day: day),
  ];
  String named(Series series, Day day) => '${series.id} $day';
  final byHand = <String, Settlement>{};
  for (final (:series, :day) in dates) {
    if (series.said[day] case PaidBy(:final paymentId)) {
      if (left.remove(paymentId) case final one?) {
        byHand[named(series, day)] = one;
      }
    }
  }
  final found = <String, Settlement>{};
  for (final (:series, :day) in dates) {
    if (series.said[day] case SettledBefore(:final paymentId)) {
      final one = left[paymentId];
      if (one != null && settles(one, series.expectedOn(day))) {
        found[named(series, day)] = one;
        left.remove(paymentId);
      }
    }
  }
  found.addAll(
    settle([
      for (final (:series, :day) in dates)
        if (series.said[day] is! Skipped &&
            !byHand.containsKey(named(series, day)) &&
            !found.containsKey(named(series, day)))
          series.expectedOn(day),
    ], left.values),
  );
  final told = {for (final series in all) series.id: <DueDate>[]};
  for (final (:series, :day) in dates) {
    final said = byHand[named(series, day)];
    final paidBy = said ?? found[named(series, day)];
    told[series.id]!.add(
      DueDate(
        series: series,
        day: day,
        paidBy: paidBy,
        isByHand: said != null,
        state: expectedState(
          day,
          today: today,
          isPaid: paidBy != null,
          isSkipped: series.said[day] is Skipped,
        ),
      ),
    );
  }
  return told;
}

/// A price that is not the agreed one any more.
typedef NewPrice = ({DueDate on, Money before, Money now, int changeBp});

/// What the last payment of a series says of its price, from its [dates]
/// (rules 7 and 9). Null when there is nothing to tell: one at the agreed price
/// comes first, and the next date to pay can be at the new one already. A trial
/// has none: what it costs is not the price of the series.
NewPrice? newPrice(Iterable<DueDate> dates, {required Day today}) {
  final paid = [
    for (final date in dates)
      if (date.paidBy != null) date,
  ];
  final last = paid.lastOrNull;
  final now = last?.charged;
  if (last == null || now == null || last.series.isIncome) return null;
  final next = firstOpen(dates, today: today);
  bool isWatched(Terms terms) =>
      !terms.isAmountVariable &&
      !terms.isChargeUnknown &&
      terms.toAccountId == null;
  if (next == null ||
      !isWatched(last.terms) ||
      !isWatched(next.terms) ||
      last.isInTrial ||
      next.isInTrial ||
      next.price.currency.code != now.currency.code ||
      !isPriceChange(now, last.price) ||
      !isPriceChange(now, next.price)) {
    return null;
  }
  final wasAgreed = paid.any((date) {
    final charged = date.charged;
    return charged != null && !isPriceChange(charged, date.price);
  });
  if (!wasAgreed) return null;
  return (
    on: last,
    before: last.price,
    now: now,
    changeBp: priceChangeBp(now, last.price)!,
  );
}

/// What the rate alone changed for [date] since the payment before it among the
/// [dates] of its series, in hundredths of a percent (rule 8). Null when
/// nothing was converted.
int? rateEffectBp(DueDate date, Iterable<DueDate> dates) {
  Abroad? abroad(DueDate one) => switch ((one.charged, one.paidBy)) {
    (final charged?, final by?) => (charged: charged, paid: by.amount),
    _ => null,
  };
  final now = abroad(date);
  final before = dates
      .where((one) => one.day < date.day)
      .map(abroad)
      .nonNulls
      .lastOrNull;
  return now == null || before == null ? null : fxEffectBp(now, before);
}

/// A price that did not move, and cost more or less on the account.
typedef RateEffect = ({
  DueDate on,
  Money price,
  Money before,
  Money now,
  int effectBp,
});

/// From how much on the effect of a rate is worth telling: 3 %.
const _rateTold = 300;

/// What the rate did to the last payment of a series, from its [dates], against
/// the payment before it (`INS-005`). Null when there is nothing to tell. An
/// amount that was worked out with a reference rate tells nothing: that is not
/// what the account gave.
RateEffect? rateEffect(Iterable<DueDate> dates) {
  final paid = [
    for (final date in dates)
      if (date.paidBy != null) date,
  ];
  if (paid.length < 2) return null;
  final [before, last] = paid.sublist(paid.length - 2);
  final (was, now) = (before.paidBy!, last.paidBy!);
  final price = last.charged;
  final effect = rateEffectBp(last, [before]);
  if (last.series.isIncome ||
      last.terms.toAccountId != null ||
      was.isEstimated ||
      now.isEstimated ||
      price == null ||
      price != before.charged ||
      effect == null ||
      effect.abs() < _rateTold) {
    return null;
  }
  return (
    on: last,
    price: price,
    before: was.amount,
    now: now.amount,
    effectBp: effect,
  );
}

/// What [price] adds up to in a year. A week counts 52 times.
Money overYear(Money price, Recurrence recurrence) =>
    _overYear(price, recurrence, parts: 1);

/// The twelfth of a year, to the nearest cent.
Money overMonth(Money price, Recurrence recurrence) =>
    _overYear(price, recurrence, parts: 12);

Money _overYear(Money price, Recurrence recurrence, {required int parts}) {
  final (times, every) = switch (recurrence) {
    Once() => (0, 1),
    Weekly(:final weekdays, :final every) => (52 * weekdays.length, every),
    Monthly(:final every) => (12, every),
    Yearly(:final every) => (1, every),
  };
  return Money(
    checkedInt(
      divideHalfToEven(
        BigInt.from(price.minor) * BigInt.from(times),
        BigInt.from(every * parts),
      ),
    ),
    price.currency,
  );
}

/// A match that a change must not take away.
typedef KeptMatch = ({String seriesId, Day day, String paymentId});

/// What a payment had settled by itself, near enough to [from] that a date of
/// new terms could take it. [all] is what [follow] gave.
List<KeptMatch> matchesToKeep(
  Map<String, List<DueDate>> all, {
  required Day from,
}) => [
  for (final MapEntry(key: id, value: dates) in all.entries)
    for (final date in dates)
      if (date.paidBy case final one? when !date.isByHand)
        // The user named another one: it can come back.
        if (date.series.said[date.day] is! PaidBy)
          if (one.day >= from.addDays(-daysEarly))
            (seriesId: id, day: date.day, paymentId: one.id),
];

/// The last day that a change leaves alone: something settled it, or the user
/// skipped it and it is gone.
Day? lastSettled(Iterable<DueDate> dates, {required Day today}) => dates
    .where(
      (date) => switch (date.state) {
        .paid => true,
        .skipped => date.day <= today,
        .upcoming || .due || .missed => false,
      },
    )
    .lastOrNull
    ?.day;

/// The first date that is still to be paid after [lastSettled]: what a form of
/// the series shows as its next one.
DueDate? firstOpen(Iterable<DueDate> dates, {required Day today}) {
  final settled = lastSettled(dates, today: today);
  return dates
      .where((date) => date.isOpen && (settled == null || date.day > settled))
      .firstOrNull;
}

/// What becomes of a series when the user changes it.
typedef TermsChange = ({
  List<Terms> terms,

  /// The dates that nothing settled and that are gone with the old terms.
  List<Day> dropped,

  /// Those that are still its dates and are not to be paid: they are over, and
  /// something rests on them.
  List<Day> passed,

  /// Where each date that was skipped ahead is now. Null when nothing is near:
  /// its period is expected again.
  Map<Day, Day?> skips,
});

/// Puts [next] in the place of what the form showed, from its first date on.
/// What comes before stays, the open dates before it too when [keepsOpen].
/// What was already agreed for later keeps what it says of its own: a price
/// that was announced is not lost when only the account changes. The [dates] of
/// [series] are those that [follow] gave. When nothing was expected since a day
/// [overSince], what follows it was not due, and does not become so. When the
/// periods of a budget rest on its dates, [keepsPast] leaves all those that are
/// over where they were, and the first terms too when they gave none yet.
TermsChange changeTerms(
  Series series,
  List<DueDate> dates,
  Terms next, {
  required Day today,
  required bool keepsOpen,
  bool keepsPast = false,
  Day? overSince,
}) {
  final settled = lastSettled(dates, today: today);
  final first = next.anchor;
  if (settled != null && first <= settled) {
    throw ArgumentError.value(first, 'next', 'not after $settled');
  }
  final shown = series.termsOn(
    firstOpen(dates, today: today)?.day ?? next.anchor,
  );
  final between = [
    for (final date in dates)
      if (date.isOpen &&
          date.day < first &&
          (settled == null || date.day > settled))
        date.day,
  ];
  final over = [
    ?overSince,
    if (overSince != null) ?settled,
  ].fold<Day?>(null, (a, b) => a == null || b > a ? b : a)?.addDays(1);
  final from = [
    if (!keepsOpen)
      ...between.where((day) => !keepsPast || day > today).take(1),
    // Those that are over stay, and none comes back before the first new one.
    if (over != null)
      if (keepsPast && over <= today) today.addDays(1) else over,
  ].fold(first, (least, day) => day < least ? day : least);
  final terms = [...series.terms.where((one) => one.from < from)];
  if (keepsPast && terms.isEmpty) {
    terms.add(series.terms.first._since(from.addDays(-1)));
  }
  // Those that gave no date yet leave nothing behind, but the older ones still
  // end where they began.
  var begins = from;
  while (terms.length > (keepsPast ? 1 : 0)) {
    final one = terms.last;
    final until = from.addDays(-1);
    if (one.recurrence.days(one.anchor, until: until).isNotEmpty) break;
    begins = one.from;
    terms.removeLast();
  }
  // The period that the first of the new dates ends began when it did.
  if (keepsPast) {
    final last = today < first ? today : first.addDays(-1);
    final runs = Paydays(
      incomeId: series.id,
      terms: series.terms,
    ).until(last).addDays(1);
    if (begins < runs) begins = runs < from ? runs : from;
  }
  final before = series.termsOn(first);
  final now = before._with(shown, next, from: begins, anchor: first);
  terms.add(now);
  for (final later in series.terms.where((one) => one.from > first)) {
    final isSame = later.recurrence == before.recurrence;
    final anchor = isSame
        ? now.recurrence.after(later.from.addDays(-1), anchor: first)
        : later.anchor;
    // Nothing comes any more by then.
    if (anchor == null) continue;
    final one = later._after(
      before,
      now,
      from: isSame ? anchor : later.from,
      anchor: anchor,
    );
    // Nothing is left between two that come to the same day.
    while (terms.last != now && terms.last.from >= one.from) {
      terms.removeLast();
    }
    if (!one._saysAs(terms.last)) terms.add(one);
  }
  final changed = Series(
    id: series.id,
    terms: terms,
    endedOn: overSince == null ? series.endedOn : null,
  );
  final known = {for (final date in dates) date.day};
  final passed = [
    if (keepsPast)
      for (final day in changed.days(until: today))
        if (day < first)
          // Those that come back were not to be paid either.
          if (!known.contains(day) || !keepsOpen && between.contains(day)) day,
  ];
  final given = {
    ...changed.days(until: today.addDays(daysAhead)).where((d) => d >= from),
  };
  final skips = <Day, Day?>{};
  for (final date in dates) {
    if (date.state != .skipped || date.day < from) continue;
    // Still one of its dates: it stays skipped.
    if (given.remove(date.day)) continue;
    final near =
        [
          for (final day in given)
            if (day.daysSince(date.day).abs() <= daysLate) day,
        ]..sort((a, b) {
          final nearer = a
              .daysSince(date.day)
              .abs()
              .compareTo(b.daysSince(date.day).abs());
          return nearer != 0 ? nearer : a.compareTo(b);
        });
    skips[date.day] = near.firstOrNull;
    given.remove(near.firstOrNull);
  }
  return (
    terms: terms,
    dropped: keepsOpen ? const [] : between,
    passed: passed,
    skips: skips,
  );
}

extension on Terms {
  Terms _since(Day from) =>
      _choose(<T>(read) => read(this), from: from, anchor: anchor);

  /// These, with what the user changed between [shown] and [next]. The day they
  /// picked is one of its dates.
  Terms _with(
    Terms shown,
    Terms next, {
    required Day from,
    required Day anchor,
  }) => _choose(
    <T>(read) => read(next) == read(shown) ? read(this) : read(next),
    from: from,
    anchor: anchor,
    recurrence: recurrence.days(anchor, until: anchor).isEmpty
        ? next.recurrence
        : null,
  );

  /// These, when the terms [before] them became [now]. What they said otherwise
  /// than those is their own.
  Terms _after(
    Terms before,
    Terms now, {
    required Day from,
    required Day anchor,
  }) => _choose(
    <T>(read) => read(this) == read(before) ? read(now) : read(this),
    from: from,
    anchor: anchor,
  );

  static Terms _choose(
    T Function<T>(T Function(Terms)) choose, {
    required Day from,
    required Day anchor,
    Recurrence? recurrence,
  }) {
    final (price, isVariable, careful, isUnknown, tolerance) = choose(
      (one) => (
        one.price,
        one.isAmountVariable,
        one.careful,
        one.isChargeUnknown,
        one.toleranceBp,
      ),
    );
    final (trialEnd, trialMoney) = switch (choose(
      (one) => (one.trialEndsOn, one.trialPrice),
    )) {
      // A trial is at a price of its own, in the same currency.
      (_, final money?) when money.currency != price.currency => (null, null),
      final its => its,
    };
    return Terms(
      from: from,
      anchor: anchor,
      recurrence: recurrence ?? choose((one) => one.recurrence),
      price: price,
      accountId: choose((one) => one.accountId),
      toAccountId: choose((one) => one.toAccountId),
      payeeId: choose((one) => one.payeeId),
      isAmountVariable: isVariable,
      careful: careful,
      isChargeUnknown: isUnknown,
      toleranceBp: tolerance,
      trialEndsOn: trialEnd,
      trialPrice: trialMoney,
    );
  }

  /// Whether they say the same as [other], whatever day each begins.
  bool _saysAs(Terms other) => _said == other._said;

  Object get _said => (
    recurrence,
    price,
    accountId,
    toAccountId,
    payeeId,
    isAmountVariable,
    careful,
    isChargeUnknown,
    toleranceBp,
    trialEndsOn,
    trialPrice,
  );
}
