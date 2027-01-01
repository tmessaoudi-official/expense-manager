import 'package:engines/src/money/money.dart';
import 'package:engines/src/moving/former_ledger.dart';
import 'package:engines/src/moving/former_names.dart';
import 'package:engines/src/moving/former_reading.dart';
import 'package:engines/src/moving/moving_categories.dart';
import 'package:engines/src/moving/moving_choices.dart';
import 'package:engines/src/moving/moving_proposals.dart';
import 'package:engines/src/series/recurrence.dart';
import 'package:engines/src/time/day.dart';

/// A payment as it will be written.
final class MovingPayment {
  const new({
    required this.payment,
    required this.target,
    required this.formerCategory,
    required this.isToReview,
    this.person,
    this.event,
    this.isGift = false,
  });

  final FormerPayment payment;

  /// A loan stays one where nobody is named: its [person] is null, and it is
  /// neither spending nor income all the same.
  final MovingTarget target;

  /// "Group › Name" in the other app; null when it had none.
  final String? formerCategory;
  final bool isToReview;

  /// Whom it was lent to, or for whom it was paid. Never on an income.
  final String? person;

  /// Its place among the events of the choices.
  final int? event;

  /// It stood among the loans, and was given or received for good.
  final bool isGift;
}

/// A repeating entry as it will be written.
final class MovingRepeat {
  const new({
    required this.repeat,
    required this.amount,
    required this.target,
    required this.recurrence,
    required this.first,
  });

  final FormerRepeat repeat;

  /// Above zero.
  final Money amount;
  final MovingTarget target;
  final Recurrence recurrence;

  /// Its first date here, never before the day of the import: what was due
  /// before it is in the rows.
  final Day first;
}

/// When something of the pace [pace] comes back, that is next due on [next].
Recurrence formerRecurrence(FormerPace pace, Day next) => switch (pace) {
  .weekly => Weekly(weekdays: [next.weekday]),
  .everyFourWeeks => Weekly(weekdays: [next.weekday], every: 4),
  .monthly => Monthly(day: next.day),
  .everySixMonths => Monthly(day: next.day, every: 6),
  .yearly => Yearly(month: next.month, day: next.day),
};

/// One text of an old category: what was written beside it, how often, and
/// what it comes to, by currency.
typedef FormerText = ({
  String key,
  String text,
  int count,
  Map<String, Money> totals,
  MovingTarget target,
});

/// Everything that an import writes, from the file and the user's answers.
final class MovingPlan {
  const new({
    required this.payments,
    required this.moves,
    required this.corrections,
    required this.balances,
    required this.owed,
    this.repeats = const [],
  });

  final List<MovingPayment> payments;
  final List<FormerMove> moves;

  /// What the user's own count of an account adds to its rows, where it does
  /// not agree with them.
  final Map<String, Money> corrections;

  /// What each old account must hold once all is written, [corrections]
  /// included.
  final Map<String, Money> balances;

  /// What is between the user and each person who is not settled, by name then
  /// currency: above zero, they owe the user. Nobody's is under an empty name.
  final Map<String, Map<String, Money>> owed;
  final List<MovingRepeat> repeats;
}

/// Where gifts that stood among loans go: categories that are here.
typedef GiftTargets = ({MovingTarget given, MovingTarget received});

/// What the proposals and the answers make together.
final class Mover {
  new({
    required FormerLedger former,
    required FormerReading reading,
    required List<CategoryProposal> proposals,
    required GiftTargets gifts,
  }) : this._(
         reading,
         gifts,
         {for (final one in former.categories) one.id: one},
         {for (final one in proposals) one.use: one},
       );

  new _(this._reading, this._gifts, this._categories, this._proposals);

  final FormerReading _reading;
  final GiftTargets _gifts;
  final Map<String, FormerCategory> _categories;
  final Map<FormerUse, CategoryProposal> _proposals;

  FormerUse useOf(FormerPayment one) => (
    categoryId: _categories.containsKey(one.row.categoryId)
        ? one.row.categoryId
        : null,
    isIncome: !one.amount.isNegative,
  );

  /// What the old category [use] becomes as a whole.
  MovingTarget ofUse(FormerUse use, MovingChoices choices) =>
      _base(use, choices);

  MovingTarget _base(FormerUse use, MovingChoices choices) =>
      choices.targets[use] ?? _proposals[use]?.target ?? const ToNothing();

  MovingTarget targetOf(FormerPayment one, MovingChoices choices) {
    // One that was there twice spends nothing more. Its amount stays in the
    // balance, which is the one of the other app.
    if (one.isCorrection || choices.takenOut.contains(one.row.id)) {
      return const ToCorrection();
    }
    final use = useOf(one);
    return choices.texts[(use: use, text: formerKey(one.row.text))] ??
        _base(use, choices);
  }

  /// The payments that stand among the loans.
  List<FormerPayment> loans(MovingChoices choices) => [
    for (final one in _reading.payments)
      if (targetOf(one, choices) is ToLoans) one,
  ];

  /// Who a loan is with, or null when nothing says it.
  String? personOf(FormerPayment one, MovingChoices choices) =>
      choices.rowPeople[one.row.id] ??
      choices.people[one.row.categoryId] ??
      (isOfPerson(one, choices)
          ? formerPersonName(_categories[one.row.categoryId]!.name)
          : null);

