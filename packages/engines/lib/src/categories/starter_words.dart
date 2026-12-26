/// Where a word of the list is used.
enum StarterPack { generic, french, tunisian }

/// What a word on a bank line says to an app that knows nothing yet
/// (`ENG-026` rule 6). All packs are read together: one user may have an
/// account in both countries.
///
/// A word is here only when it says one thing, wherever it stands on a line. A
/// brand that is a common word, a town, or somebody's name is left out
/// (`TOTAL`, `ORANGE`, `LECLERC`), and so is one that sells two kinds of
/// things. A missing word costs one tap, a wrong one files a whole statement
/// badly.
const Map<StarterPack, Map<String, List<String>>> starterWords = {
  StarterPack.generic: {
    'food.groceries': [
      'SUPERMARCHE', 'HYPERMARCHE', 'SUPERETTE', 'SUPERMARKET', 'GROCERY', //
      'EPICERIE', 'BOUCHERIE', 'POISSONNERIE', 'FROMAGERIE', 'PRIMEUR',
      'CARREFOUR', 'MONOPRIX', //
    ],
    'food.bakery': ['BOULANGERIE', 'PATISSERIE', 'BAKERY'],
    'food.restaurants': [
      'RESTAURANT', 'PIZZERIA', 'PIZZA', 'BRASSERIE', 'CREPERIE', 'KEBAB', //
      'SUSHI', 'TACOS', 'BURGER', 'MCDONALD', 'MCDONALDS', 'KFC',
      'DELIVEROO', 'UBEREATS', //
    ],
    'food.coffee': ['CAFE', 'COFFEE', 'STARBUCKS'],
    'transport.fuel': ['CARBURANT', 'ESSO', 'SHELL'],
    'transport.parking_and_tolls': ['PARKING', 'PEAGE', 'AUTOROUTE'],
    'transport.car_upkeep': ['GARAGE', 'PNEU', 'PNEUS'],
    'transport.taxi': ['TAXI', 'UBER'],
    'transport.public_transport': ['TRAMWAY'],
    'health.pharmacy': ['PHARMACIE', 'PARAPHARMACIE', 'PHARMACY'],
    'health.doctor': [
      'DOCTEUR', 'MEDECIN', 'DENTISTE', 'DENTAIRE', 'CLINIQUE', 'HOPITAL', //
      'RADIOLOGIE', 'OPHTALMOLOGUE', 'KINESITHERAPEUTE', //
    ],
    'housing.repairs': ['QUINCAILLERIE', 'PLOMBIER', 'BRICOLAGE'],
    'housing.furniture_and_decoration': ['IKEA', 'CONFORAMA', 'MEUBLES'],
    'family.childcare': ['CRECHE'],
    'family.school': ['ECOLE', 'LYCEE', 'UNIVERSITE', 'CANTINE'],
    'family.gifts': ['FLEURISTE'],
    'personal.clothes': ['ZARA', 'KIABI', 'UNIQLO', 'CHAUSSURES'],
    'personal.care': ['COIFFEUR', 'COIFFURE', 'BARBIER', 'SEPHORA'],
    'personal.pets': ['VETERINAIRE', 'ANIMALERIE'],
    'leisure.streaming_and_apps': ['NETFLIX', 'SPOTIFY', 'DEEZER'],
    'leisure.outings': ['CINEMA', 'THEATRE', 'MUSEE'],
    'leisure.sport': ['DECATHLON', 'FITNESS', 'PISCINE'],
    'leisure.books_and_games': ['LIBRAIRIE'],
    'leisure.travel': ['HOTEL', 'AIRBNB', 'RYANAIR', 'EASYJET', 'TRANSAVIA'],
    'income.salary': ['SALAIRE', 'SALAIRES', 'SALARY', 'PAYROLL'],
  },
  StarterPack.french: {
    'food.groceries': [
      'AUCHAN', 'LIDL', 'ALDI', 'INTERMARCHE', 'FRANPRIX', 'PICARD', //
      'BIOCOOP', //
    ],
    'housing.energy': ['EDF', 'ENGIE'],
    'housing.repairs': ['CASTORAMA', 'BRICORAMA'],
    'transport.public_transport': ['SNCF', 'RATP', 'NAVIGO'],
    'transport.parking_and_tolls': ['APRR', 'SANEF', 'AUTOROUTES'],
    'transport.car_upkeep': ['NORAUTO', 'MIDAS'],
    'phone_and_internet.phone': ['SOSH'],
    'family.childcare': ['PAJEMPLOI'],
    'money.taxes_and_duties': ['DGFIP', 'IMPOT', 'IMPOTS'],
    'income.refunds_and_benefits': ['CPAM', 'CAF'],
  },
  StarterPack.tunisian: {
    'housing.energy': ['STEG'],
    'housing.water': ['SONEDE'],
    'phone_and_internet.internet': ['TOPNET', 'GLOBALNET'],
    'phone_and_internet.phone': ['OOREDOO'],
    'transport.public_transport': ['TRANSTU', 'SNCFT', 'SNTRI'],
    'transport.fuel': ['AGIL'],
    'leisure.travel': ['TUNISAIR', 'NOUVELAIR'],
  },
};

/// The key of the category that each word says.
final Map<String, String> starterCategories = {
  for (final pack in starterWords.values)
    for (final MapEntry(:key, value: words) in pack.entries)
      for (final word in words) word: key,
};
