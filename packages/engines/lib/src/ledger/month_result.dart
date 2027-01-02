import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/ledger/names.dart';
import 'package:engines/src/ledger/repayment.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';
import 'package:engines/src/time/month.dart';

/// One part of an entry, below zero when the money left. It has no kind without
/// a category, and no person unless it was noted for one (`LED-016`). The
/// original is in the currency of the price, when that is
/// another one and the part has its own.
typedef MonthPart = ({
  Money amount,
  CategoryKind? kind,
  String? categoryId,
  String? personId,
  Money? original,
});

/// What came back for a purchase (`LED-011`): the last repayment whose worth is
/// known, and those that lower nothing for want of a rate. There is no sum
/// while the purchase itself waits for one.
typedef Repayments = ({
  CameBack? sum,
  ({String id, Day day})? last,
  List<String> withoutRate,
});

/// A payment, as the result of a month sees it. One that repays a purchase is
/// given with that purchase, and not by itself.
final class MonthEntry {
  const new({
    required this.id,
    required this.day,
    required this.currency,
    required this.parts,
    this.isKnown = true,
    this.isEstimated = false,
    this.isOccasional = false,
    this.isOfEvent = false,
    this.original,
    this.repaid,
    this.backOn = const [],
  });

  final String id;
  final Day day;
  final Currency currency;
  final List<MonthPart> parts;

  /// False while it waits for a rate.
  final bool isKnown;
  final bool isEstimated;

  /// The user called this expense occasional (`LED-013`), or the event that it
  /// is in.
  final bool isOccasional;

  /// It is in an event that is out of what is usual (`LED-021`). Null for a
  /// fee, which is no purchase.
  final bool? isOfEvent;

  /// All of it in the currency of the price, when that is another one.
  final Money? original;

  /// Null when nothing came back.
  final Repayments? repaid;

  /// The days on which money came back, whether its worth is known or not.
  final List<Day> backOn;

  /// Whether the money left. A part that is worth less than a cent is a zero,
  /// and goes the way of the others.
  bool get isOut =>
      (original?.isNegative ?? false) ||
      parts.any(
        (part) =>
            part.amount.isNegative || (part.original?.isNegative ?? false),
      );

  /// The same purchase when only [paid] of it is meant, below zero and no more
  /// than all of it: each part, and what came back, for its share.
  MonthEntry reduced(Money paid) {
    final amounts = paid.allocate([
      for (final part in parts) part.amount.minor.abs(),
    ]);
    final back = repaid;
    return MonthEntry(
      id: id,
      day: day,
      currency: currency,
      parts: [
        for (final (index, part) in parts.indexed)
          (
            amount: amounts[index],
            kind: part.kind,
            categoryId: part.categoryId,
            personId: part.personId,
            original: null,
          ),
      ],
      isKnown: isKnown,
      isEstimated: isEstimated,
      isOccasional: isOccasional,
      isOfEvent: isOfEvent,
      repaid: back == null
          ? null
          : (
              sum: back.sum?.forShare(
                paid,
                of: Money.sum([
                  for (final part in parts) part.amount,
                ], currency),
              ),
              last: back.last,
              withoutRate: back.withoutRate,
            ),
      backOn: backOn,
    );
  }

  /// What has no known amount: the purchase, or repayments of it.
  List<String> get _unknown => [if (!isKnown) id, ...?repaid?.withoutRate];
}

/// The leg of a transfer between two currencies that is in this one.
final class MonthMove {
  const new({
    required this.id,
    required this.day,
    required this.money,
    required this.other,
  });

  final String id;
  final Day day;

  /// Below zero when it left.
  final Money money;

  /// The currency of the other leg.
  final Currency other;
}

/// What only corrected the balance of an account (`ENG-043` rule 2), below zero
/// when it lowered it.
typedef MonthCorrection = ({String id, Day day, Money money});

/// What the difference of a month says in a word.
enum MonthVerdict { saved, aboutEven, moreOut, nothingCameIn }

/// What came in, what went out, and what is left of it.
final class MonthFigures {
  const new(
    this.moneyIn,
    this.moneyOut, {
    this.unknown = const {},
    this.estimated = const {},
  });

  final Money moneyIn;

  /// The entries that are not in them, for want of a rate.
  final Set<String> unknown;

  /// Those in them whose amount may still move with a rate.
  final Set<String> estimated;

  /// Whether every amount of the month is known.
  bool get isWhole => unknown.isEmpty;

  /// Above zero. Below when more was given back than spent.
  final Money moneyOut;

  Money get difference => moneyIn - moneyOut;

