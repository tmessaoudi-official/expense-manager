/// The words that French and Tunisian receipts are read by (`ENG-025`), in
/// capitals and without accents. English is here for the shops of both.
library;

/// How a currency is written on paper, by its code.
final currencySigns = {
  'EUR': RegExp(r'€|\bEUR(?:OS?)?\b', caseSensitive: false),
  'TND': RegExp(
    // "DT TVA" is "of which".
    r'\b(?:TND|DT(?!\s*\p{L})|DINARS?)\b|د\.?\s?ت',
    caseSensitive: false,
    unicode: true,
  ),
};

/// What the line of a total begins with, the longest first.
const totalWords = [
  'GRAND TOTAL', 'PRIX TOTAL', 'SOMME A PAYER', 'NET TTC', //
  'TOTAL TTC', 'TOTAL A PAYER', 'NET A PAYER', 'MONTANT TTC', //
  'RESTE A PAYER', 'TOTAL A REGLER', 'NET A REGLER', 'RESTE A REGLER',
  'PRIX TTC',
  'SOMME DUE',
  'SOLDE A PAYER',
  'SOLDE DU',
  'TOTAL',
  'A PAYER',
  'A REGLER',
  'MONTANT',
  'TTC',
];

/// A line that holds one of these is not the total, whatever it begins with.
const neverTotal = {
  'SOUS', 'HT', 'TVA', 'REMISE', 'REMISES', 'RENDU', 'MONNAIE', //
  'ESPECES', 'CARTE', 'CB', 'CHEQUE', 'POINTS', 'ELIGIBLE', 'TR',
  'PROMOTION', 'PROMOTIONS', 'PROMO', 'REDUCTION', 'REDUCTIONS',
  'AVANTAGE', 'AVANTAGES', 'ECONOMIE', 'ECONOMIES', 'FIDELITE',
  'ARTICLES', 'ARTICLE',
  'TICKETS', 'GAGNE', 'GAGNES', 'BON', 'BONS', 'IMMEDIAT',
  // Cash that was handed over.
  'RECU', 'VERSE', 'DONNE', 'REMIS', 'RENDRE', 'RENDUE', 'RENDUS', 'RENDUES',
  // The petrol company.
  'ENERGIES', 'NERGIES', 'ACCESS', 'TUNISIE',
};

/// What the line of a payment begins with.
const paymentWords = [
  'ESPECES', 'ESPECE', 'CARTE', 'CB', 'CHEQUE', 'CHEQUES', 'VISA', //
  'MASTERCARD', 'TITRES RESTAURANT', 'TITRE RESTAURANT',
  'TICKETS RESTAURANT', 'TICKET RESTAURANT', 'SANS CONTACT', 'TITRES RESTO',
  'TITRE RESTO', 'TICKETS RESTO', 'TICKET RESTO', 'TITRES REST', 'TITRE REST',
  'TICKETS REST', 'TICKET REST', 'REGLEMENT', 'PAIEMENT', 'PAYE', 'REGLE',
  'VIREMENT', 'AMEX', 'AMERICAN EXPRESS', 'MAESTRO', 'APPLE PAY',
  'GOOGLE PAY', 'RECU', 'SWILE', 'EDENRED', 'CONECS', 'PLUXEE', 'BIMPLI',
  'SODEXO', 'UP DEJEUNER', 'APETIZ', 'TR',
];

/// On a payment that is printed as taken away: "TICKET RESTO -8,00".
const paidPartWords = {
  'RESTO', 'RESTAURANT', 'REST', 'DEJEUNER', 'CADEAU', 'SWILE', //
  'EDENRED', 'CONECS', 'PLUXEE', 'BIMPLI', 'SODEXO', 'APETIZ', 'TR',
};

/// How the words begin of money that was given before, or in another way: with
/// it the price was more than what is left.
const formerPayments = [
  'AVOIR', 'ACHAT', 'CADEAU', 'REGLE', 'PAYE', 'PAIE', 'ACOMPT', 'ACPT', //
  'ARRHE', 'VERSE', 'DEPOT', 'AVANCE', 'PREPA', 'RESERV', 'CHEQUE',
  'TICKET', 'TITRE', 'RESTO', 'RESTAU', 'VACANCE', 'ASSUR', 'SWILE',
  'EDENRED', 'CONECS', 'PLUXEE', 'BIMPLI', 'SODEXO', 'APETIZ', 'KADEOS',
  'DEJEUNER',
];

