import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// ENG-025, rules 9 and 16: the shop is told by several clues, and a name that
/// was read badly is put right only where it cannot be what was printed. The
/// tickets are invented.
void main() {
  final euro = Currency.of('EUR');

  ReceiptDraft read(String text) => readReceipt(
    text.split('\n'),
    country: 'FR',
    accountCurrency: euro,
    payees: PayeeFinder(const []),
    today: Day(2026, 12, 31),
  );

  String? shop({String head = '', String foot = ''}) => read(
    '$head\n12/12/2026 10:03\nPAIN 1,20\nLAIT 0,95\nTOTAL 2,15\nCB 2,15\n$foot',
  ).shop;

  group('the shop', () {
    test('eng_025_v_39', () {
      for (final top in [
        'FRANCE', 'VE: Oissapinte', r'W \\ LE JARD', 'Simplified Invoice', //
        'LE JARDIN VERT Î', 'LE JARDIN VERT /', 'LF JARDIN VFRT',
      ]) {
        expect(
          shop(head: '$top\nSARL LE JARDIN VERT\n3 RUE DES ARTS\n34000 SETE'),
          'LE JARDIN VERT',
          reason: top,
        );
      }
    });

    test('eng_025_v_40', () {
      // A drawing that no reader reads, and a name further down.
      for (final top in ['se ’A Bois', 'WNW Kr', 'i5ra Oe7s', 'ZA DES ARTS']) {
        for (final foot in [
          'Avec Lidl Plus,', '! Avec Lid] Plus, |', 'LIDL 2875', //
          'Modalités sur lidl.fr',
        ]) {
          expect(
            shop(head: top, foot: foot),
            'Lidl',
            reason: '$top, $foot',
          );
        }
      }
    });

    test('is not a known one whose name is nearly its own', () {
      for (final top in ['AIDI COIFFURE', 'GEANT VERT', 'LIDI BAZAR']) {
        expect(shop(head: top), top, reason: top);
      }
      expect(shop(head: 'GEANT CASINO SETE'), 'Géant Casino');
      expect(shop(head: 'LIDL SETE CENTRE'), 'Lidl');
      expect(shop(head: 'LIDI'), 'Lidl');
      for (final read in ['L1DL SETE', 'LlDL SETE', 'LID] SETE']) {
        expect(shop(head: read), 'Lidl', reason: read);
      }
    });

    test('is well known by other signs that its receipts print', () {
      for (final (foot, name) in [
        ('de vente disponibles sur norauto.fr', 'Norauto'),
        ('VOTRE MAGASIN GRAND FRAIS VOUS ACCUETLLE', 'Grand Frais'),
        ('Totaitnergies', 'TotalEnergies'),
        ('Le Club TotalEnergies', 'TotalEnergies'),
        ('| TotalEnergies', 'TotalEnergies'),
        ('"mon compte" sur www.leroymerlin.fr', 'Leroy Merlin'),
        ('Merci de votre visite chez Auchan', 'Auchan'),
      ]) {
        expect(shop(foot: foot), name, reason: foot);
      }
      expect(shop(head: 'GRAND FRAIS SETE LA PLAGE 4'), 'Grand Frais');
      expect(shop(head: 'CARREFOUR CITY'), 'Carrefour City');
      expect(shop(head: 'BUT'), 'But');
    });

    test('is not a well known one because a line speaks of it', () {
      for (final foot in [
        'GALERIE AUCHAN', 'CENTRE COMMERCIAL CARREFOUR', //
        'Retrouvez-nous chez Carrefour', 'CARTE CADEAU AUCHAN',
        'PARKING LIDL', '12 RUE LECLERC', 'Avenue du General Leclerc',
      ]) {
        for (final head in ['CHEZ LEA', 'CHEZ LEA\n$foot', '$foot\nCHEZ LEA']) {
          expect(
            shop(head: head, foot: foot),
            'CHEZ LEA',
            reason: head,
          );
        }
      }
      // What is bought there is of another.
      expect(
        read('CHEZ LEA\nCARTE AUCHAN 20,00\nTOTAL 20,00\nCB 20,00').shop,
        'CHEZ LEA',
      );
      // Two of them, and none at the top.
      expect(shop(foot: 'lidl.fr\nauchan.fr'), isNull);
    });

    test('keeps its own name when that holds the one of a known shop', () {
      for (final name in [
        'CARREFOUR DES SAVEURS', 'PHARMACIE DU CARREFOUR', //
        'BOULANGERIE DUPONT', 'ARTISAN BOULANGER', 'CHEZ PAUL', 'AU CASINO',
        'LA CULTURE', 'PICARD COIFFURE', 'ACTION SPORT',
      ]) {
        expect(shop(head: name), name);
      }
    });

    test('keeps every letter of a real name', () {
      for (final name in [
        'CHEZ LEA', 'H&M PARIS', "L'EPICERIE D'OR", 'EPICERIE 24H', //
        'A LA FERME', 'E.BELMARCHE', 'LE PRE VERT', 'SYSTEME U', 'BHV',
        'CAFE DES ARTS', 'Le Café des Arts', "O'TACOS", 'LES 3 BRASSEURS',
        'KFC', 'HÔTEL DU NORD',
      ]) {
        expect(shop(head: name), name);
      }
    });

    test('is none rather than bits of words', () {
      for (final head in [
        'FRANCE', 'Simplified Invoice', 'VE: Oissapinte', 'FACTURE', //
        'i5ra Oe7s', 'Wnw KRdl', 'AAA', 'BONJOUR', 'KRTZPL',
      ]) {
        expect(shop(head: head), isNull, reason: head);
      }
    });

    test('is the sign over the door, not the company on the slip too', () {
      expect(
        shop(
          head: 'CHEZ LEA\nSARL DUPONT\n12 RUE DES ARTS\n34000 SETE',
          foot: 'LE 12/12/26 A 10:03:16\nSARL DUPONT\n34000 SETE',
        ),
        'CHEZ LEA',
      );
    });
  });

  group('what tells a shop again', () {
    List<(ShopKeyKind, String)> keys(List<String> lines) => [
      for (final key in shopKeysOf(lines)) (key.kind, key.digits),
    ];

    test('is the number of its company, then its telephone', () {
      for (final lines in [
        ['TEL : 04 67 00 11 22', 'SIRET 732 829 320 00074'],
        ['Téléphone 04.67.00.11.22', 'N° SIRET : 73282932000074'],
        ['Tel +33 4 67 00 11 22', 'Siret:732 829 32000074 NAF 4711B'],
      ]) {
        expect(keys(lines), [
          (ShopKeyKind.company, '73282932000074'),
          (ShopKeyKind.phone, '0467001122'),
        ], reason: '$lines');
      }
      expect(keys(['Tél 71 123 456']), [(ShopKeyKind.phone, '71123456')]);
      expect(keys(['TEL: +216 71 123 456']), [(ShopKeyKind.phone, '71123456')]);
    });

    test('is none that was read badly, or is of someone else', () {
      for (final line in [
        'SIRET 732 829 320 00075', // Its last figure is not the right one.
        'SIRET 732 829 320 0007', 'SIRET 00000000000000', //
        'CLIENT SIRET 732 829 320 00074', 'Tel client 06 12 34 56 78',
        'FAX 04 67 00 11 22', 'Service client Tel 04 67 00 11 22',
        'TEL 0 800 123 456', 'TEL 09 69 32 00 00', '04 67 00 11 22',
        'TVA INTRACOM FR 44 732829320', 'CARTE 4970 1234 5678 9012',
      ]) {
        expect(keys([line]), isEmpty, reason: line);
      }
    });
  });

  group('a line that the user put right', () {
    final items = read(
      'CHEZ LEA\nOLIVES 1,22\n0,175kg X 6,99Eur/kg\nPAIN 2,00\n'
      'REMISE PAIN -0,50\nTOTAL 2,72',
    ).items;
    Money euros(int minor) => Money(minor, euro);

    test('has the name and the amount that they said', () {
      final [olives, pain, off] = itemsSaid(items, {
        0: (name: 'Olives vertes', amount: null),
        1: (name: null, amount: euros(210)),
      });
      expect((olives.label, olives.printed), ('Olives vertes', 'OLIVES'));
      expect((olives.amount, '${olives.unitPrice}'), (euros(122), '6.99'));
      expect((pain.label, pain.amount), ('PAIN', euros(210)));
      expect(off, items[2]);
    });

    test('has no price of one that its amount does not make', () {
      final said = itemsSaid(items, {0: (name: null, amount: euros(300))});
      expect((said[0].unit, said[0].unitPrice), (null, null));
      expect(said[0].quantityMilli, 175);
    });

    test('costs no less than what was taken off it', () {
      expect(items[2].discountOf, 1);
      expect(canCost(items, 1, euros(50)), isTrue);
      expect(canCost(items, 1, euros(49)), isFalse);
      expect(canCost(items, 2, euros(-200)), isTrue);
      expect(canCost(items, 2, euros(-201)), isFalse);
      // A discount is one, and an article costs something.
      expect(canCost(items, 2, euros(50)), isFalse);
      expect(canCost(items, 0, euros(-50)), isFalse);
      expect(canCost(items, 0, euros(0)), isFalse);
    });
  });

  group('a shop that was named before', () {
    const company = (kind: ShopKeyKind.company, digits: '73282932000074');
    const phone = (kind: ShopKeyKind.phone, digits: '0467001122');
    ReceiptBefore before(String? read, String payee, [ShopKey key = company]) =>
        (keys: [key], read: read, payeeId: 'id of $payee', payee: payee);

    test('eng_025_v_43', () {
      // Put right once, then read badly again.
      final some = [before('W LE JARD', 'Le Jardin vert')];
      for (final isNamed in [true, false]) {
        expect(
          shopSaidBefore([company], some, isNamed: isNamed),
          'id of Le Jardin vert',
        );
      }
      // The last thing that was said wins, whatever was accepted since.
      expect(
        shopSaidBefore(
          [company],
          [
            before('LE JARDIN VERT', 'Le jardin vert'),
            before('LE JARDIN VERT', 'Primeur'),
            before('LE JARDIN VERT', 'Marché'),
          ],
          isNamed: true,
        ),
        'id of Primeur',
      );
      expect(shopSaidBefore([phone], some, isNamed: true), isNull);
      expect(shopSaidBefore(const [], some, isNamed: false), isNull);
    });

    test('is not told by what the app read itself', () {
      final some = [before('LE JARDIN VERT', 'Le jardin  vert')];
      expect(shopSaidBefore([company], some, isNamed: true), isNull);
      // Better than nothing, when this one gives no name.
      expect(
        shopSaidBefore([company], some, isNamed: false),
        'id of Le jardin  vert',
      );
      // And never one that is none.
      final bits = [before('i5ra Oe7s', 'i5ra Oe7s')];
      expect(shopSaidBefore([company], bits, isNamed: false), isNull);
    });

    test('is told by a telephone when that is of one shop', () {
      final one = before(null, 'Primeur', phone);
      final other = before(null, 'Boucher', phone);
      expect(
        shopSaidBefore([phone], [one, one], isNamed: true),
        'id of Primeur',
      );
      expect(shopSaidBefore([phone], [one, other], isNamed: true), isNull);
      // The number of the company is surer.
      expect(
        shopSaidBefore(
          [company, phone],
          [
            one, other, before('X', 'Epicier'), //
          ],
          isNamed: true,
        ),
        'id of Epicier',
      );
    });
  });

  group('the name of an article', () {
    test('eng_025_v_41', () {
      for (final (read, right) in [
        ('HU(LE TOURNESOL', 'HUILE TOURNESOL'),
        ('HU|LE TOURNESOL', 'HUILE TOURNESOL'),
        ('VELOUTE_F', 'VELOUTE F'),
        ('OLÎVES VRAC', 'OLIVES VRAC'),
        ('(hocolat noir', 'Chocolat noir'),
        ('CH0COLAT', 'CHOCOLAT'),
        ('Réduction Lid]', 'Réduction Lidl'),
        ("Vinaigre d'alcoo]", "Vinaigre d'alcool"),
        ('= PAIN BIO »', 'PAIN BIO'),
        ('spBSE10', 'SP95-E10'),
        ('sPB5-E1O', 'SP95-E10'),
      ]) {
        expect(repairedName(read), right);
      }
    });

    test('stays as it is when it could be printed so', () {
      for (final name in [
        'DÎNER', "L'ÎLE", 'HUÎTRES N3', 'GÎTE', 'MAÎTRE COQ', 'FRAÎCHE', //
        'YAOURT (X2)', 'JAMBON (4 TR)', '(BIO) PAIN', 'CAROTTES (KG',
        'SF 12', 'CO2 RECHARGE', 'H2O', '7 UP', '1664 BLONDE', 'T55 FARINE',
        'B12 VITAMINES', 'PILE LR06', 'THE N°5', 'OMEGA 3', 'PAIN 100%',
        'LOT [2]', 'FROMAGE 0%', 'A10B20', "L'OREAL", 'VITAMINE C', 'X',
      ]) {
        expect(repairedName(name), name);
      }
    });

    test('loses the number that stands before every one', () {
      final draft = read('''
CHEZ LEA
52413 Sucre roux 0,75
2e Beurre doux 2,10
35# Farine bise 1,00
ss Pain complet 1,40
7 UP 1,50
34224 Lait frais 1,05
TOTAL 7,80
CB 7,80
''');
      expect(
        [for (final one in draft.items) one.label],
        [
          'Sucre roux', 'Beurre doux', 'Farine bise', 'Pain complet', //
          '7 UP', 'Lait frais',
        ],
      );
      expect(draft.items.first.printed, '52413 Sucre roux');
      expect(draft.proof, TotalProof.proven);
    });

    test('keeps its number among others without one', () {
      final draft = read(
        'CHEZ LEA\n1664 BLONDE 4,00\n33 EXPORT 3,00\nPAIN 1,20\nLAIT 1,00\n'
        'RIZ LONG 2,00\n7 UP 1,50\nTOTAL 12,70',
      );
      expect(
        [for (final one in draft.items) one.label],
        ['1664 BLONDE', '33 EXPORT', 'PAIN', 'LAIT', 'RIZ LONG', '7 UP'],
      );
    });

    test('keeps its first word, whatever stands before four others', () {
      for (final four in const [
        ['4 YAOURTS NATURE', '6 OEUFS BIO', '3 PIZZAS', '1664 BLONDE'],
        ['CRF BEURRE', 'CRF JAMBON', 'CRF YAOURT', 'CRF EMMENTAL'],
        ['1L JUS POMME', '500G FARINE', 'X6 OEUFS', '1,5L EAU PLATE'],
        ['6X33CL BIERE', '4X125G YAOURT', '2X1L LAIT', '30% CREME'],
        ['6X33 BIERE', '12X25 BIERE', '3,5% LAIT', '1,5% LAIT'],
        ['T-SHIRT BLANC', 'T-SHIRT NOIR', 'T-SHIRT BLEU', 'T-SHIRT VERT'],
        ["L'OREAL CREME", "L'OREAL SOIN", "L'OREAL GEL", "L'OREAL EAU"],
        ['H&M JEAN', 'H&M ROBE', 'H&M PULL', 'H&M VESTE'],
        [
          'T-SHIRT XL BLANC',
          'T-SHIRT M NOIR',
          'T-SHIRT L BLEU',
          'T-SHIRT S VERT',
        ],
        ['CRF 1L LAIT', 'CRF 500G FARINE', 'CRF X6 OEUFS', 'CRF 33CL COCA'],
        ['LOT 100 SACS', 'LOT 250 VIS', 'LOT 500 CLOUS', 'LOT 120 PINCES'],
        ['CRF 250 BISCUITS', 'CRF 500 FARINE', 'CRF 250 RIZ', 'CRF 100 THE'],
        ['T-SHIRT BLANC', 'V-NECK NOIR', 'MI-BAS BEIGE', '4-PACK BIERE'],
        ['T-SHIRT XL NOIR', 'MI-BAS 38 NOIR', 'VIT-C TUBE', '2-EN-1 SHAMPOING'],
        ['1/2 BAGUETTE', '1/2 BAGUETTE', '1/2 BAGUETTE', '1/2 BAGUETTE'],
      ]) {
        final names = [
          'PAIN DE MIE', 'LAIT ENTIER', 'VIN ROUGE', 'SEL FIN', //
          'RIZ LONG', 'THON BLANC', ...four,
        ];
        final draft = read(
          'CHEZ LEA\n${[for (final one in names) '$one 1,00'].join('\n')}\n'
          'TOTAL 10,00',
        );
        expect([for (final one in draft.items) one.label], names);
      }
    });

    test('loses the number of an article that comes again', () {
      for (final code in [
        (String it) => it, (String it) => '$it A', //
        (String it) => 'A $it', (String it) => '#$it', (String it) => '# $it',
      ]) {
        final draft = read(
          'CHEZ LEA\n${code('3250')} PAIN 1,00\n${code('3250')} PAIN 1,00\n'
          '${code('3250')} PAIN 1,00\n${code('4101')} LAIT 1,00\n'
          '${code('2200')} VIN ROUGE 1,00\n${code('5511')} SEL FIN 1,00\n'
          'TOTAL 6,00',
        );
        expect(
          [for (final one in draft.items) one.label],
          ['PAIN', 'PAIN', 'PAIN', 'LAIT', 'VIN ROUGE', 'SEL FIN'],
          reason: code('3250'),
        );
      }
    });

    test('keeps a bracket that was cut, and its degrees', () {
      final draft = read(
        'CHEZ LEA\nYAOURT(BIO 1,00\nALCOOL 90° 2,00\nPA(N 1,00\n'
        'RIZ(BIO 1,00\nPAIN(X6 1,00\nTOTAL 6,00',
      );
      expect(
        [for (final one in draft.items) one.label],
        ['YAOURT(BIO', 'ALCOOL 90°', 'PAIN', 'RIZ(BIO', 'PAIN(X6'],
      );
    });

    test('of a fuel is one that exists', () {
      for (final (read_, right) in [
        ('SF98 EXC', 'SP98 EXC'),
        ('SPF98 EXC', 'SP98 EXC'),
        ('SP9B EXC', 'SP98 EXC'),
        ('spBSE10', 'SP95-E10'),
        ('SP95', 'SP95'),
        ('GAZOLE', 'GAZOLE'),
      ]) {
        final draft = read('$read_\npompe 04\n20,00\n1,850 €/\nTotal 37,00€');
        expect(draft.items.single.label, right);
        expect(draft.items.single.printed, read_);
      }
    });
  });

  test('the total is told beside a worn edge of the paper', () {
    for (final edge in ['y, ', 'x ', '| ', '']) {
      final draft = read('CHEZ LEA\nPAIN 1,20\nLAIT 1,00\n${edge}Total 2,20€');
      expect(draft.total, Money(220, euro), reason: edge);
      expect(draft.items, hasLength(2), reason: edge);
    }
    for (final payer in ['À payer', 'X A payer', 'D / payer', 'ÿ À payer']) {
      final draft = read('CHEZ LEA\nPAIN 1,20\nLAIT 1,00\n$payer 2,20');
      expect(draft.total, Money(220, euro), reason: payer);
      expect(draft.items, hasLength(2), reason: payer);
    }
    // What was bought before a discount is no total to pay.
    final draft = read(
      'CHEZ LEA\nPAIN 1,20\nLAIT 1,00\nS/ Total 2,20\nREMISE -0,20\nTotal 2,00',
    );
    expect(draft.total, Money(200, euro));
  });

  group('the price of one', () {
    (int?, ReceiptUnit?, String?) one(String lines, String total) {
      final item = read('CHEZ LEA\n$lines\nTOTAL $total').items.first;
      return (item.quantityMilli, item.unit, item.unitPrice?.toString());
    }

    test('eng_025_v_42', () {
      const kilo = (175, ReceiptUnit.kilogram, '6.99');
      expect(
        one('OLIVES 1,22€\n0,175kg X 6,99Eur/kg\nPAIN 1,00', '2,22'),
        kilo,
      );
      expect(
        one('0,175kg X 6,99Eur/kg\nOLIVES 1,22€\nPAIN 1,00', '2,22'),
        kilo,
      );
      expect(one('0,175 kg x 6,99\nOLIVES 1,22', '1,22'), kilo);
      expect(one('GAZOLE\npompe 04\n20,00\n1,850 €/', '37,00€'), (
        20000,
        ReceiptUnit.litre,
        '1.85',
      ));
      const three = (3000, ReceiptUnit.piece, '0.99');
      expect(one('YAOURT 3 x 0,99 2,97', '2,97'), three);
      expect(one('3 x 0,99\nYAOURT 2,97', '2,97'), three);
      expect(one('YAOURT 2,97\n3 x 0,99\nPAIN 1,00', '3,97'), three);
      expect(one('YAOURT 0,99 3 2,97', '2,97'), three);
      expect(one('YAOURT\n3 X 0,99 EUR 2,97 EUR', '2,97'), three);
    });

    test('a number of pieces is of the line whose price it makes', () {
      List<int?> counts(String lines) => [
        for (final item in read('CHEZ LEA\n$lines\nTOTAL 11,59').items)
          item.quantityMilli,
      ];
      // Under the article, with another one after it.
      expect(counts('YAOURT 2,97\n3 x 0,99\nPAIN 1,00'), [3000, null]);
      expect(counts('LAIT 2,00\nYAOURT 2,97\n3 x 0,99'), [null, 3000]);
      // Over each of two that cost the same.
      expect(counts('3 x 0,99\nYAOURT 2,97\n3 x 0,99\nCREME 2,97'), [
        3000,
        3000,
      ]);
      // It makes both, and nobody knows which.
      expect(counts('YAOURT 2,97\n3 x 0,99\nPAIN 2,97'), [null, null]);
      // A discount under it is still of the article.
      final draft = read(
        'CHEZ LEA\nYAOURT 2,97\n3 x 0,99\nREMISE -0,50\nPAIN 1,00\n'
        'TOTAL 3,47',
      );
      expect(draft.items[1].discountOf, 0);
    });

    test('is of a pack, whatever it weighs', () {
      const two = (2000, ReceiptUnit.piece, '4.5');
      expect(one('RIZ 5KG 2 x 4,50 9,00', '9,00'), two);
      expect(one('2 x RIZ 5KG 4,50 9,00', '9,00'), two);
      for (final pack in [
        'RIZ 2KG 2 x 4,50', '2 x RIZ 2KG 4,50', 'RIZ 2KG BIO 2 x 4,50', //
        '2KG RIZ 2 x 4,50', 'LAIT 2L BIO 2 x 4,50', '1,5L EAU 2 x 4,50',
      ]) {
        expect(one('$pack 9,00', '9,00'), two, reason: pack);
      }
      for (final weight in ['2,000 kg', '2 kg']) {
        expect(one('$weight x 4,50\nPOMMES 9,00', '9,00'), (
          2000,
          ReceiptUnit.kilogram,
          '4.5',
        ), reason: weight);
      }
    });

    test('is none when it does not make the amount', () {
      // A figure of the price was misread.
      expect(one('3 x 0,89\nYAOURT 2,97', '2,97').$3, isNull);
      expect(one('0,175 kg x 6,90\nOLIVES 1,22', '1,22').$3, isNull);
      expect(one('YAOURT 2,97', '2,97'), (null, null, null));
      // One piece says nothing more.
      expect(one('1 x 2,97\nYAOURT 2,97', '2,97').$3, isNull);
    });
  });
}