  /// For a month that is over (`ENG-029` rule 5). Null when there is nothing to
  /// say.
  MonthVerdict? get verdict {
    if (moneyIn.isZero) {
      // Something came in, perhaps, whose amount waits for a rate.
      return moneyOut.minor > 0 && isWhole ? MonthVerdict.nothingCameIn : null;
    }
    final gap = BigInt.from(difference.minor);
    final isEven =
        gap == BigInt.zero ||
        gap.abs() * BigInt.from(50) <= BigInt.from(moneyIn.minor);
    if (isEven) return MonthVerdict.aboutEven;
    return gap.isNegative ? MonthVerdict.moreOut : MonthVerdict.saved;
  }
}

/// The figures of a month that open their entries.
enum MonthSide {
  moneyIn,
  moneyOut,
  occasional,
  paidFor,
  wentTo,
  cameFrom,
  unexplained,
  unknown,
}

/// One figure of a month: what the list it opens is asked for.
final class MonthFigure {
  const new({
    required this.month,
    required this.until,
    required this.currency,
    required this.side,
    this.other,
    this.personId,
    this.isWithoutOccasional = false,
  });

  final Month month;

  /// The last day that counts: today, in the month that runs.
  final Day until;
  final Currency currency;
  final MonthSide side;

  /// The other currency of what went or came.
  final Currency? other;

  /// Whom it was paid for. Null for what has no name.
  final String? personId;

  /// The money out of a view that leaves the occasional expenses out.
  final bool isWithoutOccasional;

  /// The same figure, up to another last day.
  MonthFigure upTo(Day until) => MonthFigure(
    month: month,
    until: until,
    currency: currency,
    side: side,
    other: other,
    personId: personId,
    isWithoutOccasional: isWithoutOccasional,
  );

  Object get _all => (
    month, until, currency.code, side, other?.code, personId, //
    isWithoutOccasional,
  );

  @override
  bool operator ==(Object other) => other is MonthFigure && other._all == _all;

  @override
  int get hashCode => _all.hashCode;
}

/// What went to another currency, or came from it.
typedef MonthMoved = ({Currency other, Money money, Set<String> ids});

/// The result of a month in one currency (`ENG-029`).
final class MonthResult {
  const new _({
    required this.month,
    required this.currency,
    required this.all,
    required this.occasional,
    required this.occasionalPaidBack,
    required this.paidBack,
    required this.beyond,
    required this.wentTo,
    required this.cameFrom,
    required this.unexplained,
    required this._paidFor,
    required this._estimated,
    required this._ids,
    required this._idsFor,
  });

  final Month month;
  final Currency currency;
  final MonthFigures all;

  /// How much of the money out was occasional.
  final Money occasional;

  /// The part of [paidBack] that came back for occasional expenses.
  final Money occasionalPaidBack;

  /// What came back for the purchases of the month: the money out is already
  /// without it.
  final Money paidBack;

  /// What came back beyond a purchase: the money in holds it.
  final Money beyond;

  /// In the order of the codes, like [cameFrom].
  final List<MonthMoved> wentTo;
  final List<MonthMoved> cameFrom;

  /// What corrected a balance and nobody can explain: what raised it less what
  /// lowered it. It is in no other figure.
  final Money unexplained;

  /// The money out by whom it was paid for (`ENG-038`).
  final Map<String?, Money> _paidFor;

  final Set<String> _estimated;

  final Map<MonthSide, Set<String>> _ids;
  final Map<String?, Set<String>> _idsFor;

  /// Whether a balance was corrected, even for nothing in all.
  bool get hasUnexplained => _idsOf(MonthSide.unexplained, null).isNotEmpty;

  /// The figures as they would be without the occasional expenses.
  MonthFigures get withoutOccasional => MonthFigures(
    all.moneyIn,
    all.moneyOut - occasional,
    unknown: all.unknown,
    estimated: all.estimated,
  );

  /// What was noted for one person, or for nobody.
  Money outFor(String? personId) => _paidFor[personId] ?? Money.zero(currency);

  /// How many entries may still move with a rate.
  int get estimated => _estimated.length;

  /// Whether an expense of the month is occasional, even one that came back
  /// whole and counts for nothing.
  bool get hasOccasional => _idsOf(MonthSide.occasional, null).isNotEmpty;

  /// What was taken off the money out of one view.
  Money paidBackIn({required bool isWithoutOccasional}) =>
      isWithoutOccasional ? paidBack - occasionalPaidBack : paidBack;

