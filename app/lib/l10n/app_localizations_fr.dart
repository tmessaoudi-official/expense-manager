// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'Expense Manager';

  @override
  String get tabHome => 'Accueil';

  @override
  String get tabTransactions => 'Opérations';

  @override
  String get tabPlan => 'Prévoir';

  @override
  String get tabInsights => 'Conseils';

  @override
  String tabPosition(int position, int count) {
    return 'Onglet $position sur $count';
  }

  @override
  String get addButton => 'Ajouter';

  @override
  String get settingsButton => 'Réglages';

  @override
  String get homeEmpty =>
      'Ajoutez un compte pour voir ce que vous pouvez dépenser.';

  @override
  String get homeEmptyAction => 'Ajouter un compte';

  @override
  String get transactionsEmpty => 'Rien d’enregistré pour l’instant.';

  @override
  String get transactionsEmptyAction => 'Ajouter une dépense';

  @override
  String get planEmpty =>
      'Votre loyer, vos abonnements et votre salaire apparaîtront ici avant leur date.';

  @override
  String get insightsEmpty =>
      'Rien à signaler pour l’instant. Les conseils arrivent quand l’application connaît votre mois habituel.';

  @override
  String get insightsEmptyAction => 'Ajouter une dépense';

  @override
  String get addSheetTitle => 'Ajouter';

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get settingsLanguage => 'Langue';

  @override
  String get languageSystem => 'Langue du téléphone';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageEnglish => 'English';

  @override
  String get opening => 'Ouverture de vos données';

  @override
  String get tryAgain => 'Réessayer';

  @override
  String get recoveryTitle => 'Vos données ne s’ouvrent pas';

  @override
  String get recoveryKeyAbsent =>
      'Le téléphone n’a plus la clé qui protège vos données. Elles sont toujours là, mais illisibles sans elle.';

  @override
  String get recoveryKeyUnreadable =>
      'Le téléphone n’arrive pas à lire la clé qui protège vos données. Redémarrer le téléphone suffit parfois.';

  @override
  String get recoveryDoesNotOpen =>
      'Le fichier de vos données est abîmé, ou protégé par une autre clé.';

  @override
  String get recoveryHalfRestored =>
      'Une restauration s’est arrêtée en route. Ses fichiers ont été gardés.';

  @override
  String get recoveryKeyNotKept =>
      'Le téléphone n’a pas gardé la clé qui doit protéger vos données. Rien n’a encore été enregistré.';

  @override
  String get recoveryFailed =>
      'L’ouverture a échoué. Vos données n’ont pas été modifiées.';

  @override
  String get recoveryKept =>
      'Rien n’est effacé tant que vous ne le demandez pas.';

  @override
  String get startOver => 'Repartir de zéro';

  @override
  String get startOverTitle => 'Effacer toutes vos données ?';

  @override
  String startOverBody(String word) {
    return 'Comptes, opérations et réglages seront effacés de ce téléphone. C’est définitif. Pour confirmer, écrivez $word.';
  }

  @override
  String get startOverWord => 'EFFACER';

  @override
  String get startOverField => 'Mot de confirmation';

  @override
  String get startOverConfirm => 'Effacer';

  @override
  String get cancel => 'Annuler';

  @override
  String get newerTitle => 'Mettez l’application à jour';

  @override
  String get newerBody =>
      'Vos données ont été enregistrées par une version plus récente. Elles s’ouvriront après la mise à jour.';

  @override
  String get lockedTitle => 'Déverrouillez le téléphone';

  @override
  String get lockedBody =>
      'Vos données s’ouvrent une fois le téléphone déverrouillé.';

  @override
  String get accountsTitle => 'Comptes';

  @override
  String get accountNew => 'Nouveau compte';

  @override
  String get accountEdit => 'Modifier le compte';

  @override
  String get accountName => 'Nom';

  @override
  String get accountNameHint => 'Par exemple, le nom de la banque';

  @override
  String get accountType => 'Type';

  @override
  String get typeCash => 'Espèces';

  @override
  String get typeCurrent => 'Courant';

  @override
  String get typeSavings => 'Épargne';

  @override
  String get typeCard => 'Carte';

  @override
  String get typeWallet => 'En ligne';

  @override
  String get typeLoan => 'Prêt';

  @override
  String get accountCurrency => 'Devise';

  @override
  String accountCurrencyFixed(String currency) {
    return '$currency. Elle ne change plus : le compte a déjà des opérations.';
  }

  @override
  String get accountOpening => 'Solde actuel';

  @override
  String get accountOpeningUnknown => 'Non renseigné : compté comme zéro';

  @override
  String get accountOpeningNotSet => 'Solde de départ non renseigné';

  @override
  String get accountOpeningSet => 'Renseigner le solde de départ';

  @override
  String get accountDebt => 'C’est ce que je dois';

  @override
  String get accountOnBudget => 'Compter dans ce que je peux dépenser';

  @override
  String get accountOnBudgetHelp =>
      'À éteindre pour une épargne à laquelle vous ne touchez pas.';

  @override
  String get accountCountry => 'Pays';

  @override
  String get countryFrance => 'France';

  @override
  String get countryTunisia => 'Tunisie';

  @override
  String get countryOther => 'Autre';

  @override
  String get accountConvertible =>
      'Cet argent peut-il être changé en une autre devise ?';

  @override
  String get convertible => 'Oui';

  @override
  String get localOnly => 'Reste en Tunisie';

  @override
  String get blocked => 'Bloqué';

  @override
  String get convertibleUnknown => 'Je ne sais pas';

  @override
  String get accountArchiveHelp =>
      'Un compte archivé disparaît des listes et des totaux. Son historique reste.';

  @override
  String get accountArchivedHelp =>
      'Ce compte est archivé : il ne compte plus dans les totaux.';

  @override
  String get accountArchived => 'Compte archivé';

  @override
  String get accountsArchived => 'Comptes archivés';

  @override
  String get archive => 'Archiver';

  @override
  String get bringBack => 'Remettre dans la liste';

  @override
  String pocketSpendable(String currency) {
    return '$currency : sur vos comptes';
  }

  @override
  String pocketTotal(String amount) {
    return '$amount en tout, épargne et dettes comprises';
  }

  @override
  String get pocketLocalOnly => 'Une partie reste en Tunisie';

  @override
  String get needsAccount =>
      'Ajoutez d’abord un compte : une banque, une carte ou votre argent liquide.';

  @override
  String get entryTitle => 'Opération';

  @override
  String get kindExpense => 'Dépense';

  @override
  String get kindIncome => 'Revenu';

  @override
  String get kindTransfer => 'Virement';

  @override
  String get kindExpenses => 'Dépenses';

  @override
  String get kindIncomes => 'Revenus';

  @override
  String get kindTransfers => 'Virements';

  @override
  String get amount => 'Montant';

  @override
  String get decimalKey => 'Virgule';

  @override
  String get eraseKey => 'Effacer un chiffre';

  @override
  String get today => 'Aujourd’hui';

  @override
  String get yesterday => 'Hier';

  @override
  String fromAccount(String account) {
    return 'De : $account';
  }

  @override
  String toAccount(String account) {
    return 'Vers : $account';
  }

  @override
  String fromTo(String from, String to) {
    return '$from vers $to';
  }

  @override
  String get pickDestination => 'Vers quel compte ?';

  @override
  String get noOtherAccount =>
      'Aucun autre compte dans cette devise. Les virements entre deux devises arrivent bientôt.';

  @override
  String get allCategories => 'Toutes les catégories';

  @override
  String suggested(String category) {
    return '$category, proposée';
  }

  @override
  String get noCategory => 'Sans catégorie';

  @override
  String get pickCategory => 'Choisir une catégorie';

  @override
  String get payee => 'Chez qui ?';

  @override
  String get payeeOfIncome => 'De qui ?';

  @override
  String get moreFields => 'Plus';

  @override
  String get note => 'Note';

  @override
  String get addTag => 'Ajouter une étiquette';

  @override
  String get tagName => 'Étiquette';

  @override
  String removeTag(String tag) {
    return 'Retirer $tag';
  }

  @override
  String get divide => 'Répartir';

  @override
  String partsCount(int count) {
    return '$count catégories';
  }

  @override
  String partAmount(int number) {
    return 'Montant de la part $number';
  }

  @override
  String removePart(int number) {
    return 'Retirer la part $number';
  }

  @override
  String get addPart => 'Ajouter une part';

  @override
  String get shareEqually => 'Parts égales';

  @override
  String get nothingLeft => 'Tout est réparti';

  @override
  String tooMuch(String amount) {
    return '$amount de trop';
  }

  @override
  String gapParts(String amount) {
    return 'Reste $amount à répartir';
  }

  @override
  String get gapAmount => 'Entrez un montant';

  @override
  String get gapAccount => 'Choisissez un compte';

  @override
  String get gapDestination => 'Choisissez le compte qui reçoit';

  @override
  String get save => 'Enregistrer';

  @override
  String get done => 'OK';

  @override
  String get duplicate => 'Dupliquer';

  @override
  String get delete => 'Supprimer';

  @override
  String get undo => 'Annuler';

  @override
  String get draftBack => 'Votre saisie est revenue.';

  @override
  String get draftStartOver => 'Recommencer';

  @override
  String get entrySaved => 'Enregistré';

  @override
  String get entryDeleted => 'Supprimé';

  @override
  String get notSaved =>
      'Rien n’a été enregistré : le téléphone a refusé l’écriture. Réessayez.';

  @override
  String get notRead =>
      'Vos données n’ont pas pu être lues. Fermez l’application puis ouvrez-la à nouveau.';

  @override
  String get search => 'Chercher';

  @override
  String get categoriesTitle => 'Catégories';

  @override
  String get categoriesEmpty =>
      'Les catégories arrivent avec votre premier compte.';

  @override
  String get categoriesArchived => 'Catégories archivées';

  @override
  String get categoryNew => 'Nouvelle catégorie';

  @override
  String get categoryNewGroup => 'Nouveau groupe';

  @override
  String get categoryEdit => 'Modifier la catégorie';

  @override
  String get categoryName => 'Nom';

  @override
  String get categoryKind => 'Pour';

  @override
  String get categoryNature => 'Cette dépense est';

  @override
  String get natureFixed => 'Fixe';

  @override
  String get natureFixedHelp => 'Loyer, abonnements : décidé d’avance.';

  @override
  String get natureEssential => 'Nécessaire';

  @override
  String get natureEssentialHelp =>
      'Courses, santé : le montant bouge, le besoin reste.';

  @override
  String get natureDiscretionary => 'Au choix';

  @override
  String get natureDiscretionaryHelp =>
      'Sorties, loisirs : les seules que l’application discute.';

  @override
  String get categoryPicture => 'Image';

  @override
  String get categoryColour => 'Couleur';

  @override
  String choicePosition(String name, int position, int count) {
    return '$name, $position sur $count';
  }

  @override
  String get categorySystem =>
      'L’application se sert de cette catégorie : elle ne peut pas être archivée.';

  @override
  String get merge => 'Fusionner';

  @override
  String get mergeInto => 'Fusionner avec…';

  @override
  String mergeTitle(String from, String into) {
    return 'Fusionner $from avec $into ?';
  }

  @override
  String categoryMergeBody(String from, String into) {
    return 'Toutes les opérations de $from passent dans $into. C’est définitif.';
  }

  @override
  String payeeMergeBody(String from, String into) {
    return 'Toutes les opérations de $from porteront le nom $into. C’est définitif.';
  }

  @override
  String get payeesTitle => 'Commerces et personnes';

  @override
  String get payeesEmpty =>
      'Les noms que vous écrivez dans vos opérations apparaîtront ici.';

  @override
  String get payeeName => 'Nom';

  @override
  String get payeeUsualCategory => 'Catégorie habituelle';

  @override
  String get payeeNoUsualCategory => 'Celle de la dernière fois';

  @override
  String get payeeForgetCategory => 'Ne plus la proposer';

  @override
  String get payeeAliases => 'Écrit ainsi par la banque';

  @override
  String get accountOpeningBefore => 'Solde de départ';

  @override
  String get leaveTitle => 'Quitter sans enregistrer ?';

  @override
  String get leaveBody => 'Ce que vous avez changé sera perdu.';

  @override
  String get leave => 'Quitter';

  @override
  String get notAccepted =>
      'Rien n’a été enregistré : le compte ou la catégorie n’existe plus. Choisissez-en un autre.';

  @override
  String get categoryArchived => 'Catégorie archivée';

  @override
  String get categoryGroupEmpty => 'Aucune catégorie dans ce groupe.';

  @override
  String get iconHome => 'Maison';

  @override
  String get iconBuilding => 'Immeuble';

  @override
  String get iconEnergy => 'Électricité';

  @override
  String get iconWater => 'Eau';

  @override
  String get iconSofa => 'Fauteuil';

  @override
  String get iconShield => 'Bouclier';

  @override
  String get iconFood => 'Restaurant';

  @override
  String get iconBasket => 'Panier';

  @override
  String get iconBakery => 'Croissant';

  @override
  String get iconCoffee => 'Tasse';

  @override
  String get iconTransport => 'Bus';

  @override
  String get iconCar => 'Voiture';

  @override
  String get iconTaxi => 'Taxi';

  @override
  String get iconParking => 'Parking';

  @override
  String get iconFuel => 'Pompe à essence';

  @override
  String get iconHealth => 'Trousse de soins';

  @override
  String get iconPharmacy => 'Médicament';

  @override
  String get iconPhone => 'Téléphone';

  @override
  String get iconInternet => 'Wi-Fi';

  @override
  String get iconScreen => 'Télévision';

  @override
  String get iconFamily => 'Famille';

  @override
  String get iconChild => 'Enfant';

  @override
  String get iconSchool => 'École';

  @override
  String get iconGift => 'Cadeau';

  @override
  String get iconPerson => 'Personne';

  @override
  String get iconClothes => 'Cintre';

  @override
  String get iconPets => 'Patte d’animal';

  @override
  String get iconLeisure => 'Théâtre';

  @override
  String get iconSport => 'Ballon';

  @override
  String get iconBooks => 'Livre';

  @override
  String get iconTravel => 'Avion';

  @override
  String get iconBank => 'Banque';

  @override
  String get iconSavings => 'Tirelire';

  @override
  String get iconCash => 'Billets';

  @override
  String get iconCard => 'Carte bancaire';

  @override
  String get iconWallet => 'Portefeuille';

  @override
  String get iconLoan => 'Contrat';

  @override
  String get iconTools => 'Clé à molette';

  @override
  String get iconIncome => 'Argent reçu';

  @override
  String get iconTransfer => 'Deux flèches';

  @override
  String get iconOther => 'Formes';

  @override
  String get colourBlue => 'Bleu';

  @override
  String get colourTeal => 'Turquoise';

  @override
  String get colourGreen => 'Vert';

  @override
  String get colourOrange => 'Orange';

  @override
  String get colourRed => 'Rouge';

  @override
  String get colourPink => 'Rose';

  @override
  String get colourPurple => 'Violet';

  @override
  String get colourIndigo => 'Indigo';

  @override
  String get colourBrown => 'Marron';

  @override
  String get colourGrey => 'Gris';
}
