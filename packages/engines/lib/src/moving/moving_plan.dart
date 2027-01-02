import 'package:engines/src/money/currency.dart';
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

/// Everything that an import writes, from the file and the user's answers. An
/// account goes by the old one that stands for it.
final class MovingPlan {
  const new({
    required this.payments,
    required this.moves,
    required this.accounts,
    required this.held,
    required this.owed,
    this.people = const {},
    this.typed = const {},
    this.removed = const {},
    this.later = const {},
    this.owedBefore = const {},
    this.settled = const {},
    this.repeats = const [],
    this.leftPayments = const [],
    this.leftMoves = const [],
    this.isClean = false,
  });

  final List<MovingPayment> payments;
  final List<FormerMove> moves;

  /// The old account that stands for each one that is brought in.
  final Map<String, String> accounts;

  /// What each account holds by the file.
  final Map<String, Money> held;

  /// What the user says that it holds, where it is something else.
  final Map<String, Money> typed;

  /// What the rows that are not written moved (rule 20).
  final Map<String, Money> removed;

  /// What the entries here that are later than the file moved (rule 22).
  final Map<String, Money> later;

  /// What is between the user and each person who is not settled, by name then
  /// currency: above zero, they owe the user. Nobody's is under an empty name.
  final Map<String, Map<String, Money>> owed;

  /// What was written of a person of [owed] and is settled all the same: see
  /// [MovingChoices.settledParts].
  final Map<String, Map<String, Money>> settled;

  /// The name of each person, by what in the file says that it is them: see
  /// [Mover.whoOf].
  final Map<String, String> people;

  /// The part of [owed] that no row that is written says.
  final Map<String, Map<String, Money>> owedBefore;
  final List<MovingRepeat> repeats;

  /// The rows that are not written: what is here and is one of them goes all
  /// the same.
  final List<MovingPayment> leftPayments;
  final List<FormerMove> leftMoves;

  /// Whether each account starts from what it holds, with no row.
  final bool isClean;

  /// What each account must hold once all is written.
  Map<String, Money> get balances => {
    for (final MapEntry(:key, :value) in held.entries)
      key: typed[key] ?? _with(value, later[key]),
  };

  /// What the user's own count of an account adds to its rows, where it does
  /// not agree with them.
  Map<String, Money> get corrections => {
    if (!isClean)
      for (final MapEntry(:key, :value) in typed.entries)
        if (_with(held[key]!, later[key]) case final had when had != value)
          key: value - had,
  };

  /// What each account starts with. In a clean start, all that it holds.
  Map<String, Money> get openings => isClean
      ? balances
      : {
          for (final MapEntry(:key, :value) in held.entries)
            key: removed[key] ?? Money.zero(value.currency),
        };

  static Money _with(Money held, Money? more) =>
      more == null ? held : held + more;

