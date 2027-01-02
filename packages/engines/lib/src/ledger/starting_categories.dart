import 'package:engines/src/ledger/kinds.dart';

/// A group of the list a new user starts with.
final class StartingGroup extends StartingCategory {
  const new({
    required super.key,
    required super.french,
    required super.english,
    required super.nature,
    required this.kind,
    required String super.icon,
    required this.colour,
    required this.categories,
  });

  final CategoryKind kind;

  /// The name of a colour, which the app draws. Its categories share it.
  final String colour;
  final List<StartingCategory> categories;
}

final class StartingCategory {
  const new({
    required this.key,
    required this.french,
    required this.english,
    required this.nature,
    this.icon,
    this.system,
  });

  /// Kept with the category until the user renames it (`LED-003`).
  final String key;
  final String french;
  final String english;
  final CategoryNature nature;

  /// The name of a picture, which the app draws. That of the group without it.
  final String? icon;

  /// Set when the app itself uses the category, so it cannot be deleted.
  final SystemCategory? system;
}

/// What a ledger has once an import from another app held the correction of a
/// balance (`ENG-043` rule 2), and not before: in the group of what is neither
/// spent nor earned.
const unexplainedCategory = StartingCategory(
  key: 'transfer.unexplained',
  french: 'Non expliqué',
  english: 'Not explained',
  nature: .essential,
  system: .unexplained,
);

final Map<String, StartingCategory> _byKey = {
  unexplainedCategory.key: unexplainedCategory,
  for (final group in startingCategories) ...{
    group.key: group,
    for (final category in group.categories) category.key: category,
  },
};

/// The name of a category the user has not renamed. Null when an older app
/// shipped a [key] that is gone: its stored name is shown then.
String? startingCategoryName(String key, String language) {
  final category = _byKey[key];
  return language == 'fr' ? category?.french : category?.english;
}

