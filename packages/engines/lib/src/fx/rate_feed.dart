import 'dart:convert';

import 'package:decimal/decimal.dart';

import 'package:engines/src/fx/conversion.dart';
import 'package:engines/src/fx/published_currencies.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/time/day.dart';

/// One question to the rate service (`ENG-013`). It holds currencies, a
/// provider and days, and nothing about the user.
final class RateRequest {
  const new({
    required this.provider,
    required this.base,
    required this.quotes,
    required this.from,
    required this.to,
  });

  final FxProvider provider;
  final Currency base;
  final List<Currency> quotes;
  final Day from;
  final Day to;

  /// For logs and tests.
  @override
  String toString() => '${provider.name} $base>${quotes.join(',')} $from..$to';
}

/// A rate as it is stored: what the table of [published] says about [day].
final class DatedRate {
  const new({
    required this.day,
    required this.rate,
    this.printedValue,
    this.printedUnit,
  });

  /// The day the rate was asked for.
  final Day day;
  final FxRate rate;

  /// The figure and the unit as printed, for a source that prints a table.
  final Decimal? printedValue;
  final int? printedUnit;

  Day get published => rate.day;

  /// There was no table on [day]: the one before was used.
  bool get isCarriedForward => published != day;
}

/// The rates of one pair that are already on the phone.
final class HeldRates {
  const new({
    required this.provider,
    required this.base,
    required this.quote,
    required this.oldest,
    required this.newest,
    required this.fetchedAt,
  });

  final FxProvider provider;
  final Currency base;
  final Currency quote;

  /// Days of the tables, not of the questions.
  final Day oldest;
  final Day newest;
  final DateTime fetchedAt;
}

/// A figure printed for 1, 10, 100 or 1000 units, as a rate for one.
Decimal perUnit(Decimal printed, int unit) {
  final places = '$unit'.length - 1;
  if (!RegExp(r'^10{0,3}$').hasMatch('$unit')) {
    throw ArgumentError.value(unit, 'unit', 'no table is printed for it');
  }
  return printed.shift(-places);
}

/// A table comes out on the afternoon of a working day. Both banks are asked
/// once it must be there, in winter and in summer.
const _publicationHour = 16;

/// A table can come out late and leave a hole that is filled afterwards. A
/// blend is worked out again for a month.
int _overlap(FxProvider provider) => provider == FxProvider.blend ? 31 : 7;

/// The table of the last working day is not out, and it was not just looked
/// for. Only the Tunisian bank is late, by an evening or a day.
bool _isLate(HeldRates known, DateTime published, DateTime now) =>
    known.provider == FxProvider.bct &&
    known.newest < Day(published.year, published.month, published.day) &&
    now.difference(known.fetchedAt) >= _patience;

const _patience = Duration(hours: 3);

/// Whether what [provider] was asked at [answered] has nothing new to say yet.
/// A moment to come is one the clock got wrong.
bool isStillAnswered(
  FxProvider provider, {
  required DateTime answered,
  required DateTime now,
}) =>
    !answered.isAfter(now) &&
    !answered.isBefore(lastPublication(now)) &&
    (provider != FxProvider.bct || now.difference(answered) < _patience);

/// The longest silence of a central bank, holidays included.
const _margin = 10;

/// The Tunisian bank's first table at the service is of 23 December 2004.
/// Looking further back would ask for the whole history again and again.
final _firstDay = Day(2005, 1, 3);

/// What to ask the service now (`ENG-013` rules 2 and 5). [since] is the first
/// day a rate is needed for.
List<RateRequest> ratesToAsk({
  required Set<Currency> inUse,
  required Iterable<HeldRates> held,
  required Day since,
  required DateTime now,
  required Day today,
}) {
  final published = lastPublication(now);
  // Nothing is published yet for a day to come.
  final first = since > today
      ? today
      : since < _firstDay
      ? _firstDay
      : since;
  final requests = <String, RateRequest>{};
  for (final (:provider, :base, :quote) in _pairs(inUse)) {
    final known = held
        .where(
          (rates) =>
              rates.provider == provider &&
              rates.base.code == base.code &&
              rates.quote.code == quote.code,
        )
        .firstOrNull;
    final Day from;
    if (known == null || known.oldest > first) {
      from = first.addDays(-_margin);
    } else if (known.fetchedAt.isBefore(published) ||
        _isLate(known, published, now)) {
      from = known.newest.addDays(-_overlap(provider));
    } else {
      continue;
    }
    // The European bank answers for all its currencies at once. The blend
    // refuses the whole question for one it does not know.
    final key = provider == FxProvider.ecb
        ? '$from'
        : '${provider.name} $base $quote';
    requests[key] = RateRequest(
      provider: provider,
      base: base,
      quotes: [...?requests[key]?.quotes, quote],
      from: from,
      to: today,
    );
  }
  return [...requests.values];
}

