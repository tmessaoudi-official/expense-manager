import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// What the answer says, as "category share words".
List<String> _said(WordsAnswer answer) => [
  for (final choice in answer.choices)
    '${choice.categoryId} ${choice.basisPoints} ${choice.words.join('+')}',
];

/// The vectors take these names once the store learns the words: 7 is about it.
void main() {
  group('a category that the user archived', () {
    test('keeps its share, and is not offered', () {
      WordsAnswer ask(Map<String, int> hits) => askWords(
        {'BOULANGERIE'},
        labels: {'BOULANGERIE': hits},
        isOpen: (id) => id != 'bakery',
      );
      final weak = ask({'bakery': 20, 'restaurants': 5});
      expect(
        [for (final one in weak.choices) (one.categoryId, one.basisPoints)],
        [('restaurants', 2000)],
      );
      expect(weak.isSure, isFalse);
      expect(ask({'bakery': 4, 'restaurants': 6}).isSure, isTrue);
      expect(ask({'bakery': 9}).choices, isEmpty);
    });

    test('is not read in the list of the app', () {
      final answer = askWords(
        {'STATION', 'SERVICE'},
        labels: const {},
        starter: {
          'STATION': {'fuel'},
          'SERVICE': {'upkeep'},
        },
        isOpen: (id) => id != 'upkeep',
      );
      expect(answer.choices.single.categoryId, 'fuel');
      expect(answer.isSure, isTrue);
    });
  });

  group('the words of a label', () {
    test('are in capitals, without accents, cut at what is no letter', () {
      expect(categoryWords("CB Café de l'Étoile-Rouge 12/03"), {
        'CAFE',
        'ETOILE',
        'ROUGE',
      });
      expect(categoryWords('صيدلية المرسى'), hasLength(2));
    });

    test('have three letters, and are no number', () {
      expect(categoryWords('BOULANGERIE DU PORT T4 AB1 A1B2C 1234'), {
        'BOULANGERIE',
        'PORT',
        'A1B2C',
      });
      expect(categoryWords('ZXQ 4471'), {'ZXQ'});
      expect(categoryWords('CAFE REF12345'), {'CAFE'});
      expect(categoryWords(''), isEmpty);
    });

    test('are not those of banks and of firms', () {
      expect(
        categoryWords('PAIEMENT CARTE ACHAT FACTURE SARL PRLV SEPA VIREMENT'),
        isEmpty,
      );
      expect(categoryWords('STATION SERVICE'), {'STATION', 'SERVICE'});
    });
  });

  group('the history of the user', () {
    test('ENG-026 vector 1: five of six are in the bakery', () {
      final answer = askWords(
        categoryWords('BOULANGERIE DU PORT'),
        labels: {
          'BOULANGERIE': {'bakery': 5, 'restaurants': 1},
        },
      );
      expect(_said(answer), [
        'bakery 8333 BOULANGERIE',
        'restaurants 1667 BOULANGERIE',
      ]);
      expect(answer.isSure, isTrue);
      expect(answer.source, CategorySource.words);
    });

    test('ENG-026 vector 2: twice is too few to apply', () {
      final answer = askWords(
        {'PRESSING'},
        labels: {
          'PRESSING': {'clothes': 2},
        },
      );
      expect(_said(answer), ['clothes 10000 PRESSING']);
      expect(answer.isSure, isFalse);
      expect(answer.source, CategorySource.words);
    });

    test('ENG-026 vector 3: a word of six categories says nothing', () {
      Map<String, int> of(int count) => {
        for (var i = 0; i < count; i++) 'c$i': 3,
      };
      expect(_said(askWords({'MARKET'}, labels: {'MARKET': of(6)})), isEmpty);
      final five = askWords({'MARKET'}, labels: {'MARKET': of(5)});
      expect(five.choices, hasLength(3));
      // It hides nothing either: the other word, and the list, still speak.
      final both = askWords(
        {'MARKET', 'PAIN'},
        labels: {
          'MARKET': of(6),
          'PAIN': {'bakery': 3},
        },
      );
      expect(_said(both), ['bakery 10000 PAIN']);
      // The user's own history spoke, and says that it cannot tell.
      final list = askWords(
        {'MARKET'},
        labels: {'MARKET': of(6)},
        starter: {
          'MARKET': {'groceries'},
        },
      );
      expect((list.source, list.isSure), (CategorySource.none, false));
      expect(list.choices, isEmpty);
    });

    test('ENG-026 vector 8: an import of 400 rows teaches at once', () {
      final answer = askWords(
        categoryWords('MONOPRIX GAMBETTA'),
        labels: {
          'MONOPRIX': {'groceries': 380, 'clothes': 20},
        },
      );
      expect(_said(answer).first, 'groceries 9500 MONOPRIX');
      expect(answer.isSure, isTrue);
    });

    test('each word weighs the same, however often it came', () {
      final answer = askWords(
        {'GRAND', 'CAFE', 'SEEN'},
        labels: {
          'GRAND': {'clothes': 90, 'restaurants': 10},
          'CAFE': {'restaurants': 3},
          // Seen once: it is not counted, neither for nor against.
          'SEEN': {'health': 1},
        },
      );
      expect(_said(answer), [
        'restaurants 5500 GRAND+CAFE',
        'clothes 4500 GRAND',
      ]);
      expect(answer.isSure, isFalse);
    });

    test('is applied from 60 % and from three hits, not before', () {
      bool isSure(int mine, int other) => askWords(
        {'MOT'},
        labels: {
          'MOT': {'a': mine, 'b': other},
        },
      ).isSure;
      expect(isSure(6, 4), isTrue);
      expect(isSure(599, 401), isFalse);
      // 59.998 % reads 6000, and is not 60 %.
      expect(isSure(29999, 20001), isFalse);
      expect(isSure(3, 0), isTrue);
      expect(isSure(2, 0), isFalse);
      // The hits of two words are added up.
      final two = askWords(
        {'MOT', 'AUTRE'},
        labels: {
          'MOT': {'a': 2},
          'AUTRE': {'a': 2},
        },
      );
      expect(two.isSure, isTrue);
    });

    test('offers three at most, and equals always in one order', () {
      final hits = {'d': 2, 'b': 2, 'c': 2, 'a': 1};
      final turned = Map.fromEntries(hits.entries.toList().reversed);
      for (final some in [hits, turned]) {
        final answer = askWords({'MOT'}, labels: {'MOT': some});
        expect(
          [for (final choice in answer.choices) choice.categoryId],
          ['b', 'c', 'd'],
        );
      }
    });

    test('of two equal shares, the one seen more often comes first', () {
      final answer = askWords(
        {'MOT', 'AUTRE'},
        labels: {
          'MOT': {'a': 2},
          'AUTRE': {'b': 3},
        },
      );
      expect(_said(answer), ['b 5000 AUTRE', 'a 5000 MOT']);
    });

    test('a category that lost its hits is not named', () {
      final answer = askWords(
        {'MOT'},
        labels: {
          'MOT': {'a': 0, 'b': 4},
        },
      );
      expect(_said(answer), ['b 10000 MOT']);
    });
  });

  group('the list of the app', () {
    const starter = {
      'PHARMACIE': {'pharmacy'},
      'STATION': {'fuel'},
      'SERVICE': {'car'},
      'ESSENCE': {'fuel'},
    };

    test('ENG-026 vector 4: it speaks when the user has no history', () {
      final answer = askWords(
        categoryWords('PHARMACIE CENTRALE'),
        labels: const {},
        starter: starter,
      );
      expect(_said(answer), ['pharmacy 5000 PHARMACIE']);
      expect(answer.isSure, isTrue);
      expect(answer.source, CategorySource.starter);
    });

    test('ENG-026 vector 5: words that disagree are only offered', () {
      final answer = askWords(
        categoryWords('STATION SERVICE'),
        labels: const {},
        starter: starter,
      );
      expect(_said(answer), ['fuel 5000 STATION', 'car 5000 SERVICE']);
      expect(answer.isSure, isFalse);
      final more = askWords(
        {'SERVICE', 'STATION', 'ESSENCE'},
        labels: const {},
        starter: starter,
      );
      expect(_said(more), ['fuel 5000 STATION+ESSENCE', 'car 5000 SERVICE']);
    });

    test('ENG-026 vector 6: the word of the user comes first', () {
      final answer = askWords(
        {'PHARMACIE'},
        labels: {
          'PHARMACIE': {'pets': 4},
        },
        starter: starter,
      );
      expect(_said(answer), ['pets 10000 PHARMACIE']);
      expect(answer.source, CategorySource.words);
    });

    test('a word seen once leaves it the floor', () {
      final answer = askWords(
        {'PHARMACIE'},
        labels: {
          'PHARMACIE': {'pets': 1},
        },
        starter: starter,
      );
      expect(answer.source, CategorySource.starter);
    });

    test('nobody knows the word: nothing is offered', () {
      final answer = askWords({'ZXQ'}, labels: const {}, starter: starter);
      expect(answer.choices, isEmpty);
      expect(answer.isSure, isFalse);
      expect(answer.source, CategorySource.none);
    });
  });

  group('the lines of a receipt', () {
    test('ENG-026 vector 9: what was moved three times goes there', () {
      final answer = askWords(
        categoryWords('COUCHES T4'),
        labels: const {},
        lines: {
          'COUCHES': {'baby': 3},
        },
      );
      expect(_said(answer), ['baby 10000 COUCHES']);
      expect(answer.isSure, isTrue);
    });

    test('are heard before labels, word by word', () {
      final answer = askWords(
        {'LAIT', 'BEBE'},
        labels: {
          'LAIT': {'groceries': 9},
          'BEBE': {'baby': 9},
        },
        lines: {
          'LAIT': {'baby': 3},
        },
      );
      expect(_said(answer), ['baby 10000 LAIT+BEBE']);
    });
  });
}
