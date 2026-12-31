import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');

/// Rows as a file gives them: one text for each field.
List<SourceRow> _rows(String text) => [
  for (final (index, line) in text.split('\n').indexed)
    (
      line: index + 1,
      cells: [for (final cell in line.split(';')) TextCell(cell)],
    ),
];

LayoutGuess _guess(String text, {Currency? currency}) =>
    guessLayout(_rows(text), currency: currency ?? _eur, country: 'FR');

StatementReading _read(String text, {Currency? currency}) => readStatement(
  _rows(text),
  _guess(text, currency: currency).layout,
  currency: currency ?? _eur,
  country: 'FR',
);

void main() {
  test('ENG-015 vector 1: a French file is read with no profile', () {
    final reading = _read(
      'Date;Libellé;Montant\n'
      '13/03/2026;Café de l’Été;-2,40\n'
      '05/03/2026;Loyer;-1 200,00\n',
    );
    expect(reading.unreadable, isEmpty);
    expect(
      [for (final one in reading.lines) (one.line, one.day, one.amount.minor)],
      [(2, Day(2026, 3, 13), -240), (3, Day(2026, 3, 5), -120000)],
    );
    expect(reading.lines.first.label, 'Café de l’Été');
  });

  test('ENG-015 vector 2: debits leave the account, credits come in', () {
    for (final sign in ['', '-']) {
      final reading = _read(
        'Date;Libellé;Débit;Crédit\n'
        '13/03/2026;Pain;${sign}1,20;\n'
        '14/03/2026;Salaire;;2 100,00\n'
        '15/03/2026;Lait;${sign}2,00;0,00\n',
      );
      expect(
        [for (final one in reading.lines) one.amount.minor],
        [-120, 210000, -200],
        reason: 'debits written with "$sign"',
      );
    }
  });

  test('ENG-015 vector 3: the reference of the bank is kept', () {
    final line = _read(
      'Date;Référence;Libellé;Montant;Solde\n'
      '13/03/2026; AB12 ;Pain;-1,20;98,80\n',
    ).lines.single;
    expect((line.reference, line.balance), ('AB12', Money(9880, _eur)));
  });

  test('ENG-015 vector 4: one broken line of 50 is said, 49 are read', () {
    final reading = _read(
      [
        'Date;Libellé;Montant',
        for (var i = 1; i <= 50; i++)
          if (i == 17) '13/03/2026;Pain;??' else '13/03/2026;Pain $i;-1,20',
      ].join('\n'),
    );
    expect(reading.lines, hasLength(49));
    expect(reading.unreadable, [(line: 18, reason: UnreadableReason.amount)]);
  });

  group('the header', () {
    test('is found under what the bank writes above it', () {
      final guess = _guess(
        'Compte courant;12/03/2026;1 234,56\n'
        '\n'
        'Date opération;Date valeur;Libellé opération;Montant (EUR)\n'
        '13/03/2026;14/03/2026;Pain;-1,20\n',
      );
      expect(guess.layout.firstRow, 3);
      expect(guess.layout.columns, {
        StatementField.day: 0,
        StatementField.label: 2,
        StatementField.amount: 3,
      });
    });

    test('is not needed: the shape of the rows tells the columns', () {
      final guess = _guess('13/03/2026;Pain;-1,20\n14/03/2026;Lait;-2,00');
      expect(guess.layout.firstRow, 0);
      expect(guess.layout.columns, {
        StatementField.day: 0,
        StatementField.label: 1,
        StatementField.amount: 2,
      });
    });

    test('that is missing leaves two columns of amounts to the user', () {
      final guess = _guess(
        '13/03/2026;Pain;-1,20;98,80\n14/03/2026;b;-2,00;96,80',
      );
      expect(guess.open, {OpenQuestion.columns});
      expect(guess.layout.columns, {
        StatementField.day: 0,
        StatementField.label: 1,
      });
    });

    test('in unknown words leaves the mapping to the user', () {
      final guess = _guess('Quand;Quoi;Combien\nun jour;Pain;peu\n');
      expect(guess.open, {OpenQuestion.columns});
      expect(guess.layout.isComplete, isFalse);
    });

    test('is read in English too', () {
      expect(
        _guess(
          'Transaction Date;Value Date;Description;Paid out;Paid in;Balance\n'
          '2026-03-13;2026-03-14;Bread;1.20;;98.80',
        ).layout.columns,
        {
          StatementField.day: 0,
          StatementField.label: 2,
          StatementField.debit: 3,
          StatementField.credit: 4,
          StatementField.balance: 5,
        },
      );
    });
  });

  group('the dates', () {
    test('say their order when one day is above 12', () {
      expect(
        _guess('Date;Libellé;Montant\n01/02/2026;a;1,00\n13/02/2026;b;1,00')
            .layout
            .dayOrder,
        DayOrder.dayFirst,
      );
      expect(
        _guess('Date;Label;Amount\n01/02/2026;a;1.00\n02/13/2026;b;1.00')
            .layout
            .dayOrder,
        DayOrder.monthFirst,
      );
    });

    test('are not guessed when both orders fit', () {
      const text =
          'Date;Libellé;Montant\n01/02/2026;a;-1,00\n03/04/2026;b;1,00';
      expect(_guess(text).layout.dayOrder, isNull);
      expect(_guess(text).open, {OpenQuestion.dayOrder});
      // Until it is said, no line can be read.
      expect(
        _read(text).unreadable.map((one) => one.reason),
        everyElement(UnreadableReason.day),
      );
    });

    test('that read the same both ways ask nothing', () {
      expect(_guess('Date;Libellé;Montant\n03/03/2026;a;-1,00').open, isEmpty);
    });
  });

  group('the decimal mark', () {
    String? of(List<String> amounts, Currency currency) => _guess(
      [
        'Date;Libellé;Montant',
        for (final a in amounts) '13/03/2026;a;$a',
      ].join('\n'),
      currency: currency,
    ).layout.decimalMark;

    test('is seen in one amount that leaves no doubt', () {
      expect(of(['1,000', '14,50'], _eur), ',');
      expect(of(['1,234.56', '1,000'], _eur), '.');
      expect(of(['1.234.567', '1,000'], _eur), ',');
      expect(of(['14,500', '0,750'], _tnd), ',');
      expect(of(['14,500', '1234,500'], _tnd), ',');
    });

    test('is asked for when every amount has two meanings', () {
      expect(of(['14,500', '20,000'], _tnd), isNull);
      final guess = _guess(
        'Date;Libellé;Montant\n13/03/2026;a;-14,500',
        currency: _tnd,
      );
      expect(guess.open, {OpenQuestion.decimalMark});
      // Until it is said, the line is left out and not guessed.
      expect(
        _read(
          'Date;Libellé;Montant\n13/03/2026;a;-14,500',
          currency: _tnd,
        ).unreadable.single.reason,
        UnreadableReason.amount,
      );
    });

    test('is of no use for whole amounts', () {
      expect(_guess('Date;Libellé;Montant\n13/03/2026;a;-14').open, isEmpty);
    });

    test('that changes in the file is asked for', () {
      expect(of(['14,50', '14.50'], _eur), isNull);
    });
  });

  group('which way the money went', () {
    test('is asked for when no amount of the column is below zero', () {
      final guess = _guess(
        'Date;Libellé;Montant\n13/03/2026;Pain;1,20\n'
        '14/03/2026;Paie;2 100,00',
      );
      expect(guess.open, {OpenQuestion.sign});
    });

    test('is not when one is, or when two columns say it', () {
      const head = 'Date;Libellé;Montant\n13/03/2026;Pain;';
      expect(_guess('${head}1,20\n14/03/2026;b;-3,50').open, isEmpty);
      expect(_guess('$head(1,20)').open, isEmpty);
      expect(_guess('${head}1,20-').open, isEmpty);
      expect(
        _guess('Date;Libellé;Débit;Crédit\n13/03/2026;a;1,20;').open,
        isEmpty,
      );
    });
  });

  test('every way to write a minus takes money away', () {
    for (final amount in [
      '-1,20', '- 1,20', '1,20-', '1,20 -', '\u22121,20', '\u20131,20', //
      '1,20\u2212', '(1,20)', '( 1,20 )', '-1,20 €', '€ -1,20', '1,20- €', //
      '-€1,20', '\u20101,20', '\u20141,20', '- €1,20', '1,20 €-', //
    ]) {
      final text = 'Date;Libellé;Montant\n13/03/2026;Pain;$amount';
      final reading = _read(text);
      final isAsked = _guess(text).open.contains(OpenQuestion.sign);
      // Never money that came in, unless the user was asked.
      if (!isAsked && reading.lines.isNotEmpty) {
        expect(reading.lines.single.amount, Money(-120, _eur), reason: amount);
      }
      expect(isAsked && amount.startsWith('-'), isFalse, reason: amount);
    }
    for (final amount in ['-1,20', '1,20-', '\u22121,20', '(1,20)']) {
      expect(
        _read('Date;Libellé;Montant\n13/03/2026;Pain;$amount')
            .lines
            .single
            .amount,
        Money(-120, _eur),
        reason: amount,
      );
    }
  });

  test(
    'what was charged abroad is read in the text, on the side of the line',
    () {
      final lines = _read(
        'Date;Libellé;Montant\n'
        '13/03/2026;CB AMZN 12,50 USD;-11,60\n'
        '14/03/2026;AVOIR AMZN 12,50 USD;11,60\n'
        '15/03/2026;CB PAIN 1,20 EUR;-1,20',
      ).lines;
      final usd = Currency.of('USD');
      expect(
        [for (final line in lines) line.original],
        [Money(-1250, usd), Money(1250, usd), null],
      );
    },
  );

  test('two columns of amounts named alike are a debit and a credit', () {
    final reading = _read(
      'Date;Libellé;Montant débit;Montant crédit\n'
      '13/03/2026;Pain;1,20;\n14/03/2026;Paie;;2100,00',
    );
    expect(
      [for (final line in reading.lines) line.amount.minor],
      [-120, 210000],
    );
  });

  group('a column that says which way the money went', () {
    const head = 'Date;Libellé;Montant;Sens\n';

    List<int> amounts(String text) => [
      for (final line in _read(text).lines) line.amount.minor,
    ];

    test('ENG-015 vector 9: gives the amounts their sign', () {
      const text =
          '${head}13/03/2026;Pain;12,50;D\n'
          '14/03/2026;Paie;100,00;C';
      final (:layout, :open, isOfSeveral: _) = _guess(text);
      expect(layout.columns[StatementField.direction], 3);
      expect(layout.directions, (debit: 'D', credit: 'C'));
      expect(open, isEmpty);
      expect(amounts(text), [-1250, 10000]);
      // Another file read the same way, with a cell that is neither.
      for (final odd in ['X', '', '1']) {
        final reading = readStatement(
          _rows('${head}13/03/2026;Pain;12,50;D\n14/03/2026;Paie;1,00;$odd'),
          layout,
          currency: _eur,
          country: 'FR',
        );
        expect(reading.lines.single.amount.minor, -1250);
        expect(reading.unreadable, [
          (line: 3, reason: UnreadableReason.direction),
        ], reason: odd);
      }
    });

    test('is known by its cells, whatever its name and its place', () {
      for (final (out, into) in [
        ('D', 'C'),
        ('d', 'c'),
        ('Débit', 'Crédit'),
        ('DEBIT', 'CREDIT'),
        ('DB', 'CR'),
        ('DR', 'CR'),
        ('-', '+'),
        ('\u2212', '+'),
      ]) {
        for (final name in ['Sens', 'Type', 'Débit/Crédit', 'Nature', '']) {
          expect(
            amounts(
              'Date;$name;Libellé;Montant\n'
              '13/03/2026;$out;Pain;12,50\n'
              '14/03/2026; $into ;Paie;100,00',
            ),
            [-1250, 10000],
            reason: '$name: $out, $into',
          );
        }
        // No header at all.
        expect(
          amounts('13/03/2026;Pain;12,50;$out\n14/03/2026;Paie;100,00;$into'),
          [-1250, 10000],
          reason: '$out, $into',
        );
      }
    });

    test('is no text of the bank', () {
      final layout = _guess(
        'Date;Nature;Montant;Détail\n'
        '13/03/2026;Débit;12,50;a\n14/03/2026;Crédit;100,00;b',
      ).layout;
      expect(layout.columns[StatementField.label], 3);
    });

    test('is known in a file where all the money went one way', () {
      const text = '${head}13/03/2026;Pain;12,50;DB\n14/03/2026;a;1,00;db';
      expect(_guess(text).layout.directions, (debit: 'DB', credit: 'CR'));
      expect(amounts(text), [-1250, -100]);
      expect(_guess('${head}13/03/2026;Paie;12,50;Crédit').layout.directions, (
        debit: 'Débit',
        credit: 'Crédit',
      ));
    });

    test('is not made up', () {
      for (final rows in [
        // One cell says something else.
        '13/03/2026;Pain;12,50;D\n14/03/2026;Paie;100,00;X',
        // One line says nothing.
        '13/03/2026;Pain;12,50;D\n14/03/2026;Paie;100,00;',
        // Of two pairs.
        '13/03/2026;Pain;12,50;D\n14/03/2026;Paie;100,00;Crédit',
        // Nobody can tell which is which.
        '13/03/2026;Pain;12,50;A\n14/03/2026;Paie;100,00;B',
      ]) {
        final (:layout, :open, isOfSeveral: _) = _guess('$head$rows');
        expect(layout.columns, isNot(contains(StatementField.direction)));
        expect(open, {OpenQuestion.sign}, reason: rows);
      }
      // What is above and under the lines has no word of it.
      expect(
        _guess('${head}13/03/2026;Pain;12,50;D\nTotal;;12,50;\n')
            .layout
            .columns,
        contains(StatementField.direction),
      );
    });

    test('is not one text under a name that says something else', () {
      for (final (name, text) in [
        ('Référence', '-'),
        ('Statut', 'C'),
        ('Agence', 'D'),
        ('', 'C'),
        ('Carte', 'Débit'),
        ('Type de carte', 'Crédit'),
        ('CB', 'Débit'),
        ('Carte de crédit', 'C'),
        ('Type', 'C'),
        ('Type de compte', 'D'),
      ]) {
        final (:layout, :open, isOfSeveral: _) = _guess(
          'Date;Libellé;Montant;$name\n'
          '13/03/2026;Pain;12,50;$text\n14/03/2026;Paie;100,00;$text',
        );
        expect(layout.columns, isNot(contains(StatementField.direction)));
        expect(open, {OpenQuestion.sign}, reason: name);
      }
      for (final name in [
        'Sens',
        'Sens de l’opération',
        'Débit/Crédit',
        'Crédit ou débit',
        'D/C',
        'DR/CR',
        'Signe',
      ]) {
        expect(
          _guess('Date;Libellé;Montant;$name\n13/03/2026;Pain;12,50;D').open,
          isEmpty,
          reason: name,
        );
      }
      // Without a header nothing says it.
      expect(_guess('13/03/2026;Pain;12,50;D').open, {OpenQuestion.sign});
    });

    test('is the one that is named so, or that no other denies', () {
      int? column(String names, List<(String, String)> texts) {
        final (:layout, :open, isOfSeveral: _) = _guess(
          [
            'Date;Libellé;Montant;$names',
            for (final (one, other) in texts)
              '13/03/2026;Pain;12,50;$one;$other',
          ].join('\n'),
        );
        final found = layout.columns[StatementField.direction];
        expect(open, {if (found == null) OpenQuestion.sign}, reason: names);
        return found;
      }

      // One letter for a card, in every line.
      expect(column('Type;Sens', [('C', 'D'), ('C', 'C')]), 4);
      // Their names decide, whatever their place.
      expect(column('Type;Sens', [('C', 'D'), ('D', 'C')]), 4);
      expect(column('Sens;Type', [('C', 'D'), ('D', 'C')]), 3);
      // Nothing does, or both say it.
      expect(column('Type;Nature', [('C', 'D'), ('D', 'C')]), isNull);
      expect(column('Sens;Signe', [('C', '-'), ('D', '+')]), isNull);
      expect(column('Sens;Signe', [('C', '+'), ('D', '-')]), 3);
      expect(column('Type;Nature', [('C', '+'), ('D', '-')]), 3);
      for (final name in [
        'Payment direction',
        'payment_direction',
        'PaymentDirection',
        'sens_paiement',
      ]) {
        expect(
          column('$name;Nature', [('C', 'D'), ('D', 'C')]),
          3,
          reason: name,
        );
      }
      // The side of what is left is not the way of the movement, whether it
      // changes or not.
      for (final name in [
        'Sens du solde',
        'Solde (sens)',
        'solde_sens',
        'Balance direction',
        'BalanceDirection',
      ]) {
        for (final sides in [
          [('C', 'a'), ('C', 'b')],
          [('D', 'a'), ('C', 'b')],
        ]) {
          expect(column('$name;Lieu', sides), isNull, reason: name);
        }
      }
      expect(column('Sens;Sens du solde', [('D', 'C'), ('C', 'C')]), 3);
      // Nor is it the balance.
      for (final name in ['Sens du solde', 'Balance direction']) {
        final (:layout, open: _, isOfSeveral: _) = _guess(
          'Date;Libellé;Montant;$name;Solde\n'
          '13/03/2026;Pain;-12,50;C;100,00',
        );
        expect(layout.columns[StatementField.balance], 4, reason: name);
      }
      // Two cards.
      for (final name in [
        'Type de carte',
        'Type_carte',
        'CardType',
        'Type CB',
        'CB',
        'Moyen de paiement',
        'Mode de règlement',
        'Payment method',
      ]) {
        expect(
          column('$name;Lieu', [('Débit', 'a'), ('Crédit', 'b')]),
          isNull,
          reason: name,
        );
      }
    });

    test('is of no use beside amounts that have their sign', () {
      const text = '${head}13/03/2026;Pain;-12,50;D\n14/03/2026;Paie;100,00;C';
      expect(
        _guess(text).layout.columns,
        isNot(contains(StatementField.direction)),
      );
      expect(amounts(text), [-1250, 10000]);
      expect(
        amounts(
          'Date;Libellé;Débit;Crédit;Sens\n'
          '13/03/2026;Pain;12,50;;D\n14/03/2026;Paie;;100,00;C',
        ),
        [-1250, 10000],
      );
    });

    test('and an amount below zero do not agree', () {
      final reading = readStatement(
        _rows('${head}13/03/2026;Pain;-12,50;D\n14/03/2026;Paie;-1,00;C'),
        const StatementLayout(
          columns: {
            StatementField.day: 0,
            StatementField.amount: 2,
            StatementField.direction: 3,
          },
          firstRow: 1,
          dayOrder: DayOrder.dayFirst,
          decimalMark: ',',
          directions: (debit: 'D', credit: 'C'),
        ),
        currency: _eur,
        country: 'FR',
      );
      expect(reading.lines, isEmpty);
      expect(
        [for (final one in reading.unreadable) one.reason],
        [UnreadableReason.sign, UnreadableReason.sign],
      );
    });

    test('is not whole without its two texts', () {
      const columns = {
        StatementField.day: 0,
        StatementField.amount: 1,
        StatementField.direction: 2,
      };
      const layout = StatementLayout(columns: columns);
      expect(layout.isComplete, isFalse);
      expect(
        layout.copyWith(directions: (debit: 'D', credit: 'C')).isComplete,
        isTrue,
      );
    });

    test('says on which side is what was charged abroad', () {
      final lines = _read(
        '${head}13/03/2026;CB AMZN 12,50 USD;11,60;D\n'
        '14/03/2026;AVOIR AMZN 12,50 USD;11,60;C',
      ).lines;
      expect([for (final line in lines) line.original?.minor], [-1250, 1250]);
    });
  });

  test('the headers of common exports are known', () {
    expect(
      _guess(
        'dateOp;dateVal;label;category;amount;comment;accountbalance\n'
        '2026-03-13;2026-03-14;PAIN;Vie;-1,20;;98.80',
      ).layout.columns,
      {
        StatementField.day: 0,
        StatementField.label: 2,
        StatementField.amount: 4,
        StatementField.balance: 6,
      },
    );
    final partner = _guess(
      'Booking Date;Partner Name;Type;Payment Reference;Amount (EUR)\n'
      '2026-03-12;Bakery;Presentment;;-1.20',
    );
    expect(partner.layout.columns[StatementField.label], 1);
  });

  group('a line is unreadable', () {
    List<UnreadableReason> why(String rows) => [
      for (final one in _read(
        'Date;Libellé;Montant\n13/03/2026;a;1,00\n$rows',
      ).unreadable)
        one.reason,
    ];

    test('without a day, an amount, or with another currency', () {
      expect(why('Total;;12,00'), [UnreadableReason.day]);
      expect(why('13/03/2026;a;'), [UnreadableReason.amount]);
      expect(why('13/03/2026;a;0,00'), [UnreadableReason.nothing]);
      expect(why('13/03/2026;a;12,00 USD'), [UnreadableReason.currency]);
      expect(why('13/03/2026;a;12,00 env.'), [UnreadableReason.amount]);
      expect(why('13/03/2026;a;99999999999999,00'), [UnreadableReason.amount]);
      expect(why('13/03/2026;a;(-1,00)'), [UnreadableReason.amount]);
    });

    test('but an empty one is nothing', () {
      expect(why(';;\n   ; ;\n'), isEmpty);
    });

    test('when it has a debit and a credit, or the other sign', () {
      final reading = _read(
        'Date;Libellé;Débit;Crédit\n'
        '13/03/2026;a;1,00;2,00\n'
        '13/03/2026;b;1,00;\n'
        '13/03/2026;c;1,00;\n'
        '13/03/2026;annulation;-1,00;\n'
        '13/03/2026;d;;-3,00\n',
      );
      expect([for (final one in reading.lines) one.label], ['b', 'c']);
      expect(reading.unreadable, [
        (line: 2, reason: UnreadableReason.amount),
        (line: 5, reason: UnreadableReason.sign),
        (line: 6, reason: UnreadableReason.sign),
      ]);
    });
  });

  test('a plus, brackets and the sign of the account are read', () {
    final reading = _read(
      'Date;Libellé;Montant\n'
      '13/03/2026;a;+12,50\n'
      '13/03/2026;b;(12,50)\n'
      '13/03/2026;c;12,50- €\n',
    );
    expect(
      [for (final one in reading.lines) one.amount.minor],
      [1250, -1250, -1250],
    );
  });

  test('a card statement that counts what was spent is turned round', () {
    const text = 'Date;Libellé;Montant\n13/03/2026;Pain;1,20';
    final layout = _guess(text).layout.copyWith(isInverted: true);
    final reading = readStatement(
      _rows(text),
      layout,
      currency: _eur,
      country: 'FR',
    );
    expect(reading.lines.single.amount.minor, -120);
  });

  test('cells of Excel need no order and no mark', () {
    final rows = <SourceRow>[
      (
        line: 1,
        cells: [
          for (final t in ['Date', 'Libellé', 'Montant']) TextCell(t),
        ],
      ),
      (
        line: 2,
        cells: [
          DayCell(Day(2026, 2, 1)),
          const TextCell('a'),
          const NumberCell('-12.5'),
        ],
      ),
      (
        line: 3,
        cells: [
          DayCell(Day(2026, 2, 2)),
          const TextCell('b'),
          const NumberCell('12.345'),
        ],
      ),
    ];
    final guess = guessLayout(rows, currency: _eur, country: 'FR');
    expect(guess.open, isEmpty);
    final reading = readStatement(
      rows,
      guess.layout,
      currency: _eur,
      country: 'FR',
    );
    expect(reading.lines.single.amount.minor, -1250);
    expect(reading.unreadable, [(line: 3, reason: UnreadableReason.amount)]);
  });

  test('a file of several accounts is not a statement', () {
    const head = 'Date;Compte;Libellé;Montant\n13/03/2026;Courant;a;1,00\n';
    expect(_guess('${head}14/03/2026;Courant;b;1,00').isOfSeveral, isFalse);
    expect(_guess('${head}14/03/2026;Livret;b;1,00').isOfSeveral, isTrue);
  });
}
