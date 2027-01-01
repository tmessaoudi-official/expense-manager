import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// ENG-025: what the lines of a receipt say. The real ones are never kept
/// here: these have the same layout and invented figures.
void main() {
  final euro = Currency.of('EUR');
  final dinar = Currency.of('TND');
  final today = Day(2026, 12, 31);

  ReceiptDraft read(
    String text, {
    Currency? account,
    List<String> known = const ['CARREFOUR', 'MONOPRIX', 'LIDL'],
  }) => readReceipt(
    text.split(RegExp(r'\s*(?:\n| / )\s*')),
    country: account == dinar ? 'TN' : 'FR',
    accountCurrency: account ?? euro,
    payees: PayeeFinder([
      for (final name in known)
        (payeeId: name, pattern: name, match: AliasMatch.contains),
    ]),
    today: today,
  );
  List<(String, int)> items(ReceiptDraft draft) => [
    for (final one in draft.items) (one.label, one.amount.minor),
  ];
  List<(String, int)> payments(ReceiptDraft draft) => [
    for (final one in draft.payments) (one.label, one.amount.minor),
  ];
  List<(int, int)> vat(ReceiptDraft draft) => [
    for (final one in draft.vat) (one.rateBp, one.amount.minor),
  ];

  test('eng_025_v_1', () {
    final draft = read(
      'CARREFOUR CITY / 12/03/2026 14:02 / PAIN 1,20 / LAIT 0,95 / '
      'TOTAL TTC 2,15 / CB 2,15',
      known: ['CARREFOUR'],
    );
    expect(draft.payeeId, 'CARREFOUR');
    expect(draft.day, Day(2026, 3, 12));
    expect(draft.total, Money(215, euro));
    expect(draft.proof.basisPoints, 9500);
    expect(items(draft), [('PAIN', 120), ('LAIT', 95)]);
    expect(payments(draft), [('CB', 215)]);
  });

  test('eng_025_v_2', () {
    final draft = read(
      'MONOPRIX / 05/11/26 / YAOURT 2,300 / EAU 0,900 / TIMBRE FISCAL 0,100 / '
      'TOTAL 3,300 / ESPECES 5,000 / RENDU 1,700',
      account: dinar,
    );
    expect(draft.day, Day(2026, 11, 5));
    expect(draft.total, Money(3300, dinar));
    expect(draft.stampDuty, Money(100, dinar));
    expect(items(draft), [('YAOURT', 2300), ('EAU', 900)]);
    expect(payments(draft), [('ESPECES', 5000), ('RENDU', -1700)]);
    expect(draft.proof.basisPoints, 9500);
  });

  test('what each way to pay paid is without the money given back', () {
    List<(String, int)> paid(String text) => [
      for (final one in read(text).paidWith) (one.label, one.amount.minor),
    ];
    expect(paid('PAIN 18,00 / TOTAL 18,00 / ESPECES 20,00 / RENDU 2,00'), [
      ('ESPECES', 1800),
    ]);
    expect(
      paid(
        'PAIN 18,00 / TOTAL 18,00 / TITRES RESTAURANT 8,00 / ESPECES 20,00 / '
        'RENDU 10,00',
      ),
      [('TITRES RESTAURANT', 800), ('ESPECES', 1000)],
    );
    // Wherever the cash stands.
    expect(
      paid('PAIN 18,00 / TOTAL 18,00 / ESPECES 20,00 / CB 8,00 / RENDU 10,00'),
      [('ESPECES', 1000), ('CB', 800)],
    );
    expect(paid('PAIN 18,00 / TOTAL 18,00 / CB 18,00'), [('CB', 1800)]);
    // Nothing given back is no way to pay.
    expect(paid('PAIN 18,00 / TOTAL 18,00 / CB 18,00 / RENDU 0,00'), [
      ('CB', 1800),
    ]);
    // Whatever stands before the word, and in one sum.
    expect(
      paid(
        'PAIN 30,00 / TOTAL 30,00 / PAIEMENT ESPECES 20,00 / CB 12,00 / '
        'RENDU 2,00',
      ),
      [('PAIEMENT ESPECES', 1800), ('CB', 1200)],
    );
    expect(
      paid(
        'PAIN 18,00 / TOTAL 18,00 / ESPECES 10,00 / ESPECES 10,00 / '
        'RENDU 2,00',
      ),
      [('ESPECES', 1800)],
    );
    // One letter misread is still cash, and cash that all came back paid
    // nothing.
    for (final cash in ['E5PECES', 'ESPEGES', 'ESPECE']) {
      expect(
        paid('PAIN 33,00 / TOTAL 33,00 / $cash 20,00 / CB 15,00 / RENDU 2,00'),
        [(cash, 1800), ('CB', 1500)],
      );
    }
    for (final ways in [
      'CB 18,00 / ESPECES 10,00',
      'ESPECES 10,00 / CB 18,00',
    ]) {
      expect(paid('PAIN 18,00 / TOTAL 18,00 / $ways / RENDU 10,00'), [
        ('CB', 1800),
      ]);
    }
    // One way alone: what came back is of it, whatever it is called.
    expect(
      paid('PAIN 18,00 / TOTAL 18,00 / TITRES RESTAURANT 20,00 / RENDU 2,00'),
      [('TITRES RESTAURANT', 1800)],
    );
  });

  test('of which way the money came back is never guessed', () {
    for (final way in ['REGLEMENT COMPTANT', 'RECU', 'PAYE']) {
      final draft = read(
        'PAIN 33,00 / TOTAL 33,00 / $way 20,00 / CB 15,00 / RENDU 2,00',
      );
      expect(draft.paidWith, draft.payments, reason: way);
      expect(draft.paidWith, hasLength(3), reason: way);
    }
    // A way that was not read makes of the other no only one.
    for (final way in [
      'ESPECES ??,??', 'ESPECES', 'ESPCES 20,00', 'CHEQUE ??,??', //
      'LIQUIDE 20,00', 'ESPECES 0,00',
    ]) {
      final draft = read(
        'PAIN 33,00 / TOTAL 33,00 / $way / CB 15,00 / RENDU 2,00',
      );
      expect(draft.paidWith, draft.payments, reason: way);
    }
    // Less cash than what came back.
    final draft = read(
      'PAIN 14,00 / TOTAL 14,00 / ESPECES 1,00 / CB 15,00 / RENDU 2,00',
    );
    expect(draft.paidWith, draft.payments);
  });

  test('eng_025_v_3', () {
    final draft = read(
      'ARTICLE 18,40 / SOUS-TOTAL 18,40 / REMISE -2,00 / TOTAL 16,40',
    );
    expect(draft.total, Money(1640, euro));
    expect(items(draft), [('ARTICLE', 1840), ('REMISE', -200)]);
    expect(draft.proof.basisPoints, 9500);
  });

  test('eng_025_v_4', () {
    final draft = read('TOTAL 1O,5O');
    expect(draft.total, Money(1050, euro));
    expect(draft.proof.basisPoints, 7000);
    expect(read('TOTAL l2,I0').total, Money(1210, euro));
    // Letters alone are no amount.
    expect(read('TOTAL lO,Il').total, isNull);
  });

  test('eng_025_v_5', () {
    final draft = read('PAIN 3,00 / LAIT 4,50 / 7,50');
    expect(draft.total, Money(750, euro));
    expect(draft.proof.basisPoints, 6000);
  });

  test('eng_025_v_6', () {
    final draft = read('PAIN 3,00 / LAIT 4,50 / 8,50');
    expect(draft.total, isNull);
    expect(draft.proof.basisPoints, 0);
    expect(draft.items, hasLength(2));
  });

  test('eng_025_v_7', () {
    expect(read('31/02/2026').day, isNull);
    expect(read('12/03/2031').day, isNull);
    expect(read('30/12/2024').day, isNull);
    // The one that cannot be does not hide the one that can.
    expect(read('31/02/2026 / 12/03/2026').day, Day(2026, 3, 12));
  });

  test('eng_025_v_8', () {
    expect(vat(read('TVA 20,00% 0,36 / TVA 5,50% 0,11')), [
      (2000, 36),
      (550, 11),
    ]);
  });

  test('eng_025_v_9', () {
    for (final (text, quantity) in [
      ('2 x 1,50 / CROISSANT 3,00', 2000),
      ('CROISSANT 2 x 1,50 3,00', 2000),
      ('CROISSANT 1,50 2 3,00', 2000),
      ('2 x 1,50 CROISSANT 3,00', 2000),
      ('0,350 kg x 12,90 / CROISSANT 3,00', 350),
    ]) {
      final draft = read(text);
      expect(items(draft), [('CROISSANT', 300)], reason: text);
      expect(draft.items.single.quantityMilli, quantity, reason: text);
    }
  });

  test('eng_025_v_10', () {
    final dinars = read('TOTAL 12,500', account: dinar);
    expect(dinars.total, Money(12500, dinar));
    expect(dinars.isAmbiguous, isFalse);
    final euros = read('TOTAL 12,500');
    expect(euros.total, Money(1250000, euro));
    expect(euros.isAmbiguous, isTrue);
  });

  test('the currency is that of the paper only when it has one sign', () {
    for (final (text, isPrinted) in [
      ('PAIN 2,500 DT / VIN 3,000', true),
      ('TOTAL 20,00', false),
      ('TOTAL 20,00 € / 66,000 DT', false),
    ]) {
      final draft = read(text, account: dinar);
      expect(draft.currency, dinar, reason: text);
      expect(draft.isCurrencyPrinted, isPrinted, reason: text);
    }
  });

  test('eng_025_v_11', () {
    final draft = read('؟؟ / مرحبا / ۱۲');
    expect([
      draft.payeeId,
      draft.shop,
      draft.day,
      draft.total,
      draft.stampDuty,
    ], everyElement(isNull));
    expect([...draft.items, ...draft.vat, ...draft.payments], isEmpty);
    expect(draft.unread, 0);
  });

  // The whole of a supermarket: two ways to pay, taxes in a table, good news
  // under the total, and the name of the shop only at the bottom.
  const supermarket = '''
ZA des Moulins
34000 Villeneuve
Ticket de vente
Yaourt nature 1,40 1 1,40 A T
Réduction Lidl Plus -0,30
Lait demi-écrémé 0,80 6 4,80 A T
Lessive 9,60 1 9,60 B
Total éligible TR 5,90
A payer 15,50
Titres Restaurant 5,90
Carte 9,60
Nombre de lignes: 11
TVA HT TTC
A 5,5% 5,90 0,31 5,59
B 20% 9,60 1,60 8,00
Total Promotion 0,30
Vous avez économisé 0,30 EUR
Payé en Titres Restaurant
MONTANT 5,90 EUR
Lidl Plus
0111 222222/02 21.12.26 10:20''';

  test('eng_025_v_12', () {
    final draft = read(supermarket);
    expect(draft.total, Money(1550, euro));
    expect(draft.proof.basisPoints, 9500);
    expect(items(draft), [
      ('Yaourt nature', 140),
      ('Réduction Lidl Plus', -30),
      ('Lait demi-écrémé', 480),
      ('Lessive', 960),
    ]);
    expect(draft.items[2].quantityMilli, 6000);
    expect(payments(draft), [('Titres Restaurant', 590), ('Carte', 960)]);
    expect(vat(draft), [(550, 31), (2000, 160)]);
    expect(draft.day, Day(2026, 12, 21));
    expect(draft.payeeId, 'LIDL');
    expect(draft.unread, 0);
  });

  test('a card that was not read makes no smaller total certain', () {
    for (final card in ['', 'Carte 9,\n', 'Corle 9 60\n']) {
      final text = supermarket.replaceFirst('Carte 9,60\n', card);
      final draft = read(text);
      expect(draft.total?.minor, 1550, reason: card);
      // The things bought and the taxes say it both; but not what was paid.
      expect(draft.proof, TotalProof.doubtful, reason: card);
      // Nor when a thing bought was not read either: the taxes still say it.
      final less = text.replaceFirst('Lessive 9,60 1 9,60 B\n', '');
      expect(read(less).total?.minor, 1550, reason: card);
      expect(read(less).proof, TotalProof.doubtful, reason: card);
      // Nothing says it any more: the slip of the other card does not.
      final none = less.replaceFirst('B 20% 9,60 1,60 8,00\n', '');
      expect(read(none).proof, isNot(TotalProof.proven), reason: card);
      expect(read(none).total?.minor, isNot(590), reason: card);
    }
  });

  test('a payment is no thing bought, and a glued total is read', () {
    final draft = read(
      'TOTAL26,40 / Carte 17,60 / Corle 8,80 / MONTANT 8,80 / MONTANT 17,60',
    );
    expect(draft.items, isEmpty);
    // One of the two payments was not read, so nothing proves it.
    expect(draft.total?.minor, 2640);
    expect(draft.proof, isNot(TotalProof.proven));
    expect(read('Carte 17,60 / Corle 8,80 / MONTANT 8,80').items, isEmpty);
    // The number of a loyalty card, at the top, ends nothing.
    expect(
      read('CARTE FIDELITE 123456 / PAIN 1,20 / TOTAL 1,20').proof,
      TotalProof.proven,
    );
  });

  test('the name of a way to pay, alone, hides no proof', () {
    final draft = read('LAIT / TOTAL 2,15 / CB 2,15 / CARTE BANCAIRE / 14:02');
    expect(draft.proof, TotalProof.proven);
  });

  test('eng_025_v_13', () {
    // Two totals, and nothing tells which.
    final draft = read('PAIN 1,20 / TOTAL 9,00 / TOTAL 8,00');
    expect(draft.total, isNull);
    expect(draft.proof.basisPoints, 0);
    // The same twice is one.
    for (final again in ['TOTAL', 'A PAYER']) {
      final same = read('PAIN 1,20 / TOTAL 9,00 / $again 9,00');
      expect(same.total?.minor, 900);
      expect(same.proof.basisPoints, 7000);
    }
  });

  test('eng_025_v_14', () {
    // One price was not read: what was paid proves the total all the same.
    final draft = read('PAIN 1,20 / LAIT 0,9S / TOTAL 2,15 / CB 2,15');
    expect(draft.total, Money(215, euro));
    expect(draft.proof.basisPoints, 9500);
    expect(items(draft), [('PAIN', 120)]);
    expect(draft.unread, 1);
  });

  test('eng_025_v_15', () {
    // What was bought says one total, what was paid another.
    final draft = read('PAIN 1,20 / TOTAL 1,20 / TOTAL 1,00 / CB 1,00');
    expect(draft.total, Money(100, euro));
    expect(draft.proof.basisPoints, 6000);
    // A discount after a first total.
    final less = read(
      'PAIN 9,00 / TOTAL 9,00 / CARTE FIDELITE -2,00 / NET A PAYER 7,00 / CB 7,00',
    );
    expect(less.total, Money(700, euro));
    // What was paid could not be read: the first is right for the things
    // bought, and is not certain.
    final unpaid = read('PAIN 9,00 / TOTAL 9,00 / BON -2, / NET A PAYER 7,00');
    expect(unpaid.proof, TotalProof.doubtful);
  });

  // How many things were bought stands before the word, the amount may be alone
  // under it, and the tax is the difference of two columns.
  const grocer = '''
CHEZ LEA
ZAC DES TILLEULS
34000 VILLENEUVE
04.67.00.00.00
SIRET : 123 456 789 00012
Prix
Nr Carte: 1234567890
VILLENEUVEDIS
CHIPS PAPRIKA 1.49€
RIZ ROND 2.39€
2 TOTAL 3.88€
Carte Bancaire 3.88€
VILLENEUVEDIS 3.88€
CD TVA HT TTC
1 5.50% 3.68€ 3.88€
0111 002 33333 444444 10:20:30 21/DEC/26
DE 9H A 20H''';

  test('eng_025_v_16', () {
    for (final text in [
      grocer,
      grocer.replaceFirst('2 TOTAL 3.88€', '2TOTAL\n3.88€'),
      // The sign of the euro is read as an eight.
      grocer.replaceFirst('Bancaire 3.88€', 'Bancaire 3,888'),
    ]) {
      final draft = read(text);
      expect(draft.total, Money(388, euro));
      expect(draft.proof.basisPoints, 9500);
      expect(items(draft), [('CHIPS PAPRIKA', 149), ('RIZ ROND', 239)]);
      expect(payments(draft), [('Carte Bancaire', 388)]);
      expect(vat(draft), [(550, 20)]);
      expect(draft.day, Day(2026, 12, 21));
      expect(draft.shop, 'CHEZ LEA');
      expect(draft.unread, 0);
    }
  });

  test('a tax that the rate does not make is not one', () {
    expect(vat(read('1 5.50% 3.00€ 3.88€')), isEmpty);
    expect(vat(read('1 20% 10,00 12,00')), [(2000, 200)]);
    expect(vat(read('TOTAL 1,00 / 10% 5,00')), isEmpty);
  });

  test('an eight is a sign only where the paper has signs', () {
    expect(items(read('PAIN 1,208 / LAIT 0,95 / TOTAL 2,15')), [('LAIT', 95)]);
    expect(items(read('PAIN 1,208 / LAIT 0,95€ / TOTAL 2,15€')), [
      ('PAIN', 120),
      ('LAIT', 95),
    ]);
    // A dinar has three decimals.
    expect(items(read('PAIN 1,208 DT / TOTAL 1,208 DT', account: dinar)), [
      ('PAIN', 1208),
    ]);
  });

  test('a day is read as it is printed', () {
    for (final text in [
      '12/03/2026', '12/03/26', '12-03-2026', '12-03-26', '12.03.2026', //
      '12.03.26', '2026-03-12', 'LE 12/03/26 A 14:02',
      '12/MAR/26', '12 mars 2026', '12-Mar-2026', '12 MARS 26',
    ]) {
      expect(read(text).day, Day(2026, 3, 12), reason: text);
    }
    for (final text in ['12/03-26', '1.234.567', '12/03/202', '112/03/26']) {
      expect(read(text).day, isNull, reason: text);
    }
    for (final (word, month) in [
      ('JANV', 1), ('févr.', 2), ('AVRIL', 4), ('APR', 4), ('MAI', 5), //
      ('JUIN', 6), ('JUL', 7), ('JUILLET', 7), ('AOÛT', 8), ('AUG', 8),
      ('SEPT', 9), ('OCT', 10), ('NOV', 11), ('Décembre', 12),
    ]) {
      expect(read('3 $word 2026').day, Day(2026, month, 3), reason: word);
    }
    for (final text in [
      '12 MARCHE 26',
      '12 JUI 26',
      '31 FEV 2026',
      '3 MA 26',
    ]) {
      expect(read(text).day, isNull, reason: text);
    }
  });

  test('the currency is that of the paper', () {
    for (final (text, code) in [
      ('PAIN 1,200 DT / TOTAL 1,200', 'TND'),
      ('TOTAL 1,20 €', 'EUR'),
      ('TOTAL EUR 1,20', 'EUR'),
      // Two are no answer.
      ('TOTAL 1,20 / 1 EUR = 3,400 TND', 'EUR'),
    ]) {
      expect(read(text).currency.code, code, reason: text);
    }
    expect(read('TOTAL 1,20 €', account: dinar).total, Money(120, euro));
    expect(read('TOTAL 1 234,50 €').total, Money(123450, euro));
  });

  test('the amount of a total may stand under it', () {
    expect(read('PAIN 2,00 / TOTAL / 2,00 / CB 2,00').total?.minor, 200);
    // The next line is about something else.
    expect(read('TOTAL / CB 2,00').total, isNull);
  });

  test('a name is not an address, a number or a price', () {
    for (final text in [
      'BIENVENUE / 12 RUE DES LILAS / TEL 0467000000 / CHEZ LEA / PAIN 1,20',
      '34000 MONTPELLIER / CHEZ LEA',
      'PAIN 1,20 / CHEZ LEA',
      // A drawing read as words.
      'JE BURN a GAS / espace / CHEZ LEA / ZAC DES TILLEULS / 34000 SETE',
      'JE BURN a GAS / CHEZ LEA / 34000 SETE / PAIN 1,20',
    ]) {
      expect(read(text).shop, 'CHEZ LEA', reason: text);
      expect(read(text).payeeId, isNull, reason: text);
    }
    // Two names under the head: neither.
    final many = List.filled(6, '--- 1').join(' / ');
    expect(read('$many / LIDL PLUS').payeeId, 'LIDL');
    expect(read('$many / LIDL PLUS / MONOPRIX').payeeId, isNull);
    // A thing bought is not the shop.
    expect(read('$many / PILES MONOPRIX 3,00 / TOTAL 3,00').payeeId, isNull);
  });

  test('a discount without its sign takes off', () {
    final draft = read('PAIN 3,00 / REMISE 0,50 / TOTAL 2,50');
    expect(items(draft), [('PAIN', 300), ('REMISE', -50)]);
    expect(draft.proof, TotalProof.proven);
    expect(items(read('PAIN 3,00 / BON 0,50-')).last, ('BON', -50));
  });

  test('the stamp is no thing bought, and makes the total', () {
    final draft = read(
      'CAFE 1,900 / TIMBRE 0,100 / TOTAL 2,000',
      account: dinar,
    );
    expect(draft.proof, TotalProof.proven);
    expect(draft.items, hasLength(1));
  });

  void says(String text, int? total, TotalProof proof, {Currency? account}) {
    final draft = read(text, account: account ?? euro);
    expect((draft.total?.minor, draft.proof), (total, proof), reason: text);
  }

  test('eng_025_v_17', () {
    // What is left to pay after a meal card is not the price.
    const left = 'TITRES RESTAURANT 8,00 / RESTE A PAYER 12,00 / CB 12,00';
    for (final bought in [
      'YAOURT 12,00 / VIN 8,00',
      'YAOURT 12,0S / VIN 8,00',
    ]) {
      says('$bought / TOTAL 20,00 / $left', 2000, TotalProof.proven);
    }
    expect(payments(read('VIN 8,00 / TOTAL 20,00 / $left')), [
      ('TITRES RESTAURANT', 800),
      ('CB', 1200),
    ]);
    // Even when the line of the price is gone.
    expect(read('VIN 8,00 / $left').proof, isNot(TotalProof.proven));
    // Nor is the slip of one of the cards, before or after its line.
    for (final slips in [
      'MONTANT 5,90 / CB 5,90 / MONTANT 9,60 / CB 9,60',
      'TITRES RESTAURANT 5,90 / CARTE 9,60 / MONTANT 9,60 / VISA 9,60',
    ]) {
      says('VIN 9,6S / TOTAL 15,50 / $slips', 1550, TotalProof.proven);
    }
    expect(
      payments(
        read(
          'TOTAL 15,50 / TITRES RESTAURANT 5,90 / CARTE 9,60 / '
          'MONTANT 9,60 / VISA 9,60',
        ),
      ),
      [('TITRES RESTAURANT', 590), ('CARTE', 960)],
    );
    // The line of the price is gone, and each slip agrees with its card.
    says(
      'VIN 9,6S / MONTANT 5,90 / CB 5,90 / MONTANT 9,60 / CB 9,60',
      null,
      TotalProof.none,
    );
    says('VIN 9,6S / RESTE A PAYER 9,60 / CB 9,60', 960, TotalProof.doubtful);
    // A payment that was not read at all leaves the smaller one in doubt.
    says(
      'VIN 9,6S / TOTAL 15,50 / Ttrs Rstrt / MONTANT 5,90 / CB 5,90',
      590,
      TotalProof.doubtful,
    );
  });

  test('eng_025_v_18', () {
    // What was paid is not the total: it is shown to be looked at.
    says(
      'PULL 20,00 / TOTAL 20,00 / REMISE FIDELITE -5,00 / CB 15,00',
      2000,
      TotalProof.doubtful,
    );
    says(
      'PLAT 45,00 / TOTAL 45,00 / POURBOIRE 5,00 / CB 50,00',
      4500,
      TotalProof.doubtful,
    );
    says(
      'COUSCOUS 20,000 / TOTAL 20,000 / SERVICE 2,000 / ESPECES 22,000',
      20000,
      TotalProof.doubtful,
      account: dinar,
    );
    // The same card, printed twice.
    says(
      'PAIN 1,2S / TOTAL 1,20 / CB 1,20 / VISA 1,20',
      120,
      TotalProof.proven,
    );
  });

  test('eng_025_v_19', () {
    // The price before tax is no total, however it is written.
    for (final ht in ['H.T.', 'H.T', 'HT', 'H-T-', 'NET']) {
      says(
        'PNEU 100,00 / TOTAL $ht 100,00 / T.V.A. 20% 20,00 / T.T.C. 120,00 / '
        'CB 120,00',
        12000,
        TotalProof.proven,
      );
    }
    // With its tax it proves the total when nothing else does.
    says(
      'PNEU 1OO / TOTAL 120,00 / TVA 20% 20,00 / TOTAL H.T. 100,00',
      12000,
      TotalProof.proven,
    );
    says(
      'PNEU 1OO / TOTAL 120,00 / TVA 20% 20,00 / TOTAL H.T. 101,00',
      12000,
      TotalProof.alone,
    );
    says('NET A PAYER 7,00', 700, TotalProof.alone);
    says('TOTAL NET A PAYER 7,00', 700, TotalProof.alone);
  });

  test('eng_025_v_20', () {
    // The stamp may stand under the total: it is paid with it.
    const bread = 'PAIN 3,200 / TOTAL 3,200 / TIMBRE 0,100';
    says(
      '$bread / ESPECES 5,000 / RENDU 1,700',
      3300,
      TotalProof.proven,
      account: dinar,
    );
    says(bread, 3200, TotalProof.doubtful, account: dinar);
    says(
      'PAIN 3,200 / TOTAL 3,300 / DONT TIMBRE 0,100',
      3300,
      TotalProof.proven,
      account: dinar,
    );
    // A postage stamp is something bought, and France has no such duty.
    final post = read('CARNET TIMBRES 14,90 / TIMBRE 1,50 / TOTAL 16,40');
    expect(post.stampDuty, isNull);
    expect(items(post), [('CARNET TIMBRES', 1490), ('TIMBRE', 150)]);
  });

  test('eng_025_v_21', () {
    // Cash, and the change by another name.
    for (final change in [
      'RETOUR',
      'MONTANT RENDU',
      'A RENDRE',
      'ESPECES RENDUES',
    ]) {
      says(
        'CREME 8,5S / TOTAL 8,50 / MONTANT RECU 20,00 / ESPECES 20,00 / '
        '$change 11,50',
        850,
        TotalProof.proven,
      );
    }
    says('CREME 8,50 / TOTAL 8,50 / ESPECES 20,00', 850, TotalProof.doubtful);
  });

  test('eng_025_v_22', () {
    // Money given back is never certain: it is no purchase.
    says(
      'JEAN 30,00 / TOTAL REMBOURSE 30,00 / CB 30,00',
      3000,
      TotalProof.doubtful,
    );
    says('JEAN -30,00 / TOTAL -30,00 / CB -30,00', -3000, TotalProof.doubtful);
    // A dash with a space after it only separates.
    final cafe = read('CAFE - 2,50 / THE - 3,00 / TOTAL - 5,50 / CB - 5,50');
    expect((cafe.total?.minor, cafe.proof), (550, TotalProof.proven));
    expect(items(cafe), [('CAFE', 250), ('THE', 300)]);
    expect(items(read('PAIN 3,00 / BON - 0,50')).last.$2, -50);
  });

  test('eng_025_v_23', () {
    // A pump: litres, then the price of one, and their product in the total.
    const pump =
        'STATION DU PONT / 12 RUE DU PONT / SP98 EXC / pompe 04 / '
        '20,00 / 1,850 €/';
    final draft = read('$pump / Total 37,00€ / CB € 37,00');
    expect((draft.total?.minor, draft.proof), (3700, TotalProof.proven));
    expect(items(draft), [('SP98 EXC', 3700)]);
    expect(draft.items.single.quantityMilli, 20000);
    // It proves the total when the payment was not read, and gives it, to be
    // looked at, when the word was not. A worn first letter is no matter.
    says('$pump / Total 37,00€ / ce 37,0S', 3700, TotalProof.proven);
    says('$pump / fFotal 37,00€', 3700, TotalProof.proven);
    says('$pump / 37,00€', 3700, TotalProof.doubtful);
    // One figure misread, and it says nothing.
    final wrong = read('${pump.replaceFirst('20,00', '29,00')} / Total 37,00€');
    expect(wrong.proof, TotalProof.alone);
    expect(wrong.items, isEmpty);
    // Rounded to the cent: 31,47 at 1,830 is 57,5901.
    says(
      '${pump.replaceFirst('20,00', '31,47').replaceFirst('1,850', '1,830')} / '
      'Total 57,59€',
      5759,
      TotalProof.proven,
    );
    // The other print of the same shop.
    final sale = read(
      'pompe 09 / 25,00 x SP95E10 45,00 M / 1,800 € / / Total € 45,00 / '
      'M 20,00% 45,00 37,50 7,50',
    );
    expect(items(sale), [('SP95E10', 4500)]);
    expect(sale.items.single.quantityMilli, 25000);
    expect(vat(sale), [(2000, 750)]);
  });

  test('eng_025_v_24', () {
    // The word of the total was read, and its figure was not.
    const bulbs =
        'BALAIS AVANT 1.00 27,60 27.90 / Total TTC EUR 279 / '
        'Carte Bancaire Sans Contact 27.90 EUR / Total Net 23.25 EUR / '
        'Total TVA 20% 4.65 EUR';
    says(bulbs, 2790, TotalProof.doubtful);
    expect(items(read(bulbs)), [('BALAIS AVANT', 2790)]);
    expect(vat(read(bulbs)), [(2000, 465)]);
    // Two things say one amount, against the figure of the total: it is
    // proposed, to be looked at.
    const misread = 'CHIPS 1,49 / RIZ 2,39 / 2 TOTAL 33,88';
    says('$misread / CB 3,88', 388, TotalProof.doubtful);
    says('$misread / 1 5,50% 3,68 3,88', 388, TotalProof.doubtful);
    says(misread, 3388, TotalProof.alone);
    // A round total stands where all is round.
    says('TOTAL 20 €', 2000, TotalProof.alone);
  });

  test('a table of taxes gives each tax once, whatever its columns', () {
    for (final row in [
      'M 20,00% 54,00 9,00',
      'M 20,00% 9,00 45,00',
      'M 20,00% 45,00 54,00',
      'M 20,00% 54,00 45,00 9,00',
      'TVA 20% 9,00',
    ]) {
      expect(vat(read(row)), [(2000, 900)], reason: row);
    }
    expect(vat(read('REMISE 20% 45,00 9,00')), isEmpty);
    // It proves a total that nothing else does.
    says('VIN 54,OS / TOTAL 54,00 / M 20% 54,00 9,00', 5400, TotalProof.proven);
  });

  test('a card to send and a tart are bought', () {
    final tart = read(
      'BAGUETTE 1,00 / TARTE POMMES 3,50 / CAFE 2,00 / TOTAL 6,50',
    );
    expect(items(tart), [
      ('BAGUETTE', 100),
      ('TARTE POMMES', 350),
      ('CAFE', 200),
    ]);
    expect(tart.proof, TotalProof.proven);
    final card = read(
      'CARTE POSTALE 1,50 / PAIN 1,00 / TOTAL 2,50 / CARTE 2,50',
    );
    expect(items(card), [('CARTE POSTALE', 150), ('PAIN', 100)]);
    expect(payments(card), [('CARTE', 250)]);
    // A yoghurt at 0 % is one, and its rate is no tax.
    final yoghurt = read('YAOURT 0% 1,20 / CREME 30% 2,00 / TOTAL 3,20');
    expect(items(yoghurt), [('YAOURT 0%', 120), ('CREME 30%', 200)]);
    expect(yoghurt.vat, isEmpty);
  });

  test('the name of a petrol company is no total', () {
    for (final name in ['TOTAL ENERGIES', 'Total£nergies', 'TOTAL TUNISIE']) {
      final draft = read('$name / PAIN 1,20 / TOTAL 1,20 / CB 1,20');
      expect(items(draft), [('PAIN', 120)], reason: name);
      expect(draft.proof, TotalProof.proven, reason: name);
    }
  });

  test('a town is not the shop, a web address may be', () {
    const text = 'SETE / RN 112 / ZAC DES TILLEULS / 34200 SETE / PAIN 1,20';
    expect(read(text).shop, isNull);
    expect(read('$text / conditions sur www.chezlea.fr').shop, 'chezlea');
    expect(read('CHEZ LEA / $text / www.autre.fr').shop, 'CHEZ LEA');
    // A drawing makes bits of words and signs.
    for (final drawing in [
      'SAS ANA NN CNT',
      r'A NN Ne N \\ nr',
      '| Totale) ir',
    ]) {
      expect(read('$drawing / $text').shop, isNull, reason: drawing);
      expect(read('$drawing / $text / chezlea.fr').shop, 'chezlea');
    }
    // A short name is one.
    for (final name in ['BUT', 'H&M PARIS', "L'EPICERIE D'OR"]) {
      expect(read('$name / $text').shop, name);
    }
  });

  test('no line stops the reading', () {
    // A long number, a long row of dots.
    expect(read('CARTE 4 970 123 456 789 012 345,00').total, isNull);
    expect(read('TOTAL ${'9' * 60},00').total, isNull);
    final watch = Stopwatch()..start();
    for (final sign in ['.', '*', '. ', '-', 'x', '1', '1 ', 'A ', ' ,1']) {
      for (final end in ['2', 'Z', '']) {
        read('PAIN 1,20 ${sign * 3000}$end');
      }
    }
    expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
  });

  // What the second review found, and what is near it.
  group('what the total cannot explain takes its certainty away:', () {
    void never(String text, {Currency? account}) => test(text, () {
      expect(
        read(text, account: account ?? euro).proof,
        isNot(TotalProof.proven),
      );
    });
    const taxed =
        'PULL 120,00 / TOTAL HT 100,00 / TVA 20% 20,00 / TOTAL TTC 120,00';
    const drug =
        'DOLIPRANE 30,00 / TOTAL TTC 30,00 / TVA 2,10% 29,38 0,62 30,00';
    const part = 'VIN 20,00 / SOUS-TOTAL 20,00';

    [
      'PULL 20,00 / TOTAL 20,00 / REMISE -5,00 / PAIEMENT CB 15,00',
      'PULL 20,00 / TOTAL 20,00 / REMISE -5,00 / SOLDE PAR TELEPHONE 15,00',
      'PLAT 45,00 / TOTAL 45,00 / POURBOIRE 5,00 / REGLEMENT CB 50,00',
      'PLAT 45,00 / TOTAL 45,00 / POURBOIRE 5,00 / PAYE PAR CARTE 50,00',
      'PLAT 45,00 / TOTAL 45,00 / POURBOIRE 5,00 / DEBIT 50,00',
      'PULL 20,00 / TOTAL 20,00 / REMISE -2,00 / TOTAL NET 18,00',
      'PULL 20,00 / TOTAL 20,00 / REMISE -2,00 / NET 18,00',
      'PULL 20,00 / TOTAL 20,00 / REMISE 2,00 / SOMME 18,00',
      'PNEU 100,00 / TOTAL 100,00 / TVA 20% 20,00 / SOMME DUE 120,00',
      'VIN 20,00 / TOTAL 20,00 / AVOIR -8,00 / NET A PAYER 12,00 / CB 12,00',
      "VIN 20,00 / TOTAL 20,00 / BON D'ACHAT -8,00 / NET A PAYER 12,00 / CB 12,00",
      'VIN 20,00 / TOTAL 20,00 / DEJA REGLE -8,00 / NET A PAYER 12,00 / CB 12,00',
      'VIN 20,00 / CARTE CADEAU -8,00 / TOTAL 12,00 / CB 12,00',
      'JEAN 30,00 / TOTAL A REMBOURSER 30,00 / CB 30,00',
      'TICKET REMBOURSEMENT / JEAN 30,00 / TOTAL 30,00 / CB 30,00',
      'VOTRE REMBOURSEMENT / JEAN 30,00 / TOTAL 30,00 / CB 30,00',
      'RETOUR ARTICLE / JEAN 30,00 / TOTAL 30,00 / CB 30,00',
      '*** RETOUR *** / JEAN 30,00 / TOTAL 30,00 / CB 30,00',
      'ANNULATION / JEAN 30,00 / TOTAL 30,00 / CB 30,00',
      'AVOIR N 12 / JEAN 30,00 / TOTAL 30,00 / CB 30,00',
      'JEAN 30,00 / TOTAL 30,00 / REMB. CB 30,00',
      'JEAN 30,00 / TOTAL 30,00 / CARTE REMBOURSEE 30,00',
      'PULL 20,00 / TOTAL CHF 20,00 / CB 20,00',
      // A lower total, though the things bought and the taxes agree.
      '$taxed / REMISE FIDELITE 20,00 / NET A PAYER 100,00',
      '$taxed / AVANTAGE CARTE 15,00 / NET A PAYER 105,00',
      '$taxed / CAGNOTTE UTILISEE 15,00 / NET A PAYER 105,00',
      '$taxed / CARTE BANCAIRE / NET A PAYER 105,00',
      // The insurance pays a part.
      '$drug / MONTANT AMO 19,50 / MONTANT AMC 7,00 / A PAYER 3,50',
      '$drug / RESTE A PAYER 3,50',
      '$drug / REGLEMENT CPAM 19,50 / REGLEMENT MUTUELLE 7,00 / CB 3,50',
      'DOLIPRANE 30,00 / TOTAL 30,00 / CARTE VITALE 19,50 / CB 10,50',
      // What is taken away and is no discount was paid another way.
      for (final way in [
        'SWILE', 'CONECS', 'EDENRED', 'TR', 'CREDIT MAGASIN', //
        'BONS D ACHATS', 'ACOMPTES', 'ACPTE', 'DEPOT', 'VERSEMENT',
        'PREPAIEMENT', 'DEJA VERSE', 'DEJA PAYEE', 'UN MOT INCONNU',
      ])
        '$part / $way -8,00 / NET A PAYER 12,00 / CB 12,00',
      'SOUS-TOTAL 20,00 / NET A PAYER 12,00 / CB 12,00',
      // Money given back.
      for (final title in [
        'SARL AU CAPITAL DE 7 622,45 EUR / TICKET DE RETOUR', 'RETOURS', //
        'ARTICLES RETOURNES', 'TICKET ANNULE', 'NOTE DE CREDIT',
      ])
        '$title / JEAN 30,00 / TOTAL 30,00 / CB 30,00',
      'JEAN 30,00 / TOTAL 30,00 / MODE DE REMBOURSEMENT / CB 30,00',
      'JEAN 30,00 / TOTAL REMBOURSE / 30,00 / CB 30,00',
      'JEAN 30,00 / TOTAL 30,00 / REMBOURSEMENT CB / 30,00',
      'JEAN 30,00 / TOTAL 30,00 / AVOIR EMIS 30,00',
      'JEAN 30,00 / TOTAL 30,00 / CB 30,00 / TRANSACTION CREDIT',
      'JEAN 30,00 / TOTAL 30,00 / CB 30,00 / *** ANNULATION ***',
      'DEVIS / PNEU 30,00 / TOTAL TTC 30,00',
      'PULL 20,00 / TOTAL FRS 20,00 / CB 20,00',
      'PULL 20,00 / TOTAL Fr. 20,00 / CB 20,00',
      // Another currency, wherever it is printed.
      'PULL 20,00 CHF / TOTAL 20,00 / CB 20,00',
      'CHF / PULL 20,00 / TOTAL 20,00 / CB 20,00',
      'PULL 20,00 / TOTAL chf 20,00 / CB 20,00',
      'PULL 20,00 / TOTAL DH 20,00 / CB 20,00',
      // More was paid than the total.
      r'PULL 20,00 / TOTAL $20,00 / CB 20,00',
      'PULL 20,00 / TOTAL £20,00 / CB 20,00',
      'PLAT 45,00 / TOTAL 45,00 / DEBIT 50 €',
      'PLAT 45,00 / TOTAL 45,00 / POURBOIRE 5 € / PAYE 50 €',
      'PLAT 45,00 / TOTAL 45,00 / 5,00 POURBOIRE / 50,00 DEBIT',
      'PLAT 45,00 / TOTAL 45,00 / CB 45,00 / POURBOIRE 5,00 / DEBIT 50,00',
      // Paid before, or in another way, whatever stands beside it.
      for (final way in [
        'DEDUCTION DES ACOMPTES VERSES', 'DEPOT 40%', 'VERSEMENT 40%', //
        'ACOMPTES 40%', 'PREPAIEMENT BOOKING 40%', 'RESERVATION 40% VERSEE',
        'AVANCE 40%', 'REDUCTION TICKET RESTO', 'UN MOT INCONNU 40%',
        'DEDUCTION TITRES RESTAURANT', 'DEDUCTION CHEQUE VACANCES',
        'REMISE CARTE CADEAU', 'REMISE BON D ACHAT', 'OFFRE CHEQUE CADEAU',
      ])
        '$part / $way -8,00 / NET A PAYER 12,00 / CB 12,00',
      // A discount is one without its sign too.
      for (final way in [
        'REMISE BON D ACHAT', 'REMISE CARTE CADEAU', //
        'BON DE REDUCTION CARTE CADEAU',
      ])
        'VIN 20,00 / $way 8,00 / NET A PAYER 12,00 / CB 12,00',
      'CHAMBRE 102,00 / ACOMPTE 30% 30,60 / NET A PAYER 71,40 / CB 71,40',
      // No payment tells whether these were added, or taken off.
      for (final more in [
        'TAXE SEJOUR 2 PERS 3,30', 'PETIT DEJEUNER 2 PERS 20,00', //
        'CAGNOTTE UTILISEE 15,00', 'CAGNOTTE 15,00', 'POINTS UTILISES 5,00',
        'REMISE FIDELITE 5,00 / CB / DEBIT', 'SOIT PAR PERSONNE 21,00',
      ])
        'CHAMBRE 50,00 / TOTAL 50,00 / $more',
      // Nobody bought.
      for (final title in [
        'FACTURE PRO FORMA', 'FACTURE PRO-FORMA', 'BON DE COMMANDE', //
        'ESTIMATION', 'BON DE RACHAT', 'REPRISE MARCHANDISE',
        'BON D ACHAT', 'BON DE CONSIGNE', 'RETRAIT ESPECES',
      ])
        '$title / JEAN 30,00 / TOTAL 30,00 / ESPECES 30,00',
      for (final end in [
        'PAIEMENT REFUSE', 'TRANSACTION REFUSEE', 'TRANSACTION ABANDONNEE', //
        'CREDIT',
      ])
        'JEAN 30,00 / TOTAL 30,00 / CB 30,00 / $end',
      for (final dash in ['\u2013', '\u2212'])
        'JEAN ${dash}30,00 / TOTAL ${dash}30,00 / CB ${dash}30,00',
      // The word of the total was not read.
      'TITRES RESTAURANT 8,00 / MONTANT 12,00 / CB 12,00',
      'TITRES RESTAURANT.8000 / RESTANT / MONTANT 12,00 / CB 12,00',
      'RETRAIT 50,00 EUR / MONTANT 50,00 EUR',
      'REPARATION 800,00 / TOTAL 800,00 / CHEQUE ASSURANCE 650,00 / CB 150,00',
      'JEAN 30,00 / TOTAL 30,00 / CB 30,00 / ANNULATION JEAN -30,00',
      // One of two totals is what was bought, the other what was paid.
      'PAIN 9,00 / TOTAL 9,00 / TOTAL 8,00 / CB 8,00',
    ].forEach(never);
  });

  group('a common receipt is certain:', () {
    void sure(String text, int minor, {Currency? account}) => test(text, () {
      final draft = read(text, account: account ?? euro);
      expect((draft.total?.minor, draft.proof), (minor, TotalProof.proven));
    });

    sure('PULL 20,00 / REMISE -5,00 / TOTAL 15,00 / PAIEMENT CB 15,00', 1500);
    sure('PIZZA 20,00 / TOTAL 20,00 / LIVRAISON 5,00 / A REGLER 25,00', 2500);
    sure('PIZZA 20,00 / TOTAL 20,00 / LIVRAISON 5,00 / SOMME DUE 25,00', 2500);
    for (final word in [
      'SOMME DUE', 'SOLDE A PAYER', '1 ARTICLE TOTAL', 'T O T A L', //
      'TOTAL TTC (1 ARTICLE)', 'TOTAL A PAYER (1 ARTICLE)',
      'TOTAL : 1 ARTICLE(S)',
    ]) {
      sure('PAIN 8,50 / $word 8,50 / CB 8,50', 850);
    }
    for (final paid in [
      'RECU 20,00 / RENDU 11,50', 'SWILE 5,50 / CB 3,00', //
      'TR 5,50 / CB 3,00', 'EDENRED 5,50 / CB SANS CONTACT 3,00',
      'PAIEMENT PAR CARTE BANCAIRE 8,50', 'CB 8,50 / PREAUTORISATION 150,00',
    ]) {
      sure('PAIN 8,50 / TOTAL 8,50 / $paid', 850);
    }
    sure(
      'VASE 8,50 / DONT ECO-PARTICIPATION 0,15 / TOTAL 8,50 / CB 8,50', //
      850,
    );
    for (final head in [
      'BILLET ALLER RETOUR', 'MERCI DE NOUS AVOIR CHOISIS', //
      'DT TVA 5,5% 0,44', 'NI: FR 85 123 456 789',
      'RETRAIT EN MAGASIN',
    ]) {
      sure('$head / PAIN 8,50 / TOTAL 8,50 / CB 8,50', 850);
    }
    sure('PAIN 8,50€ / TOTAL 8,50€ / CB £ 8,50', 850);
    sure(
      'PAIN 8,50 / TOTAL 8,50 / CB 8,50 / REMBOURSE / SOUS 30 JOURS / '
      'MONTANT 8,50',
      850,
    );
    sure(
      'VIN 20,00 / TOTAL 20,00 / SWILE -8,00 / NET A PAYER 12,00 / CB 12,00',
      2000,
    );
    sure(
      'PNEU 10,000 / TOTAL HT 10,000 / TVA 19% 1,900 / TOTAL TTC 11,900 / '
      'TIMBRE 1,000 / NET A PAYER 12,900',
      12900,
      account: dinar,
    );
    sure(
      'PIZZA 20,00 / LIVRAISON 5,00 / NET A REGLER 25,00 / REGLEMENT CB 25,00',
      2500,
    );
    sure(
      'PNEU 100,00 / TOTAL HORS TAXES 100,00 / TVA 20% 20,00 / A REGLER 120,00',
      12000,
    );
    sure(
      'PNEU 100,00 / TOTAL HTVA 100,00 / TVA 20% 20,00 / PRIX TTC 120,00',
      12000,
    );
    sure(
      'PNEU 100,00 / TOT. HT 100,00 / TVA 20% 20,00 / TOT. TTC 120,00 / '
      'CB 120,00',
      12000,
    );
    for (final card in ['TICKET RESTO', 'TICKET REST.', 'CARTE CADEAU']) {
      sure(
        'VIN 20,00 / TOTAL 20,00 / $card -8,00 / NET A PAYER 12,00 / CB 12,00',
        2000,
      );
    }
    sure('PAIN 5,50 / VIN 10,00 / TOTAL (2 ARTICLES) 15,50 / CB 15,50', 1550);
    sure('PAIN 5,50 / VIN 1O,0S / TOTAL 2 ARTICLES 15,50 / CB 15,50', 1550);
    sure(
      'VIN 9,00 / REMISE -1,00 / TOTAL 8,00 / VOUS ECONOMISEZ 1,00 / CB 8,00 / '
      'CAGNOTTE 3,20 / SOUS 30 JOURS ECHANGE OU REMBOURSEMENT',
      800,
    );
    for (final word in [
      'GRAND TOTAL', 'PRIX TOTAL', 'SOMME A PAYER', 'NET TTC', //
    ]) {
      sure('PAIN 8,50 / $word 8,50 / CB 8,50', 850);
    }
    for (final less in [
      'RISTOURNE', 'REM. IMMEDIATE', 'BR IMMEDIAT', 'LOT 2+1', 'OFFRE 2+1', //
      'PRIX LIDL PLUS', 'PULL -40%', '-40%', 'RETOUR CONSIGNE',
    ]) {
      sure('PULL 20,00 / $less -8,00 / TOTAL 12,00 / CB 12,00', 1200);
    }
    sure(
      'PAIN 1,20 / LAIT 2,00 / ANNULATION PAIN -1,20 / TOTAL 2,00 / CB 2,00',
      200,
    );
    for (final news in [
      'VOUS AVEZ GAGNE 0,50 EUR', 'TOTAL TICKETS LECLERC 0,30', //
      'PLAFOND TR 25,00 EUR', 'DONT ECO-PARTICIPATION 0,15',
      'DONT TAXE DE SEJOUR 1,10', 'DONT SERVICE 15% 1,11',
      'NOUS ACCEPTONS LA CARTE VITALE',
    ]) {
      sure('PAIN 8,50 / TOTAL 8,50 / CB 8,50 / $news', 850);
    }
    for (final paid in [
      'CARTE CADEAU 5,00 / CB 3,50', 'CB TPE 8,50', //
      'CARTE BANCAIRE CREDIT AGRICOLE 8,50',
      'ECHANGE OU REMBOURSEMENT SOUS 30 JOURS / CB 8,50',
      'TITRE REST. DEMATERIALISE 5,50 / CB 3,00',
    ]) {
      sure('PAIN 8,50 / TOTAL 8,50 / $paid', 850);
    }
    sure(
      'SP95 E10 / VOLUME 25,00 L / PRIX\u00a0/L 1,800 EUR / TOTAL 45,00 EUR / '
      'CB 45,00 EUR',
      4500,
    );
    sure('PLAT 45,00 / TOTAL 45,00 / SOIT PAR PERSONNE 22,50', 4500);
    sure(
      'PNEU 10,000 / TOTAL HT 10,000 / TVA 19% 1,900 / TIMBRE FISCAL 1,000 / '
      'TOTAL TTC 12,900 / ESPECES 12,900',
      12900,
      account: dinar,
    );
    sure(
      'CARTE RECHARGE 5,000 / PAIN 1,000 / TOTAL 6,000 / ESPECES 6,000',
      6000,
      account: dinar,
    );
    sure('CARTE A JOUER 5,00 / PAIN 1,00 / TOTAL 6,00', 600);
    sure('YAOURT PROMO 3,00 / PAIN 1,00 / TOTAL 4,00', 400);
    sure('PAIN 3,00 / REMISES - 0,50 / TOTAL 2,50', 250);
  });

  test('eng_025_v_25', () {
    final draft = read(
      'PLAT 45,00 / TOTAL 45,00 / POURBOIRE 5,00 / DEBIT 50,00',
    );
    expect((draft.total?.minor, draft.proof.basisPoints), (4500, 6000));
  });

  test('eng_025_v_26', () {
    String paid(String part) =>
        'VIN 20,00 / TOTAL 20,00 / $part -8,00 / NET A PAYER 12,00 / CB 12,00';
    final draft = read(paid('TICKET RESTO'));
    expect((draft.total?.minor, draft.proof.basisPoints), (2000, 9500));
    expect([for (final it in draft.payments) it.amount.minor], [800, 1200]);
    expect(read(paid('AVOIR')).proof.basisPoints, 6000);
  });

  test('eng_025_v_27', () {
    const bought = 'JEAN 30,00 / TOTAL 30,00 / CB 30,00';
    final back = read('TICKET REMBOURSEMENT / $bought');
    expect((back.total?.minor, back.proof.basisPoints), (3000, 6000));
    final rule = read('$bought / REMBOURSEMENT SOUS 30 JOURS');
    expect((rule.total?.minor, rule.proof.basisPoints), (3000, 9500));
  });

  test('eng_025_v_28', () {
    String receipt(String less) =>
        'VIN 20,00 / SOUS-TOTAL 20,00 / $less -8,00 / NET A PAYER 12,00 / '
        'CB 12,00';
    says(receipt('SWILE'), 1200, TotalProof.doubtful);
    says(receipt('REMISE'), 1200, TotalProof.proven);
  });

  test('eng_025_v_29', () {
    final draft = read(
      'PULL 120,00 / TOTAL HT 100,00 / TVA 20% 20,00 / TOTAL TTC 120,00 / '
      'REMISE FIDELITE 20,00 / NET A PAYER 100,00',
    );
    expect(draft.proof.basisPoints, 6000);
  });

  test('eng_025_v_30', () {
    String receipt(String less) =>
        'VIN 20,00 / $less 8,00 / NET A PAYER 12,00 / CB 12,00';
    says(receipt('REMISE CARTE CADEAU'), 1200, TotalProof.doubtful);
    says(receipt('REMISE'), 1200, TotalProof.proven);
    says(receipt('REMISE -40% -'), 1200, TotalProof.proven);
    says(receipt('ACOMPTE 40% -'), 1200, TotalProof.doubtful);
  });

  test('eng_025_v_31', () {
    const bought = 'PULL 50,00 / TOTAL 50,00';
    says('$bought / CAGNOTTE 15,00', 5000, TotalProof.doubtful);
    says('$bought / CB 50,00 / CAGNOTTE 15,00', 5000, TotalProof.proven);
    says('$bought / SOIT PAR PERSONNE 25,00', 5000, TotalProof.proven);
  });

  test('eng_025_v_32', () {
    const bought = 'JEAN 30,00 / TOTAL 30,00 / CB 30,00';
    says('$bought / PAIEMENT REFUSE', 3000, TotalProof.doubtful);
    says('BON DE COMMANDE / $bought', 3000, TotalProof.doubtful);
    says(
      'JEAN 30,00 / TOTAL 30,00 / CHEQUE ASSURANCE 20,00 / CB 10,00',
      3000,
      TotalProof.doubtful,
    );
  });

  test('eng_025_v_33', () {
    says(
      'CHAMBRE 102,00 / AC0MPTE 30% -30,60 / NET A PAYER 71,40 / CB 71,40',
      7140,
      TotalProof.doubtful,
    );
    const bought = 'JEAN 30,00 / TOTAL 30,00 / CB 30,00';
    says(
      '$bought / TAUX HT TVA TTC / 1 25,00 5,00 30,00',
      3000,
      TotalProof.proven,
    );
    says('$bought / RETOUR MARCHANDISE', 3000, TotalProof.doubtful);
  });

  test('what the last review found is told apart', () {
    const jean = 'JEAN 30,00 / TOTAL 30,00 / CB 30,00';
    // One misread sign never makes a word harmless.
    final suspect = [
      for (final part in ['AC0MPTE 30%', 'DEP0T 30%', 'AC. 30%'])
        'CHAMBRE 102,00 / $part -30,60 / NET A PAYER 71,40 / CB 71,40',
      for (final part in [
        'REMISE CARTE CADE4U', 'REMISE SWILE', 'REDUCTION TR', //
        'OFFRE EDENRED', 'COUPON SODEXO', 'COUPON KADEOS',
      ])
        'VIN 20,00 / $part -8,00 / NET A PAYER 12,00 / CB 12,00',
      'LUNETTES 700,00 / TOTAL 700,00 / CHEQUE ASSURANC3 650,00 / CB 50,00',
      for (final title in [
        'DEVlS', 'OFFRE DE PRIX', 'PROPOSITION COMMERCIALE', //
        'CONFIRMATION DE COMMANDE', 'BON DE LIVRAISON', 'BDC 1234', 'GAB',
      ])
        '$title / $jean',
      for (final end in [
        'TRANSACTION ANNULEE PAR LE CLIENT', 'LA TRANSACTION A ETE ANNULEE', //
        'ECHEC DU PAIEMENT', 'ABANDON', 'REFUS', 'PAIEMENT REFU5E',
        'TRANSACTION NON AUTORISEE', 'PAIEMENT NON ABOUTI',
        'RETOUR MARCHANDISE', 'POURBOIRE 5',
      ])
        '$jean / $end',
      'JEAN 30,00 / RETOUR ARTICLE / TOTAL 30,00 / CB 30,00',
      'PULL 30,00 / JEAN RENDU 20,00 / TOTAL 50,00 / CB 50,00',
      'MONTANT 50,00 EUR / RETRAIT ESPECES / CARTE 50,00',
      'CHAMBRE 100,00 / TOTAL 100,00 / TAXE DE SEJOUR PAR PERSONNE 2,50',
      'MENU 50,00 / TOTAL 50,00 / COUVERT PAR PERSONNE 2,00',
      // The three amounts of a row make one price, and here it is another.
      '$jean / TAUX HT TVA TTC / 1 30,00 6,00 36,00',
    ];
    final plain = [
      for (final paid in [
        'ESPECES EURO', 'CB COMPTANT', 'PAIEMENT EFFECTUE PAR CB', //
        'CB XXXX XXXX XXXX 1234',
      ])
        'JEAN 30,00 / TOTAL 30,00 / $paid 30,00',
      '$jean / TAUX HT TVA TTC / 1 25,00 5,00 30,00',
      '$jean / HT TVA TTC / 2 20,00 4,00 24,00 / 25,00 5,00 30,00',
      'DOLIPRANE 3,50 / NON REMBOURSE / TOTAL 3,50 / CB 3,50',
      'PRODUITS NON REMBOURSABLES / DOLIPRANE 3,50 / TOTAL 3,50 / CB 3,50',
      'NI REPRIS NI REMBOURSE / $jean',
      '$jean / RETOUR ARTICLE SOUS 30 JOURS',
      '$jean / CONFIRMATION DE PAIEMENT',
      'CONFIRMATION DE PAIEMENT / $jean',
      '$jean / BILLET NON ANNULABLE',
      '$jean / CHEQUES NON ACCEPTES',
      'JEAN 30,00 / TOTAL 30,00 / PRIX PAR PERSONNE 15,00',
    ];
    bool isProven(String text) => read(text).proof == TotalProof.proven;
    expect(suspect.where(isProven), isEmpty);
    expect([
      for (final text in plain)
        if (!isProven(text)) text,
    ], isEmpty);
  });

  // The layout of a grocer seen on 2027-01-01: the letter of the tax and the
  // number stand before the name, what was weighed is told one line above, and
  // the version of the till ends as an amount does.
  const coded =
      'LE PRE VERT / 12/12/2026 17:10:22 / LIBELLE Montant / '
      'A 1X LAIT FERME 1.50€ / A 2X YAOURT NATURE F 4.20€ / '
      '0,250kg X 8,00Eur-kg / A FETA COUPE - MAISON 2.00€ / '
      'A 1X HUILE OLIVE 6.30€ / SOUS-TOTAL 14.00€ / TOTAL 14.00€ / '
      'CARTE 14.00€ / TVA HT TVA TTC / A 5.50% 13.27 0.73 14.00 / '
      'TOTAL 13.27 0.73 14.00 / TillSoft version Store-Pos :8.27Z / '
      'CARTE BANCAIRE';
  // A slash separates the lines of a test.
  ReceiptDraft readCoded([String Function(String)? change]) => readReceipt(
    (change?.call(coded) ?? coded)
        .split(' / ')
        .map((line) => line.replaceFirst('Eur-kg', 'Eur/kg'))
        .toList(),
    country: 'FR',
    accountCurrency: euro,
    payees: PayeeFinder(const []),
    today: today,
  );
  List<(String, int, int?)> told(ReceiptDraft draft) => [
    for (final one in draft.items)
      (one.label, one.amount.minor, one.quantityMilli),
  ];

  test('eng_025_v_38', () {
    final draft = readCoded();
    expect(draft.total, Money(1400, euro));
    expect(draft.proof, TotalProof.proven);
    expect(told(draft), [
      ('LAIT FERME', 150, 1000),
      ('YAOURT NATURE F', 420, 2000),
      ('FETA COUPE - MAISON', 200, 250),
      ('HUILE OLIVE', 630, 1000),
    ]);
    expect(vat(draft), [(550, 73)]);
    expect(draft.unread, 0);
  });

  test('the letter of a tax is taken off as it was misread too', () {
    final draft = readCoded(
      (text) => text
          .replaceFirst('A 1X LAIT', 'À IX LAIT')
          .replaceFirst('A 1X HUILE', 'A 1% HUILE')
          .replaceFirst('0,250kg X 8', '0,250ka X_ 8')
          // The rate was not read: the other lines say enough.
          .replaceFirst('5.50%', '5.504'),
    );
    expect(told(draft), [
      ('LAIT FERME', 150, 1000),
      ('YAOURT NATURE F', 420, 2000),
      ('FETA COUPE - MAISON', 200, 250),
      ('HUILE OLIVE', 630, 1000),
    ]);
    expect(draft.total, Money(1400, euro));
  });

  test('a name that begins with one letter keeps it', () {
    final some = [
      // No tax bears this letter, and most names have none.
      'L OREAL SHAMPOING 4,00 / PAIN 1,00 / LAIT 1,00 / TOTAL 6,00',
      'M PROPRE 4,00 / TOTAL 4,00 / CB 4,00',
      // Two of them, and nothing that says a tax.
      'M PROPRE 4,00 / L OREAL 2,00 / TOTAL 6,00 / CB 6,00',
      // Three of them, with no number of pieces.
      'T SHIRT BLANC 5,00 / T SHIRT NOIR 5,00 / T SHIRT BLEU 6,00 / TOTAL 16,00',
      'T 50% COTON 5,00 / T SHIRT 5,00 / T SHIRT 6,00 / TOTAL 16,00',
    ];
    expect(
      [for (final text in some) items(read(text)).first.$1],
      [
        'L OREAL SHAMPOING', 'M PROPRE', 'M PROPRE', //
        'T SHIRT BLANC', 'T 50% COTON',
      ],
    );
    // "A PAYER" is the total, whatever letter the taxes have.
    final draft = readCoded(
      (text) => text.replaceFirst('/ TOTAL 14', '/ A PAYER 14'),
    );
    expect(draft.total, Money(1400, euro));
    expect(draft.items, hasLength(4));
  });

  test('the letter of a tax never changes what a line is', () {
    // Each would be a discount, a payment or a total without its letter.
    for (final name in [
      'PROMO YAOURT X8', 'REGLE 30CM', 'TR JAMBON', 'CARTE PAPIER', //
      'TOT KIT', 'MONTANT TOILE', 'TY GOURMET',
    ]) {
      final draft = read(
        'SHOP / A 1X LAIT 1,50 / A $name 2,50 / A PAIN 1,00 / TOTAL 5,00 / '
        'CB 5,00 / A 20% 4,17 0,83 5,00',
      );
      expect(draft.total, Money(500, euro), reason: name);
      expect(draft.proof, TotalProof.proven, reason: name);
      expect(
        [for (final one in draft.items) (one.label, one.amount.minor)],
        [
          ('LAIT', 150), (name, 250), ('PAIN', 100), //
        ],
      );
    }
  });

  test('the letter is known by a rate without decimals, and under titles', () {
    final draft = read(
      'A LA FERME / MONTANT / A 1X LAIT 1,50 / A 2X PAIN 1,00 / '
      'TOTAL 2,50 / CB 2,50 / A 20% 2,08 0,42 2,50',
    );
    expect(told(draft), [('LAIT', 150, 1000), ('PAIN', 100, 2000)]);
    // The name of the shop is no article.
    expect(draft.shop, 'A LA FERME');
  });

  test('the letter is taken off a name that stands above its price', () {
    final draft = read(
      'SHOP / A FONTAINE EAU / 6 X 1,24 EUR 7,44 EUR / A 1X LAIT 1,00 / '
      'TOTAL 8,44 / CB 8,44 / A 20% 7,03 1,41 8,44',
    );
    expect(told(draft), [('FONTAINE EAU', 744, 6000), ('LAIT', 100, 1000)]);
  });

  test('what was weighed is of the article that it makes the price of', () {
    List<(String, int?)> of(String text) => [
      for (final one in readReceipt(
        text.split(' ; '),
        country: 'FR',
        accountCurrency: euro,
        payees: PayeeFinder(const []),
        today: today,
      ).items)
        (one.label, one.quantityMilli),
    ];
    const weight = '0,250 kg x 8,00 €/kg';
    expect(of('PAIN 1,00 ; $weight ; FETA 2,00 ; TOTAL 3,00'), [
      ('PAIN', null),
      ('FETA', 250),
    ]);
    expect(of('FETA 2,00 ; $weight ; PAIN 1,00 ; TOTAL 3,00'), [
      ('FETA', 250),
      ('PAIN', null),
    ]);
    // Neither: one of the figures was misread, and none of them is given it.
    expect(of('PAIN 1,00 ; $weight ; FETA 2,90 ; TOTAL 3,90'), [
      ('PAIN', null),
      ('FETA', null),
    ]);
    // Both: nothing says which.
    expect(of('FETA 2,00 ; $weight ; PAIN 2,00 ; TOTAL 4,00'), [
      ('FETA', null),
      ('PAIN', null),
    ]);
    // One piece of what is weighed.
    expect(of('1X FETA 2,00 ; $weight ; PAIN 1,00 ; TOTAL 3,00'), [
      ('FETA', 250),
      ('PAIN', null),
    ]);
  });

  test('a price of a kilo in dinars may have two decimals', () {
    final draft = readReceipt(
      const ['FETA 2,000', '0,250kg x 8,00DT/kg', 'PAIN 1,000', 'TOTAL 3,000'],
      country: 'TN',
      accountCurrency: Currency.of('TND'),
      payees: PayeeFinder(const []),
      today: today,
    );
    expect(draft.items.first.quantityMilli, 250);
  });

  test('a day whose first figure was read as a letter is none', () {
    expect(read('SHOP / t4/12/2026 10:02 / TOTAL 2,00').day, isNull);
    for (final worn in [
      '|4/12/2026 17:10', '|| |4/12/2026', '|4 DECEMBRE 2026', //
      'DATE |4/12/2026', 'LEl4/12/2026', 'LEI4/12/2026',
      '|4 déc. 2026 10:02',
      '|4  DECEMBRE 2026', 'DATE |4 DEC. 2026',
    ]) {
      expect(read('SHOP / $worn / TOTAL 2,00').day, isNull, reason: worn);
    }
    expect(read('SHOP / | 4/12/2026 / TOTAL 2,00').day, Day(2026, 12, 4));
    // The edge of the paper stands before anything else.
    final edge = read('PAIN 20,00 / RIZ 25,00 / |2 TOTAL 45,00 / CB 45,00');
    expect((edge.total, edge.items.length), (Money(4500, euro), 2));
    expect(items(read('|2 MENUS 24,00 / TOTAL 24,00')).single.$1, '2 MENUS');
    final bars = read('SHOP / |2 MARS 24,00 / TOTAL 24,00');
    expect(items(bars).single.$1, '2 MARS');
    expect(bars.day, isNull);
    expect(read('SHOP / LUNDI7/12/2026 / TOTAL 2,00').day, Day(2026, 12, 7));
    // A word that touches it takes no figure away.
    expect(read('SHOP / Le4/12/2026 / TOTAL 2,00').day, Day(2026, 12, 4));
    expect(read('SHOP / LE14/12/2026 / TOTAL 2,00').day, Day(2026, 12, 14));
    expect(read('SHOP / LE 4/12/2026 / TOTAL 2,00').day, Day(2026, 12, 4));
    // A zero that was read as the letter O changes no day.
    expect(read('SHOP / O4/12/2026 / TOTAL 2,00').day, Day(2026, 12, 4));
    expect(
      read('SHOP / t4/12/2026 10:02 / TOTAL 2,00 / 14/12/2026').day,
      Day(2026, 12, 14),
    );
  });

  test('a tip under the version of the till still takes the certainty', () {
    final draft = readCoded(
      (text) => text.replaceFirst('/ CARTE BANCAIRE', '/ SERVICE 2.00€'),
    );
    expect(draft.proof, TotalProof.doubtful);
    for (final line in [
      'POURBOIRE 5,00 VERSION 2',
      'VERSION 2 POURBOIRE 5,00',
      'TIP 5,00 LOGICIEL CAISSE',
      'LOGICIEL COMPTA 29,90',
      // Only the number of the version is none of the money.
      'Service 5 EUR version 8.27Z',
      'SERVICE 5 € VERSION 8.27',
      'TillSoft version 8.27 SERVICE 5,00',
      'TillSoft version 8.27Z POURB0IRE 5,00',
      'VERSION 8.27 PAYE 12,00',
      'VERSION 8.27 POURBOIRE 5',
      'TillSoft version SERVICE 5,00',
      'TillSoft version SERVICE 5.00€',
      'TillSoft version SERVICE 5.00',
      'version 5.00 EUR',
    ]) {
      expect(
        readCoded((text) => text.replaceFirst('CARTE BANCAIRE', line)).proof,
        TotalProof.doubtful,
        reason: line,
      );
      final bar = 'BAR / CAFE 10,00 / TOTAL 10,00 / CB 10,00 / $line';
      expect(read(bar).proof, TotalProof.doubtful, reason: bar);
    }
  });

  test('a discount told under what was paid loses the letter too', () {
    final draft = read(
      'PRE / A YAOURT 3,00 / A LAIT 1,00 / TOTAL 4,00 / '
      'Bon immediat 1,00 / Reste a payer 3,00 / CB 3,00 / A YAOURT 1,00 / '
      'TOTAL BONS IMMEDIATS 1,00 / A 5,50% 0,16 2,84 3,00',
    );
    expect(
      [
        for (final one in draft.items)
          (one.label, one.amount.minor, one.discountOf),
      ],
      [('YAOURT', 300, null), ('Bon immediat', -100, 0), ('LAIT', 100, null)],
    );
  });

  test('a name keeps its letter where that of the tax is after the price', () {
    for (final after in [' T', 'T', '€ T', '€T', ' T *', ' DT T', 'DT T']) {
      final draft = read(
        'SHOP / T SHIRT BLEU 10,00$after / T SHIRT ROUGE 20,00$after / '
        'TOTAL 30,00 / CB 30,00 / T 20,00% 5,00 25,00 30,00',
      );
      expect(
        [for (final one in draft.items) one.label],
        ['T SHIRT BLEU', 'T SHIRT ROUGE'],
        reason: after,
      );
    }
  });

  test('how many there were is read in a name above a bar code', () {
    for (final letter in ['', 'A ']) {
      final draft = read(
        'SHOP / ${letter}2X LAIT FERME / 3250391234567 3,00 / '
        '${letter}PAIN 1,00 / TOTAL 4,00 / CB 4,00 / A 5,50% 0,21 3,79 4,00',
      );
      expect(told(draft), [('LAIT FERME', 300, 2000), ('PAIN', 100, null)]);
    }
  });

  test('a long receipt is read at once', () {
    for (final text in [
      List.filled(80, 'TOTAL 1,00').join(' / '),
      List.filled(40, 'PAIN 1,00 / TOTAL 1,00').join(' / '),
      List.filled(80, '12 TOTAL ........ 1,00').join(' / '),
    ]) {
      read(text);
      final watch = Stopwatch()..start();
      for (var times = 0; times < 10; times++) {
        read(text);
      }
      // A slow machine beside other work: ten times what it takes.
      expect(watch.elapsedMilliseconds, lessThan(1500));
    }
  });
}
