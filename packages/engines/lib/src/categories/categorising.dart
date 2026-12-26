import 'package:engines/src/categories/category_words.dart';
import 'package:engines/src/categories/rules.dart';
import 'package:engines/src/ledger/kinds.dart';

/// What is known of a payee when a transaction of theirs comes in.
final class PayeeMemory {
  const new({this.defaultCategoryId, this.confirmed = const {}});

  final String? defaultCategoryId;

  /// How many confirmed parts of the last 12 months went to each category.
  final Map<String, int> confirmed;
}

/// Who a transaction is with and what it is for, with the reason
/// (`ENG-005`).
final class Categorised {
  const new({
    required this.source,
    required this.rules,
    this.payeeId,
    this.categoryId,
    this.confidence,
    this.words = const {},
    this.suggested = const [],
  });

  final String? payeeId;
  final String? categoryId;
  final CategorySource source;

  /// In basis points, when the app worked the category out by itself.
  final int? confidence;

  /// The words behind the category, when it came from words.
  final Set<String> words;

  /// What the words point to without being sure. Nothing of it is applied.
  final List<CategoryChoice> suggested;

  /// What the rules of the user set, the category among them.
  final RuleOutcome rules;

  /// Whether it carries the "auto" mark until the user confirms (rule 8).
  bool get isToConfirm => isGuess(source);
}

/// Whether the app worked it out by itself. A category that the user chose,
/// for this one or for all of a payee, is no guess.
bool isGuess(CategorySource source) => switch (source) {
  CategorySource.learned ||
  CategorySource.words ||
  CategorySource.starter => true,
  CategorySource.user ||
  CategorySource.rule ||
  CategorySource.payeeDefault ||
  CategorySource.imported ||
  CategorySource.none => false,
};

const _fewestConfirmed = 2;
const _shareToLearn = 7000;

/// Finds the category of a new transaction: the rules of the user, the usual
/// category of the payee, what was confirmed for that payee, then the words.
/// The first to answer wins.
///
/// [payeeId] is whose name the text of the bank is. [memoryOf] is asked about
/// the payee that is kept, which a rule may have changed, and [askTheWords]
/// only when all the others are silent. A category that is not [isOpen], that
/// the user archived, is given by none of them.
Categorised categorise(
  RuleSubject entry, {
  required String? payeeId,
  required Iterable<EntryRule> rules,
  required PayeeMemory? Function(String payeeId) memoryOf,
  required WordsAnswer Function() askTheWords,
  required bool Function(String categoryId) isOpen,
}) {
  final set = runRules(rules, entry, isOpen: isOpen);
  final payee = set.payeeId ?? payeeId;
  if (set.categoryId case final category?) {
    return Categorised(
      payeeId: payee,
      categoryId: category,
      source: CategorySource.rule,
      rules: set,
    );
  }
  final memory = payee == null ? null : memoryOf(payee);
  if (memory?.defaultCategoryId case final category? when isOpen(category)) {
    return Categorised(
      payeeId: payee,
      categoryId: category,
      source: CategorySource.payeeDefault,
      rules: set,
    );
  }
  if (_learned(memory?.confirmed ?? const {}) case (final id, final share)?
      when isOpen(id)) {
    return Categorised(
      payeeId: payee,
      categoryId: id,
      source: CategorySource.learned,
      confidence: share,
      rules: set,
    );
  }
  final answer = askTheWords();
  if (answer.isSure) {
    final first = answer.choices.first;
    return Categorised(
      payeeId: payee,
      categoryId: first.categoryId,
      source: answer.source,
      confidence: first.basisPoints,
      words: first.words,
      rules: set,
    );
  }
  return Categorised(
    payeeId: payee,
    source: CategorySource.none,
    suggested: answer.choices,
    rules: set,
  );
}

/// The category that holds enough of what was confirmed (rule 5).
(String, int)? _learned(Map<String, int> confirmed) {
  final all = confirmed.values.fold(0, (sum, count) => sum + count);
  if (all < _fewestConfirmed) return null;
  for (final MapEntry(key: id, value: count) in confirmed.entries) {
    final share = count * 10000 ~/ all;
    if (share >= _shareToLearn) return (id, share);
  }
  return null;
}

/// Whether to ask "always put this payee in this category?" (rule 9): the
/// second time the user says so by hand, and once only.
bool asksForAlways({
  required String categoryId,
  required int timesChosen,
  required String? defaultCategoryId,
  required bool wasAsked,
}) => timesChosen >= 2 && !wasAsked && defaultCategoryId != categoryId;
