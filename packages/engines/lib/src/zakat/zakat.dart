/// Zakat on money (`ENG-032`): since when the total is above the threshold, the
/// day the lunar year is complete, and what is due then. Everything is worked
/// out again from the ledger each time. The app calculates, and rules nothing.
library;

import 'package:engines/src/fx/conversion.dart';
import 'package:engines/src/ledger/balances.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';
import 'package:engines/src/time/hijri.dart';

/// Something that makes the total: an account, or what the user typed.
final class ZakatHolding {
  const new _(
    this.id,
    this.currency,
    this._changes, {
    this._unknown,
    this._closedOn,
  });

  /// An account that counts, from the day its balance is known: [since], or
  /// its first entry when that is older. Before, it was at zero, or nobody
  /// knows. It stops counting on the day [closedOn].
  factory account(
    String id, {
    required Money opening,
    required Day? since,
    required List<DayTotal> movements,
    Day? closedOn,
  }) {
    var first = since;
    for (final DayTotal(:day) in movements) {
      if (first == null || day < first) first = day;
    }
    final before = first == null
        ? opening
        : balanceOn(
            first.addDays(-1),
            opening: opening,
            since: since,
            movements: movements,
          );
    return ZakatHolding._(
      id,
      opening.currency,
      [if (first != null) DayTotal(first, before), ...movements],
      unknown: first == null || before.isZero
          ? null
          : (until: first, isDebt: before.isNegative),
      closedOn: closedOn,
    );
  }

  /// What is in no account, from a day to another. What is owed is below zero.
  factory item(String id, Money amount, {required Day from, Day? until}) =>
      ZakatHolding._(id, amount.currency, [
        DayTotal(from, amount),
        if (until != null) DayTotal(until.addDays(1), -amount),
      ]);

  final String id;
  final Currency currency;
  final List<DayTotal> _changes;

  /// It held something before the day `until`, and nobody knows how much.
  final ({Day until, bool isDebt})? _unknown;
  final Day? _closedOn;

  bool _isUnknownOn(Day day) => switch (_unknown) {
    (:final until, isDebt: _) => day < until,
    null => false,
  };

  Money _on(Day day) => switch (_closedOn) {
    final closedOn? when closedOn <= day => Money.zero(currency),
    _ => Money.sum([
      for (final DayTotal(day: at, :amount) in _changes)
        if (at <= day) amount,
    ], currency),
  };
}

/// The nisab, as the user typed it, from a day on.
typedef ZakatThreshold = ({Money amount, Day from});

/// A year that the user kept a trace of. It is never worked out again.
typedef ZakatKept = ({Day startedOn, Day dueOn});

/// What falling below the threshold before the due day does.
enum BelowRule {
  /// The year is over. Another starts when the total is back.
  startAgain,

  /// Only the first day and the last one count.
  startAndEnd,
}

/// A lunar year that is complete.
final class ZakatYear {
  const new({
    required this.startedOn,
    required this.dueOn,
    required this.threshold,
    required this.total,
    this.doubtedOn,
    this.rates = const {},
    this.missing = const {},
    this.unknown = const {},
  });

  final Day startedOn;

  /// The same Hijri day a year later.
  final Day dueOn;

  /// That of the due day.
  final Money threshold;

  /// Of the due day. Null while the rate of one of the [missing] is not known,
  /// or when the balance of one of the [unknown] is not.
  final Money? total;

  /// The day the first of the years that led to this one was found, or
  /// [startedOn] when it is the first, if nobody knows whether the total was
  /// below the threshold on the day before: the year may be older.
  final Day? doubtedOn;

  /// What an amount in another currency was converted at on the due day, by
  /// the code of its currency. Empty: the [total] is no estimate.
  final Map<String, AppliedRate> rates;

  /// The codes of the currencies without a rate on the due day.
  final Set<String> missing;

  /// The accounts whose balance is known since a later day only.
  final Set<String> unknown;

  /// Null as long as [total] is.
  Money? get due => switch (total) {
    final total? => zakatOf(total),
    null => null,
  };
}

/// 2.5 %, half to even.
Money zakatOf(Money total) => total.share(25, 1000); // not money: a rate

/// One line of the total of today.
typedef ZakatPart = ({String id, Money amount, Conversion worth});

/// All that the page tells.
final class Zakat {
  const new _({
    required this.parts,
    required this.total,
    required this.missing,
    required this.threshold,
    required this.firstThreshold,
    required this.knownSince,
    required this.lookedFrom,
    required this.startedOn,
    required this.endsOn,
    required this.doubtedOn,
    required this.fellOn,
    required this.waiting,
    required this.daysUnknown,
  });

  /// What makes the total of today, but what is worth zero.
  final List<ZakatPart> parts;

  /// The total of today. Null when a rate is missing.
  final Money? total;

  /// The codes of the currencies that have no rate today.
  final Set<String> missing;

  /// The one of today.
  final Money threshold;

