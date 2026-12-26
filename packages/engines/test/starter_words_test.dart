import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// The list of words that comes with the app (`ENG-026` rule 6).
void main() {
  final all = [
    for (final pack in starterWords.values)
      for (final MapEntry(:key, value: words) in pack.entries)
        for (final word in words) (word: word, key: key),
  ];

  test('each pack has words', () {
    expect(starterWords.keys, StarterPack.values);
    for (final pack in starterWords.values) {
      expect(pack.values, everyElement(isNotEmpty));
    }
  });

  test('each category is one that the user starts with, and no group', () {
    final known = {
      for (final group in startingCategories)
        for (final one in group.categories)
          if (one.system == null) one.key,
    };
    expect({for (final one in all) one.key}.difference(known), isEmpty);
  });

  test('each word is what a label is cut into', () {
    expect([
      for (final (:word, key: _) in all)
        if (categoryWords(word).singleOrNull != word) word,
    ], isEmpty);
    // The way banks write it, too.
    expect([
      for (final (:word, key: _) in all)
        if (!categoryWords('CB $word 12/12 PARIS').contains(word)) word,
    ], isEmpty);
  });

  test('a word is there once: under two categories it would say nothing', () {
    final words = [for (final one in all) one.word];
    expect(words.toSet(), hasLength(words.length));
    expect(starterCategories, hasLength(words.length));
    expect(starterCategories['PHARMACIE'], 'health.pharmacy');
  });

  test('a label that means something else says nothing wrong', () {
    String? said(String label) =>
        {for (final word in categoryWords(label)) ?starterCategories[word]}
            .singleOrNull;
    for (final label in [
      'UBER EATS PARIS', 'DR PICARD', 'HOTEL DE VILLE', //
      'STATION TOTAL AUTOROUTE A6',
    ]) {
      expect(said(label), isNull, reason: label);
    }
    expect(said('PARKING HOTEL DE VILLE'), 'transport.parking_and_tolls');
  });

  test('a word that means something else is not in it', () {
    for (final word in ['TOTAL', 'MARCHE', 'ORANGE', 'FREE', 'CASINO']) {
      expect(starterCategories, isNot(contains(word)));
    }
  });
}
