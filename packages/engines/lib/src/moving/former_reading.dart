import 'package:engines/src/ledger/entry.dart' show largestAmount;
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/moving/former_ledger.dart';
import 'package:engines/src/time/day.dart';

/// Why a row of the other app is not brought in. Each is listed.
enum LeftOutReason {
  /// It moved nothing.
  zero,

  /// It is dated after the day of the import.
  toCome,

  /// A transfer from an account to itself.
  sameAccount,

  /// A transfer whose other side is not in the file.
  sideMissing,
  unknownKind,
  badDay,
  badAmount,

  /// More than an entry can hold.
  tooLarge,

  /// Its account is not in the file, or not in a currency that is money.
  badAccount,
}

/// The rows come to more than can be added up: no ledger of a person does.
final class FormerTooLarge implements Exception {
  const new();
}

typedef LeftOut = ({FormerRow row, LeftOutReason reason});

/// Money that came in, went out, or only corrected a balance.
final class FormerPayment {
  const new({
    required this.row,
    required this.day,
    required this.amount,
    required this.isCorrection,
    this.original,
    this.isGap = false,
  });

  final FormerRow row;
  final Day day;

  /// Below zero when it went out, in the currency of the account.
  final Money amount;

  /// What was typed, in another currency, with the sign of [amount].
  final Money? original;
  final bool isCorrection;

  /// What the two sides of one transfer differ by, in one currency: the
  /// transfer is written for the smaller, and this beside it.
  final bool isGap;

  /// What it is, among all that is written from the file.
  String get ref => isGap ? '${row.id}:gap' : row.id;
}

/// A transfer: what left one account and what arrived on another.
final class FormerMove {
  const new({
    required this.out,
    required this.into,
    required this.day,
    required this.sent,
    required this.received,
  });

  final FormerRow out;
  final FormerRow into;
  final Day day;

  /// Both above zero, each in the currency of its account.
  final Money sent;
  final Money received;
}

/// What the rows of another app are, by the rules of `ENG-043`.
final class FormerReading {
  const new({
    required this.currencies,
    required this.payments,
    required this.moves,
    required this.leftOut,
  });

  /// The currency of each account whose currency is known.
  final Map<String, Currency> currencies;
  final List<FormerPayment> payments;
  final List<FormerMove> moves;
  final List<LeftOut> leftOut;

  /// The day of the last row that is read, or null when there is none.
  Day? get lastDay => [
    for (final one in payments) one.day,
    for (final one in moves) one.day,
  ].fold(null, (last, day) => last == null || day > last ? day : last);

  /// What each account holds, from nothing, by the rows that are read.
  Map<String, Money> get balances {
    final held = {
      for (final MapEntry(:key, :value) in currencies.entries)
        key: Money.zero(value),
    };
    for (final one in payments) {
      held[one.row.accountId] = held[one.row.accountId]! + one.amount;
    }
    for (final one in moves) {
      held[one.out.accountId] = held[one.out.accountId]! - one.sent;
      held[one.into.accountId] = held[one.into.accountId]! + one.received;
    }
    return held;
  }
}