  /// The day the first threshold is of: it counts for the days before too.
  final Day firstThreshold;

  /// Before it one of the accounts at least is not known.
  final Day knownSince;

  /// The first day that was looked at.
  final Day lookedFrom;

  /// The year that goes on, and the day it is complete. Null when none does.
  final Day? startedOn;
  final Day? endsOn;

  /// As that of a [ZakatYear], for the one that goes on.
  final Day? doubtedOn;

  /// The last day that ended a year before its time, or on which nothing was
  /// due.
  final Day? fellOn;

  /// The years that are complete and of which no trace was kept, the oldest
  /// first.
  final List<ZakatYear> waiting;

  /// How many days had no rate, since [knownSince]. They start no year, and
  /// break none.
  final int daysUnknown;

  /// By how much the total of today is below the threshold. Null when it is
  /// not, or when nobody knows.
  Money? get short => switch (total) {
    final total? when total < threshold => threshold - total,
    _ => null,
  };

  /// What would be due if the year were complete today.
  Money? get ifToday => switch (total) {
    final total? when total >= threshold => zakatOf(total),
    _ => null,
  };
}

/// The first day to look at: the one that the user typed once it has come, or
/// else the first one that something is known of.
Day zakatFrom(
  Day today,
  Iterable<ZakatHolding> holdings, {
  Day? typedStart,
  Iterable<ZakatKept> kept = const [],
}) {
  if (typedStart != null && typedStart <= today) return typedStart;
  var from = today;
  for (final day in [
    for (final one in holdings) ?one._changes.firstOrNull?.day,
    for (final one in kept) one.dueOn,
  ]) {
    if (day < from) from = day;
  }
  return from;
}

/// What there is to say on [today]. [thresholds] are those of the chosen
/// country, at least one. [rates] hold those of every day since [zakatFrom].
///
/// A day on which an account is not known yet can start a year, when the
/// others are enough by themselves. It breaks none.
Zakat zakatOn(
  Day today, {
  required List<ZakatHolding> holdings,
  required List<ZakatThreshold> thresholds,
  required Iterable<FxRate> rates,
  required HijriCalendar calendar,
  BelowRule rule = .startAgain,
  Day? typedStart,
  List<ZakatKept> kept = const [],
}) {
  final steps = [...thresholds]..sort((a, b) => a.from.compareTo(b.from));
  Money thresholdOn(Day day) => steps
      .lastWhere((one) => one.from <= day, orElse: () => steps.first)
      .amount;
  final into = steps.first.amount.currency;
  final ends = {for (final one in kept) one.dueOn};
  final from = zakatFrom(today, holdings, typedStart: typedStart, kept: kept);
  // Since when all is known, and since when all that is not is no debt.
  Day? knownSince;
  Day? noDebtSince;
  for (final one in holdings) {
    if (one._unknown case (:final until, :final isDebt)) {
      if (knownSince == null || knownSince < until) knownSince = until;
      if (isDebt && (noDebtSince == null || noDebtSince < until)) {
        noDebtSince = until;
      }
    }
  }
  bool isKnownOn(Day day) => knownSince == null || knownSince <= day;
  final totals = _Totals(holdings, into, rates: rates, from: from);

  Day? startedOn;
  Day? endsOn;
  Day? fellOn;
  Day? doubtedOn;
  var daysUnknown = 0;
  final waiting = <ZakatYear>[];
  void start(Day day, {Day? doubted}) {
    startedOn = day;
    doubtedOn = doubted;
    endsOn = calendar.yearAfter(day);
  }

  void fall(Day day) {
    startedOn = null;
    endsOn = null;
    doubtedOn = null;
    fellOn = day;
  }

  // Whether the day before the one looked at is known: a year that is found
  // after one that is not may be older.
  var wasKnown = isKnownOn(from.addDays(-1)) && totals.total != null;

  for (var day = from; day <= today; day = day.addDays(1)) {
    final isAfterUnknown = !wasKnown;
    totals.goTo(day);
    final total = totals.total;
    final threshold = thresholdOn(day);
    final isKnown = isKnownOn(day);
    wasKnown = isKnown && total != null;
    final isBelow = isKnown && total != null && total < threshold;
    final isKept = kept.any((one) => one.startedOn <= day && day < one.dueOn);
    if ((startedOn, endsOn) case (final first?, final end?)
        // Moving a month moves the end by a day or two: the next year was kept
        // from the end that was said then.
        when end == day || isKept && end.daysSince(day) <= 3) {
      if (isBelow) {
        fall(day);
      } else {
        waiting.add(
          ZakatYear(
            startedOn: first,
            dueOn: day,
            threshold: threshold,
            total: isKnown ? total : null,
            doubtedOn: doubtedOn,
            rates: totals.applied,
            missing: {...totals.missing},
            unknown: {
              for (final one in holdings)
                if (one._isUnknownOn(day)) one.id,
            },
          ),
        );
        start(day, doubted: doubtedOn);
      }
    }
    if (isKept) {
      startedOn = null;
      endsOn = null;
      doubtedOn = null;
      continue;
    }
    if (day == typedStart || ends.contains(day)) start(day);
    if (total == null) {
      if (isKnown) daysUnknown++;
    } else if (startedOn == null) {
      final isEnough = noDebtSince == null || noDebtSince <= day;
      if (isEnough && total >= threshold) {
        start(day, doubted: isAfterUnknown ? day : null);
      }
    } else if (rule == .startAgain && isBelow) {
      fall(day);
    }
  }
  // Nothing can be done with a year whose accounts are not known, but for the
  // last one.
  if (waiting.isNotEmpty) {
    final last = waiting.last;
    waiting.removeWhere((one) => one != last && one.unknown.isNotEmpty);
  }
  totals.goTo(today);
  return Zakat._(
    parts: totals.parts,
    total: totals.total,
    missing: totals.missing,
    threshold: thresholdOn(today),
    firstThreshold: steps.first.from,
    knownSince: knownSince ?? from,
    lookedFrom: from,
    startedOn: startedOn,
    endsOn: endsOn,
    doubtedOn: doubtedOn,
    fellOn: fellOn,
    waiting: waiting,
    daysUnknown: daysUnknown,
  );
}

