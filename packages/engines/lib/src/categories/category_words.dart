import 'package:engines/src/imports/bank_label.dart';
import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/ledger/names.dart';

/// How often a word went with each category, by word then by category.
typedef WordHits = Map<String, Map<String, int>>;

/// A category that the words of a label point to.
final class CategoryChoice {
  const new({
    required this.categoryId,
    required this.basisPoints,
    required this.words,
  });

  final String categoryId;

  /// Its share among all that the words point to.
  final int basisPoints;

  /// The words behind it, which answer "why this category?".
  final Set<String> words;
}

/// What the words of a label say (`ENG-026`).
final class WordsAnswer {
  const new({
    required this.choices,
    required this.isSure,
    required this.source,
  });

  /// Up to three, the most likely first.
  final List<CategoryChoice> choices;

  /// Whether the first one may be applied. Otherwise they are only offered.
  final bool isSure;

  /// Whose word it is: the user's own history, or the list of the app.
  final CategorySource source;
}

/// Words that every shop may have on its line. The words that tell two entries
/// apart (`placeWords`) are another list: a change of that one would change
/// what the guard knows.
const _stopWords = {
  'ACHAT', 'AUX', 'AVEC', 'BANCAIRE', 'CARD', 'CARTE', 'CHEZ', 'CHEQUE', //
  'DES', 'EMIS', 'EUR', 'EUROPE', 'FACTURE', 'FRANCE', 'INSTANTANE', 'LES',
  'LTD', 'PAIEMENT', 'PAR', 'PAYMENT', 'POUR', 'PRELEVEMENT', 'PRLV',
  'PURCHASE', 'RECU', 'SARL', 'SAS', 'SEPA', 'SUR', 'THE', 'TND', 'TUNISIE',
  'VIR', 'VIREMENT', //
};

final _notInWord = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
final _letter = RegExp(r'\p{L}', unicode: true);

/// The words of a label that can say what was bought (`ENG-026` rule 1).
Set<String> categoryWords(String label) => {
  for (final word in foldName(
    cleanLabel(label),
  ).toUpperCase().split(_notInWord))
    if (_letter.allMatches(word).length >= 3 && !_stopWords.contains(word))
      word,
};

const _fewestHits = 2;
const _mostCategories = 5;
const _floor = 6000;
const _floorHits = 3;
const _starterShare = 5000;
const _offered = 3;

/// Which categories [words] point to, by what the user confirmed before, then
/// by the [starter] list of the app.
///
/// For a line of a receipt, [lines] holds what its words were moved to. A word
/// that is not in it is looked up in [labels].
///
/// A category that is not [isOpen] is never an answer. It keeps its share all
/// the same: the next one is no surer because the user archived the first.
WordsAnswer askWords(
  Set<String> words, {
  required WordHits labels,
  WordHits lines = const {},
  Map<String, Set<String>> starter = const {},
  bool Function(String categoryId) isOpen = _isAny,
}) {
  final counted = {
    for (final word in words)
      if (_held(lines[word]) ?? _held(labels[word]) case final hits?
          when _sum(hits.values) >= _fewestHits)
        word: hits,
  };
  if (counted.isEmpty) return _askStarter(words, starter, isOpen);
  // One that is everywhere tells nothing, and the list knows no better.
  counted.removeWhere((_, hits) => hits.length > _mostCategories);
  return counted.isEmpty ? _nothing : _askHistory(counted, isOpen);
}

bool _isAny(String categoryId) => true;

const _nothing = WordsAnswer(
  choices: [],
  isSure: false,
  source: CategorySource.none,
);

Map<String, int>? _held(Map<String, int>? hits) {
  final held = {
    for (final MapEntry(:key, :value) in (hits ?? const {}).entries)
      if (value > 0) key: value,
  };
  return held.isEmpty ? null : held;
}

int _sum(Iterable<int> hits) => hits.fold(0, (sum, one) => sum + one);

/// A word gives one point, shared between its categories (rules 3 to 5).
WordsAnswer _askHistory(
  Map<String, Map<String, int>> counted,
  bool Function(String categoryId) isOpen,
) {
  // In fractions of the product of the totals, no share is rounded on its way.
  final whole = counted.values.fold(
    BigInt.one,
    (product, hits) => product * BigInt.from(_sum(hits.values)),
  );
  final found = <String, ({BigInt score, int hits, Set<String> words})>{};
  for (final MapEntry(key: word, value: hits) in counted.entries) {
    final part = whole ~/ BigInt.from(_sum(hits.values));
    for (final MapEntry(key: category, value: count) in hits.entries) {
      final before = found[category];
      found[category] = (
        score: (before?.score ?? BigInt.zero) + part * BigInt.from(count),
        hits: (before?.hits ?? 0) + count,
        words: {...?before?.words, word},
      );
    }
  }
  final ranked = found.entries.toList()
    ..sort((a, b) {
      final score = b.value.score.compareTo(a.value.score);
      if (score != 0) return score;
      final hits = b.value.hits.compareTo(a.value.hits);
      return hits != 0 ? hits : a.key.compareTo(b.key);
    });
  final all = whole * BigInt.from(counted.length);
  final choices = [
    for (final MapEntry(key: category, :value)
        in ranked.where((one) => isOpen(one.key)).take(_offered))
      CategoryChoice(
        categoryId: category,
        // To the nearest: two equal parts of three are 3333 each.
        basisPoints:
            ((value.score * BigInt.from(20000) + all) ~/ (all * BigInt.two))
                .toInt(),
        words: value.words,
      ),
  ];
  return WordsAnswer(
    choices: choices,
    isSure:
        isOpen(ranked.first.key) &&
        ranked.first.value.score * BigInt.from(10000) >=
            all * BigInt.from(_floor) &&
        ranked.first.value.hits >= _floorHits,
    source: CategorySource.words,
  );
}

/// The list knows no numbers: it is sure when all its words agree (rule 6).
WordsAnswer _askStarter(
  Set<String> words,
  Map<String, Set<String>> starter,
  bool Function(String categoryId) isOpen,
) {
  final found = <String, Set<String>>{};
  for (final word in words) {
    for (final category in starter[word] ?? const <String>{}) {
      if (isOpen(category)) (found[category] ??= {}).add(word);
    }
  }
  // Those with the most words first, then in the order of the label.
  final ranked = found.entries.indexed.toList()
    ..sort((a, b) {
      final words = b.$2.value.length.compareTo(a.$2.value.length);
      return words != 0 ? words : a.$1.compareTo(b.$1);
    });
  return WordsAnswer(
    choices: [
      for (final (_, MapEntry(:key, :value)) in ranked.take(_offered))
        CategoryChoice(
          categoryId: key,
          basisPoints: _starterShare,
          words: value,
        ),
    ],
    isSure: found.length == 1,
    source: found.isEmpty ? CategorySource.none : CategorySource.starter,
  );
}
