import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/ledger/names.dart';
import 'package:engines/src/moving/former_ledger.dart';

/// What the names that other apps give their categories mean here (`ENG-043`).
///
/// The names an app ships with, in English and in French, and common words that
/// people write for the same things. Folded and in capitals, as `foldName`
/// gives them. A word is here only when it says one thing: what is absent is
/// proposed from its group, or asked.
const Map<String, List<String>> formerExpenseNames = {
  'food.groceries': [
    'FOOD', 'GROCERIES', 'GROCERY', 'ALIMENTATION', 'NOURRITURE', //
    'COURSES', 'MEAT', 'VIANDE', 'FISH', 'POISSON', 'MILK', 'LAIT', 'WATER',
    'GOODS', 'FRUITS', 'VEGETABLES', 'LEGUMES', //
  ],
  'food.bakery': ['BAKERY', 'BOULANGERIE', 'BREAD', 'PAIN'],
  'food.restaurants': [
    'EATING OUT', 'RESTAURANT', 'RESTAURANTS', 'LUNCH', 'DINNER', //
    'BREAKFAST', 'DEJEUNER', 'DINER', 'PETIT DEJEUNER', //
  ],
  'food.coffee': ['BEVERAGES', 'COFFEE', 'CAFE', 'DRINKS', 'BOISSONS'],
  'transport.public_transport': [
    'TRANSPORTATION', 'TRANSPORT', 'TRANSPORTS', 'BUS', 'SUBWAY', 'METRO', //
    'TRAIN', 'NAVIGO', //
  ],
  'transport.fuel': ['FUEL', 'GAS', 'PETROL', 'ESSENCE', 'CARBURANT'],
  'transport.parking_and_tolls': ['PARKING', 'TOLL', 'TOLLS', 'PEAGE'],
  'transport.car_upkeep': [
    'CAR', 'VOITURE', 'MOTO', 'REPARATION', 'VIDANGE', 'LAVAGE', //
  ],
  'transport.car_insurance': [
    'CAR INSURANCE', 'ASSURANCE AUTO', 'ASSURANCE MOTO', 'ASSURANCES AUTO', //
    'ASSURANCES MOTO', 'ASSURANCE VOITURE', //
  ],
  'transport.taxi': ['TAXI'],
  'housing.rent_or_mortgage': ['RENT', 'LOYER', 'MORTGAGE'],
  'housing.home_insurance': ['HOME INSURANCE', 'ASSURANCE HABITATION'],
  'housing.energy': ['ENERGY', 'ENERGIE', 'ELECTRICITY', 'ELECTRICITE'],
  'housing.furniture_and_decoration': [
    'FURNITURE', 'MEUBLES', 'APPLIANCES', 'KITCHEN', 'CUISINE', //
  ],
  'health.pharmacy': ['MEDICINE', 'PHARMACY', 'PHARMACIE', 'MEDICAMENTS'],
  'health.doctor': [
    'HEALTH', 'SANTE', 'HOSPITAL', 'HOPITAL', 'DOCTOR', 'MEDECIN', //
    'SAGE FEMME', 'MIDWIFE', 'DENTISTE', 'DENTIST', //
  ],
  'health.health_insurance': ['MUTUELLE', 'HEALTH INSURANCE'],
  'phone_and_internet.phone': [
    'TELECOM', 'PHONE', 'TELEPHONE', 'MOBILE', 'SMARTPHONE', //
  ],
  'phone_and_internet.internet': ['INTERNET'],
  'family.childcare': ['BABY', 'BEBE', 'CHILDCARE', 'CRECHE'],
  'family.school': [
    'EDUCATION', 'SCHOOL', 'ECOLE', 'SCHOOLING', 'TEXTBOOKS', //
    'SCHOOL SUPPLIES', 'ACADEMY', 'SELF DEVELOPMENT', //
  ],
  'family.gifts': ['GIFT', 'GIFTS', 'CADEAU', 'CADEAUX'],
  'personal.clothes': [
    'APPAREL', 'CLOTHING', 'CLOTHES', 'SHOES', 'FASHION', 'LAUNDRY', //
    'VETEMENTS', 'CHAUSSURES', 'FRIPERIE', 'FRIPPE', 'TAILOR', 'TAILLEUR', //
    'TARZI', //
  ],
  'personal.care': [
    'BEAUTY',
    'COSMETICS',
    'MAKEUP',
    'BEAUTE',
    'COIFFEUR',
    'HAMMAM',
  ],
  'personal.household_goods': [
    'HOUSEHOLD', 'TOILETRIES', 'CHANDLERY', 'MENAGE', 'MAISON', //
  ],
  'personal.pets': ['PET', 'PETS', 'ANIMAUX'],
  'leisure.outings': [
    'CULTURE', 'SOCIAL LIFE', 'FRIEND', 'MOVIE', 'MUSIC', 'SORTIES', //
    'VIE SOCIALE', //
  ],
  'leisure.sport': ['SPORT', 'SPORTS'],
  'leisure.books_and_games': ['BOOKS', 'GAMES', 'LIVRES', 'JEUX'],
  'leisure.travel': ['TRAVEL', 'VOYAGE', 'VOYAGES', 'TRIP', 'VACANCES'],
  'leisure.streaming_and_apps': ['APPS', 'STREAMING', 'IPTV'],
  'money.bank_fees': ['BANK', 'BANQUE', 'BANK FEES', 'FRAIS BANCAIRES'],
  'money.taxes_and_duties': [
    'TAX', 'TAXES', 'IMPOT', 'IMPOTS', 'VIGNETTE', 'VIGNETTES', 'AMENDES', //
    'PASSEPORT', 'PASSPORT', 'TIMBRE', //
  ],
};