  /// How many entries of one view may still move with a rate.
  int estimatedIn({required bool isWithoutOccasional}) => isWithoutOccasional
      ? _estimated
            .difference(_idsOf(MonthSide.occasional, null))
            .union(_estimated.intersection(_idsOf(MonthSide.moneyIn, null)))
            .length
      : estimated;

  /// How many entries have no known amount, and are in no figure.
  int get unknown => unknownIds.length;

  /// One that came back without a rate is there in each month it changes.
  Set<String> get unknownIds => _idsOf(MonthSide.unknown, null);

  /// The entries behind a [figure] of this month.
  Set<String> behind(MonthFigure figure) {
    if (figure.side == MonthSide.paidFor) {
      return _idsFor[figure.personId] ?? const {};
    }
    final ids = _idsOf(figure.side, figure.other);
    return figure.side == MonthSide.moneyOut && figure.isWithoutOccasional
        ? ids.difference(_idsOf(MonthSide.occasional, null))
        : ids;
  }

  Set<String> _idsOf(MonthSide side, Currency? other) => switch (side) {
    MonthSide.wentTo || MonthSide.cameFrom => {
      for (final moved in side == MonthSide.wentTo ? wentTo : cameFrom)
        if (moved.other.code == other?.code) ...moved.ids,
    },
    _ => _ids[side] ?? const {},
  };
}

/// What was noted for each of the [names], even nothing, the largest first,
/// then what has no name (`ENG-038`). The sums add up to the money out.
List<({String? personId, Money paid})> paidFor(
  MonthResult? result,
  Map<String, String> names,
  Currency currency,
) {
  final paid = {...?result?._paidFor};
  final rest = paid.remove(null);
  return [
      for (final id in {...names.keys, ...paid.keys})
        (personId: id, paid: paid[id] ?? Money.zero(currency)),
    ]
    ..sort((a, b) {
      final bySum = b.paid.minor.compareTo(a.paid.minor);
      if (bySum != 0) return bySum;
      String name(String? id) => foldName(names[id] ?? '');
      return name(a.personId).compareTo(name(b.personId));
    })
    ..add((personId: null, paid: rest ?? Money.zero(currency)));
}

/// The results of the months [from] a day [until] another, both included, by
/// month and code of currency. A month without an entry has none.
Map<(Month, String), MonthResult> monthResults(
  Iterable<MonthEntry> entries,
  Iterable<MonthMove> moves, {
  required Day from,
  required Day until,
  Iterable<MonthCorrection> corrections = const [],
}) => {
  for (final MapEntry(key: (month, code), value: sum) in _sums(
    entries,
    moves,
    from: from,
    until: until,
    keyOf: Month.of,
    corrections: corrections,
  ).entries)
    (month, code): sum.of(month),
};

/// The same for each day: what came in and what went out (`ENG-037` rule 1).
/// What came back beyond a purchase in what was [told] before counts once.
Map<(Day, String), MonthFigures> dayFigures(
  Iterable<MonthEntry> entries, {
  required Day from,
  required Day until,
  Iterable<MonthEntry> told = const [],
}) => {
  for (final MapEntry(:key, value: sum) in _sums(
    entries,
    const [],
    from: from,
    until: until,
    keyOf: (day) => day,
    told: {
      for (final entry in told)
        if (entry.repaid?.sum case final sum? when !sum.beyond.isZero)
          entry.id: sum.beyond,
    },
  ).entries)
    key: sum.all,
};

Map<(K, String), _Sums> _sums<K>(
  Iterable<MonthEntry> entries,
  Iterable<MonthMove> moves, {
  required Day from,
  required Day until,
  required K Function(Day day) keyOf,
  Map<String, Money> told = const {},
  Iterable<MonthCorrection> corrections = const [],
}) {
  final sums = <(K, String), _Sums>{};
  _Sums? on(Day day, Currency currency) => day < from || day > until
      ? null
      : sums[(keyOf(day), currency.code)] ??= _Sums(currency);

  for (final entry in entries) {
    on(entry.day, entry.currency)?.add(entry);
    // Until every amount is known, nobody can tell what was beyond the
    // purchase, nor of which day.
    for (final day in entry._unknown.isEmpty ? const <Day>[] : entry.backOn) {
      on(day, entry.currency)?.addUnknown(entry);
    }
    // What came back beyond the purchase is money in, on the day of the last
    // of it.
    if (entry.repaid
        case (:final sum?, last: (:final id, :final day), withoutRate: _)
        when !sum.beyond.isZero) {
      final rest = switch (told[entry.id]) {
        final before? => sum.beyond - before,
        null => sum.beyond,
      };
      if (!rest.isZero) {
        on(
          day,
          entry.currency,
        )?.addBeyond(rest, id, isEstimated: sum.isEstimated);
      }
    }
  }
  for (final move in moves) {
    on(move.day, move.money.currency)?.addMove(move);
  }
  for (final one in corrections) {
    on(one.day, one.money.currency)?.addCorrection(one);
  }
  return sums;
}