/// The total of one day after the other. What does not change from a day to
/// the next is not worked out again.
final class _Totals {
  new(
    List<ZakatHolding> holdings,
    this._into, {
    required Iterable<FxRate> rates,
    required Day from,
  }) : _day = from.addDays(-1),
       _rates = _RatesByDay(rates) {
    for (final one in holdings) {
      _held.add((one, one._on(_day)));
      for (final change in one._changes) {
        if (change.day >= from) {
          (_changes[change.day] ??= []).add((_held.length - 1, change.amount));
        }
      }
      if (one._closedOn case final day? when day >= from) {
        (_closed[day] ??= []).add(_held.length - 1);
      }
    }
    _rates.goTo(_day);
    _workOut();
  }

  final Currency _into;
  final _RatesByDay _rates;
  final List<(ZakatHolding, Money)> _held = [];
  final Map<Day, List<(int, Money)>> _changes = {};
  final Map<Day, List<int>> _closed = {};
  final Set<int> _over = {};
  Day _day;
  late Money _total;
  final Set<String> missing = {};

  Money? get total => missing.isEmpty ? _total : null;

  List<ZakatPart> get parts => [
    for (final (one, amount) in _held)
      if (!amount.isZero) (id: one.id, amount: amount, worth: _worth(amount)),
  ];

  Map<String, AppliedRate> get applied => {
    for (final (id: _, :amount, :worth) in parts)
      if (worth case Converted(:final rate?)) amount.currency.code: rate,
  };

  void goTo(Day day) {
    if (day == _day) return;
    assert(day == _day.addDays(1), 'one day after the other');
    _day = day;
    var isNew = _rates.goTo(day);
    for (final (index, amount) in _changes[day] ?? const <(int, Money)>[]) {
      if (_over.contains(index)) continue;
      final (one, held) = _held[index];
      _held[index] = (one, held + amount);
      isNew = true;
    }
    for (final index in _closed[day] ?? const <int>[]) {
      final (one, _) = _held[index];
      _held[index] = (one, Money.zero(one.currency));
      _over.add(index);
      isNew = true;
    }
    if (isNew) _workOut();
  }

  Conversion _worth(Money amount) =>
      convert(amount, _into, rates: _rates.held, day: _day);

  void _workOut() {
    missing.clear();
    var total = Money.zero(_into);
    for (final (_, amount) in _held) {
      if (amount.isZero) continue;
      switch (_worth(amount)) {
        case Converted(:final money):
          total += money;
        case Unconverted():
          missing.add(amount.currency.code);
      }
    }
    _total = total;
  }
}

/// The rates that can matter on a day: the last table of each pair, and those
/// of the days before it, where another pair stops.
final class _RatesByDay {
  new(Iterable<FxRate> rates)
    : _all = [
        for (final rate in rates)
          if (rate.kind != RateKind.derived) rate,
      ]..sort((a, b) => a.day.compareTo(b.day));

  static const _joined = 15;

  final List<FxRate> _all;
  int _next = 0;
  List<FxRate> held = const [];

  /// Whether another table came.
  bool goTo(Day day) {
    final first = _next;
    while (_next < _all.length && _all[_next].day <= day) {
      _next++;
    }
    if (_next == first) return false;
    final known = [...held, ..._all.getRange(first, _next)];
    final last = <(FxProvider, String, String), Day>{};
    for (final rate in known) {
      // The later ones come last.
      last[(rate.provider, rate.base.code, rate.quote.code)] = rate.day;
    }
    final days = {...last.values};
    held = [
      for (final rate in known)
        if (days.any(
          (day) => rate.day <= day && day.daysSince(rate.day) <= _joined,
        ))
          rate,
    ];
    return true;
  }
}