/// The same for money that comes in.
const Map<String, List<String>> formerIncomeNames = {
  'income.salary': ['SALARY', 'SALAIRE', 'BONUS', 'PRIME'],
  'income.refunds_and_benefits': [
    'REFUND', 'REFUNDS', 'REMBOURSEMENT', 'REMBOURSEMENTS', 'CAF', 'CPAM', //
  ],
  'income.other_income': [
    'PETTY CASH', 'ALLOWANCE', 'OTHER', 'AUTRE', 'AUTRES', 'GIFT', //
    'CADEAU', //
  ],
};

/// Words of an event in the name of a category.
const Map<EventKind, List<String>> formerEventNames = {
  .party: ['WEDDING', 'MARIAGE', 'ENGAGEMENT', 'FIANCAILLES', 'BIRTH'],
  .trip: ['TRIP', 'VOYAGE', 'VACANCES', 'HOLIDAYS', 'SEJOUR', 'OMRA', 'HAJJ'],
  .move: ['DEMENAGEMENT', 'MOVING'],
};

/// Names of groups that say little of what was bought: their own rows may be
/// anything of the kind, and the user looks at them.
const formerGeneralNames = {
  'FOOD', 'ALIMENTATION', 'NOURRITURE', 'TRANSPORTATION', 'TRANSPORT', //
  'TRANSPORTS', 'HEALTH', 'SANTE', 'HOUSEHOLD', 'MAISON', //
};

/// Words that say that money was a gift, in what people write beside it: in
/// French, in English, and in Tunisian as it is typed on a phone.
const formerGiftWords = {
  'GIFT', 'GIFTS', 'CADEAU', 'CADEAUX', 'NAISSANCE', 'BIRTH', 'NEWBORN', //
  'MARIAGE', 'WEDDING', 'FIANCAILLES', 'ANNIVERSAIRE', 'BIRTHDAY', //
  '3ERS', '3ERRS', 'KHOTBA', 'TOUHOUR', 'NJE7', 'MABROUK', //
};

/// Words that say that something is still to be looked at.
const formerToReviewWords = {'TODO', 'A VERIFIER', 'TO CHECK', 'TO VERIFY'};

/// Names under which an app keeps what is lent and borrowed.
const formerLoanNames = {'LOAN', 'LOANS', 'PRET', 'PRETS', 'DETTE', 'DETTES'};

/// Names that say that nothing was said.
const formerBlankNames = {
  'UNKNOWN', 'UNKOWN', 'INCONNU', 'OTHER', 'AUTRE', 'AUTRES', 'NONE', //
  'SANS CATEGORIE', 'UNCATEGORISED', 'UNCATEGORIZED', //
};

/// Words that say what an account is.
const Map<FormerAccountKind, List<String>> formerAccountNames = {
  .cash: ['CASH', 'ESPECES', 'LIQUIDE', 'PORTE MONNAIE', 'PORTEFEUILLE'],
  .savings: ['SAVINGS', 'SAVING', 'EPARGNE', 'LIVRET', 'LIVRETS'],
  .card: ['CARD', 'CARTE'],
};

/// What an account is: what its name says, or else what the other app says,
/// which is often the group it was first put in.
FormerAccountKind formerAccountKind(String name, FormerAccountKind said) =>
    formerAccountNames.entries
        .where((one) => formerHolds(name, one.value))
        .firstOrNull
        ?.key ??
    said;

/// [name] as the lists here are written.
String formerKey(String name) =>
    foldName(name).toUpperCase().replaceAll(_between, ' ').trim();

final _between = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

/// Whether one of [names] stands in [text], as whole words.
bool formerHolds(String text, Iterable<String> names) {
  final words = ' ${formerKey(text)} ';
  return names.any((name) => words.contains(' $name '));
}

/// What kind of event the name of a category says, or null.
EventKind? formerEventOf(String name) => formerEventNames.entries
    .where((one) => formerHolds(name, one.value))
    .firstOrNull
    ?.key;