/// A line that holds one of these is no payment, though it begins as one.
const neverPayments = {
  'POSTALE', 'POSTALES', 'ROUTIERE', 'ROUTIERES', 'SIM', 'SD', 'MEMOIRE', //
  'ANNIVERSAIRE', 'VOEUX', 'CADEAU', 'JEUX', 'JOUER', 'RECHARGE',
  'TELEPHONE', 'TELEPHONIQUE', 'PREPAYEE',
};

/// What was given back.
const changeWords = {
  'RENDU', 'RENDUE', 'RENDUS', 'RENDUES', 'RENDRE', 'RETOUR', //
};

/// Real words, one letter away from one of the lists above.
const lookalikes = {'TARTE', 'CARPE', 'CARRE'};

/// Not a thing that was bought.
const neverItems = {
  'SOUS', 'HT', 'TVA', 'CAPITAL', 'SIRET', 'RCS', 'TEL', 'VOLUME', //
  'ELIGIBLE', 'ELIGIBLES',
};

const discountWords = {
  'REMISE', 'REMISES', 'REDUCTION', 'REDUCTIONS', 'RABAIS', //
  'RISTOURNE', 'RISTOURNES',
};

/// The same, but only where the line begins: "YAOURT PROMO" is bought.
const firstDiscountWords = {
  'PROMO', 'PROMOS', 'PROMOTION', 'PROMOTIONS', 'DISCOUNT', //
};

/// Under the total, amounts that never say anything against it: a tax, the
/// company, what a meal card may pay.
const besideTotal = {
  'HT', 'TVA', 'CAPITAL', 'SIRET', 'RCS', 'TEL', 'ELIGIBLE', 'ELIGIBLES', //
};

/// Beside "SOLDE": the points or the savings of a customer.
const accountWords = {
  'ANCIEN', 'NOUVEAU', 'PRECEDENT', 'ACTUEL', 'VOTRE', //
};

/// The same once what was paid makes the total: good news, a share for each.
const saysNothing = {
  'PROMOTION', 'PROMOTIONS', 'POINTS', 'AVANTAGE', 'AVANTAGES', //
  'ECONOMIE', 'ECONOMIES', 'ECONOMISE', 'ECONOMISEZ', 'CAGNOTTE', 'FIDELITE',
  'GAGNE', 'GAGNES', 'TICKETS', 'PLAFOND', 'PERSONNE', 'PERS',
  'PREAUTORISATION', 'CUMUL', 'CUMULEZ', 'OBTENU', 'OBTENUS',
};

/// Beside a discount: "AVANTAGE CARTE -2,00".
const Set<String> rewardWords = {
  'FIDELITE', 'AVANTAGE', 'AVANTAGES', 'OFFERT', 'OFFERTE', 'OFFERTS', //
  'GRATUIT', 'GRATUITE', 'SOLDES', 'COUPON', 'COUPONS', 'OFFRE', 'OFFRES',
  'LOT', 'LOTS', 'PRIX', 'REM', 'BR', 'IMMEDIAT', 'IMMEDIATE', 'CONSIGNE',
  ...firstDiscountWords,
};

/// "BILLET ALLER RETOUR", "MERCI DE NOUS AVOIR CHOISIS": nothing is given back.
const notRefunds = {'ALLER', 'MERCI', 'NOUS', 'VOUS'};

/// The title of a paper that nobody paid.
const noPurchase = {
  'DEVIS', 'PROFORMA', 'ESTIMATION', 'RACHAT', 'REPRISE', //
  'PROPOSITION', 'BDC', 'GAB', 'DAB',
};

/// The same, of two words.
const noPurchasePairs = [
  ('PRO', 'FORMA'), ('BON', 'COMMANDE'), ('BON', 'ACHAT'), //
  ('BON', 'CONSIGNE'), ('BON', 'LIVRAISON'), ('NOTE', 'CREDIT'),
  ('OFFRE', 'PRIX'), ('CONFIRMATION', 'COMMANDE'),
];

/// Of a payment that did not go through.
const refusedWords = {
  'REFUSE', 'REFUSEE', 'ABANDONNE', 'ABANDONNEE', 'ECHOUE', 'ECHOUEE', //
  'REFUS', 'ABANDON', 'ECHEC', 'ANNULE', 'ANNULEE',
};

/// The same after a "NON". Cheques that are "NON ACCEPTES" are a rule of the
/// shop, and are many.
const grantedWords = {
  'AUTORISE', 'AUTORISEE', 'ABOUTI', 'ABOUTIE', 'ACCEPTE', 'ACCEPTEE', //
  'VALIDE', 'VALIDEE',
};

/// Goods that come back, and what makes of it a rule of the shop.
const goods = {
  'ARTICLE', 'ARTICLES', 'MARCHANDISE', 'MARCHANDISES', 'PRODUIT', //
  'PRODUITS',
};
const ruleWords = {
  'JOURS', 'JOUR', 'SOUS', 'POSSIBLE', 'POSSIBLES', 'SANS', 'AUCUN', 'NI', //
  'PAS', 'NON',
};

