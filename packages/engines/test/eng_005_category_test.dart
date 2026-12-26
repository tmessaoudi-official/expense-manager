import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');

RuleSubject _entry(
  int minor, {
  String? payee,
  String? text,
  Currency? currency,
  Day? day,
  EntrySource source = EntrySource.import,
}) => RuleSubject(
  amount: Money(minor, currency ?? _eur),
  accountId: 'bank',
  day: day ?? Day(2026, 12, 7),
  source: source,
  payee: payee,
  description: text,
);

EntryRule _rule(
  String id,
  List<RuleCondition> conditions, {
  int priority = 1,
  String? category,
  String? payee,
  Set<String> tags = const {},
  String? note,
  bool? isExpectedBack,
  bool stops = false,
}) => EntryRule(
  id: id,
  priority: priority,
  conditions: conditions,
  categoryId: category,
  payeeId: payee,
  tags: tags,
  note: note,
  isExpectedBack: isExpectedBack,
  stops: stops,
);

const _silent = WordsAnswer(
  choices: [],
  isSure: false,
  source: CategorySource.none,
);

Categorised _find(
  RuleSubject entry, {
  String? payeeId,
  List<EntryRule> rules = const [],
  Map<String, PayeeMemory> memories = const {},
  WordsAnswer words = _silent,
  Set<String> archived = const {},
}) => categorise(
  entry,
  payeeId: payeeId,
  rules: rules,
  memoryOf: (id) => memories[id],
  askTheWords: () => words,
  isOpen: (id) => !archived.contains(id),
);

(String?, CategorySource, int?) _said(Categorised found) =>
    (found.categoryId, found.source, found.confidence);

