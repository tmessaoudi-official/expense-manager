import 'package:engines/src/categories/category_words.dart';
import 'package:engines/src/categories/starter_words.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/moving/former_ledger.dart';
import 'package:engines/src/moving/former_names.dart';
import 'package:engines/src/moving/former_reading.dart';
import 'package:engines/src/moving/moving_choices.dart';

/// A category of the other app, for what went out or for what came in: the same
/// name may be used for both, and never means the same.
typedef FormerUse = ({String? categoryId, bool isIncome});

/// A category that is here, by whatever name the user gave it.
typedef KnownCategory = ({
  String id,
  String name,
  String? seedKey,
  bool isIncome,
});

/// Where an old category, or one text of it, goes.
sealed class MovingTarget {
  const new();
}

final class ToCategory extends MovingTarget {
  const new(this.id);

  final String id;

  @override
  bool operator ==(Object other) => other is ToCategory && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// A category made for it.
final class ToNewCategory extends MovingTarget {
  const new(this.name);

  final String name;

  @override
  bool operator ==(Object other) =>
      other is ToNewCategory && other.name == name;

  @override
  int get hashCode => name.hashCode;
}

/// Lent and borrowed: each old category below it is a person.
final class ToLoans extends MovingTarget {
  const new();
}

/// Money given to somebody: an expense, in a category with that name, for that
/// person.
final class ToSomeone extends MovingTarget {
  const new(this.name);

  final String name;

  @override
  bool operator ==(Object other) => other is ToSomeone && other.name == name;

  @override
  int get hashCode => Object.hash(ToSomeone, name);
}

/// It only corrected a balance.
final class ToCorrection extends MovingTarget {
  const new();
}

/// Removed: not written, and part of what its account starts with.
final class ToStart extends MovingTarget {
  const new();
}

/// Brought in without a category.
final class ToNothing extends MovingTarget {
  const new();
}

/// Where a proposal comes from, the surest first.
enum ProposalOrigin {
  /// The group of loans, or the name of somebody who has accounts.
  loans,
  someone,

  /// A category here has the same name.
  same,

  /// The whole name is a known one.
  name,

  /// One word of it is.
  word,

  /// The list that ENG-026 starts with.
  starter,

  /// The name of a group that says little.
  general,

  /// What its group is.
  parent,

  /// Used enough to stay a category of its own.
  own,
  none,
}

final class CategoryProposal {
  const new({
    required this.use,
    required this.name,
    required this.group,
    required this.target,
    required this.origin,
    required this.isToLookAt,
    required this.count,
    required this.totals,
  });

  final FormerUse use;
  final String name;

  /// The name of the group it is in, null for one that is in none.
  final String? group;
  final MovingTarget target;
  final ProposalOrigin origin;

  /// The user should see it: it may well be wrong.
  final bool isToLookAt;
  final int count;

  /// What it comes to, above zero, by currency.
  final Map<String, Money> totals;

  /// As the entries keep it.
  String get fullName => group == null ? name : '$group › $name';
}

const _ownCount = 10;
const _ownShare = 2;
const _wholeShare = 100; // not money: percents

/// A text of more words than this is a sentence.
const _fewWords = 3;

/// Proposes where each used category of [former] goes (`ENG-043` rule 6).
List<CategoryProposal> proposeCategories(
  FormerLedger former,
  FormerReading reading, {
  required List<KnownCategory> known,
}) => _Proposer(former, known)._all(reading);

/// Which texts say by themselves where their rows go (`ENG-043` rule 6): below
/// somebody, whatever was bought for them, and where no category was found for
/// the old one.
Map<FormerTextKey, MovingTarget> proposeTexts(
  FormerLedger former,
  FormerReading reading, {
  required List<KnownCategory> known,
  required List<CategoryProposal> proposals,
}) {
  final proposer = _Proposer(former, known);
  final open = {
    for (final one in proposals)
      if (one.target is ToSomeone || one.target is ToNothing) one.use,
  };
  final found = <FormerTextKey, MovingTarget>{};
  for (final one in reading.payments) {
    if (one.isCorrection) continue;
    final use = proposer._useOf(one);
    if (!open.contains(use)) continue;
    final target = proposer._byText(one.row.text, isIncome: use.isIncome);
    if (target != null) {
      found[(use: use, text: formerKey(one.row.text))] = target;
    }
  }
  return found;
}

typedef _Found = ({MovingTarget target, ProposalOrigin origin});

final class _Proposer {
  new(this._former, this._known)
    : _categories = {for (final one in _former.categories) one.id: one};