const tipWords = {'POURBOIRE', 'POURBOIRES', 'TIP', 'TIPS'};

/// Beside the share of each at a table, and nothing else.
const shareWords = {
  'SOIT', 'PAR', 'PERS', 'PERSONNE', 'PRIX', 'MONTANT', 'PART', 'TOTAL', //
  'ENVIRON', 'EUR', 'EURO', 'EUROS', 'TTC',
};

/// Someone else pays a part.
const insuranceWords = {
  'CPAM', 'MUTUELLE', 'MUTUELLES', 'AMO', 'AMC', 'VITALE', 'ASSURE', //
  'CNAM', 'SECU',
};

/// Beside a way to pay, the words that name no one else who paid.
const knownWays = {
  'BANCAIRE', 'BANCAIRES', 'BLEUE', 'VISA', 'MASTERCARD', 'MAESTRO', //
  'AMEX', 'AMERICAN', 'EXPRESS', 'SANS', 'CONTACT', 'EMV', 'PUCE', 'DEBIT',
  'CREDIT', 'PAR', 'VOTRE', 'CLIENT', 'TOTAL', 'TTC', 'MONTANT', 'EUR',
  'EURO', 'EUROS', 'TND', 'COMPTANT', 'EFFECTUE', 'ESPECES', 'ESPECE',
  'CHEQUE', 'CHEQUES', 'TITRE',
  'TITRES', 'TICKET', 'TICKETS', 'RESTAURANT', 'RESTO', 'REST', 'DEJEUNER',
  'SWILE', 'EDENRED', 'CONECS', 'PLUXEE', 'BIMPLI', 'SODEXO', 'APETIZ',
  'CADEAU', 'APPLE', 'GOOGLE', 'PAY', 'GOLD', 'PREMIER', 'CLASSIC',
  'INTERNATIONAL', 'NATIONALE', 'BUSINESS', 'TPE', 'VACANCES', 'ANCV',
  'DEMATERIALISE', 'DEMATERIALISES', 'ELECTRONIQUE', 'MONNAIE', 'BANQUE',
  // The bank of the card.
  'AGRICOLE', 'MUTUEL', 'BNP', 'PARIBAS', 'LCL', 'SOCIETE', 'GENERALE',
  'POSTALE', 'CAISSE', 'EPARGNE', 'POPULAIRE', 'BOURSORAMA', 'BOURSOBANK',
  'REVOLUT', 'BIAT', 'STB', 'BNA', 'ATTIJARI', 'ZITOUNA', 'AMEN',
};

/// A currency that no account has.
final foreignSigns = RegExp(
  r'\b(?:CHF|USD|GBP|MAD|DZD|LYD|CAD|XOF|XAF|TRY|FCFA)\b',
);

/// The same in any letters, beside an amount.
final RegExp foreignNearAmount = RegExp(
  r'\d\s?(?:(?:chf|usd|gbp|mad|dzd|lyd|cad|xof|xaf|try|fcfa|dhs?|frs)\b|\$)'
  r'|(?:\b(?:chf|usd|gbp|mad|dzd|lyd|cad|xof|xaf|try|fcfa|dhs?|frs)|\bfr\.|\$)\s?\d',
  caseSensitive: false,
);

/// The head of a receipt that is no name: a greeting, a title, a number.
const neverShops = {
  'TICKET', 'FACTURE', 'DUPLICATA', 'BIENVENUE', 'BONJOUR', 'TEL', //
  'TELEPHONE', 'SIRET', 'TVA', 'MF', 'RCS', 'ARTICLE',
  'OUVERT', 'OUVERTURE', 'HORAIRE', 'HORAIRES', 'ACCUEILLI', 'VENTE',
  'SERVI', 'SERVIE',
};

/// What a shop may be called, and no article is.
const headWords = {'MAGASIN', 'BOUTIQUE', 'CAISSE', 'CLIENT', 'CLIENTE'};

/// The form of a company, which is not the name of its shop.
const companyWords = {
  'SAS', 'SASU', 'SARL', 'EURL', 'SNC', 'SUARL', //
};

/// What an address holds.
const streetWords = {
  'RUE', 'AVENUE', 'AV', 'BOULEVARD', 'BD', 'PLACE', 'ROUTE', 'CHEMIN', //
  'IMPASSE', 'ALLEE', 'QUAI', 'PL', 'CHAUSSEE', 'ZA', 'ZI', 'ZAC', 'CEDEX',
};