/// Reads the rows of [former] as they stand on [today]. Throws
/// [FormerTooLarge] when their sums would not fit.
FormerReading readFormer(FormerLedger former, {required Day today}) {
  final currencies = {
    for (final account in former.accounts)
      account.id: ?_moneyOf(account.currencyCode),
  };
  final payments = <FormerPayment>[];
  final moves = <FormerMove>[];
  final leftOut = <LeftOut>[];
  final sides = <String, List<FormerRow>>{};

  for (final row in former.rows) {
    if (row.kind case .movedOut || .movedIn when row.pairId != null) {
      (sides[row.pairId!] ??= []).add(row);
      continue;
    }
    final read = _read(row, currencies, today);
    final reason = switch (row.kind) {
      .movedOut || .movedIn => LeftOutReason.sideMissing,
      _ => read.reason,
    };
    if (reason != null) {
      leftOut.add((row: row, reason: reason));
      continue;
    }
    final isOut = row.kind == .expense || row.kind == .lowered;
    Money signed(Money money) => isOut ? -money : money;
    payments.add(
      FormerPayment(
        row: row,
        day: read.day!,
        amount: signed(read.amount!),
        original: switch (_typedOf(row, read.amount!)) {
          final typed? => signed(typed),
          null => null,
        },
        isCorrection: row.kind == .lowered || row.kind == .raised,
      ),
    );
  }

  for (final two in sides.values) {
    final out = two.where((row) => row.kind == .movedOut).toList();
    final into = two.where((row) => row.kind == .movedIn).toList();
    if (out.length != 1 || into.length != 1) {
      for (final row in two) {
        leftOut.add((row: row, reason: .sideMissing));
      }
      continue;
    }
    final (from, to) = (out.single, into.single);
    final (sent, received) = (
      _read(from, currencies, today),
      _read(to, currencies, today),
    );
    // Both sides or none: half a transfer would be an expense nobody made.
    final reason =
        sent.reason ??
        received.reason ??
        (from.accountId == to.accountId ? LeftOutReason.sameAccount : null);
    if (reason != null) {
      leftOut
        ..add((row: from, reason: reason))
        ..add((row: to, reason: reason));
      continue;
    }
    var (left, arrived) = (sent.amount!, received.amount!);
    if (left.currency.code == arrived.currency.code && left != arrived) {
      // Nobody knows where the rest went: a fee, a slip. Both balances stay as
      // they were.
      final gap = arrived - left;
      payments.add(
        FormerPayment(
          row: gap.isNegative ? from : to,
          day: sent.day!,
          amount: gap,
          isCorrection: true,
          isGap: true,
        ),
      );
      if (gap.isNegative) {
        left = arrived;
      } else {
        arrived = left;
      }
    }
    moves.add(
      FormerMove(
        out: from,
        into: to,
        day: sent.day!,
        sent: left,
        received: arrived,
      ),
    );
  }
  _refuseHuge(payments, moves);
  return FormerReading(
    currencies: currencies,
    payments: payments,
    moves: moves,
    leftOut: leftOut,
  );
}

/// Every sum made later is smaller than that of all the amounts.
void _refuseHuge(List<FormerPayment> payments, List<FormerMove> moves) {
  var left = _largestSum;
  void take(Money? money) {
    left -= money?.minor.abs() ?? 0; // one currency: only how large it is
    if (left < 0) throw const FormerTooLarge();
  }

  for (final one in payments) {
    take(one.amount);
    take(one.original);
  }
  for (final one in moves) {
    take(one.sent);
    take(one.received);
  }
}

const int _largestSum = 1000 * largestAmount; // not money: how many of it

Currency? _moneyOf(String? code) => switch (Currency.tryOf(code ?? '')) {
  final currency? when currency.isAccountable => currency,
  _ => null,
};

typedef _Read = ({Day? day, Money? amount, LeftOutReason? reason});

_Read _read(FormerRow row, Map<String, Currency> currencies, Day today) {
  _Read no(LeftOutReason reason) => (day: null, amount: null, reason: reason);
  final currency = currencies[row.accountId];
  if (row.kind == null) return no(.unknownKind);
  if (currency == null) return no(.badAccount);
  final amount = formerAmount(row.amount, currency);
  if (amount == null || amount.isNegative) return no(.badAmount);
  if (amount.isZero) return no(.zero);
  if (amount.minor > largestAmount) return no(.tooLarge);
  final day = formerDay(row.day);
  if (day == null) return no(.badDay);
  if (day > today) return no(.toCome);
  return (day: day, amount: amount, reason: null);
}

/// What was typed, when it was in another currency than [amount].
Money? _typedOf(FormerRow row, Money amount) {
  final currency = _moneyOf(row.typedCurrencyCode);
  if (currency == null || currency.code == amount.currency.code) return null;
  final typed = formerAmount(row.typed ?? '', currency);
  final isRight =
      typed != null &&
      !typed.isNegative &&
      !typed.isZero &&
      typed.minor <= largestAmount;
  return isRight ? typed : null;
}