  final FormerLedger _former;
  final List<KnownCategory> _known;
  final Map<String, FormerCategory> _categories;

  late final Map<String, int> _accountWords = () {
    final words = <String, int>{};
    for (final account in _former.accounts) {
      for (final word in formerKey(account.name).split(' ').toSet()) {
        words[word] = (words[word] ?? 0) + 1;
      }
    }
    return words;
  }();

  FormerUse _useOf(FormerPayment one) => (
    categoryId: _categories.containsKey(one.row.categoryId)
        ? one.row.categoryId
        : null,
    isIncome: !one.amount.isNegative,
  );

  /// A word says what was bought in a few words, and nothing in a sentence; nor
  /// in what was still to be looked at.
  MovingTarget? _byText(String text, {required bool isIncome}) {
    if (formerKey(text).split(' ').length > _fewWords ||
        formerHolds(text, formerToReviewWords)) {
      return null;
    }
    return _byName(text, isIncome: isIncome)?.target;
  }

  List<CategoryProposal> _all(FormerReading reading) {
    final counts = <FormerUse, int>{};
    final totals = <FormerUse, Map<String, Money>>{};
    final all = <String, Money>{};
    for (final one in reading.payments) {
      if (one.isCorrection) continue;
      final use = _useOf(one);
      final amount = one.amount.abs();
      final code = amount.currency.code;
      counts[use] = (counts[use] ?? 0) + 1;
      final sums = totals[use] ??= {};
      sums[code] = (sums[code] ?? Money.zero(amount.currency)) + amount;
      if (use.isIncome) continue;
      all[code] = (all[code] ?? Money.zero(amount.currency)) + amount;
    }
    // A group stands for what is below it too.
    final wide = <String, ({int count, Map<String, Money> totals})>{};
    for (final MapEntry(:key, :value) in counts.entries) {
      if (_categories[key.categoryId]?.parentId case final parent?
          when !key.isIncome) {
        final had = wide[parent] ?? (count: 0, totals: const {});
        wide[parent] = (
          count: had.count + value,
          totals: _added(had.totals, totals[key]!),
        );
      }
    }
    bool isLarge(String id) {
      final use = (categoryId: id, isIncome: false);
      final below = wide[id];
      if ((counts[use] ?? 0) + (below?.count ?? 0) >= _ownCount) return true;
      final sums = _added(totals[use] ?? const {}, below?.totals ?? const {});
      return sums.entries.any(
        (one) => one.value >= all[one.key]!.share(_ownShare, _wholeShare),
      );
    }

    final proposals = [
      for (final MapEntry(key: use, value: count) in counts.entries)
        _of(use, count, totals[use]!, isLarge),
    ];
    return proposals..sort((a, b) {
      final byCount = b.count.compareTo(a.count);
      return byCount != 0 ? byCount : a.fullName.compareTo(b.fullName);
    });
  }

  Map<String, Money> _added(Map<String, Money> some, Map<String, Money> more) =>
      {
        ...some,
        for (final MapEntry(:key, :value) in more.entries)
          key: value + (some[key] ?? Money.zero(value.currency)),
      };

  CategoryProposal _of(
    FormerUse use,
    int count,
    Map<String, Money> totals,
    bool Function(String id) isLarge,
  ) {
    final category = _categories[use.categoryId];
    final parent = _categories[category?.parentId];
    final found = category == null
        ? (target: const ToNothing(), origin: ProposalOrigin.none)
        : _find(category, parent, use.isIncome, isLarge);
    final above = parent == null
        ? null
        : _byName(parent.name, isIncome: use.isIncome);
    return CategoryProposal(
      use: use,
      name: category?.name ?? '',
      group: parent?.name,
      target: found.target,
      origin: found.origin,
      // A name that its own group contradicts is no sure one: the baby's
      // things below "Health" are no childcare.
      isToLookAt: switch (found.origin) {
        .general || .parent || .own || .none => true,
        .loans || .someone || .same => false,
        .name || .word || .starter =>
          above != null && _groupOf(above.target) != _groupOf(found.target),
      },
      count: count,
      totals: totals,
    );
  }