final class _Sums {
  new(this._currency);

  final Currency _currency;
  late Money _in = _none;
  late Money _out = _none;
  late Money _occasional = _none;
  late Money _occasionalBack = _none;
  late Money _paidBack = _none;
  late Money _beyond = _none;
  late Money _unexplained = _none;
  final _ids = <MonthSide, Set<String>>{};
  final _paidFor = <String?, Money>{};
  final _idsFor = <String?, Set<String>>{};
  final _estimated = <String>{};
  final _moved = <(MonthSide, String), MonthMoved>{};

  Money get _none => Money.zero(_currency);

  void _behind(MonthSide side, String id) => (_ids[side] ??= {}).add(id);

  void add(MonthEntry entry) {
    addUnknown(entry);
    if (!entry.isKnown) return;
    final repaid = entry.repaid?.sum;
    final paid = [for (final part in entry.parts) part.amount];
    final cost = repaid == null ? paid : lessBack(paid, repaid.back);
    var isCounted = false;
    for (final (index, part) in entry.parts.indexed) {
      final MonthPart(:amount, :kind, :personId) = part;
      switch (kind ??
          (entry.isOut ? CategoryKind.expense : CategoryKind.income)) {
        case CategoryKind.income:
          _in += cost[index];
          _behind(MonthSide.moneyIn, entry.id);
        case CategoryKind.expense:
          _out -= cost[index];
          _paidBack += cost[index] - amount;
          _behind(MonthSide.moneyOut, entry.id);
          _paidFor[personId] = (_paidFor[personId] ?? _none) - cost[index];
          (_idsFor[personId] ??= {}).add(entry.id);
          if (entry.isOccasional) {
            _occasional -= cost[index];
            _occasionalBack += cost[index] - amount;
            _behind(MonthSide.occasional, entry.id);
          }
        case CategoryKind.transfer:
          continue;
      }
      isCounted = true;
    }
    if (isCounted && (entry.isEstimated || (repaid?.isEstimated ?? false))) {
      _estimated.add(entry.id);
    }
  }

  void addUnknown(MonthEntry entry) {
    for (final id in entry._unknown) {
      _behind(MonthSide.unknown, id);
    }
  }

  void addBeyond(Money beyond, String id, {required bool isEstimated}) {
    _in += beyond;
    _beyond += beyond;
    _behind(MonthSide.moneyIn, id);
    if (isEstimated) _estimated.add(id);
  }

  void addMove(MonthMove move) {
    final side = move.money.isNegative ? MonthSide.wentTo : MonthSide.cameFrom;
    final held = _moved[(side, move.other.code)];
    _moved[(side, move.other.code)] = (
      other: move.other,
      money: (held?.money ?? _none) + move.money.abs(),
      ids: {...?held?.ids, move.id},
    );
  }

  void addCorrection(MonthCorrection one) {
    _unexplained += one.money;
    _behind(MonthSide.unexplained, one.id);
  }

  List<MonthMoved> _of(MonthSide side) => [
    for (final MapEntry(key: (on, _), :value) in _moved.entries)
      if (on == side) value,
  ]..sort((a, b) => a.other.code.compareTo(b.other.code));

  MonthFigures get all => MonthFigures(
    _in,
    _out,
    unknown: _ids[MonthSide.unknown] ?? const {},
    estimated: _estimated,
  );

  MonthResult of(Month month) => MonthResult._(
    month: month,
    currency: _currency,
    all: all,
    occasional: _occasional,
    occasionalPaidBack: _occasionalBack,
    paidBack: _paidBack,
    beyond: _beyond,
    wentTo: _of(MonthSide.wentTo),
    cameFrom: _of(MonthSide.cameFrom),
    unexplained: _unexplained,
    paidFor: _paidFor,
    estimated: _estimated,
    ids: _ids,
    idsFor: _idsFor,
  );
}

/// How many of [steps] a bar takes that shows [part] beside the [longest] one.
/// What is above zero is never too short to be seen.
int barOf(Money part, Money longest, {required int steps}) {
  if (part.minor <= 0 || longest.minor <= 0) return 0;
  final length =
      BigInt.from(part.minor) *
      BigInt.from(steps) ~/
      BigInt.from(longest.minor);
  return length == BigInt.zero ? 1 : length.toInt();
}
