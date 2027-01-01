import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// ENG-025: the layouts of French shops, as their own apps give them in a PDF.
/// The articles and the figures are invented, the layouts are not.
void main() {
  final euro = Currency.of('EUR');

  ReceiptDraft read(String text) => readReceipt(
    text.split('\n'),
    country: 'FR',
    accountCurrency: euro,
    payees: PayeeFinder(const []),
    today: Day(2026, 12, 31),
  );
  List<(String, int, int?)> items(ReceiptDraft draft) => [
    for (final one in draft.items)
      (one.label, one.amount.minor, one.discountOf),
  ];
  List<(String, int)> paid(ReceiptDraft draft) => [
    for (final one in draft.paidWith) (one.label, one.amount.minor),
  ];

  const slip = '''
  CARTE BANCAIRE
    SANS CONTACT
A0000000031010
Visa Debit
le 04/12/26 a 10:03:16
''';

  group('a hypermarket that prints its discounts under its total', () {
    String receipt({
      String total = '25.00',
      String off = '4.10',
      String rest = '20.90',
      String told = '''
Lot LOT 2M60PCT YAOURT               2.10
  2YAOURT DOUX NATURE 500 (X2)
SHAMPOOING DOUX L2.2X50ML            2.00
Total Bon immediat                   4.10
''',
    }) =>
        '''
         BELLEVILLE
        01 23 45 67 89
      Ouvert du lundi au
      samedi de 9h à 21h
Caisse 024-0121 03 septembre 2026 12:48
>> EPICERIE
COQUILLETTES,MARQUE 2+1,3X500G       2.13
*BIO TARTINADE,ORIGINAL,400G
         2 X 4.65€                   9.30
>> CREMERIE
2YAOURT DOUX NATURE 500G             3.29
2YAOURT DOUX NATURE 500G             3.29
>> PARFUMERIE
SHAMPOOING DOUX L2.2X50ML            6.99
                               ----------
Total 6 articles                    $total
Bon immediat                         $off
                                ----------
Reste à payer                       $rest
CB                                  12.00
CB                                   8.90
----------------------------------------
             BONS DE REDUCTION
$told----------------------------------------
    vous cumulez des Tickets
CUMUL DISPONIBLE AU 04/09/26 : 0.00 €
            vous avez obtenu 2.97 €
Solde actuel          :   12 Vignette(s)
$slip        E.BELMARCHE
        BELLEVILLE LA GARE
        95130
        XXXXXXXXXXXX2656
        MONTANT = 12,00 EUR
        DEBIT
$slip        E.BELMARCHE
        BELLEVILLE LA GARE
        95130
        XXXXXXXXXXXX9329
        MONTANT = 8,90 EUR
        DEBIT
''';

    test('the price is what was left after them, and each follows its '
        'article', () {
      final draft = read(receipt());
      expect(draft.total, Money(2090, euro));
      expect(draft.proof, TotalProof.proven);
      expect(draft.shop, 'E.BELMARCHE');
      expect(draft.day, Day(2026, 9, 3));
      expect(paid(draft), [('CB', 1200), ('CB', 890)]);
      expect(items(draft), [
        ('COQUILLETTES,MARQUE 2+1,3X500G', 213, null),
        ('BIO TARTINADE,ORIGINAL,400G', 930, null),
        ('2YAOURT DOUX NATURE 500G', 329, null),
        ('Lot LOT 2M60PCT YAOURT', -105, 2),
        ('2YAOURT DOUX NATURE 500G', 329, null),
        ('Lot LOT 2M60PCT YAOURT', -105, 4),
        ('SHAMPOOING DOUX L2.2X50ML', 699, null),
        ('Bon immediat', -200, 6),
      ]);
      expect(draft.items[1].quantityMilli, 2000);
      expect(draft.items.first.quantityMilli, null);
    });

    test('a discount without its article stays one of the whole receipt', () {
      final draft = read(
        receipt(
          told:
              'SAVON ROSE                       4.10\n'
              'Total Bon immediat                4.10\n',
        ),
      );
      expect(draft.total, Money(2090, euro));
      expect(draft.proof, TotalProof.proven);
      expect(items(draft).last, ('Bon immediat', -410, null));
    });

    test('articles that make another discount explain nothing', () {
      final draft = read(
        receipt(
          told:
              'SHAMPOOING DOUX L2.2X50ML        3.00\n'
              'Total Bon immediat                4.10\n',
        ),
      );
      expect(items(draft).last, ('Bon immediat', -410, null));
      expect(draft.total, Money(2090, euro));
      expect(draft.proof, TotalProof.doubtful);
    });

    test('what was left after a voucher is not the price', () {
      final draft = read(
        receipt().replaceAll('Bon immediat ', "Bon d'achat  "),
      );
      expect(draft.proof, isNot(TotalProof.proven));
      expect(draft.total, isNot(Money(2090, euro)));
    });

    test('nor is it when the discount does not explain it', () {
      final draft = read(receipt(off: '4.00', told: ''));
      expect(draft.proof, isNot(TotalProof.proven));
    });
  });

  group('the price of an article may stand under its name', () {
    test('after how many there were, each with its currency', () {
      final draft = read('''
         BELMARCHE
              SAS BLMCO
              14 Pl des Arts
       95240 Belleville en Parisis
           SIRET 12345678900012
           BIENVENUE
    FONTAINE EAU SOUR
        6 X 1,24 EUR          7,44 EUR A
       MONTANT DU              7,44 EUR
      CB SANS CONTACT          7,44 EUR
Nombre d'articles vendus= 6
 TOTAL ELIGIBLE TRD           7,44 EUR
 A RENDRE                       0,00 EUR
    ESPECES                    0,00 EUR
          RECAPITULATIF TVA
CODE TVA   MT. HT   MT. TVA    MT. TTC
A 5,50%    7,05      0,39      7,44
CARTE DE FIDELITE    3250390283065634451
ANCIEN SOLDE                         0,82
NOUVEAU SOLDE                        0,82
         16:49:55    12/12/2026
''');
      expect(draft.shop, 'BELMARCHE');
      expect(draft.day, Day(2026, 12, 12));
      expect(items(draft), [('FONTAINE EAU SOUR', 744, null)]);
      expect(draft.items.single.quantityMilli, 6000);
      expect(paid(draft), [('CB SANS CONTACT', 744)]);
      expect(draft.total, Money(744, euro));
      expect(draft.proof, TotalProof.proven);
    });

    test('after its bar code, and "Dt" is a part of it', () {
      final draft = read('''
            MARTEAU BLEU 013
        Belleville-lès-Vignes
         Tel. : 01 23 45 67 89
           www.marteaubleu.fr
                 Vente
                                     EUR
ELECTRICITE-PLOMBERIE
SIPHON LAVABO D32 PRISE M.A LAVER
H 3309039567600                   11.90
Dt Ecopart. unit. PMCB              0.04
TE REPIQUAGE MF12/17 + ROBINET MAL
H 3369390044000                    9.99
Dt Ecopart. unit. PMCB             0.04
                            __________
TOTAL (EUR)              21.89
Dt Ecopart. recycl PMCB            0.08
Carte bancaire               21.89 EUR
Ancien solde de points        :         62
            *** TVA EUR ***
Tva H 20.00% :    3.64    HT :   18.25
Total    TVA :    3.64    HT :   18.25
 013-10000654-048 0041 04/12/2026 10:03
${slip}MARTEAU BLEU
BELLEVILLE LES VIGNE
95370
MONTANT
   21,89 EUR
DEBIT
''');
      expect(draft.shop, 'MARTEAU BLEU');
      expect(items(draft), [
        ('SIPHON LAVABO D32 PRISE M.A LAVER', 1190, null),
        ('TE REPIQUAGE MF12/17 + ROBINET MAL', 999, null),
      ]);
      expect(draft.total, Money(2189, euro));
      expect(draft.proof, TotalProof.proven);
    });

    test('not the title of a shelf, nor a name that has its own', () {
      final draft = read('''
CHEZ LEA
>> EPICERIE
         2 X 1.00€                   2.00
SEL 0.90
         2 X 1.00€                   2.00
TOTAL 4.90
CB 4.90
''');
      expect(items(draft), [('SEL', 90, null)]);
    });
  });

  group('the shop', () {
    String receipt(String head, String foot) =>
        '$head\nLe 25 juillet 2026 à 15:58:21\nPAIN 6,15\nTotal 6,15 €\n'
        'Reçu      CARTE BANCAIRE     6,15\n'
        'TOT. ARTICLES ELIGIBLES TR  6,15\n$slip$foot';

    test(
      'is told by the slip of the card when only its town is at the top',
      () {
        final draft = read(
          receipt(
            'BELLEVILLE\nTéléphone : 01 23 45 67 89',
            'BELMARCHE BELLEVILLE\n95BELLEVILLE\n4791696\n',
          ),
        );
        expect(draft.shop, 'BELMARCHE');
        expect(draft.proof, TotalProof.proven);
        expect(
          read(
            receipt('BELLEVILLE', 'E.BELMARCHE\nBELLEVILLE LA GARE\n95130\n'),
          ).shop,
          'E.BELMARCHE',
        );
      },
    );

    test('is found though the figures of its town were read as letters', () {
      expect(
        read(
          receipt(
            'BELLEVILLE',
            'BELMARCHE BELLEVILLE\n9SBELLEVILLE\n4791696\n',
          ),
        ).shop,
        'BELMARCHE',
      );
    });

    test('is neither its opening hours nor its good words', () {
      final head = [
        'BELLEVILLE', 'Vous avez été accueilli par I', 'Du lundi au samedi', //
        'samedi de 9h à 21h', 'Le bon prix chaque jour.',
      ];
      expect(
        read(
          receipt(head.join('\n'), 'E.BELMARCHE\nBELLEVILLE LA GARE\n95130\n'),
        ).shop,
        'E.BELMARCHE',
      );
    });

    test('is the name at the top when the slip has another one', () {
      expect(
        read(receipt('CHEZ LEA', 'SARL DUPONT\nBELLEVILLE\n95130\n')).shop,
        'CHEZ LEA',
      );
    });

    test('is the name at the top when the slip has a longer form of it', () {
      for (final (head, foot) in [
        ('BELMARCHE', 'E BELMARCHE'),
        ('MARTIN', 'SA MARTIN'),
        ('DUPONT', 'BOULANGERIE DUPONT'),
      ]) {
        for (final town in ['BELLEVILLE\n95130\n', '']) {
          expect(read(receipt(head, '$foot\n$town')).shop, head);
        }
      }
    });

    test('is not who served, nor who bought', () {
      for (final person in [
        'Servi par Sophie', 'VENDEUR MARIE DUPONT', 'Client : MARTIN Paul', //
        'Hotesse : Sophie', 'Caissier: Paul', 'Votre conseillère Marie',
      ]) {
        for (final head in [
          'CHEZ LEA\n$person\n12 RUE DES ARTS', '$person\nCHEZ LEA', //
        ]) {
          expect(read(receipt(head, '')).shop, 'CHEZ LEA', reason: head);
        }
      }
    });

    test('is no town because the town ends as it does', () {
      for (final (head, foot) in [
        ('DENIS', 'PHARMACIE DENIS\n93200 SAINT DENIS\n'),
        ('BERT', 'CHEZ BERT\n80300 ALBERT\n'),
      ]) {
        expect(read(receipt(head, foot)).shop, head);
      }
    });

    test('may end with a point that ends no sentence', () {
      // The form of the company is no part of it.
      for (final (line, name) in [
        ('LE PAIN DORE S.A.R.L.', 'LE PAIN DORE'),
        ('CAFE DES ARTS S.A.', 'CAFE DES ARTS'),
        ('DUPONT & Cie.', 'DUPONT & Cie.'),
      ]) {
        expect(
          read(receipt('$line\n12 RUE DES ARTS\n34000 SETE', '')).shop,
          name,
        );
      }
    });

    test('is no slogan, however that ends', () {
      for (final words in [
        'Le plaisir de bien manger...', 'A votre service 7 jours sur 7.', //
        'A votre service 7j/7.', 'Vos courses, tout est là.',
        'Tout pour la maison de A à Z.', 'Bien manger dès 7 h.',
        'Le bon prix chaque jour.', 'Merci de votre visite !',
      ]) {
        expect(
          read(receipt('CHEZ LEA\n$words\n12 RUE DES ARTS\n34000 SETE', ''))
              .shop,
          'CHEZ LEA',
          reason: words,
        );
      }
    });

    test('is not the company that keeps it, however that is written', () {
      for (final company in [
        'LEFEVRE ET FILS S.A.R.L.', 'BOULANGERIE LEFEVRE S.A.S.', //
        'STE DUPONT ET FILS S.A.', 'SARL LEFEVRE ET FILS', 'S.A.R.L. LEFEVRE',
      ]) {
        expect(
          read(receipt('CHEZ LEA\n$company\n12 RUE DES ARTS\n34000 SETE', ''))
              .shop,
          'CHEZ LEA',
          reason: company,
        );
      }
    });

    test('may stand beside its till, or name a client', () {
      for (final till in ['BELMARCHE CAISSE 3', 'BELMARCHE - Caisse 02']) {
        expect(read(receipt(till, '')).shop, 'BELMARCHE');
      }
      expect(read(receipt('AU CLIENT ROI', '')).shop, 'AU CLIENT ROI');
    });

    test('may have an hour in its name', () {
      expect(read(receipt('EPICERIE 24H', '')).shop, 'EPICERIE 24H');
      for (final hours in ['Ouvert jusqu’à 22h', '9h30-20h', '9 h à 21 h']) {
        expect(read(receipt('CHEZ LEA\n$hours', '')).shop, 'CHEZ LEA');
        expect(read(receipt(hours, 'CHEZ LEA\n')).shop, 'CHEZ LEA');
      }
    });

    test('keeps a town that is no other name', () {
      expect(read(receipt('BELLEVILLE', '')).shop, 'BELLEVILLE');
    });
  });

  group('a discount that has a name', () {
    /// What the only discount of [lines] is of.
    String? of(List<String> lines, String total) {
      final draft = read(
        ['CHEZ LEA', ...lines, 'TOTAL $total', 'CB $total'].join('\n'),
      );
      final off = draft.items.singleWhere((one) => one.amount.isNegative);
      return switch (off.discountOf) {
        final at? => draft.items[at].label,
        null => null,
      };
    }

    test('is of no other when its article was not read, the first even', () {
      expect(
        of([
          'BEURRE DOUX',
          'PAIN 1,20',
          'REMISE BEURRE -0,50',
          'LAIT 0,95',
        ], '4,15'),
        isNull,
      );
      expect(
        of([
          'SIPHON LAVABO', 'H 3309039567600 11.9', //
          'ROBINET MURAL', 'H 3369390044000 9.99', 'REMISE SIPHON -1.00',
          'JOINT PLAT', 'H 3369390044001 2.00',
        ], '22.89'),
        isNull,
      );
    });

    test('is of the size that it says', () {
      const some = ['COCA 1L5 3,00', 'COCA 33CL 2,00'];
      expect(
        of([...some, 'REMISE COCA 1L5 -0,50', 'LAIT 1,00'], '5,50'),
        some.first.substring(0, 8),
      );
      expect(
        of([...some, 'REMISE COCA 33CL -0,50', 'LAIT 1,00'], '5,50'),
        'COCA 33CL',
      );
      expect(
        of([...some, 'REMISE COCA -0,50', 'LAIT 1,00'], '5,50'),
        'COCA 33CL',
      );
      // A size that nobody has says nothing.
      expect(
        of([...some, 'REMISE COCA 2E -0,50', 'LAIT 1,00'], '5,50'),
        'COCA 33CL',
      );
    });

    test('is of its size however that is written', () {
      for (final (big, small) in [
        ('1,5L', '0,5L'), ('1.5L', '0.5L'), ('50 CL', '33 CL'), //
        ('500 G', '1 KG'), ('1L5', '50CL'), ('2L', '250ML'),
      ]) {
        final some = ['COCA $big 3,00', 'COCA $small 2,00', 'LAIT 1,00'];
        for (final (size, article) in [(big, some[0]), (small, some[1])]) {
          expect(
            of([...some, 'REMISE COCA $size -0,50', 'PAIN 1,00'], '6,50'),
            article.substring(0, article.length - 5),
            reason: '$size of $big and $small',
          );
        }
      }
      expect(
        of([
          'COCA 1L5 3,00', 'COCA 50CL 2,00', 'REMISE COCA 1,5L -0,50', //
          'LAIT 1,00',
        ], '5,50'),
        'COCA 1L5',
      );
      // A pack is of one, and of all; a half, and what was weighed, say none.
      for (final (article, discount) in [
        ('LAIT DEMI ECREME 6X1L', 'LAIT 6L'),
        ('LAIT DEMI ECREME 6 X 1L', 'LAIT 1L'),
        ('YAOURT 4X125G', 'YAOURT 500G'),
        ('BIERE 1/2L', 'BIERE 50CL'),
      ]) {
        expect(
          of([
            '$article 6,00', 'REMISE $discount -1,00', 'RIZ AU LAIT 2,00', //
            'PAIN 1,00',
          ], '8,00'),
          article,
        );
      }
      // The letter of a tax is no unit, and a price is no size.
      for (final tax in ['G', 'L']) {
        expect(
          of([
            'COCA ZERO 2,00 $tax', 'COCA COLA 3,00 $tax', //
            'REMISE COCA -2,00 $tax', 'LAIT 1,00 $tax',
          ], '4,00'),
          'COCA COLA',
        );
      }
      // The only one that is named so has another size, and one that is named
      // more loosely says none.
      expect(
        of([
          'LAIT ENTIER 1L 6,00', 'REMISE LAIT 2L -1,00', //
          'RIZ AU LAIT 2,00', 'PAIN 1,00',
        ], '8,00'),
        isNull,
      );
      // Nor when the amount of the one that has another size was not read.
      expect(
        of([
          'PAIN DE MIE 1,00', 'LAIT ENTIER 1L 1,2', 'RIZ AU LAIT 2,00', //
          'PAIN 1,00', 'REMISE LAIT 2L -0,20',
        ], '5,00'),
        isNull,
      );
      // A size may be written as a price is.
      for (final (lines, article) in [
        (['COCA 0,50L 1,20', 'COCA 2L 2,00', 'REMISE COCA 1,50L -0,20'], null),
        (['COCA 0,50L 1,20', 'EAU 2,00', 'REMISE COCA 1L5 -0,20'], null),
        (
          ['COCA 1L5 2,20', 'COCA 0,50L 1,00', 'REMISE COCA 1,50L -0,20'],
          'COCA 1L5',
        ),
        (
          [
            'VIN ROUGE 0,75L 2,00',
            'VIN BLANC 75CL 1,20',
            'REMISE VIN 1L -0,20',
          ],
          null,
        ),
        (
          ['VIN ROUGE 0,75L 2,20', 'PAIN 1,00', 'REMISE VIN 75CL -0,20'],
          'VIN ROUGE',
        ),
        // What was weighed is not its size.
        (
          ['TOMATES 0,732 KG 2,19', 'PAIN 1,01', 'REMISE TOMATES 500G -0,20'],
          'TOMATES 0,732 KG',
        ),
      ]) {
        expect(of(lines, '3,00'), article, reason: '$lines');
      }
      // No article has the size that it says.
      for (final some in [
        ['COCA 1L5 3,00', 'PAIN 2,00', 'REMISE COCA 33CL -0,50'],
        ['PAIN 2,00', 'COCA 1L5 3,00', 'REMISE COCA 33CL -0,50'],
      ]) {
        expect(of([...some, 'LAIT 1,00'], '5,50'), isNull);
      }
      // One whose size is not printed may be it.
      expect(
        of([
          'COCA 3,00', 'PAIN 2,00', 'REMISE COCA 33CL -0,50', 'LAIT 1,00', //
        ], '5,50'),
        'COCA',
      );
    });

    test('is not of a line of the head', () {
      for (final (head, discount) in [
        ('Client : MARTIN Paul', 'CLIENT'), ('Caisse 3', 'CAISSE'), //
        ('Magasin de Sete', 'MAGASIN'), ('Bienvenue', 'BIENVENUE'),
        ('www.belmarche.fr', 'BELMARCHE'),
        ('SAS BELMARCHE DISTRIBUTION', 'BELMARCHE'),
        ('Votre conseiller : Sophie', 'CONSEILLER'),
        ('Client 123456', 'CLIENT'), ('Caisse 024', 'CAISSE'),
        ('BELMARCHE DISTRIBUTION S.A.S.', 'BELMARCHE'),
      ]) {
        for (final heads in [
          [head],
          [head, '12 RUE DES ARTS', '34000 SETE'],
        ]) {
          expect(
            of([
              ...heads, 'PAIN 1,00', 'REMISE $discount -0,50', 'LAIT 1,00', //
            ], '1,50'),
            'PAIN',
            reason: '$heads',
          );
        }
      }
      // An article may stand under all that.
      expect(
        of([
          'Caisse 3', '12 RUE DES ARTS', 'BEURRE DOUX', 'PAIN 1,20', //
          'REMISE BEURRE -0,50', 'LAIT 0,95',
        ], '4,15'),
        isNull,
      );
      // Nor is a line of the head when it ends as a price does.
      for (final lines in [
        ['10234 COCA COLA 2,3', '10235 COCA ZERO 2,00', 'PAIN 1,00'],
        ['COCA COLA 2,3', 'TICKET BUS 1,7', 'COCA ZERO 2,00', 'PAIN 1,00'],
        ['COCA COLA 2,3', 'Caisse 3', 'COCA ZERO 2,00', 'PAIN 1,00'],
        ['COCA COLA VANILLE 1.', 'COCA ZERO 2,00', 'PAIN 1,00'],
      ]) {
        expect(
          of([...lines, 'REMISE COCA -0,20'], '5,10'),
          isNull,
          reason: '$lines',
        );
      }
      // The title of a shelf is no article.
      expect(
        of([
          '>> BEURRE', 'BEURRE DOUX 2,00', 'PAIN 1,00', //
          'REMISE BEURRE -0,20',
        ], '2,80'),
        'BEURRE DOUX',
      );
    });

    test('is not of the one above when another is nearly called so', () {
      for (final (article, discount) in [
        ('YAOURT', 'YAOURTS'), ('YAOURT NAT 500G', 'YAOURT NATURE'), //
      ]) {
        expect(
          of([
            '$article 2,00',
            'PAIN 1,00',
            'REMISE $discount -0,50',
            'LAIT 1,00',
          ], '3,50'),
          isNull,
        );
      }
      // Words that are of no article.
      expect(
        of(['PAIN 1,00', 'REMISE CLIENT -0,50', 'LAIT 1,00'], '1,50'),
        'PAIN',
      );
      // The one above is nearly called so.
      expect(
        of([
          'PAIN 1,00',
          'YAOURT 2,00',
          'REMISE YAOURTS -0,50',
          'LAIT 1,00',
        ], '3,50'),
        'YAOURT',
      );
    });
  });

  group('a discount right under an article', () {
    test('is of that article when others follow', () {
      final draft = read('''
CHEZ LEA
PAIN 2,00
REMISE -0,50
LAIT 1,00
REMISE -0,20
TOTAL 2,30
CB 2,30
''');
      expect(items(draft), [
        ('PAIN', 200, null),
        ('REMISE', -50, 0),
        ('LAIT', 100, null),
        // It may be of all that was bought.
        ('REMISE', -20, null),
      ]);
    });

    test('is not when it is more than the article', () {
      final draft = read(
        'CHEZ LEA\nPAIN 2,00\nREMISE -2,50\nLAIT 3,00\nTOTAL 2,50\nCB 2,50',
      );
      expect(items(draft)[1], ('REMISE', -250, null));
    });
  });

  group('an article whose amount was not read', () {
    int? ofWhat(String text) =>
        read(text).items.where((one) => one.amount.isNegative).first.discountOf;

    test('has the discount right under it, and not the one above it', () {
      expect(
        ofWhat('''
CHEZ LEA
PAIN 1,20
BEURRE DOUX 2,5
REMISE -0,50
LAIT 0,95
TOTAL 4,15
CB 4,15
'''),
        null,
      );
      // Its amount is gone altogether.
      expect(
        ofWhat('''
CHEZ LEA
PAIN 1,20
BEURRE DOUX
REMISE -0,50
LAIT 0,95
TOTAL 4,15
CB 4,15
'''),
        null,
      );
    });

    test('has the discount that names it, wherever it stands', () {
      expect(
        ofWhat('''
CHEZ LEA
BEURRE DOUX 2,5
PAIN 1,20
REMISE BEURRE -0,50
LAIT 0,95
TOTAL 4,15
CB 4,15
'''),
        null,
      );
      expect(
        ofWhat('''
CHEZ LEA
PAIN 1,20
BEURRE DOUX 2,5
BEURRE SALE 2,00
LAIT 0,95
REMISE BEURRE -0,50
TOTAL 6,15
CB 6,15
'''),
        null,
      );
    });

    test('has the discount that is told again under what was paid', () {
      final draft = read('''
CHEZ LEA
LAIT 1,00
LAIT DE COCO 3,0
TOTAL 4,00
BON IMMEDIAT 0,50
RESTE A PAYER 3,50
CB 3,50
LAIT DE COCO 0,50
TOTAL BON IMMEDIAT 0,50
''');
      expect(draft.total, Money(350, euro));
      expect(items(draft), [('LAIT', 100, null), ('BON IMMEDIAT', -50, null)]);
    });
  });

  test('of two articles that a discount names, it is of the one above it', () {
    final draft = read(
      'CHEZ LEA\nYAOURT FRAISE 2,00\nYAOURT NATURE 2,00\n'
      'REMISE YAOURT -0,50\nTOTAL 3,50\nCB 3,50',
    );
    expect(items(draft).last, ('REMISE YAOURT', -50, 1));
    final apart = read(
      'CHEZ LEA\nYAOURT FRAISE 2,00\nYAOURT NATURE 2,00\nPAIN 1,00\n'
      'REMISE YAOURT -0,50\nTOTAL 4,50\nCB 4,50',
    );
    expect(items(apart).last, ('REMISE YAOURT', -50, null));
  });

  test('the sign of a rate may stand in the head of the table alone', () {
    ReceiptDraft taxed(String row) => read('''
Le 25 juillet 2026 à 15:58:21
THON ENTIER 6,15
YAOURT A BOIRE 24 3,79
Total 9,94 €
TVA% TVA Net Brut
$row
Reçu CARTE BANCAIRE 9,94
''');
    final draft = taxed('5,50 0,52 9,42 9,94\nBrut 0,52 9,42 9,94');
    expect(draft.proof, TotalProof.proven);
    expect(
      [for (final one in draft.vat) (one.rateBp, one.amount)],
      [(550, Money(52, euro))],
    );
    // Each article was rounded by itself.
    expect(taxed('5,50 0,54 9,40 9,94').proof, TotalProof.proven);
    // Those that the rate does not give are something else.
    expect(taxed('5,50 0,60 9,34 9,94').proof, isNot(TotalProof.proven));
    expect(taxed('5,50 1,52 8,42 9,94').proof, isNot(TotalProof.proven));
    expect(taxed('5,50 0,52 9,42 9,95').proof, isNot(TotalProof.proven));
  });

  group('what meal vouchers could have paid', () {
    String receipt({String paid = '0,00', String card = '9,94'}) =>
        '''
Le 25 juillet 2026 à 15:58:21
*THON ENTIER.. 6,15
YAOURT A BOIRE 24.. 3,79
Total 9,94 €
TVA% TVA Net Brut
5,50 0,52 9,42 9,94
Brut 0,52 9,42 9,94
Reçu CARTE BANCAIRE $card
TOT. ARTICLES ELIGIBLES TR 6,15
TOT. PAIEMENTS PAR TR $paid
2 Articles
Votre solde étai..: 0,00
Nouveau solde : 0,00
''';

    test('says nothing against a total that was paid', () {
      expect(read(receipt()).proof, TotalProof.proven);
      expect(read(receipt(paid: '6,00')).proof, TotalProof.proven);
    });

    test('leaves the doubt when what was paid is something else', () {
      expect(
        read(receipt(paid: '6,00', card: '3,94')).proof,
        isNot(TotalProof.proven),
      );
    });
  });

  test('eng_025_v_34', () {
    ReceiptDraft taken(String how) => read('''
THE BIO 9,30
PAIN 2,00
TOTAL 11,30
$how 3,10
RESTE A PAYER 8,20
CB 8,20
BONS DE REDUCTION
BON IMMEDIAT 3,10
THE BIO
TOTAL BON IMMEDIAT 3,10
''');
    final draft = taken('BON IMMEDIAT');
    expect((draft.total?.minor, draft.proof), (820, TotalProof.proven));
    expect(items(draft), [
      ('THE BIO', 930, null),
      ('BON IMMEDIAT', -310, 0),
      ('PAIN', 200, null),
    ]);
    final voucher = taken("BON D'ACHAT");
    expect(
      voucher.total?.minor == 820 && voucher.proof == TotalProof.proven,
      isFalse,
    );
  });

  test('eng_025_v_35', () {
    final draft = read('''
FONTAINE EAU
6 X 1,24 EUR 7,44 EUR
TOTAL 7,44 EUR
CB 7,44
''');
    expect(items(draft), [('FONTAINE EAU', 744, null)]);
    expect(draft.items.single.quantityMilli, 6000);
  });

  test('eng_025_v_36', () {
    expect(items(read('FROMAGE 1,79\nREMISE -0,36\nPAIN 1,00\nTOTAL 2,43')), [
      ('FROMAGE', 179, null),
      ('REMISE', -36, 0),
      ('PAIN', 100, null),
    ]);
    expect(items(read('FROMAGE 1,79\nPAIN 1,00\nREMISE -0,36\nTOTAL 2,43')), [
      ('FROMAGE', 179, null),
      ('PAIN', 100, null),
      ('REMISE', -36, null),
    ]);
  });

  test('eng_025_v_37', () {
    final draft = read('''
BELLEVILLE
PAIN 1,20
TOTAL 1,20
CB 1,20
LE 25/07/26 A 16:00:01
BELMARCHE BELLEVILLE
95130 BELLEVILLE
''');
    expect(draft.shop, 'BELMARCHE');
  });
}
