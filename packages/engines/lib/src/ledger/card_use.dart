import 'package:engines/src/imports/bank_label.dart';
import 'package:engines/src/time/day.dart';
import 'package:engines/src/time/month.dart';

/// What must happen once in a month for an account to cost nothing
/// (`LED-018`).
enum MonthlyUse { purchase, purchaseOrWithdrawal }

/// What a payment was. A [fee] is one of the bank, whichever way it is noted.
enum UseKind { purchase, withdrawal, fee }

/// A payment of an account. What the user said of it is null when nothing was,
/// and so is its way when the bank tells none. Its name is that of the series
/// it settles, or else of the one who was paid: an answer holds for the next
/// one of the same name.
typedef CardPayment = ({
  String id,
  Day day,
  UseKind kind,
  bool? isSaidByCard,
  BankWay? way,
  String? name,
});

/// For how many days an answer holds.
const _answerDays = 365;

/// Whether what an account asks for was done in a month, and by what.
final class CardUse {
  const new _({required this.by, required this.isDone, required this.unknown});

  /// The entry that made it done. Null when it is not, or when the user said
  /// so without an entry.
  final String? by;
  final bool isDone;

  /// The purchases of the month of which it is not known whether they were paid
  /// by card, oldest first.
  final List<String> unknown;
}

/// What the [payments] of an account, each day in the order they were written,
/// and the day the user said it was done, make of a [month] (`ENG-039`).
CardUse cardUse(
  Iterable<CardPayment> payments, {
  required MonthlyUse rule,
  required Day? saidOn,
  required Month month,
  required Day today,
}) {
  String? by;
  final unknown = <String>[];
  final answers = _Answers();
  for (final one in _inOrder(payments)) {
    if (one.day > today || one.day > month.last) break;
    final isIn = one.day >= month.first;
    final isUse = switch (_kindOf(one)) {
      UseKind.fee => false,
      UseKind.withdrawal => rule == .purchaseOrWithdrawal,
      UseKind.purchase => answers.hear(one),
    };
    if (!isIn) continue;
    if (isUse == null) unknown.add(one.id);
    if (isUse ?? false) by ??= one.id;
  }
  final isSaid = saidOn != null && saidOn <= today && Month.of(saidOn) == month;
  return CardUse._(by: by, isDone: by != null || isSaid, unknown: unknown);
}

/// What the user last said, until the day [on], of a payment of that [name].
/// Null when nothing was said for a year.
bool? lastSaid(
  Iterable<CardPayment> payments, {
  required String name,
  required Day on,
}) {
  final answers = _Answers();
  for (final one in _inOrder(payments)) {
    if (one.day > on) break;
    if (_kindOf(one) == .purchase) answers.hear(one);
  }
  return answers.of(name, on);
}

/// The text of the bank has the first word: a withdrawal is one, even when it
/// was noted as an expense.
UseKind _kindOf(CardPayment one) =>
    one.kind == .purchase && one.way == .withdrawal ? .withdrawal : one.kind;

List<CardPayment> _inOrder(Iterable<CardPayment> payments) {
  final all = [for (final (index, one) in payments.indexed) (index, one)]
    ..sort(
      (a, b) => switch (a.$2.day.compareTo(b.$2.day)) {
        0 => a.$1.compareTo(b.$1),
        final days => days,
      },
    );
  return [for (final (_, one) in all) one];
}

/// The last answer for each name, as the payments are gone through.
final class _Answers {
  final _last = <String, ({Day day, bool isByCard})>{};

  bool? of(String? name, Day on) => switch (_last[name]) {
    final last? when last.day.addDays(_answerDays) >= on => last.isByCard,
    _ => null,
  };

  /// Whether a purchase was paid by card. An answer is kept for the next ones,
  /// as the bank put it right when it did.
  bool? hear(CardPayment one) {
    final said = one.isSaidByCard;
    final isByCard = switch (one.way) {
      .card => true,
      .other || .withdrawal => false,
      null => said ?? of(one.name, one.day),
    };
    if (one.name case final name? when said != null) {
      _last[name] = (day: one.day, isByCard: isByCard!);
    }
    return isByCard;
  }
}