  _Found _find(
    FormerCategory category,
    FormerCategory? parent,
    bool isIncome,
    bool Function(String id) isLarge,
  ) {
    final name = formerKey(category.name);
    final group = parent == null ? null : formerKey(parent.name);
    if (formerLoanNames.contains(name) || formerLoanNames.contains(group)) {
      return (target: const ToLoans(), origin: .loans);
    }
    if (formerBlankNames.contains(name) && !isIncome) {
      return (target: const ToNothing(), origin: .none);
    }
    // What is in "Wedding" is the wedding, be it a trip or a rent.
    final isOfEvent = parent != null && formerEventOf(parent.name) != null;
    final byName = isOfEvent
        ? null
        : _byName(category.name, isIncome: isIncome);
    if (byName == null && !isIncome && _isSomeone(name)) {
      return (target: ToSomeone(category.name.trim()), origin: .someone);
    }
    if (byName != null) return byName;
    if (parent != null) {
      if (_byName(parent.name, isIncome: isIncome) case final above?) {
        return (target: above.target, origin: .parent);
      }
      if (!isIncome && isLarge(parent.id)) {
        // A group of everything ("Bills") is no category: what is used in it
        // may be one.
        return isLarge(category.id) && !isOfEvent
            ? (target: ToNewCategory(category.name.trim()), origin: .own)
            : (target: ToNewCategory(parent.name.trim()), origin: .parent);
      }
    }
    if (isIncome) {
      return (
        target: _seeded('income.other_income') ?? const ToNothing(),
        origin: .none,
      );
    }
    return isLarge(category.id)
        ? (target: ToNewCategory(category.name.trim()), origin: .own)
        : (target: const ToNothing(), origin: .none);
  }

  /// A name that no list knows, and that two accounts hold: a person's.
  bool _isSomeone(String name) =>
      name.length >= 3 &&
      !name.contains(' ') &&
      (_accountWords[name] ?? 0) >= 2;

  /// What [name] says by itself.
  _Found? _byName(String name, {required bool isIncome}) {
    final key = formerKey(name);
    if (key.isEmpty) return null;
    for (final one in _known) {
      if (one.isIncome == isIncome && formerKey(one.name) == key) {
        return (target: ToCategory(one.id), origin: .same);
      }
    }
    final names = isIncome ? _incomeNames : _expenseNames;
    if (_seeded(names[key]) case final target?) {
      return (
        target: target,
        origin: formerGeneralNames.contains(key) ? .general : .name,
      );
    }
    // The longest known name inside it, then the first one.
    final words = key.split(' ');
    for (var length = words.length - 1; length > 0; length--) {
      for (var at = 0; at + length <= words.length; at++) {
        final part = words.sublist(at, at + length).join(' ');
        if (_seeded(names[part]) case final target?) {
          return (target: target, origin: .word);
        }
      }
    }
    if (isIncome) return null;
    final starters = {
      for (final word in categoryWords(name)) ?starterCategories[word],
    };
    return switch (starters.length == 1 ? _seeded(starters.single) : null) {
      final target? => (target: target, origin: ProposalOrigin.starter),
      null => null,
    };
  }

  ToCategory? _seeded(String? key) => key == null
      ? null
      : _known
            .where((one) => one.seedKey == key)
            .map((one) => ToCategory(one.id))
            .firstOrNull;

  String? _groupOf(MovingTarget target) => switch (target) {
    ToCategory(:final id) =>
      _known
          .where((one) => one.id == id)
          .firstOrNull
          ?.seedKey
          ?.split('.')
          .first,
    _ => null,
  };
}

final Map<String, String> _expenseNames = _byWord(formerExpenseNames);
final Map<String, String> _incomeNames = _byWord(formerIncomeNames);

Map<String, String> _byWord(Map<String, List<String>> names) => {
  for (final MapEntry(:key, :value) in names.entries)
    for (final name in value) name: key,
};