  /// The same, with what is here after the file.
  MovingPlan withLater(Map<String, Money> later) => MovingPlan(
    payments: payments,
    moves: moves,
    accounts: accounts,
    held: held,
    owed: owed,
    people: people,
    typed: typed,
    removed: removed,
    later: later,
    owedBefore: owedBefore,
    settled: settled,
    repeats: repeats,
    leftPayments: leftPayments,
    leftMoves: leftMoves,
    isClean: isClean,
  );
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
         {for (final one in former.accounts) one.id: one},
         {for (final one in former.categories) one.id: one},
         {for (final one in proposals) one.use: one},
       );

  new _(
    this._reading,
    this._gifts,
    this._accounts,
    this._categories,
    this._proposals,
  );

  final FormerReading _reading;
  final GiftTargets _gifts;
  final Map<String, FormerAccount> _accounts;
  final Map<String, FormerCategory> _categories;
  final Map<FormerUse, CategoryProposal> _proposals;

  /// The old account that stands for [id], or null for one that is not brought
  /// in.
  String? accountOf(String? id, MovingChoices choices) {
    if (_reading.currencies[id] == null) return null;
    final root = rootOf(id!, choices);
    final isLeft =
        choices.left.contains(root) ||
        choices.door == .clean &&
            isClosed(root, choices) &&
            !choices.taken.contains(root);
    return isLeft ? null : root;
  }

  /// The old account that stands for [id], brought in or not: another one only
  /// when they are of one currency.
  String rootOf(String id, MovingChoices choices) {
    final to = choices.rootOf(id);
    return _reading.currencies[to]?.code == _reading.currencies[id]?.code
        ? to
        : id;
  }

  /// Whether the account [root] is closed in the other app, and all that are
  /// one with it.
  bool isClosed(String root, MovingChoices choices) => _accounts.values
      .where((one) => rootOf(one.id, choices) == root)
      .every((one) => one.isClosed);

  /// Whether a repeating entry is between accounts that are brought in.
  bool canRepeat(FormerRepeat one, MovingChoices choices) {
    final from = accountOf(one.accountId, choices);
    if (from == null) return false;
    if (one.kind != .movedOut) return true;
    final to = accountOf(one.toAccountId, choices);
    return to != null && to != from;
  }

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
      _said(choices.targets[use], choices) ??
      _proposals[use]?.target ??
      const ToNothing();

  /// A category is removed from a history. A clean start has none, and would
  /// leave a debt out where nothing says so.
  static MovingTarget? _said(MovingTarget? target, MovingChoices choices) =>
      target is ToStart && choices.door == .clean ? null : target;

  MovingTarget targetOf(FormerPayment one, MovingChoices choices) {
    if (one.isCorrection) return const ToCorrection();
    final use = useOf(one);
    final target =
        _said(
          choices.texts[(use: use, text: formerKey(one.row.text))],
          choices,
        ) ??
        _base(use, choices);
    // One that was there twice spends nothing more. Its amount stays in the
    // balance, which is the one of the other app.
    return target is! ToStart && choices.takenOut.contains(one.row.id)
        ? const ToCorrection()
        : target;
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

  /// Whom [one] was lent to or paid for, and what in the file says so: its
  /// row, its old category, or its text. That stays when they are given
  /// another name. Null when it is with nobody; the name is null for a loan
  /// that names nobody.
  ({String id, String? name})? whoOf(FormerPayment one, MovingChoices choices) {
    final use = useOf(one);
    switch (targetOf(one, choices)) {
      case ToLoans():
        final name = personOf(one, choices);
        return name == null || choices.rowPeople.containsKey(one.row.id)
            ? (id: whoOfRow(one.row.id), name: name)
            : (id: 'loan:${one.row.categoryId}', name: name);
      case ToCorrection() || ToStart():
        return null;
      // What was paid for somebody, whatever it bought.
      case final target when one.amount.isNegative:
        if (_base(use, choices) case ToSomeone(:final name)) {
          return (id: whoOfUse(use), name: name);
        }
        return target is ToSomeone
            ? (
                id: whoOfText((use: use, text: formerKey(one.row.text))),
                name: target.name,
              )
            : null;
      case _:
        return null;
    }
  }

  static String whoOfRow(String rowId) => 'row:$rowId';

  static String whoOfUse(FormerUse use) => 'for:${use.categoryId ?? ''}';

  static String whoOfText(FormerTextKey key) =>
      'text:${key.use.categoryId ?? ''}:${key.text}';

  /// The [choices] with everybody called what they are [here], by [whoOf]:
  /// an import before this one wrote them, and the user may have given them
  /// another name since, or made one of two. All of them at once: one may have
  /// the former name of another. Who is not there, and was called as one that
  /// is, is that one still. Not those [except] of whom the user says since that
  /// they are somebody else.
  MovingChoices withPeopleHere(
    Map<String, String> here,
    MovingChoices choices, {
    Set<String> except = const {},
  }) {
    if (here.isEmpty) return choices;
    final said = <String, (FormerPayment, {String? name, bool isLoan})>{};
    for (final one in _reading.payments) {
      final who = whoOf(one, choices);
      if (who == null || said.containsKey(who.id)) continue;
      said[who.id] = (
        one,
        name: who.name,
        isLoan: targetOf(one, choices) is ToLoans,
      );
    }
    final names = <String, String>{};
    final now = <String, Set<String>>{};
    for (final MapEntry(key: id, value: (_, :name, isLoan: _))
        in said.entries) {
      if (except.contains(id)) continue;
      if (here[id] case final own?) {
        names[id] = own;
        if (name != null) (now[formerKey(name)] ??= {}).add(own);
      }
    }
    if (names.isEmpty) return choices;
    for (final MapEntry(key: id, value: (_, :name, isLoan: _))
        in said.entries) {
      if (names.containsKey(id) || name == null) continue;
      if (now[formerKey(name)] case final some? when some.length == 1) {
        names[id] = some.single;
      }
    }

    final people = {...choices.people};
    final rowPeople = {...choices.rowPeople};
    final targets = {...choices.targets};
    final texts = {...choices.texts};
    // What was said of them is said of the name that they have now.
    final was = <String, Set<String>>{};
    for (final MapEntry(key: id, value: (one, :name, :isLoan))
        in said.entries) {
      final own = names[id] ?? name;
      if (own == null) continue;
      if (isLoan && name != null) {
        (was[formerKey(own)] ??= {}).add(formerKey(name));
      }
      if (own == name) continue;
      final use = useOf(one);
      if (id == whoOfRow(one.row.id)) {
        rowPeople[one.row.id] = own;
      } else if (isLoan) {
        people[one.row.categoryId!] = own;
      } else if (id == whoOfUse(use)) {
        targets[use] = ToSomeone(own);
      } else {
        texts[(use: use, text: formerKey(one.row.text))] = ToSomeone(own);
      }
    }
    final old = {for (final some in was.values) ...some};
    // One of two was settled, and is no more owed for being one with the other.
    final settled = {
      for (final MapEntry(key: id, value: (_, :name, :isLoan)) in said.entries)
        if (isLoan && name != null)
          if (was[formerKey(names[id] ?? name)]!.any(
                choices.stillOwed.contains,
              ) &&
              !choices.stillOwed.contains(formerKey(name)))
            id,
    };
    Set<String> keys(Set<String> said, bool Function(Set<String> of) isSaid) =>
        {
          for (final one in said)
            if (!old.contains(one)) one,
          for (final MapEntry(:key, :value) in was.entries)
            if (isSaid(value)) key,
        };
    return choices.copyWith(
      people: people,
      rowPeople: rowPeople,
      targets: targets,
      texts: texts,
      stillOwed: keys(
        choices.stillOwed,
        (of) => of.any(choices.stillOwed.contains),
      ),
      settledParts: {...choices.settledParts, ...settled},
      leftPeople: keys(
        choices.leftPeople,
        (of) => of.every(choices.leftPeople.contains),
      ),
      owedInAll: {
        for (final MapEntry(:key, :value) in choices.owedInAll.entries)
          if (!old.contains(key)) key: value,
        // What was said of one of two is not said of both.
        for (final MapEntry(:key, :value) in was.entries)
          if (value.length == 1) key: ?choices.owedInAll[value.first],
      },
    );
  }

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
    return _said(
          choices.texts[(use: use, text: formerKey(one.text))],
          choices,
        ) ??
        _base(use, choices);
  }

  MovingRepeat? _repeat(RepeatProposal one, MovingChoices choices, Day today) {
    if (one.fault != null ||
        !choices.repeats.contains(one.repeat.id) ||
        !canRepeat(one.repeat, choices)) {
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
    // Two spellings of one name are one person, under the one that the pages
    // show: that of their first loan.
    final names = <String, String>{};
    for (final one in loans(choices)) {
      if (personOf(one, choices) case final name?) {
        names[formerKey(name)] ??= name;
      }
    }
    final accounts = {
      for (final id in _reading.currencies.keys) id: ?accountOf(id, choices),
    };
    final held = <String, Money>{};
    void add(Map<String, Money> sums, String account, Money amount) =>
        sums[account] = switch (sums[account]) {
          final sum? => sum + amount,
          null => amount,
        };
    for (final MapEntry(:key, :value) in _reading.balances.entries) {
      if (accounts[key] case final account?) add(held, account, value);
    }
    final isClean = choices.door == .clean;
    final removed = <String, Money>{};
    final owed = <String, Map<String, Money>>{};
    final owedBefore = <String, Map<String, Money>>{};
    final settled = <String, Map<String, Money>>{};
    final people = <String, String>{};
    final (made, left) = (<MovingPayment>[], <MovingPayment>[]);
    for (final one in _reading.payments) {
      final payment = _made(one, choices, eventOf[one.row.id], names);
      final account = accounts[one.row.accountId];
      // Their gifts too: nothing of somebody who is removed is written.
      final isGone =
          payment.target is ToStart ||
          targetOf(one, choices) is ToLoans &&
              choices.leftPeople.contains(
                formerKey(personOf(one, choices) ?? ''),
              );
      final isWritten = account != null && !isGone && !isClean;
      (isWritten ? made : left).add(payment);
      if (isGone && account != null) add(removed, account, one.amount);
      final who = whoOf(one, choices);
      if (who case (:final id, :final name?)) {
        people[id] = names[formerKey(name)]!;
      }
      if (isGone || payment.target is! ToLoans) continue;
      final person = payment.person ?? '';
      if (!choices.stillOwed.contains(formerKey(person))) continue;
      // A loan is kept in the currency it was agreed in.
      final lent = one.original ?? one.amount;
      if (choices.settledParts.contains(who?.id)) {
        if (isWritten) {
          add(settled[person] ??= {}, lent.currency.code, -lent);
        }
        continue;
      }
      add(owed[person] ??= {}, lent.currency.code, -lent);
      if (!isWritten) {
        add(owedBefore[person] ??= {}, lent.currency.code, -lent);
      }
    }
    final (moves, leftMoves) = (<FormerMove>[], <FormerMove>[]);
    for (final one in _reading.moves) {
      final from = accounts[one.out.accountId];
      final to = accounts[one.into.accountId];
      if (from != null && to != null && from != to) {
        (isClean ? leftMoves : moves).add(one);
        continue;
      }
      leftMoves.add(one);
      // Between two that are one, nothing moved.
      if (from == to) continue;
      if (from != null) add(removed, from, -one.sent);
      if (to != null) add(removed, to, one.received);
    }
    if (isClean) {
      for (final MapEntry(key: person, value: sums) in owed.entries) {
        final said = choices.owedInAll[formerKey(person)] ?? const {};
        for (final MapEntry(key: code, value: minor) in said.entries) {
          sums[code] = Money(minor, Currency.of(code));
        }
      }
    }
    return MovingPlan(
      payments: made,
      moves: moves,
      accounts: accounts,
      held: held,
      owed: owed,
      people: people,
      typed: {
        for (final MapEntry(:key, :value) in choices.realBalances.entries)
          if (held[key] case final sum?) key: Money(value, sum.currency),
      },
      removed: removed,
      owedBefore: isClean ? owed : owedBefore,
      settled: settled,
      repeats: [for (final one in repeats) ?_repeat(one, choices, today)],
      leftPayments: left,
      leftMoves: leftMoves,
      isClean: isClean,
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
    final said = whoOf(one, choices)?.name;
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
      event: isLoan || target is ToCorrection || target is ToStart
          ? null
          : event,
      isGift: isGift,
    );
  }
}
