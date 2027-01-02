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
      'Ajoutez votre loyer, un abonnement ou votre salaire pour voir ce qui arrive.';

  @override
  String get insightsEmpty =>
      'Rien à signaler pour l’instant. Les conseils arrivent quand l’application connaît votre mois habituel.';

  @override
  String get insightsNone => 'Rien d’autre à signaler pour l’instant.';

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
      'Le fichier de vos données manque, mais d’autres fichiers à elles sont là.';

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
    return '$currency. Elle ne change plus : le compte a déjà servi.';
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
  String spentIn(String country) {
    return 'Pays : $country';
  }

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
  String pocketTotalBlocked(String amount) {
    return '$amount en tout, épargne, dettes et argent bloqué compris';
  }

  @override
  String get pocketAllLocalOnly => 'Tout reste en Tunisie';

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
  String get allCategories => 'Toutes les catégories';

  @override
  String suggested(String category) {
    return '$category, proposée';
  }

  @override
  String refundTo(String category) {
    return '$category, remboursement';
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
    return '$count parts';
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
  String accountOpeningBefore(String day) {
    return 'Solde de départ, le $day';
  }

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

  @override
  String purchaseCurrency(String currency) {
    return 'Devise payée : $currency';
  }

  @override
  String chargedAmount(String account) {
    return 'Débité de $account';
  }

  @override
  String creditedAmount(String account) {
    return 'Versé sur $account';
  }

  @override
  String get bankAmount => 'Montant exact, lu sur le relevé';

  @override
  String estimatedAt(String rate) {
    return 'Estimé à $rate';
  }

  @override
  String get estimatedHint => 'Touchez pour entrer le montant exact du relevé.';

  @override
  String get notConverted =>
      'Aucun taux connu : l’opération sera comptée quand il arrivera.';

  @override
  String arrivedOn(String account) {
    return 'Arrivé sur $account';
  }

  @override
  String get toFillIn => 'À compléter';

  @override
  String get gapArrived => 'Entrez le montant arrivé';

  @override
  String get gapCharged => 'Entrez le montant débité';

  @override
  String get gapCredited => 'Entrez le montant versé';

  @override
  String rateObtained(String rate) {
    return 'Taux obtenu : $rate';
  }

  @override
  String get useRate => 'Calculer avec un taux';

  @override
  String get rateTitle => 'Taux appliqué';

  @override
  String rateFor(String currency, String quote) {
    return 'Pour 1 $currency, en $quote';
  }

  @override
  String get rateSwap => 'Inverser les devises';

  @override
  String get rateWrong => 'Un nombre, avec ou sans virgule';

  @override
  String costIs(String amount, String percent) {
    return 'Coût : $amount ($percent %)';
  }

  @override
  String costIsAlone(String amount) {
    return 'Coût : $amount';
  }

  @override
  String feesWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count frais sans taux ne sont pas comptés',
      one: 'Des frais sans taux ne sont pas comptés',
    );
    return '$_temp0';
  }

  @override
  String get costNone => 'Au taux de référence : aucun coût';

  @override
  String get costUnknown => 'Coût inconnu : aucun taux de référence';

  @override
  String costWithFees(String amount) {
    return 'Avec les frais : $amount';
  }

  @override
  String get costWithFeesNone => 'Avec les frais : aucun coût';

  @override
  String referenceRate(String rate, String source, String day) {
    return 'Référence : $rate, $source, $day';
  }

  @override
  String rateIs(String source, String day) {
    return '$source, $day';
  }

  @override
  String rateAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours avant',
      one: 'la veille',
    );
    return '$_temp0';
  }

  @override
  String get feeAmount => 'Frais';

  @override
  String get feeAdd => 'Ajouter des frais';

  @override
  String feesAre(String amount) {
    return 'Frais : $amount';
  }

  @override
  String get exchangeMethod => 'Comment avez-vous changé l’argent ?';

  @override
  String exchanged(String sent, String received) {
    return '$sent contre $received';
  }

  @override
  String received(String amount) {
    return 'reçu $amount';
  }

  @override
  String sentAmount(String amount) {
    return 'envoyé $amount';
  }

  @override
  String get estimated => 'estimé';

  @override
  String get unconverted => 'non converti';

  @override
  String holdsEstimates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Contient $count montants estimés',
      one: 'Contient un montant estimé',
    );
    return '$_temp0';
  }

  @override
  String foundPaidBack(String amount) {
    return 'Remboursé sur ces dépenses : $amount';
  }

  @override
  String holdsUnconverted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations sans taux ne sont pas comptées',
      one: 'Une opération sans taux n’est pas comptée',
    );
    return '$_temp0';
  }

  @override
  String combinedSwitch(String currency) {
    return 'Voir aussi le tout en $currency';
  }

  @override
  String combinedAt(String rate) {
    return 'Ensemble, à $rate';
  }

  @override
  String combinedLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count soldes ne sont pas comptés : aucun taux connu',
      one: 'Un solde n’est pas compté : aucun taux connu',
    );
    return '$_temp0';
  }

  @override
  String worth(String amount) {
    return 'soit $amount';
  }

  @override
  String get ratesTitle => 'Devises et taux';

  @override
  String get ratesPurpose =>
      'Ces taux servent à suivre votre propre budget. Votre banque en applique un autre.';

  @override
  String get ratesInUse => 'Taux connus';

  @override
  String get ratesNone =>
      'Un taux s’affichera ici quand vous utiliserez une deuxième devise.';

  @override
  String get rateMissing => 'Aucun taux connu';

  @override
  String get rateAdd => 'Saisir un taux';

  @override
  String get rateAddHelp =>
      'Il ne sert que si aucune source n’en donne un pour ce jour ou avant.';

  @override
  String get rateBase => 'Pour une unité de';

  @override
  String get rateQuote => 'En';

  @override
  String get rateValue => 'Taux';

  @override
  String get rateDay => 'Jour';

  @override
  String get rateDayWaiting =>
      'Celui de la plus ancienne opération qui attend ce taux';

  @override
  String get commonCurrency => 'Devise commune';

  @override
  String get commonCurrencyHelp =>
      'Pour voir le tout ensemble. Vos montants ne changent pas.';

  @override
  String get sourceBct => 'Banque centrale de Tunisie';

  @override
  String get sourceEcb => 'Banque centrale européenne';

  @override
  String get sourceBlend => 'Moyenne indicative de plusieurs sources';

  @override
  String get sourceUser => 'Saisi par vous';

  @override
  String sourceDerived(String source) {
    return '$source, par une autre devise';
  }

  @override
  String get sourceTwo => 'Taux indicatif, calculé à partir de deux autres';

  @override
  String get sourcesTitle => 'D’où viennent les taux';

  @override
  String get sourceBctUse => 'Tout ce qui touche au dinar.';

  @override
  String get sourceEcbUse => 'Les autres devises qu’elle publie.';

  @override
  String get sourceBlendUse => 'Les devises qu’aucune des deux ne publie.';

  @override
  String get conversionsTitle => 'Coût des conversions';

  @override
  String get conversionsEmpty =>
      'Vos virements entre deux devises et vos achats à l’étranger apparaîtront ici, avec ce qu’ils ont coûté.';

  @override
  String get conversionsHelp => 'Comparé au taux de référence du jour.';

  @override
  String get contactsTitle => 'Ce que l’application contacte';

  @override
  String get contactsIntro =>
      'Deux adresses : une pour les taux de change, l’autre pour vos sauvegardes, si vous connectez Google Drive. Vos comptes et vos opérations ne quittent le téléphone que dans une sauvegarde fermée.';

  @override
  String get contactsSends =>
      'Ce qui est envoyé : les codes de vos devises, de celle que vous essayez pour un achat et de l’euro, la source du taux et les jours demandés.';

  @override
  String get contactsWhen =>
      'Quand : si vous utilisez au moins deux devises, parfois plusieurs fois par jour, même quand l’application est fermée, et quand une opération, ou un achat que vous essayez, a besoin d’une devise ou d’un jour que le téléphone n’a pas.';

  @override
  String get contactsWho =>
      'Comme pour toute adresse sur internet, ce service voit l’adresse de votre connexion.';

  @override
  String get clearSearch => 'Effacer la recherche';

  @override
  String get filterButton => 'Filtrer';

  @override
  String removeFilter(String filter) {
    return 'Retirer : $filter';
  }

  @override
  String foundCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString opérations',
      one: 'Une opération',
    );
    return '$_temp0';
  }

  @override
  String foundNone(String filter) {
    return 'Aucune opération pour : $filter';
  }

  @override
  String get filterShow => 'Voir les opérations';

  @override
  String get filterDays => 'Dates';

  @override
  String get periodMonth => 'Ce mois-ci';

  @override
  String get periodLastMonth => 'Le mois dernier';

  @override
  String get periodYear => 'Cette année';

  @override
  String get dayFirst => 'Premier jour';

  @override
  String get dayLast => 'Dernier jour';

  @override
  String daysBetween(String from, String to) {
    return 'Du $from au $to';
  }

  @override
  String daysSince(String day) {
    return 'Depuis le $day';
  }

  @override
  String daysUntil(String day) {
    return 'Jusqu’au $day';
  }

  @override
  String get filterAmountHelp => 'Sans signe, dans n’importe quelle devise.';

  @override
  String get amountLeast => 'Au moins';

  @override
  String get amountMost => 'Au plus';

  @override
  String amountBetween(String least, String most) {
    return 'De $least à $most';
  }

  @override
  String amountFrom(String amount) {
    return '$amount ou plus';
  }

  @override
  String amountUpTo(String amount) {
    return '$amount ou moins';
  }

  @override
  String get filterAmountWrong => 'Un nombre, par exemple 12,50';

  @override
  String get gapFilterAmount => 'Corrigez le montant';

  @override
  String get filterAccount => 'Compte';

  @override
  String get filterCategory => 'Catégorie';

  @override
  String get filterStatus => 'État';

  @override
  String get statusPending => 'Pas encore sur un relevé';

  @override
  String get statusCleared => 'Confirmée';

  @override
  String get statusReconciled => 'Rapprochée';

  @override
  String get reconcileAction => 'Rapprocher d’un relevé';

  @override
  String get reconcileTitle => 'Rapprochement';

  @override
  String get statementDay => 'Date du relevé';

  @override
  String get statementBalance => 'Solde écrit sur le relevé';

  @override
  String get statementNegative => 'Ce solde est négatif';

  @override
  String get statementAgrees => 'Tout correspond.';

  @override
  String statementLess(String amount) {
    return 'Le relevé a $amount de moins que l’application.';
  }

  @override
  String statementMore(String amount) {
    return 'Le relevé a $amount de plus que l’application.';
  }

  @override
  String get statementLines => 'À vérifier sur le relevé';

  @override
  String get statementLinesHelp =>
      'Décochez ce que le relevé ne montre pas encore.';

  @override
  String get statementClues => 'Ce qui peut l’expliquer';

  @override
  String get clueTwice => 'saisie deux fois ?';

  @override
  String get clueOtherSide => 'dans le mauvais sens ?';

  @override
  String get clueDayAfter => 'datée après le relevé';

  @override
  String get clueNotYet => 'pas encore sur le relevé ?';

  @override
  String get isOnStatement => 'Sur le relevé';

  @override
  String get gapStatement => 'Entrez le solde du relevé';

  @override
  String gapDifference(String amount) {
    return 'Il reste un écart de $amount';
  }

  @override
  String reconcileConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Confirmer $count opérations',
      one: 'Confirmer une opération',
      zero: 'Enregistrer ce relevé',
    );
    return '$_temp0';
  }

  @override
  String openingToAgree(String amount) {
    return 'Mettre le solde de départ à $amount';
  }

  @override
  String get countAction => 'Compter';

  @override
  String get countTitle => 'Comptage';

  @override
  String get countExpected => 'D’après l’application';

  @override
  String get countFound => 'Ce que vous avez';

  @override
  String get countAgrees => 'Le compte est bon.';

  @override
  String countLess(String amount) {
    return 'Il manque $amount.';
  }

  @override
  String countMore(String amount) {
    return 'Il y a $amount de trop.';
  }

  @override
  String countGoesTo(String category) {
    return 'L’écart ira dans la catégorie « $category ».';
  }

  @override
  String get countGap => 'Entrez ce que vous avez';

  @override
  String get countSave => 'Enregistrer ce comptage';

  @override
  String get countSaveGap => 'Enregistrer cet écart';

  @override
  String countHeldAsk(String account, String day) {
    return '$account : le comptage du $day en tenait-il déjà compte ?';
  }

  @override
  String countHeldBody(String gap, String left) {
    return 'Ce comptage a laissé un écart de $gap. Si l’argent avait déjà bougé ce jour-là, cet écart devient $left.';
  }

  @override
  String get countHeldYes => 'Oui, déjà compté';

  @override
  String get countHeldNo => 'Non';

  @override
  String get balanceMoved =>
      'Le solde vient de changer. Vérifiez l’écart avant de recommencer.';

  @override
  String accountCounted(String day, String amount) {
    return 'Compté le $day : $amount';
  }

  @override
  String accountCountedOn(String day) {
    return 'compté le $day';
  }

  @override
  String accountStatement(String day, String amount) {
    return 'Relevé du $day : $amount';
  }

  @override
  String get accountStatementBroken =>
      'Quelque chose a changé depuis, et ne correspond plus à ce relevé.';

  @override
  String accountReconciledOn(String day) {
    return 'relevé du $day';
  }

  @override
  String accountReconciledNoMore(String day) {
    return 'ne correspond plus au relevé du $day';
  }

  @override
  String get reconciledNotice => 'Confirmée par un relevé';

  @override
  String get expectBack => 'On doit me rembourser';

  @override
  String get awaited => 'En attente de remboursement';

  @override
  String repays(String purchase) {
    return 'Rembourse : $purchase';
  }

  @override
  String get repaid => 'Remboursé';

  @override
  String get notRepaid => 'Pas encore remboursé';

  @override
  String get repaymentChoose => 'Choisir l’argent reçu';

  @override
  String get nothingCameIn => 'Rien n’est arrivé depuis cet achat';

  @override
  String get repaymentPick => 'Quel argent vous a remboursé ?';

  @override
  String notItsRepayment(String name, String amount) {
    return 'Ce n’est pas son remboursement : $name, $amount';
  }

  @override
  String get repaidInPart => 'Remboursé en partie';

  @override
  String get repaymentAdd => 'Ajouter un remboursement';

  @override
  String get cameBackSoFar => 'Déjà reçu';

  @override
  String countsFor(String amount) {
    return 'compte pour $amount';
  }

  @override
  String get countsNotYet => 'ce revenu ne compte pas encore, faute de taux';

  @override
  String missingBack(String amount) {
    return 'Il manque $amount';
  }

  @override
  String missingKept(String amount) {
    return '$amount à votre charge';
  }

  @override
  String missingAfter(String amount) {
    return 'il manquera $amount';
  }

  @override
  String get missingUnknown =>
      'on ne sait pas encore ce qui manquera, faute de taux';

  @override
  String get anotherCountsNotYet =>
      'un autre remboursement ne compte pas encore, faute de taux';

  @override
  String repaidBefore(String amount) {
    return 'déjà remboursé : $amount';
  }

  @override
  String repaymentWorth(String amount) {
    return 'environ $amount';
  }

  @override
  String get repaymentUnknown => 'sans taux connu, ne compte pas encore';

  @override
  String repaidMore(String amount) {
    return '$amount de plus que l’achat';
  }

  @override
  String get reconciledAsk => 'Changer ce que le relevé confirme ?';

  @override
  String get reconciledAskBody =>
      'Un relevé confirme cette opération. Après ce changement, le compte peut ne plus lui correspondre.';

  @override
  String get reconciledChange => 'Changer';

  @override
  String get toConfirm => 'À confirmer';

  @override
  String toConfirmCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count catégories à confirmer',
      one: 'Une catégorie à confirmer',
    );
    return '$_temp0';
  }

  @override
  String pairsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count virements possibles à confirmer',
      one: 'Un virement possible à confirmer',
    );
    return '$_temp0';
  }

  @override
  String get pairsTitle => 'Un seul virement ?';

  @override
  String get pairsHint =>
      'Le même montant est parti d’un compte et arrivé sur un autre. Un virement ne compte ni dans les dépenses, ni dans les revenus.';

  @override
  String get pairJoin => 'C’est un virement';

  @override
  String pairJoinOf(String amount, String from, String to) {
    return 'C’est un virement : $amount, de $from vers $to';
  }

  @override
  String get pairDecline => 'Deux opérations';

  @override
  String pairDeclineOf(String amount, String from, String to) {
    return 'Deux opérations séparées : $amount, $from et $to';
  }

  @override
  String get pairJoined => 'Un seul virement maintenant';

  @override
  String get pairDeclined => 'Deux opérations séparées, comme avant';

  @override
  String get guessesTitle => 'Catégories';

  @override
  String get transferPart => 'Ce sont deux opérations séparées';

  @override
  String get transferParted => 'Deux opérations séparées maintenant';

  @override
  String get allConfirmed => 'Tout est confirmé.';

  @override
  String get guessConfirm => 'Confirmer';

  @override
  String get guessChange => 'Changer';

  @override
  String guessConfirmOf(String category, String name) {
    return 'Confirmer $category pour $name';
  }

  @override
  String guessChangeOf(String name) {
    return 'Changer la catégorie de $name';
  }

  @override
  String guessConfirmed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count catégories confirmées',
      one: 'Catégorie confirmée',
    );
    return '$_temp0';
  }

  @override
  String guessChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count catégories changées',
      one: 'Catégorie changée',
    );
    return '$_temp0';
  }

  @override
  String get guessAskBody =>
      'Un relevé confirme au moins une de ces opérations. Seule la catégorie change, pas les montants.';

  @override
  String get noLabel => 'Sans libellé';

  @override
  String autoCategory(String category) {
    return '$category (auto)';
  }

  @override
  String get whyUser => 'Catégorie choisie par vous';

  @override
  String get whyUsual => 'Catégorie habituelle à cet endroit';

  @override
  String get whyLearned => 'D’après vos opérations au même endroit';

  @override
  String whyWords(String words) {
    return 'D’après « $words » dans vos opérations';
  }

  @override
  String whyStarter(String words) {
    return 'D’après « $words » dans la liste de l’application';
  }

  @override
  String get whyImported => 'Catégorie du fichier importé';

  @override
  String alwaysAsk(String category, String name) {
    return 'Toujours « $category » pour $name ?';
  }

  @override
  String get alwaysAskBody =>
      'Les prochaines opérations auront cette catégorie, et les anciennes qui n’en ont pas aussi.';

  @override
  String get alwaysYes => 'Toujours';

  @override
  String get alwaysNo => 'Non';

  @override
  String alwaysSet(String category) {
    return 'Toujours $category désormais';
  }

  @override
  String keptProposals(int kept, int all) {
    return 'Catégories proposées et gardées, parmi les dernières : $kept sur $all';
  }

  @override
  String get forgetTitle => 'Oublier ce que l’application a appris';

  @override
  String get forgetNote =>
      'Les catégories proposées repartent de zéro. Vos opérations ne changent pas, ni la catégorie habituelle d’un commerce.';

  @override
  String get forgetDone => 'L’application repart de zéro';

  @override
  String get healthTitle => 'État des données';

  @override
  String get healthFine => 'Vos comptes et vos opérations sont cohérents.';

  @override
  String get healthDaily =>
      'L’application le vérifie une fois par jour, et chaque fois que vous ouvrez cette page.';

  @override
  String healthFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anomalies dans vos données',
      one: 'Une anomalie dans vos données',
    );
    return '$_temp0';
  }

  @override
  String get healthNoRepair =>
      'L’application ne corrige rien toute seule. Ouvrez l’opération pour la vérifier.';

  @override
  String get healthParts => 'La répartition ne donne pas le total';

  @override
  String get healthCurrency => 'La devise n’est pas celle du compte';

  @override
  String get healthTransfer => 'Un virement n’a pas ses deux côtés';

  @override
  String get healthRate => 'Un montant est converti sans taux';

  @override
  String get healthCountable => 'Une devise ne peut pas être comptée';

  @override
  String healthMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Et $count autres',
      one: 'Et une autre',
    );
    return '$_temp0';
  }

  @override
  String get monthTitle => 'Résultat du mois';

  @override
  String get monthEach => 'Résultat de chaque mois';

  @override
  String get monthPrevious => 'Mois précédent';

  @override
  String get monthNext => 'Mois suivant';

  @override
  String monthSoFar(String month) {
    return '$month, jusqu’ici';
  }

  @override
  String get monthSoFarLabel => 'Entrées moins sorties, jusqu’ici';

  @override
  String monthSaved(String amount) {
    return 'Économisé : $amount';
  }

  @override
  String get monthEven => 'À peu près à l’équilibre';

  @override
  String monthMoreOut(String amount) {
    return 'Il est sorti $amount de plus qu’il n’est entré';
  }

  @override
  String get monthNothingIn => 'Rien n’est entré';

  @override
  String get moneyIn => 'Entrées';

  @override
  String get moneyOut => 'Sorties';

  @override
  String get monthDifference => 'Différence';

  @override
  String get monthOccasional => 'Dont dépenses occasionnelles';

  @override
  String monthWentTo(String currency) {
    return 'Parti vers vos comptes en $currency';
  }

  @override
  String monthCameFrom(String currency) {
    return 'Venu de vos comptes en $currency';
  }

  @override
  String get monthWithout => 'Sans l’occasionnel';

  @override
  String monthLeftOut(String amount) {
    return 'Dépenses occasionnelles laissées de côté : $amount';
  }

  @override
  String monthPaidBack(String amount) {
    return 'Remboursé, et déjà déduit des sorties : $amount';
  }

  @override
  String get monthBeyond =>
      'Un remboursement n’y compte que pour ce qui dépasse l’achat.';

  @override
  String monthEmpty(String month) {
    return 'Rien n’est noté en $month';
  }

  @override
  String monthOnlyMoves(String month) {
    return 'En $month, il n’y a que des virements entre vos comptes, ou des remboursements. Ils ne sont ni une entrée ni une sortie.';
  }

  @override
  String get monthByMonth => 'Mois par mois';

  @override
  String get monthNothing => 'Rien';

  @override
  String monthSpoken(
    String month,
    String moneyIn,
    String moneyOut,
    String difference,
  ) {
    return '$month : entrées $moneyIn, sorties $moneyOut, différence $difference';
  }

  @override
  String get monthNoEntry => 'Plus aucune opération ici';

  @override
  String get occasional => 'occasionnel';

  @override
  String get occasionalExpense => 'Dépense occasionnelle';

  @override
  String get settingsOccasional => 'Dépenses occasionnelles';

  @override
  String get settingsOccasionalOut => 'Les laisser hors du résultat du mois';

  @override
  String get settingsOccasionalNote =>
      'L’écran dit alors combien est laissé de côté. Celui d’un mois ou du budget peut les remettre.';

  @override
  String monthEmptySoFar(String month) {
    return 'Rien pour l’instant en $month';
  }

  @override
  String get monthWithoutRate => 'Opérations sans taux';

  @override
  String get budgetTitle => 'Budgets';

  @override
  String budgetsOver(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count limites sont dépassées',
      one: 'Une limite est dépassée',
    );
    return '$_temp0';
  }

  @override
  String budgetsShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'À ce rythme, $count limites seront épuisées trop tôt',
      one: 'À ce rythme, une limite sera épuisée trop tôt',
    );
    return '$_temp0';
  }

  @override
  String get budgetStart => 'Fixez une limite à une catégorie, pour commencer.';

  @override
  String get budgetCostliest =>
      'Ce qui a le plus coûté ces trois derniers mois';

  @override
  String get budgetAdd => 'Ajouter une limite';

  @override
  String get budgetNone => 'Aucune limite ne court sur cette période.';

  @override
  String get budgetPrevious => 'Période précédente';

  @override
  String get budgetNext => 'Période suivante';

  @override
  String budgetSpan(String first, String last) {
    return 'Du $first au $last';
  }

  @override
  String budgetSpanInside(String first, String last) {
    return 'du $first au $last';
  }

  @override
  String limitWillLeave(String name, String period, String amount) {
    return '$name, $period : il restera $amount';
  }

  @override
  String limitWillExceed(String name, String period, String amount) {
    return '$name, $period : $amount au-dessus de la limite';
  }

  @override
  String limitsOver(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres limites sont dépassées',
      one: 'Une autre limite est dépassée',
    );
    return '$_temp0';
  }

  @override
  String get homeLimits => 'Limites à surveiller';

  @override
  String limitIsOver(String amount) {
    return '$amount au-dessus de la limite';
  }

  @override
  String get budgetSee => 'Voir le budget';

  @override
  String budgetsOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Voir $count autres limites',
      one: 'Voir une autre limite',
    );
    return '$_temp0';
  }

  @override
  String budgetTotalOver(String amount) {
    return '$amount au-dessus des limites';
  }

  @override
  String budgetTotalLeft(String amount) {
    return 'Reste $amount dans les autres';
  }

  @override
  String get budgetPastNone =>
      'Aucune limite de période sur les six dernières périodes.';

  @override
  String get budgetAllKept => 'Toutes les limites tenues';

  @override
  String get budgetPast => 'Les périodes d’avant';

  @override
  String budgetLeft(String amount) {
    return 'Reste $amount';
  }

  @override
  String budgetExceeded(String amount) {
    return '$amount de trop';
  }

  @override
  String budgetSpent(String spent, String limit) {
    return 'Dépensé $spent, limite $limit';
  }

  @override
  String budgetCarried(String amount) {
    return 'Reporté d’avant : $amount';
  }

  @override
  String get budgetOnTrack => 'Dans le rythme';

  @override
  String budgetRunsOut(String span, String day) {
    String _temp0 = intl.Intl.selectLogic(span, {
      'month': 'Au rythme de ce mois, épuisée le $day',
      'week': 'Au rythme de cette semaine, épuisée le $day',
      'year': 'Au rythme de cette année, épuisée le $day',
      'other': 'Au rythme de cette période, épuisée le $day',
    });
    return '$_temp0';
  }

  @override
  String get budgetOver => 'Limite dépassée';

  @override
  String get budgetKept => 'Limite tenue';

  @override
  String budgetYear(String year) {
    return 'Limites de l’année $year';
  }

  @override
  String get budgetLater => 'Plus tard';

  @override
  String budgetFrom(String day, String amount) {
    return 'À partir du $day : $amount';
  }

  @override
  String budgetUntil(String day) {
    return 'S’arrête avant le $day';
  }

  @override
  String get budgetEstimated =>
      'Contient un montant estimé : un taux peut encore le changer';

  @override
  String get budgetCounts =>
      'Seule la part de cette catégorie compte, remboursements déduits.';

  @override
  String get budgetNoEntry => 'Aucune dépense ne compte ici pour l’instant';

  @override
  String get budgetPeriods => 'Périodes';

  @override
  String budgetMonthly(int day) {
    String _temp0 = intl.Intl.pluralLogic(
      day,
      locale: localeName,
      other: 'Chaque mois, à partir du $day',
      one: 'Chaque mois, à partir du 1er',
    );
    return '$_temp0';
  }

  @override
  String budgetWeekly(String weekday) {
    return 'Chaque semaine, à partir du $weekday';
  }

  @override
  String get budgetPayday => 'De paie en paie';

  @override
  String get paydayHelp =>
      'Une période commence chaque jour où ce revenu est attendu.';

  @override
  String get paydayHelpRare =>
      'Ce revenu ne revient pas chaque mois : une période commence tous les mois, au même jour que lui.';

  @override
  String get paydayNone =>
      'Les périodes suivent les dates d’un revenu régulier, et aucun n’est noté.';

  @override
  String get paydayAdd => 'Ajouter un revenu';

  @override
  String get paydayGap => 'Indiquer un revenu';

  @override
  String get paydayGone => 'Supprimé : ses dates continuent';

  @override
  String get everyPeriod => 'Chaque période';

  @override
  String get seriesBudget => 'Les périodes du budget suivent ce revenu.';

  @override
  String get seriesBudgetLength =>
      'Les périodes du budget suivent ce revenu et changent de durée. Les limites gardent leurs montants : corrigez-les ensuite si besoin.';

  @override
  String budgetPeriodsNext(String day, String cycle) {
    return 'Dès le $day : $cycle';
  }

  @override
  String cyclePlanned(String day) {
    return 'Prévu dès le $day';
  }

  @override
  String get cycleKeep => 'Garder les périodes actuelles';

  @override
  String get cycleTakenBack => 'Le changement prévu n’aura pas lieu.';

  @override
  String cycleBegins(String day) {
    return 'Commence le $day';
  }

  @override
  String get cycleBefore =>
      'Les périodes d’avant gardent leurs limites ; la dernière finit la veille.';

  @override
  String get cycleAmounts => 'Les montants proposés';

  @override
  String get cycleAmountsHelp =>
      'Calculés en proportion. Touchez un montant pour le corriger.';

  @override
  String get cycleSameAmounts => 'Chaque limite garde son montant.';

  @override
  String cycleInstead(String amount, String before) {
    return '$amount au lieu de $before';
  }

  @override
  String limitInProportion(String day, String amount) {
    return 'En proportion dès le $day : $amount';
  }

  @override
  String get everyMonth => 'Chaque mois';

  @override
  String get everyWeek => 'Chaque semaine';

  @override
  String get wholeYear => 'L’année';

  @override
  String get budgetStartDay => 'Premier jour';

  @override
  String get limitNew => 'Nouvelle limite';

  @override
  String get limitEdit => 'Modifier la limite';

  @override
  String get limitCategory => 'Catégorie';

  @override
  String get limitCategoryNone => 'Choisir une catégorie';

  @override
  String get limitAmount => 'Montant';

  @override
  String get limitAmountNone => 'Indiquer un montant';

  @override
  String get limitFor => 'Une limite pour';

  @override
  String get limitFrom => 'À partir de';

  @override
  String get limitCarry => 'À la fin de la période';

  @override
  String get carryNone => 'La suivante repart de zéro';

  @override
  String get carrySurplus => 'Ce qui reste s’ajoute à la suivante';

  @override
  String get carryBoth => 'Ce qui reste s’ajoute, ce qui dépasse se déduit';

  @override
  String get limitCarryNext =>
      'Un changement ici compte à partir de la période suivante.';

  @override
  String get limitCounts => 'Ce qui compte';

  @override
  String countsAccounts(String currency) {
    return 'Ce qui sort de vos comptes en $currency';
  }

  @override
  String countsPrices(String currency) {
    return 'Les prix en $currency, quel que soit le compte';
  }

  @override
  String get limitStop => 'Retirer cette limite';

  @override
  String get limitStopHelp => 'Les périodes d’avant gardent la leur.';

  @override
  String get limitStopped => 'Limite retirée';

  @override
  String get settingsBudgetsOut => 'Les laisser hors des budgets';

  @override
  String get planningOwn => 'votre taux';

  @override
  String planningAverage(String source) {
    return 'moyenne de la période, $source';
  }

  @override
  String get planningChoose => 'Choisir un taux';

  @override
  String get planningBack => 'Revenir à la moyenne';

  @override
  String planningNone(String currency) {
    return 'Aucun taux connu : les limites en $currency ne sont pas comptées.';
  }

  @override
  String get planningNote => 'Chaque limite se compte toujours dans sa devise.';

  @override
  String budgetTogether(String currency) {
    return 'Limites de la période en $currency';
  }

  @override
  String budgetLeftOutBefore(String amount) {
    return 'Report calculé sans $amount de dépenses occasionnelles';
  }

  @override
  String get planningOnlyOne =>
      'Une seule devise peut avoir votre taux : en choisir un autre le remplace.';

  @override
  String get limitReplaces => 'Remplace aussi ce qui était prévu ensuite.';

  @override
  String get limitLater => 'Un autre choix est prévu plus tard.';

  @override
  String limitFirst(String cycle) {
    return '$cycle. Les périodes se changent sur la page Budgets.';
  }

  @override
  String get mergeLimitsBody =>
      'Les deux ont une limite. Laquelle garder ? Dans les périodes déjà finies, les deux s’additionnent.';

  @override
  String mergeLimitPeriod(String currency) {
    return '$currency, à chaque période';
  }

  @override
  String mergeLimitYear(String currency, String year) {
    return '$currency, pour l’année $year';
  }

  @override
  String mergeLimitLater(String currency, String day) {
    return '$currency, à chaque période à partir du $day';
  }

  @override
  String get mergeLimitSum => 'Les deux ensemble';

  @override
  String mergeLimitStays(String into) {
    return 'Celle de $into';
  }

  @override
  String get mergeLimitOther => 'Un autre montant';

  @override
  String mergeLimitRules(String into) {
    return 'Ce qui est compté et ce qui est reporté : comme $into.';
  }

  @override
  String categoryMergeInside(String from, String into) {
    return 'La limite de $from s’arrête. $into garde ce qu’elle avait : sa limite, ou aucune.';
  }

  @override
  String categoryMergeLimits(String from, String into) {
    return 'Là où seule $from a une limite, $into la reprend.';
  }

  @override
  String get firstOfMonth => '1er';

  @override
  String get backupTitle => 'Sauvegarde';

  @override
  String get backupNever => 'Pas encore de sauvegarde';

  @override
  String backupLast(String when) {
    return 'Dernière sauvegarde : $when';
  }

  @override
  String backupSize(String size) {
    return 'Taille du fichier : $size';
  }

  @override
  String dayAndTime(String day, String time) {
    return '$day à $time';
  }

  @override
  String kilobytes(int count) {
    return '$count Ko';
  }

  @override
  String megabytes(String size) {
    return '$size Mo';
  }

  @override
  String get backupDue =>
      'Votre dernière sauvegarde n’est plus toute jeune, et vous avez écrit depuis.';

  @override
  String get backupNone =>
      'Vos données n’existent que sur ce téléphone. Sauvegardez-les.';

  @override
  String backupUnfinished(String when) {
    return 'La sauvegarde commencée le $when n’est pas allée au bout. Si vous aviez choisi un endroit, son fichier est peut-être vide.';
  }

  @override
  String get backupWhat =>
      'Toutes vos données dans un seul fichier, fermé par une phrase secrète que vous choisissez. Il s’ouvre aussi sur un autre téléphone, avec cette application.';

  @override
  String get backupNow => 'Sauvegarder maintenant';

  @override
  String get backupBlocked =>
      'Pas de sauvegarde pour le moment : une anomalie dans vos données partirait avec elle. Corrigez-la d’abord.';

  @override
  String get backupRemind => 'Me le rappeler après';

  @override
  String get remindWeek => '1 semaine';

  @override
  String get remindMonth => '1 mois';

  @override
  String get remindQuarter => '3 mois';

  @override
  String get remindNever => 'Jamais';

  @override
  String get passphrase => 'Phrase secrète';

  @override
  String get passphraseAgain => 'La même, encore une fois';

  @override
  String get passphraseHelp =>
      'Quelques mots que vous retiendrez, 12 caractères au moins. Personne ne peut les retrouver à votre place : gardez-les ailleurs que sur ce téléphone.';

  @override
  String passphraseMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Encore $count caractères',
      one: 'Encore 1 caractère',
    );
    return '$_temp0';
  }

  @override
  String get passphraseWeak => 'Facile à deviner';

  @override
  String get passphraseGood => 'Assez difficile à deviner';

  @override
  String get passphraseStrong => 'Très difficile à deviner';

  @override
  String get passphraseSpace => 'Elle finit par un espace. Il en fait partie.';

  @override
  String get passphraseSpaceOff => 'Enlever l’espace';

  @override
  String get passphraseShow => 'Montrer la phrase';

  @override
  String get passphraseHide => 'Cacher la phrase';

  @override
  String get passphraseTooShort => 'Il manque des caractères';

  @override
  String get passphraseDiffers => 'Les deux phrases sont différentes';

  @override
  String get backupWhere => 'Choisir où l’enregistrer';

  @override
  String get backupWorking => 'Préparation de la sauvegarde…';

  @override
  String get backupSaved => 'Sauvegarde enregistrée';

  @override
  String get backupNotSaved =>
      'La sauvegarde n’a pas été enregistrée. Si vous remplaciez un fichier, il est peut-être abîmé : refaites une sauvegarde avant de compter dessus.';

  @override
  String get restoreTitle => 'Restaurer une sauvegarde';

  @override
  String get haveBackup => 'J’ai une sauvegarde';

  @override
  String get restorePassphrase => 'Phrase secrète de cette sauvegarde';

  @override
  String get restoreOpen => 'Ouvrir la sauvegarde';

  @override
  String get restoreOpening => 'Ouverture de la sauvegarde…';

  @override
  String restoreFound(String when, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sauvegarde du $when : $count opérations.',
      one: 'Sauvegarde du $when : 1 opération.',
      zero: 'Sauvegarde du $when : aucune opération.',
    );
    return '$_temp0';
  }

  @override
  String restoreFoundUndated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cette sauvegarde ne dit pas sa date. Elle a $count opérations.',
      one: 'Cette sauvegarde ne dit pas sa date. Elle a 1 opération.',
      zero: 'Cette sauvegarde ne dit pas sa date. Elle n’a aucune opération.',
    );
    return '$_temp0';
  }

  @override
  String restoreReplaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'La sauvegarde remplacera tout ce qui est sur ce téléphone ($count opérations). Ce qu’elle ne contient pas sera perdu.',
      one: 'La sauvegarde remplacera tout ce qui est sur ce téléphone (1 opération). Ce qu’elle ne contient pas sera perdu.',
      zero: 'La sauvegarde remplacera tout ce qui est sur ce téléphone. Ce qu’elle ne contient pas sera perdu.',
    );
    return '$_temp0';
  }

  @override
  String get restoreErases =>
      'Ce qui est sur ce téléphone ne s’ouvre pas. La sauvegarde prendra sa place, et le reste sera effacé.';

  @override
  String get restoreAsk => 'Remplacer vos données ?';

  @override
  String get restoreReplace => 'Restaurer';

  @override
  String get restoreDo => 'Restaurer cette sauvegarde';

  @override
  String get restoreWorking => 'Restauration en cours…';

  @override
  String restored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Votre sauvegarde est revenue, avec $count opérations.',
      one: 'Votre sauvegarde est revenue, avec 1 opération.',
      zero: 'Votre sauvegarde est revenue. Elle n’avait aucune opération.',
    );
    return '$_temp0';
  }

  @override
  String get restoredNot =>
      'La sauvegarde n’est pas revenue, et ce téléphone est vide. Restaurez-la à nouveau : votre fichier n’a pas changé.';

  @override
  String get backupIsNone =>
      'Ce fichier n’est pas une sauvegarde de cette application.';

  @override
  String get backupIsNewer =>
      'Cette sauvegarde vient d’une version plus récente. Mettez l’application à jour, puis réessayez.';

  @override
  String get backupStaysClosed =>
      'Cette phrase n’ouvre pas la sauvegarde. Vérifiez chaque lettre, les majuscules et les espaces.';

  @override
  String get backupIsDamaged =>
      'Cette sauvegarde est abîmée : elle ne peut pas être restaurée. Rien n’a changé sur ce téléphone.';

  @override
  String get backupNotRead =>
      'Ce fichier n’a pas pu être lu. Copiez-le sur ce téléphone, puis réessayez.';

  @override
  String get backupTooLarge =>
      'Ce fichier est trop gros pour être une sauvegarde de cette application.';

  @override
  String get restoreBusy =>
      'Une autre tâche utilise vos données. Rien n’a changé : réessayez dans un instant.';

  @override
  String get restoreNoSpace =>
      'Il n’y a pas assez de place sur ce téléphone. Rien n’a changé : libérez-en, puis réessayez.';

  @override
  String get restoreFailed =>
      'La restauration n’a pas abouti. Rien n’a changé sur ce téléphone.';

  @override
  String healthRestore(String when) {
    return 'Si corriger ne suffit pas, vous pouvez restaurer une sauvegarde. La dernière est du $when : ce que vous avez écrit depuis serait perdu.';
  }

  @override
  String backupReady(String size) {
    return 'Votre sauvegarde est prête : $size.';
  }

  @override
  String get backupReadyNext =>
      'Choisissez où la garder. Ailleurs que sur ce téléphone, elle reste même si vous le perdez.';

  @override
  String get backupPrepare => 'Préparer la sauvegarde';

  @override
  String get backupKeeping => 'Enregistrement…';

  @override
  String get backupNotMade =>
      'La sauvegarde n’a pas pu être préparée. Rien n’a été enregistré.';

  @override
  String get recoveryErased =>
      'Les données de ce téléphone ont été effacées, mais la sauvegarde n’est pas encore revenue. Réessayez, puis restaurez-la : votre fichier n’a pas changé.';

  @override
  String get recoveryStartedOver =>
      'Vos anciennes données ont été effacées, comme demandé. Les nouvelles ne s’ouvrent pas encore. Réessayez.';

  @override
  String get recoveryRestored =>
      'Votre sauvegarde a remplacé les données de ce téléphone, mais elles ne s’ouvrent pas encore. Réessayez.';

  @override
  String get driveTitle => 'Google Drive';

  @override
  String get driveWhat =>
      'Une sauvegarde part toute seule vers votre Google Drive quand quelque chose a changé. Votre phrase secrète la ferme avant qu’elle quitte le téléphone : Google ne peut pas la lire. L’application ne voit là-bas que ses propres fichiers.';

  @override
  String get driveConnect => 'Connecter Google Drive';

  @override
  String get driveConnecting => 'Connexion à Google…';

  @override
  String driveAccount(String address) {
    return 'Compte : $address';
  }

  @override
  String get driveNoPassphrase =>
      'Il manque une phrase secrète : rien ne part sans elle.';

  @override
  String get driveChoosePassphrase => 'Choisir une phrase secrète';

  @override
  String get driveOffHere =>
      'Les sauvegardes automatiques sont coupées pour les données de ce téléphone. Choisissez à quelle fréquence elles partent.';

  @override
  String get driveOffShort =>
      'Les sauvegardes automatiques vers Google Drive sont coupées pour ces données.';

  @override
  String get driveNeverSent => 'Rien n’a encore été envoyé';

  @override
  String driveLastSent(String when) {
    return 'Dernier envoi : $when';
  }

  @override
  String get driveHowOften => 'Une sauvegarde part';

  @override
  String get driveDaily => 'Chaque jour';

  @override
  String get driveWeekly => 'Chaque semaine';

  @override
  String get driveMonthly => 'Chaque mois';

  @override
  String get driveNever => 'Jamais';

  @override
  String driveOnlyChanges(int count) {
    return 'Seulement si quelque chose a changé. Google Drive garde les $count dernières de ce téléphone : les plus anciennes vont à sa corbeille.';
  }

  @override
  String get driveSendNow => 'Envoyer maintenant';

  @override
  String get driveSending => 'Envoi vers Google Drive…';

  @override
  String get driveSent => 'La sauvegarde est sur votre Google Drive.';

  @override
  String get driveEmpty =>
      'Il n’y a encore rien à sauvegarder. La première partira dès qu’il y aura quelque chose.';

  @override
  String get driveBusy => 'Un envoi est déjà en cours.';

  @override
  String get driveLater =>
      'Google Drive ne répond pas pour le moment. L’application réessaiera d’elle-même.';

  @override
  String get driveNoAnswer =>
      'Google Drive ne répond pas. Vérifiez votre connexion, puis réessayez.';

  @override
  String get driveReconnect =>
      'Google demande de vous connecter à nouveau. Rien ne part en attendant.';

  @override
  String get driveFull =>
      'Votre Google Drive est plein. Rien ne part en attendant : faites-y de la place.';

  @override
  String get driveRefused =>
      'Google Drive a refusé la dernière sauvegarde, ou ne l’a pas gardée telle quelle. L’application réessaiera.';

  @override
  String get driveKeyLost =>
      'Le téléphone n’a plus votre phrase secrète. Donnez-la à nouveau : rien ne part en attendant.';

  @override
  String get driveLate =>
      'Rien n’est arrivé sur Google Drive depuis trop longtemps, alors qu’une sauvegarde est attendue.';

  @override
  String get driveNotAllowed =>
      'Google n’a pas donné l’accès. Rien n’a changé.';

  @override
  String get driveNotKept =>
      'La mémoire protégée du téléphone n’a pas répondu. Réessayez.';

  @override
  String get driveGone => 'Cette sauvegarde n’est plus sur votre Google Drive.';

  @override
  String get driveOtherPassphrase => 'Changer de phrase secrète';

  @override
  String get drivePassphraseHelp =>
      'Elle ferme chaque sauvegarde qui part. Le téléphone garde la clé qui en vient, jamais la phrase : retenez-la, personne ne peut la retrouver. Sans elle, une sauvegarde ne s’ouvre plus.';

  @override
  String get drivePassphraseOld =>
      'Les sauvegardes déjà envoyées gardent leur ancienne phrase.';

  @override
  String get driveStart => 'Commencer les sauvegardes';

  @override
  String get driveList => 'Voir les sauvegardes';

  @override
  String get driveListEmpty =>
      'Aucune sauvegarde de cette application sur ce Google Drive.';

  @override
  String get driveListHelp => 'Touchez une sauvegarde pour la restaurer.';

  @override
  String driveFileFrom(String size, String phone) {
    return '$size, $phone';
  }

  @override
  String get driveDownloading => 'Réception de la sauvegarde…';

  @override
  String driveDelete(String when) {
    return 'Supprimer la sauvegarde du $when';
  }

  @override
  String get driveDeleteAsk => 'Supprimer cette sauvegarde ?';

  @override
  String driveDeleteBody(String when) {
    return 'Celle du $when. Elle va à la corbeille de Google Drive, qui la garde 30 jours.';
  }

  @override
  String get driveLastOne =>
      'C’est la seule qui reste : elle n’est pas supprimée.';

  @override
  String get driveDisconnect => 'Déconnecter';

  @override
  String get driveDisconnectAsk => 'Déconnecter Google Drive ?';

  @override
  String get driveDisconnectBody =>
      'Plus rien ne partira. Vos sauvegardes restent sur votre Google Drive. Pour retirer aussi l’accès : les réglages de votre compte Google, puis les applications connectées.';

  @override
  String get restoreWhere => 'Où est votre sauvegarde ?';

  @override
  String get restoreFromFile => 'Dans un fichier';

  @override
  String get contactsDriveSends =>
      'Ce qui est envoyé : vos sauvegardes, fermées par votre phrase secrète, avec leur date, le modèle du téléphone et un numéro tiré au hasard pour cette installation.';

  @override
  String get contactsDriveWhen =>
      'Quand : jamais avant que vous connectiez Google Drive. Ensuite, à la fréquence choisie, et à chaque action que vous demandez sur la page de Google Drive ou dans la liste de vos sauvegardes.';

  @override
  String get contactsDriveWho =>
      'Google voit l’adresse de votre connexion et le compte choisi. Les services Google du téléphone font la connexion à ce compte.';

  @override
  String get driveWhatShort => 'Des sauvegardes qui partent toutes seules';

  @override
  String get driveWorking => 'Un instant…';

  @override
  String get driveNoServices =>
      'Google Drive ne s’utilise ici qu’avec les services Google Play à jour sur ce téléphone.';

  @override
  String get driveNotDone =>
      'Cela n’a pas abouti. Vos données sont intactes : réessayez.';

  @override
  String get drivePassphraseKept =>
      'Cette phrase secrète fermera les prochaines sauvegardes.';

  @override
  String get hideAmounts => 'Masquer les montants';

  @override
  String get hideAmountsNote =>
      'Un œil sur la page, ou un appui sur un montant, les affiche tous. Ils sont de nouveau masqués quand on quitte l’application.';

  @override
  String get hideAmountsBlocks =>
      'Tant que ce réglage est actif, les captures d’écran sont bloquées.';

  @override
  String get screenshotsAlwaysBlocked =>
      'Sur cette version d’Android, les captures d’écran sont toujours bloquées : le même réglage du téléphone cache l’application dans la liste des applications ouvertes.';

  @override
  String get showAmounts => 'Afficher les montants';

  @override
  String get amountIsHidden => 'montant masqué';

  @override
  String get lockTitle => 'Verrouillage';

  @override
  String get lockHello => 'Votre code';

  @override
  String lockDigits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chiffres',
      one: '1 chiffre',
      zero: 'Aucun chiffre',
    );
    return '$_temp0';
  }

  @override
  String get lockOpen => 'Ouvrir';

  @override
  String get lockFinger => 'Empreinte ou visage';

  @override
  String get lockFingerReason => 'Pour confirmer que c’est vous';

  @override
  String get lockFingerNo => 'Taper le code';

  @override
  String get lockWrong => 'Ce n’est pas le bon code.';

  @override
  String lockWaitSeconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Trop d’essais. Réessayez dans $count secondes.',
      one: 'Trop d’essais. Réessayez dans 1 seconde.',
    );
    return '$_temp0';
  }

  @override
  String lockWaitMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Trop d’essais. Réessayez dans $count minutes.',
      one: 'Trop d’essais. Réessayez dans 1 minute.',
    );
    return '$_temp0';
  }

  @override
  String get lockNotTried =>
      'La vérification n’a pas pu se faire. Le téléphone n’a peut-être plus de place : libérez-en, puis réessayez.';

  @override
  String get lockForgotten => 'Code oublié';

  @override
  String get lockForgottenFinger =>
      'Votre empreinte ou votre visage suffit pour choisir un autre code.';

  @override
  String lockForgottenPassphrase(String when) {
    return 'La phrase secrète de votre dernière sauvegarde, celle du $when, permet d’en choisir un autre.';
  }

  @override
  String get lockPassphraseWrong =>
      'Ce n’est pas la phrase de cette sauvegarde. Vérifiez chaque lettre, les majuscules et les espaces.';

  @override
  String get lockChooseOther => 'Choisir un autre code';

  @override
  String get lockForgottenErase =>
      'Sinon, la seule issue est d’effacer l’application, puis de restaurer une sauvegarde dont vous connaissez la phrase secrète, si vous en avez une.';

  @override
  String get lockForgottenOnly =>
      'La seule issue est d’effacer l’application, puis de restaurer une sauvegarde dont vous connaissez la phrase secrète, si vous en avez une.';

  @override
  String get eraseBackupFirst => 'Faire d’abord une sauvegarde';

  @override
  String get eraseDriveKeeps =>
      'L’application ne connaît aucune sauvegarde de ces données. S’il y en a déjà sur Google Drive, elles y restent. Chacune ne s’ouvre qu’avec sa phrase secrète.';

  @override
  String get eraseDriveAccess =>
      'L’accès donné à Google Drive reste dans votre compte Google. Pour le retirer : les réglages de ce compte, puis les applications connectées.';

  @override
  String get lockErase => 'Tout effacer';

  @override
  String lockEraseLast(String when) {
    return 'Votre dernière sauvegarde est du $when. Ce que vous avez écrit depuis sera perdu.';
  }

  @override
  String get lockEraseNone =>
      'L’application ne connaît aucune sauvegarde de ces données. Sans sauvegarde, tout sera perdu.';

  @override
  String get lockEraseKeeps =>
      'Vos sauvegardes gardées dans un fichier ou sur Google Drive restent où elles sont. Chacune ne s’ouvre qu’avec sa phrase secrète.';

  @override
  String get lockNotErased => 'Rien n’a pu être effacé. Réessayez.';

  @override
  String get recoveryNotErased =>
      'L’effacement que vous avez demandé n’est pas terminé. Réessayez.';

  @override
  String get lockChoose => 'Choisir un code';

  @override
  String get lockChooseHelp => 'De 4 à 12 chiffres';

  @override
  String get lockAgain => 'Le même, encore une fois';

  @override
  String get lockDiffers => 'Les deux codes sont différents. Recommencez.';

  @override
  String get next => 'Continuer';

  @override
  String get lockWhat =>
      'L’application demande votre empreinte, votre visage ou un code quand vous revenez. Ce verrou ferme l’écran. Vos données, elles, sont toujours chiffrées, avec ou sans lui.';

  @override
  String get lockForgottenSay =>
      'Code oublié : la phrase secrète de votre dernière sauvegarde permet d’en choisir un autre. Sans elle, la seule issue est d’effacer l’application, puis de restaurer une sauvegarde dont vous connaissez la phrase secrète.';

  @override
  String get lockForgottenSayFinger =>
      'Code oublié : votre empreinte ou votre visage, ou la phrase secrète de votre dernière sauvegarde, permet d’en choisir un autre. Sans l’un ni l’autre, la seule issue est d’effacer l’application, puis de restaurer une sauvegarde dont vous connaissez la phrase secrète.';

  @override
  String get lockForgottenSayFingerOnly =>
      'Code oublié : votre empreinte ou votre visage permet d’en choisir un autre. Sinon, la seule issue est d’effacer l’application, puis de restaurer une sauvegarde dont vous connaissez la phrase secrète, si vous en avez une.';

  @override
  String get lockForgottenSayNothing =>
      'Code oublié : pour l’instant, la seule issue est d’effacer l’application. La phrase secrète d’une sauvegarde permettra d’en choisir un autre.';

  @override
  String get lockNoBackup =>
      'Vous n’avez pas encore de sauvegarde. Mieux vaut commencer par là.';

  @override
  String get lockOldBackup =>
      'Votre dernière sauvegarde ne permet pas encore de remplacer un code oublié. Une nouvelle le permettra.';

  @override
  String get lockFingerAsk =>
      'Ouvrir aussi avec votre empreinte ou votre visage ?';

  @override
  String get lockFingerAskBody =>
      'Le code reste demandé quand le téléphone ne vous reconnaît pas.';

  @override
  String get lockFingerYes => 'Oui';

  @override
  String get lockFingerLater => 'Le code suffit';

  @override
  String get lockFingerNotAsked =>
      'Le téléphone ne lit plus d’empreinte ni de visage pour l’instant. Réessayez plus tard, ou une fois le téléphone déverrouillé avec son propre code.';

  @override
  String get lockFingerNot =>
      'Le téléphone ne vous a pas reconnu : rien n’a changé.';

  @override
  String get lockWhen => 'Se verrouille après';

  @override
  String get lockAtOnce => 'Dès la sortie';

  @override
  String lockMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get lockOff => 'Enlever le verrouillage';

  @override
  String get lockOffDone => 'Le verrouillage est enlevé.';

  @override
  String get lockOnDone => 'L’application se verrouille maintenant.';

  @override
  String get lockChanged => 'Votre nouveau code est enregistré.';

  @override
  String get lockShots =>
      'L’aperçu des applications récentes ne montre jamais vos données. Jusqu’à Android 12, cela bloque aussi les captures d’écran.';

  @override
  String get lockShotsPhone =>
      'L’aperçu des applications récentes ne montre jamais vos données.';

  @override
  String get lockOffer => 'Verrouiller l’application';

  @override
  String insightUnusual(String amount, String day, String usual, int count) {
    return '$amount le $day, contre environ $usual d’habitude, d’après $count paiements.';
  }

  @override
  String insightAgainThatDay(String amount, int count, String day) {
    return '$count paiements de $amount le $day : l’un a peut-être été saisi ou débité en double.';
  }

  @override
  String insightAgain(String amount, int count, String first, String last) {
    return '$count paiements de $amount entre le $first et le $last : l’un a peut-être été saisi ou débité en double.';
  }

  @override
  String get insightSee => 'Voir les paiements';

  @override
  String get insightSeeLimit => 'Voir la limite';

  @override
  String get insightNormal => 'C’est normal';

  @override
  String get insightPutAway => 'Masquer';

  @override
  String get insightSeeDates => 'Voir les dates';

  @override
  String get insightSeeSubscriptions => 'Voir les abonnements';

  @override
  String insightSubscriptions(int count, String month, String year) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count abonnements',
      one: '$count abonnement',
    );
    return '$_temp0 : $month par mois, $year par an.';
  }

  @override
  String get insightsPrices => 'Prix qui changent';

  @override
  String get insightsPricesHelp =>
      'Une facture ou un abonnement débité à un autre prix que celui convenu.';

  @override
  String get insightsSubscriptions => 'Total des abonnements';

  @override
  String get insightsSubscriptionsHelp =>
      'Ce qu’ils coûtent par mois et par an, dès qu’il y en a deux.';

  @override
  String get insightsWeek => 'Paiements proches';

  @override
  String insightsWeekHelp(int days) {
    return 'Sur l’accueil, ce qui est à payer dans les $days jours.';
  }

  @override
  String homeSoon(int days) {
    return 'À payer dans les $days jours';
  }

  @override
  String get homeSoonNone => 'Rien à payer ces jours-ci.';

  @override
  String homeSoonNext(int count, String name, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paiements. Prochain : $name, $day',
      one: '$name, $day',
    );
    return '$_temp0';
  }

  @override
  String subscriptionYear(String amount) {
    return '$amount par an';
  }

  @override
  String get subscriptionsNone => 'Aucun abonnement en cours.';

  @override
  String get insightHidden => 'Ce ne sera plus signalé.';

  @override
  String get insightGone => 'Il n’y a plus rien à signaler sur ces paiements.';

  @override
  String get insightsChoose => 'Ce qui est signalé';

  @override
  String get insightsLimits => 'Limites à surveiller';

  @override
  String get insightsLimitsHelp =>
      'Une limite dépassée, ou qui le sera avant la fin de sa période.';

  @override
  String get insightsUnusual => 'Montants inhabituels';

  @override
  String get insightsUnusualHelp =>
      'Un paiement bien plus élevé que d’habitude au même endroit. L’application compare à partir du septième paiement.';

  @override
  String get insightsAgain => 'Paiements en double';

  @override
  String get insightsAgainHelp =>
      'Le même montant au même endroit, à deux jours d’écart au plus.';

  @override
  String insightsHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conseils sont masqués.',
      one: '$count conseil est masqué.',
    );
    return '$_temp0';
  }

  @override
  String get insightsBringBack => 'Les signaler de nouveau';

  @override
  String get homeInsightsSee => 'Voir les conseils';

  @override
  String insightUsualHere(String amount) {
    return 'D’habitude, vous y payez environ $amount.';
  }

  @override
  String get firstSteps => 'Pour voir ce qui vient';

  @override
  String get firstIncome => 'Votre prochain revenu';

  @override
  String get firstIncomeWhy => 'Son montant et sa date';

  @override
  String get firstBills => 'Vos premières factures';

  @override
  String get firstBillsWhy =>
      'Loyer, téléphone, abonnement : trois suffisent pour commencer';

  @override
  String firstBillsSome(int count, int most) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notées sur $most',
      one: '$count notée sur $most',
    );
    return '$_temp0';
  }

  @override
  String get firstStepsHidden => 'C’est masqué.';

  @override
  String get firstStepsHide => 'Masquer';

  @override
  String get seriesAdd => 'Ajouter une échéance';

  @override
  String get seriesNew => 'Nouvelle échéance';

  @override
  String get seriesEdit => 'Modifier';

  @override
  String get seriesBill => 'Facture';

  @override
  String get seriesSubscription => 'Abonnement';

  @override
  String get seriesBills => 'Factures';

  @override
  String get seriesSubscriptions => 'Abonnements';

  @override
  String get seriesOver => 'Terminés';

  @override
  String get seriesUpcoming => 'À venir';

  @override
  String get seriesHistory => 'Dates passées';

  @override
  String get seriesNothingDue => 'Rien à payer dans les prochaines semaines.';

  @override
  String get seriesMoreWeeks => 'Voir trois mois';

  @override
  String get seriesMoreDates => 'Voir plus de dates';

  @override
  String get seriesWaiting => 'En attente';

  @override
  String get seriesThisWeek => 'Cette semaine';

  @override
  String get seriesNextWeek => 'La semaine prochaine';

  @override
  String seriesWeekOf(String day) {
    return 'Semaine du $day';
  }

  @override
  String seriesToPay(String amounts) {
    return 'À payer : $amounts';
  }

  @override
  String seriesToGet(String amounts) {
    return 'À recevoir : $amounts';
  }

  @override
  String get seriesOnce => 'Une seule fois';

  @override
  String get seriesTwoWeeks => 'Une semaine sur deux';

  @override
  String seriesMonths(int count) {
    return 'Tous les $count mois';
  }

  @override
  String get seriesEveryYear => 'Chaque année';

  @override
  String seriesWeekly(int count, String days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Toutes les $count semaines, le $days',
      two: 'Une semaine sur deux, le $days',
      one: 'Chaque semaine, le $days',
    );
    return '$_temp0';
  }

  @override
  String seriesMonthly(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tous les $count mois, le $day',
      one: 'Chaque mois, le $day',
    );
    return '$_temp0';
  }

  @override
  String seriesLastDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tous les $count mois, le dernier jour',
      one: 'Chaque mois, le dernier jour',
    );
    return '$_temp0';
  }

  @override
  String seriesYearly(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tous les $count ans, le $day',
      one: 'Chaque année, le $day',
    );
    return '$_temp0';
  }

  @override
  String get seriesPaid => 'Payé';

  @override
  String get seriesReceived => 'Reçu';

  @override
  String get seriesMoved => 'Fait';

  @override
  String get seriesMissed => 'Non payé';

  @override
  String get seriesNotReceived => 'Non reçu';

  @override
  String get seriesSkipped => 'Sauté';

  @override
  String get seriesSkip => 'Sauter cette fois';

  @override
  String get seriesUnskip => 'Ne plus sauter';

  @override
  String get seriesUnskipped => 'De nouveau attendu';

  @override
  String get seriesLink => 'Choisir l’opération';

  @override
  String get seriesLinked => 'Opération associée';

  @override
  String get seriesRefuse => 'Ce n’est pas ce paiement';

  @override
  String get seriesRefused => 'Paiement écarté';

  @override
  String get seriesSeeEntry => 'Voir l’opération';

  @override
  String get seriesSee => 'Voir toutes les dates';

  @override
  String get seriesWhich => 'Quelle opération ?';

  @override
  String get seriesNoneNear => 'Aucune opération libre autour de cette date.';

  @override
  String get seriesWhenPaid => 'Payé quel jour ?';

  @override
  String get seriesWhenReceived => 'Reçu quel jour ?';

  @override
  String get anotherDay => 'Un autre jour…';

  @override
  String seriesStateOn(String state, String day) {
    return '$state le $day';
  }

  @override
  String get seriesVariableShort => 'montant variable';

  @override
  String get seriesAutopayShort => 'prélevé automatiquement';

  @override
  String seriesNext(String day) {
    return 'prochaine le $day';
  }

  @override
  String seriesTrialUntil(String day) {
    return 'essai jusqu’au $day';
  }

  @override
  String seriesTrialThen(String day, String price) {
    return 'Essai jusqu’au $day, puis $price';
  }

  @override
  String seriesCancelBefore(String day) {
    return 'à résilier au plus tard le $day';
  }

  @override
  String seriesCancelBeforeFull(String day) {
    return 'Dernier jour pour résilier : $day';
  }

  @override
  String get seriesNoNotice =>
      'Le préavis n’est pas renseigné : le dernier jour pour résilier est inconnu.';

  @override
  String seriesPlanned(String day) {
    return 'résiliation prévue le $day';
  }

  @override
  String seriesPlannedFull(String day) {
    return 'Résiliation prévue : $day';
  }

  @override
  String seriesCommitted(String day) {
    return 'Engagement jusqu’au $day';
  }

  @override
  String seriesEnds(String day) {
    return 'Se termine le $day';
  }

  @override
  String seriesEnded(String day) {
    return 'Terminé le $day';
  }

  @override
  String get seriesAccountClosed => 'Compte archivé : plus rien n’est attendu';

  @override
  String seriesLater(String day, String price) {
    return 'À partir du $day : $price';
  }

  @override
  String get seriesNewPrice => 'Le prix a changé';

  @override
  String seriesPriceMore(
    String before,
    String now,
    String share,
    String amount,
  ) {
    return '$before avant, $now maintenant ($share). Sur un an, environ $amount de plus.';
  }

  @override
  String seriesPriceLess(
    String before,
    String now,
    String share,
    String amount,
  ) {
    return '$before avant, $now maintenant ($share). Sur un an, environ $amount de moins.';
  }

  @override
  String percent(String number) {
    return '$number %';
  }

  @override
  String get seriesKeepPrice => 'Garder ce prix';

  @override
  String get seriesPriceKept => 'Nouveau prix enregistré';

  @override
  String get seriesPriceUnwatched => 'Le prix n’est pas surveillé';

  @override
  String get seriesPriceUnwatchedWhy =>
      'La devise de facturation n’est pas connue : un écart peut venir du taux de change. Indiquez-la avec son prix pour être prévenu d’une hausse.';

  @override
  String seriesRateEffect(String share) {
    return 'taux de change : $share';
  }

  @override
  String get seriesLeaving => 'Résilier';

  @override
  String get seriesLeavingHelp =>
      'Gardez ici de quoi résilier le moment venu. L’application ne connaît aucun lien : c’est le vôtre.';

  @override
  String get seriesLeavingLink => 'Lien';

  @override
  String get seriesLeavingNotesHelp => 'Numéro de client, démarche à suivre.';

  @override
  String get seriesLeavingNotes => 'Notes';

  @override
  String get seriesLeavingEdit => 'Lien et notes';

  @override
  String get seriesCopyLink => 'Copier le lien';

  @override
  String get seriesLinkCopied => 'Lien copié';

  @override
  String get seriesPlanToLeave => 'Je compte résilier';

  @override
  String get seriesPlanKept => 'Résiliation prévue';

  @override
  String get seriesPlanNoMore => 'Je ne compte plus résilier';

  @override
  String get seriesPlanGone => 'Résiliation oubliée';

  @override
  String get seriesEnd => 'C’est terminé';

  @override
  String get seriesLastDate => 'Plus rien après quel jour ?';

  @override
  String get seriesEndKept => 'Terminé';

  @override
  String get seriesEndNoMore => 'Continuer après cette date';

  @override
  String get seriesEndGone => 'Cette échéance continue.';

  @override
  String get seriesResume => 'Reprendre';

  @override
  String get seriesDelete => 'Supprimer cette échéance';

  @override
  String get seriesDeleted => 'Supprimé. Les paiements restent.';

  @override
  String get seriesAdded => 'Échéance ajoutée';

  @override
  String get seriesChanged => 'Échéance modifiée';

  @override
  String get seriesMovedOn =>
      'Rien n’a été enregistré : cette échéance a changé entre-temps. Fermez, puis recommencez.';

  @override
  String get undoTooLate =>
      'Trop tard pour annuler : quelque chose a changé depuis.';

  @override
  String get seriesWhoHelp => 'Un nom suffit, par exemple « Loyer ».';

  @override
  String get seriesGapWho => 'Indiquez qui est payé';

  @override
  String get seriesGapFrom => 'Indiquez qui paie';

  @override
  String get seriesGapDay => 'Choisissez la prochaine date';

  @override
  String get seriesChargedIn => 'Facturé en';

  @override
  String get seriesPaidIn => 'Versé en';

  @override
  String get seriesVariable => 'Le montant change à chaque fois';

  @override
  String get seriesWhen => 'Quand ?';

  @override
  String get seriesWhere => 'Sur quel compte ?';

  @override
  String get seriesFromWhere => 'Du compte';

  @override
  String get seriesToWhere => 'Vers le compte';

  @override
  String get seriesNextDate => 'Prochaine échéance';

  @override
  String get seriesNextIn => 'Prochain versement';

  @override
  String seriesFromEntry(String day) {
    return 'Commence avec ce paiement du $day';
  }

  @override
  String seriesFromLater(String day) {
    return 'Première date attendue : $day';
  }

  @override
  String get seriesLastDaySwitch => 'Toujours le dernier jour du mois';

  @override
  String get seriesKeepOpen => 'Garder les dates non réglées d’avant';

  @override
  String seriesSkipsLost(String days) {
    return 'De nouveau attendu, alors que vous l’aviez sauté : $days';
  }

  @override
  String get seriesWho => 'Qui est payé ?';

  @override
  String get seriesAutopay => 'Se paie tout seul';

  @override
  String get seriesAutopayHelp =>
      'Par prélèvement : rien à faire le jour venu.';

  @override
  String get seriesNameHelp => 'Pour distinguer deux contrats chez le même.';

  @override
  String get seriesUnknownCharge => 'Facturé dans une autre devise, inconnue';

  @override
  String get seriesUnknownChargeHelp => 'Le prix ne sera pas surveillé.';

  @override
  String get seriesTrial => 'Période d’essai';

  @override
  String get seriesTrialEnd => 'Fin de l’essai';

  @override
  String get seriesTrialPrice => 'Prix pendant l’essai';

  @override
  String get seriesTrialFree => 'Gratuit';

  @override
  String get seriesNotice => 'Préavis, en jours';

  @override
  String get seriesNoticeHelp => 'Laissez vide si vous ne savez pas.';

  @override
  String get seriesCommitment => 'Fin de l’engagement';

  @override
  String get seriesNoDay => 'Aucune';

  @override
  String seriesTakeAway(String what) {
    return 'Enlever : $what';
  }

  @override
  String get seriesRepeat => 'Se répète';

  @override
  String get exportTitle => 'Exporter';

  @override
  String get exportHint => 'Un fichier Excel, CSV ou JSON, à lire ailleurs';

  @override
  String get exportNotSealed =>
      'Le fichier n’est pas protégé : qui l’ouvre peut tout y lire. L’application n’en garde pas de copie.';

  @override
  String get exportFormat => 'Format';

  @override
  String get exportExcel => 'Excel';

  @override
  String get exportCsv => 'CSV';

  @override
  String get exportJson => 'JSON';

  @override
  String get exportExcelNote =>
      'À ouvrir dans un tableur. Une ligne par opération, ou par partie d’une opération divisée. Pour changer de téléphone, faites plutôt une sauvegarde.';

  @override
  String get exportCsvNote =>
      'Pour un autre programme. Une ligne par opération, ou par partie d’une opération divisée. Pour changer de téléphone, faites plutôt une sauvegarde.';

  @override
  String get exportJsonNote =>
      'Toutes les données de l’application, pour un autre programme. Pour changer de téléphone, faites plutôt une sauvegarde.';

  @override
  String get exportEverything =>
      'Sans choix ci-dessous, tout est dans le fichier.';

  @override
  String get exportNoTransfers =>
      'Les virements n’ont pas de catégorie : ils ne seront pas dans le fichier.';

  @override
  String get exportNoOpenings =>
      'Les soldes de départ ne seront pas dans le fichier.';

  @override
  String get exportWorking => 'Préparation du fichier…';

  @override
  String get exportNothing => 'Aucune opération ne correspond à ces choix.';

  @override
  String get exportLeft =>
      'L’application a été quittée pendant la préparation du fichier. Rien n’a été enregistré.';

  @override
  String get exportNotMade => 'Le fichier n’a pas pu être préparé. Réessayez.';

  @override
  String get exportFailed =>
      'Le fichier n’a pas pu être enregistré. Réessayez, ou choisissez un autre endroit.';

  @override
  String get exportDone => 'Fichier enregistré';

  @override
  String get remindersTitle => 'Rappels';

  @override
  String reminderDue(String day) {
    return 'À payer le $day.';
  }

  @override
  String reminderDueAmount(String day, String amount) {
    return 'À payer le $day : $amount.';
  }

  @override
  String reminderCharged(String day) {
    return 'Prélèvement le $day.';
  }

  @override
  String reminderChargedAmount(String day, String amount) {
    return 'Prélèvement le $day : $amount.';
  }

  @override
  String reminderMoves(String day) {
    return 'À virer le $day.';
  }

  @override
  String reminderMovesAmount(String day, String amount) {
    return 'À virer le $day : $amount.';
  }

  @override
  String reminderMissed(String day) {
    return 'Prévu le $day, absent de vos opérations.';
  }

  @override
  String reminderTrialEnds(String day) {
    return 'L’essai se termine le $day.';
  }

  @override
  String reminderLastDay(String day) {
    return 'Dernier jour pour résilier : $day.';
  }

  @override
  String reminderPlanned(String day) {
    return 'Vous aviez prévu de résilier au plus tard le $day.';
  }

  @override
  String get reminderTomorrow => 'Demain';

  @override
  String get reminderSkip => 'Ignorer';

  @override
  String get reminderPlan => 'Je compte résilier';

  @override
  String get reminderEnded => 'C’est résilié';

  @override
  String reminderPutOff(String day) {
    return 'Rappel remis au $day';
  }

  @override
  String get reminderLater => 'Me le rappeler plus tard';

  @override
  String get reminderGone =>
      'Ce rappel ne correspond plus à rien : l’opération prévue a été supprimée.';

  @override
  String get reminderHour => 'Heure des rappels';

  @override
  String reminderHourQuiet(String time) {
    return 'Cette heure est calme : ils arrivent à $time.';
  }

  @override
  String get quietHours => 'Heures calmes';

  @override
  String get quietHoursNote =>
      'Un rappel qui tombe entre ces deux heures attend la fin.';

  @override
  String get quietFrom => 'Début';

  @override
  String get quietTo => 'Fin';

  @override
  String get reminderAmounts => 'Montrer les montants';

  @override
  String get reminderAmountsNote =>
      'Un rappel peut se lire sans ouvrir l’application.';

  @override
  String get reminderAmountsHidden =>
      'Tant que les montants sont masqués dans l’application, les rappels n’en montrent pas.';

  @override
  String get reminderKinds => 'Ce qui est rappelé';

  @override
  String get reminderKindDue => 'Paiements prévus';

  @override
  String get reminderKindDueNote => 'Selon le choix fait pour chacun';

  @override
  String get reminderKindMissed => 'Opérations absentes';

  @override
  String get reminderKindMissedNote =>
      'Quand une opération prévue n’est toujours pas là';

  @override
  String get reminderKindTrial => 'Fins d’essai';

  @override
  String get reminderKindTrialNote => 'Trois jours avant, puis la veille';

  @override
  String get reminderKindLastDay => 'Derniers jours pour résilier';

  @override
  String get reminderKindLastDayNote => 'Une semaine avant, puis la veille';

  @override
  String get reminderKindPlanned => 'Résiliations prévues';

  @override
  String get reminderKindPlannedNote => 'Trois jours avant la date choisie';

  @override
  String get remindersNext => 'Prochains rappels';

  @override
  String remindersNone(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Aucun rappel n’est prévu dans les $days prochains jours.',
      one: 'Aucun rappel n’est prévu d’ici demain.',
    );
    return '$_temp0';
  }

  @override
  String reminderAt(String day, String time) {
    return 'Le $day à $time';
  }

  @override
  String get remindersRefused => 'Les rappels ne s’affichent pas';

  @override
  String get remindersRefusedWhy =>
      'Le téléphone ne laisse pas l’application afficher de notifications. Les prochains rappels restent listés sur cette page.';

  @override
  String get remindersAllow => 'Autoriser';

  @override
  String get remindersLate => 'Un rappel peut arriver en retard';

  @override
  String get remindersLateWhy =>
      'Le téléphone choisit le moment. Pour l’heure exacte, autorisez les alarmes.';

  @override
  String get remindersAsk => 'Afficher les rappels ?';

  @override
  String get remindersAskBody =>
      'Le téléphone va demander si l’application peut afficher des notifications. Elles ne servent qu’à vos rappels.';

  @override
  String get remindersAskYes => 'Continuer';

  @override
  String get remindersAskLater => 'Plus tard';

  @override
  String get seriesRemind => 'Me le rappeler';

  @override
  String get seriesRemindCharge => 'La veille du prélèvement';

  @override
  String get seriesRemindAgain =>
      'Et de nouveau le jour même, si rien n’est fait.';

  @override
  String seriesLead(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours avant',
      one: 'La veille',
      zero: 'Le jour même',
    );
    return '$_temp0';
  }

  @override
  String seriesReminder(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Rappel $days jours avant',
      one: 'Rappel la veille',
      zero: 'Rappel le jour même',
    );
    return '$_temp0';
  }

  @override
  String get seriesReminded => 'avec rappel';

  @override
  String get missedTitle => 'Vous avez peut-être manqué';

  @override
  String get missedClose => 'C’est vu';

  @override
  String missedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Afficher $count autres',
      one: 'Afficher 1 autre',
    );
    return '$_temp0';
  }

  @override
  String reminderPace(String span, String day) {
    String _temp0 = intl.Intl.selectLogic(span, {
      'month': 'Au rythme de ce mois, la limite sera atteinte le $day.',
      'week': 'Au rythme de cette semaine, la limite sera atteinte le $day.',
      'year': 'Au rythme de cette année, la limite sera atteinte le $day.',
      'other': 'Au rythme de cette période, la limite sera atteinte le $day.',
    });
    return '$_temp0';
  }

  @override
  String get reminderKindPace => 'Limites trop vite atteintes';

  @override
  String get reminderKindPaceNote =>
      'Quand une limite ne tiendra pas jusqu’à la fin de sa période, une seule fois par période';

  @override
  String safeTitle(String currency) {
    return '$currency : à dépenser';
  }

  @override
  String safeUntil(String day, String name) {
    return 'Jusqu’au $day : $name';
  }

  @override
  String safeUntilToday(String name) {
    return '$name : prévu aujourd’hui, pas encore là';
  }

  @override
  String safeNoIncome(int days) {
    return 'Aucun revenu prévu. Compté sur $days jours';
  }

  @override
  String safePerDay(String amount) {
    return '$amount par jour';
  }

  @override
  String safePerDayLeft(String amount, String left) {
    return '$amount par jour, encore $left aujourd’hui';
  }

  @override
  String safePerDayOver(String amount, String over) {
    return '$amount par jour, dépassé de $over aujourd’hui';
  }

  @override
  String get safeCovered => 'Ce qui est prévu est couvert';

  @override
  String get safeNothing => 'Rien à payer d’ici là';

  @override
  String get safeCareful => 'Serré par rapport à vos habitudes';

  @override
  String safeShort(String amount) {
    return 'Il manque $amount';
  }

  @override
  String safeHeld(String amount) {
    return '$amount sur vos comptes';
  }

  @override
  String safeUnknown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sans $count paiements dont le taux manque',
      one: 'Sans $count paiement dont le taux manque',
    );
    return '$_temp0';
  }

  @override
  String get safeSee => 'Voir le calcul';

  @override
  String get safeOnAccounts => 'Sur vos comptes';

  @override
  String safeTaken(String day) {
    return 'Retiré jusqu’au $day';
  }

  @override
  String get safeLate => 'en retard';

  @override
  String get safeReserve => 'Réserve';

  @override
  String get safeReserveHelp => 'Jamais comptée dans ce qui peut être dépensé';

  @override
  String get safeReserveAdd => 'Garder une réserve';

  @override
  String safeReserveAsk(String currency) {
    return 'Réserve en $currency';
  }

  @override
  String get safeReserveDone => 'Réserve enregistrée';

  @override
  String get safeResult => 'À dépenser';

  @override
  String safeDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Pour $days jours, aujourd’hui compris',
      one: 'Pour aujourd’hui',
    );
    return '$_temp0';
  }

  @override
  String get safeEachDay => 'Par jour';

  @override
  String get safeToday => 'Encore aujourd’hui';

  @override
  String get safeTodayOver => 'Dépassé aujourd’hui';

  @override
  String get safeNoRate => 'Taux manquant, non retiré';

  @override
  String get safeLateIncome => 'Attendu, pas encore arrivé, non compté';

  @override
  String get seriesCountedOn => 'Je compte dessus';

  @override
  String get seriesCountedOnHelp =>
      'À couper pour un revenu incertain. Il n’est alors jamais compté d’avance.';

  @override
  String safeTodaySpent(String amount) {
    return 'Dépensé aujourd’hui sans être prévu : $amount';
  }

  @override
  String horizonOn(String day) {
    return 'le $day';
  }

  @override
  String get horizonToday => 'aujourd’hui';

  @override
  String horizonLow(String amount, String day) {
    return 'Au plus bas : $amount $day';
  }

  @override
  String horizonLowAfter(String amount, String day, String out) {
    return 'Au plus bas : $amount $day, après $out';
  }

  @override
  String horizonLowBefore(String amount, String day, String income) {
    return 'Au plus bas : $amount $day, avant $income';
  }

  @override
  String horizonLowBetween(
    String amount,
    String day,
    String out,
    String income,
  ) {
    return 'Au plus bas : $amount $day, après $out et avant $income';
  }

  @override
  String horizonRange(String low, String high, int weeks) {
    return 'Fourchette habituelle : de $low à $high dépensés par semaine, d’après $weeks semaines';
  }

  @override
  String get horizonTypical => 'Fourchette habituelle';

  @override
  String get horizonOther => 'Revenu possible, non compté';

  @override
  String get horizonNotCounted => 'non compté';

  @override
  String get horizonNoRate => 'sans taux, non compté';

  @override
  String get horizonTouch =>
      'Touchez un jour du graphique pour ne voir que lui';

  @override
  String get horizonAllDays => 'Voir tous les jours';

  @override
  String get horizonNothingThen => 'Rien de prévu ce jour-là';

  @override
  String horizonExpected(String amount) {
    return '$amount attendus en fin de journée';
  }

  @override
  String horizonExpectedBetween(String amount, String low, String high) {
    return '$amount attendus en fin de journée, entre $low et $high';
  }

  @override
  String horizonShort(String amount) {
    return 'Il manquerait $amount ce jour-là';
  }

  @override
  String horizonUnderReserve(String amount) {
    return 'Moins que votre réserve de $amount';
  }

  @override
  String get horizonDearWeek =>
      'Assez si vos dépenses restent habituelles, pas si elles sont élevées';

  @override
  String get horizonClear => 'Assez pour tout ce qui est prévu';

  @override
  String shortfallTitle(String currency) {
    return '$currency : argent insuffisant';
  }

  @override
  String shortfallMissing(String amount, String day) {
    return 'Il manquerait $amount $day';
  }

  @override
  String shortfallSince(String day) {
    return 'Sous zéro $day, si rien ne change';
  }

  @override
  String get shortfallWhy => 'Ce qui y mène';

  @override
  String get shortfallUsual => 'Dépenses habituelles';

  @override
  String shortfallUsualDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Pendant $days jours',
      one: 'Pendant $days jour',
    );
    return '$_temp0';
  }

  @override
  String get shortfallLowest => 'Au plus bas';

  @override
  String get shortfallHelp => 'Ce qui peut aider';

  @override
  String shortfallTransfer(String day) {
    return '$day · à sauter ou à réduire';
  }

  @override
  String shortfallMaybe(String day) {
    return '$day · revenu possible, non compté';
  }

  @override
  String shortfallLate(String day) {
    return '$day · attendu, pas encore arrivé';
  }

  @override
  String get shortfallThen => 'Prochain revenu';

  @override
  String get shortfallSee => 'Voir quoi faire';

  @override
  String reminderShortfall(String day) {
    return 'Vos comptes devraient passer sous zéro le $day.';
  }

  @override
  String get reminderKindShortfall => 'Argent insuffisant';

  @override
  String horizonLearning(
    int weeks,
    int weeksNeeded,
    int purchases,
    int purchasesNeeded,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks semaines',
      one: '$weeks semaine',
    );
    String _temp1 = intl.Intl.pluralLogic(
      purchases,
      locale: localeName,
      other: '$purchases achats',
      one: '$purchases achat',
    );
    return 'Seulement ce qui est prévu : l’application apprend vos dépenses habituelles ($_temp0 sur $weeksNeeded, $_temp1 sur $purchasesNeeded)';
  }

  @override
  String get shortfallTouch =>
      'Touchez un paiement s’il est déjà fait, ou pour le sauter';

  @override
  String get pocketGone =>
      'Aucun compte ouvert dans cette devise ne sert aux dépenses';

  @override
  String get settingsUsualOut => 'Les laisser hors des dépenses habituelles';

  @override
  String shortfallConvertStays(String amount) {
    return '$amount restent en Tunisie';
  }

  @override
  String shortfallConvertReserve(String amount) {
    return 'Sans la réserve de $amount';
  }

  @override
  String monthEndOnAccounts(String month) {
    return 'Sur vos comptes fin $month';
  }

  @override
  String estimateBetween(String low, String high) {
    return 'Estimation, entre $low et $high';
  }

  @override
  String get estimatePlanned => 'Estimation, avec seulement ce qui est prévu';

  @override
  String yearAtPace(String year) {
    return 'Résultat de $year au rythme habituel';
  }

  @override
  String yearIfKept(String year) {
    return 'Résultat de $year si les limites sont tenues';
  }

  @override
  String yearResult(String year) {
    return 'Résultat de $year';
  }

  @override
  String yearWaits(int count, int needed) {
    return 'Estimé après $needed mois complets : $count mois sur $needed';
  }

  @override
  String yearLearning(
    int weeks,
    int weeksNeeded,
    int purchases,
    int purchasesNeeded,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks semaines',
      one: '$weeks semaine',
    );
    String _temp1 = intl.Intl.pluralLogic(
      purchases,
      locale: localeName,
      other: '$purchases achats',
      one: '$purchases achat',
    );
    return 'L’application apprend vos dépenses habituelles : $_temp0 sur $weeksNeeded, $_temp1 sur $purchasesNeeded';
  }

  @override
  String yearSoFar(String day) {
    return 'Résultat depuis le $day';
  }

  @override
  String yearOccasional(String amount) {
    return 'Dont dépenses occasionnelles : $amount. Aucune autre n’est prévue dans l’estimation.';
  }

  @override
  String get yearRecorded => 'Déjà noté pour les jours à venir';

  @override
  String get yearIncome => 'Revenus à venir';

  @override
  String get yearNoIncome => 'Aucun revenu compté d’ici la fin de l’année';

  @override
  String get yearBills => 'Factures et abonnements à venir';

  @override
  String get yearLimits => 'Limites, dépensées en entier';

  @override
  String get yearUsualOthers => 'Dépenses habituelles des autres catégories';

  @override
  String yearUsualDays(int days, String low, String high) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours',
      one: '$days jour',
    );
    return '$_temp0, une semaine habituelle entre $low et $high';
  }

  @override
  String yearEnd(String day) {
    return 'Résultat au $day';
  }

  @override
  String yearDates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dates',
      one: '$count date',
    );
    return '$_temp0 d’ici la fin de l’année';
  }

  @override
  String get yearNoRate => 'Taux manquant, non compté';

  @override
  String get yearAbout =>
      'L’estimation change à chaque opération et à chaque facture.';

  @override
  String get yearGone =>
      'L’application n’en sait plus assez pour estimer ce résultat';

  @override
  String get estimateOnly => 'Estimation';

  @override
  String get yearAtPaceHere => 'Au rythme habituel';

  @override
  String get yearIfKeptHere => 'Si les limites sont tenues';

  @override
  String get affordTitle => 'Puis-je l’acheter ?';

  @override
  String get affordOpen => 'Essayer un achat';

  @override
  String get affordOpenHelp =>
      'Voir ce qu’il changerait, sans rien enregistrer';

  @override
  String get affordHelp =>
      'Entrez un montant : l’application montre ce que cet achat changerait. Rien n’est enregistré.';

  @override
  String get affordDay => 'Date de l’achat';

  @override
  String get affordWith => 'Payé avec';

  @override
  String get affordResult => 'Avec cet achat';

  @override
  String get affordWithout => 'Sans cet achat';

  @override
  String affordBefore(String amount) {
    return '$amount sans cet achat';
  }

  @override
  String get affordSame => 'Ne change pas : l’achat vient après';

  @override
  String affordLow(String day) {
    return 'Au plus bas, $day';
  }

  @override
  String affordBeforeOn(String amount, String day) {
    return '$amount $day sans cet achat';
  }

  @override
  String affordInto(String amount, String rate) {
    return '$amount environ, estimé à $rate';
  }

  @override
  String get affordNoRate =>
      'Aucun taux connu entre ces deux devises : ce que l’achat changerait ne peut pas être calculé';

  @override
  String get affordTouch =>
      'Touchez un jour du graphique pour comparer les deux lignes';

  @override
  String get affordPlan => 'Prévoir cet achat';

  @override
  String get affordPlanHelp => 'Il sera compté dans les jours à venir';

  @override
  String yearLateDates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dates passées',
      one: '$count date passée',
    );
    return '$_temp0';
  }

  @override
  String get affordEarlier => 'Jour précédent';

  @override
  String get affordLater => 'Jour suivant';

  @override
  String get accountOwner => 'Titulaire';

  @override
  String get accountOwnerMe => 'Moi';

  @override
  String suggestTrial(String day, String price) {
    return 'L’essai se termine le $day, puis coûte $price.';
  }

  @override
  String suggestOverYear(String amount) {
    return 'Environ $amount sur un an.';
  }

  @override
  String suggestCancelBy(String day, String price) {
    return 'Le $day est le dernier jour pour résilier avant le renouvellement à $price.';
  }

  @override
  String suggestPutOff(String missing, String low, String amount, String day) {
    return 'Le $low, il manquerait environ $missing. Le $day, un virement de $amount est prévu.';
  }

  @override
  String suggestAwaited(String amount, String day) {
    return '$amount du $day : ce n’est pas encore revenu.';
  }

  @override
  String suggestAwaitedAll(int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sommes sont attendues',
      one: '$count somme est attendue',
    );
    return '$_temp0, $total en tout.';
  }

  @override
  String suggestYearly(String price, String day, String each, int times) {
    return '$price à payer le $day : mettre $each de côté chaque mois, $times fois, couvre cette somme.';
  }

  @override
  String get suggestCancelled => 'C’est résilié';

  @override
  String get suggestKeep => 'Je le garde';

  @override
  String get suggestCameBack => 'C’est revenu';

  @override
  String get suggestSetAside => 'Mettre de côté';

  @override
  String get suggestMistake => 'C’est une erreur';

  @override
  String get suggestAllRight => 'Tout est juste';

  @override
  String get suggestLater => 'Pas maintenant';

  @override
  String suggestRemind(String day) {
    return 'Me le redire le $day';
  }

  @override
  String get suggestTwoWeeks => 'Dans deux semaines';

  @override
  String get suggestMore => 'Autres choix';

  @override
  String get suggestWhy => 'Pourquoi cette suggestion ?';

  @override
  String get suggestNotThisKind => 'Ne plus proposer ce type';

  @override
  String get suggestCopyLink => 'Copier le lien pour résilier';

  @override
  String get suggestNoted => 'C’est noté';

  @override
  String suggestQuietUntil(String day) {
    return 'Pas proposé avant le $day';
  }

  @override
  String suggestMuted(String day) {
    return 'Trois refus de suite : ce type se tait jusqu’au $day';
  }

  @override
  String get suggestKindOff => 'Ce type ne sera plus proposé.';

  @override
  String get suggestExpected => 'Attendu en retour';

  @override
  String suggestEndsOn(String day) {
    return 'Se termine le $day';
  }

  @override
  String suggestWhyTrial(int days) {
    return 'L’application le dit quand un essai se termine dans les $days jours. Le prix est celui que vous avez noté.';
  }

  @override
  String suggestWhyCancelBy(int days) {
    return 'Vous avez noté que vous comptez résilier, et la date limite arrive dans les $days jours. Elle vient du préavis ou de l’engagement que vous avez saisi.';
  }

  @override
  String get suggestWhyPrice =>
      'Le dernier paiement est au-dessus du prix convenu.';

  @override
  String get suggestWhyPutOff =>
      'Avec les paiements prévus et vos dépenses habituelles, le solde passerait sous zéro. Ce virement part avant. Le sauter ne change que cette date.';

  @override
  String get suggestWhyDoubled =>
      'Le même montant est parti au même endroit, à deux jours d’écart au plus. Dire que c’est une erreur note que cet argent doit revenir : personne n’est contacté.';

  @override
  String suggestWhyAwaited(int days) {
    return 'Vous avez noté que cet argent doit revenir, et rien n’est revenu depuis $days jours.';
  }

  @override
  String get suggestWhyYearly =>
      'Cette charge revient rarement et arrive dans deux à six mois. La répartir évite un mois plus lourd.';

  @override
  String get suggestSeeSeries => 'Voir l’échéance';

  @override
  String get suggestSeeEntry => 'Voir l’opération';

  @override
  String get suggestSeeShortfall => 'Voir ce qui manquerait';

  @override
  String get insightsTrials => 'Fins d’essai';

  @override
  String get insightsTrialsHelp => 'Avant qu’un essai devienne payant.';

  @override
  String get insightsCancelBy => 'Dates limites de résiliation';

  @override
  String get insightsPutOff => 'Épargne avant un manque';

  @override
  String get insightsPutOffHelp =>
      'Un virement de côté qui part juste avant qu’il manque de l’argent.';

  @override
  String get insightsAwaited => 'Argent attendu';

  @override
  String insightsAwaitedHelp(int days) {
    return 'Ce qui devait revenir, après $days jours sans rien.';
  }

  @override
  String get insightsYearly => 'Grosses charges à venir';

  @override
  String get insightsYearlyHelp =>
      'Ce qui est à payer dans deux à six mois, à répartir chaque mois.';

  @override
  String get insightsBack => 'Résiliations sans effet';

  @override
  String get insightsBackHelp =>
      'Quelque chose de terminé qui est de nouveau débité.';

  @override
  String insightsPausedUntil(String day) {
    return 'En pause jusqu’au $day';
  }

  @override
  String get insightsResume => 'Reprendre';

  @override
  String insightBack(String day) {
    return 'Terminé le $day, mais débité de nouveau depuis.';
  }

  @override
  String get savingsTitle => 'Résultat de vos choix';

  @override
  String get savingsHelp =>
      'Ce que vous avez terminé ou fait baisser, vérifié dans vos opérations.';

  @override
  String get savingsEmpty =>
      'Quand vous terminez un abonnement, faites baisser un prix ou suivez une suggestion, le résultat est vérifié ici d’après vos propres paiements.';

  @override
  String get savingsTotal => 'Économisé, vérifié';

  @override
  String get savingsNoneYet => 'Rien de vérifié pour l’instant.';

  @override
  String savingsEnded(String day) {
    return 'Terminé le $day';
  }

  @override
  String savingsPrice(String day) {
    return 'Prix plus bas depuis le $day';
  }

  @override
  String savingsRefund(String day) {
    return 'Signalé comme erreur le $day';
  }

  @override
  String savingsPendingUntil(String day) {
    return 'À vérifier : jusqu’au $day, aucun paiement ne doit arriver.';
  }

  @override
  String get savingsPendingPrice => 'À vérifier au prochain paiement.';

  @override
  String get savingsPendingRefund => 'L’argent n’est pas encore revenu.';

  @override
  String savingsDone(String amount) {
    return '$amount économisés à ce jour.';
  }

  @override
  String savingsDoneAbout(String amount) {
    return 'Environ $amount économisés à ce jour.';
  }

  @override
  String savingsRefunded(String amount) {
    return '$amount récupérés.';
  }

  @override
  String get savingsNotConfirmed =>
      'Pas confirmé : un paiement est encore arrivé.';

  @override
  String savingsReversed(String day, String amount) {
    return 'Débité de nouveau le $day, après $amount comptés.';
  }

  @override
  String savingsEstimate(String amount) {
    return 'Estimation du moment : environ $amount sur un an.';
  }

  @override
  String seriesAsideUntil(String day) {
    return 'Le dernier virement part avant le $day, puis l’échéance se termine.';
  }

  @override
  String asideName(String name) {
    return 'De côté pour $name';
  }

  @override
  String get sharesTitle => 'Payé par deux comptes';

  @override
  String sharesOther(String account) {
    return 'Payé par $account';
  }

  @override
  String sharesOf(String account, String amount) {
    return '$account : $amount';
  }

  @override
  String sharesAsk(String account) {
    return 'Part payée par $account';
  }

  @override
  String sharesAllFirst(String account) {
    return 'Tout sur $account';
  }

  @override
  String get sharesByLimits => 'Suivre les limites';

  @override
  String sharesAccount(String account) {
    return 'Le reste sur $account';
  }

  @override
  String limitWeekday(String account, String weekday) {
    return '$account ne fonctionne pas le $weekday.';
  }

  @override
  String limitHoliday(String account) {
    return '$account ne fonctionne pas les jours fériés.';
  }

  @override
  String limitDay(String amount, String account) {
    return 'Il reste $amount pour ce jour sur $account.';
  }

  @override
  String limitBalance(String amount, String account) {
    return 'Il reste $amount sur $account dans l’application.';
  }

  @override
  String limitStopTitle(String account) {
    return '$account ne paie pas tout';
  }

  @override
  String get limitPaidAnyway => 'Payé quand même';

  @override
  String get limitChange => 'Modifier';

  @override
  String limitedLeft(String amount) {
    return 'reste $amount aujourd’hui';
  }

  @override
  String get limitedWeekday => 'ne fonctionne pas aujourd’hui';

  @override
  String get limitedHoliday => 'ne fonctionne pas aujourd’hui, jour férié';

  @override
  String get countedApart => 'compté à part';

  @override
  String partOf(String amount) {
    return 'sur $amount';
  }

  @override
  String get accountLimits => 'Ce compte a des limites';

  @override
  String get accountMealCard => 'Remplir pour un titre-restaurant';

  @override
  String get accountDayMost => 'Maximum par jour';

  @override
  String get accountDayMostNone => 'Aucun';

  @override
  String get accountClosedDays => 'Jours où il ne fonctionne pas';

  @override
  String accountHolidays(String country) {
    return 'Jours fériés : $country';
  }

  @override
  String get accountBeyond => 'Au-delà des limites';

  @override
  String get beyondStop => 'M’arrêter avant d’enregistrer';

  @override
  String get beyondRest => 'Prendre le reste sur un autre compte';

  @override
  String get beyondRestNone => 'Aucun autre compte dans cette devise.';

  @override
  String get beyondRestAccount => 'Compte qui paie le reste';

  @override
  String beyondRestGone(String account) {
    return '$account ne peut plus payer le reste : l’application vous arrête à la place.';
  }

  @override
  String get gapRest => 'Choisissez le compte du reste';

  @override
  String get accountOnlyAt => 'Seulement chez';

  @override
  String get accountOnlyAtHint => 'Par exemple, Amazon';

  @override
  String get accountBalanceUntil => 'Dernier jour pour utiliser ce solde';

  @override
  String get noLastDay => 'Sans date limite';

  @override
  String validUntil(String day) {
    return 'valable jusqu’au $day';
  }

  @override
  String get removeLastDay => 'Retirer la date limite';

  @override
  String leftUntil(String amount, String day) {
    return '$amount à utiliser jusqu’au $day';
  }

  @override
  String leftPassed(String amount) {
    return '$amount dont la date est passée';
  }

  @override
  String get notUsedInTime => 'Argent non utilisé à temps';

  @override
  String arrivalGain(String amount) {
    return 'dont $amount de gagné';
  }

  @override
  String get arrivalLess =>
      'C’est moins que ce qui part. Pour une différence prise par la banque, ajoutez des frais.';

  @override
  String get gapLess => 'Le montant arrivé est trop petit';

  @override
  String get discountGained => 'Remise gagnée';

  @override
  String get reminderKindExpires => 'Argent à utiliser avant une date';

  @override
  String onlyAtPlace(String place) {
    return 'utilisable seulement : $place';
  }

  @override
  String get toCheckTitle => 'À vérifier';

  @override
  String toCheckCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count montants à vérifier',
      one: '$count montant à vérifier',
    );
    return '$_temp0';
  }

  @override
  String toCheckWithout(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sans $count montants à vérifier',
      one: 'Sans $count montant à vérifier',
    );
    return '$_temp0';
  }

  @override
  String checkRight(String amount) {
    return 'C’est bien $amount';
  }

  @override
  String get checkReal => 'Donner le montant exact';

  @override
  String get checkNotReceived => 'Pas encore reçu';

  @override
  String get checkNotPaid => 'Pas encore payé';

  @override
  String get checkAgain => 'La question revient demain';

  @override
  String get checkMaybe => 'Est-ce cette opération ?';

  @override
  String get checkYes => 'Oui, c’est elle';

  @override
  String get checkNo => 'Non, c’est autre chose';

  @override
  String reminderCheck(String day) {
    return 'Prévu le $day. Quel est le montant ?';
  }

  @override
  String reminderCheckAmount(String day, String amount) {
    return 'Prévu le $day, environ $amount. Quel est le montant ?';
  }

  @override
  String get reminderAmount => 'Donner le montant';

  @override
  String get reminderKindCheck => 'Montants à vérifier';

  @override
  String get reminderKindCheckNote =>
      'Le jour prévu, quand le montant change à chaque fois';

  @override
  String get seriesUsualAmount => 'Montant habituel';

  @override
  String get seriesEstimate => 'Compter ce montant dès sa date';

  @override
  String get seriesEstimateHelp =>
      'Il est dans le solde, à vérifier, jusqu’à votre réponse. Sinon, rien ne compte avant elle.';

  @override
  String get seriesLowest => 'Montant le plus bas';

  @override
  String get seriesHighest => 'Montant le plus haut';

  @override
  String get seriesOptional => 'Facultatif';

  @override
  String get seriesCarefulHelp =>
      'Ce qui peut être dépensé compte celui-ci tant que le montant n’est pas vérifié.';

  @override
  String get seriesGapLowest => 'Le plus bas est sous le montant habituel';

  @override
  String get seriesGapHighest => 'Le plus haut dépasse le montant habituel';

  @override
  String get usualTitle => 'Un montant habituel plus juste';

  @override
  String usualSaid(int count, String now, String before) {
    return 'Les $count derniers montants sont autour de $now. Vous comptez sur $before.';
  }

  @override
  String usualKeep(String amount) {
    return 'Compter sur $amount';
  }

  @override
  String get usualKept => 'Montant habituel changé';

  @override
  String get safeAdded => 'Ajouté, à vérifier';

  @override
  String get countedLowest => 'compté au plus bas';

  @override
  String get countedHighest => 'compté au plus haut';

  @override
  String get insightsUsual => 'Montants habituels à revoir';

  @override
  String get insightsUsualHelp =>
      'Un salaire ou une facture qui s’éloigne du montant habituel';

  @override
  String get toCheckInside => 'à vérifier';

  @override
  String pocketApart(String amount) {
    return 'À part : $amount utilisables à certains endroits';
  }

  @override
  String get accountExpiry => 'Date limite de ce qui arrive';

  @override
  String get accountExpiryHelp =>
      'Elle s’applique à tout ce qui arrive sur ce compte. La date d’un seul montant peut toujours être changée.';

  @override
  String expiryEachYear(int years, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$day, $years ans après',
      one: '$day, l’année suivante',
      zero: '$day, la même année',
    );
    return '$_temp0';
  }

  @override
  String expiryEndOf(String month) {
    return 'fin $month';
  }

  @override
  String expiryAfterDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours après l’arrivée',
      one: '1 jour après l’arrivée',
    );
    return '$_temp0';
  }

  @override
  String expiryAfterMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mois après l’arrivée',
      one: '1 mois après l’arrivée',
    );
    return '$_temp0';
  }

  @override
  String expiryAfterYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ans après l’arrivée',
      one: '1 an après l’arrivée',
    );
    return '$_temp0';
  }

  @override
  String get expiryYearly => 'Un jour de l’année';

  @override
  String get expiryAfter => 'Une durée après l’arrivée';

  @override
  String get expiryDay => 'Quel jour';

  @override
  String get expirySameYear => 'La même année';

  @override
  String get expiryNextYear => 'L’année suivante';

  @override
  String get expiryCount => 'Combien';

  @override
  String get expiryDays => 'jours';

  @override
  String get expiryMonths => 'mois';

  @override
  String get expiryYears => 'ans';

  @override
  String get expiryChoose => 'Choisir';

  @override
  String expiryUndated(String amount) {
    return '$amount sans date limite';
  }

  @override
  String get expiryDate => 'Dater';

  @override
  String get expiryDateAsk => 'Dater ce qui est déjà là ?';

  @override
  String expiryDatePassed(String amount) {
    return 'Avec la nouvelle règle, la date de $amount serait déjà passée : l’application demandera ce qu’ils sont devenus.';
  }

  @override
  String get expiryDateNo => 'Laisser ainsi';

  @override
  String get expiryDated => 'Dates ajoutées';

  @override
  String passedOn(String day) {
    return 'Date passée le $day, à confirmer';
  }

  @override
  String get passedAsk => 'Qu’est devenu cet argent ?';

  @override
  String passedKeptBefore(String amount) {
    return 'Dont $amount déjà gardés une fois. Vérifiez d’abord le solde réel.';
  }

  @override
  String passedKeptUntil(String day) {
    return 'Gardé, jusqu’au $day';
  }

  @override
  String get passedKeptOther => 'Gardé, avec une autre date';

  @override
  String get passedPart => 'Une partie seulement a été gardée';

  @override
  String get passedPartAsk => 'Montant gardé';

  @override
  String passedPartMost(String amount) {
    return 'Il n’en reste que $amount.';
  }

  @override
  String get passedUntilAsk => 'Jusqu’à quand ?';

  @override
  String get passedRemoved => 'Perdu : le retirer du compte';

  @override
  String get passedWeek => 'Demander à nouveau dans une semaine';

  @override
  String get passedEntry => 'C’est cette opération qui l’a retiré';

  @override
  String passedDoneKept(String amount, String day) {
    return '$amount gardés jusqu’au $day';
  }

  @override
  String passedDoneRemoved(String amount) {
    return '$amount retirés du compte';
  }

  @override
  String passedDoneLater(String day) {
    return 'La question reviendra le $day';
  }

  @override
  String get passedDoneEntry => 'Opération reconnue';

  @override
  String get keptChange => 'Changer la date';

  @override
  String get keptChanged => 'Date changée';

  @override
  String get keptForget => 'Finalement, ce n’était pas gardé';

  @override
  String get keptForgotten => 'L’application demandera à nouveau';

  @override
  String tooMuchOff(String amount) {
    return '$amount retirés en trop : une dépense d’avant a été ajoutée depuis';
  }

  @override
  String get tooMuchFix => 'Corriger';

  @override
  String get tooMuchFixed => 'Montant corrigé';

  @override
  String reminderExpires(String day) {
    return 'Dernier jour pour utiliser cet argent : $day. Utilisez-le, ou vérifiez s’il peut être gardé après.';
  }

  @override
  String reminderExpiresAmount(String amount, String day) {
    return 'Dernier jour pour utiliser $amount : $day. Utilisez-les, ou vérifiez s’ils peuvent être gardés après.';
  }

  @override
  String reminderPassed(String day) {
    return 'Cet argent était utilisable jusqu’au $day. Qu’est-il devenu ?';
  }

  @override
  String get reminderKindExpiresNote =>
      'Un mois avant, une semaine avant, puis le lendemain';

  @override
  String get gapLimits => 'Indiquez au moins une limite';

  @override
  String get passedSee => 'Voir le compte';

  @override
  String expiryExample(String day) {
    return 'Reçu aujourd’hui : valable jusqu’au $day';
  }

  @override
  String expiryDateUndated(String amount) {
    return '$amount sans date limite.';
  }

  @override
  String expiryDateRedated(String amount) {
    return '$amount avec une date de l’ancienne règle.';
  }

  @override
  String reminderPassedAmount(String amount, String day) {
    return 'Argent à utiliser jusqu’au $day : $amount. Qu’est-il devenu ?';
  }

  @override
  String get accountLimitsHelp =>
      'Un maximum par jour, des jours où il ne fonctionne pas, un seul endroit où l’utiliser, ou une date limite.';

  @override
  String get passedChanged =>
      'Quelque chose a changé depuis : rien n’a été modifié.';

  @override
  String get passedPartNone => 'Aucun montant saisi : rien n’a changé.';

  @override
  String expiryRange(int most) {
    return 'Entre 1 et $most';
  }

  @override
  String get reviewTitle => 'Votre semaine';

  @override
  String get reviewOpen => 'Répondre';

  @override
  String get reviewNone => 'Aucune question cette semaine.';

  @override
  String get reviewPurchases => 'Ça valait le coup ?';

  @override
  String reviewPurchasesOf(String from, String to) {
    return 'Vos plus gros achats, du $from au $to';
  }

  @override
  String get reviewUses => 'Vous vous en servez ?';

  @override
  String reviewUsesOf(String month) {
    return 'Vos abonnements en $month';
  }

  @override
  String get reviewHelp =>
      'Vos réponses restent dans l’application. Vous pouvez passer une question : cela ne change rien.';

  @override
  String get reviewPass => 'Passer';

  @override
  String get reviewStop => 'Ne plus demander';

  @override
  String get reviewNotAsked =>
      'L’application ne demandera plus pour cet abonnement';

  @override
  String reviewAMonth(String amount) {
    return '$amount par mois';
  }

  @override
  String get worthIt => 'Oui';

  @override
  String get worthRegret => 'Je regrette';

  @override
  String get useOften => 'Souvent';

  @override
  String get useSometimes => 'Parfois';

  @override
  String get useNever => 'Jamais';

  @override
  String get useCount => 'Un nombre de fois';

  @override
  String get useCountTitle => 'Combien de fois ?';

  @override
  String get useCountField => 'Nombre';

  @override
  String get insightsReview => 'Votre semaine';

  @override
  String get insightsReviewHelp =>
      'Chaque semaine, vos plus gros achats ; chaque mois, l’usage de vos abonnements. Jamais de notification';

  @override
  String get seriesAskUse => 'Demander si vous l’utilisez';

  @override
  String get seriesAskUseHelp => 'Une fois par mois, dans « Votre semaine ».';

  @override
  String suggestUnused(String first, String last, String price) {
    return 'Vous avez répondu ne pas l’avoir utilisé en $first ni en $last. Prix : $price.';
  }

  @override
  String get suggestWhyUnused =>
      'L’application le propose quand vous répondez « Jamais », ou zéro, deux mois de suite.';

  @override
  String get worthOkay => 'Ça va';

  @override
  String suggestWhyCancelUnused(int days) {
    return 'Vous avez répondu ne pas l’avoir utilisé, et la date limite arrive dans les $days jours. Elle vient du préavis ou de l’engagement que vous avez saisi.';
  }

  @override
  String get insightsCancelByHelp =>
      'Pour ce que vous comptez résilier, ou dites ne pas utiliser, deux semaines avant.';

  @override
  String insightsUnusedPausedUntil(String day) {
    return 'Abonnements non utilisés : en pause jusqu’au $day';
  }

  @override
  String insightRate(String price, String day, String now, String before) {
    return 'Le prix n’a pas bougé : $price. Le $day, il a coûté $now au lieu de $before, à cause du taux de change.';
  }

  @override
  String insightConversionsMore(String amount) {
    return 'Coût : $amount face au taux de référence';
  }

  @override
  String insightConversionsLess(String amount) {
    return 'Gain : $amount face au taux de référence';
  }

  @override
  String get insightConversionsGone =>
      'Il n’y a plus rien à dire de vos conversions des derniers jours.';

  @override
  String insightNotCounted(String day) {
    return 'Aucun comptage depuis le $day : ce qui reste est calculé, pas vérifié.';
  }

  @override
  String get insightSeeConversions => 'Voir les conversions';

  @override
  String get insightSeeEntries => 'Voir les opérations';

  @override
  String get insightsCurrencies => 'Taux et conversions';

  @override
  String get insightsCurrenciesHelp =>
      'Un prix qui n’a pas bougé et qui coûte plus ou moins à cause du taux, et ce que coûtent vos conversions.';

  @override
  String get insightsMissing => 'Ce qui manque';

  @override
  String get insightsMissingHelp =>
      'Les opérations sans catégorie, et les espèces qui n’ont pas été comptées depuis longtemps.';

  @override
  String insightConversions(int count, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conversions en $days jours, frais compris :',
      one: '$count conversion en $days jours, frais compris :',
    );
    return '$_temp0';
  }

  @override
  String insightConversionsUnknown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Coût pas encore connu pour $count autres',
      one: 'Coût pas encore connu pour $count autre',
    );
    return '$_temp0';
  }

  @override
  String insightNoCategorySaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count opérations n’ont pas de catégorie : les limites par catégorie ne les comptent pas.',
      one:
          '$count opération n’a pas de catégorie : les limites par catégorie ne la comptent pas.',
    );
    return '$_temp0';
  }

  @override
  String get insightNoCategoryNone =>
      'Toutes vos opérations ont une catégorie.';

  @override
  String get reviewCostUnknown => 'coût pas encore connu, faute de taux';

  @override
  String costBetter(String amount, String percent) {
    return 'Gain : $amount ($percent %)';
  }

  @override
  String costBetterAlone(String amount) {
    return 'Gain : $amount';
  }

  @override
  String costWithFeesBetter(String amount) {
    return 'Avec les frais, gain : $amount';
  }

  @override
  String budgetCarriedLess(String amount) {
    return 'Dépassement d’avant, à déduire : $amount';
  }

  @override
  String horizonTitle(String currency, int days) {
    return '$currency : les $days prochains jours';
  }

  @override
  String horizonNothing(int days) {
    return 'Rien de prévu dans les $days prochains jours';
  }

  @override
  String horizonSee(int days) {
    return 'voir les $days prochains jours';
  }

  @override
  String shortfallConvert(String amount, int days) {
    return 'Jusqu’à $amount à convertir sans manquer dans les $days jours';
  }

  @override
  String shortfallClear(int days) {
    return 'Aucun manque prévu dans les $days prochains jours';
  }

  @override
  String reminderKindShortfallNote(int days) {
    return 'Quand vos comptes devraient passer sous zéro dans les $days jours, une seule fois';
  }

  @override
  String usualWhy(int count, int percent) {
    return 'C’est le montant du milieu des $count derniers. L’application le dit à partir de trois, quand il s’éloigne d’au moins $percent % de celui sur lequel vous comptez.';
  }

  @override
  String reviewWaits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions sur vos achats et vos abonnements',
      one: '$count question sur vos achats ou vos abonnements',
    );
    return '$_temp0';
  }

  @override
  String reviewEach(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fois : $amount à chaque fois',
      one: '$count fois : $amount',
    );
    return '$_temp0';
  }

  @override
  String useTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fois',
      one: '$count fois',
      zero: 'Aucune fois',
    );
    return '$_temp0';
  }

  @override
  String get hijriNote =>
      'Les dates hégiriennes sont calculées. La lune ou une autorité peuvent dire un autre jour : vous pouvez alors déplacer le début d’un mois.';

  @override
  String get hijriMonths => 'Le premier jour de chaque mois';

  @override
  String get hijriNow => 'Mois en cours';

  @override
  String hijriDate(String day, String month, String year) {
    return '$day $month $year';
  }

  @override
  String hijriMonthOf(String month, String year) {
    return '$month $year';
  }

  @override
  String get hijriEarlier => 'Mois plus anciens';

  @override
  String get hijriLater => 'Mois suivants';

  @override
  String hijriSooner(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours plus tôt',
      one: '$days jour plus tôt',
    );
    return '$_temp0';
  }

  @override
  String hijriAfter(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours plus tard',
      one: '$days jour plus tard',
    );
    return '$_temp0';
  }

  @override
  String hijriMoved(String shift) {
    return '$shift, déplacé par vous';
  }

  @override
  String hijriFollows(String shift) {
    return '$shift, à cause d’un mois voisin que vous avez déplacé';
  }

  @override
  String get hijriLeft => 'Laissé au calcul';

  @override
  String get hijriNoRoom =>
      'Impossible : avec les mois que vous avez déplacés, l’un d’eux n’aurait pas 29 ou 30 jours';

  @override
  String get hijri1 => 'mouharram';

  @override
  String get hijri2 => 'safar';

  @override
  String get hijri3 => 'rabia al awal';

  @override
  String get hijri4 => 'rabia ath-thani';

  @override
  String get hijri5 => 'joumada al oula';

  @override
  String get hijri6 => 'joumada ath-thania';

  @override
  String get hijri7 => 'rajab';

  @override
  String get hijri8 => 'chaabane';

  @override
  String get hijri9 => 'ramadan';

  @override
  String get hijri10 => 'chawwal';

  @override
  String get hijri11 => 'dhou al qi’da';

  @override
  String get hijri12 => 'dhou al-hijja';

  @override
  String costWithFeesMore(String amount) {
    return 'Avec les frais, coût : $amount';
  }

  @override
  String get reminderLunar => 'Une année lunaire est complète';

  @override
  String reminderLunarBody(String day) {
    return 'Elle s’achève le $day. Le détail est dans l’application.';
  }

  @override
  String get reminderKindLunar => 'Fin de l’année lunaire';

  @override
  String get reminderKindLunarNote =>
      'Pour la zakat, une fois choisis les comptes et le seuil. Le rappel ne dit ni son nom ni aucun montant.';

  @override
  String get zakatTitle => 'Zakat';

  @override
  String get zakatNote =>
      'L’application calcule à partir de ce que vous choisissez et saisissez. Elle ne donne aucun avis religieux : les écoles ne comptent pas toutes la même chose.';

  @override
  String zakatStep(int number) {
    return 'Étape $number sur 2';
  }

  @override
  String get zakatStepAccounts =>
      'Choisissez les comptes qui comptent pour la zakat.';

  @override
  String get zakatStepThreshold =>
      'Saisissez le seuil (nisab) donné par l’autorité que vous suivez. L’application n’en propose aucun.';

  @override
  String get zakatChooseAccounts => 'Choisir les comptes';

  @override
  String get zakatTypeThreshold => 'Saisir le seuil';

  @override
  String zakatStarted(String day) {
    return 'Année commencée le $day';
  }

  @override
  String zakatEnds(String day, String left) {
    return 'Elle est complète le $day, $left.';
  }

  @override
  String zakatLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'dans $days jours',
      one: 'dans $days jour',
    );
    return '$_temp0';
  }

  @override
  String get zakatBelow => 'Sous le seuil';

  @override
  String zakatBelowBy(String amount) {
    return 'Il manque $amount pour l’atteindre. Une année commence ce jour-là.';
  }

  @override
  String zakatFell(String day) {
    return 'Le $day, le total était sous le seuil, et l’année qui courait s’est arrêtée.';
  }

  @override
  String zakatBelowGoesOn(String amount) {
    return 'Aujourd’hui, il manque $amount pour atteindre le seuil. Vous avez choisi que l’année continue : seuls le premier jour et le dernier comptent.';
  }

  @override
  String get zakatUnknown => 'Total inconnu';

  @override
  String zakatNoRate(String currencies) {
    return 'Aucun taux connu pour $currencies : ce total n’est pas calculé.';
  }

  @override
  String zakatComplete(String day) {
    return 'Année complète le $day';
  }

  @override
  String zakatCompleteFrom(String day) {
    return 'Elle avait commencé le $day.';
  }

  @override
  String zakatDue(String total) {
    return '2,5 % de $total';
  }

  @override
  String zakatDueNoRate(String currencies) {
    return 'Montant inconnu : aucun taux ce jour-là pour $currencies.';
  }

  @override
  String zakatDueUnknown(String accounts) {
    return 'Montant inconnu : le solde de ce jour-là n’est pas connu pour $accounts.';
  }

  @override
  String get zakatDayNotOver =>
      'La journée n’est pas finie : ce montant peut encore changer. La trace se garde à partir de demain.';

  @override
  String get zakatKeep => 'Garder une trace';

  @override
  String get zakatKept => 'Trace gardée. Elle ne changera plus.';

  @override
  String get zakatSettled => 'Déjà réglée';

  @override
  String get zakatToday => 'Aujourd’hui, estimé';

  @override
  String get zakatTotal => 'Total de ce qui compte';

  @override
  String get zakatIfToday => 'Si c’était aujourd’hui : 2,5 %';

  @override
  String get zakatThresholdNow => 'Seuil du jour';

  @override
  String zakatEarlier(String day) {
    return 'Avant le $day, tous les soldes ne sont pas connus.';
  }

  @override
  String zakatDaysUnknown(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other:
          '$days jours n’ont pas de taux : ils ne commencent ni n’arrêtent une année.',
      one: '$days jour n’a pas de taux : il ne commence ni n’arrête une année.',
    );
    return '$_temp0';
  }

  @override
  String zakatFirstThreshold(String day) {
    return 'Les jours avant le $day sont comparés au premier seuil saisi.';
  }

  @override
  String zakatNoOpening(String accounts) {
    return 'Solde de départ non donné, compté à partir de zéro : $accounts.';
  }

  @override
  String get zakatCounts => 'Ce qui compte';

  @override
  String get zakatAdd => 'Ajouter hors des comptes';

  @override
  String get zakatAddNote =>
      'Or, espèces gardées ailleurs, argent prêté, dette à payer.';

  @override
  String zakatSince(String day) {
    return 'Depuis le $day';
  }

  @override
  String zakatUntil(String from, String until) {
    return 'Du $from au $until';
  }

  @override
  String get zakatOwed => 'À déduire';

  @override
  String get zakatOwned => 'S’ajoute au total';

  @override
  String get zakatSettings => 'Votre choix';

  @override
  String get zakatCountry => 'Pays du seuil';

  @override
  String zakatThresholdFrom(String day) {
    return 'Seuil à partir du $day';
  }

  @override
  String get zakatAddThreshold => 'Ajouter un seuil';

  @override
  String get zakatFirstDay => 'Premier jour';

  @override
  String get zakatSource => 'Son origine';

  @override
  String get zakatItem => 'Hors des comptes';

  @override
  String get zakatNewFrom => 'Ce montant compte à partir du';

  @override
  String get zakatNewFromNote => 'Les jours d’avant gardent l’ancien montant.';

  @override
  String get zakatStop => 'Ne compte plus';

  @override
  String zakatStopped(String name) {
    return '« $name » comptait jusqu’à hier.';
  }

  @override
  String get zakatDeleted => 'Supprimé, pour les jours passés aussi.';

  @override
  String get zakatRule => 'Sous le seuil en cours d’année';

  @override
  String get zakatRuleAgain => 'L’année s’arrête';

  @override
  String get zakatRuleAgainNote =>
      'Une autre commence quand le total est de retour.';

  @override
  String get zakatRuleEnds => 'L’année continue';

  @override
  String get zakatRuleEndsNote =>
      'Seuls le premier jour et le dernier comptent.';

  @override
  String get zakatStart => 'Début de l’année';

  @override
  String get zakatStartFound => 'Trouvé par le calcul';

  @override
  String zakatStartTyped(String day) {
    return '$day, indiqué par vous';
  }

  @override
  String get zakatStartClear => 'Laisser le calcul le trouver';

  @override
  String get zakatRecords => 'Traces gardées';

  @override
  String zakatRecordOf(String day) {
    return 'Le $day';
  }

  @override
  String zakatPaid(String day) {
    return 'Payée le $day';
  }

  @override
  String get zakatNotLinked => 'Aucun paiement relié';

  @override
  String get zakatLink => 'Relier un paiement';

  @override
  String get zakatUnlink => 'Ne plus relier ce paiement';

  @override
  String get zakatLinkPick => 'Quelle opération l’a payée ?';

  @override
  String zakatLinkNone(String day) {
    return 'Aucune dépense depuis le $day.';
  }

  @override
  String get zakatRecordDelete => 'Supprimer cette trace';

  @override
  String zakatSettledDone(String day) {
    return 'L’année repart du $day, sans trace de ce qui précède.';
  }

  @override
  String get zakatSettleAll => 'Les années d’avant aussi ?';

  @override
  String zakatSettleAllBody(String day) {
    return 'L’année repart du $day. Les années complètes d’avant, qui attendent encore, ne seront plus affichées non plus.';
  }

  @override
  String zakatThresholdUnused(String country) {
    return '$country : ne s’applique pas';
  }

  @override
  String get zakatThresholdTaken => 'Remplacer l’autre seuil ?';

  @override
  String zakatThresholdTakenBody(String day) {
    return 'Pour ce pays, un seuil commence déjà le $day. Celui-ci prend sa place.';
  }

  @override
  String get zakatThresholdReplace => 'Remplacer';

  @override
  String get zakatRecordDeleted => 'Trace supprimée.';

  @override
  String zakatMaybeEarlier(String day) {
    return 'L’application ne sait pas si le seuil était déjà atteint avant le $day : l’année a pu commencer plus tôt. Si vous savez quand, le jour se change plus bas, dans « Début de l’année ».';
  }

  @override
  String safeWholeHorizon(String day) {
    return 'Compté jusqu’au $day, avec les revenus prévus d’ici là';
  }

  @override
  String get safeIncomeNoRate => 'Revenu dont le taux manque, non compté';

  @override
  String get homeInsights => 'À regarder';

  @override
  String get seriesVariableHelp =>
      'Comme l’électricité ou un salaire : indiquez un montant habituel.';

  @override
  String get reviewAnswered =>
      'Vos réponses peuvent encore changer cette semaine.';

  @override
  String get gapAccountName => 'Donnez un nom au compte';

  @override
  String get zakatGapLabel => 'Indiquez ce que c’est';

  @override
  String get safeMoves => 'Argent attendu d’ailleurs, non compté';

  @override
  String safeLasts(String day) {
    return 'Le montant par jour compte jusqu’au $day';
  }

  @override
  String get safeIncomeAdded => 'Revenus prévus, au plus bas';

  @override
  String safeThen(String day) {
    return 'Compté aussi pour le montant par jour, jusqu’au $day';
  }

  @override
  String safeThenLeft(int days) {
    return 'À répartir sur $days jours';
  }

  @override
  String get safeTodayBack => 'Dépensé aujourd’hui, part de ces jours';

  @override
  String affordMayLack(String amount, String day) {
    return 'Il peut manquer $amount d’ici au $day';
  }

  @override
  String get entryMovedOn =>
      'Rien n’a été enregistré : cette opération a changé entre-temps. Fermez-la, puis rouvrez-la.';

  @override
  String get formMovedOn =>
      'Rien n’a été enregistré : ceci a changé entre-temps. Fermez l’écran, puis rouvrez-le.';

  @override
  String affordMayReserve(String amount, String day) {
    return 'Il peut rester moins que votre réserve de $amount d’ici au $day';
  }

  @override
  String safeDaySpent(String amount) {
    return 'Calculé avec les $amount dépensés aujourd’hui';
  }

  @override
  String safeFromReserve(String amount, String reserve) {
    return 'Prend $amount sur votre réserve de $reserve';
  }

  @override
  String safeShortReserve(String amount, String reserve) {
    return 'Il manque $amount, même avec votre réserve de $reserve';
  }

  @override
  String get safeCoveredKnown => 'Ce qui est compté est couvert';

  @override
  String get horizonClearKnown => 'Assez pour ce qui est compté';

  @override
  String zakatRateOf(String currency) {
    return 'Saisir un taux : $currency';
  }

  @override
  String forgetSince(String day) {
    return 'L’application apprend depuis le $day';
  }

  @override
  String reviewAnswerOf(String name, String answer) {
    return '$name : $answer';
  }

  @override
  String homeSoonLate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rien d’autre ces jours-ci. $count paiements attendent.',
      one: 'Rien d’autre ces jours-ci. Un paiement attend.',
      zero: 'Rien à payer ces jours-ci.',
    );
    return '$_temp0';
  }

  @override
  String get horizonDearWeekKnown =>
      'Assez pour ce qui est compté si vos dépenses restent habituelles, pas si elles sont élevées';

  @override
  String get budgetKeptKnown => 'Limites tenues pour ce qui est compté';

  @override
  String get savingsNotYetLower =>
      'Pas confirmé : aucun paiement n’est encore arrivé à ce prix.';

  @override
  String get settingsMoney => 'Votre argent';

  @override
  String get settingsCurrencies => 'Devises';

  @override
  String get settingsDates => 'Rappels et dates';

  @override
  String get settingsLearned => 'Ce que l’application apprend';

  @override
  String get settingsPrivacy => 'Confidentialité';

  @override
  String get settingsData => 'Vos données';

  @override
  String get settingsWeekStart => 'Premier jour de la semaine';

  @override
  String settingsWeekStartNote(String day) {
    return '$day\nUn budget à la semaine garde le sien.';
  }

  @override
  String get insightsQuiet => 'Rien à signaler pour l’instant.';

  @override
  String insightsLearning(
    int weeks,
    int weeksNeeded,
    int purchases,
    int purchasesNeeded,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks semaines',
      one: '$weeks semaine',
    );
    String _temp1 = intl.Intl.pluralLogic(
      purchases,
      locale: localeName,
      other: '$purchases achats',
      one: '$purchases achat',
    );
    return 'L’application apprend vos dépenses habituelles : $_temp0 sur $weeksNeeded, $_temp1 sur $purchasesNeeded.';
  }

  @override
  String insightsLearningIn(
    String currency,
    int weeks,
    int weeksNeeded,
    int purchases,
    int purchasesNeeded,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks semaines',
      one: '$weeks semaine',
    );
    String _temp1 = intl.Intl.pluralLogic(
      purchases,
      locale: localeName,
      other: '$purchases achats',
      one: '$purchases achat',
    );
    return 'L’application apprend vos dépenses habituelles en $currency : $_temp0 sur $weeksNeeded, $_temp1 sur $purchasesNeeded.';
  }

  @override
  String get calendarTitle => 'Choisir un jour';

  @override
  String seriesTwice(String payee) {
    return 'Des paiements à $payee sont déjà dans vos dépenses habituelles : pendant quelques semaines, les jours à venir peuvent sembler plus serrés qu’ils ne le sont.';
  }

  @override
  String limitAboveHeld(String account, String amount) {
    return 'C’est plus que ce qu’il reste sur $account dans l’application : $amount.';
  }

  @override
  String get receiptAdd => 'Ajouter un ticket';

  @override
  String get receiptTake => 'Photographier le ticket';

  @override
  String get receiptTakeHint => 'Le papier est retrouvé tout seul';

  @override
  String get receiptNoCamera =>
      'L’appareil photo ne s’est pas ouvert. Choisissez une photo déjà faite.';

  @override
  String get receiptPick => 'Une photo déjà faite';

  @override
  String get receiptPickHint => 'Ou la capture d’écran d’une application';

  @override
  String get receiptPrivate =>
      'Tout est lu sur ce téléphone. Rien n’est envoyé.';

  @override
  String get receiptWaiting => 'En attente';

  @override
  String receiptOf(String day) {
    return 'Ajouté : $day';
  }

  @override
  String get receiptOutline => 'Le papier est là ?';

  @override
  String get receiptOutlineHint => 'Déplacez un coin s’il est mal placé.';

  @override
  String get receiptTurn => 'Tourner';

  @override
  String get receiptRead => 'Lire ce ticket';

  @override
  String get receiptRetake => 'Reprendre la photo';

  @override
  String get receiptRecut => 'Recadrer le papier';

  @override
  String get cornerTopLeft => 'Coin en haut à gauche';

  @override
  String get cornerTopRight => 'Coin en haut à droite';

  @override
  String get cornerBottomRight => 'Coin en bas à droite';

  @override
  String get cornerBottomLeft => 'Coin en bas à gauche';

  @override
  String get cornerUp => 'Vers le haut';

  @override
  String get cornerDown => 'Vers le bas';

  @override
  String get cornerLeft => 'Vers la gauche';

  @override
  String get cornerRight => 'Vers la droite';

  @override
  String get receiptTitle => 'Votre ticket';

  @override
  String get receiptReading => 'Lecture du ticket…';

  @override
  String get receiptNotOpened => 'Cette image n’a pas pu être ouverte.';

  @override
  String get receiptLocked =>
      'Le téléphone n’a pas donné la clé qui protège vos tickets. Réessayez.';

  @override
  String get receiptFailed => 'Le ticket n’a pas pu être gardé. Réessayez.';

  @override
  String get receiptAgain => 'Réessayer';

  @override
  String get receiptPhotoHidden => 'Photo cachée avec les montants';

  @override
  String get receiptPhoto => 'Photo du ticket';

  @override
  String get receiptEnlarge => 'Agrandir';

  @override
  String get receiptNoPhoto =>
      'Le ticket n’a pas pu être ouvert. Ce qui a été lu est là.';

  @override
  String get receiptUnread => 'Ce ticket n’a pas pu être lu. Écrivez le total.';

  @override
  String get receiptNoTotal => 'Le total n’a pas été trouvé. Écrivez-le.';

  @override
  String get receiptCheckTotal =>
      'Comparez le total avec le ticket avant d’enregistrer.';

  @override
  String receiptCompletes(String amount) {
    return 'Ce paiement est déjà dans vos opérations pour $amount. Il devient l’achat entier.';
  }

  @override
  String get receiptAlready => 'Déjà dans vos opérations ?';

  @override
  String receiptAlreadyAsk(String amount) {
    return 'Ce ticket de $amount ressemble à un paiement déjà noté. Touchez-le pour lui joindre le ticket.';
  }

  @override
  String receiptAlreadySame(String payee, String amount, String day) {
    return '$payee, $amount, le $day : la même dépense serait comptée deux fois.';
  }

  @override
  String get receiptPart => 'une partie du ticket';

  @override
  String get receiptOther => 'C’est une autre dépense';

  @override
  String get receiptAttached => 'Ticket joint à l’opération';

  @override
  String receiptAttachedOther(String printed, String paid) {
    return 'Ticket joint. Il dit $printed, l’opération $paid.';
  }

  @override
  String get receiptTwoWays =>
      'Ce ticket a été payé de deux façons. Quel compte pour chacune ?';

  @override
  String receiptWay(String label, String amount) {
    return '« $label » : $amount';
  }

  @override
  String get receiptWhichAccount => 'Quel compte ?';

  @override
  String get receiptWaysKept =>
      'Votre réponse est retenue pour les prochains tickets.';

  @override
  String get receiptOneWay => 'Tout sur un seul compte';

  @override
  String get receiptSplitWays => 'Répartir entre deux comptes';

  @override
  String receiptGapWay(String label, String amount) {
    return 'Quel compte pour « $label » ($amount) ?';
  }

  @override
  String receiptLines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes lues',
      one: '1 ligne lue',
    );
    return '$_temp0';
  }

  @override
  String receiptLinesUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres n’ont pas pu être lues.',
      one: 'Une autre n’a pas pu être lue.',
    );
    return '$_temp0';
  }

  @override
  String get receiptLinesHint => 'Cochez celles d’une autre catégorie.';

  @override
  String receiptMove(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Choisir la catégorie de ces $count lignes',
      one: 'Choisir la catégorie de cette ligne',
    );
    return '$_temp0';
  }

  @override
  String get receiptOnlyDiscount =>
      'Une remise seule ne fait pas une dépense. Cochez aussi l’article remisé.';

  @override
  String receiptTooMuch(String sum, String total) {
    return 'Ces lignes valent $sum, plus que le total de $total.';
  }

  @override
  String get receiptGapLines => 'Catégorie des lignes cochées';

  @override
  String get receiptGapTooMuch => 'Lignes cochées au-dessus du total';

  @override
  String receiptTax(String amount) {
    return 'Dont TVA : $amount.';
  }

  @override
  String receiptDuty(String amount) {
    return 'Timbre fiscal : $amount.';
  }

  @override
  String get receiptKeep => 'Garder la photo';

  @override
  String get receiptKept => 'Chiffrée, sur ce téléphone.';

  @override
  String get receiptNotKept =>
      'La photo sera supprimée une fois la dépense enregistrée.';

  @override
  String get receiptDiscard => 'Jeter ce ticket';

  @override
  String get receiptDiscardTitle => 'Jeter ce ticket ?';

  @override
  String get receiptDiscardBody =>
      'Le ticket et ce qui a été lu seront supprimés.';

  @override
  String get hasReceipt => 'avec ticket';

  @override
  String get settingsPhotos => 'Garder les photos et les PDF des tickets';

  @override
  String get settingsPhotosNote =>
      'Chiffrés, sur ce téléphone. Sinon, chacun est supprimé une fois la dépense enregistrée.';

  @override
  String get receiptOne => 'Ticket';

  @override
  String get receiptSee => 'Voir le ticket et ses lignes';

  @override
  String get receiptPhotoGone => 'La photo ou le PDF n’a pas été gardé.';

  @override
  String get receiptNoLines => 'Aucune ligne n’a été lue.';

  @override
  String get receiptDetach => 'Détacher ce ticket';

  @override
  String get receiptDetachTitle => 'Détacher ce ticket ?';

  @override
  String get receiptDetachBody =>
      'L’opération ne change pas. Le ticket attend de nouveau sous « Ajouter un ticket ».';

  @override
  String get receiptPhotoAway => 'La photo n’est pas sur ce téléphone.';

  @override
  String get photosStay =>
      'Les photos et les PDF des tickets ne sont pas dans le fichier : ils restent sur ce téléphone.';

  @override
  String budgetIn(String currency, String pace) {
    return 'En $currency : $pace';
  }

  @override
  String rateFar(String rate) {
    return 'Loin du taux connu : $rate. Vérifiez-le.';
  }

  @override
  String get receiptNoDay =>
      'La date n’a pas été trouvée. Vérifiez celle qui est proposée.';

  @override
  String receiptBothAsk(String payee, String amount, String day) {
    return '$payee, $amount, le $day : est-ce l’autre partie de ce ticket ?';
  }

  @override
  String get receiptBothYes => 'Oui, les deux';

  @override
  String get receiptBothNo => 'Non';

  @override
  String get receiptAttachedBoth =>
      'Ticket joint. Les deux paiements restent tels quels.';

  @override
  String get receiptPhotoLost =>
      'La photo d’un ticket n’est pas arrivée : le téléphone avait fermé l’application. Si vous en aviez pris ou choisi une, recommencez.';

  @override
  String get receiptTooLarge =>
      'Cette image est trop grande pour être lue. Photographiez le ticket avec l’application.';

  @override
  String get forWhom => 'Pour qui ?';

  @override
  String forName(String name) {
    return 'Pour $name';
  }

  @override
  String get forNobody => 'Personne en particulier';

  @override
  String get personName => 'Nom';

  @override
  String get addPerson => 'Choisir ce nom';

  @override
  String get peopleTitle => 'Pour qui';

  @override
  String get peopleEmpty =>
      'Aucun nom pour l’instant. Dans une dépense, touchez « Pour qui ? » : un enfant, un ami, vous-même. Vous verrez ici ce que vous avez payé pour chacun.';

  @override
  String get withoutName => 'Sans nom';

  @override
  String changePerson(String name) {
    return 'Modifier $name';
  }

  @override
  String get removePerson => 'Retirer ce nom';

  @override
  String removePersonTitle(String name) {
    return 'Retirer $name ?';
  }

  @override
  String removePersonBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count opérations ne porteront plus ce nom. Elles restent dans vos dépenses.',
      one: '1 opération ne portera plus ce nom. Elle reste dans vos dépenses.',
      zero: 'Aucune opération ne porte ce nom.',
    );
    return '$_temp0';
  }

  @override
  String get removeAction => 'Retirer';

  @override
  String personMergeBody(String from, String into) {
    return 'Tout ce qui est noté pour $from le sera pour $into. C’est définitif.';
  }

  @override
  String get paidForPart =>
      'Un achat réparti ne compte ici que pour sa part, sans ce qui a été remboursé.';

  @override
  String get gapEmptyPart => 'Une part n’a pas de montant';

  @override
  String get receiptNoShop => 'Le magasin n’a pas été trouvé. Écrivez-le.';

  @override
  String get receiptDiscountOwn => 'Suit l’article au-dessus.';

  @override
  String get receiptDiscountWhole =>
      'Reste dans la catégorie principale : son article n’est pas certain.';

  @override
  String get receiptFile => 'Un fichier PDF ou une image';

  @override
  String get receiptFileHint => 'Le ticket de l’application du magasin';

  @override
  String get receiptFileNotOpened =>
      'Ce fichier n’a pas pu être ouvert. Essayez avec une photo ou une capture d’écran.';

  @override
  String get receiptFileTooLarge =>
      'Ce fichier est trop lourd : 10 Mo au plus pour un PDF, 40 Mo pour une image.';

  @override
  String get receiptPdfLocked =>
      'Ce PDF demande un mot de passe. Faites-en une capture d’écran, puis choisissez-la ici.';

  @override
  String get receiptAnother => 'Choisir un autre ticket';

  @override
  String get receiptPdf => 'PDF du ticket';

  @override
  String get receiptKeepPdf => 'Garder le PDF';

  @override
  String get receiptNotKeptPdf =>
      'Le PDF sera supprimé une fois la dépense enregistrée.';

  @override
  String get receiptPdfAway => 'Le PDF n’est pas sur ce téléphone.';

  @override
  String get receiptKeptPdf => 'Chiffré, sur ce téléphone.';

  @override
  String get hijriTitle => 'Dates affichées';

  @override
  String get datesBoth => 'Les deux';

  @override
  String get datesUsual => 'Normales seulement';

  @override
  String get datesHijri => 'Hégiriennes seulement';

  @override
  String get datesHijriNote =>
      'Au-dessus des jours d’une liste. Une facture à venir et le jour choisi pour une opération gardent la date normale, celle de votre banque.';

  @override
  String wordAndDate(String word, String date) {
    return '$word, $date';
  }

  @override
  String weekdayAndDate(String weekday, String date) {
    return '$weekday $date';
  }

  @override
  String get receiptPdfNotShown => 'Ce PDF ne peut pas être affiché.';

  @override
  String get viewList => 'Liste';

  @override
  String get viewCalendar => 'Calendrier';

  @override
  String get calendarPast => 'Jusqu’à aujourd’hui';

  @override
  String get calendarComing => 'À venir';

  @override
  String get calendarOther => 'Autre chose ce jour-là';

  @override
  String calendarRounded(String currency) {
    return 'Arrondi, en $currency';
  }

  @override
  String calendarUntil(String day) {
    return 'Jusqu’au $day, ce qui est prévu est connu.';
  }

  @override
  String get calendarAdd => 'Ajouter une dépense ce jour-là';

  @override
  String get calendarNoneThen => 'Rien n’est noté ce jour-là';

  @override
  String calendarPlanned(String day) {
    return 'Prévu : $day';
  }

  @override
  String get calendarToPay => 'Encore à payer';

  @override
  String get calendarToCome => 'Encore attendu';

  @override
  String get calendarLaterOut => 'Sorties déjà notées pour plus tard';

  @override
  String get calendarLaterIn => 'Entrées déjà notées pour plus tard';

  @override
  String calendarSaidOut(String amount) {
    return 'sorties $amount';
  }

  @override
  String calendarSaidIn(String amount) {
    return 'entrées $amount';
  }

  @override
  String calendarSaidToPay(String amount) {
    return 'à payer $amount';
  }

  @override
  String calendarSaidToCome(String amount) {
    return 'attendu $amount';
  }

  @override
  String get calendarSaidOther => 'et autre chose';

  @override
  String get calendarSaidNothing => 'rien';

  @override
  String get calendarItalic => 'En italique : prévu';

  @override
  String calendarWithoutRate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count montants prévus sans taux ne sont pas comptés',
      one: 'Un montant prévu sans taux n’est pas compté',
    );
    return '$_temp0';
  }

  @override
  String calendarNothingAhead(String month) {
    return 'Rien de prévu en $month';
  }

  @override
  String draftBackOn(String day) {
    return 'Votre saisie est revenue ($day).';
  }

  @override
  String get hijriArabic => 'Mois hégiriens en arabe';

  @override
  String get hijriArabic1 => 'محرم';

  @override
  String get hijriArabic2 => 'صفر';

  @override
  String get hijriArabic3 => 'ربيع الأول';

  @override
  String get hijriArabic4 => 'ربيع الثاني';

  @override
  String get hijriArabic5 => 'جمادى الأولى';

  @override
  String get hijriArabic6 => 'جمادى الثانية';

  @override
  String get hijriArabic7 => 'رجب';

  @override
  String get hijriArabic8 => 'شعبان';

  @override
  String get hijriArabic9 => 'رمضان';

  @override
  String get hijriArabic10 => 'شوال';

  @override
  String get hijriArabic11 => 'ذو القعدة';

  @override
  String get hijriArabic12 => 'ذو الحجة';

  @override
  String calendarNothingUntil(String day) {
    return 'Rien de prévu jusqu’au $day';
  }

  @override
  String get calendarNotKnown => 'Pas encore connu';

  @override
  String get calendarSaidUnknown => 'pas encore connu';

  @override
  String get hijriOnlyZakat =>
      'Seule la page de la zakat montre alors la date hégirienne.';

  @override
  String get toReview => 'À revoir';

  @override
  String toReviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations à revoir',
      one: 'Une opération à revoir',
    );
    return '$_temp0';
  }

  @override
  String get toReviewNone => 'Plus rien à revoir.';

  @override
  String get paidByCard => 'Payé par carte';

  @override
  String get whichCard => 'Quelle carte ?';

  @override
  String get whichCardPlaces =>
      'L’application ne sait pas quels magasins acceptent une carte qui ne sert qu’à certains endroits.';

  @override
  String get cardToUse => 'un paiement par carte à faire ce mois-ci';

  @override
  String get cardToUseOr =>
      'un paiement par carte ou un retrait à faire ce mois-ci';

  @override
  String cardToUseCost(String what, String amount) {
    return '$what (sinon $amount de frais)';
  }

  @override
  String paysThatDay(String amount) {
    return 'paie encore $amount ce jour-là';
  }

  @override
  String get closedThatDay => 'ne fonctionne pas ce jour-là';

  @override
  String get closedThatHoliday => 'ne fonctionne pas ce jour-là, jour férié';

  @override
  String get spentThatDay => 'plus rien à dépenser ce jour-là';

  @override
  String get nothingOnIt => 'plus rien dessus';

  @override
  String get neverPaidSuch => 'pas utilisé pour ce genre d’achat depuis un an';

  @override
  String get neverPaidThere => 'pas utilisé à cet endroit depuis un an';

  @override
  String paysLess(String amount) {
    return 'ne peut payer que $amount';
  }

  @override
  String get accountCardUse => 'Demande un paiement par carte chaque mois';

  @override
  String get accountCardUseHelp =>
      'Un rappel le 20, puis cinq jours avant la fin du mois. Payez quelques jours avant la fin : la banque peut compter le paiement le jour où elle le reçoit.';

  @override
  String get accountCashCounts => 'Un retrait compte aussi';

  @override
  String get accountCardFee => 'Ce que coûte un mois sans';

  @override
  String get accountCardFeeUnknown => 'Non indiqué';

  @override
  String cardUsedBy(String name, String day) {
    return 'Paiement par carte du mois fait : $name, $day';
  }

  @override
  String cardUsedCash(String day) {
    return 'Retrait du mois fait le $day';
  }

  @override
  String get cardUsedSaid => 'Fait ce mois-ci, vous l’avez dit';

  @override
  String get cardUsedAlready => 'Déjà fait ce mois-ci';

  @override
  String get cardUsedNot => 'Pas encore fait';

  @override
  String get cardAsk => 'Par carte ou non ?';

  @override
  String get cardYes => 'Par carte';

  @override
  String get cardNo => 'Pas par carte';

  @override
  String cardYesOf(String name, String amount) {
    return 'Par carte : $name, $amount';
  }

  @override
  String cardNoOf(String name, String amount) {
    return 'Pas par carte : $name, $amount';
  }

  @override
  String get cardSaidYes => 'Noté : payé par carte';

  @override
  String get cardSaidNo => 'Noté : pas par carte';

  @override
  String get cardSaidDone => 'Noté : fait ce mois-ci';

  @override
  String reminderCardNone(String month) {
    return 'Aucun paiement par carte noté en $month.';
  }

  @override
  String reminderCardNoneOr(String month) {
    return 'Aucun paiement par carte ni retrait noté en $month.';
  }

  @override
  String get reminderCardUnsure =>
      'L’un des paiements du mois était-il par carte ?';

  @override
  String reminderCardCost(String amount) {
    return 'Sinon, $amount de frais.';
  }

  @override
  String get reminderKindCard => 'Carte à utiliser chaque mois';

  @override
  String paidByCardWhy(String account) {
    return '$account compte les paiements par carte du mois.';
  }

  @override
  String get toReviewMark => 'à revoir';

  @override
  String get reminderKindCardNote =>
      'À partir du vingt du mois, puis quelques jours avant la fin, tant qu’aucun paiement n’est noté';

  @override
  String get saveByCard => 'payé par carte';

  @override
  String get saveNotByCard => 'pas payé par carte';

  @override
  String get kindLoan => 'Prêt';

  @override
  String get loanGive => 'Je donne';

  @override
  String get loanReceive => 'Je reçois';

  @override
  String get loanGiveAsk => 'À qui ?';

  @override
  String get loanReceiveAsk => 'De qui ?';

  @override
  String loanTo(String name) {
    return 'À $name';
  }

  @override
  String loanFrom(String name) {
    return 'De $name';
  }

  @override
  String get gapPerson => 'Choisissez une personne';

  @override
  String loanOwed(String side, String name, String amount) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'them': '$name vous doit $amount',
      'you': 'Vous devez $amount à $name',
      'other': 'Rien n’est dû entre vous et $name',
    });
    return '$_temp0';
  }

  @override
  String loanBefore(String side, String name, String amount) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'them': 'Avant : $name vous doit $amount',
      'you': 'Avant : vous devez $amount à $name',
      'other': 'Avant : rien n’est dû entre vous et $name',
    });
    return '$_temp0';
  }

  @override
  String loanAfter(String side, String name, String amount) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'them': 'Après : $name vous doit $amount',
      'you': 'Après : vous devez $amount à $name',
      'other': 'Après : rien n’est dû entre vous et $name',
    });
    return '$_temp0';
  }

  @override
  String loanNow(String side, String name, String amount) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'them': '$name vous doit maintenant $amount',
      'you': 'Vous devez maintenant $amount à $name',
      'other': 'Rien n’est dû maintenant entre vous et $name',
    });
    return '$_temp0';
  }

  @override
  String loanWay(String way) {
    String _temp0 = intl.Intl.selectLogic(way, {
      'lent': 'prêté',
      'cameBack': 'vous a rendu',
      'borrowed': 'emprunté',
      'other': 'vous avez rendu',
    });
    return '$_temp0';
  }

  @override
  String get loanMade => 'C’est un prêt';

  @override
  String get loanUnmade => 'Ce n’est plus un prêt';

  @override
  String get loanRefused => 'Cette opération ne peut pas devenir un prêt';

  @override
  String loanBar(String why) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'repayment': 'Ce ne peut pas être un prêt : un remboursement est lié à cette opération.',
      'bill':
          'Ce ne peut pas être un prêt : cette opération paie une échéance.',
      'covered':
          'Ce ne peut pas être un prêt : un autre compte en a payé une part.',
      'fee': 'Ce ne peut pas être un prêt : il y a des frais.',
      'zakat':
          'Ce ne peut pas être un prêt : cette opération a payé une zakat.',
      'counted':
          'Ce ne peut pas être un prêt : cela vient d’un comptage des espèces.',
      'other': 'Ce ne peut pas être un prêt : c’est de l’argent dont la date est passée.',
    });
    return '$_temp0';
  }

  @override
  String get loansTitle => 'Prêts et emprunts';

  @override
  String get loanNew => 'Nouveau prêt';

  @override
  String get loansEmpty =>
      'Notez ici l’argent que vous prêtez ou empruntez, et ce qui revient';

  @override
  String get loansHelp =>
      'Un prêt n’est ni une dépense ni un revenu. Il change seulement le solde de son compte.';

  @override
  String loansOwedYou(String amount) {
    return 'On vous doit $amount';
  }

  @override
  String loansYouOwe(String amount) {
    return 'Vous devez $amount';
  }

  @override
  String get loansNone => 'Rien n’est dû';

  @override
  String loansSettled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes avec qui rien n’est dû',
      one: '1 personne avec qui rien n’est dû',
    );
    return '$_temp0';
  }

  @override
  String loanSide(String side) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'them': 'vous doit',
      'you': 'vous lui devez',
      'other': 'rien n’est dû',
    });
    return '$_temp0';
  }

  @override
  String loanGivenSum(String amount) {
    return 'donné $amount';
  }

  @override
  String loanReceivedSum(String amount) {
    return 'reçu $amount';
  }

  @override
  String loanBeforeSum(String amount) {
    return 'dû avant l’application : $amount';
  }

  @override
  String loanExpected(String side, String name, String amount) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'them': 'Avec ce qui est prévu, $name vous devra $amount',
      'you': 'Avec ce qui est prévu, vous devrez $amount à $name',
      'other': 'Avec ce qui est prévu, rien ne sera dû entre vous et $name',
    });
    return '$_temp0';
  }

  @override
  String get loanSettle => 'Tout est réglé';

  @override
  String loanSettleAsk(String name) {
    return 'Tout est réglé avec $name ?';
  }

  @override
  String loanSettleBody(String side, String name, String amount) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'them':
          '$name ne vous devra plus $amount. Aucun compte ne change : ce n’est ni une dépense ni un revenu.',
      'other':
          'Vous ne devrez plus $amount à $name. Aucun compte ne change : ce n’est ni une dépense ni un revenu.',
    });
    return '$_temp0';
  }

  @override
  String loanSettledNow(String name) {
    return 'Rien n’est plus dû entre vous et $name';
  }

  @override
  String loanComing(String day) {
    return 'Un mouvement est prévu le $day : rien ne se règle avant.';
  }

  @override
  String get loanWasGift => 'C’était un cadeau';

  @override
  String get loanGiftAsk => 'Ce qui était un cadeau';

  @override
  String loanGiftDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ce sont des cadeaux maintenant',
      one: 'C’est un cadeau maintenant',
    );
    return '$_temp0';
  }

  @override
  String get loanGifts => 'Donné en cadeau';

  @override
  String get loanStart => 'Dû avant l’application';

  @override
  String get loanStartHelp =>
      'Pour ce qui a été prêté ou emprunté avant que vous ne notiez vos comptes ici. Aucun compte ne change.';

  @override
  String get loanStartThem => 'On me devait';

  @override
  String get loanStartYou => 'Je devais';

  @override
  String get loanStartWho => 'Personne';

  @override
  String get loanStartAmount => 'Montant';

  @override
  String get loanStartDay => 'Jour';

  @override
  String loanTakeBack(String what) {
    return 'Annuler : $what';
  }

  @override
  String get loanTakenBack => 'C’est annulé';

  @override
  String get loanTrail => 'Détail';

  @override
  String loanLine(String way) {
    String _temp0 = intl.Intl.selectLogic(way, {
      'lent': 'Prêté',
      'cameBack': 'Vous a rendu',
      'borrowed': 'Emprunté',
      'givenBack': 'Vous avez rendu',
      'start': 'Dû avant l’application',
      'other': 'Réglé',
    });
    return '$_temp0';
  }

  @override
  String loanPair(String isBack, String day) {
    String _temp0 = intl.Intl.selectLogic(isBack, {
      'true': 'solde celui du $day',
      'other': 'soldé le $day',
    });
    return '$_temp0';
  }

  @override
  String get loanGone => 'Il n’y a plus rien ici';

  @override
  String foundLoans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prêts ou retours ne sont pas comptés dans la somme',
      one: '1 prêt ou retour n’est pas compté dans la somme',
    );
    return '$_temp0';
  }

  @override
  String personInLoans(String name) {
    return '$name est dans vos prêts et emprunts : ce nom ne peut pas être retiré. Vous pouvez le changer.';
  }

  @override
  String get peopleHelp =>
      'Ce que vous avez noté pour chacun. Qui doit de l’argent à qui est dans « Prêts et emprunts », sur la page des comptes.';

  @override
  String get gapLoan => 'Choisissez un prêt';

  @override
  String get loanStartDone => 'C’est noté';

  @override
  String loanGiftMonths(int count, String months) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ce seront des dépenses, chacune dans son mois : $months.',
      one: 'Ce sera une dépense, à son jour. Ce mois change : $months.',
    );
    return '$_temp0';
  }

  @override
  String get loanNoGift =>
      'Une partie de ce qui a été prêté n’est déjà plus due : ce n’est plus un cadeau entier. Ce qui reste peut être réglé.';

  @override
  String get loanGiftMany =>
      'Ils ne peuvent pas être tous des cadeaux. Décochez-en au moins un.';

  @override
  String get eventsTitle => 'Événements';

  @override
  String get eventsOpenHelp =>
      'Un voyage, une fête, un déménagement : ce que chacun coûte';

  @override
  String get eventsEmpty => 'Aucun événement';

  @override
  String get eventsHelp =>
      'Un événement réunit les dépenses d’un voyage, d’une fête ou d’un déménagement, et dit ce qu’il a coûté. Il est proposé pour les nouvelles dépenses de ses dates.';

  @override
  String get eventsNow => 'En cours';

  @override
  String get eventsAhead => 'À venir';

  @override
  String get eventsOver => 'Terminés';

  @override
  String get eventNew => 'Nouvel événement';

  @override
  String get eventChange => 'Modifier l’événement';

  @override
  String get eventDelete => 'Supprimer l’événement';

  @override
  String get eventDeleted => 'Événement supprimé. Ses dépenses restent.';

  @override
  String get eventSaved => 'Événement enregistré';

  @override
  String get eventGone => 'Cet événement n’est plus là';

  @override
  String get eventTrip => 'Voyage';

  @override
  String get eventParty => 'Fête';

  @override
  String get eventMove => 'Déménagement';

  @override
  String get eventOther => 'Autre';

  @override
  String get eventName => 'Nom';

  @override
  String get gapEventName => 'Donnez un nom à l’événement';

  @override
  String get eventFirst => 'Premier jour';

  @override
  String get gapEventFirst => 'Choisissez le premier jour';

  @override
  String get eventLast => 'Dernier jour';

  @override
  String get gapEventLast => 'Choisissez le dernier jour';

  @override
  String get eventCurrency => 'Devise du total';

  @override
  String get eventPlanned => 'Montant prévu';

  @override
  String get eventPlannedNone => 'Aucun';

  @override
  String get eventPlannedHelp =>
      'Il est facultatif. Il n’est pas mis de côté : ce que vous pouvez dépenser n’en tient pas compte.';

  @override
  String get eventPropose => 'Le proposer pour les dépenses de ses dates';

  @override
  String get eventProposeHelp =>
      'À couper pour une fête ou un déménagement où les courses de tous les jours continuent.';

  @override
  String eventDay(int day, int days) {
    return 'Jour $day sur $days';
  }

  @override
  String eventOf(String planned) {
    return 'sur $planned prévus';
  }

  @override
  String get eventSpent => 'Dépensé';

  @override
  String get eventSpentAbout => 'Dépensé, environ';

  @override
  String eventAbove(String amount) {
    return '$amount de plus que prévu';
  }

  @override
  String eventLeftPerDay(String left, String perDay, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Reste $left, soit $perDay par jour pendant $days jours',
      one: 'Reste $left pour le dernier jour',
    );
    return '$_temp0';
  }

  @override
  String eventComing(String amount) {
    return 'À venir : $amount';
  }

  @override
  String get tickAll => 'Tout cocher';

  @override
  String get untickAll => 'Tout décocher';

  @override
  String get eventPaid => 'Payé en';

  @override
  String eventRate(String rate) {
    return 'à $rate';
  }

  @override
  String get eventRates => 'à plusieurs taux';

  @override
  String get eventWhere => 'Où c’est parti';

  @override
  String get eventExpenses => 'Ses dépenses';

  @override
  String get eventNoExpense => 'Aucune dépense dans cet événement';

  @override
  String get eventOutOfUsual => 'Laisser hors des dépenses habituelles';

  @override
  String get eventOutOfUsualHelp =>
      'Ses dépenses comptent à part, sans que leur marque change.';

  @override
  String get eventAgain => 'Refaire un événement semblable';

  @override
  String eventLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dépenses de ces dates ne sont dans aucun événement',
      one: '1 dépense de ces dates n’est dans aucun événement',
    );
    return '$_temp0';
  }

  @override
  String get eventLeftOutHelp => 'Choisir celles à ajouter';

  @override
  String get eventGather => 'Ajouter des dépenses';

  @override
  String eventGatherHelp(String name) {
    return 'Cochez ce qui fait partie de « $name ».';
  }

  @override
  String get eventIsOfIt => 'Fait partie de l’événement';

  @override
  String eventAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ajouter $count dépenses',
      one: 'Ajouter 1 dépense',
    );
    return '$_temp0';
  }

  @override
  String get gapEventExpense => 'Cochez au moins une dépense';

  @override
  String eventGathered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dépenses ajoutées',
      one: '1 dépense ajoutée',
      zero: 'Rien n’a changé',
    );
    return '$_temp0';
  }

  @override
  String get eventNoneLeftOut =>
      'Toutes les dépenses de ces dates sont déjà dans un événement';

  @override
  String get eventIn => 'Événement';

  @override
  String get eventProposed =>
      'Proposé car la date est dans l’événement. Touchez la croix pour l’enlever.';

  @override
  String get insightsStays => 'Un séjour à réunir';

  @override
  String get insightsStaysHelp =>
      'Des dépenses rapprochées dans une autre devise que la vôtre, qui pourraient former un événement.';

  @override
  String insightStay(String currency, String day, int count) {
    return 'Vous payez en $currency depuis le $day : $count dépenses. Les réunir dans un événement ?';
  }

  @override
  String insightStayOver(
    String currency,
    String first,
    String last,
    int count,
  ) {
    return 'Vous avez payé en $currency du $first au $last : $count dépenses. Les réunir dans un événement ?';
  }

  @override
  String get insightStayAction => 'Créer l’événement';

  @override
  String saveInEvent(String name) {
    return 'dans « $name »';
  }

  @override
  String get correctionWhy =>
      'Corrige seulement le solde du compte : ni dépensé, ni gagné. Choisissez une catégorie si vous savez ce que c’était.';

  @override
  String formerSaid(String what) {
    return 'Dans l’autre application : $what';
  }

  @override
  String get monthUnexplained => 'Non expliqué';

  @override
  String foundCorrections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count corrections de solde ne sont pas comptées dans la somme',
      one: '1 correction de solde n’est pas comptée dans la somme',
    );
    return '$_temp0';
  }

  @override
  String get movingTitle => 'Venir d’une autre application';

  @override
  String get movingNote => 'Votre historique de Money Manager';

  @override
  String get movingHow =>
      'Dans Money Manager, ouvrez la sauvegarde dans les réglages et gardez le fichier sur ce téléphone. Son nom finit par .mmbak.';

  @override
  String get movingPick => 'Choisir le fichier';

  @override
  String get movingPickOther => 'Choisir un autre fichier';

  @override
  String get movingKept =>
      'Vos réponses de la dernière fois sont gardées : elles reviennent avec le fichier.';

  @override
  String get movingReading => 'Lecture du fichier…';

  @override
  String get movingNoOwner => 'Ajoutez d’abord votre premier compte.';

  @override
  String get movingOther =>
      'Ce fichier n’est pas une sauvegarde de Money Manager.';

  @override
  String get movingTooLarge => 'Ce fichier est trop grand pour être lu.';

  @override
  String get movingBroken =>
      'Ce fichier est abîmé. Refaites la sauvegarde dans Money Manager.';

  @override
  String get movingTooSlow => 'Ce fichier prend trop de temps à lire.';

  @override
  String get movingNotRead => 'Le téléphone n’a pas donné ce fichier.';

  @override
  String movingPeriod(int count, String first, String last) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString lignes',
      one: 'Une ligne',
    );
    return '$_temp0, du $first au $last';
  }

  @override
  String get movingHubHelp =>
      'Tout a déjà une réponse. Ouvrez ce que vous voulez changer.';

  @override
  String movingLooks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count à regarder',
      one: 'Une à regarder',
      zero: 'Rien à regarder',
    );
    return '$_temp0';
  }

  @override
  String movingChosen(int chosen, int count) {
    return '$chosen sur $count';
  }

  @override
  String movingAccountIs(String name) {
    return 'Votre compte « $name »';
  }

  @override
  String get movingAccountNew => 'Nouveau compte';

  @override
  String get movingAccountsHelp =>
      'Un compte du même nom et de la même devise est le même. Ce que le fichier dit remplace ce que vous aviez mis dessus ici.';

  @override
  String get movingLookFirst => 'À regarder d’abord';

  @override
  String get movingAllSeen => 'Tout est juste';

  @override
  String movingToNew(String name) {
    return 'Nouvelle catégorie : $name';
  }

  @override
  String get movingToMine => 'Une de mes catégories';

  @override
  String get movingToLoans => 'Prêts et emprunts';

  @override
  String movingToSomeone(String name) {
    return 'Dépensé pour $name';
  }

  @override
  String get movingToSomebody => 'Dépensé pour quelqu’un';

  @override
  String get movingToCorrection => 'Correction d’un solde';

  @override
  String get movingLikeCategory => 'Comme toute la catégorie';

  @override
  String get movingTextsHelp => 'Touchez un texte pour l’envoyer ailleurs.';

  @override
  String get movingNoText => 'Sans texte';

  @override
  String get movingOut => 'Dépenses';

  @override
  String get movingIn => 'Revenus';

  @override
  String get movingPeopleHelp =>
      'Un prêt n’est ni une dépense ni un revenu. Chacun est réglé, sauf ceux que vous marquez encore dus.';

  @override
  String movingAlike(String one, String other) {
    return '$one et $other : la même personne ?';
  }

  @override
  String get movingSame => 'La même';

  @override
  String get movingTwo => 'Deux personnes';

  @override
  String get movingWho => 'Avec qui ?';

  @override
  String get movingStillOwed => 'Encore dû';

  @override
  String get movingSettled => 'Réglé';

  @override
  String get movingPartSettled => 'Une partie est déjà réglée';

  @override
  String get movingPartSettledMore =>
      'Une partie est réglée. Touchez ici pour la compter aussi.';

  @override
  String get movingRename => 'Changer le nom';

  @override
  String get movingPersonHere =>
      'Cette personne existe déjà ici. Changez son nom dans « Pour qui », et il changera ici aussi.';

  @override
  String get movingPeopleHere =>
      'Plusieurs de ces personnes existent déjà ici. Réunissez-les d’abord dans « Pour qui ».';

  @override
  String get movingSomebody => 'Quelqu’un';

  @override
  String get movingNobody => 'Aucun prêt dans ce fichier.';

  @override
  String get movingGifts => 'Cadeaux';

  @override
  String get movingGiftsHelp =>
      'Cochez ce qui était un cadeau, et non un prêt. Un cadeau reçu est un revenu, un cadeau fait est une dépense.';

  @override
  String get movingGiftsHelpClean =>
      'Ce qui est coché était un cadeau, et non un prêt : il ne compte pas dans ce qui est dû.';

  @override
  String get movingGiftsLeft =>
      'Un cadeau sur un compte que vous ne reprenez pas n’est écrit nulle part : il ne compte pas dans ce qui est dû, c’est tout.';

  @override
  String get movingEvents => 'Événements';

  @override
  String get movingEventsHelp =>
      'Cochez ce qui devient un événement : ses dépenses restent dans leurs catégories et sont comptées à part.';

  @override
  String movingSpan(String first, String last) {
    return '$first – $last';
  }

  @override
  String get movingDoubles => 'Doublons possibles';

  @override
  String get movingDoublesHelp =>
      'Cochez ce qui est là deux fois : le solde ne change pas, mais ce n’est plus compté comme dépensé ou reçu.';

  @override
  String get movingDoubleSame => 'Deux fois la même ligne';

  @override
  String get movingDoubleMoved => 'Aussi un virement entre vos comptes';

  @override
  String get movingRepeats => 'Ce qui revient';

  @override
  String get movingRepeatsHelp =>
      'Cochez ce qui continue. Le reste ne sera pas attendu.';

  @override
  String get movingRepeatHere => 'Vous l’avez déjà ici';

  @override
  String get movingRepeatPace =>
      'Son rythme n’est pas connu : ajoutez-le vous-même après.';

  @override
  String get movingRepeatOther =>
      'Il n’a pas pu être lu : ajoutez-le vous-même après.';

  @override
  String get movingHabits => 'Vos habitudes';

  @override
  String movingHabitsSince(String day) {
    return 'Apprises depuis le $day';
  }

  @override
  String get movingHabitsAll => 'Apprises de tout l’historique';

  @override
  String get movingHabitsHelp =>
      'Ce qui est plus ancien reste dans l’historique, mais ne dit rien de ce que vous dépensez d’habitude : avant un déménagement, par exemple.';

  @override
  String get movingHabitsPick => 'Choisir le jour';

  @override
  String get movingLeftOut => 'Ce qui reste dehors';

  @override
  String get movingLeftNone => 'Tout vient : rien ne reste dehors.';

  @override
  String get movingLeftZero => 'Montant de zéro';

  @override
  String get movingLeftToCome => 'Pas encore arrivé';

  @override
  String get movingLeftSame => 'Virement d’un compte vers lui-même';

  @override
  String get movingLeftSide => 'Virement dont l’autre compte manque';

  @override
  String get movingLeftUnread => 'Ligne qui n’a pas pu être lue';

  @override
  String get movingLeftLarge => 'Montant trop grand';

  @override
  String get movingCheck => 'Vérifier';

  @override
  String get movingCheckTitle => 'Avant d’importer';

  @override
  String get movingCheckAgain =>
      'Vos données ont changé entre-temps. Vérifiez encore, puis importez.';

  @override
  String movingCounted(String amount) {
    return 'Corrigé de $amount';
  }

  @override
  String get movingNotInFile =>
      'Pas dans le fichier : revient à son solde de départ';

  @override
  String get movingAsFile => 'Comme dans le fichier';

  @override
  String get movingHere => 'Ce que vous avez mis ici';

  @override
  String get movingHereNone => 'Aucune opération ici : rien ne sera enlevé.';

  @override
  String movingHereGoes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString opérations d’ici seront enlevées : Money Manager a raison.',
      one: 'Une opération d’ici sera enlevée : Money Manager a raison.',
    );
    return '$_temp0';
  }

  @override
  String get movingHereOnce =>
      'Aussi dans le fichier : tickets et noms passent sur la ligne du fichier.';

  @override
  String get movingHereSeveral =>
      'Plusieurs lignes du fichier se ressemblent : rien ne passe dessus.';

  @override
  String get movingHereNever =>
      'Pas dans le fichier : ajoutez-les là-bas d’abord, ou remettez-les après.';

  @override
  String movingLoses(String what) {
    return 'Perd : $what';
  }

  @override
  String get movingLossRating => 'votre avis';

  @override
  String get movingLossZakat => 'son lien avec la zakat';

  @override
  String get movingLossCover => 'sa part payée par un autre compte';

  @override
  String get movingLossFee => 'ses frais';

  @override
  String get movingLossRepayment => 'son remboursement';

  @override
  String get movingLossReceipt => 'son ticket';

  @override
  String get movingBackupFirst => 'Faites d’abord une sauvegarde';

  @override
  String get movingBackupWhy =>
      'Gardez une sauvegarde de ce téléphone avant : c’est le retour en arrière le plus sûr.';

  @override
  String get movingDo => 'Importer';

  @override
  String get movingAsk => 'Importer tout l’historique ?';

  @override
  String movingAskBody(int rows) {
    final intl.NumberFormat rowsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String rowsString = rowsNumberFormat.format(rows);

    String _temp0 = intl.Intl.pluralLogic(
      rows,
      locale: localeName,
      other: '$rowsString opérations viennent',
      one: 'Une opération vient',
      zero: 'Aucune opération ne vient',
    );
    return '$_temp0 du fichier.';
  }

  @override
  String movingWorking(int done, int all) {
    return '$done opérations sur $all';
  }

  @override
  String get movingChecking => 'Vérification des soldes…';

  @override
  String get movingThere =>
      'Un historique est déjà importé. Annulez-le avant d’en importer un autre.';

  @override
  String get movingFailed => 'Rien n’a été importé. Réessayez.';

  @override
  String movingDone(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString opérations importées',
      one: 'Une opération importée',
      zero: 'Aucune opération importée',
    );
    return '$_temp0';
  }

  @override
  String movingDoneFrom(String name, String day) {
    return '$name, importé le $day';
  }

  @override
  String movingDoneOf(String first, String last) {
    return 'Du $first au $last';
  }

  @override
  String movingDoneNew(int accounts, int categories) {
    String _temp0 = intl.Intl.pluralLogic(
      accounts,
      locale: localeName,
      other: '$accounts nouveaux comptes',
      one: 'Un nouveau compte',
      zero: 'Aucun nouveau compte',
    );
    String _temp1 = intl.Intl.pluralLogic(
      categories,
      locale: localeName,
      other: '$categories nouvelles catégories',
      one: 'une nouvelle catégorie',
      zero: 'aucune nouvelle catégorie',
    );
    return '$_temp0 et $_temp1';
  }

  @override
  String movingDoneOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString lignes sont restées dehors',
      one: 'Une ligne est restée dehors',
      zero: 'Rien n’est resté dehors',
    );
    return '$_temp0';
  }

  @override
  String get movingDoneHelp =>
      'Pendant deux semaines, notez dans les deux applications et comparez les soldes. S’ils sont égaux, vous pouvez quitter l’autre.';

  @override
  String get movingTaken => 'Ce qui a été enlevé d’ici';

  @override
  String get movingTakenHelp =>
      'Touchez une opération pour la remettre : le solde change avec elle.';

  @override
  String get movingBack => 'Remettre cette opération ?';

  @override
  String get movingBackBody =>
      'Le solde de son compte changera d’autant : il ne sera plus celui de Money Manager.';

  @override
  String get movingBackDo => 'Remettre';

  @override
  String get movingBackDone => 'Opération remise';

  @override
  String get movingUndo => 'Annuler l’import';

  @override
  String get movingUndoAsk => 'Annuler tout l’import ?';

  @override
  String get movingUndoBody =>
      'Ce qui est venu du fichier part, avec ce que vous y avez changé depuis. Ce qui avait été enlevé revient. Ce que vous avez ajouté depuis reste.';

  @override
  String get movingUndoing => 'Annulation de l’import…';

  @override
  String get movingUndone => 'L’import est annulé';

  @override
  String get movingHeld =>
      'Un relevé importé après repose sur cet historique. Annulez d’abord ce relevé.';

  @override
  String get movingUndoFailed => 'Rien n’a été annulé. Réessayez.';

  @override
  String get movingRight => 'C’est juste';

  @override
  String get movingTickAll => 'Tout cocher';

  @override
  String get movingTickNone => 'Tout décocher';

  @override
  String movingDoneBoth(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString opérations étaient dans les deux applications',
      one: 'Une opération était dans les deux applications',
    );
    return '$_temp0';
  }

  @override
  String movingOwesYou(String amount) {
    return 'vous doit $amount';
  }

  @override
  String movingYouOwe(String amount) {
    return 'vous devez $amount';
  }

  @override
  String get movingClosed => 'Fermé';

  @override
  String get movingNoCategories => 'Aucune catégorie dans ce fichier.';

  @override
  String get movingNoGifts => 'Aucun cadeau repéré.';

  @override
  String get movingNoEvents => 'Aucun événement repéré.';

  @override
  String get movingNoDoubles => 'Aucun doublon repéré.';

  @override
  String get movingNoRepeats => 'Rien ne revient dans ce fichier.';

  @override
  String movingTarget(String name) {
    return 'Où va « $name » ?';
  }

  @override
  String movingWhichAccount(String name) {
    return 'Quel compte est « $name » ?';
  }

  @override
  String get movingUnnamedPeople => 'Prêts sans nom';

  @override
  String get movingPeople => 'Personnes';

  @override
  String movingBecomes(String name) {
    return 'Devient : $name';
  }

  @override
  String get movingUndoneLost =>
      'L’import est annulé. Ce qui a été confirmé, compté ou réglé depuis est à refaire.';

  @override
  String get movingNothing => 'Rien à importer dans ce fichier';

  @override
  String get movingHabitsFrom => 'À partir d’un jour';

  @override
  String movingAccountsNew(int count, int fresh) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comptes',
      one: 'Un compte',
      zero: 'Aucun compte',
    );
    String _temp1 = intl.Intl.pluralLogic(
      fresh,
      locale: localeName,
      other: '$fresh nouveaux',
      one: 'un nouveau',
      zero: 'aucun nouveau',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String movingCategories(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString catégories',
      one: 'Une catégorie',
      zero: 'Aucune catégorie',
    );
    return '$_temp0';
  }

  @override
  String movingLoans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prêts',
      one: 'Un prêt',
      zero: 'Aucun prêt',
    );
    return '$_temp0';
  }

  @override
  String movingLines(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString lignes',
      one: 'Une ligne',
      zero: 'Aucune ligne',
    );
    return '$_temp0';
  }

  @override
  String get movingSeparate => 'Ce sont plusieurs personnes';

  @override
  String get movingRepeatLoan => 'C’est un prêt : ajoutez-le vous-même après.';

  @override
  String get movingBalances => 'Le solde de chaque compte';

  @override
  String get movingBalancesHelp =>
      'Comparez avec votre banque. Touchez un compte pour taper son vrai solde.';

  @override
  String get movingReal => 'Le vrai solde de ce compte';

  @override
  String movingUnbalanced(String name, String found, String expected) {
    return 'Rien n’a été importé. Le solde de $name serait $found, et le fichier dit $expected.';
  }

  @override
  String get checksTitle => 'Vérifier les comptes';

  @override
  String get checksHelp =>
      'Comparez ce que dit l’application avec votre banque ou votre porte-monnaie.';

  @override
  String get checksAllDone => 'Tous vos comptes sont vérifiés ce mois-ci.';

  @override
  String checksToDo(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString comptes à vérifier',
      one: '$countString compte à vérifier',
    );
    return '$_temp0';
  }

  @override
  String get checksDone => 'Vérifiés';

  @override
  String get checksStill => 'Rien à vérifier';

  @override
  String checksOthers(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'et $countString autres',
      one: 'et $countString autre',
    );
    return '$_temp0';
  }

  @override
  String checkedOn(String day) {
    return 'Vérifié le $day';
  }

  @override
  String get checkedNever => 'Jamais vérifié';

  @override
  String get checksCardSwitch => 'Sur l’accueil';

  @override
  String checksCardNote(int day) {
    return 'Chaque mois à partir du $day, tant qu’un compte est à vérifier';
  }

  @override
  String get checksPutOff => 'Pas ce mois-ci';

  @override
  String get checksIsPutOff => 'C’est mis de côté jusqu’au mois prochain.';

  @override
  String get checksResume => 'Reprendre ce mois-ci';

  @override
  String checkAsk(String amount) {
    return 'L’application dit $amount. Et votre banque ?';
  }

  @override
  String checkAskCash(String amount) {
    return 'L’application dit $amount. Et votre porte-monnaie ?';
  }

  @override
  String checkConfirms(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString opérations seront confirmées.',
      one: 'Une opération sera confirmée.',
    );
    return '$_temp0';
  }

  @override
  String get checkSame => 'C’est pareil';

  @override
  String get checkOther => 'Autre montant';

  @override
  String checkDone(String account) {
    return '$account est vérifié';
  }

  @override
  String get checkOpenAccount => 'Ouvrir le compte';

  @override
  String get checkBelowZero =>
      'Un porte-monnaie ne peut pas être sous zéro : une opération manque ou est en trop.';

  @override
  String get unexplainedNote => 'Noter l’écart comme « non expliqué »';

  @override
  String get unexplainedAsk => 'Noter cet écart ?';

  @override
  String get unexplainedYes => 'Noter';

  @override
  String get unexplainedDone => 'L’écart est noté.';

  @override
  String get unexplainedAsked =>
      'Cet écart pourra être noté une fois donnés les montants à vérifier : ils peuvent l’expliquer.';

  @override
  String get unexplainedWaits =>
      'Cet écart pourra être noté une fois connu le taux des opérations qui n’en ont pas encore : elles peuvent l’expliquer.';

  @override
  String get unexplainedEstimated =>
      'Cet écart pourra être noté une fois corrigés ou décochés les montants estimés : ils peuvent l’expliquer.';

  @override
  String statementHeldAsk(String account, String day) {
    return '$account : l’écart non expliqué du $day était-il cette opération ?';
  }

  @override
  String statementHeldBody(String gap, String left) {
    return 'Cet écart de $gap deviendra $left, et le relevé confirmera l’opération.';
  }

  @override
  String get statementHeldYes => 'Oui, c’était elle';

  @override
  String get reminderKindAccounts => 'Comptes à vérifier';

  @override
  String reminderKindAccountsNote(int day) {
    return 'Une fois par mois, à partir du $day. Le rappel ne dit ni nom ni montant.';
  }

  @override
  String get reminderAccounts => 'Vérifiez vos comptes';

  @override
  String get reminderAccountsBody =>
      'L’application dit-elle la même chose que votre banque ?';

  @override
  String get pricesTitle => 'Prix payés';

  @override
  String get pricesReceived => 'Montants reçus';

  @override
  String priceSince(String day) {
    return 'Depuis le $day';
  }

  @override
  String priceMore(String amount, String share) {
    return '$amount de plus ($share)';
  }

  @override
  String priceLess(String amount, String share) {
    return '$amount de moins ($share)';
  }

  @override
  String priceOnce(String day) {
    return 'Une seule fois, le $day';
  }

  @override
  String get priceFound => 'avant le suivi';

  @override
  String priceRange(String least, String most, int count, String average) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Entre $least et $most sur les $countString dernières fois, $average en moyenne';
  }

  @override
  String priceYears(String last, String month, String before) {
    return '$last sur douze mois jusqu’en $month, $before les douze mois d’avant';
  }

  @override
  String pricesFound(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString paiements d’avant le suivi ont été retrouvés : même compte, même catégorie, montants proches.',
      one: 'Un paiement d’avant le suivi a été retrouvé : même compte, même catégorie, montant proche.',
    );
    return '$_temp0';
  }

  @override
  String checkAskOther(String amount) {
    return 'L’application dit $amount. Et le vrai solde ?';
  }

  @override
  String unexplainedBody(String verdict, String day) {
    return '$verdict Une opération « non expliqué » du $day sera ajoutée. Elle ne compte ni comme dépense ni comme revenu, et le relevé sera confirmé.';
  }

  @override
  String get checksNothing => 'Rien n’est à vérifier ce mois-ci.';

  @override
  String checksAsked(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString montants attendent votre réponse',
      one: '$countString montant attend votre réponse',
    );
    return '$_temp0';
  }

  @override
  String checkAmountsFirst(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString montants de ce compte attendent d’abord votre réponse.',
      one: 'Un montant de ce compte attend d’abord votre réponse.',
    );
    return '$_temp0';
  }

  @override
  String checkLaterStart(String day) {
    return 'Ce compte ne commence que le $day. Ce jour se change sur sa page.';
  }

  @override
  String get checkShowFirst =>
      'Affichez les montants pour répondre que c’est pareil.';

  @override
  String accountCountedNoMore(String day) {
    return 'ne correspond plus au comptage du $day';
  }

  @override
  String receiptByPiece(String count, String price) {
    return '$count × $price';
  }

  @override
  String receiptByKilo(String weight, String price) {
    return '$weight kg × $price/kg';
  }

  @override
  String receiptByLitre(String volume, String price) {
    return '$volume L × $price/L';
  }

  @override
  String receiptFix(String name) {
    return 'Corriger $name';
  }

  @override
  String get receiptFixTitle => 'Corriger cette ligne';

  @override
  String receiptFixPrinted(String printed, String amount) {
    return 'Lu sur le ticket : « $printed », $amount';
  }

  @override
  String get receiptFixName => 'Nom';

  @override
  String get receiptFixKept =>
      'Le nom est retenu pour les prochains tickets de ce magasin.';

  @override
  String get receiptFixPrice => 'Prix';

  @override
  String get receiptFixDiscount => 'Montant de la remise';

  @override
  String get receiptFixInEntry =>
      'Cette ligne a sa propre catégorie : son prix se change dans l’opération.';

  @override
  String get receiptFixTotalStays => 'Le total de l’opération ne change pas.';

  @override
  String get receiptFixAsRead => 'Remettre comme sur le ticket';

  @override
  String get receiptFixGapName => 'Donnez un nom à cette ligne';

  @override
  String get receiptFixGapPrice => 'Donnez un montant à cette ligne';

  @override
  String get receiptFixGapDiscount => 'Remise plus grande que l’article';

  @override
  String get receiptFixHint =>
      'Touchez une ligne pour corriger son nom ou son prix.';

  @override
  String get receiptPricesLost =>
      'Les prix que vous aviez corrigés sont de nouveau ceux du ticket : il est lu dans une autre devise.';

  @override
  String get receiptShare => 'Partager pour vérifier';

  @override
  String get receiptShareTitle => 'Partager ce ticket';

  @override
  String get receiptShareWhy =>
      'Pour faire vérifier une erreur de lecture : un seul fichier, avec la photo et le texte lu. L’application n’envoie rien : vous choisissez à qui le donner.';

  @override
  String get receiptShareLook =>
      'Regardez avant de partager : un ticket peut porter un nom, une adresse ou la fin d’un numéro de carte.';

  @override
  String get receiptSharePhoto => 'La photo';

  @override
  String get receiptShareSmaller =>
      'C’est la copie gardée, parfois plus petite que celle qui a été lue.';

  @override
  String get receiptShareText => 'Le texte lu';

  @override
  String get receiptShareHidden =>
      'Masqué avec les montants. Il sera dans le fichier.';

  @override
  String get receiptShareSend => 'Choisir à qui l’envoyer';

  @override
  String get receiptShareFailed =>
      'Le fichier n’a pas pu être partagé. Réessayez.';

  @override
  String get movingWhat =>
      'Votre historique de Money Manager vient ici, ou seulement les soldes et les prêts d’aujourd’hui : vous choisissez une fois le fichier lu. Vous vérifiez avant, et tout s’annule après.';

  @override
  String get movingDoorAsk => 'Comment commencer ici ?';

  @override
  String get movingClean => 'Nouveau départ';

  @override
  String get movingCleanHas =>
      'Chaque compte commence avec son solde d’aujourd’hui, en une seule somme. Les prêts encore dus viennent aussi.';

  @override
  String get movingCleanLacks =>
      'Aucune ancienne opération ne vient : les mois passés restent vides. Ce que vous avez mis ici reste.';

  @override
  String get movingWhole => 'Mon historique';

  @override
  String get movingWholeHas =>
      'Toutes vos opérations viennent, une fois les comptes, les noms et les catégories corrigés par vous.';

  @override
  String get movingWholeLacks =>
      'Il y a plus à vérifier, et le fichier remplace ce que vous avez mis ici avant lui.';

  @override
  String get movingDoorLater =>
      'Rien n’est définitif : l’import s’annule, et le même fichier peut revenir par l’autre chemin.';

  @override
  String get movingDoorChange => 'Touchez pour voir l’autre chemin';

  @override
  String get movingStepLists => 'Étape 1 sur 2 : les listes à corriger';

  @override
  String get movingStepRest => 'Étape 2 sur 2 : le reste';

  @override
  String get movingSeveral => 'En choisir plusieurs';

  @override
  String get movingSeveralEnd => 'Ne plus choisir';

  @override
  String movingPicked(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString lignes cochées',
      one: 'Une ligne cochée',
      zero: 'Cochez des lignes',
    );
    return '$_temp0';
  }

  @override
  String get movingJoin => 'Réunir';

  @override
  String get movingJoinCurrency => 'Ces comptes n’ont pas la même devise.';

  @override
  String get movingJoinWay =>
      'Une dépense et un revenu ne peuvent pas être réunis.';

  @override
  String get movingJoinName => 'Sous quel nom ?';

  @override
  String movingWas(String name) {
    return 'Avant : $name';
  }

  @override
  String get movingWhichHere => 'Quel compte d’ici ?';

  @override
  String get movingSeparateAccounts => 'Ce sont plusieurs comptes';

  @override
  String get movingSeparateEvents => 'Ce sont plusieurs événements';

  @override
  String get movingRemoveMore => 'Ses lignes ne viennent pas.';

  @override
  String get movingStaysOut => 'Restent dehors';

  @override
  String get movingOutHelp =>
      'Touchez un compte pour le reprendre. Ce qui est passé entre lui et un autre va dans la somme de départ de l’autre.';

  @override
  String get movingOutHelpClean => 'Touchez un compte pour le prendre aussi.';

  @override
  String get movingClosedThere => 'Fermé dans l’autre application';

  @override
  String get movingRemovedByYou => 'Retiré par vous';

  @override
  String get movingRemoved => 'Retiré';

  @override
  String get movingRemovedHelp =>
      'Touchez une ligne pour la reprendre. Ce qu’elle a changé à vos soldes va dans leur somme de départ.';

  @override
  String get movingAccountsHelpClean =>
      'Chaque compte commence avec ce qu’il contient. Un compte du même nom et de la même devise est le même qu’ici, et garde ses opérations.';

  @override
  String get movingToNamed => 'Nouvelle catégorie, sous un autre nom';

  @override
  String get movingToStart => 'Somme de départ du compte';

  @override
  String get movingToStartMore => 'Ne vient pas : ni dépensé, ni reçu';

  @override
  String movingTargetOf(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Où vont ces $countString catégories ?',
      one: 'Où va cette catégorie ?',
    );
    return '$_temp0';
  }

  @override
  String get movingPeopleHelpClean =>
      'Seul ce qui est encore dû vient. Touchez une personne pour le dire.';

  @override
  String movingOwedCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Encore dû avec $countString personnes',
      one: 'Encore dû avec une personne',
      zero: 'Rien de dû',
    );
    return '$_temp0';
  }

  @override
  String get movingOwedInAll => 'Dû en tout aujourd’hui';

  @override
  String get movingOwedAsk => 'À dire : combien en tout ?';

  @override
  String movingOwedHelp(String file, String here) {
    return 'Dans le fichier : $file. Déjà ici : $here. Dites ce qui est dû en tout : seule la différence est ajoutée.';
  }

  @override
  String get movingIOwe => 'C’est moi qui dois';

  @override
  String get movingRemovePersonMore => 'Ses prêts ne viennent pas.';

  @override
  String get movingHabitsNone => 'Rien n’est appris';

  @override
  String get movingHabitsNoneHelp =>
      'Aucun montant habituel et aucune catégorie ne viennent de l’historique : l’application apprend de ce que vous notez ici.';

  @override
  String get movingCheckClean => 'Avant de commencer';

  @override
  String get movingDoClean => 'Commencer ici';

  @override
  String get movingAskClean => 'Commencer avec ces soldes ?';

  @override
  String movingAskCleanBody(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString comptes commencent avec ces soldes.',
      one: 'Un compte commence avec ce solde.',
    );
    return '$_temp0';
  }

  @override
  String get movingCleanStays =>
      'Toutes vos opérations restent. Un compte dont la somme change sera à vérifier de nouveau.';

  @override
  String get movingStartsToday => 'Commence aujourd’hui avec cette somme';

  @override
  String movingHereNow(String amount) {
    return 'Ici maintenant : $amount';
  }

  @override
  String get movingHereSame => 'Déjà ce solde ici';

  @override
  String get movingNoRateYet =>
      'Un montant d’ici n’a pas encore de taux : ce solde changera avec lui.';

  @override
  String movingStartOf(String amount) {
    return 'Somme de départ : $amount';
  }

  @override
  String get movingWithLater => 'Avec ce que vous avez mis ici depuis';

  @override
  String get movingOwedAfter => 'Ce qui reste dû';

  @override
  String get movingOwedNone => 'Rien : tous les prêts sont réglés.';

  @override
  String get movingOwedFirst => 'Dites d’abord ce qui est dû en tout';

  @override
  String get movingHereRemoved =>
      'Aussi dans le fichier, mais vous l’avez retiré.';

  @override
  String get movingNotInFileSame => 'Pas dans le fichier : ne change pas';

  @override
  String get movingHereKeeps => 'Aucune opération d’ici ne sera enlevée.';

  @override
  String get movingUnsaid =>
      'Ce que vous aviez noté ici comme dû avant l’application sera enlevé : Money Manager a raison.';

  @override
  String get movingJoinHere =>
      'Plusieurs de ces comptes existent déjà ici, chacun avec son argent. Touchez-en un et choisissez d’abord « Nouveau compte ».';

  @override
  String get movingJoinFaulty => 'Aucune de ces lignes ne peut être suivie.';

  @override
  String movingStays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString opérations plus récentes que le fichier restent.',
      one: 'Une opération plus récente que le fichier reste.',
    );
    return '$_temp0';
  }

  @override
  String get movingDoneClean => 'Nouveau départ fait';

  @override
  String movingAccountsMade(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString nouveaux comptes',
      one: 'Un nouveau compte',
      zero: 'Aucun nouveau compte',
    );
    return '$_temp0';
  }

  @override
  String get movingUndoCleanBody =>
      'Chaque compte reprend la somme d’avant. Les prêts et les opérations qui reviennent, s’ils viennent du fichier, partent. Ce que vous avez ajouté depuis reste.';

  @override
  String movingKeptAccounts(String names) {
    return 'Ces comptes restent, car ils ont servi depuis : $names.';
  }

  @override
  String movingKeptPeople(String names) {
    return 'Ce qui était dû avant reste, car d’autres prêts reposent dessus : $names.';
  }

  @override
  String movingRenameOf(String name) {
    return 'Modifier $name';
  }
}
