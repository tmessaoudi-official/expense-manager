import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/ledger/names.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// What the rules of the user look at in a transaction.
final class RuleSubject {
  const new({
    required this.amount,
    required this.accountId,
    required this.day,
    required this.source,
    this.payee,
    this.description,
  });

  /// Below zero when it left the account.
  final Money amount;
  final String accountId;
  final Day day;
  final EntrySource source;
  final String? payee;

  /// The text of the bank.
  final String? description;
}

sealed class RuleCondition {
  const new();

  bool holds(RuleSubject on);
}

enum RuleText { payee, description }

enum TextMatch { equals, contains, startsWith }

/// Compared without case, accents or extra spaces.
final class TextCondition extends RuleCondition {
  const new(this.field, this.match, this.text);

  final RuleText field;
  final TextMatch match;
  final String text;

  @override
  bool holds(RuleSubject on) {
    final found = switch (field) {
      RuleText.payee => on.payee,
      RuleText.description => on.description,
    };
    final wanted = foldName(text);
    // Nothing is in every text: such a rule would take all.
    if (found == null || wanted.isEmpty) return false;
    final name = foldName(found);
    return switch (match) {
      TextMatch.equals => name == wanted,
      TextMatch.contains => name.contains(wanted),
      TextMatch.startsWith => name.startsWith(wanted),
    };
  }
}

/// How large it is, whichever way the money went. An amount of another
/// currency is neither under nor over it.
final class AmountCondition extends RuleCondition {
  const new under(Money amount) : this._(null, amount);
  const new over(Money amount) : this._(amount, null);

  /// Both ends are in it.
  const new between(this.least, this.most) : isOpen = false;

  const new _(this.least, this.most) : isOpen = true;

  final Money? least;
  final Money? most;

  /// Whether the ends themselves are left out.
  final bool isOpen;

  @override
  bool holds(RuleSubject on) {
    final size = on.amount.abs();
    bool isPast(Money end, int way) {
      if (end.currency.code != size.currency.code) return false;
      final order = size.compareTo(end) * way;
      return isOpen ? order > 0 : order >= 0;
    }

    return (least == null || isPast(least!, 1)) &&
        (most == null || isPast(most!, -1));
  }
}

final class CurrencyCondition extends RuleCondition {
  const new(this.code);

  final String code;

  @override
  bool holds(RuleSubject on) => on.amount.currency.code == code;
}

final class AccountCondition extends RuleCondition {
  const new(this.accountId);

  final String accountId;

  @override
  bool holds(RuleSubject on) => on.accountId == accountId;
}

final class SourceCondition extends RuleCondition {
  const new(this.source);

  final EntrySource source;

  @override
  bool holds(RuleSubject on) => on.source == source;
}

/// 1 is Monday.
final class WeekdayCondition extends RuleCondition {
  const new(this.weekday);

  final int weekday;

  @override
  bool holds(RuleSubject on) => on.day.weekday == weekday;
}

/// What the user wants done with some transactions. All its [conditions] must
/// hold.
final class EntryRule {
  const new({
    required this.id,
    required this.priority,
    required this.conditions,
    this.categoryId,
    this.payeeId,
    this.tags = const {},
    this.note,
    this.isExpectedBack,
    this.stops = false,
  });

  final String id;

  /// The lower runs first.
  final int priority;
  final List<RuleCondition> conditions;
  final String? categoryId;
  final String? payeeId;
  final Set<String> tags;
  final String? note;
  final bool? isExpectedBack;

  /// Whether no later rule runs once this one matched.
  final bool stops;
}

/// What the rules set. Null, or empty, is what none of them did.
final class RuleOutcome {
  const new({
    this.categoryId,
    this.categoryRuleId,
    this.payeeId,
    this.tags = const {},
    this.note,
    this.isExpectedBack,
  });

  final String? categoryId;

  /// The rule that gave the category: it answers "why this category?".
  final String? categoryRuleId;
  final String? payeeId;
  final Set<String> tags;
  final String? note;
  final bool? isExpectedBack;
}

/// Runs [rules] by priority. The first to set a field wins it (`ENG-005` rule
/// 3). All of them see the transaction as it came, not what another rule made
/// of it.
///
/// A category that is not [isOpen] is as if the rule named none.
RuleOutcome runRules(
  Iterable<EntryRule> rules,
  RuleSubject on, {
  required bool Function(String categoryId) isOpen,
}) {
  var done = const RuleOutcome();
  final ordered = rules.toList()
    ..sort((a, b) {
      final order = a.priority.compareTo(b.priority);
      return order != 0 ? order : a.id.compareTo(b.id);
    });
  for (final rule in ordered) {
    if (!rule.conditions.every((condition) => condition.holds(on))) continue;
    final category = switch (rule.categoryId) {
      final id? when isOpen(id) => id,
      _ => null,
    };
    done = RuleOutcome(
      categoryId: done.categoryId ?? category,
      categoryRuleId:
          done.categoryRuleId ?? (category == null ? null : rule.id),
      payeeId: done.payeeId ?? rule.payeeId,
      tags: done.tags.isEmpty ? rule.tags : done.tags,
      note: done.note ?? rule.note,
      isExpectedBack: done.isExpectedBack ?? rule.isExpectedBack,
    );
    if (rule.stops) break;
  }
  return done;
}