/// Every pair goes through the euro, and those the Tunisian bank publishes have
/// their own rate too. The direction is the one the source prints: the other
/// comes back as a rounded inverse.
List<({FxProvider provider, Currency base, Currency quote})> _pairs(
  Set<Currency> inUse,
) {
  final codes = {for (final currency in inUse) currency.code};
  if (codes.length < 2) return const [];
  final (euro, dinar) = (Currency.of('EUR'), Currency.of('TND'));
  final withDinar = codes.contains(dinar.code);
  final others = [
    for (final code in codes.toList()..sort())
      if (code != euro.code && code != dinar.code) Currency.of(code),
  ];
  return [
    if (withDinar) ...[
      (provider: FxProvider.bct, base: euro, quote: dinar),
      for (final other in others)
        if (dinarRates.contains(other.code))
          (provider: FxProvider.bct, base: other, quote: dinar),
    ],
    for (final other in others)
      (
        provider: euroRates.contains(other.code)
            ? FxProvider.ecb
            : FxProvider.blend,
        base: euro,
        quote: other,
      ),
  ];
}

/// When the last tables came out, seen from [at]. What was asked since then has
/// nothing new to say.
DateTime lastPublication(DateTime at) {
  final now = at.toUtc();
  var moment = DateTime.utc(now.year, now.month, now.day, _publicationHour);
  while (moment.isAfter(now) || moment.weekday > DateTime.friday) {
    moment = moment.subtract(const Duration(days: 1));
  }
  return moment;
}

/// Reads the answer to [request]. Anything that is not what was asked makes the
/// whole answer worthless: a [FormatException].
List<DatedRate> readRates(RateRequest request, String answer) {
  final Object? rows;
  // Quoted before it is decoded, so that no figure ever becomes a float.
  rows = jsonDecode(
    answer.replaceAllMapped(
      RegExp(r'("rate"\s*:\s*)(-?[0-9][0-9.eE+-]*)'),
      (match) => '${match[1]}"${match[2]}"',
    ),
  );
  if (rows is! List) throw const FormatException('Not a list of rates');
  final rates = [for (final row in rows) _read(request, row)]
    ..sort((a, b) => a.day.compareTo(b.day));
  return [
    for (final rate in rates) DatedRate(day: rate.day, rate: rate),
    for (final quote in request.quotes)
      if (rates.lastWhereOrNull((r) => r.quote.code == quote.code)
          case final last? when last.day != request.to)
        DatedRate(day: request.to, rate: last),
  ];
}

/// Short enough to be computed with: "1e1000000" is a number too.
final _figure = RegExp(r'^\d{1,20}(\.\d{1,30})?([eE][+-]?\d{1,2})?$');
final Decimal _least = Decimal.parse('1e-12');
final Decimal _most = Decimal.parse('1e12');

FxRate _read(RateRequest request, Object? row) {
  if (row case {
    'date': final String date,
    'base': final String base,
    'quote': final String quote,
    'rate': final String rate,
  }) {
    final day = Day.parse(date);
    final value = _figure.hasMatch(rate) ? Decimal.parse(rate) : null;
    final asked = request.quotes.where((q) => q.code == quote).firstOrNull;
    if (base == request.base.code &&
        asked != null &&
        day <= request.to &&
        value != null &&
        value >= _least &&
        value <= _most) {
      return FxRate(
        base: request.base,
        quote: asked,
        value: value,
        day: day,
        provider: request.provider,
      );
    }
  }
  throw FormatException('Not a rate that was asked for', '$row');
}

extension<T> on List<T> {
  T? lastWhereOrNull(bool Function(T) test) {
    for (final item in reversed) {
      if (test(item)) return item;
    }
    return null;
  }
}