/// docs/spec/02-data-model.md §12.1.
const List<StartingGroup> startingCategories = [
  StartingGroup(
    key: 'housing',
    french: 'Logement',
    english: 'Housing',
    kind: CategoryKind.expense,
    nature: CategoryNature.essential,
    icon: 'home',
    colour: 'brown',
    categories: [
      StartingCategory(
        key: 'housing.rent_or_mortgage',
        french: 'Loyer ou crédit',
        english: 'Rent or mortgage',
        nature: CategoryNature.fixed,
        icon: 'home',
      ),
      StartingCategory(
        key: 'housing.building_charges',
        french: 'Charges',
        english: 'Building charges',
        nature: CategoryNature.fixed,
        icon: 'building',
      ),
      StartingCategory(
        key: 'housing.home_insurance',
        french: 'Assurance habitation',
        english: 'Home insurance',
        nature: CategoryNature.fixed,
        icon: 'shield',
      ),
      StartingCategory(
        key: 'housing.energy',
        french: 'Énergie',
        english: 'Energy',
        nature: CategoryNature.essential,
        icon: 'energy',
      ),
      StartingCategory(
        key: 'housing.water',
        french: 'Eau',
        english: 'Water',
        nature: CategoryNature.essential,
        icon: 'water',
      ),
      StartingCategory(
        key: 'housing.repairs',
        french: 'Réparations',
        english: 'Repairs',
        nature: CategoryNature.essential,
        icon: 'tools',
      ),
      StartingCategory(
        key: 'housing.furniture_and_decoration',
        french: 'Meubles et décoration',
        english: 'Furniture and decoration',
        nature: CategoryNature.discretionary,
        icon: 'sofa',
      ),
    ],
  ),
  StartingGroup(
    key: 'food',
    french: 'Alimentation',
    english: 'Food',
    kind: CategoryKind.expense,
    nature: CategoryNature.essential,
    icon: 'food',
    colour: 'green',
    categories: [
      StartingCategory(
        key: 'food.groceries',
        french: 'Courses',
        english: 'Groceries',
        nature: CategoryNature.essential,
        icon: 'basket',
      ),
      StartingCategory(
        key: 'food.bakery',
        french: 'Boulangerie',
        english: 'Bakery',
        nature: CategoryNature.essential,
        icon: 'bakery',
      ),
      StartingCategory(
        key: 'food.restaurants',
        french: 'Restaurants',
        english: 'Restaurants',
        nature: CategoryNature.discretionary,
      ),
      StartingCategory(
        key: 'food.coffee',
        french: 'Café',
        english: 'Coffee',
        nature: CategoryNature.discretionary,
        icon: 'coffee',
      ),
    ],
  ),
  StartingGroup(
    key: 'transport',
    french: 'Transports',
    english: 'Transport',
    kind: CategoryKind.expense,
    nature: CategoryNature.essential,
    icon: 'transport',
    colour: 'blue',
    categories: [
      StartingCategory(
        key: 'transport.public_transport',
        french: 'Transports en commun',
        english: 'Public transport',
        nature: CategoryNature.essential,
      ),
      StartingCategory(
        key: 'transport.fuel',
        french: 'Carburant',
        english: 'Fuel',
        nature: CategoryNature.essential,
        icon: 'fuel',
      ),
      StartingCategory(
        key: 'transport.parking_and_tolls',
        french: 'Parking et péages',
        english: 'Parking and tolls',
        nature: CategoryNature.essential,
        icon: 'parking',
      ),
      StartingCategory(
        key: 'transport.car_upkeep',
        french: 'Entretien auto',
        english: 'Car upkeep',
        nature: CategoryNature.essential,
        icon: 'car',
      ),
      StartingCategory(
        key: 'transport.car_insurance',
        french: 'Assurance auto',
        english: 'Car insurance',
        nature: CategoryNature.fixed,
        icon: 'shield',
      ),
      StartingCategory(
        key: 'transport.taxi',
        french: 'Taxi',
        english: 'Taxi',
        nature: CategoryNature.discretionary,
        icon: 'taxi',
      ),
    ],
  ),
  StartingGroup(
    key: 'health',
    french: 'Santé',
    english: 'Health',
    kind: CategoryKind.expense,
    nature: CategoryNature.essential,
    icon: 'health',
    colour: 'red',
    categories: [
      StartingCategory(
        key: 'health.pharmacy',
        french: 'Pharmacie',
        english: 'Pharmacy',
        nature: CategoryNature.essential,
        icon: 'pharmacy',
      ),
      StartingCategory(
        key: 'health.doctor',
        french: 'Médecin',
        english: 'Doctor',
        nature: CategoryNature.essential,
      ),
      StartingCategory(
        key: 'health.health_insurance',
        french: 'Mutuelle',
        english: 'Health insurance',
        nature: CategoryNature.essential,
        icon: 'shield',
      ),
    ],
  ),
  StartingGroup(
    key: 'phone_and_internet',
    french: 'Téléphone et internet',
    english: 'Phone and internet',
    kind: CategoryKind.expense,
    nature: CategoryNature.essential,
    icon: 'phone',
    colour: 'indigo',
    categories: [
      StartingCategory(
        key: 'phone_and_internet.phone',
        french: 'Téléphone',
        english: 'Phone',
        nature: CategoryNature.fixed,
      ),
      StartingCategory(
        key: 'phone_and_internet.internet',
        french: 'Internet',
        english: 'Internet',
        nature: CategoryNature.fixed,
        icon: 'internet',
      ),
    ],
  ),
  StartingGroup(
    key: 'family',
    french: 'Famille',
    english: 'Family',
    kind: CategoryKind.expense,
    nature: CategoryNature.essential,
    icon: 'family',
    colour: 'pink',
    categories: [
      StartingCategory(
        key: 'family.childcare',
        french: 'Garde d’enfants',
        english: 'Childcare',
        nature: CategoryNature.essential,
        icon: 'child',
      ),
      StartingCategory(
        key: 'family.school',
        french: 'École',
        english: 'School',
        nature: CategoryNature.essential,
        icon: 'school',
      ),
      StartingCategory(
        key: 'family.money_sent_to_family',
        french: 'Argent envoyé à la famille',
        english: 'Money sent to family',
        nature: CategoryNature.essential,
        icon: 'transfer',
      ),
      StartingCategory(
        key: 'family.gifts',
        french: 'Cadeaux',
        english: 'Gifts',
        nature: CategoryNature.discretionary,
        icon: 'gift',
      ),
    ],
  ),
  StartingGroup(
    key: 'personal',
    french: 'Personnel',
    english: 'Personal',
    kind: CategoryKind.expense,
    nature: CategoryNature.essential,
    icon: 'person',
    colour: 'purple',
    categories: [
      StartingCategory(
        key: 'personal.clothes',
        french: 'Vêtements',
        english: 'Clothes',
        nature: CategoryNature.essential,
        icon: 'clothes',
      ),
      StartingCategory(
        key: 'personal.care',
        french: 'Soins',
        english: 'Care',
        nature: CategoryNature.essential,
      ),
      StartingCategory(
        key: 'personal.household_goods',
        french: 'Produits de la maison',
        english: 'Household goods',
        nature: CategoryNature.essential,
        icon: 'basket',
      ),
      StartingCategory(
        key: 'personal.pets',
        french: 'Animaux',
        english: 'Pets',
        nature: CategoryNature.essential,
        icon: 'pets',
      ),
    ],
  ),
  StartingGroup(
    key: 'leisure',
    french: 'Loisirs',
    english: 'Leisure',
    kind: CategoryKind.expense,
    nature: CategoryNature.discretionary,
    icon: 'leisure',
    colour: 'orange',
    categories: [
      StartingCategory(
        key: 'leisure.streaming_and_apps',
        french: 'Streaming et applis',
        english: 'Streaming and apps',
        nature: CategoryNature.discretionary,
        icon: 'screen',
      ),
      StartingCategory(
        key: 'leisure.outings',
        french: 'Sorties',
        english: 'Outings',
        nature: CategoryNature.discretionary,
      ),
      StartingCategory(
        key: 'leisure.sport',
        french: 'Sport',
        english: 'Sport',
        nature: CategoryNature.discretionary,
        icon: 'sport',
      ),
      StartingCategory(
        key: 'leisure.books_and_games',
        french: 'Livres et jeux',
        english: 'Books and games',
        nature: CategoryNature.discretionary,
        icon: 'books',
      ),
      StartingCategory(
        key: 'leisure.travel',
        french: 'Voyages',
        english: 'Travel',
        nature: CategoryNature.discretionary,
        icon: 'travel',
      ),
    ],
  ),
  StartingGroup(
    key: 'money',
    french: 'Argent',
    english: 'Money',
    kind: CategoryKind.expense,
    nature: CategoryNature.essential,
    icon: 'bank',
    colour: 'grey',
    categories: [
      StartingCategory(
        key: 'money.bank_fees',
        french: 'Frais bancaires',
        english: 'Bank fees',
        nature: CategoryNature.fixed,
      ),
      StartingCategory(
        key: 'money.taxes_and_duties',
        french: 'Impôts et taxes',
        english: 'Taxes and duties',
        nature: CategoryNature.fixed,
      ),
      StartingCategory(
        key: 'money.loan_payments',
        french: 'Remboursements de prêt',
        english: 'Loan payments',
        nature: CategoryNature.fixed,
        icon: 'loan',
      ),
      StartingCategory(
        key: 'money.fx_and_fees',
        french: 'Change et frais',
        english: 'FX and fees',
        nature: CategoryNature.essential,
        system: SystemCategory.fxAndFees,
      ),
    ],
  ),
  StartingGroup(
    key: 'other',
    french: 'Autres',
    english: 'Other',
    kind: CategoryKind.expense,
    nature: CategoryNature.essential,
    icon: 'other',
    colour: 'grey',
    categories: [
      StartingCategory(
        key: 'other.untracked_cash',
        french: 'Espèces non suivies',
        english: 'Untracked cash',
        nature: CategoryNature.essential,
        icon: 'cash',
        system: SystemCategory.untrackedCash,
      ),
      StartingCategory(
        key: 'other.uncategorised',
        french: 'Sans catégorie',
        english: 'Uncategorised',
        nature: CategoryNature.essential,
        system: SystemCategory.uncategorised,
      ),
    ],
  ),
  StartingGroup(
    key: 'income',
    french: 'Revenus',
    english: 'Income',
    kind: CategoryKind.income,
    nature: CategoryNature.essential,
    icon: 'income',
    colour: 'teal',
    categories: [
      StartingCategory(
        key: 'income.salary',
        french: 'Salaire',
        english: 'Salary',
        nature: CategoryNature.essential,
      ),
      StartingCategory(
        key: 'income.refunds_and_benefits',
        french: 'Remboursements et aides',
        english: 'Refunds and benefits',
        nature: CategoryNature.essential,
      ),
      StartingCategory(
        key: 'income.other_income',
        french: 'Autres revenus',
        english: 'Other income',
        nature: CategoryNature.essential,
      ),
    ],
  ),
  StartingGroup(
    key: 'transfer',
    french: 'Virement interne',
    english: 'Transfer',
    kind: CategoryKind.transfer,
    nature: CategoryNature.essential,
    icon: 'transfer',
    colour: 'grey',
    categories: [
      StartingCategory(
        key: 'transfer.transfer',
        french: 'Virement interne',
        english: 'Transfer',
        nature: CategoryNature.essential,
        system: SystemCategory.transfer,
      ),
    ],
  ),
];
