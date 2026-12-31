import 'package:engines/src/ledger/expiry_rule.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';
import 'package:engines/src/time/holidays.dart';

/// What happens beyond a limit: the entry is stopped, or another account pays
/// the rest.
enum BeyondLimit { stop, rest }

/// Why an account does not pay all of an amount.
enum LimitReason { weekday, holiday, dayMost, balance }

/// What an account pays of an amount, and what is left for another one.
typedef LimitShare = ({Money share, Money rest, LimitReason? reason});

/// How much an account pays in a day, on which days it pays nothing
/// (`LED-014`), where its money works, and until when (`LED-015`).
final class AccountLimits {
  const new({
    required this.beyond,
    this.dayMostMinor,
    this.closedWeekdays = const {},
    this.holidaysOf,
    this.restAccountId,
    this.onlyAt,
    this.expiry,
  });

  /// In minor units of the currency of the account, above zero. Null without a
  /// most.
  final int? dayMostMinor;

  /// 1 for Monday to 7 for Sunday.
  final Set<int> closedWeekdays;

  /// One of [holidayCountries]. Null when public holidays change nothing.
  final String? holidaysOf;
  final BeyondLimit beyond;

  /// Set exactly when [beyond] is [BeyondLimit.rest].
  final String? restAccountId;

  /// The only places where its money works, as the user writes them: a label,
  /// that judges no shop. Null when it works everywhere.
  final String? onlyAt;

  /// Until when what arrives can be used. It stops no purchase.
  final ExpiryRule? expiry;

  Object get _all => (
    dayMostMinor,
    ([...closedWeekdays]..sort()).join(','),
    holidaysOf,
    beyond,
    restAccountId,
    onlyAt,
    expiry,
  );

  @override
  bool operator ==(Object other) =>
      other is AccountLimits && other._all == _all;

  @override
  int get hashCode => _all.hashCode;

  /// Why nothing is paid on [day] at all.
  LimitReason? closedOn(Day day) {
    if (closedWeekdays.contains(day.weekday)) return .weekday;
    final country = holidaysOf;
    if (country != null && isHoliday(day, country)) return .holiday;
    return null;
  }

  /// What the account still pays on [day], when its purchases of that day took
  /// [spent] from it, zero or more. Null when nothing limits it.
  Money? leftOn(Day day, {required Money spent}) {
    final nothing = Money.zero(spent.currency);
    if (closedOn(day) != null) return nothing;
    final most = dayMostMinor;
    if (most == null) return null;
    final left = Money(most, spent.currency) - spent;
    return left < nothing ? nothing : left;
  }

  /// What the account pays of [amount], above zero (`ENG-033`). [balance] is
  /// what it holds on that day, when that is known: it counts only when another
  /// account pays the rest, or where nobody lends.
  LimitShare shareOf(
    Money amount, {
    required Day day,
    required Money spent,
    Money? balance,
  }) {
    final nothing = Money.zero(amount.currency);
    final left = leftOn(day, spent: spent);
    var share = amount;
    LimitReason? reason;
    if (left != null && left < share) {
      share = left;
      reason = closedOn(day) ?? .dayMost;
    }
    if ((beyond == .rest || onlyAt != null) && balance != null) {
      final held = balance < nothing ? nothing : balance;
      if (held < share) (share, reason) = (held, .balance);
    }
    return (share: share, rest: amount - share, reason: reason);
  }
}