/// The vectors take these names once the store applies what is found: 5 is
/// about what the user says twice.
void main() {
  group('the rules of the user', () {
    final sncf = _rule('a', [
      const TextCondition(RuleText.payee, TextMatch.contains, 'SNCF'),
    ], category: 'transport');
    final small = _rule(
      'b',
      [AmountCondition.under(Money(2000, _eur))],
      priority: 2,
      category: 'coffee',
    );

    test('ENG-005 vector 2: the first by priority wins', () {
      for (final rules in [
        [sncf, small],
        [small, sncf],
      ]) {
        final found = _find(_entry(-1200, payee: 'Sncf Voyages'), rules: rules);
        expect(_said(found), ('transport', CategorySource.rule, null));
        expect(found.rules.categoryRuleId, 'a');
        expect(found.isToConfirm, isFalse);
      }
    });

    test('each field goes to the first that sets it', () {
      final found = _find(
        _entry(-1200, payee: 'SNCF'),
        rules: [
          _rule('n', [], note: 'one', tags: {'x'}),
          _rule('m', [], priority: 0, payee: 'rail', isExpectedBack: false),
          _rule(
            'z',
            [],
            priority: 2,
            category: 'c',
            payee: 'no',
            note: 'two',
            tags: {'y'},
            isExpectedBack: true,
          ),
        ],
      );
      expect(found.payeeId, 'rail');
      expect(found.categoryId, 'c');
      expect(found.rules.categoryRuleId, 'z');
      expect((found.rules.note, found.rules.isExpectedBack), ('one', false));
      expect(found.rules.tags, {'x'});
    });

    test('two of one priority always run in the same order', () {
      final (a, b) = (
        _rule('a', [], category: 'x'),
        _rule('b', [], category: 'y'),
      );
      expect(_find(_entry(-1), rules: [a, b]).categoryId, 'x');
      expect(_find(_entry(-1), rules: [b, a]).categoryId, 'x');
    });

    test('one that stops ends the run, once it matched', () {
      final last = _rule('l', [], priority: 9, category: 'late');
      final stop = _rule('s', [
        const TextCondition(RuleText.payee, TextMatch.equals, 'edf'),
      ], stops: true);
      expect(
        _find(_entry(-1, payee: 'EDF'), rules: [stop, last]).categoryId,
        isNull,
      );
      expect(
        _find(_entry(-1, payee: 'EDF GDF'), rules: [stop, last]).categoryId,
        'late',
      );
    });

    test('all its conditions must hold', () {
      final both = _rule('a', [
        const TextCondition(RuleText.payee, TextMatch.contains, 'SNCF'),
        AmountCondition.under(Money(2000, _eur)),
      ], category: 'c');
      expect(
        _find(_entry(-1200, payee: 'SNCF'), rules: [both]).categoryId,
        'c',
      );
      expect(
        _find(_entry(-9900, payee: 'SNCF'), rules: [both]).categoryId,
        isNull,
      );
    });

    test('texts are compared without case, accents or spaces', () {
      bool holds(TextMatch match, String text) => TextCondition(
        RuleText.description,
        match,
        text,
      ).holds(_entry(-1, text: 'CB CAFÉ  de la GARE'));
      expect(holds(TextMatch.contains, 'cafe de'), isTrue);
      expect(holds(TextMatch.startsWith, 'cb café'), isTrue);
      expect(holds(TextMatch.startsWith, 'cafe'), isFalse);
      expect(holds(TextMatch.equals, 'cb cafe de la gare'), isTrue);
      expect(holds(TextMatch.equals, 'cafe'), isFalse);
      expect(holds(TextMatch.contains, ' '), isFalse);
      const payee = TextCondition(RuleText.payee, TextMatch.contains, 'cafe');
      expect(payee.holds(_entry(-1, text: 'CAFE')), isFalse);
    });

    test('an amount is measured by its size, in its own currency', () {
      final (ten, twenty) = (Money(1000, _eur), Money(2000, _eur));
      bool under(int minor) =>
          AmountCondition.under(twenty).holds(_entry(minor));
      bool over(int minor) => AmountCondition.over(twenty).holds(_entry(minor));
      bool within(int minor) =>
          AmountCondition.between(ten, twenty).holds(_entry(minor));
      expect([under(-1999), under(-2000), under(1999)], [true, false, true]);
      expect(under(-50000), isFalse);
      expect([over(-2001), over(-2000), over(2001)], [true, false, true]);
      expect(
        [within(-999), within(-1000), within(-2000), within(-2001)],
        [false, true, true, false],
      );
      // 1,500 dinars is 1500 of its units, and says nothing about euros.
      final dinars = _entry(-1500, currency: Currency.of('TND'));
      expect(AmountCondition.under(twenty).holds(dinars), isFalse);
      expect(AmountCondition.over(ten).holds(dinars), isFalse);
      expect(AmountCondition.between(ten, twenty).holds(dinars), isFalse);
    });

    test('the currency, the account, the source and the day are read', () {
      final monday = _entry(-1);
      for (final (condition, holds) in <(RuleCondition, bool)>[
        (const CurrencyCondition('EUR'), true),
        (const CurrencyCondition('TND'), false),
        (const AccountCondition('bank'), true),
        (const AccountCondition('cash'), false),
        (const SourceCondition(EntrySource.import), true),
        (const SourceCondition(EntrySource.manual), false),
        (const WeekdayCondition(1), true),
        (const WeekdayCondition(2), false),
      ]) {
        expect(condition.holds(monday), holds, reason: '$condition');
      }
    });
  });

  group('the payee', () {
    test('ENG-005 vector 3: four of five confirmed teach', () {
      final found = _find(
        _entry(-1200),
        payeeId: 'p',
        memories: {
          'p': const PayeeMemory(confirmed: {'other': 1, 'groceries': 4}),
        },
      );
      expect(_said(found), ('groceries', CategorySource.learned, 8000));
      expect(found.isToConfirm, isTrue);
    });

    test('ENG-005 vector 4: two of two minds teach nothing', () {
      final found = _find(
        _entry(-1200),
        payeeId: 'p',
        memories: {
          'p': const PayeeMemory(confirmed: {'a': 1, 'b': 1}),
        },
      );
      expect(_said(found), (null, CategorySource.none, null));
      expect(found.payeeId, 'p');
      expect(found.suggested, isEmpty);
    });

    test('it takes two, and 70 %', () {
      String? of(Map<String, int> confirmed) => _find(
        _entry(-1),
        payeeId: 'p',
        memories: {'p': PayeeMemory(confirmed: confirmed)},
      ).categoryId;
      expect(of({'a': 1}), isNull);
      expect(of({'a': 2}), 'a');
      expect(of({'a': 7, 'b': 3}), 'a');
      expect(of({'a': 699, 'b': 301}), isNull);
    });

    test('ENG-005 vector 9: the usual category comes before the words', () {
      final found = _find(
        _entry(-1200, text: 'CB PHARMACIE'),
        payeeId: 'p',
        memories: {
          'p': const PayeeMemory(
            defaultCategoryId: 'pets',
            confirmed: {'a': 9},
          ),
        },
        words: const WordsAnswer(
          choices: [
            CategoryChoice(
              categoryId: 'pharmacy',
              basisPoints: 5000,
              words: {'PHARMACIE'},
            ),
          ],
          isSure: true,
          source: CategorySource.starter,
        ),
      );
      expect(_said(found), ('pets', CategorySource.payeeDefault, null));
      expect(found.isToConfirm, isFalse);
    });

    test('one that a rule names is the one remembered', () {
      final found = _find(
        _entry(-1200),
        payeeId: 'p',
        rules: [_rule('a', [], payee: 'q')],
        memories: {
          'p': const PayeeMemory(defaultCategoryId: 'no'),
          'q': const PayeeMemory(defaultCategoryId: 'yes'),
        },
      );
      expect((found.payeeId, found.categoryId), ('q', 'yes'));
    });
  });

  group('the words', () {
    WordsAnswer ask(String label, {Map<String, Set<String>>? starter}) =>
        askWords(
          categoryWords(label),
          labels: const {
            'BOULANGERIE': {'bakery': 5, 'restaurants': 1},
            'PRESSING': {'clothes': 2},
          },
          starter: starter ?? const {},
        );

    test('ENG-005 vector 6: the history of the user', () {
      final found = _find(_entry(-450), words: ask('BOULANGERIE DU PORT'));
      expect(_said(found), ('bakery', CategorySource.words, 8333));
      expect(found.words, {'BOULANGERIE'});
      expect(found.isToConfirm, isTrue);
      expect(found.suggested, isEmpty);
    });

    test('ENG-005 vector 7: the list of the app', () {
      final found = _find(
        _entry(-450),
        words: ask(
          'PHARMACIE CENTRALE',
          starter: {
            'PHARMACIE': {'pharmacy'},
          },
        ),
      );
      expect(_said(found), ('pharmacy', CategorySource.starter, 5000));
      expect(found.isToConfirm, isTrue);
    });

    test('ENG-005 vector 8: nobody knows, and nothing is offered', () {
      final found = _find(_entry(-450), words: ask('ZXQ 4471'));
      expect(_said(found), (null, CategorySource.none, null));
      expect(found.suggested, isEmpty);
    });

    test('below the floor they are offered and not applied', () {
      final found = _find(_entry(-450), words: ask('PRESSING'));
      expect(_said(found), (null, CategorySource.none, null));
      expect([for (final one in found.suggested) one.categoryId], ['clothes']);
      expect(found.isToConfirm, isFalse);
    });
  });

  test('an archived category is given by nobody', () {
    Categorised find(Set<String> archived) => _find(
      _entry(-1200),
      payeeId: 'p',
      rules: [
        _rule('a', [], category: 'first', payee: 'q', note: 'kept'),
        _rule('b', [], priority: 2, category: 'second'),
      ],
      memories: {
        'q': const PayeeMemory(
          defaultCategoryId: 'usual',
          confirmed: {'learned': 8, 'other': 2},
        ),
      },
      archived: archived,
    );
    expect(_said(find({'first'})), ('second', CategorySource.rule, null));
    expect(find({'first'}).rules.categoryRuleId, 'b');
    final left = find({'first', 'second'});
    expect(_said(left), ('usual', CategorySource.payeeDefault, null));
    expect((left.payeeId, left.rules.note), ('q', 'kept'));
    expect(_said(find({'first', 'second', 'usual'})), (
      'learned',
      CategorySource.learned,
      8000,
    ));
    // The others do not grow because it is gone.
    expect(find({'first', 'second', 'usual', 'learned'}).categoryId, isNull);
  });

  test('ENG-005 vector 5: it asks the second time, and once', () {
    bool asks(int times, {bool wasAsked = false, String? usual}) =>
        asksForAlways(
          categoryId: 'a',
          timesChosen: times,
          defaultCategoryId: usual,
          wasAsked: wasAsked,
        );
    expect([asks(1), asks(2)], [false, true]);
    expect(asks(3, wasAsked: true), isFalse);
    expect(asks(2, usual: 'a'), isFalse);
    expect(asks(2, usual: 'b'), isTrue);
  });
}