  /// Whether the old category of a loan is somebody. Where only one text of it
  /// is a loan, its name is that of what was bought.
  bool isOfPerson(FormerPayment one, MovingChoices choices) =>
      _base(useOf(one), choices) is ToLoans &&
      switch (_categories[one.row.categoryId]) {
        final category? => isFormerPerson(category),
        null => false,
      };

  /// The texts of the old category [use], those that come to most first.
  List<FormerText> textsOf(FormerUse use, MovingChoices choices) {
    final held = <String, List<FormerPayment>>{};
    for (final one in _reading.payments) {
      if (one.isCorrection || useOf(one) != use) continue;
      (held[formerKey(one.row.text)] ??= []).add(one);
    }
    return [
      for (final MapEntry(:key, :value) in held.entries)
        (
          key: key,
          text: value.last.row.text.trim(),
          count: value.length,
          totals: sumsOf(value),
          target: targetOf(value.last, choices),
        ),
    ]..sort((a, b) {
      final byCount = b.count.compareTo(a.count);
      return byCount != 0 ? byCount : a.key.compareTo(b.key);
    });
  }

  /// What a repeating entry becomes, by its text then its category.
  MovingTarget ofRepeat(FormerRepeat one, MovingChoices choices) {
    final use = (
      categoryId: _categories.containsKey(one.categoryId)
          ? one.categoryId
          : null,
      isIncome: one.kind == .income,
    );
    return choices.texts[(use: use, text: formerKey(one.text))] ??
        _base(use, choices);
  }

  MovingRepeat? _repeat(RepeatProposal one, MovingChoices choices, Day today) {
    if (one.fault != null || !choices.repeats.contains(one.repeat.id)) {
      return null;
    }
    final repeat = one.repeat;
    final next = one.next!;
    final recurrence = formerRecurrence(repeat.pace!, next);
    return MovingRepeat(
      repeat: repeat,
      amount: one.amount!,
      target: ofRepeat(repeat, choices),
      recurrence: recurrence,
      first: next >= today
          ? next
          : recurrence.after(today.addDays(-1), anchor: next)!,
    );
  }

  /// What [choices] make of the file on the day [today]. [repeats] are all
  /// that could be made.
  MovingPlan plan(
    MovingChoices choices, {
    required Day today,
    List<RepeatProposal> repeats = const [],
  }) {
    final eventOf = {
      for (final (at, one) in choices.events.indexed)
        for (final id in one.rowIds) id: at,
    };
    final payments = <MovingPayment>[];
    // Two spellings of one name are one person, under the one that the pages
    // show: that of their first loan.
    final names = <String, String>{};
    for (final one in loans(choices)) {
      if (personOf(one, choices) case final name?) {
        names[formerKey(name)] ??= name;
      }
    }
    final balances = _reading.balances;
    final owed = <String, Map<String, Money>>{};
    for (final one in _reading.payments) {
      final made = _made(one, choices, eventOf[one.row.id], names);
      payments.add(made);
      if (made.target is! ToLoans) continue;
      final person = made.person ?? '';
      if (!choices.stillOwed.contains(formerKey(person))) continue;
      final sums = owed[person] ??= {};
      // A loan is kept in the currency it was agreed in.
      final lent = one.original ?? one.amount;
      final code = lent.currency.code;
      sums[code] = (sums[code] ?? Money.zero(lent.currency)) - lent;
    }
    final corrections = <String, Money>{};
    for (final MapEntry(:key, :value) in choices.realBalances.entries) {
      final held = balances[key];
      if (held == null) continue;
      final counted = Money(value, held.currency);
      if (counted == held) continue;
      corrections[key] = counted - held;
      balances[key] = counted;
    }
    return MovingPlan(
      corrections: corrections,
      payments: payments,
      moves: _reading.moves,
      balances: balances,
      owed: owed,
      repeats: [for (final one in repeats) ?_repeat(one, choices, today)],
    );
  }

  MovingPayment _made(
    FormerPayment one,
    MovingChoices choices,
    int? event,
    Map<String, String> names,
  ) {
    final isOut = one.amount.isNegative;
    var target = targetOf(one, choices);
    final said = switch (target) {
      ToLoans() => personOf(one, choices),
      ToCorrection() => null,
      // What was paid for somebody, whatever it bought.
      _ when isOut => switch (_base(useOf(one), choices)) {
        ToSomeone(:final name) => name,
        _ => switch (target) {
          ToSomeone(:final name) => name,
          _ => null,
        },
      },
      _ => null,
    };
    final person = said == null ? null : names[formerKey(said)] ??= said;
    final isGift = target is ToLoans && choices.gifts.contains(one.row.id);
    if (isGift) {
      target = isOut ? _gifts.given : _gifts.received;
    }
    final isLoan = target is ToLoans;
    final text = '${one.row.text} ${one.row.memo}';
    final category = _categories[one.row.categoryId];
    final group = _categories[category?.parentId];
    return MovingPayment(
      payment: one,
      target: target,
      formerCategory: category == null
          ? null
          : [?group?.name.trim(), category.name.trim()].join(' › '),
      isToReview: formerHolds(text, formerToReviewWords),
      person: isOut || isLoan ? person : null,
      event: isLoan || target is ToCorrection ? null : event,
      isGift: isGift,
    );
  }
}