/// How the months are written, from January.
const monthWords = [
  {'JAN', 'JANV', 'JANVIER', 'JANUARY'},
  {'FEV', 'FEVR', 'FEVRIER', 'FEB', 'FEBRUARY'},
  {'MAR', 'MARS', 'MARCH'},
  {'AVR', 'AVRIL', 'APR', 'APRIL'},
  {'MAI', 'MAY'},
  {'JUN', 'JUIN', 'JUNE'},
  {'JUL', 'JUIL', 'JUILLET', 'JULY'},
  {'AOU', 'AOUT', 'AUG', 'AUGUST'},
  {'SEP', 'SEPT', 'SEPTEMBRE', 'SEPTEMBER'},
  {'OCT', 'OCTOBRE', 'OCTOBER'},
  {'NOV', 'NOVEMBRE', 'NOVEMBER'},
  {'DEC', 'DECEMBRE', 'DECEMBER'},
];

/// The shops that many people go to, as the app writes them, and other ways
/// that their receipts do. A help, never a complete list: the longer name
/// comes before the one that it holds.
const bigShops = {
  'Carrefour City': <String>[],
  'Carrefour Market': <String>[],
  'Carrefour Express': <String>[],
  'Carrefour Contact': <String>[],
  'Carrefour': <String>[],
  'Auchan': <String>[],
  'Grand Frais': <String>[],
  'E.Leclerc': ['LECLERC', 'ELECLERC'],
  'Intermarché': ['ITM'],
  'Leroy Merlin': <String>[],
  'Lidl': <String>[],
  'Super U': <String>[],
  'Hyper U': <String>[],
  'U Express': <String>[],
  'Aldi': <String>[],
  'Monoprix': <String>[],
  'Franprix': <String>[],
  'Norauto': <String>[],
  'Feu Vert': <String>[],
  'TotalEnergies': ['TOTAL ENERGIES', 'TOTALENERGIES ACCESS'],
  'Decathlon': <String>[],
  'Castorama': <String>[],
  'Bricorama': <String>[],
  'Bricomarché': <String>[],
  'Brico Dépôt': <String>[],
  'Mr.Bricolage': ['MR BRICOLAGE'],
  'Ikea': <String>[],
  'Darty': <String>[],
  'Fnac': <String>[],
  'Cultura': <String>[],
  'Kiabi': <String>[],
  'Primark': <String>[],
  'Sephora': <String>[],
  'Gifi': <String>[],
  'Naturalia': <String>[],
  'Biocoop': <String>[],
  'Burger King': <String>[],
  "McDonald's": ['MCDONALDS', 'MC DONALD S'],
  'Starbucks': <String>[],
  'Jardiland': <String>[],
  'Truffaut': <String>[],
  'Conforama': <String>[],
  'Magasin Général': <String>[],
  'Géant Casino': ['HYPERMARCHE GEANT'],
};

/// The same for those whose name is a word, or the name of a person.
const shopsThatAreWords = {
  'Action': <String>[],
  'But': <String>[],
  'Casino': ['CASINO SUPERMARCHE', 'CASINO SUPERMARCHES', 'PETIT CASINO'],
  'Cora': <String>[],
  'Match': ['SUPERMARCHE MATCH'],
  'Géant': <String>[],
  'Netto': <String>[],
  'Spar': <String>[],
  'Aziza': <String>[],
  'Shell': <String>[],
  'Esso': ['ESSO EXPRESS'],
  'Avia': <String>[],
  'Agil': <String>[],
  'Nocibé': <String>[],
  'Zara': <String>[],
  'Boulanger': <String>[],
  'Picard': ['PICARD SURGELES'],
};

/// Words that say what a shop is, not which one.
const commonShopWords = {
  'CHEZ', 'MAISON', 'BOULANGERIE', 'PATISSERIE', 'BOUCHERIE', 'EPICERIE', //
  'PHARMACIE', 'RESTAURANT', 'CAFE', 'BRASSERIE', 'PIZZERIA', 'MARCHE',
  'SUPERMARCHE', 'MAGASIN', 'STATION', 'GARAGE', 'COIFFURE', 'SALON',
  'PRIMEUR', 'PRIMEURS', 'FRUITS', 'LEGUMES', 'TABAC', 'PRESSE', 'HOTEL',
  'SOCIETE', 'FRERES', 'FILS', 'PARIS', 'TUNIS', 'FRANCE', 'TUNISIE',
  'GRAND', 'GRANDE', 'PETIT', 'PETITE', 'DISTRIBUTION', 'SERVICES', 'SERVICE',
  'CENTRE', 'RELAIS', 'SAINT', 'SARL', 'SASU', 'EURL', 'SUARL',
};
