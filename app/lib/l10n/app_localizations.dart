import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// The working name. The final one is chosen before the first install (docs/plans).
  ///
  /// In fr, this message translates to:
  /// **'Expense Manager'**
  String get appName;

  /// First tab. Short: it stands under an icon.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get tabHome;

  /// Second tab.
  ///
  /// In fr, this message translates to:
  /// **'Opérations'**
  String get tabTransactions;

  /// Third tab: budgets and what is due.
  ///
  /// In fr, this message translates to:
  /// **'Prévoir'**
  String get tabPlan;

  /// Fourth tab: suggestions and facts.
  ///
  /// In fr, this message translates to:
  /// **'Conseils'**
  String get tabInsights;

  /// Read aloud after the name of a tab.
  ///
  /// In fr, this message translates to:
  /// **'Onglet {position} sur {count}'**
  String tabPosition(int position, int count);

  /// The button in the middle of the tab bar, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get addButton;

  /// The profile button at the top right, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Réglages'**
  String get settingsButton;

  /// Home without any account.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez un compte pour voir ce que vous pouvez dépenser.'**
  String get homeEmpty;

  /// The one button of the empty home.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un compte'**
  String get homeEmptyAction;

  /// Transactions without any.
  ///
  /// In fr, this message translates to:
  /// **'Rien d’enregistré pour l’instant.'**
  String get transactionsEmpty;

  /// The one button of the empty list.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une dépense'**
  String get transactionsEmptyAction;

  /// Plan without any bill.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez votre loyer, un abonnement ou votre salaire pour voir ce qui arrive.'**
  String get planEmpty;

  /// Insights while the app is learning.
  ///
  /// In fr, this message translates to:
  /// **'Rien à signaler pour l’instant. Les conseils arrivent quand l’application connaît votre mois habituel.'**
  String get insightsEmpty;

  /// In place of insightsEmpty, once the user has hidden something or switched a kind off.
  ///
  /// In fr, this message translates to:
  /// **'Rien d’autre à signaler pour l’instant.'**
  String get insightsNone;

  /// The one button of the empty insights.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une dépense'**
  String get insightsEmptyAction;

  /// Title of the screen the add button opens.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get addSheetTitle;

  /// Title of the settings screen.
  ///
  /// In fr, this message translates to:
  /// **'Réglages'**
  String get settingsTitle;

  /// Section of the settings.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get settingsLanguage;

  /// Follow the system's language.
  ///
  /// In fr, this message translates to:
  /// **'Langue du téléphone'**
  String get languageSystem;

  /// Always in its own language.
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get languageFrench;

  /// Always in its own language.
  ///
  /// In fr, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Read aloud while the database opens.
  ///
  /// In fr, this message translates to:
  /// **'Ouverture de vos données'**
  String get opening;

  /// Opens the database once more.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get tryAgain;

  /// Title of the recovery screen.
  ///
  /// In fr, this message translates to:
  /// **'Vos données ne s’ouvrent pas'**
  String get recoveryTitle;

  /// There is a database and no key.
  ///
  /// In fr, this message translates to:
  /// **'Le téléphone n’a plus la clé qui protège vos données. Elles sont toujours là, mais illisibles sans elle.'**
  String get recoveryKeyAbsent;

  /// The key is there and cannot be read.
  ///
  /// In fr, this message translates to:
  /// **'Le téléphone n’arrive pas à lire la clé qui protège vos données. Redémarrer le téléphone suffit parfois.'**
  String get recoveryKeyUnreadable;

  /// The key does not open the file.
  ///
  /// In fr, this message translates to:
  /// **'Le fichier de vos données est abîmé, ou protégé par une autre clé.'**
  String get recoveryDoesNotOpen;

  /// A restore left files behind.
  ///
  /// In fr, this message translates to:
  /// **'Le fichier de vos données manque, mais d’autres fichiers à elles sont là.'**
  String get recoveryHalfRestored;

  /// First start, and the key storage does not work.
  ///
  /// In fr, this message translates to:
  /// **'Le téléphone n’a pas gardé la clé qui doit protéger vos données. Rien n’a encore été enregistré.'**
  String get recoveryKeyNotKept;

  /// Any other failure, such as a full phone.
  ///
  /// In fr, this message translates to:
  /// **'L’ouverture a échoué. Vos données n’ont pas été modifiées.'**
  String get recoveryFailed;

  /// Under the reason, on the recovery screen.
  ///
  /// In fr, this message translates to:
  /// **'Rien n’est effacé tant que vous ne le demandez pas.'**
  String get recoveryKept;

  /// Deletes the ledger, after a typed confirmation.
  ///
  /// In fr, this message translates to:
  /// **'Repartir de zéro'**
  String get startOver;

  /// Title of the confirmation.
  ///
  /// In fr, this message translates to:
  /// **'Effacer toutes vos données ?'**
  String get startOverTitle;

  /// Body of the confirmation.
  ///
  /// In fr, this message translates to:
  /// **'Comptes, opérations et réglages seront effacés de ce téléphone. C’est définitif. Pour confirmer, écrivez {word}.'**
  String startOverBody(String word);

  /// The word to type. Capital letters.
  ///
  /// In fr, this message translates to:
  /// **'EFFACER'**
  String get startOverWord;

  /// Label of the field.
  ///
  /// In fr, this message translates to:
  /// **'Mot de confirmation'**
  String get startOverField;

  /// The button that deletes.
  ///
  /// In fr, this message translates to:
  /// **'Effacer'**
  String get startOverConfirm;

  /// Leaves a dialog without doing anything.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancel;

  /// The database was written by a newer version.
  ///
  /// In fr, this message translates to:
  /// **'Mettez l’application à jour'**
  String get newerTitle;

  /// Body of that screen.
  ///
  /// In fr, this message translates to:
  /// **'Vos données ont été enregistrées par une version plus récente. Elles s’ouvriront après la mise à jour.'**
  String get newerBody;

  /// The key is not readable before the first unlock.
  ///
  /// In fr, this message translates to:
  /// **'Déverrouillez le téléphone'**
  String get lockedTitle;

  /// Body of that screen.
  ///
  /// In fr, this message translates to:
  /// **'Vos données s’ouvrent une fois le téléphone déverrouillé.'**
  String get lockedBody;

  /// Title of the list of accounts.
  ///
  /// In fr, this message translates to:
  /// **'Comptes'**
  String get accountsTitle;

  /// Title of the form, and the button that opens it.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau compte'**
  String get accountNew;

  /// Title of the form, and the button that opens it.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le compte'**
  String get accountEdit;

  /// Label of the field.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get accountName;

  /// Shown in the empty field.
  ///
  /// In fr, this message translates to:
  /// **'Par exemple, le nom de la banque'**
  String get accountNameHint;

  /// Above the types of account.
  ///
  /// In fr, this message translates to:
  /// **'Type'**
  String get accountType;

  /// Type of account.
  ///
  /// In fr, this message translates to:
  /// **'Espèces'**
  String get typeCash;

  /// Type of account.
  ///
  /// In fr, this message translates to:
  /// **'Courant'**
  String get typeCurrent;

  /// Type of account.
  ///
  /// In fr, this message translates to:
  /// **'Épargne'**
  String get typeSavings;

  /// Type of account: a card with a balance of its own.
  ///
  /// In fr, this message translates to:
  /// **'Carte'**
  String get typeCard;

  /// Type of account: a wallet on the internet.
  ///
  /// In fr, this message translates to:
  /// **'En ligne'**
  String get typeWallet;

  /// Type of account.
  ///
  /// In fr, this message translates to:
  /// **'Prêt'**
  String get typeLoan;

  /// Label of the currency of an account.
  ///
  /// In fr, this message translates to:
  /// **'Devise'**
  String get accountCurrency;

  /// Why the currency is locked (LED-001).
  ///
  /// In fr, this message translates to:
  /// **'{currency}. Elle ne change plus : le compte a déjà servi.'**
  String accountCurrencyFixed(String currency);

  /// What is on the account when it is added.
  ///
  /// In fr, this message translates to:
  /// **'Solde actuel'**
  String get accountOpening;

  /// Under the balance of the form when it was not given.
  ///
  /// In fr, this message translates to:
  /// **'Non renseigné : compté comme zéro'**
  String get accountOpeningUnknown;

  /// Under an account of the list (SCR-009).
  ///
  /// In fr, this message translates to:
  /// **'Solde de départ non renseigné'**
  String get accountOpeningNotSet;

  /// Button on an account without one.
  ///
  /// In fr, this message translates to:
  /// **'Renseigner le solde de départ'**
  String get accountOpeningSet;

  /// Switch that makes the balance negative.
  ///
  /// In fr, this message translates to:
  /// **'C’est ce que je dois'**
  String get accountDebt;

  /// Switch of an account.
  ///
  /// In fr, this message translates to:
  /// **'Compter dans ce que je peux dépenser'**
  String get accountOnBudget;

  /// Under that switch.
  ///
  /// In fr, this message translates to:
  /// **'À éteindre pour une épargne à laquelle vous ne touchez pas.'**
  String get accountOnBudgetHelp;

  /// Above the countries of an account.
  ///
  /// In fr, this message translates to:
  /// **'Pays'**
  String get accountCountry;

  /// Button of the form: the country a purchase was made in.
  ///
  /// In fr, this message translates to:
  /// **'Pays : {country}'**
  String spentIn(String country);

  /// A country.
  ///
  /// In fr, this message translates to:
  /// **'France'**
  String get countryFrance;

  /// A country.
  ///
  /// In fr, this message translates to:
  /// **'Tunisie'**
  String get countryTunisia;

  /// Any other country.
  ///
  /// In fr, this message translates to:
  /// **'Autre'**
  String get countryOther;

  /// Above the four answers, for an account in Tunisia.
  ///
  /// In fr, this message translates to:
  /// **'Cet argent peut-il être changé en une autre devise ?'**
  String get accountConvertible;

  /// The money can be converted.
  ///
  /// In fr, this message translates to:
  /// **'Oui'**
  String get convertible;

  /// The money is not convertible.
  ///
  /// In fr, this message translates to:
  /// **'Reste en Tunisie'**
  String get localOnly;

  /// The money cannot be used at all for now.
  ///
  /// In fr, this message translates to:
  /// **'Bloqué'**
  String get blocked;

  /// The answer until the user gives one.
  ///
  /// In fr, this message translates to:
  /// **'Je ne sais pas'**
  String get convertibleUnknown;

  /// Above the button that archives.
  ///
  /// In fr, this message translates to:
  /// **'Un compte archivé disparaît des listes et des totaux. Son historique reste.'**
  String get accountArchiveHelp;

  /// Above the button that brings it back.
  ///
  /// In fr, this message translates to:
  /// **'Ce compte est archivé : il ne compte plus dans les totaux.'**
  String get accountArchivedHelp;

  /// After archiving, with an undo button.
  ///
  /// In fr, this message translates to:
  /// **'Compte archivé'**
  String get accountArchived;

  /// Title of the closed part of the list.
  ///
  /// In fr, this message translates to:
  /// **'Comptes archivés'**
  String get accountsArchived;

  /// Button.
  ///
  /// In fr, this message translates to:
  /// **'Archiver'**
  String get archive;

  /// Button on something archived.
  ///
  /// In fr, this message translates to:
  /// **'Remettre dans la liste'**
  String get bringBack;

  /// Above what the accounts of one currency hold, savings left out.
  ///
  /// In fr, this message translates to:
  /// **'{currency} : sur vos comptes'**
  String pocketSpendable(String currency);

  /// Under it, when the total is different.
  ///
  /// In fr, this message translates to:
  /// **'{amount} en tout, épargne et dettes comprises'**
  String pocketTotal(String amount);

  /// The same, when an account of this currency is blocked.
  ///
  /// In fr, this message translates to:
  /// **'{amount} en tout, épargne, dettes et argent bloqué compris'**
  String pocketTotalBlocked(String amount);

  /// None of the money is convertible.
  ///
  /// In fr, this message translates to:
  /// **'Tout reste en Tunisie'**
  String get pocketAllLocalOnly;

  /// Part of the money is not convertible.
  ///
  /// In fr, this message translates to:
  /// **'Une partie reste en Tunisie'**
  String get pocketLocalOnly;

  /// The add screen before any account.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez d’abord un compte : une banque, une carte ou votre argent liquide.'**
  String get needsAccount;

  /// Title of an entry being changed.
  ///
  /// In fr, this message translates to:
  /// **'Opération'**
  String get entryTitle;

  /// Kind of an entry.
  ///
  /// In fr, this message translates to:
  /// **'Dépense'**
  String get kindExpense;

  /// Kind of an entry.
  ///
  /// In fr, this message translates to:
  /// **'Revenu'**
  String get kindIncome;

  /// Kind of an entry: between two accounts of the user.
  ///
  /// In fr, this message translates to:
  /// **'Virement'**
  String get kindTransfer;

  /// Above the categories of expense.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses'**
  String get kindExpenses;

  /// Above the categories of income.
  ///
  /// In fr, this message translates to:
  /// **'Revenus'**
  String get kindIncomes;

  /// Above the category of transfers.
  ///
  /// In fr, this message translates to:
  /// **'Virements'**
  String get kindTransfers;

  /// Read aloud with the amount being typed.
  ///
  /// In fr, this message translates to:
  /// **'Montant'**
  String get amount;

  /// The key of the decimals, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Virgule'**
  String get decimalKey;

  /// The key that erases, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Effacer un chiffre'**
  String get eraseKey;

  /// A day.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd’hui'**
  String get today;

  /// A day.
  ///
  /// In fr, this message translates to:
  /// **'Hier'**
  String get yesterday;

  /// The account a transfer leaves.
  ///
  /// In fr, this message translates to:
  /// **'De : {account}'**
  String fromAccount(String account);

  /// The account a transfer reaches.
  ///
  /// In fr, this message translates to:
  /// **'Vers : {account}'**
  String toAccount(String account);

  /// The two accounts of a transfer.
  ///
  /// In fr, this message translates to:
  /// **'{from} vers {to}'**
  String fromTo(String from, String to);

  /// Button until the other account is chosen.
  ///
  /// In fr, this message translates to:
  /// **'Vers quel compte ?'**
  String get pickDestination;

  /// Button after the categories offered.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les catégories'**
  String get allCategories;

  /// A category the app filled in from the payee.
  ///
  /// In fr, this message translates to:
  /// **'{category}, proposée'**
  String suggested(String category);

  /// On money that comes in: the category of the last purchase at this payee.
  ///
  /// In fr, this message translates to:
  /// **'{category}, remboursement'**
  String refundTo(String category);

  /// In the list, an entry without category.
  ///
  /// In fr, this message translates to:
  /// **'Sans catégorie'**
  String get noCategory;

  /// Button of a part without category.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une catégorie'**
  String get pickCategory;

  /// Label of the field: the shop or the person paid.
  ///
  /// In fr, this message translates to:
  /// **'Chez qui ?'**
  String get payee;

  /// Label of the field for an income.
  ///
  /// In fr, this message translates to:
  /// **'De qui ?'**
  String get payeeOfIncome;

  /// Button that shows the other fields.
  ///
  /// In fr, this message translates to:
  /// **'Plus'**
  String get moreFields;

  /// Label of the field.
  ///
  /// In fr, this message translates to:
  /// **'Note'**
  String get note;

  /// Button.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une étiquette'**
  String get addTag;

  /// Label of the field.
  ///
  /// In fr, this message translates to:
  /// **'Étiquette'**
  String get tagName;

  /// Button on a tag, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Retirer {tag}'**
  String removeTag(String tag);

  /// Divides a purchase in parts, each with its category and its name.
  ///
  /// In fr, this message translates to:
  /// **'Répartir'**
  String get divide;

  /// A purchase divided in several parts, each with its category and its name. Always two or more.
  ///
  /// In fr, this message translates to:
  /// **'{count} parts'**
  String partsCount(int count);

  /// Title of the keypad for a part.
  ///
  /// In fr, this message translates to:
  /// **'Montant de la part {number}'**
  String partAmount(int number);

  /// Button, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Retirer la part {number}'**
  String removePart(int number);

  /// Button.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une part'**
  String get addPart;

  /// Button.
  ///
  /// In fr, this message translates to:
  /// **'Parts égales'**
  String get shareEqually;

  /// The parts add up.
  ///
  /// In fr, this message translates to:
  /// **'Tout est réparti'**
  String get nothingLeft;

  /// The parts are more than the purchase.
  ///
  /// In fr, this message translates to:
  /// **'{amount} de trop'**
  String tooMuch(String amount);

  /// The parts are less than the purchase.
  ///
  /// In fr, this message translates to:
  /// **'Reste {amount} à répartir'**
  String gapParts(String amount);

  /// On the button until there is an amount.
  ///
  /// In fr, this message translates to:
  /// **'Entrez un montant'**
  String get gapAmount;

  /// On the button until there is an account.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez un compte'**
  String get gapAccount;

  /// On the button of a transfer.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez le compte qui reçoit'**
  String get gapDestination;

  /// Button.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get save;

  /// Closes a keypad or the division of a purchase.
  ///
  /// In fr, this message translates to:
  /// **'OK'**
  String get done;

  /// Button: the same entry again, today.
  ///
  /// In fr, this message translates to:
  /// **'Dupliquer'**
  String get duplicate;

  /// Button.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get delete;

  /// Button after something was done.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get undo;

  /// After the app was closed while typing.
  ///
  /// In fr, this message translates to:
  /// **'Votre saisie est revenue.'**
  String get draftBack;

  /// Button that empties the form.
  ///
  /// In fr, this message translates to:
  /// **'Recommencer'**
  String get draftStartOver;

  /// After saving, with an undo button.
  ///
  /// In fr, this message translates to:
  /// **'Enregistré'**
  String get entrySaved;

  /// After deleting, with an undo button.
  ///
  /// In fr, this message translates to:
  /// **'Supprimé'**
  String get entryDeleted;

  /// A save failed.
  ///
  /// In fr, this message translates to:
  /// **'Rien n’a été enregistré : le téléphone a refusé l’écriture. Réessayez.'**
  String get notSaved;

  /// A list failed.
  ///
  /// In fr, this message translates to:
  /// **'Vos données n’ont pas pu être lues. Fermez l’application puis ouvrez-la à nouveau.'**
  String get notRead;

  /// Label of a search field.
  ///
  /// In fr, this message translates to:
  /// **'Chercher'**
  String get search;

  /// Title of the list.
  ///
  /// In fr, this message translates to:
  /// **'Catégories'**
  String get categoriesTitle;

  /// The list before any account.
  ///
  /// In fr, this message translates to:
  /// **'Les catégories arrivent avec votre premier compte.'**
  String get categoriesEmpty;

  /// Title of the closed part of the list.
  ///
  /// In fr, this message translates to:
  /// **'Catégories archivées'**
  String get categoriesArchived;

  /// Title and button.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle catégorie'**
  String get categoryNew;

  /// Title and button: a group of categories.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau groupe'**
  String get categoryNewGroup;

  /// Title and button.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la catégorie'**
  String get categoryEdit;

  /// Label of the field.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get categoryName;

  /// Above expense and income.
  ///
  /// In fr, this message translates to:
  /// **'Pour'**
  String get categoryKind;

  /// Above the three natures.
  ///
  /// In fr, this message translates to:
  /// **'Cette dépense est'**
  String get categoryNature;

  /// Nature: the same every month.
  ///
  /// In fr, this message translates to:
  /// **'Fixe'**
  String get natureFixed;

  /// Under it.
  ///
  /// In fr, this message translates to:
  /// **'Loyer, abonnements : décidé d’avance.'**
  String get natureFixedHelp;

  /// Nature.
  ///
  /// In fr, this message translates to:
  /// **'Nécessaire'**
  String get natureEssential;

  /// Under it.
  ///
  /// In fr, this message translates to:
  /// **'Courses, santé : le montant bouge, le besoin reste.'**
  String get natureEssentialHelp;

  /// Nature: the only one the app ever questions.
  ///
  /// In fr, this message translates to:
  /// **'Au choix'**
  String get natureDiscretionary;

  /// Under it.
  ///
  /// In fr, this message translates to:
  /// **'Sorties, loisirs : les seules que l’application discute.'**
  String get natureDiscretionaryHelp;

  /// Above the pictures.
  ///
  /// In fr, this message translates to:
  /// **'Image'**
  String get categoryPicture;

  /// Above the colours.
  ///
  /// In fr, this message translates to:
  /// **'Couleur'**
  String get categoryColour;

  /// A picture or a colour, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'{name}, {position} sur {count}'**
  String choicePosition(String name, int position, int count);

  /// On the four categories of the app.
  ///
  /// In fr, this message translates to:
  /// **'L’application se sert de cette catégorie : elle ne peut pas être archivée.'**
  String get categorySystem;

  /// Confirms a merge.
  ///
  /// In fr, this message translates to:
  /// **'Fusionner'**
  String get merge;

  /// Button that asks with which one.
  ///
  /// In fr, this message translates to:
  /// **'Fusionner avec…'**
  String get mergeInto;

  /// Title before a merge.
  ///
  /// In fr, this message translates to:
  /// **'Fusionner {from} avec {into} ?'**
  String mergeTitle(String from, String into);

  /// Body before merging two categories.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les opérations de {from} passent dans {into}. C’est définitif.'**
  String categoryMergeBody(String from, String into);

  /// Body before merging two payees.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les opérations de {from} porteront le nom {into}. C’est définitif.'**
  String payeeMergeBody(String from, String into);

  /// Title of the list of payees.
  ///
  /// In fr, this message translates to:
  /// **'Commerces et personnes'**
  String get payeesTitle;

  /// The list before any payee.
  ///
  /// In fr, this message translates to:
  /// **'Les noms que vous écrivez dans vos opérations apparaîtront ici.'**
  String get payeesEmpty;

  /// Label of the field.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get payeeName;

  /// Filled in when the payee is typed.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie habituelle'**
  String get payeeUsualCategory;

  /// When no usual category is set.
  ///
  /// In fr, this message translates to:
  /// **'Celle de la dernière fois'**
  String get payeeNoUsualCategory;

  /// Button that clears it, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus la proposer'**
  String get payeeForgetCategory;

  /// Above the texts of the bank.
  ///
  /// In fr, this message translates to:
  /// **'Écrit ainsi par la banque'**
  String get payeeAliases;

  /// The same, once the account exists: what was on it when that day began.
  ///
  /// In fr, this message translates to:
  /// **'Solde de départ, le {day}'**
  String accountOpeningBefore(String day);

  /// Title when a form with changes is closed.
  ///
  /// In fr, this message translates to:
  /// **'Quitter sans enregistrer ?'**
  String get leaveTitle;

  /// Under it.
  ///
  /// In fr, this message translates to:
  /// **'Ce que vous avez changé sera perdu.'**
  String get leaveBody;

  /// Button that drops the changes.
  ///
  /// In fr, this message translates to:
  /// **'Quitter'**
  String get leave;

  /// The ledger refused an entry.
  ///
  /// In fr, this message translates to:
  /// **'Rien n’a été enregistré : le compte ou la catégorie n’existe plus. Choisissez-en un autre.'**
  String get notAccepted;

  /// After archiving, with an undo button.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie archivée'**
  String get categoryArchived;

  /// A group without any.
  ///
  /// In fr, this message translates to:
  /// **'Aucune catégorie dans ce groupe.'**
  String get categoryGroupEmpty;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Maison'**
  String get iconHome;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Immeuble'**
  String get iconBuilding;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Électricité'**
  String get iconEnergy;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Eau'**
  String get iconWater;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Fauteuil'**
  String get iconSofa;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Bouclier'**
  String get iconShield;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Restaurant'**
  String get iconFood;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Panier'**
  String get iconBasket;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Croissant'**
  String get iconBakery;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Tasse'**
  String get iconCoffee;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Bus'**
  String get iconTransport;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Voiture'**
  String get iconCar;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Taxi'**
  String get iconTaxi;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Parking'**
  String get iconParking;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Pompe à essence'**
  String get iconFuel;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Trousse de soins'**
  String get iconHealth;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Médicament'**
  String get iconPharmacy;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get iconPhone;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Wi-Fi'**
  String get iconInternet;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Télévision'**
  String get iconScreen;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Famille'**
  String get iconFamily;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Enfant'**
  String get iconChild;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'École'**
  String get iconSchool;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Cadeau'**
  String get iconGift;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Personne'**
  String get iconPerson;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Cintre'**
  String get iconClothes;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Patte d’animal'**
  String get iconPets;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Théâtre'**
  String get iconLeisure;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Ballon'**
  String get iconSport;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Livre'**
  String get iconBooks;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Avion'**
  String get iconTravel;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Banque'**
  String get iconBank;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Tirelire'**
  String get iconSavings;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Billets'**
  String get iconCash;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Carte bancaire'**
  String get iconCard;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Portefeuille'**
  String get iconWallet;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Contrat'**
  String get iconLoan;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Clé à molette'**
  String get iconTools;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Argent reçu'**
  String get iconIncome;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Deux flèches'**
  String get iconTransfer;

  /// A picture, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Formes'**
  String get iconOther;

  /// A colour, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Bleu'**
  String get colourBlue;

  /// A colour, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Turquoise'**
  String get colourTeal;

  /// A colour, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Vert'**
  String get colourGreen;

  /// A colour, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Orange'**
  String get colourOrange;

  /// A colour, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Rouge'**
  String get colourRed;

  /// A colour, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Rose'**
  String get colourPink;

  /// A colour, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Violet'**
  String get colourPurple;

  /// A colour, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Indigo'**
  String get colourIndigo;

  /// A colour, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Marron'**
  String get colourBrown;

  /// A colour, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Gris'**
  String get colourGrey;

  /// Chip of the form, read aloud. The code of a currency.
  ///
  /// In fr, this message translates to:
  /// **'Devise payée : {currency}'**
  String purchaseCurrency(String currency);

  /// What the bank took for a purchase in another currency.
  ///
  /// In fr, this message translates to:
  /// **'Débité de {account}'**
  String chargedAmount(String account);

  /// What the bank gave for a refund in another currency.
  ///
  /// In fr, this message translates to:
  /// **'Versé sur {account}'**
  String creditedAmount(String account);

  /// Title of the sheet where the amount of the bank is typed.
  ///
  /// In fr, this message translates to:
  /// **'Montant exact, lu sur le relevé'**
  String get bankAmount;

  /// Under the amount taken. The rate is like "1 € = 3,3353 DT".
  ///
  /// In fr, this message translates to:
  /// **'Estimé à {rate}'**
  String estimatedAt(String rate);

  /// Under an estimated amount.
  ///
  /// In fr, this message translates to:
  /// **'Touchez pour entrer le montant exact du relevé.'**
  String get estimatedHint;

  /// Under the amount, in place of an estimate.
  ///
  /// In fr, this message translates to:
  /// **'Aucun taux connu : l’opération sera comptée quand il arrivera.'**
  String get notConverted;

  /// The second amount of a transfer between two currencies.
  ///
  /// In fr, this message translates to:
  /// **'Arrivé sur {account}'**
  String arrivedOn(String account);

  /// In place of an amount that is missing.
  ///
  /// In fr, this message translates to:
  /// **'À compléter'**
  String get toFillIn;

  /// On the button until the second amount of a transfer is there.
  ///
  /// In fr, this message translates to:
  /// **'Entrez le montant arrivé'**
  String get gapArrived;

  /// On the button when a divided purchase has no rate.
  ///
  /// In fr, this message translates to:
  /// **'Entrez le montant débité'**
  String get gapCharged;

  /// The same, for an income.
  ///
  /// In fr, this message translates to:
  /// **'Entrez le montant versé'**
  String get gapCredited;

  /// Under the second amount. The rate is like "1 € = 3,3353 DT".
  ///
  /// In fr, this message translates to:
  /// **'Taux obtenu : {rate}'**
  String rateObtained(String rate);

  /// Button that fills the second amount.
  ///
  /// In fr, this message translates to:
  /// **'Calculer avec un taux'**
  String get useRate;

  /// Title of the sheet where a rate is typed.
  ///
  /// In fr, this message translates to:
  /// **'Taux appliqué'**
  String get rateTitle;

  /// Label of the field of a rate. Codes of currencies.
  ///
  /// In fr, this message translates to:
  /// **'Pour 1 {currency}, en {quote}'**
  String rateFor(String currency, String quote);

  /// Button, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Inverser les devises'**
  String get rateSwap;

  /// Under the field when it is not a rate.
  ///
  /// In fr, this message translates to:
  /// **'Un nombre, avec ou sans virgule'**
  String get rateWrong;

  /// What a conversion cost against the reference rate.
  ///
  /// In fr, this message translates to:
  /// **'Coût : {amount} ({percent} %)'**
  String costIs(String amount, String percent);

  /// The same, when the reference is too small for a percentage.
  ///
  /// In fr, this message translates to:
  /// **'Coût : {amount}'**
  String costIsAlone(String amount);

  /// Under a conversion: a fee in a currency without a known rate.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Des frais sans taux ne sont pas comptés} other{{count} frais sans taux ne sont pas comptés}}'**
  String feesWaiting(int count);

  /// A conversion exactly at the reference rate.
  ///
  /// In fr, this message translates to:
  /// **'Au taux de référence : aucun coût'**
  String get costNone;

  /// Never zero when nothing is known (LED-006).
  ///
  /// In fr, this message translates to:
  /// **'Coût inconnu : aucun taux de référence'**
  String get costUnknown;

  /// The cost and the fees in the same currency.
  ///
  /// In fr, this message translates to:
  /// **'Avec les frais : {amount}'**
  String costWithFees(String amount);

  /// The same, when it comes to nothing.
  ///
  /// In fr, this message translates to:
  /// **'Avec les frais : aucun coût'**
  String get costWithFeesNone;

  /// The rate a cost is measured against, its source and its date.
  ///
  /// In fr, this message translates to:
  /// **'Référence : {rate}, {source}, {day}'**
  String referenceRate(String rate, String source, String day);

  /// Under a rate: where it is from and its date.
  ///
  /// In fr, this message translates to:
  /// **'{source}, {day}'**
  String rateIs(String source, String day);

  /// How much older a rate is than the day it is used for.
  ///
  /// In fr, this message translates to:
  /// **'{days, plural, one{la veille} other{{days} jours avant}}'**
  String rateAge(int days);

  /// Fees of a transfer or of a purchase in another currency.
  ///
  /// In fr, this message translates to:
  /// **'Frais'**
  String get feeAmount;

  /// Button of the form.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter des frais'**
  String get feeAdd;

  /// Under a conversion.
  ///
  /// In fr, this message translates to:
  /// **'Frais : {amount}'**
  String feesAre(String amount);

  /// Label of a free text. The app never offers a list (LED-006).
  ///
  /// In fr, this message translates to:
  /// **'Comment avez-vous changé l’argent ?'**
  String get exchangeMethod;

  /// What was given and what was got.
  ///
  /// In fr, this message translates to:
  /// **'{sent} contre {received}'**
  String exchanged(String sent, String received);

  /// Under a transfer between two currencies, in the list.
  ///
  /// In fr, this message translates to:
  /// **'reçu {amount}'**
  String received(String amount);

  /// Under a transfer between two currencies, seen from the account that got it.
  ///
  /// In fr, this message translates to:
  /// **'envoyé {amount}'**
  String sentAmount(String amount);

  /// Mark beside an amount that is a guess (CUR-003).
  ///
  /// In fr, this message translates to:
  /// **'estimé'**
  String get estimated;

  /// Mark beside an amount without a rate (CUR-004).
  ///
  /// In fr, this message translates to:
  /// **'non converti'**
  String get unconverted;

  /// Under a balance.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Contient un montant estimé} other{Contient {count} montants estimés}}'**
  String holdsEstimates(int count);

  /// Under the total of a search: what came back for the purchases that were found.
  ///
  /// In fr, this message translates to:
  /// **'Remboursé sur ces dépenses : {amount}'**
  String foundPaidBack(String amount);

  /// Under a balance.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Une opération sans taux n’est pas comptée} other{{count} opérations sans taux ne sont pas comptées}}'**
  String holdsUnconverted(int count);

  /// Switch of the list of accounts.
  ///
  /// In fr, this message translates to:
  /// **'Voir aussi le tout en {currency}'**
  String combinedSwitch(String currency);

  /// Above a total of several currencies. The rate with its source and date.
  ///
  /// In fr, this message translates to:
  /// **'Ensemble, à {rate}'**
  String combinedAt(String rate);

  /// Under the total.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Un solde n’est pas compté : aucun taux connu} other{{count} soldes ne sont pas comptés : aucun taux connu}}'**
  String combinedLeftOut(int count);

  /// The balance of an account seen in another currency.
  ///
  /// In fr, this message translates to:
  /// **'soit {amount}'**
  String worth(String amount);

  /// Title of the screen of the rates.
  ///
  /// In fr, this message translates to:
  /// **'Devises et taux'**
  String get ratesTitle;

  /// Above the rates (CUR-002).
  ///
  /// In fr, this message translates to:
  /// **'Ces taux servent à suivre votre propre budget. Votre banque en applique un autre.'**
  String get ratesPurpose;

  /// Section.
  ///
  /// In fr, this message translates to:
  /// **'Taux connus'**
  String get ratesInUse;

  /// Section without anything.
  ///
  /// In fr, this message translates to:
  /// **'Un taux s’affichera ici quand vous utiliserez une deuxième devise.'**
  String get ratesNone;

  /// Under a currency.
  ///
  /// In fr, this message translates to:
  /// **'Aucun taux connu'**
  String get rateMissing;

  /// Button, and title of the form.
  ///
  /// In fr, this message translates to:
  /// **'Saisir un taux'**
  String get rateAdd;

  /// Under the title of the form.
  ///
  /// In fr, this message translates to:
  /// **'Il ne sert que si aucune source n’en donne un pour ce jour ou avant.'**
  String get rateAddHelp;

  /// Label of the first currency.
  ///
  /// In fr, this message translates to:
  /// **'Pour une unité de'**
  String get rateBase;

  /// Label of the second currency.
  ///
  /// In fr, this message translates to:
  /// **'En'**
  String get rateQuote;

  /// Label of the field.
  ///
  /// In fr, this message translates to:
  /// **'Taux'**
  String get rateValue;

  /// Label of the day of a rate.
  ///
  /// In fr, this message translates to:
  /// **'Jour'**
  String get rateDay;

  /// Under the day the form proposes: a rate converts nothing dated before its own day.
  ///
  /// In fr, this message translates to:
  /// **'Celui de la plus ancienne opération qui attend ce taux'**
  String get rateDayWaiting;

  /// The currency everything can be seen in (CUR-004).
  ///
  /// In fr, this message translates to:
  /// **'Devise commune'**
  String get commonCurrency;

  /// Under it.
  ///
  /// In fr, this message translates to:
  /// **'Pour voir le tout ensemble. Vos montants ne changent pas.'**
  String get commonCurrencyHelp;

  /// Source of a rate.
  ///
  /// In fr, this message translates to:
  /// **'Banque centrale de Tunisie'**
  String get sourceBct;

  /// Source of a rate.
  ///
  /// In fr, this message translates to:
  /// **'Banque centrale européenne'**
  String get sourceEcb;

  /// Source of a rate.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne indicative de plusieurs sources'**
  String get sourceBlend;

  /// Source of a rate.
  ///
  /// In fr, this message translates to:
  /// **'Saisi par vous'**
  String get sourceUser;

  /// A rate computed from two others.
  ///
  /// In fr, this message translates to:
  /// **'{source}, par une autre devise'**
  String sourceDerived(String source);

  /// A rate computed from two others that do not come from the same source.
  ///
  /// In fr, this message translates to:
  /// **'Taux indicatif, calculé à partir de deux autres'**
  String get sourceTwo;

  /// Section.
  ///
  /// In fr, this message translates to:
  /// **'D’où viennent les taux'**
  String get sourcesTitle;

  /// Under the Tunisian central bank.
  ///
  /// In fr, this message translates to:
  /// **'Tout ce qui touche au dinar.'**
  String get sourceBctUse;

  /// Under the European Central Bank.
  ///
  /// In fr, this message translates to:
  /// **'Les autres devises qu’elle publie.'**
  String get sourceEcbUse;

  /// Under the average.
  ///
  /// In fr, this message translates to:
  /// **'Les devises qu’aucune des deux ne publie.'**
  String get sourceBlendUse;

  /// Title of the list of conversions (CUR-005).
  ///
  /// In fr, this message translates to:
  /// **'Coût des conversions'**
  String get conversionsTitle;

  /// The list before any.
  ///
  /// In fr, this message translates to:
  /// **'Vos virements entre deux devises et vos achats à l’étranger apparaîtront ici, avec ce qu’ils ont coûté.'**
  String get conversionsEmpty;

  /// Above the list.
  ///
  /// In fr, this message translates to:
  /// **'Comparé au taux de référence du jour.'**
  String get conversionsHelp;

  /// Title of the screen that lists every host.
  ///
  /// In fr, this message translates to:
  /// **'Ce que l’application contacte'**
  String get contactsTitle;

  /// Above the list.
  ///
  /// In fr, this message translates to:
  /// **'Deux adresses : une pour les taux de change, l’autre pour vos sauvegardes, si vous connectez Google Drive. Vos comptes et vos opérations ne quittent le téléphone que dans une sauvegarde fermée.'**
  String get contactsIntro;

  /// Under an address.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui est envoyé : les codes de vos devises, de celle que vous essayez pour un achat et de l’euro, la source du taux et les jours demandés.'**
  String get contactsSends;

  /// Under it.
  ///
  /// In fr, this message translates to:
  /// **'Quand : si vous utilisez au moins deux devises, parfois plusieurs fois par jour, même quand l’application est fermée, et quand une opération, ou un achat que vous essayez, a besoin d’une devise ou d’un jour que le téléphone n’a pas.'**
  String get contactsWhen;

  /// Under it.
  ///
  /// In fr, this message translates to:
  /// **'Comme pour toute adresse sur internet, ce service voit l’adresse de votre connexion.'**
  String get contactsWho;

  /// Empties the search field, or the whole search when nothing was found.
  ///
  /// In fr, this message translates to:
  /// **'Effacer la recherche'**
  String get clearSearch;

  /// Opens the page of filters, and its title.
  ///
  /// In fr, this message translates to:
  /// **'Filtrer'**
  String get filterButton;

  /// Read aloud. Takes one filter away.
  ///
  /// In fr, this message translates to:
  /// **'Retirer : {filter}'**
  String removeFilter(String filter);

  /// Above what a search found, over its totals.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Une opération} other{{count} opérations}}'**
  String foundCount(int count);

  /// What was searched, its parts separated by dots.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération pour : {filter}'**
  String foundNone(String filter);

  /// Applies the filters.
  ///
  /// In fr, this message translates to:
  /// **'Voir les opérations'**
  String get filterShow;

  /// Title of a part of the filters.
  ///
  /// In fr, this message translates to:
  /// **'Dates'**
  String get filterDays;

  /// A period to filter by.
  ///
  /// In fr, this message translates to:
  /// **'Ce mois-ci'**
  String get periodMonth;

  /// A period to filter by.
  ///
  /// In fr, this message translates to:
  /// **'Le mois dernier'**
  String get periodLastMonth;

  /// A period to filter by.
  ///
  /// In fr, this message translates to:
  /// **'Cette année'**
  String get periodYear;

  /// Button that asks for the first day of a period.
  ///
  /// In fr, this message translates to:
  /// **'Premier jour'**
  String get dayFirst;

  /// Button that asks for the last day of a period.
  ///
  /// In fr, this message translates to:
  /// **'Dernier jour'**
  String get dayLast;

  /// A period, its days included.
  ///
  /// In fr, this message translates to:
  /// **'Du {from} au {to}'**
  String daysBetween(String from, String to);

  /// A period without an end.
  ///
  /// In fr, this message translates to:
  /// **'Depuis le {day}'**
  String daysSince(String day);

  /// A period without a start.
  ///
  /// In fr, this message translates to:
  /// **'Jusqu’au {day}'**
  String daysUntil(String day);

  /// Above the two amounts to filter by.
  ///
  /// In fr, this message translates to:
  /// **'Sans signe, dans n’importe quelle devise.'**
  String get filterAmountHelp;

  /// Field: the smallest amount looked for.
  ///
  /// In fr, this message translates to:
  /// **'Au moins'**
  String get amountLeast;

  /// Field: the largest amount looked for.
  ///
  /// In fr, this message translates to:
  /// **'Au plus'**
  String get amountMost;

  /// A range of amounts, without a currency.
  ///
  /// In fr, this message translates to:
  /// **'De {least} à {most}'**
  String amountBetween(String least, String most);

  /// A range of amounts, without a currency.
  ///
  /// In fr, this message translates to:
  /// **'{amount} ou plus'**
  String amountFrom(String amount);

  /// A range of amounts, without a currency.
  ///
  /// In fr, this message translates to:
  /// **'{amount} ou moins'**
  String amountUpTo(String amount);

  /// Under a field that holds something else.
  ///
  /// In fr, this message translates to:
  /// **'Un nombre, par exemple 12,50'**
  String get filterAmountWrong;

  /// On the button that applies the filters, while it is off.
  ///
  /// In fr, this message translates to:
  /// **'Corrigez le montant'**
  String get gapFilterAmount;

  /// Title of a part of the filters.
  ///
  /// In fr, this message translates to:
  /// **'Compte'**
  String get filterAccount;

  /// Title of a part of the filters.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get filterCategory;

  /// Title of a part of the filters: what the bank confirmed.
  ///
  /// In fr, this message translates to:
  /// **'État'**
  String get filterStatus;

  /// Of a transaction no statement showed yet.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore sur un relevé'**
  String get statusPending;

  /// Of a transaction a statement or the user confirmed.
  ///
  /// In fr, this message translates to:
  /// **'Confirmée'**
  String get statusCleared;

  /// Of a transaction inside a statement whose balance agreed.
  ///
  /// In fr, this message translates to:
  /// **'Rapprochée'**
  String get statusReconciled;

  /// Button on an account: compares it with a statement of the bank.
  ///
  /// In fr, this message translates to:
  /// **'Rapprocher d’un relevé'**
  String get reconcileAction;

  /// Title of the page that compares an account with a statement.
  ///
  /// In fr, this message translates to:
  /// **'Rapprochement'**
  String get reconcileTitle;

  /// Label of the closing day of a statement.
  ///
  /// In fr, this message translates to:
  /// **'Date du relevé'**
  String get statementDay;

  /// Label of the closing balance of a statement.
  ///
  /// In fr, this message translates to:
  /// **'Solde écrit sur le relevé'**
  String get statementBalance;

  /// Switch under the balance of a statement.
  ///
  /// In fr, this message translates to:
  /// **'Ce solde est négatif'**
  String get statementNegative;

  /// The balance of the statement is the one of the app.
  ///
  /// In fr, this message translates to:
  /// **'Tout correspond.'**
  String get statementAgrees;

  /// The balance of the statement is lower.
  ///
  /// In fr, this message translates to:
  /// **'Le relevé a {amount} de moins que l’application.'**
  String statementLess(String amount);

  /// The balance of the statement is higher.
  ///
  /// In fr, this message translates to:
  /// **'Le relevé a {amount} de plus que l’application.'**
  String statementMore(String amount);

  /// Title of the transactions no statement confirmed yet.
  ///
  /// In fr, this message translates to:
  /// **'À vérifier sur le relevé'**
  String get statementLines;

  /// Under the title of the transactions to look for.
  ///
  /// In fr, this message translates to:
  /// **'Décochez ce que le relevé ne montre pas encore.'**
  String get statementLinesHelp;

  /// Title of the transactions that could explain a difference.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui peut l’expliquer'**
  String get statementClues;

  /// Beside a transaction, in a list of details.
  ///
  /// In fr, this message translates to:
  /// **'saisie deux fois ?'**
  String get clueTwice;

  /// Beside a transaction whose double is the difference, in a list of details.
  ///
  /// In fr, this message translates to:
  /// **'dans le mauvais sens ?'**
  String get clueOtherSide;

  /// Beside a transaction, in a list of details.
  ///
  /// In fr, this message translates to:
  /// **'datée après le relevé'**
  String get clueDayAfter;

  /// Beside a transaction, in a list of details.
  ///
  /// In fr, this message translates to:
  /// **'pas encore sur le relevé ?'**
  String get clueNotYet;

  /// A screen reader says it of the box beside a transaction.
  ///
  /// In fr, this message translates to:
  /// **'Sur le relevé'**
  String get isOnStatement;

  /// On the button that confirms a statement, while it is off.
  ///
  /// In fr, this message translates to:
  /// **'Entrez le solde du relevé'**
  String get gapStatement;

  /// On the button that confirms a statement, while it is off.
  ///
  /// In fr, this message translates to:
  /// **'Il reste un écart de {amount}'**
  String gapDifference(String amount);

  /// Button that confirms the transactions of a statement.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Enregistrer ce relevé} one{Confirmer une opération} other{Confirmer {count} opérations}}'**
  String reconcileConfirm(int count);

  /// Button, when the opening balance of the account was never given: it closes the difference.
  ///
  /// In fr, this message translates to:
  /// **'Mettre le solde de départ à {amount}'**
  String openingToAgree(String amount);

  /// Button on a cash account: the user says what they hold.
  ///
  /// In fr, this message translates to:
  /// **'Compter'**
  String get countAction;

  /// Title of the page where a cash account is counted.
  ///
  /// In fr, this message translates to:
  /// **'Comptage'**
  String get countTitle;

  /// Label of the balance of a cash account.
  ///
  /// In fr, this message translates to:
  /// **'D’après l’application'**
  String get countExpected;

  /// Label of the amount the user counted.
  ///
  /// In fr, this message translates to:
  /// **'Ce que vous avez'**
  String get countFound;

  /// What was counted is the balance of the app.
  ///
  /// In fr, this message translates to:
  /// **'Le compte est bon.'**
  String get countAgrees;

  /// Less was counted than the app holds.
  ///
  /// In fr, this message translates to:
  /// **'Il manque {amount}.'**
  String countLess(String amount);

  /// More was counted than the app holds.
  ///
  /// In fr, this message translates to:
  /// **'Il y a {amount} de trop.'**
  String countMore(String amount);

  /// Under a difference: where it will be recorded.
  ///
  /// In fr, this message translates to:
  /// **'L’écart ira dans la catégorie « {category} ».'**
  String countGoesTo(String category);

  /// On the button that saves a count, while it is off.
  ///
  /// In fr, this message translates to:
  /// **'Entrez ce que vous avez'**
  String get countGap;

  /// Button, when the count agrees.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer ce comptage'**
  String get countSave;

  /// Button, when the count does not agree.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer cet écart'**
  String get countSaveGap;

  /// Question when an entry dated before a count of the cash is saved. The account is the one that was counted.
  ///
  /// In fr, this message translates to:
  /// **'{account} : le comptage du {day} en tenait-il déjà compte ?'**
  String countHeldAsk(String account, String day);

  /// Under that question: the difference now, and after a yes.
  ///
  /// In fr, this message translates to:
  /// **'Ce comptage a laissé un écart de {gap}. Si l’argent avait déjà bougé ce jour-là, cet écart devient {left}.'**
  String countHeldBody(String gap, String left);

  /// Button: the count held the entry, the difference is made smaller.
  ///
  /// In fr, this message translates to:
  /// **'Oui, déjà compté'**
  String get countHeldYes;

  /// Button: the count did not hold the entry, and stays as it is.
  ///
  /// In fr, this message translates to:
  /// **'Non'**
  String get countHeldNo;

  /// Nothing was saved: something was recorded on the account meanwhile.
  ///
  /// In fr, this message translates to:
  /// **'Le solde vient de changer. Vérifiez l’écart avant de recommencer.'**
  String get balanceMoved;

  /// The last time a cash account was counted, on its page.
  ///
  /// In fr, this message translates to:
  /// **'Compté le {day} : {amount}'**
  String accountCounted(String day, String amount);

  /// The last time a cash account was counted, in a list of details.
  ///
  /// In fr, this message translates to:
  /// **'compté le {day}'**
  String accountCountedOn(String day);

  /// The last statement the account agreed with.
  ///
  /// In fr, this message translates to:
  /// **'Relevé du {day} : {amount}'**
  String accountStatement(String day, String amount);

  /// Under the last statement of an account.
  ///
  /// In fr, this message translates to:
  /// **'Quelque chose a changé depuis, et ne correspond plus à ce relevé.'**
  String get accountStatementBroken;

  /// The last statement an account agreed with, in a list of details.
  ///
  /// In fr, this message translates to:
  /// **'relevé du {day}'**
  String accountReconciledOn(String day);

  /// In a list of details about an account.
  ///
  /// In fr, this message translates to:
  /// **'ne correspond plus au relevé du {day}'**
  String accountReconciledNoMore(String day);

  /// On a transaction that is on a reconciled statement.
  ///
  /// In fr, this message translates to:
  /// **'Confirmée par un relevé'**
  String get reconciledNotice;

  /// Chip on a purchase: someone will give this money back. Keep it short.
  ///
  /// In fr, this message translates to:
  /// **'On doit me rembourser'**
  String get expectBack;

  /// A filter: the purchases whose money is expected back and has not come.
  ///
  /// In fr, this message translates to:
  /// **'En attente de remboursement'**
  String get awaited;

  /// Beside a box to tick on money that came in: it is the repayment of this purchase.
  ///
  /// In fr, this message translates to:
  /// **'Rembourse : {purchase}'**
  String repays(String purchase);

  /// On a purchase: the money expected back has come. Under it, what came and when.
  ///
  /// In fr, this message translates to:
  /// **'Remboursé'**
  String get repaid;

  /// On a purchase whose money is expected back.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore remboursé'**
  String get notRepaid;

  /// Under "not paid back yet": opens the list of what came in since.
  ///
  /// In fr, this message translates to:
  /// **'Choisir l’argent reçu'**
  String get repaymentChoose;

  /// Under "not paid back yet", when there is nothing to choose.
  ///
  /// In fr, this message translates to:
  /// **'Rien n’est arrivé depuis cet achat'**
  String get nothingCameIn;

  /// Title of the list of what came in since a purchase.
  ///
  /// In fr, this message translates to:
  /// **'Quel argent vous a remboursé ?'**
  String get repaymentPick;

  /// Button beside what repaid a purchase: takes the link away.
  ///
  /// In fr, this message translates to:
  /// **'Ce n’est pas son remboursement : {name}, {amount}'**
  String notItsRepayment(String name, String amount);

  /// On a purchase: some of the money has come back. Under it, what is missing.
  ///
  /// In fr, this message translates to:
  /// **'Remboursé en partie'**
  String get repaidInPart;

  /// Under what repaid a purchase: opens the list of what came in since.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un remboursement'**
  String get repaymentAdd;

  /// On a purchase nobody knows the cost of yet, above the money that came back for it.
  ///
  /// In fr, this message translates to:
  /// **'Déjà reçu'**
  String get cameBackSoFar;

  /// On an income in another currency than the purchase it repays: what it is worth in that one. It follows what the purchase cost.
  ///
  /// In fr, this message translates to:
  /// **'compte pour {amount}'**
  String countsFor(String amount);

  /// On an income in another currency than the purchase it repays, while no rate is known. It follows what the purchase cost.
  ///
  /// In fr, this message translates to:
  /// **'ce revenu ne compte pas encore, faute de taux'**
  String get countsNotYet;

  /// On a purchase that is expected back: what has not come back yet.
  ///
  /// In fr, this message translates to:
  /// **'Il manque {amount}'**
  String missingBack(String amount);

  /// On a purchase that is not expected back any more: what did not come back.
  ///
  /// In fr, this message translates to:
  /// **'{amount} à votre charge'**
  String missingKept(String amount);

  /// Beside an income that repays a purchase: what is still missing after it.
  ///
  /// In fr, this message translates to:
  /// **'il manquera {amount}'**
  String missingAfter(String amount);

  /// On an income: the purchase it repays waits for a rate, so nobody knows what it cost. It follows what was typed.
  ///
  /// In fr, this message translates to:
  /// **'on ne sait pas encore ce qui manquera, faute de taux'**
  String get missingUnknown;

  /// On an income, after what will be missing of its purchase: another one repaid it too, in a currency without a rate.
  ///
  /// In fr, this message translates to:
  /// **'un autre remboursement ne compte pas encore, faute de taux'**
  String get anotherCountsNotYet;

  /// Beside a purchase that an income could repay: what others brought back.
  ///
  /// In fr, this message translates to:
  /// **'déjà remboursé : {amount}'**
  String repaidBefore(String amount);

  /// Beside a repayment in another currency: what it is worth in the one of the purchase.
  ///
  /// In fr, this message translates to:
  /// **'environ {amount}'**
  String repaymentWorth(String amount);

  /// Beside a repayment in another currency, while no rate is known. It follows an amount and a day.
  ///
  /// In fr, this message translates to:
  /// **'sans taux connu, ne compte pas encore'**
  String get repaymentUnknown;

  /// What came back is more than the purchase.
  ///
  /// In fr, this message translates to:
  /// **'{amount} de plus que l’achat'**
  String repaidMore(String amount);

  /// Title of a question.
  ///
  /// In fr, this message translates to:
  /// **'Changer ce que le relevé confirme ?'**
  String get reconciledAsk;

  /// Asked before a reconciled transaction is changed or deleted.
  ///
  /// In fr, this message translates to:
  /// **'Un relevé confirme cette opération. Après ce changement, le compte peut ne plus lui correspondre.'**
  String get reconciledAskBody;

  /// Button that agrees to change a reconciled transaction.
  ///
  /// In fr, this message translates to:
  /// **'Changer'**
  String get reconciledChange;

  /// Title of the page where the user agrees to the categories the app found.
  ///
  /// In fr, this message translates to:
  /// **'À confirmer'**
  String get toConfirm;

  /// Above the transactions: opens the page.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Une catégorie à confirmer} other{{count} catégories à confirmer}}'**
  String toConfirmCount(int count);

  /// Above the transactions: two entries that may be one transfer wait for the user.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Un virement possible à confirmer} other{{count} virements possibles à confirmer}}'**
  String pairsCount(int count);

  /// Title of the list of pairs of transactions that may be one transfer.
  ///
  /// In fr, this message translates to:
  /// **'Un seul virement ?'**
  String get pairsTitle;

  /// Under that title: what a yes changes.
  ///
  /// In fr, this message translates to:
  /// **'Le même montant est parti d’un compte et arrivé sur un autre. Un virement ne compte ni dans les dépenses, ni dans les revenus.'**
  String get pairsHint;

  /// Button: these two transactions are one transfer.
  ///
  /// In fr, this message translates to:
  /// **'C’est un virement'**
  String get pairJoin;

  /// The same for a screen reader, with the pair it is about.
  ///
  /// In fr, this message translates to:
  /// **'C’est un virement : {amount}, de {from} vers {to}'**
  String pairJoinOf(String amount, String from, String to);

  /// Button: these two transactions have nothing to do with each other.
  ///
  /// In fr, this message translates to:
  /// **'Deux opérations'**
  String get pairDecline;

  /// The same for a screen reader, with the pair it is about.
  ///
  /// In fr, this message translates to:
  /// **'Deux opérations séparées : {amount}, {from} et {to}'**
  String pairDeclineOf(String amount, String from, String to);

  /// Said after the first button, beside undo.
  ///
  /// In fr, this message translates to:
  /// **'Un seul virement maintenant'**
  String get pairJoined;

  /// Said after the second button, beside undo.
  ///
  /// In fr, this message translates to:
  /// **'Deux opérations séparées, comme avant'**
  String get pairDeclined;

  /// Title of the list of the categories the app found, when there are pairs above it.
  ///
  /// In fr, this message translates to:
  /// **'Catégories'**
  String get guessesTitle;

  /// Button of a transfer that was made of two transactions: they are two after all.
  ///
  /// In fr, this message translates to:
  /// **'Ce sont deux opérations séparées'**
  String get transferPart;

  /// Said once it is done, beside undo.
  ///
  /// In fr, this message translates to:
  /// **'Deux opérations séparées maintenant'**
  String get transferParted;

  /// The page when nothing waits.
  ///
  /// In fr, this message translates to:
  /// **'Tout est confirmé.'**
  String get allConfirmed;

  /// Button: the category that was found is right.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer'**
  String get guessConfirm;

  /// Button: picks another category.
  ///
  /// In fr, this message translates to:
  /// **'Changer'**
  String get guessChange;

  /// The same button for a screen reader.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer {category} pour {name}'**
  String guessConfirmOf(String category, String name);

  /// The same button for a screen reader.
  ///
  /// In fr, this message translates to:
  /// **'Changer la catégorie de {name}'**
  String guessChangeOf(String name);

  /// After it, with an undo button.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Catégorie confirmée} other{{count} catégories confirmées}}'**
  String guessConfirmed(int count);

  /// After it, with an undo button.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Catégorie changée} other{{count} catégories changées}}'**
  String guessChanged(int count);

  /// Asked before the category of reconciled transactions is changed.
  ///
  /// In fr, this message translates to:
  /// **'Un relevé confirme au moins une de ces opérations. Seule la catégorie change, pas les montants.'**
  String get guessAskBody;

  /// A line of a bank without any text.
  ///
  /// In fr, this message translates to:
  /// **'Sans libellé'**
  String get noLabel;

  /// In the list: a category the app found, that waits to be confirmed.
  ///
  /// In fr, this message translates to:
  /// **'{category} (auto)'**
  String autoCategory(String category);

  /// Why an entry has its category.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie choisie par vous'**
  String get whyUser;

  /// Why an entry has its category: that of its payee.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie habituelle à cet endroit'**
  String get whyUsual;

  /// Why an entry has its category.
  ///
  /// In fr, this message translates to:
  /// **'D’après vos opérations au même endroit'**
  String get whyLearned;

  /// Why an entry has its category: words of its text.
  ///
  /// In fr, this message translates to:
  /// **'D’après « {words} » dans vos opérations'**
  String whyWords(String words);

  /// Why an entry has its category: words the app knows.
  ///
  /// In fr, this message translates to:
  /// **'D’après « {words} » dans la liste de l’application'**
  String whyStarter(String words);

  /// Why an entry has its category.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie du fichier importé'**
  String get whyImported;

  /// Asked once the user chose the same category twice for a payee.
  ///
  /// In fr, this message translates to:
  /// **'Toujours « {category} » pour {name} ?'**
  String alwaysAsk(String category, String name);

  /// Under the question.
  ///
  /// In fr, this message translates to:
  /// **'Les prochaines opérations auront cette catégorie, et les anciennes qui n’en ont pas aussi.'**
  String get alwaysAskBody;

  /// Button: yes.
  ///
  /// In fr, this message translates to:
  /// **'Toujours'**
  String get alwaysYes;

  /// Button: not asked again for this category and payee.
  ///
  /// In fr, this message translates to:
  /// **'Non'**
  String get alwaysNo;

  /// After yes, with an undo button.
  ///
  /// In fr, this message translates to:
  /// **'Toujours {category} désormais'**
  String alwaysSet(String category);

  /// In the settings: how often the app was right, of the last hundred at most.
  ///
  /// In fr, this message translates to:
  /// **'Catégories proposées et gardées, parmi les dernières : {kept} sur {all}'**
  String keptProposals(int kept, int all);

  /// In the settings: what the app learned of the categories teaches nothing any more.
  ///
  /// In fr, this message translates to:
  /// **'Oublier ce que l’application a appris'**
  String get forgetTitle;

  /// Under it: what it does, and what it leaves alone.
  ///
  /// In fr, this message translates to:
  /// **'Les catégories proposées repartent de zéro. Vos opérations ne changent pas, ni la catégorie habituelle d’un commerce.'**
  String get forgetNote;

  /// Once it is done, beside the button that takes it back.
  ///
  /// In fr, this message translates to:
  /// **'L’application repart de zéro'**
  String get forgetDone;

  /// Settings: opens the page that says whether the ledger holds together. Also its title.
  ///
  /// In fr, this message translates to:
  /// **'État des données'**
  String get healthTitle;

  /// The page, when nothing is wrong.
  ///
  /// In fr, this message translates to:
  /// **'Vos comptes et vos opérations sont cohérents.'**
  String get healthFine;

  /// Under it.
  ///
  /// In fr, this message translates to:
  /// **'L’application le vérifie une fois par jour, et chaque fois que vous ouvrez cette page.'**
  String get healthDaily;

  /// Above the settings and on the page: something does not hold together.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Une anomalie dans vos données} other{{count} anomalies dans vos données}}'**
  String healthFound(int count);

  /// The page, under the number of problems.
  ///
  /// In fr, this message translates to:
  /// **'L’application ne corrige rien toute seule. Ouvrez l’opération pour la vérifier.'**
  String get healthNoRepair;

  /// One kind of problem, above the entries it is about.
  ///
  /// In fr, this message translates to:
  /// **'La répartition ne donne pas le total'**
  String get healthParts;

  /// One kind of problem, above the entries it is about.
  ///
  /// In fr, this message translates to:
  /// **'La devise n’est pas celle du compte'**
  String get healthCurrency;

  /// One kind of problem, above the entries it is about.
  ///
  /// In fr, this message translates to:
  /// **'Un virement n’a pas ses deux côtés'**
  String get healthTransfer;

  /// One kind of problem, above the entries it is about.
  ///
  /// In fr, this message translates to:
  /// **'Un montant est converti sans taux'**
  String get healthRate;

  /// One kind of problem, above the entries or accounts it is about.
  ///
  /// In fr, this message translates to:
  /// **'Une devise ne peut pas être comptée'**
  String get healthCountable;

  /// Under the first hundred problems.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Et une autre} other{Et {count} autres}}'**
  String healthMore(int count);

  /// Title of the screen of a month.
  ///
  /// In fr, this message translates to:
  /// **'Résultat du mois'**
  String get monthTitle;

  /// Line of the Plan tab that opens it.
  ///
  /// In fr, this message translates to:
  /// **'Résultat de chaque mois'**
  String get monthEach;

  /// Button with an arrow.
  ///
  /// In fr, this message translates to:
  /// **'Mois précédent'**
  String get monthPrevious;

  /// Button with an arrow.
  ///
  /// In fr, this message translates to:
  /// **'Mois suivant'**
  String get monthNext;

  /// At home, beside money in less money out of the month that runs.
  ///
  /// In fr, this message translates to:
  /// **'{month}, jusqu’ici'**
  String monthSoFar(String month);

  /// Above the difference of the month that runs.
  ///
  /// In fr, this message translates to:
  /// **'Entrées moins sorties, jusqu’ici'**
  String get monthSoFarLabel;

  /// A month that is over: more came in than went out.
  ///
  /// In fr, this message translates to:
  /// **'Économisé : {amount}'**
  String monthSaved(String amount);

  /// A month that is over: as much came in as went out.
  ///
  /// In fr, this message translates to:
  /// **'À peu près à l’équilibre'**
  String get monthEven;

  /// A month that is over.
  ///
  /// In fr, this message translates to:
  /// **'Il est sorti {amount} de plus qu’il n’est entré'**
  String monthMoreOut(String amount);

  /// A month that is over, with expenses only.
  ///
  /// In fr, this message translates to:
  /// **'Rien n’est entré'**
  String get monthNothingIn;

  /// What came in during a month. Also in the legend of the bars.
  ///
  /// In fr, this message translates to:
  /// **'Entrées'**
  String get moneyIn;

  /// What went out during a month. Also in the legend of the bars.
  ///
  /// In fr, this message translates to:
  /// **'Sorties'**
  String get moneyOut;

  /// Money in less money out.
  ///
  /// In fr, this message translates to:
  /// **'Différence'**
  String get monthDifference;

  /// Under the money out, with its amount.
  ///
  /// In fr, this message translates to:
  /// **'Dont dépenses occasionnelles'**
  String get monthOccasional;

  /// A transfer to another currency, with its amount.
  ///
  /// In fr, this message translates to:
  /// **'Parti vers vos comptes en {currency}'**
  String monthWentTo(String currency);

  /// A transfer from another currency, with its amount.
  ///
  /// In fr, this message translates to:
  /// **'Venu de vos comptes en {currency}'**
  String monthCameFrom(String currency);

  /// Switch of the screen of a month.
  ///
  /// In fr, this message translates to:
  /// **'Sans l’occasionnel'**
  String get monthWithout;

  /// Beside each figure that leaves them out.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses occasionnelles laissées de côté : {amount}'**
  String monthLeftOut(String amount);

  /// Under the figures of a month.
  ///
  /// In fr, this message translates to:
  /// **'Remboursé, et déjà déduit des sorties : {amount}'**
  String monthPaidBack(String amount);

  /// Above the entries that came in.
  ///
  /// In fr, this message translates to:
  /// **'Un remboursement n’y compte que pour ce qui dépasse l’achat.'**
  String get monthBeyond;

  /// A month without an entry.
  ///
  /// In fr, this message translates to:
  /// **'Rien n’est noté en {month}'**
  String monthEmpty(String month);

  /// A month whose entries are in no figure.
  ///
  /// In fr, this message translates to:
  /// **'En {month}, il n’y a que des virements entre vos comptes, ou des remboursements. Ils ne sont ni une entrée ni une sortie.'**
  String monthOnlyMoves(String month);

  /// Above the bars.
  ///
  /// In fr, this message translates to:
  /// **'Mois par mois'**
  String get monthByMonth;

  /// In the list of the months, one without a figure.
  ///
  /// In fr, this message translates to:
  /// **'Rien'**
  String get monthNothing;

  /// What a screen reader says of the two bars of a month.
  ///
  /// In fr, this message translates to:
  /// **'{month} : entrées {moneyIn}, sorties {moneyOut}, différence {difference}'**
  String monthSpoken(
    String month,
    String moneyIn,
    String moneyOut,
    String difference,
  );

  /// A list opened from a figure, once its last entry is gone.
  ///
  /// In fr, this message translates to:
  /// **'Plus aucune opération ici'**
  String get monthNoEntry;

  /// In the list, under an expense that is marked so.
  ///
  /// In fr, this message translates to:
  /// **'occasionnel'**
  String get occasional;

  /// Mark on an expense: a repair, a wedding, a move.
  ///
  /// In fr, this message translates to:
  /// **'Dépense occasionnelle'**
  String get occasionalExpense;

  /// Section of the settings.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses occasionnelles'**
  String get settingsOccasional;

  /// Switch of the settings.
  ///
  /// In fr, this message translates to:
  /// **'Les laisser hors du résultat du mois'**
  String get settingsOccasionalOut;

  /// Under those switches.
  ///
  /// In fr, this message translates to:
  /// **'L’écran dit alors combien est laissé de côté. Celui d’un mois ou du budget peut les remettre.'**
  String get settingsOccasionalNote;

  /// The month that runs, without an entry until today. One can be dated later.
  ///
  /// In fr, this message translates to:
  /// **'Rien pour l’instant en {month}'**
  String monthEmptySoFar(String month);

  /// Title of the list of the entries of a month whose amount nobody knows.
  ///
  /// In fr, this message translates to:
  /// **'Opérations sans taux'**
  String get monthWithoutRate;

  /// Title of the screen of the limits, and its line in the Plan tab.
  ///
  /// In fr, this message translates to:
  /// **'Budgets'**
  String get budgetTitle;

  /// Under the line of the Plan tab.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Une limite est dépassée} other{{count} limites sont dépassées}}'**
  String budgetsOver(int count);

  /// Under the line of the Plan tab, when none is exceeded.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{À ce rythme, une limite sera épuisée trop tôt} other{À ce rythme, {count} limites seront épuisées trop tôt}}'**
  String budgetsShort(int count);

  /// The screen of the limits, without any.
  ///
  /// In fr, this message translates to:
  /// **'Fixez une limite à une catégorie, pour commencer.'**
  String get budgetStart;

  /// Above three categories. A touch gives one a limit.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui a le plus coûté ces trois derniers mois'**
  String get budgetCostliest;

  /// Button.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une limite'**
  String get budgetAdd;

  /// A period without a limit, when others have one.
  ///
  /// In fr, this message translates to:
  /// **'Aucune limite ne court sur cette période.'**
  String get budgetNone;

  /// Button with an arrow.
  ///
  /// In fr, this message translates to:
  /// **'Période précédente'**
  String get budgetPrevious;

  /// Button with an arrow.
  ///
  /// In fr, this message translates to:
  /// **'Période suivante'**
  String get budgetNext;

  /// A period that is not a month of the calendar.
  ///
  /// In fr, this message translates to:
  /// **'Du {first} au {last}'**
  String budgetSpan(String first, String last);

  /// A period that is not a month of the calendar, in the middle of a sentence.
  ///
  /// In fr, this message translates to:
  /// **'du {first} au {last}'**
  String budgetSpanInside(String first, String last);

  /// Under the amount of an expense that is written. The category of a limit, such as "Restaurants", its period, such as "décembre 2026", and what the expense leaves of it.
  ///
  /// In fr, this message translates to:
  /// **'{name}, {period} : il restera {amount}'**
  String limitWillLeave(String name, String period, String amount);

  /// In the place of limitWillLeave when the expense goes over the limit, and in the message after it is saved.
  ///
  /// In fr, this message translates to:
  /// **'{name}, {period} : {amount} au-dessus de la limite'**
  String limitWillExceed(String name, String period, String amount);

  /// Under limitWillExceed, when the expense counts in several limits that are exceeded.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Une autre limite est dépassée} other{{count} autres limites sont dépassées}}'**
  String limitsOver(int count);

  /// Title of a card of the first page: the limits that are exceeded, or that will be exhausted early.
  ///
  /// In fr, this message translates to:
  /// **'Limites à surveiller'**
  String get homeLimits;

  /// Under the name of a category, on the card of the first page.
  ///
  /// In fr, this message translates to:
  /// **'{amount} au-dessus de la limite'**
  String limitIsOver(String amount);

  /// Button of the message that says that a limit was crossed, and of the card of the first page.
  ///
  /// In fr, this message translates to:
  /// **'Voir le budget'**
  String get budgetSee;

  /// Button of the card of the first page, when more than three limits are exceeded or will be.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Voir une autre limite} other{Voir {count} autres limites}}'**
  String budgetsOthers(int count);

  /// Total of a period, in one currency.
  ///
  /// In fr, this message translates to:
  /// **'{amount} au-dessus des limites'**
  String budgetTotalOver(String amount);

  /// Beside budgetTotalOver: what is left in the limits that are not exceeded. It is not taken off.
  ///
  /// In fr, this message translates to:
  /// **'Reste {amount} dans les autres'**
  String budgetTotalLeft(String amount);

  /// In the place of the last six periods, when none had a limit but those of the year.
  ///
  /// In fr, this message translates to:
  /// **'Aucune limite de période sur les six dernières périodes.'**
  String get budgetPastNone;

  /// A past period in which nothing went over.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les limites tenues'**
  String get budgetAllKept;

  /// Line of the budget page, and title of the page it opens: the last six periods.
  ///
  /// In fr, this message translates to:
  /// **'Les périodes d’avant'**
  String get budgetPast;

  /// Of a limit.
  ///
  /// In fr, this message translates to:
  /// **'Reste {amount}'**
  String budgetLeft(String amount);

  /// Beyond a limit.
  ///
  /// In fr, this message translates to:
  /// **'{amount} de trop'**
  String budgetExceeded(String amount);

  /// Under the bar of a limit.
  ///
  /// In fr, this message translates to:
  /// **'Dépensé {spent}, limite {limit}'**
  String budgetSpent(String spent, String limit);

  /// What the periods before left. It adds to the limit.
  ///
  /// In fr, this message translates to:
  /// **'Reporté d’avant : {amount}'**
  String budgetCarried(String amount);

  /// Pace of a limit.
  ///
  /// In fr, this message translates to:
  /// **'Dans le rythme'**
  String get budgetOnTrack;

  /// Pace of a limit that will not last. A day such as "20 déc.".
  ///
  /// In fr, this message translates to:
  /// **'{span, select, month{Au rythme de ce mois, épuisée le {day}} week{Au rythme de cette semaine, épuisée le {day}} year{Au rythme de cette année, épuisée le {day}} other{Au rythme de cette période, épuisée le {day}}}'**
  String budgetRunsOut(String span, String day);

  /// State of a limit.
  ///
  /// In fr, this message translates to:
  /// **'Limite dépassée'**
  String get budgetOver;

  /// A period that is over.
  ///
  /// In fr, this message translates to:
  /// **'Limite tenue'**
  String get budgetKept;

  /// Above the limits of a year.
  ///
  /// In fr, this message translates to:
  /// **'Limites de l’année {year}'**
  String budgetYear(String year);

  /// Above the limits that begin after this period.
  ///
  /// In fr, this message translates to:
  /// **'Plus tard'**
  String get budgetLater;

  /// A limit that is already chosen for later.
  ///
  /// In fr, this message translates to:
  /// **'À partir du {day} : {amount}'**
  String budgetFrom(String day, String amount);

  /// A limit that has an end.
  ///
  /// In fr, this message translates to:
  /// **'S’arrête avant le {day}'**
  String budgetUntil(String day);

  /// Under a limit.
  ///
  /// In fr, this message translates to:
  /// **'Contient un montant estimé : un taux peut encore le changer'**
  String get budgetEstimated;

  /// Above the entries behind a limit.
  ///
  /// In fr, this message translates to:
  /// **'Seule la part de cette catégorie compte, remboursements déduits.'**
  String get budgetCounts;

  /// Instead of the entries behind a limit.
  ///
  /// In fr, this message translates to:
  /// **'Aucune dépense ne compte ici pour l’instant'**
  String get budgetNoEntry;

  /// Line and title of the choice of the periods.
  ///
  /// In fr, this message translates to:
  /// **'Périodes'**
  String get budgetPeriods;

  /// The periods of the limits.
  ///
  /// In fr, this message translates to:
  /// **'{day, plural, =1{Chaque mois, à partir du 1er} other{Chaque mois, à partir du {day}}}'**
  String budgetMonthly(int day);

  /// The periods of the limits.
  ///
  /// In fr, this message translates to:
  /// **'Chaque semaine, à partir du {weekday}'**
  String budgetWeekly(String weekday);

  /// A kind of period of the budget: from one day an income comes in to the next one. Said inside a sentence too
  ///
  /// In fr, this message translates to:
  /// **'De paie en paie'**
  String get budgetPayday;

  /// Under the income that begins the periods of the budget
  ///
  /// In fr, this message translates to:
  /// **'Une période commence chaque jour où ce revenu est attendu.'**
  String get paydayHelp;

  /// The same, for an income of every quarter or year
  ///
  /// In fr, this message translates to:
  /// **'Ce revenu ne revient pas chaque mois : une période commence tous les mois, au même jour que lui.'**
  String get paydayHelpRare;

  /// When periods from payday to payday are asked for, and there is no income to follow
  ///
  /// In fr, this message translates to:
  /// **'Les périodes suivent les dates d’un revenu régulier, et aucun n’est noté.'**
  String get paydayNone;

  /// The button that opens the form of an income that comes back
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un revenu'**
  String get paydayAdd;

  /// In the place of Save, when there is no income to follow
  ///
  /// In fr, this message translates to:
  /// **'Indiquer un revenu'**
  String get paydayGap;

  /// The income that begins the periods, when it was deleted since
  ///
  /// In fr, this message translates to:
  /// **'Supprimé : ses dates continuent'**
  String get paydayGone;

  /// What a limit is for, when the periods go from payday to payday
  ///
  /// In fr, this message translates to:
  /// **'Chaque période'**
  String get everyPeriod;

  /// In the form of an income that begins the periods of the budget
  ///
  /// In fr, this message translates to:
  /// **'Les périodes du budget suivent ce revenu.'**
  String get seriesBudget;

  /// The same, when they become weeks instead of months or the other way round
  ///
  /// In fr, this message translates to:
  /// **'Les périodes du budget suivent ce revenu et changent de durée. Les limites gardent leurs montants : corrigez-les ensuite si besoin.'**
  String get seriesBudgetLength;

  /// Under the periods, when others are to begin. The cycle is said like budgetMonthly, inside a sentence
  ///
  /// In fr, this message translates to:
  /// **'Dès le {day} : {cycle}'**
  String budgetPeriodsNext(String day, String cycle);

  /// Of the periods that are shown, when they have not begun
  ///
  /// In fr, this message translates to:
  /// **'Prévu dès le {day}'**
  String cyclePlanned(String day);

  /// Button: takes back a change of the periods that has not begun
  ///
  /// In fr, this message translates to:
  /// **'Garder les périodes actuelles'**
  String get cycleKeep;

  /// Before that is saved
  ///
  /// In fr, this message translates to:
  /// **'Le changement prévu n’aura pas lieu.'**
  String get cycleTakenBack;

  /// On the page of the periods: the day another kind of them begins
  ///
  /// In fr, this message translates to:
  /// **'Commence le {day}'**
  String cycleBegins(String day);

  /// Under the day another kind of period begins
  ///
  /// In fr, this message translates to:
  /// **'Les périodes d’avant gardent leurs limites ; la dernière finit la veille.'**
  String get cycleBefore;

  /// Above the amount of each limit, once the periods change
  ///
  /// In fr, this message translates to:
  /// **'Les montants proposés'**
  String get cycleAmounts;

  /// Under that title
  ///
  /// In fr, this message translates to:
  /// **'Calculés en proportion. Touchez un montant pour le corriger.'**
  String get cycleAmountsHelp;

  /// Instead of the amounts, when none changes
  ///
  /// In fr, this message translates to:
  /// **'Chaque limite garde son montant.'**
  String get cycleSameAmounts;

  /// The new amount of a limit, and the one it takes the place of
  ///
  /// In fr, this message translates to:
  /// **'{amount} au lieu de {before}'**
  String cycleInstead(String amount, String before);

  /// Under the amount of a limit, when another kind of period begins later
  ///
  /// In fr, this message translates to:
  /// **'En proportion dès le {day} : {amount}'**
  String limitInProportion(String day, String amount);

  /// Choice.
  ///
  /// In fr, this message translates to:
  /// **'Chaque mois'**
  String get everyMonth;

  /// Choice.
  ///
  /// In fr, this message translates to:
  /// **'Chaque semaine'**
  String get everyWeek;

  /// Choice, beside "every month": the limit of a calendar year.
  ///
  /// In fr, this message translates to:
  /// **'L’année'**
  String get wholeYear;

  /// Of the periods.
  ///
  /// In fr, this message translates to:
  /// **'Premier jour'**
  String get budgetStartDay;

  /// Title of a form.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle limite'**
  String get limitNew;

  /// Title of a form, and a button.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la limite'**
  String get limitEdit;

  /// Field.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get limitCategory;

  /// Field without a value, and the button that saves while it is so.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une catégorie'**
  String get limitCategoryNone;

  /// Field.
  ///
  /// In fr, this message translates to:
  /// **'Montant'**
  String get limitAmount;

  /// Field without a value, and the button that saves while it is so.
  ///
  /// In fr, this message translates to:
  /// **'Indiquer un montant'**
  String get limitAmountNone;

  /// Above "every month" and "the year".
  ///
  /// In fr, this message translates to:
  /// **'Une limite pour'**
  String get limitFor;

  /// Above the periods a limit can begin with.
  ///
  /// In fr, this message translates to:
  /// **'À partir de'**
  String get limitFrom;

  /// Above what becomes of what is left.
  ///
  /// In fr, this message translates to:
  /// **'À la fin de la période'**
  String get limitCarry;

  /// Choice.
  ///
  /// In fr, this message translates to:
  /// **'La suivante repart de zéro'**
  String get carryNone;

  /// Choice.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui reste s’ajoute à la suivante'**
  String get carrySurplus;

  /// Choice.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui reste s’ajoute, ce qui dépasse se déduit'**
  String get carryBoth;

  /// Under those choices, for a limit that runs.
  ///
  /// In fr, this message translates to:
  /// **'Un changement ici compte à partir de la période suivante.'**
  String get limitCarryNext;

  /// Above two choices.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui compte'**
  String get limitCounts;

  /// Choice.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui sort de vos comptes en {currency}'**
  String countsAccounts(String currency);

  /// Choice.
  ///
  /// In fr, this message translates to:
  /// **'Les prix en {currency}, quel que soit le compte'**
  String countsPrices(String currency);

  /// Button.
  ///
  /// In fr, this message translates to:
  /// **'Retirer cette limite'**
  String get limitStop;

  /// Above that button.
  ///
  /// In fr, this message translates to:
  /// **'Les périodes d’avant gardent la leur.'**
  String get limitStopHelp;

  /// Beside an undo.
  ///
  /// In fr, this message translates to:
  /// **'Limite retirée'**
  String get limitStopped;

  /// Switch of the settings.
  ///
  /// In fr, this message translates to:
  /// **'Les laisser hors des budgets'**
  String get settingsBudgetsOut;

  /// After a rate, between brackets: the user chose it.
  ///
  /// In fr, this message translates to:
  /// **'votre taux'**
  String get planningOwn;

  /// After a rate, between brackets.
  ///
  /// In fr, this message translates to:
  /// **'moyenne de la période, {source}'**
  String planningAverage(String source);

  /// Button, under the rate that two currencies are seen at.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un taux'**
  String get planningChoose;

  /// Button, beside the one that chooses a rate.
  ///
  /// In fr, this message translates to:
  /// **'Revenir à la moyenne'**
  String get planningBack;

  /// Instead of a rate.
  ///
  /// In fr, this message translates to:
  /// **'Aucun taux connu : les limites en {currency} ne sont pas comptées.'**
  String planningNone(String currency);

  /// Under the rate that two currencies are seen at.
  ///
  /// In fr, this message translates to:
  /// **'Chaque limite se compte toujours dans sa devise.'**
  String get planningNote;

  /// Switch on the budgets: the limits in other currencies are then shown in this one, in place of their own.
  ///
  /// In fr, this message translates to:
  /// **'Limites de la période en {currency}'**
  String budgetTogether(String currency);

  /// Under a limit: what is carried from the periods before leaves these expenses out
  ///
  /// In fr, this message translates to:
  /// **'Report calculé sans {amount} de dépenses occasionnelles'**
  String budgetLeftOutBefore(String amount);

  /// Under the rates of the budget, when the user chose one and there are several currencies
  ///
  /// In fr, this message translates to:
  /// **'Une seule devise peut avoir votre taux : en choisir un autre le remplace.'**
  String get planningOnlyOne;

  /// Under the amount of a limit that has another one planned later, and under what is carried when it was chosen here
  ///
  /// In fr, this message translates to:
  /// **'Remplace aussi ce qui était prévu ensuite.'**
  String get limitReplaces;

  /// Under what a limit carries, when a later month was given another choice and nothing was chosen here
  ///
  /// In fr, this message translates to:
  /// **'Un autre choix est prévu plus tard.'**
  String get limitLater;

  /// In the form of the first limit. The periods are said like budgetMonthly
  ///
  /// In fr, this message translates to:
  /// **'{cycle}. Les périodes se changent sur la page Budgets.'**
  String limitFirst(String cycle);

  /// On the page that asks for the limit, when two categories with one each become one
  ///
  /// In fr, this message translates to:
  /// **'Les deux ont une limite. Laquelle garder ? Dans les périodes déjà finies, les deux s’additionnent.'**
  String get mergeLimitsBody;

  /// Title above the limits to choose from in a merge
  ///
  /// In fr, this message translates to:
  /// **'{currency}, à chaque période'**
  String mergeLimitPeriod(String currency);

  /// The same for a limit of the year
  ///
  /// In fr, this message translates to:
  /// **'{currency}, pour l’année {year}'**
  String mergeLimitYear(String currency, String year);

  /// The same when the two limits meet later only
  ///
  /// In fr, this message translates to:
  /// **'{currency}, à chaque période à partir du {day}'**
  String mergeLimitLater(String currency, String day);

  /// First choice: the sum of the two limits, shown under it
  ///
  /// In fr, this message translates to:
  /// **'Les deux ensemble'**
  String get mergeLimitSum;

  /// Second choice: the limit of the category that stays, shown under it
  ///
  /// In fr, this message translates to:
  /// **'Celle de {into}'**
  String mergeLimitStays(String into);

  /// Third choice: opens the keypad
  ///
  /// In fr, this message translates to:
  /// **'Un autre montant'**
  String get mergeLimitOther;

  /// Under the limits to choose from in a merge, when the two do not count or carry over the same way
  ///
  /// In fr, this message translates to:
  /// **'Ce qui est compté et ce qui est reporté : comme {into}.'**
  String mergeLimitRules(String into);

  /// In the confirmation before a category goes into its own group, when the category has a limit
  ///
  /// In fr, this message translates to:
  /// **'La limite de {from} s’arrête. {into} garde ce qu’elle avait : sa limite, ou aucune.'**
  String categoryMergeInside(String from, String into);

  /// In the confirmation before two categories become one, when the first has a limit
  ///
  /// In fr, this message translates to:
  /// **'Là où seule {from} a une limite, {into} la reprend.'**
  String categoryMergeLimits(String from, String into);

  /// The first day of a month inside a date: « 1er janv. ». The other days are plain numbers
  ///
  /// In fr, this message translates to:
  /// **'1er'**
  String get firstOfMonth;

  /// The page of the backups, and its line in the settings
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde'**
  String get backupTitle;

  /// At the top of that page, before the first one
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de sauvegarde'**
  String get backupNever;

  /// At the top of that page. {when} is « 12 décembre 2026 à 06:12 »
  ///
  /// In fr, this message translates to:
  /// **'Dernière sauvegarde : {when}'**
  String backupLast(String when);

  /// Under it. {size} is « 2,1 Mo »
  ///
  /// In fr, this message translates to:
  /// **'Taille du fichier : {size}'**
  String backupSize(String size);

  /// A day and an hour inside a sentence
  ///
  /// In fr, this message translates to:
  /// **'{day} à {time}'**
  String dayAndTime(String day, String time);

  /// The size of a small file
  ///
  /// In fr, this message translates to:
  /// **'{count} Ko'**
  String kilobytes(int count);

  /// The size of a file. {size} is « 2,1 »
  ///
  /// In fr, this message translates to:
  /// **'{size} Mo'**
  String megabytes(String size);

  /// The reminder, on that page and at the top of the settings
  ///
  /// In fr, this message translates to:
  /// **'Votre dernière sauvegarde n’est plus toute jeune, et vous avez écrit depuis.'**
  String get backupDue;

  /// The reminder in the same places, when no backup was ever made
  ///
  /// In fr, this message translates to:
  /// **'Vos données n’existent que sur ce téléphone. Sauvegardez-les.'**
  String get backupNone;

  /// The app was closed while the phone asked where to save
  ///
  /// In fr, this message translates to:
  /// **'La sauvegarde commencée le {when} n’est pas allée au bout. Si vous aviez choisi un endroit, son fichier est peut-être vide.'**
  String backupUnfinished(String when);

  /// What a backup is
  ///
  /// In fr, this message translates to:
  /// **'Toutes vos données dans un seul fichier, fermé par une phrase secrète que vous choisissez. Il s’ouvre aussi sur un autre téléphone, avec cette application.'**
  String get backupWhat;

  /// The button that makes a backup, and the title of its page
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarder maintenant'**
  String get backupNow;

  /// Why the button is off. Another one opens the page of the errors
  ///
  /// In fr, this message translates to:
  /// **'Pas de sauvegarde pour le moment : une anomalie dans vos données partirait avec elle. Corrigez-la d’abord.'**
  String get backupBlocked;

  /// Title over how old a backup may be
  ///
  /// In fr, this message translates to:
  /// **'Me le rappeler après'**
  String get backupRemind;

  /// A choice of that
  ///
  /// In fr, this message translates to:
  /// **'1 semaine'**
  String get remindWeek;

  /// A choice of that
  ///
  /// In fr, this message translates to:
  /// **'1 mois'**
  String get remindMonth;

  /// A choice of that
  ///
  /// In fr, this message translates to:
  /// **'3 mois'**
  String get remindQuarter;

  /// A choice of that
  ///
  /// In fr, this message translates to:
  /// **'Jamais'**
  String get remindNever;

  /// The first field for a new backup
  ///
  /// In fr, this message translates to:
  /// **'Phrase secrète'**
  String get passphrase;

  /// The second field
  ///
  /// In fr, this message translates to:
  /// **'La même, encore une fois'**
  String get passphraseAgain;

  /// Over the two fields
  ///
  /// In fr, this message translates to:
  /// **'Quelques mots que vous retiendrez, 12 caractères au moins. Personne ne peut les retrouver à votre place : gardez-les ailleurs que sur ce téléphone.'**
  String get passphraseHelp;

  /// Under the first field while it is short
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Encore 1 caractère} other{Encore {count} caractères}}'**
  String passphraseMissing(int count);

  /// How strong it is
  ///
  /// In fr, this message translates to:
  /// **'Facile à deviner'**
  String get passphraseWeak;

  /// How strong it is
  ///
  /// In fr, this message translates to:
  /// **'Assez difficile à deviner'**
  String get passphraseGood;

  /// How strong it is
  ///
  /// In fr, this message translates to:
  /// **'Très difficile à deviner'**
  String get passphraseStrong;

  /// Under the first field. A button takes it off
  ///
  /// In fr, this message translates to:
  /// **'Elle finit par un espace. Il en fait partie.'**
  String get passphraseSpace;

  /// That button
  ///
  /// In fr, this message translates to:
  /// **'Enlever l’espace'**
  String get passphraseSpaceOff;

  /// Read aloud: the eye beside a field
  ///
  /// In fr, this message translates to:
  /// **'Montrer la phrase'**
  String get passphraseShow;

  /// Read aloud: the eye beside a field that is shown
  ///
  /// In fr, this message translates to:
  /// **'Cacher la phrase'**
  String get passphraseHide;

  /// On the button that saves, when it is off
  ///
  /// In fr, this message translates to:
  /// **'Il manque des caractères'**
  String get passphraseTooShort;

  /// On the button that saves, when it is off
  ///
  /// In fr, this message translates to:
  /// **'Les deux phrases sont différentes'**
  String get passphraseDiffers;

  /// The button once the file is made: the phone then asks where
  ///
  /// In fr, this message translates to:
  /// **'Choisir où l’enregistrer'**
  String get backupWhere;

  /// While the file is made
  ///
  /// In fr, this message translates to:
  /// **'Préparation de la sauvegarde…'**
  String get backupWorking;

  /// Once the file is written
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde enregistrée'**
  String get backupSaved;

  /// The phone refused the file
  ///
  /// In fr, this message translates to:
  /// **'La sauvegarde n’a pas été enregistrée. Si vous remplaciez un fichier, il est peut-être abîmé : refaites une sauvegarde avant de compter dessus.'**
  String get backupNotSaved;

  /// The button that picks a backup, and the title of the page after
  ///
  /// In fr, this message translates to:
  /// **'Restaurer une sauvegarde'**
  String get restoreTitle;

  /// On the first page while it is empty
  ///
  /// In fr, this message translates to:
  /// **'J’ai une sauvegarde'**
  String get haveBackup;

  /// The one field of that page
  ///
  /// In fr, this message translates to:
  /// **'Phrase secrète de cette sauvegarde'**
  String get restorePassphrase;

  /// The button under it
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir la sauvegarde'**
  String get restoreOpen;

  /// While it is opened and tried out
  ///
  /// In fr, this message translates to:
  /// **'Ouverture de la sauvegarde…'**
  String get restoreOpening;

  /// What is in it
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Sauvegarde du {when} : aucune opération.} one{Sauvegarde du {when} : 1 opération.} other{Sauvegarde du {when} : {count} opérations.}}'**
  String restoreFound(String when, int count);

  /// The same for a file of an early version
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Cette sauvegarde ne dit pas sa date. Elle n’a aucune opération.} one{Cette sauvegarde ne dit pas sa date. Elle a 1 opération.} other{Cette sauvegarde ne dit pas sa date. Elle a {count} opérations.}}'**
  String restoreFoundUndated(int count);

  /// What a restore does, on the page and in the question
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{La sauvegarde remplacera tout ce qui est sur ce téléphone. Ce qu’elle ne contient pas sera perdu.} one{La sauvegarde remplacera tout ce qui est sur ce téléphone (1 opération). Ce qu’elle ne contient pas sera perdu.} other{La sauvegarde remplacera tout ce qui est sur ce téléphone ({count} opérations). Ce qu’elle ne contient pas sera perdu.}}'**
  String restoreReplaces(int count);

  /// The same when the ledger does not open
  ///
  /// In fr, this message translates to:
  /// **'Ce qui est sur ce téléphone ne s’ouvre pas. La sauvegarde prendra sa place, et le reste sera effacé.'**
  String get restoreErases;

  /// Title of the question
  ///
  /// In fr, this message translates to:
  /// **'Remplacer vos données ?'**
  String get restoreAsk;

  /// The yes of the question
  ///
  /// In fr, this message translates to:
  /// **'Restaurer'**
  String get restoreReplace;

  /// The button, once the backup is open
  ///
  /// In fr, this message translates to:
  /// **'Restaurer cette sauvegarde'**
  String get restoreDo;

  /// While the ledger is replaced
  ///
  /// In fr, this message translates to:
  /// **'Restauration en cours…'**
  String get restoreWorking;

  /// On the first page after a restore
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Votre sauvegarde est revenue. Elle n’avait aucune opération.} one{Votre sauvegarde est revenue, avec 1 opération.} other{Votre sauvegarde est revenue, avec {count} opérations.}}'**
  String restored(int count);

  /// On the first page, when the phone refused it after the erasing
  ///
  /// In fr, this message translates to:
  /// **'La sauvegarde n’est pas revenue, et ce téléphone est vide. Restaurez-la à nouveau : votre fichier n’a pas changé.'**
  String get restoredNot;

  /// A picked file is refused
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n’est pas une sauvegarde de cette application.'**
  String get backupIsNone;

  /// A picked file is refused
  ///
  /// In fr, this message translates to:
  /// **'Cette sauvegarde vient d’une version plus récente. Mettez l’application à jour, puis réessayez.'**
  String get backupIsNewer;

  /// A wrong passphrase. A changed file looks the same
  ///
  /// In fr, this message translates to:
  /// **'Cette phrase n’ouvre pas la sauvegarde. Vérifiez chaque lettre, les majuscules et les espaces.'**
  String get backupStaysClosed;

  /// A picked file is refused
  ///
  /// In fr, this message translates to:
  /// **'Cette sauvegarde est abîmée : elle ne peut pas être restaurée. Rien n’a changé sur ce téléphone.'**
  String get backupIsDamaged;

  /// The phone did not give the picked file
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n’a pas pu être lu. Copiez-le sur ce téléphone, puis réessayez.'**
  String get backupNotRead;

  /// A picked file is refused
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier est trop gros pour être une sauvegarde de cette application.'**
  String get backupTooLarge;

  /// The ledger was not free
  ///
  /// In fr, this message translates to:
  /// **'Une autre tâche utilise vos données. Rien n’a changé : réessayez dans un instant.'**
  String get restoreBusy;

  /// The phone is full
  ///
  /// In fr, this message translates to:
  /// **'Il n’y a pas assez de place sur ce téléphone. Rien n’a changé : libérez-en, puis réessayez.'**
  String get restoreNoSpace;

  /// Any other failure
  ///
  /// In fr, this message translates to:
  /// **'La restauration n’a pas abouti. Rien n’a changé sur ce téléphone.'**
  String get restoreFailed;

  /// On the page of the errors, over a button
  ///
  /// In fr, this message translates to:
  /// **'Si corriger ne suffit pas, vous pouvez restaurer une sauvegarde. La dernière est du {when} : ce que vous avez écrit depuis serait perdu.'**
  String healthRestore(String when);

  /// Once the file is made, before it has a place. {size} is « 2,1 Mo »
  ///
  /// In fr, this message translates to:
  /// **'Votre sauvegarde est prête : {size}.'**
  String backupReady(String size);

  /// Under it
  ///
  /// In fr, this message translates to:
  /// **'Choisissez où la garder. Ailleurs que sur ce téléphone, elle reste même si vous le perdez.'**
  String get backupReadyNext;

  /// The button that makes the file. Its place is asked after
  ///
  /// In fr, this message translates to:
  /// **'Préparer la sauvegarde'**
  String get backupPrepare;

  /// While the phone asks where, and writes the file
  ///
  /// In fr, this message translates to:
  /// **'Enregistrement…'**
  String get backupKeeping;

  /// The file could not be made
  ///
  /// In fr, this message translates to:
  /// **'La sauvegarde n’a pas pu être préparée. Rien n’a été enregistré.'**
  String get backupNotMade;

  /// Shown when the new ledger does not open, after the old one was erased to restore a backup
  ///
  /// In fr, this message translates to:
  /// **'Les données de ce téléphone ont été effacées, mais la sauvegarde n’est pas encore revenue. Réessayez, puis restaurez-la : votre fichier n’a pas changé.'**
  String get recoveryErased;

  /// Shown when the new ledger does not open, after the user asked to erase the old one
  ///
  /// In fr, this message translates to:
  /// **'Vos anciennes données ont été effacées, comme demandé. Les nouvelles ne s’ouvrent pas encore. Réessayez.'**
  String get recoveryStartedOver;

  /// Shown when the ledger does not open again, after a backup took its place
  ///
  /// In fr, this message translates to:
  /// **'Votre sauvegarde a remplacé les données de ce téléphone, mais elles ne s’ouvrent pas encore. Réessayez.'**
  String get recoveryRestored;

  /// Title of the page of the backups that go to Google Drive
  ///
  /// In fr, this message translates to:
  /// **'Google Drive'**
  String get driveTitle;

  /// What it does, before an account is connected
  ///
  /// In fr, this message translates to:
  /// **'Une sauvegarde part toute seule vers votre Google Drive quand quelque chose a changé. Votre phrase secrète la ferme avant qu’elle quitte le téléphone : Google ne peut pas la lire. L’application ne voit là-bas que ses propres fichiers.'**
  String get driveWhat;

  /// The button that opens the page of Google where an account is chosen
  ///
  /// In fr, this message translates to:
  /// **'Connecter Google Drive'**
  String get driveConnect;

  /// While the page of Google is up
  ///
  /// In fr, this message translates to:
  /// **'Connexion à Google…'**
  String get driveConnecting;

  /// The account that is connected
  ///
  /// In fr, this message translates to:
  /// **'Compte : {address}'**
  String driveAccount(String address);

  /// The account is connected, and no passphrase was given on this phone
  ///
  /// In fr, this message translates to:
  /// **'Il manque une phrase secrète : rien ne part sans elle.'**
  String get driveNoPassphrase;

  /// The button that opens the page of the passphrase
  ///
  /// In fr, this message translates to:
  /// **'Choisir une phrase secrète'**
  String get driveChoosePassphrase;

  /// After a restore, or a new start: the account is still connected and nothing is sent
  ///
  /// In fr, this message translates to:
  /// **'Les sauvegardes automatiques sont coupées pour les données de ce téléphone. Choisissez à quelle fréquence elles partent.'**
  String get driveOffHere;

  /// The same at the top of the settings
  ///
  /// In fr, this message translates to:
  /// **'Les sauvegardes automatiques vers Google Drive sont coupées pour ces données.'**
  String get driveOffShort;

  /// In the place of the date of the last one
  ///
  /// In fr, this message translates to:
  /// **'Rien n’a encore été envoyé'**
  String get driveNeverSent;

  /// When the last one was sent
  ///
  /// In fr, this message translates to:
  /// **'Dernier envoi : {when}'**
  String driveLastSent(String when);

  /// Above the choice of how often
  ///
  /// In fr, this message translates to:
  /// **'Une sauvegarde part'**
  String get driveHowOften;

  /// How often: chip
  ///
  /// In fr, this message translates to:
  /// **'Chaque jour'**
  String get driveDaily;

  /// How often: chip
  ///
  /// In fr, this message translates to:
  /// **'Chaque semaine'**
  String get driveWeekly;

  /// How often: chip
  ///
  /// In fr, this message translates to:
  /// **'Chaque mois'**
  String get driveMonthly;

  /// How often: chip. Nothing goes by itself
  ///
  /// In fr, this message translates to:
  /// **'Jamais'**
  String get driveNever;

  /// Under the choice of how often
  ///
  /// In fr, this message translates to:
  /// **'Seulement si quelque chose a changé. Google Drive garde les {count} dernières de ce téléphone : les plus anciennes vont à sa corbeille.'**
  String driveOnlyChanges(int count);

  /// The button that sends one at once
  ///
  /// In fr, this message translates to:
  /// **'Envoyer maintenant'**
  String get driveSendNow;

  /// While it is made and sent
  ///
  /// In fr, this message translates to:
  /// **'Envoi vers Google Drive…'**
  String get driveSending;

  /// It arrived, and was checked
  ///
  /// In fr, this message translates to:
  /// **'La sauvegarde est sur votre Google Drive.'**
  String get driveSent;

  /// Asked for on an empty ledger
  ///
  /// In fr, this message translates to:
  /// **'Il n’y a encore rien à sauvegarder. La première partira dès qu’il y aura quelque chose.'**
  String get driveEmpty;

  /// Another one is at work
  ///
  /// In fr, this message translates to:
  /// **'Un envoi est déjà en cours.'**
  String get driveBusy;

  /// No connection, or it is busy
  ///
  /// In fr, this message translates to:
  /// **'Google Drive ne répond pas pour le moment. L’application réessaiera d’elle-même.'**
  String get driveLater;

  /// The user asked for something that is not tried again by itself
  ///
  /// In fr, this message translates to:
  /// **'Google Drive ne répond pas. Vérifiez votre connexion, puis réessayez.'**
  String get driveNoAnswer;

  /// The permission ended or was taken back
  ///
  /// In fr, this message translates to:
  /// **'Google demande de vous connecter à nouveau. Rien ne part en attendant.'**
  String get driveReconnect;

  /// No room left there
  ///
  /// In fr, this message translates to:
  /// **'Votre Google Drive est plein. Rien ne part en attendant : faites-y de la place.'**
  String get driveFull;

  /// Anything else it answered
  ///
  /// In fr, this message translates to:
  /// **'Google Drive a refusé la dernière sauvegarde, ou ne l’a pas gardée telle quelle. L’application réessaiera.'**
  String get driveRefused;

  /// The secure storage lost the key
  ///
  /// In fr, this message translates to:
  /// **'Le téléphone n’a plus votre phrase secrète. Donnez-la à nouveau : rien ne part en attendant.'**
  String get driveKeyLost;

  /// The last one is much older than the choice of how often
  ///
  /// In fr, this message translates to:
  /// **'Rien n’est arrivé sur Google Drive depuis trop longtemps, alors qu’une sauvegarde est attendue.'**
  String get driveLate;

  /// The page of Google was closed, or answered no
  ///
  /// In fr, this message translates to:
  /// **'Google n’a pas donné l’accès. Rien n’a changé.'**
  String get driveNotAllowed;

  /// The secure storage refused
  ///
  /// In fr, this message translates to:
  /// **'La mémoire protégée du téléphone n’a pas répondu. Réessayez.'**
  String get driveNotKept;

  /// It was deleted meanwhile
  ///
  /// In fr, this message translates to:
  /// **'Cette sauvegarde n’est plus sur votre Google Drive.'**
  String get driveGone;

  /// A line that opens the page of the passphrase
  ///
  /// In fr, this message translates to:
  /// **'Changer de phrase secrète'**
  String get driveOtherPassphrase;

  /// Above the two fields
  ///
  /// In fr, this message translates to:
  /// **'Elle ferme chaque sauvegarde qui part. Le téléphone garde la clé qui en vient, jamais la phrase : retenez-la, personne ne peut la retrouver. Sans elle, une sauvegarde ne s’ouvre plus.'**
  String get drivePassphraseHelp;

  /// Added when there was one before
  ///
  /// In fr, this message translates to:
  /// **'Les sauvegardes déjà envoyées gardent leur ancienne phrase.'**
  String get drivePassphraseOld;

  /// The button that ends the page of the passphrase
  ///
  /// In fr, this message translates to:
  /// **'Commencer les sauvegardes'**
  String get driveStart;

  /// A line that opens the list
  ///
  /// In fr, this message translates to:
  /// **'Voir les sauvegardes'**
  String get driveList;

  /// The list has nothing
  ///
  /// In fr, this message translates to:
  /// **'Aucune sauvegarde de cette application sur ce Google Drive.'**
  String get driveListEmpty;

  /// Above the list
  ///
  /// In fr, this message translates to:
  /// **'Touchez une sauvegarde pour la restaurer.'**
  String get driveListHelp;

  /// Under the date of a backup: its size, and the phone it came from
  ///
  /// In fr, this message translates to:
  /// **'{size}, {phone}'**
  String driveFileFrom(String size, String phone);

  /// While it comes from Google Drive
  ///
  /// In fr, this message translates to:
  /// **'Réception de la sauvegarde…'**
  String get driveDownloading;

  /// The button beside a backup, for a screen reader
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la sauvegarde du {when}'**
  String driveDelete(String when);

  /// Question
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cette sauvegarde ?'**
  String get driveDeleteAsk;

  /// Under the question
  ///
  /// In fr, this message translates to:
  /// **'Celle du {when}. Elle va à la corbeille de Google Drive, qui la garde 30 jours.'**
  String driveDeleteBody(String when);

  /// The last one is never deleted
  ///
  /// In fr, this message translates to:
  /// **'C’est la seule qui reste : elle n’est pas supprimée.'**
  String get driveLastOne;

  /// The button that forgets the account, and the action of the question
  ///
  /// In fr, this message translates to:
  /// **'Déconnecter'**
  String get driveDisconnect;

  /// Question
  ///
  /// In fr, this message translates to:
  /// **'Déconnecter Google Drive ?'**
  String get driveDisconnectAsk;

  /// Under the question
  ///
  /// In fr, this message translates to:
  /// **'Plus rien ne partira. Vos sauvegardes restent sur votre Google Drive. Pour retirer aussi l’accès : les réglages de votre compte Google, puis les applications connectées.'**
  String get driveDisconnectBody;

  /// Title of the choice between Google Drive and a file
  ///
  /// In fr, this message translates to:
  /// **'Où est votre sauvegarde ?'**
  String get restoreWhere;

  /// One of the two
  ///
  /// In fr, this message translates to:
  /// **'Dans un fichier'**
  String get restoreFromFile;

  /// Under the address of Google
  ///
  /// In fr, this message translates to:
  /// **'Ce qui est envoyé : vos sauvegardes, fermées par votre phrase secrète, avec leur date, le modèle du téléphone et un numéro tiré au hasard pour cette installation.'**
  String get contactsDriveSends;

  /// Under it
  ///
  /// In fr, this message translates to:
  /// **'Quand : jamais avant que vous connectiez Google Drive. Ensuite, à la fréquence choisie, et à chaque action que vous demandez sur la page de Google Drive ou dans la liste de vos sauvegardes.'**
  String get contactsDriveWhen;

  /// Under it
  ///
  /// In fr, this message translates to:
  /// **'Google voit l’adresse de votre connexion et le compte choisi. Les services Google du téléphone font la connexion à ce compte.'**
  String get contactsDriveWho;

  /// Under its name, on the page of the backups, before it is switched on
  ///
  /// In fr, this message translates to:
  /// **'Des sauvegardes qui partent toutes seules'**
  String get driveWhatShort;

  /// While something short is done with Google Drive
  ///
  /// In fr, this message translates to:
  /// **'Un instant…'**
  String get driveWorking;

  /// Why Google Drive cannot be connected
  ///
  /// In fr, this message translates to:
  /// **'Google Drive ne s’utilise ici qu’avec les services Google Play à jour sur ce téléphone.'**
  String get driveNoServices;

  /// The phone or the ledger refused something that has to do with Google Drive
  ///
  /// In fr, this message translates to:
  /// **'Cela n’a pas abouti. Vos données sont intactes : réessayez.'**
  String get driveNotDone;

  /// After another passphrase was chosen, when no backup goes at once
  ///
  /// In fr, this message translates to:
  /// **'Cette phrase secrète fermera les prochaines sauvegardes.'**
  String get drivePassphraseKept;

  /// Switch in the settings, and name of the button with an eye once the amounts are shown.
  ///
  /// In fr, this message translates to:
  /// **'Masquer les montants'**
  String get hideAmounts;

  /// Under the switch that hides the amounts.
  ///
  /// In fr, this message translates to:
  /// **'Un œil sur la page, ou un appui sur un montant, les affiche tous. Ils sont de nouveau masqués quand on quitte l’application.'**
  String get hideAmountsNote;

  /// Under the switch that hides the amounts, on Android 13 and later.
  ///
  /// In fr, this message translates to:
  /// **'Tant que ce réglage est actif, les captures d’écran sont bloquées.'**
  String get hideAmountsBlocks;

  /// Under the switch that hides the amounts, before Android 13.
  ///
  /// In fr, this message translates to:
  /// **'Sur cette version d’Android, les captures d’écran sont toujours bloquées : le même réglage du téléphone cache l’application dans la liste des applications ouvertes.'**
  String get screenshotsAlwaysBlocked;

  /// Name of the button with an eye while the amounts are hidden.
  ///
  /// In fr, this message translates to:
  /// **'Afficher les montants'**
  String get showAmounts;

  /// What a screen reader says in the place of a hidden amount.
  ///
  /// In fr, this message translates to:
  /// **'montant masqué'**
  String get amountIsHidden;

  /// The page of the lock, and its line in the settings
  ///
  /// In fr, this message translates to:
  /// **'Verrouillage'**
  String get lockTitle;

  /// Title of the page that asks for the PIN
  ///
  /// In fr, this message translates to:
  /// **'Votre code'**
  String get lockHello;

  /// Read out by a screen reader as the PIN is typed: how many digits there are
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun chiffre} one{1 chiffre} other{{count} chiffres}}'**
  String lockDigits(int count);

  /// The button that tries the PIN
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir'**
  String get lockOpen;

  /// The button that asks for a finger or a face, and the switch that allows it
  ///
  /// In fr, this message translates to:
  /// **'Empreinte ou visage'**
  String get lockFinger;

  /// In the question of the phone for a finger or a face
  ///
  /// In fr, this message translates to:
  /// **'Pour confirmer que c’est vous'**
  String get lockFingerReason;

  /// Closes the question of the phone for a finger or a face
  ///
  /// In fr, this message translates to:
  /// **'Taper le code'**
  String get lockFingerNo;

  /// After a wrong PIN
  ///
  /// In fr, this message translates to:
  /// **'Ce n’est pas le bon code.'**
  String get lockWrong;

  /// After five wrong PINs, in the last minute of the wait
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Trop d’essais. Réessayez dans 1 seconde.} other{Trop d’essais. Réessayez dans {count} secondes.}}'**
  String lockWaitSeconds(int count);

  /// After five wrong PINs, before the last minute of the wait
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Trop d’essais. Réessayez dans 1 minute.} other{Trop d’essais. Réessayez dans {count} minutes.}}'**
  String lockWaitMinutes(int count);

  /// A PIN or a passphrase could not be tried, because the phone refused to write
  ///
  /// In fr, this message translates to:
  /// **'La vérification n’a pas pu se faire. Le téléphone n’a peut-être plus de place : libérez-en, puis réessayez.'**
  String get lockNotTried;

  /// The button for one who forgot the PIN, and the title of its page
  ///
  /// In fr, this message translates to:
  /// **'Code oublié'**
  String get lockForgotten;

  /// On the page of the forgotten PIN, above the button for a finger
  ///
  /// In fr, this message translates to:
  /// **'Votre empreinte ou votre visage suffit pour choisir un autre code.'**
  String get lockForgottenFinger;

  /// On the page of the forgotten PIN, above the field for the passphrase
  ///
  /// In fr, this message translates to:
  /// **'La phrase secrète de votre dernière sauvegarde, celle du {when}, permet d’en choisir un autre.'**
  String lockForgottenPassphrase(String when);

  /// After a wrong passphrase on the page of the forgotten PIN
  ///
  /// In fr, this message translates to:
  /// **'Ce n’est pas la phrase de cette sauvegarde. Vérifiez chaque lettre, les majuscules et les espaces.'**
  String get lockPassphraseWrong;

  /// Button and title: another PIN in the place of the forgotten one, or of the one in use
  ///
  /// In fr, this message translates to:
  /// **'Choisir un autre code'**
  String get lockChooseOther;

  /// On the page of the forgotten PIN, above the button that erases
  ///
  /// In fr, this message translates to:
  /// **'Sinon, la seule issue est d’effacer l’application, puis de restaurer une sauvegarde dont vous connaissez la phrase secrète, si vous en avez une.'**
  String get lockForgottenErase;

  /// On the page of the forgotten PIN when neither a finger nor a passphrase can help, above the button that erases
  ///
  /// In fr, this message translates to:
  /// **'La seule issue est d’effacer l’application, puis de restaurer une sauvegarde dont vous connaissez la phrase secrète, si vous en avez une.'**
  String get lockForgottenOnly;

  /// Button on the page that erases everything. Opens the page of the backups.
  ///
  /// In fr, this message translates to:
  /// **'Faire d’abord une sauvegarde'**
  String get eraseBackupFirst;

  /// Before everything is erased, when Google Drive is connected and this ledger was never saved
  ///
  /// In fr, this message translates to:
  /// **'L’application ne connaît aucune sauvegarde de ces données. S’il y en a déjà sur Google Drive, elles y restent. Chacune ne s’ouvre qu’avec sa phrase secrète.'**
  String get eraseDriveKeeps;

  /// On the page that erases everything, when a Google account is connected. The app cannot take that access back by itself.
  ///
  /// In fr, this message translates to:
  /// **'L’accès donné à Google Drive reste dans votre compte Google. Pour le retirer : les réglages de ce compte, puis les applications connectées.'**
  String get eraseDriveAccess;

  /// The button to the page that erases the app
  ///
  /// In fr, this message translates to:
  /// **'Tout effacer'**
  String get lockErase;

  /// Before the app is erased
  ///
  /// In fr, this message translates to:
  /// **'Votre dernière sauvegarde est du {when}. Ce que vous avez écrit depuis sera perdu.'**
  String lockEraseLast(String when);

  /// Before the app is erased, when it knows of no backup. There may be some that it does not know
  ///
  /// In fr, this message translates to:
  /// **'L’application ne connaît aucune sauvegarde de ces données. Sans sauvegarde, tout sera perdu.'**
  String get lockEraseNone;

  /// Before the app is erased
  ///
  /// In fr, this message translates to:
  /// **'Vos sauvegardes gardées dans un fichier ou sur Google Drive restent où elles sont. Chacune ne s’ouvre qu’avec sa phrase secrète.'**
  String get lockEraseKeeps;

  /// The phone refused to begin erasing
  ///
  /// In fr, this message translates to:
  /// **'Rien n’a pu être effacé. Réessayez.'**
  String get lockNotErased;

  /// The app does not open, because the phone holds on to something that was to be erased
  ///
  /// In fr, this message translates to:
  /// **'L’effacement que vous avez demandé n’est pas terminé. Réessayez.'**
  String get recoveryNotErased;

  /// Button and title: a PIN, where there is none
  ///
  /// In fr, this message translates to:
  /// **'Choisir un code'**
  String get lockChoose;

  /// Under the title when a PIN is chosen
  ///
  /// In fr, this message translates to:
  /// **'De 4 à 12 chiffres'**
  String get lockChooseHelp;

  /// Title when the new PIN is typed a second time
  ///
  /// In fr, this message translates to:
  /// **'Le même, encore une fois'**
  String get lockAgain;

  /// The new PIN was not typed the same twice
  ///
  /// In fr, this message translates to:
  /// **'Les deux codes sont différents. Recommencez.'**
  String get lockDiffers;

  /// Goes on to the next step
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get next;

  /// What the lock does, on its page in the settings
  ///
  /// In fr, this message translates to:
  /// **'L’application demande votre empreinte, votre visage ou un code quand vous revenez. Ce verrou ferme l’écran. Vos données, elles, sont toujours chiffrées, avec ou sans lui.'**
  String get lockWhat;

  /// What happens when the PIN is forgotten, on the page of the lock, while no finger opens the app
  ///
  /// In fr, this message translates to:
  /// **'Code oublié : la phrase secrète de votre dernière sauvegarde permet d’en choisir un autre. Sans elle, la seule issue est d’effacer l’application, puis de restaurer une sauvegarde dont vous connaissez la phrase secrète.'**
  String get lockForgottenSay;

  /// What happens when the PIN is forgotten, on the page of the lock, while a finger or a face opens the app too
  ///
  /// In fr, this message translates to:
  /// **'Code oublié : votre empreinte ou votre visage, ou la phrase secrète de votre dernière sauvegarde, permet d’en choisir un autre. Sans l’un ni l’autre, la seule issue est d’effacer l’application, puis de restaurer une sauvegarde dont vous connaissez la phrase secrète.'**
  String get lockForgottenSayFinger;

  /// The same while no backup can help yet, when a finger or a face opens the app.
  ///
  /// In fr, this message translates to:
  /// **'Code oublié : votre empreinte ou votre visage permet d’en choisir un autre. Sinon, la seule issue est d’effacer l’application, puis de restaurer une sauvegarde dont vous connaissez la phrase secrète, si vous en avez une.'**
  String get lockForgottenSayFingerOnly;

  /// The same while nothing can help yet. A sentence on the last backup follows.
  ///
  /// In fr, this message translates to:
  /// **'Code oublié : pour l’instant, la seule issue est d’effacer l’application. La phrase secrète d’une sauvegarde permettra d’en choisir un autre.'**
  String get lockForgottenSayNothing;

  /// On the page of the lock, when there is no backup
  ///
  /// In fr, this message translates to:
  /// **'Vous n’avez pas encore de sauvegarde. Mieux vaut commencer par là.'**
  String get lockNoBackup;

  /// On the page of the lock, when the last backup was made by a version that kept no mark of its passphrase
  ///
  /// In fr, this message translates to:
  /// **'Votre dernière sauvegarde ne permet pas encore de remplacer un code oublié. Une nouvelle le permettra.'**
  String get lockOldBackup;

  /// Asked once the PIN is chosen
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir aussi avec votre empreinte ou votre visage ?'**
  String get lockFingerAsk;

  /// Under that question
  ///
  /// In fr, this message translates to:
  /// **'Le code reste demandé quand le téléphone ne vous reconnaît pas.'**
  String get lockFingerAskBody;

  /// Answers that question
  ///
  /// In fr, this message translates to:
  /// **'Oui'**
  String get lockFingerYes;

  /// Answers that question
  ///
  /// In fr, this message translates to:
  /// **'Le code suffit'**
  String get lockFingerLater;

  /// When the phone refuses to read a finger or a face: too many tries, for instance. Its own code is the one of the phone, not of the app
  ///
  /// In fr, this message translates to:
  /// **'Le téléphone ne lit plus d’empreinte ni de visage pour l’instant. Réessayez plus tard, ou une fois le téléphone déverrouillé avec son propre code.'**
  String get lockFingerNotAsked;

  /// The finger was to be allowed, and was not recognised
  ///
  /// In fr, this message translates to:
  /// **'Le téléphone ne vous a pas reconnu : rien n’a changé.'**
  String get lockFingerNot;

  /// Title of the choices of the delay
  ///
  /// In fr, this message translates to:
  /// **'Se verrouille après'**
  String get lockWhen;

  /// The app locks each time it is left
  ///
  /// In fr, this message translates to:
  /// **'Dès la sortie'**
  String get lockAtOnce;

  /// The app locks after so long away
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{1 minute} other{{count} minutes}}'**
  String lockMinutes(int count);

  /// The button that switches the lock off
  ///
  /// In fr, this message translates to:
  /// **'Enlever le verrouillage'**
  String get lockOff;

  /// After the lock was switched off
  ///
  /// In fr, this message translates to:
  /// **'Le verrouillage est enlevé.'**
  String get lockOffDone;

  /// After the lock was switched on
  ///
  /// In fr, this message translates to:
  /// **'L’application se verrouille maintenant.'**
  String get lockOnDone;

  /// After another PIN was chosen
  ///
  /// In fr, this message translates to:
  /// **'Votre nouveau code est enregistré.'**
  String get lockChanged;

  /// On the page of the lock, on Android
  ///
  /// In fr, this message translates to:
  /// **'L’aperçu des applications récentes ne montre jamais vos données. Jusqu’à Android 12, cela bloque aussi les captures d’écran.'**
  String get lockShots;

  /// On the page of the lock, on an iPhone
  ///
  /// In fr, this message translates to:
  /// **'L’aperçu des applications récentes ne montre jamais vos données.'**
  String get lockShotsPhone;

  /// After a restore, when this phone has no lock: the way to its page
  ///
  /// In fr, this message translates to:
  /// **'Verrouiller l’application'**
  String get lockOffer;

  /// Under the name of a payee: a payment that is much higher than the others. {usual} is in the middle of the earlier ones.
  ///
  /// In fr, this message translates to:
  /// **'{amount} le {day}, contre environ {usual} d’habitude, d’après {count} paiements.'**
  String insightUnusual(String amount, String day, String usual, int count);

  /// Under the name of a payee: the same amount again on one day. It blames nobody: both can be right.
  ///
  /// In fr, this message translates to:
  /// **'{count} paiements de {amount} le {day} : l’un a peut-être été saisi ou débité en double.'**
  String insightAgainThatDay(String amount, int count, String day);

  /// The same over two or three days.
  ///
  /// In fr, this message translates to:
  /// **'{count} paiements de {amount} entre le {first} et le {last} : l’un a peut-être été saisi ou débité en double.'**
  String insightAgain(String amount, int count, String first, String last);

  /// Opens the payments an insight rests on.
  ///
  /// In fr, this message translates to:
  /// **'Voir les paiements'**
  String get insightSee;

  /// Opens the limit an insight is about.
  ///
  /// In fr, this message translates to:
  /// **'Voir la limite'**
  String get insightSeeLimit;

  /// The insight is right, and is not said again.
  ///
  /// In fr, this message translates to:
  /// **'C’est normal'**
  String get insightNormal;

  /// Hides an insight about a limit, until it says something else.
  ///
  /// In fr, this message translates to:
  /// **'Masquer'**
  String get insightPutAway;

  /// Opens the bill whose price changed.
  ///
  /// In fr, this message translates to:
  /// **'Voir les dates'**
  String get insightSeeDates;

  /// Opens the subscriptions behind their total.
  ///
  /// In fr, this message translates to:
  /// **'Voir les abonnements'**
  String get insightSeeSubscriptions;

  /// What the subscriptions charged in one currency add up to.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} abonnement} other{{count} abonnements}} : {month} par mois, {year} par an.'**
  String insightSubscriptions(int count, String month, String year);

  /// Switch of a kind of insight.
  ///
  /// In fr, this message translates to:
  /// **'Prix qui changent'**
  String get insightsPrices;

  /// Under insightsPrices.
  ///
  /// In fr, this message translates to:
  /// **'Une facture ou un abonnement débité à un autre prix que celui convenu.'**
  String get insightsPricesHelp;

  /// Switch of a kind of insight.
  ///
  /// In fr, this message translates to:
  /// **'Total des abonnements'**
  String get insightsSubscriptions;

  /// Under insightsSubscriptions.
  ///
  /// In fr, this message translates to:
  /// **'Ce qu’ils coûtent par mois et par an, dès qu’il y en a deux.'**
  String get insightsSubscriptionsHelp;

  /// Switch of what the first page says of the bills to come.
  ///
  /// In fr, this message translates to:
  /// **'Paiements proches'**
  String get insightsWeek;

  /// Under insightsWeek.
  ///
  /// In fr, this message translates to:
  /// **'Sur l’accueil, ce qui est à payer dans les {days} jours.'**
  String insightsWeekHelp(int days);

  /// On the first page, beside a total, and title of the page behind it.
  ///
  /// In fr, this message translates to:
  /// **'À payer dans les {days} jours'**
  String homeSoon(int days);

  /// In place of homeSoonNext when no bill is due soon.
  ///
  /// In fr, this message translates to:
  /// **'Rien à payer ces jours-ci.'**
  String get homeSoonNone;

  /// Under homeSoon: how many payments, and the next one.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{name}, {day}} other{{count} paiements. Prochain : {name}, {day}}}'**
  String homeSoonNext(int count, String name, String day);

  /// Beside a subscription: what it costs in a year.
  ///
  /// In fr, this message translates to:
  /// **'{amount} par an'**
  String subscriptionYear(String amount);

  /// On the page of the subscriptions, when none goes on.
  ///
  /// In fr, this message translates to:
  /// **'Aucun abonnement en cours.'**
  String get subscriptionsNone;

  /// After an insight was put away. An undo stands beside it.
  ///
  /// In fr, this message translates to:
  /// **'Ce ne sera plus signalé.'**
  String get insightHidden;

  /// On the page behind an insight, in place of what it said, once that no longer holds.
  ///
  /// In fr, this message translates to:
  /// **'Il n’y a plus rien à signaler sur ces paiements.'**
  String get insightGone;

  /// Title of the page where each kind of insight has a switch, and the way to it.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui est signalé'**
  String get insightsChoose;

  /// Switch of a kind of insight.
  ///
  /// In fr, this message translates to:
  /// **'Limites à surveiller'**
  String get insightsLimits;

  /// Under that switch.
  ///
  /// In fr, this message translates to:
  /// **'Une limite dépassée, ou qui le sera avant la fin de sa période.'**
  String get insightsLimitsHelp;

  /// Switch of a kind of insight.
  ///
  /// In fr, this message translates to:
  /// **'Montants inhabituels'**
  String get insightsUnusual;

  /// Under that switch.
  ///
  /// In fr, this message translates to:
  /// **'Un paiement bien plus élevé que d’habitude au même endroit. L’application compare à partir du septième paiement.'**
  String get insightsUnusualHelp;

  /// Switch of a kind of insight.
  ///
  /// In fr, this message translates to:
  /// **'Paiements en double'**
  String get insightsAgain;

  /// Under that switch.
  ///
  /// In fr, this message translates to:
  /// **'Le même montant au même endroit, à deux jours d’écart au plus.'**
  String get insightsAgainHelp;

  /// How many the user has put away.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} conseil est masqué.} other{{count} conseils sont masqués.}}'**
  String insightsHidden(int count);

  /// Button under that sentence.
  ///
  /// In fr, this message translates to:
  /// **'Les signaler de nouveau'**
  String get insightsBringBack;

  /// Button of that card.
  ///
  /// In fr, this message translates to:
  /// **'Voir les conseils'**
  String get homeInsightsSee;

  /// Under the amount of an expense that is typed, when it is much higher than the others at that payee.
  ///
  /// In fr, this message translates to:
  /// **'D’habitude, vous y payez environ {amount}.'**
  String insightUsualHere(String amount);

  /// Title of a card of the first page, in a new ledger: what to write down first
  ///
  /// In fr, this message translates to:
  /// **'Pour voir ce qui vient'**
  String get firstSteps;

  /// A line of that card. It opens the form of an income that comes back
  ///
  /// In fr, this message translates to:
  /// **'Votre prochain revenu'**
  String get firstIncome;

  /// Under it
  ///
  /// In fr, this message translates to:
  /// **'Son montant et sa date'**
  String get firstIncomeWhy;

  /// A line of that card. It opens the form of a bill
  ///
  /// In fr, this message translates to:
  /// **'Vos premières factures'**
  String get firstBills;

  /// Under it, when there is none
  ///
  /// In fr, this message translates to:
  /// **'Loyer, téléphone, abonnement : trois suffisent pour commencer'**
  String get firstBillsWhy;

  /// The same, when some are there
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} notée sur {most}} other{{count} notées sur {most}}}'**
  String firstBillsSome(int count, int most);

  /// After that card was hidden. An undo stands beside it.
  ///
  /// In fr, this message translates to:
  /// **'C’est masqué.'**
  String get firstStepsHidden;

  /// The button that hides that card for good
  ///
  /// In fr, this message translates to:
  /// **'Masquer'**
  String get firstStepsHide;

  /// Button of the Plan tab.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une échéance'**
  String get seriesAdd;

  /// Title of the form.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle échéance'**
  String get seriesNew;

  /// Title of the form, and its button.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get seriesEdit;

  /// What comes back: rent, electricity.
  ///
  /// In fr, this message translates to:
  /// **'Facture'**
  String get seriesBill;

  /// What comes back: a streaming service.
  ///
  /// In fr, this message translates to:
  /// **'Abonnement'**
  String get seriesSubscription;

  /// Title of a list.
  ///
  /// In fr, this message translates to:
  /// **'Factures'**
  String get seriesBills;

  /// Title of a list.
  ///
  /// In fr, this message translates to:
  /// **'Abonnements'**
  String get seriesSubscriptions;

  /// Title of the list of what nothing is expected of any more.
  ///
  /// In fr, this message translates to:
  /// **'Terminés'**
  String get seriesOver;

  /// Title of what is due next.
  ///
  /// In fr, this message translates to:
  /// **'À venir'**
  String get seriesUpcoming;

  /// Title of the dates of one bill.
  ///
  /// In fr, this message translates to:
  /// **'Dates passées'**
  String get seriesHistory;

  /// When there are bills and none is near.
  ///
  /// In fr, this message translates to:
  /// **'Rien à payer dans les prochaines semaines.'**
  String get seriesNothingDue;

  /// Button under the coming weeks.
  ///
  /// In fr, this message translates to:
  /// **'Voir trois mois'**
  String get seriesMoreWeeks;

  /// Button under the past dates.
  ///
  /// In fr, this message translates to:
  /// **'Voir plus de dates'**
  String get seriesMoreDates;

  /// Title of what was due before today.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get seriesWaiting;

  /// Title of a week.
  ///
  /// In fr, this message translates to:
  /// **'Cette semaine'**
  String get seriesThisWeek;

  /// Title of a week.
  ///
  /// In fr, this message translates to:
  /// **'La semaine prochaine'**
  String get seriesNextWeek;

  /// Title of a week.
  ///
  /// In fr, this message translates to:
  /// **'Semaine du {day}'**
  String seriesWeekOf(String day);

  /// Under the name of a week, with a total for each currency.
  ///
  /// In fr, this message translates to:
  /// **'À payer : {amounts}'**
  String seriesToPay(String amounts);

  /// Under the name of a week, with a total for each currency.
  ///
  /// In fr, this message translates to:
  /// **'À recevoir : {amounts}'**
  String seriesToGet(String amounts);

  /// How often it comes back.
  ///
  /// In fr, this message translates to:
  /// **'Une seule fois'**
  String get seriesOnce;

  /// How often it comes back.
  ///
  /// In fr, this message translates to:
  /// **'Une semaine sur deux'**
  String get seriesTwoWeeks;

  /// How often it comes back.
  ///
  /// In fr, this message translates to:
  /// **'Tous les {count} mois'**
  String seriesMonths(int count);

  /// How often it comes back.
  ///
  /// In fr, this message translates to:
  /// **'Chaque année'**
  String get seriesEveryYear;

  /// How often it comes back, with the days of the week.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Chaque semaine, le {days}} =2{Une semaine sur deux, le {days}} other{Toutes les {count} semaines, le {days}}}'**
  String seriesWeekly(int count, String days);

  /// How often it comes back, with the day of the month.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Chaque mois, le {day}} other{Tous les {count} mois, le {day}}}'**
  String seriesMonthly(int count, String day);

  /// How often it comes back.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Chaque mois, le dernier jour} other{Tous les {count} mois, le dernier jour}}'**
  String seriesLastDay(int count);

  /// How often it comes back, with the day of the year.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Chaque année, le {day}} other{Tous les {count} ans, le {day}}}'**
  String seriesYearly(int count, String day);

  /// What became of a date, and the button that says so.
  ///
  /// In fr, this message translates to:
  /// **'Payé'**
  String get seriesPaid;

  /// The same for an income.
  ///
  /// In fr, this message translates to:
  /// **'Reçu'**
  String get seriesReceived;

  /// The same for a transfer.
  ///
  /// In fr, this message translates to:
  /// **'Fait'**
  String get seriesMoved;

  /// A date that nothing paid after five days.
  ///
  /// In fr, this message translates to:
  /// **'Non payé'**
  String get seriesMissed;

  /// The same for an income.
  ///
  /// In fr, this message translates to:
  /// **'Non reçu'**
  String get seriesNotReceived;

  /// What became of a date.
  ///
  /// In fr, this message translates to:
  /// **'Sauté'**
  String get seriesSkipped;

  /// Button: nothing is to be paid that time.
  ///
  /// In fr, this message translates to:
  /// **'Sauter cette fois'**
  String get seriesSkip;

  /// Button: it is to be paid after all.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus sauter'**
  String get seriesUnskip;

  /// Said after the button, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'De nouveau attendu'**
  String get seriesUnskipped;

  /// Button: an entry that is there paid it.
  ///
  /// In fr, this message translates to:
  /// **'Choisir l’opération'**
  String get seriesLink;

  /// Said after the choice, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'Opération associée'**
  String get seriesLinked;

  /// Button: the entry that was found did not pay it.
  ///
  /// In fr, this message translates to:
  /// **'Ce n’est pas ce paiement'**
  String get seriesRefuse;

  /// Said after the button, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'Paiement écarté'**
  String get seriesRefused;

  /// Button of a date that was paid.
  ///
  /// In fr, this message translates to:
  /// **'Voir l’opération'**
  String get seriesSeeEntry;

  /// Button of a date: opens the page of the bill.
  ///
  /// In fr, this message translates to:
  /// **'Voir toutes les dates'**
  String get seriesSee;

  /// Title of the entries to choose from.
  ///
  /// In fr, this message translates to:
  /// **'Quelle opération ?'**
  String get seriesWhich;

  /// When there is nothing to choose from.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération libre autour de cette date.'**
  String get seriesNoneNear;

  /// Title of a choice of days.
  ///
  /// In fr, this message translates to:
  /// **'Payé quel jour ?'**
  String get seriesWhenPaid;

  /// Title of a choice of days.
  ///
  /// In fr, this message translates to:
  /// **'Reçu quel jour ?'**
  String get seriesWhenReceived;

  /// Opens a calendar.
  ///
  /// In fr, this message translates to:
  /// **'Un autre jour…'**
  String get anotherDay;

  /// A date that was paid on another day: Paid on Dec 7.
  ///
  /// In fr, this message translates to:
  /// **'{state} le {day}'**
  String seriesStateOn(String state, String day);

  /// After the date or the schedule.
  ///
  /// In fr, this message translates to:
  /// **'montant variable'**
  String get seriesVariableShort;

  /// After the account.
  ///
  /// In fr, this message translates to:
  /// **'prélevé automatiquement'**
  String get seriesAutopayShort;

  /// After the schedule.
  ///
  /// In fr, this message translates to:
  /// **'prochaine le {day}'**
  String seriesNext(String day);

  /// After the next date.
  ///
  /// In fr, this message translates to:
  /// **'essai jusqu’au {day}'**
  String seriesTrialUntil(String day);

  /// On the page of a subscription.
  ///
  /// In fr, this message translates to:
  /// **'Essai jusqu’au {day}, puis {price}'**
  String seriesTrialThen(String day, String price);

  /// After the next date.
  ///
  /// In fr, this message translates to:
  /// **'à résilier au plus tard le {day}'**
  String seriesCancelBefore(String day);

  /// On the page of a subscription.
  ///
  /// In fr, this message translates to:
  /// **'Dernier jour pour résilier : {day}'**
  String seriesCancelBeforeFull(String day);

  /// On the page of a subscription.
  ///
  /// In fr, this message translates to:
  /// **'Le préavis n’est pas renseigné : le dernier jour pour résilier est inconnu.'**
  String get seriesNoNotice;

  /// After the next date.
  ///
  /// In fr, this message translates to:
  /// **'résiliation prévue le {day}'**
  String seriesPlanned(String day);

  /// On the page of a subscription.
  ///
  /// In fr, this message translates to:
  /// **'Résiliation prévue : {day}'**
  String seriesPlannedFull(String day);

  /// On the page of a subscription.
  ///
  /// In fr, this message translates to:
  /// **'Engagement jusqu’au {day}'**
  String seriesCommitted(String day);

  /// In the place of the schedule, before that day.
  ///
  /// In fr, this message translates to:
  /// **'Se termine le {day}'**
  String seriesEnds(String day);

  /// In the place of the schedule.
  ///
  /// In fr, this message translates to:
  /// **'Terminé le {day}'**
  String seriesEnded(String day);

  /// In the place of the schedule.
  ///
  /// In fr, this message translates to:
  /// **'Compte archivé : plus rien n’est attendu'**
  String get seriesAccountClosed;

  /// A price that is agreed for later.
  ///
  /// In fr, this message translates to:
  /// **'À partir du {day} : {price}'**
  String seriesLater(String day, String price);

  /// Title of a card.
  ///
  /// In fr, this message translates to:
  /// **'Le prix a changé'**
  String get seriesNewPrice;

  /// Text of the card.
  ///
  /// In fr, this message translates to:
  /// **'{before} avant, {now} maintenant ({share}). Sur un an, environ {amount} de plus.'**
  String seriesPriceMore(
    String before,
    String now,
    String share,
    String amount,
  );

  /// Text of the card.
  ///
  /// In fr, this message translates to:
  /// **'{before} avant, {now} maintenant ({share}). Sur un an, environ {amount} de moins.'**
  String seriesPriceLess(
    String before,
    String now,
    String share,
    String amount,
  );

  /// A share with its sign.
  ///
  /// In fr, this message translates to:
  /// **'{number} %'**
  String percent(String number);

  /// Button of the card.
  ///
  /// In fr, this message translates to:
  /// **'Garder ce prix'**
  String get seriesKeepPrice;

  /// Said after the button, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau prix enregistré'**
  String get seriesPriceKept;

  /// Title of a card.
  ///
  /// In fr, this message translates to:
  /// **'Le prix n’est pas surveillé'**
  String get seriesPriceUnwatched;

  /// Text of the card.
  ///
  /// In fr, this message translates to:
  /// **'La devise de facturation n’est pas connue : un écart peut venir du taux de change. Indiquez-la avec son prix pour être prévenu d’une hausse.'**
  String get seriesPriceUnwatchedWhy;

  /// What the rate alone changed since the payment before.
  ///
  /// In fr, this message translates to:
  /// **'taux de change : {share}'**
  String seriesRateEffect(String share);

  /// Title of a part of the page and of a form.
  ///
  /// In fr, this message translates to:
  /// **'Résilier'**
  String get seriesLeaving;

  /// On top of the form.
  ///
  /// In fr, this message translates to:
  /// **'Gardez ici de quoi résilier le moment venu. L’application ne connaît aucun lien : c’est le vôtre.'**
  String get seriesLeavingHelp;

  /// Label of a field.
  ///
  /// In fr, this message translates to:
  /// **'Lien'**
  String get seriesLeavingLink;

  /// Under the field of the notes.
  ///
  /// In fr, this message translates to:
  /// **'Numéro de client, démarche à suivre.'**
  String get seriesLeavingNotesHelp;

  /// Label of a field.
  ///
  /// In fr, this message translates to:
  /// **'Notes'**
  String get seriesLeavingNotes;

  /// Button that opens the form.
  ///
  /// In fr, this message translates to:
  /// **'Lien et notes'**
  String get seriesLeavingEdit;

  /// Line with the link of the user.
  ///
  /// In fr, this message translates to:
  /// **'Copier le lien'**
  String get seriesCopyLink;

  /// Said after the touch.
  ///
  /// In fr, this message translates to:
  /// **'Lien copié'**
  String get seriesLinkCopied;

  /// Button: asks for a day.
  ///
  /// In fr, this message translates to:
  /// **'Je compte résilier'**
  String get seriesPlanToLeave;

  /// Said after the choice, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'Résiliation prévue'**
  String get seriesPlanKept;

  /// Button.
  ///
  /// In fr, this message translates to:
  /// **'Je ne compte plus résilier'**
  String get seriesPlanNoMore;

  /// Said after the button, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'Résiliation oubliée'**
  String get seriesPlanGone;

  /// Button: nothing more is expected.
  ///
  /// In fr, this message translates to:
  /// **'C’est terminé'**
  String get seriesEnd;

  /// Title of a choice of days.
  ///
  /// In fr, this message translates to:
  /// **'Plus rien après quel jour ?'**
  String get seriesLastDate;

  /// Said after the choice, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get seriesEndKept;

  /// Button of what is to end on a day that has not come: it goes on.
  ///
  /// In fr, this message translates to:
  /// **'Continuer après cette date'**
  String get seriesEndNoMore;

  /// Said once it is done.
  ///
  /// In fr, this message translates to:
  /// **'Cette échéance continue.'**
  String get seriesEndGone;

  /// Button of what was ended: opens the form.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre'**
  String get seriesResume;

  /// Button. The payments stay.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cette échéance'**
  String get seriesDelete;

  /// Said after the button, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'Supprimé. Les paiements restent.'**
  String get seriesDeleted;

  /// Said after the form, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'Échéance ajoutée'**
  String get seriesAdded;

  /// Said after the form, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'Échéance modifiée'**
  String get seriesChanged;

  /// The ledger refused a change of a bill.
  ///
  /// In fr, this message translates to:
  /// **'Rien n’a été enregistré : cette échéance a changé entre-temps. Fermez, puis recommencez.'**
  String get seriesMovedOn;

  /// An undo was refused.
  ///
  /// In fr, this message translates to:
  /// **'Trop tard pour annuler : quelque chose a changé depuis.'**
  String get undoTooLate;

  /// Under the field of the payee.
  ///
  /// In fr, this message translates to:
  /// **'Un nom suffit, par exemple « Loyer ».'**
  String get seriesWhoHelp;

  /// On the button that saves.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez qui est payé'**
  String get seriesGapWho;

  /// On the button that saves.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez qui paie'**
  String get seriesGapFrom;

  /// On the button that saves, and in the place of the date.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez la prochaine date'**
  String get seriesGapDay;

  /// Label of the currency.
  ///
  /// In fr, this message translates to:
  /// **'Facturé en'**
  String get seriesChargedIn;

  /// Label of the currency of an income.
  ///
  /// In fr, this message translates to:
  /// **'Versé en'**
  String get seriesPaidIn;

  /// A switch.
  ///
  /// In fr, this message translates to:
  /// **'Le montant change à chaque fois'**
  String get seriesVariable;

  /// Title of a part of the form.
  ///
  /// In fr, this message translates to:
  /// **'Quand ?'**
  String get seriesWhen;

  /// Title of a part of the form.
  ///
  /// In fr, this message translates to:
  /// **'Sur quel compte ?'**
  String get seriesWhere;

  /// Label of an account.
  ///
  /// In fr, this message translates to:
  /// **'Du compte'**
  String get seriesFromWhere;

  /// Label of an account.
  ///
  /// In fr, this message translates to:
  /// **'Vers le compte'**
  String get seriesToWhere;

  /// Label of a day.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine échéance'**
  String get seriesNextDate;

  /// Label of a day, for an income.
  ///
  /// In fr, this message translates to:
  /// **'Prochain versement'**
  String get seriesNextIn;

  /// When the form was opened from an entry.
  ///
  /// In fr, this message translates to:
  /// **'Commence avec ce paiement du {day}'**
  String seriesFromEntry(String day);

  /// When the entry is too old to begin with.
  ///
  /// In fr, this message translates to:
  /// **'Première date attendue : {day}'**
  String seriesFromLater(String day);

  /// A switch.
  ///
  /// In fr, this message translates to:
  /// **'Toujours le dernier jour du mois'**
  String get seriesLastDaySwitch;

  /// A switch, with the dates under it.
  ///
  /// In fr, this message translates to:
  /// **'Garder les dates non réglées d’avant'**
  String get seriesKeepOpen;

  /// In the form: dates that were skipped and that have no place in the new schedule.
  ///
  /// In fr, this message translates to:
  /// **'De nouveau attendu, alors que vous l’aviez sauté : {days}'**
  String seriesSkipsLost(String days);

  /// Label of the field for the payee of a bill.
  ///
  /// In fr, this message translates to:
  /// **'Qui est payé ?'**
  String get seriesWho;

  /// A switch.
  ///
  /// In fr, this message translates to:
  /// **'Se paie tout seul'**
  String get seriesAutopay;

  /// Under the switch.
  ///
  /// In fr, this message translates to:
  /// **'Par prélèvement : rien à faire le jour venu.'**
  String get seriesAutopayHelp;

  /// Under the field of the name.
  ///
  /// In fr, this message translates to:
  /// **'Pour distinguer deux contrats chez le même.'**
  String get seriesNameHelp;

  /// A switch.
  ///
  /// In fr, this message translates to:
  /// **'Facturé dans une autre devise, inconnue'**
  String get seriesUnknownCharge;

  /// Under the switch.
  ///
  /// In fr, this message translates to:
  /// **'Le prix ne sera pas surveillé.'**
  String get seriesUnknownChargeHelp;

  /// Title of a part of the form.
  ///
  /// In fr, this message translates to:
  /// **'Période d’essai'**
  String get seriesTrial;

  /// Label of a day.
  ///
  /// In fr, this message translates to:
  /// **'Fin de l’essai'**
  String get seriesTrialEnd;

  /// Label of an amount.
  ///
  /// In fr, this message translates to:
  /// **'Prix pendant l’essai'**
  String get seriesTrialPrice;

  /// In the place of the amount.
  ///
  /// In fr, this message translates to:
  /// **'Gratuit'**
  String get seriesTrialFree;

  /// Label of a field.
  ///
  /// In fr, this message translates to:
  /// **'Préavis, en jours'**
  String get seriesNotice;

  /// Under the field.
  ///
  /// In fr, this message translates to:
  /// **'Laissez vide si vous ne savez pas.'**
  String get seriesNoticeHelp;

  /// Label of a day.
  ///
  /// In fr, this message translates to:
  /// **'Fin de l’engagement'**
  String get seriesCommitment;

  /// In the place of a day.
  ///
  /// In fr, this message translates to:
  /// **'Aucune'**
  String get seriesNoDay;

  /// Name of a button with a cross.
  ///
  /// In fr, this message translates to:
  /// **'Enlever : {what}'**
  String seriesTakeAway(String what);

  /// Button of an entry: makes a bill of it.
  ///
  /// In fr, this message translates to:
  /// **'Se répète'**
  String get seriesRepeat;

  /// Name of the page that writes the entries in a file other programs read, and of the way to it
  ///
  /// In fr, this message translates to:
  /// **'Exporter'**
  String get exportTitle;

  /// What the way to the export gives
  ///
  /// In fr, this message translates to:
  /// **'Un fichier Excel, CSV ou JSON, à lire ailleurs'**
  String get exportHint;

  /// Always said on the export page
  ///
  /// In fr, this message translates to:
  /// **'Le fichier n’est pas protégé : qui l’ouvre peut tout y lire. L’application n’en garde pas de copie.'**
  String get exportNotSealed;

  /// Title above the formats of a file
  ///
  /// In fr, this message translates to:
  /// **'Format'**
  String get exportFormat;

  /// A format of file
  ///
  /// In fr, this message translates to:
  /// **'Excel'**
  String get exportExcel;

  /// A format of file
  ///
  /// In fr, this message translates to:
  /// **'CSV'**
  String get exportCsv;

  /// A format of file
  ///
  /// In fr, this message translates to:
  /// **'JSON'**
  String get exportJson;

  /// Under the format Excel
  ///
  /// In fr, this message translates to:
  /// **'À ouvrir dans un tableur. Une ligne par opération, ou par partie d’une opération divisée. Pour changer de téléphone, faites plutôt une sauvegarde.'**
  String get exportExcelNote;

  /// Under the format CSV
  ///
  /// In fr, this message translates to:
  /// **'Pour un autre programme. Une ligne par opération, ou par partie d’une opération divisée. Pour changer de téléphone, faites plutôt une sauvegarde.'**
  String get exportCsvNote;

  /// Under the format JSON
  ///
  /// In fr, this message translates to:
  /// **'Toutes les données de l’application, pour un autre programme. Pour changer de téléphone, faites plutôt une sauvegarde.'**
  String get exportJsonNote;

  /// Above the days, accounts and categories to export
  ///
  /// In fr, this message translates to:
  /// **'Sans choix ci-dessous, tout est dans le fichier.'**
  String get exportEverything;

  /// Shown once a category is chosen
  ///
  /// In fr, this message translates to:
  /// **'Les virements n’ont pas de catégorie : ils ne seront pas dans le fichier.'**
  String get exportNoTransfers;

  /// Shown once days or a category are chosen: the opening balances are left out
  ///
  /// In fr, this message translates to:
  /// **'Les soldes de départ ne seront pas dans le fichier.'**
  String get exportNoOpenings;

  /// In place of the button, while the file is made
  ///
  /// In fr, this message translates to:
  /// **'Préparation du fichier…'**
  String get exportWorking;

  /// Nothing to export
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération ne correspond à ces choix.'**
  String get exportNothing;

  /// On the export page, instead of the dialog of the phone, when the user went to another app meanwhile
  ///
  /// In fr, this message translates to:
  /// **'L’application a été quittée pendant la préparation du fichier. Rien n’a été enregistré.'**
  String get exportLeft;

  /// The export did not succeed, before the user was asked for a place
  ///
  /// In fr, this message translates to:
  /// **'Le fichier n’a pas pu être préparé. Réessayez.'**
  String get exportNotMade;

  /// The file was ready and could not be written where the user said
  ///
  /// In fr, this message translates to:
  /// **'Le fichier n’a pas pu être enregistré. Réessayez, ou choisissez un autre endroit.'**
  String get exportFailed;

  /// Said once an exported file was saved
  ///
  /// In fr, this message translates to:
  /// **'Fichier enregistré'**
  String get exportDone;

  /// The name of the page about reminders, and of the reminders in the settings of the phone.
  ///
  /// In fr, this message translates to:
  /// **'Rappels'**
  String get remindersTitle;

  /// A reminder, under the name of a bill. {day} is like "jeudi 7 janvier".
  ///
  /// In fr, this message translates to:
  /// **'À payer le {day}.'**
  String reminderDue(String day);

  /// The same with the amount.
  ///
  /// In fr, this message translates to:
  /// **'À payer le {day} : {amount}.'**
  String reminderDueAmount(String day, String amount);

  /// A reminder, under the name of what is charged by itself.
  ///
  /// In fr, this message translates to:
  /// **'Prélèvement le {day}.'**
  String reminderCharged(String day);

  /// The same with the amount.
  ///
  /// In fr, this message translates to:
  /// **'Prélèvement le {day} : {amount}.'**
  String reminderChargedAmount(String day, String amount);

  /// A reminder, under the name of a transfer that comes back.
  ///
  /// In fr, this message translates to:
  /// **'À virer le {day}.'**
  String reminderMoves(String day);

  /// The same with the amount.
  ///
  /// In fr, this message translates to:
  /// **'À virer le {day} : {amount}.'**
  String reminderMovesAmount(String day, String amount);

  /// A reminder, under the name of something whose date is past.
  ///
  /// In fr, this message translates to:
  /// **'Prévu le {day}, absent de vos opérations.'**
  String reminderMissed(String day);

  /// A reminder, under the name of a subscription.
  ///
  /// In fr, this message translates to:
  /// **'L’essai se termine le {day}.'**
  String reminderTrialEnds(String day);

  /// A reminder, under the name of a contract.
  ///
  /// In fr, this message translates to:
  /// **'Dernier jour pour résilier : {day}.'**
  String reminderLastDay(String day);

  /// A reminder, under the name of a contract.
  ///
  /// In fr, this message translates to:
  /// **'Vous aviez prévu de résilier au plus tard le {day}.'**
  String reminderPlanned(String day);

  /// A button under a reminder: to be told again tomorrow.
  ///
  /// In fr, this message translates to:
  /// **'Demain'**
  String get reminderTomorrow;

  /// A button under a reminder of a payment that did not come: nothing is expected any more.
  ///
  /// In fr, this message translates to:
  /// **'Ignorer'**
  String get reminderSkip;

  /// A button under a reminder about the end of a trial.
  ///
  /// In fr, this message translates to:
  /// **'Je compte résilier'**
  String get reminderPlan;

  /// A button under a reminder about a plan to cancel.
  ///
  /// In fr, this message translates to:
  /// **'C’est résilié'**
  String get reminderEnded;

  /// Said once a reminder is put off. {day} is a short day.
  ///
  /// In fr, this message translates to:
  /// **'Rappel remis au {day}'**
  String reminderPutOff(String day);

  /// On the page of one date of a bill, and over the days to choose from.
  ///
  /// In fr, this message translates to:
  /// **'Me le rappeler plus tard'**
  String get reminderLater;

  /// Said when the user comes from a reminder whose bill is no more.
  ///
  /// In fr, this message translates to:
  /// **'Ce rappel ne correspond plus à rien : l’opération prévue a été supprimée.'**
  String get reminderGone;

  /// Setting: when the reminders come
  ///
  /// In fr, this message translates to:
  /// **'Heure des rappels'**
  String get reminderHour;

  /// Under the time of the reminders, when it falls inside the quiet hours
  ///
  /// In fr, this message translates to:
  /// **'Cette heure est calme : ils arrivent à {time}.'**
  String reminderHourQuiet(String time);

  /// Setting: no reminder rings between two times
  ///
  /// In fr, this message translates to:
  /// **'Heures calmes'**
  String get quietHours;

  /// Under the switch of the quiet hours
  ///
  /// In fr, this message translates to:
  /// **'Un rappel qui tombe entre ces deux heures attend la fin.'**
  String get quietHoursNote;

  /// The time the quiet hours begin
  ///
  /// In fr, this message translates to:
  /// **'Début'**
  String get quietFrom;

  /// The time the quiet hours end
  ///
  /// In fr, this message translates to:
  /// **'Fin'**
  String get quietTo;

  /// Setting: reminders say the amount
  ///
  /// In fr, this message translates to:
  /// **'Montrer les montants'**
  String get reminderAmounts;

  /// Under the switch of the amounts in reminders
  ///
  /// In fr, this message translates to:
  /// **'Un rappel peut se lire sans ouvrir l’application.'**
  String get reminderAmountsNote;

  /// Under the switch of the amounts in reminders, when the app hides amounts
  ///
  /// In fr, this message translates to:
  /// **'Tant que les montants sont masqués dans l’application, les rappels n’en montrent pas.'**
  String get reminderAmountsHidden;

  /// Title of the switches, one for each kind of reminder
  ///
  /// In fr, this message translates to:
  /// **'Ce qui est rappelé'**
  String get reminderKinds;

  /// A kind of reminder: what is due
  ///
  /// In fr, this message translates to:
  /// **'Paiements prévus'**
  String get reminderKindDue;

  /// Under the kind of reminder about what is due
  ///
  /// In fr, this message translates to:
  /// **'Selon le choix fait pour chacun'**
  String get reminderKindDueNote;

  /// A kind of reminder: what was expected and is not there
  ///
  /// In fr, this message translates to:
  /// **'Opérations absentes'**
  String get reminderKindMissed;

  /// Under the kind of reminder about what is missing
  ///
  /// In fr, this message translates to:
  /// **'Quand une opération prévue n’est toujours pas là'**
  String get reminderKindMissedNote;

  /// A kind of reminder
  ///
  /// In fr, this message translates to:
  /// **'Fins d’essai'**
  String get reminderKindTrial;

  /// When the end of a trial is announced
  ///
  /// In fr, this message translates to:
  /// **'Trois jours avant, puis la veille'**
  String get reminderKindTrialNote;

  /// A kind of reminder
  ///
  /// In fr, this message translates to:
  /// **'Derniers jours pour résilier'**
  String get reminderKindLastDay;

  /// When the last day to cancel is announced
  ///
  /// In fr, this message translates to:
  /// **'Une semaine avant, puis la veille'**
  String get reminderKindLastDayNote;

  /// A kind of reminder: the user meant to cancel by a date
  ///
  /// In fr, this message translates to:
  /// **'Résiliations prévues'**
  String get reminderKindPlanned;

  /// When a planned cancellation is announced
  ///
  /// In fr, this message translates to:
  /// **'Trois jours avant la date choisie'**
  String get reminderKindPlannedNote;

  /// Title of the list of the reminders to come
  ///
  /// In fr, this message translates to:
  /// **'Prochains rappels'**
  String get remindersNext;

  /// Said in place of the list of the reminders to come
  ///
  /// In fr, this message translates to:
  /// **'{days, plural, one{Aucun rappel n’est prévu d’ici demain.} other{Aucun rappel n’est prévu dans les {days} prochains jours.}}'**
  String remindersNone(int days);

  /// When a reminder comes
  ///
  /// In fr, this message translates to:
  /// **'Le {day} à {time}'**
  String reminderAt(String day, String time);

  /// The phone does not let the app show notifications
  ///
  /// In fr, this message translates to:
  /// **'Les rappels ne s’affichent pas'**
  String get remindersRefused;

  /// Under: reminders are not shown
  ///
  /// In fr, this message translates to:
  /// **'Le téléphone ne laisse pas l’application afficher de notifications. Les prochains rappels restent listés sur cette page.'**
  String get remindersRefusedWhy;

  /// Button: opens the question of the phone, or its settings
  ///
  /// In fr, this message translates to:
  /// **'Autoriser'**
  String get remindersAllow;

  /// The phone does not let the app use exact alarms
  ///
  /// In fr, this message translates to:
  /// **'Un rappel peut arriver en retard'**
  String get remindersLate;

  /// Under: a reminder can come late
  ///
  /// In fr, this message translates to:
  /// **'Le téléphone choisit le moment. Pour l’heure exacte, autorisez les alarmes.'**
  String get remindersLateWhy;

  /// Title of the question asked before the one of the phone
  ///
  /// In fr, this message translates to:
  /// **'Afficher les rappels ?'**
  String get remindersAsk;

  /// The question asked before the one of the phone
  ///
  /// In fr, this message translates to:
  /// **'Le téléphone va demander si l’application peut afficher des notifications. Elles ne servent qu’à vos rappels.'**
  String get remindersAskBody;

  /// Goes on to the question of the phone
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get remindersAskYes;

  /// No question from the phone now
  ///
  /// In fr, this message translates to:
  /// **'Plus tard'**
  String get remindersAskLater;

  /// Switch in the form of what comes back
  ///
  /// In fr, this message translates to:
  /// **'Me le rappeler'**
  String get seriesRemind;

  /// When what is charged by itself is announced
  ///
  /// In fr, this message translates to:
  /// **'La veille du prélèvement'**
  String get seriesRemindCharge;

  /// Under how long before a payment is announced
  ///
  /// In fr, this message translates to:
  /// **'Et de nouveau le jour même, si rien n’est fait.'**
  String get seriesRemindAgain;

  /// How long before a payment is announced: a choice
  ///
  /// In fr, this message translates to:
  /// **'{days, plural, =0{Le jour même} =1{La veille} other{{days} jours avant}}'**
  String seriesLead(int days);

  /// On the page of what comes back
  ///
  /// In fr, this message translates to:
  /// **'{days, plural, =0{Rappel le jour même} =1{Rappel la veille} other{Rappel {days} jours avant}}'**
  String seriesReminder(int days);

  /// In the line of what comes back, after its next date
  ///
  /// In fr, this message translates to:
  /// **'avec rappel'**
  String get seriesReminded;

  /// Title of a card: reminders that may not have been seen
  ///
  /// In fr, this message translates to:
  /// **'Vous avez peut-être manqué'**
  String get missedTitle;

  /// Button: closes the card of the reminders that may not have been seen
  ///
  /// In fr, this message translates to:
  /// **'C’est vu'**
  String get missedClose;

  /// Button: shows the rest of the card
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Afficher 1 autre} other{Afficher {count} autres}}'**
  String missedOthers(int count);

  /// A reminder, under the name of a category that has a limit.
  ///
  /// In fr, this message translates to:
  /// **'{span, select, month{Au rythme de ce mois, la limite sera atteinte le {day}.} week{Au rythme de cette semaine, la limite sera atteinte le {day}.} year{Au rythme de cette année, la limite sera atteinte le {day}.} other{Au rythme de cette période, la limite sera atteinte le {day}.}}'**
  String reminderPace(String span, String day);

  /// A kind of reminder: a limit of the budget will not last
  ///
  /// In fr, this message translates to:
  /// **'Limites trop vite atteintes'**
  String get reminderKindPace;

  /// When a limit is announced
  ///
  /// In fr, this message translates to:
  /// **'Quand une limite ne tiendra pas jusqu’à la fin de sa période, une seule fois par période'**
  String get reminderKindPaceNote;

  /// Above what can be spent until the next income, in one currency.
  ///
  /// In fr, this message translates to:
  /// **'{currency} : à dépenser'**
  String safeTitle(String currency);

  /// Under it: the income that it has to last until.
  ///
  /// In fr, this message translates to:
  /// **'Jusqu’au {day} : {name}'**
  String safeUntil(String day, String name);

  /// The same, when the income may still come today.
  ///
  /// In fr, this message translates to:
  /// **'{name} : prévu aujourd’hui, pas encore là'**
  String safeUntilToday(String name);

  /// The same, without an income ahead.
  ///
  /// In fr, this message translates to:
  /// **'Aucun revenu prévu. Compté sur {days} jours'**
  String safeNoIncome(int days);

  /// What it comes to for each day.
  ///
  /// In fr, this message translates to:
  /// **'{amount} par jour'**
  String safePerDay(String amount);

  /// The same, once something was spent today.
  ///
  /// In fr, this message translates to:
  /// **'{amount} par jour, encore {left} aujourd’hui'**
  String safePerDayLeft(String amount, String left);

  /// The same, when more was spent today.
  ///
  /// In fr, this message translates to:
  /// **'{amount} par jour, dépassé de {over} aujourd’hui'**
  String safePerDayOver(String amount, String over);

  /// State of a pocket, beside a tick.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui est prévu est couvert'**
  String get safeCovered;

  /// The same, when nothing is planned.
  ///
  /// In fr, this message translates to:
  /// **'Rien à payer d’ici là'**
  String get safeNothing;

  /// The same, when a day has less than half of what it usually takes.
  ///
  /// In fr, this message translates to:
  /// **'Serré par rapport à vos habitudes'**
  String get safeCareful;

  /// The same, when it does not suffice.
  ///
  /// In fr, this message translates to:
  /// **'Il manque {amount}'**
  String safeShort(String amount);

  /// What the accounts of the pocket hold, when it is not the same.
  ///
  /// In fr, this message translates to:
  /// **'{amount} sur vos comptes'**
  String safeHeld(String amount);

  /// Something could not be taken off.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Sans {count} paiement dont le taux manque} other{Sans {count} paiements dont le taux manque}}'**
  String safeUnknown(int count);

  /// What a touch on the figure does, for a screen reader.
  ///
  /// In fr, this message translates to:
  /// **'Voir le calcul'**
  String get safeSee;

  /// First line of the calculation.
  ///
  /// In fr, this message translates to:
  /// **'Sur vos comptes'**
  String get safeOnAccounts;

  /// Title of the payments that are taken off.
  ///
  /// In fr, this message translates to:
  /// **'Retiré jusqu’au {day}'**
  String safeTaken(String day);

  /// Of a payment that should have been made before today.
  ///
  /// In fr, this message translates to:
  /// **'en retard'**
  String get safeLate;

  /// An amount the user never wants counted.
  ///
  /// In fr, this message translates to:
  /// **'Réserve'**
  String get safeReserve;

  /// Under it.
  ///
  /// In fr, this message translates to:
  /// **'Jamais comptée dans ce qui peut être dépensé'**
  String get safeReserveHelp;

  /// The same line while there is none.
  ///
  /// In fr, this message translates to:
  /// **'Garder une réserve'**
  String get safeReserveAdd;

  /// Title of the keypad.
  ///
  /// In fr, this message translates to:
  /// **'Réserve en {currency}'**
  String safeReserveAsk(String currency);

  /// Message with an undo.
  ///
  /// In fr, this message translates to:
  /// **'Réserve enregistrée'**
  String get safeReserveDone;

  /// Last line of the calculation.
  ///
  /// In fr, this message translates to:
  /// **'À dépenser'**
  String get safeResult;

  /// Under the amount for each day.
  ///
  /// In fr, this message translates to:
  /// **'{days, plural, =1{Pour aujourd’hui} other{Pour {days} jours, aujourd’hui compris}}'**
  String safeDays(int days);

  /// Line of the calculation.
  ///
  /// In fr, this message translates to:
  /// **'Par jour'**
  String get safeEachDay;

  /// Line of the calculation.
  ///
  /// In fr, this message translates to:
  /// **'Encore aujourd’hui'**
  String get safeToday;

  /// The same, when more was spent.
  ///
  /// In fr, this message translates to:
  /// **'Dépassé aujourd’hui'**
  String get safeTodayOver;

  /// Title of the payments in another currency that has no rate.
  ///
  /// In fr, this message translates to:
  /// **'Taux manquant, non retiré'**
  String get safeNoRate;

  /// Title of the incomes that are late.
  ///
  /// In fr, this message translates to:
  /// **'Attendu, pas encore arrivé, non compté'**
  String get safeLateIncome;

  /// Switch of an income.
  ///
  /// In fr, this message translates to:
  /// **'Je compte dessus'**
  String get seriesCountedOn;

  /// Under it.
  ///
  /// In fr, this message translates to:
  /// **'À couper pour un revenu incertain. Il n’est alors jamais compté d’avance.'**
  String get seriesCountedOnHelp;

  /// Under it.
  ///
  /// In fr, this message translates to:
  /// **'Dépensé aujourd’hui sans être prévu : {amount}'**
  String safeTodaySpent(String amount);

  /// A day inside a sentence.
  ///
  /// In fr, this message translates to:
  /// **'le {day}'**
  String horizonOn(String day);

  /// A day inside a sentence.
  ///
  /// In fr, this message translates to:
  /// **'aujourd’hui'**
  String get horizonToday;

  /// The lowest expected balance. The day is 'on 4 Jan' or 'today'.
  ///
  /// In fr, this message translates to:
  /// **'Au plus bas : {amount} {day}'**
  String horizonLow(String amount, String day);

  /// The lowest expected balance, and the largest payment before it.
  ///
  /// In fr, this message translates to:
  /// **'Au plus bas : {amount} {day}, après {out}'**
  String horizonLowAfter(String amount, String day, String out);

  /// The lowest expected balance, and the income after it.
  ///
  /// In fr, this message translates to:
  /// **'Au plus bas : {amount} {day}, avant {income}'**
  String horizonLowBefore(String amount, String day, String income);

  /// The lowest expected balance, the largest payment before it and the income after it.
  ///
  /// In fr, this message translates to:
  /// **'Au plus bas : {amount} {day}, après {out} et avant {income}'**
  String horizonLowBetween(
    String amount,
    String day,
    String out,
    String income,
  );

  /// What the band of the chart rests on.
  ///
  /// In fr, this message translates to:
  /// **'Fourchette habituelle : de {low} à {high} dépensés par semaine, d’après {weeks} semaines'**
  String horizonRange(String low, String high, int weeks);

  /// The key of the band of the chart.
  ///
  /// In fr, this message translates to:
  /// **'Fourchette habituelle'**
  String get horizonTypical;

  /// The key of a mark of the chart.
  ///
  /// In fr, this message translates to:
  /// **'Revenu possible, non compté'**
  String get horizonOther;

  /// Beside an income that the user does not count on.
  ///
  /// In fr, this message translates to:
  /// **'non compté'**
  String get horizonNotCounted;

  /// Beside a payment in another currency without a rate.
  ///
  /// In fr, this message translates to:
  /// **'sans taux, non compté'**
  String get horizonNoRate;

  /// Under the chart.
  ///
  /// In fr, this message translates to:
  /// **'Touchez un jour du graphique pour ne voir que lui'**
  String get horizonTouch;

  /// A button, once a day was touched.
  ///
  /// In fr, this message translates to:
  /// **'Voir tous les jours'**
  String get horizonAllDays;

  /// Under a day that was touched.
  ///
  /// In fr, this message translates to:
  /// **'Rien de prévu ce jour-là'**
  String get horizonNothingThen;

  /// Under a day.
  ///
  /// In fr, this message translates to:
  /// **'{amount} attendus en fin de journée'**
  String horizonExpected(String amount);

  /// Under a day, with its typical range.
  ///
  /// In fr, this message translates to:
  /// **'{amount} attendus en fin de journée, entre {low} et {high}'**
  String horizonExpectedBetween(String amount, String low, String high);

  /// The pocket is expected to go below zero.
  ///
  /// In fr, this message translates to:
  /// **'Il manquerait {amount} ce jour-là'**
  String horizonShort(String amount);

  /// The lowest balance is under the reserve that the user chose.
  ///
  /// In fr, this message translates to:
  /// **'Moins que votre réserve de {amount}'**
  String horizonUnderReserve(String amount);

  /// The typical range goes below zero.
  ///
  /// In fr, this message translates to:
  /// **'Assez si vos dépenses restent habituelles, pas si elles sont élevées'**
  String get horizonDearWeek;

  /// Nothing is short in the days ahead.
  ///
  /// In fr, this message translates to:
  /// **'Assez pour tout ce qui est prévu'**
  String get horizonClear;

  /// The title of a page: a pocket is expected to go below zero.
  ///
  /// In fr, this message translates to:
  /// **'{currency} : argent insuffisant'**
  String shortfallTitle(String currency);

  /// The most that will be missing. The day is 'on 4 Jan' or 'today'.
  ///
  /// In fr, this message translates to:
  /// **'Il manquerait {amount} {day}'**
  String shortfallMissing(String amount, String day);

  /// The first day below zero, when it is before the worst one. The day is 'on 4 Jan' or 'today'.
  ///
  /// In fr, this message translates to:
  /// **'Sous zéro {day}, si rien ne change'**
  String shortfallSince(String day);

  /// Over the money on the accounts and the payments until the lowest point.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui y mène'**
  String get shortfallWhy;

  /// A line of the calculation: what is spent as usual until the lowest point.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses habituelles'**
  String get shortfallUsual;

  /// Under usual spending: for how many days it is counted.
  ///
  /// In fr, this message translates to:
  /// **'{days, plural, one{Pendant {days} jour} other{Pendant {days} jours}}'**
  String shortfallUsualDays(int days);

  /// The last line of the calculation.
  ///
  /// In fr, this message translates to:
  /// **'Au plus bas'**
  String get shortfallLowest;

  /// Over what the user can do.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui peut aider'**
  String get shortfallHelp;

  /// Under a transfer that can wait.
  ///
  /// In fr, this message translates to:
  /// **'{day} · à sauter ou à réduire'**
  String shortfallTransfer(String day);

  /// Under an income that the user does not count on.
  ///
  /// In fr, this message translates to:
  /// **'{day} · revenu possible, non compté'**
  String shortfallMaybe(String day);

  /// Under an income whose day has passed.
  ///
  /// In fr, this message translates to:
  /// **'{day} · attendu, pas encore arrivé'**
  String shortfallLate(String day);

  /// Over the first income after the lowest point.
  ///
  /// In fr, this message translates to:
  /// **'Prochain revenu'**
  String get shortfallThen;

  /// The button of the warning.
  ///
  /// In fr, this message translates to:
  /// **'Voir quoi faire'**
  String get shortfallSee;

  /// A reminder, under the name of a currency.
  ///
  /// In fr, this message translates to:
  /// **'Vos comptes devraient passer sous zéro le {day}.'**
  String reminderShortfall(String day);

  /// A kind of reminder.
  ///
  /// In fr, this message translates to:
  /// **'Argent insuffisant'**
  String get reminderKindShortfall;

  /// Before there is a typical range.
  ///
  /// In fr, this message translates to:
  /// **'Seulement ce qui est prévu : l’application apprend vos dépenses habituelles ({weeks, plural, one{{weeks} semaine} other{{weeks} semaines}} sur {weeksNeeded}, {purchases, plural, one{{purchases} achat} other{{purchases} achats}} sur {purchasesNeeded})'**
  String horizonLearning(
    int weeks,
    int weeksNeeded,
    int purchases,
    int purchasesNeeded,
  );

  /// Under the title of what leads to a shortfall.
  ///
  /// In fr, this message translates to:
  /// **'Touchez un paiement s’il est déjà fait, ou pour le sauter'**
  String get shortfallTouch;

  /// The page of a currency whose accounts were put away meanwhile.
  ///
  /// In fr, this message translates to:
  /// **'Aucun compte ouvert dans cette devise ne sert aux dépenses'**
  String get pocketGone;

  /// Switch of the settings.
  ///
  /// In fr, this message translates to:
  /// **'Les laisser hors des dépenses habituelles'**
  String get settingsUsualOut;

  /// Under the amount that can be converted, when it is less than what the 45 days leave because this part cannot be converted.
  ///
  /// In fr, this message translates to:
  /// **'{amount} restent en Tunisie'**
  String shortfallConvertStays(String amount);

  /// Under the amount that can be converted: the reserve that the user keeps aside is not in it.
  ///
  /// In fr, this message translates to:
  /// **'Sans la réserve de {amount}'**
  String shortfallConvertReserve(String amount);

  /// On the page of the month that runs: the money that may be in the accounts on its last day.
  ///
  /// In fr, this message translates to:
  /// **'Sur vos comptes fin {month}'**
  String monthEndOnAccounts(String month);

  /// Under an amount that is expected: its usual range.
  ///
  /// In fr, this message translates to:
  /// **'Estimation, entre {low} et {high}'**
  String estimateBetween(String low, String high);

  /// Under an amount that is expected, while usual spending is not known yet.
  ///
  /// In fr, this message translates to:
  /// **'Estimation, avec seulement ce qui est prévu'**
  String get estimatePlanned;

  /// What money in less money out may be for the whole year, if spending goes on as usual. Title of its page too.
  ///
  /// In fr, this message translates to:
  /// **'Résultat de {year} au rythme habituel'**
  String yearAtPace(String year);

  /// The same, if each limit is spent in full and not passed. Title of its page too.
  ///
  /// In fr, this message translates to:
  /// **'Résultat de {year} si les limites sont tenues'**
  String yearIfKept(String year);

  /// Where the result of the year will be, while too little is known to estimate it.
  ///
  /// In fr, this message translates to:
  /// **'Résultat de {year}'**
  String yearResult(String year);

  /// Instead of an amount. A full month is one that is over and that was written down from its first day.
  ///
  /// In fr, this message translates to:
  /// **'Estimé après {needed} mois complets : {count} mois sur {needed}'**
  String yearWaits(int count, int needed);

  /// Why the result of the year is not estimated yet.
  ///
  /// In fr, this message translates to:
  /// **'L’application apprend vos dépenses habituelles : {weeks, plural, one{{weeks} semaine} other{{weeks} semaines}} sur {weeksNeeded}, {purchases, plural, one{{purchases} achat} other{{purchases} achats}} sur {purchasesNeeded}'**
  String yearLearning(
    int weeks,
    int weeksNeeded,
    int purchases,
    int purchasesNeeded,
  );

  /// First line of how the result of the year is worked out: 1 January, or the first day of the ledger when it is later.
  ///
  /// In fr, this message translates to:
  /// **'Résultat depuis le {day}'**
  String yearSoFar(String day);

  /// Under the result so far, when some expenses of the year were marked as occasional.
  ///
  /// In fr, this message translates to:
  /// **'Dont dépenses occasionnelles : {amount}. Aucune autre n’est prévue dans l’estimation.'**
  String yearOccasional(String amount);

  /// Entries with a date after today, in and out together.
  ///
  /// In fr, this message translates to:
  /// **'Déjà noté pour les jours à venir'**
  String get yearRecorded;

  /// Income that comes back, that the user counts on, until 31 December.
  ///
  /// In fr, this message translates to:
  /// **'Revenus à venir'**
  String get yearIncome;

  /// Under an amount of zero: no income that comes back is counted on, so the result is low.
  ///
  /// In fr, this message translates to:
  /// **'Aucun revenu compté d’ici la fin de l’année'**
  String get yearNoIncome;

  /// Until 31 December, those that are late included.
  ///
  /// In fr, this message translates to:
  /// **'Factures et abonnements à venir'**
  String get yearBills;

  /// What the limits still allow until 31 December.
  ///
  /// In fr, this message translates to:
  /// **'Limites, dépensées en entier'**
  String get yearLimits;

  /// Categories without a limit.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses habituelles des autres catégories'**
  String get yearUsualOthers;

  /// Under the usual spending until the end of the year.
  ///
  /// In fr, this message translates to:
  /// **'{days, plural, one{{days} jour} other{{days} jours}}, une semaine habituelle entre {low} et {high}'**
  String yearUsualDays(int days, String low, String high);

  /// Last line: what the result of the year may be.
  ///
  /// In fr, this message translates to:
  /// **'Résultat au {day}'**
  String yearEnd(String day);

  /// Under an income or a bill that is not in the estimate: how many times it comes back.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} date} other{{count} dates}} d’ici la fin de l’année'**
  String yearDates(int count);

  /// Over the bills and the income whose amount is not known in this currency.
  ///
  /// In fr, this message translates to:
  /// **'Taux manquant, non compté'**
  String get yearNoRate;

  /// At the end of the page.
  ///
  /// In fr, this message translates to:
  /// **'L’estimation change à chaque opération et à chaque facture.'**
  String get yearAbout;

  /// Instead of the page, when what the estimate rested on was deleted.
  ///
  /// In fr, this message translates to:
  /// **'L’application n’en sait plus assez pour estimer ce résultat'**
  String get yearGone;

  /// Under an amount that is expected and that has no range: the year ends today.
  ///
  /// In fr, this message translates to:
  /// **'Estimation'**
  String get estimateOnly;

  /// Under the currency, on the page of the result of the year: which of the two results it is.
  ///
  /// In fr, this message translates to:
  /// **'Au rythme habituel'**
  String get yearAtPaceHere;

  /// The same for the other one.
  ///
  /// In fr, this message translates to:
  /// **'Si les limites sont tenues'**
  String get yearIfKeptHere;

  /// Title of the page where a purchase is tried before it is made
  ///
  /// In fr, this message translates to:
  /// **'Puis-je l’acheter ?'**
  String get affordTitle;

  /// Opens the page where a purchase is tried before it is made
  ///
  /// In fr, this message translates to:
  /// **'Essayer un achat'**
  String get affordOpen;

  /// Under the line that opens the page where a purchase is tried
  ///
  /// In fr, this message translates to:
  /// **'Voir ce qu’il changerait, sans rien enregistrer'**
  String get affordOpenHelp;

  /// Before an amount was typed on the page where a purchase is tried
  ///
  /// In fr, this message translates to:
  /// **'Entrez un montant : l’application montre ce que cet achat changerait. Rien n’est enregistré.'**
  String get affordHelp;

  /// The day of a purchase that is tried
  ///
  /// In fr, this message translates to:
  /// **'Date de l’achat'**
  String get affordDay;

  /// Title over the currencies of the money that could pay a purchase
  ///
  /// In fr, this message translates to:
  /// **'Payé avec'**
  String get affordWith;

  /// Title over what a purchase that is tried would change. Also what the main line of the chart is
  ///
  /// In fr, this message translates to:
  /// **'Avec cet achat'**
  String get affordResult;

  /// What the grey line of the chart is
  ///
  /// In fr, this message translates to:
  /// **'Sans cet achat'**
  String get affordWithout;

  /// Under an amount: what it would be if the purchase was not made
  ///
  /// In fr, this message translates to:
  /// **'{amount} sans cet achat'**
  String affordBefore(String amount);

  /// Under what can be spent until the next income, when the purchase is planned after that income
  ///
  /// In fr, this message translates to:
  /// **'Ne change pas : l’achat vient après'**
  String get affordSame;

  /// The day that is expected to hold the least once the purchase is made. The day is "on 4 Jan" or "today"
  ///
  /// In fr, this message translates to:
  /// **'Au plus bas, {day}'**
  String affordLow(String day);

  /// Under the lowest point: what it would be, and when, if the purchase was not made. The day is "on 4 Jan" or "today"
  ///
  /// In fr, this message translates to:
  /// **'{amount} {day} sans cet achat'**
  String affordBeforeOn(String amount, String day);

  /// What a purchase in another currency would cost in the currency that pays it
  ///
  /// In fr, this message translates to:
  /// **'{amount} environ, estimé à {rate}'**
  String affordInto(String amount, String rate);

  /// A purchase in another currency is tried, and no rate is known
  ///
  /// In fr, this message translates to:
  /// **'Aucun taux connu entre ces deux devises : ce que l’achat changerait ne peut pas être calculé'**
  String get affordNoRate;

  /// Under the chart with and without the purchase
  ///
  /// In fr, this message translates to:
  /// **'Touchez un jour du graphique pour comparer les deux lignes'**
  String get affordTouch;

  /// Button: opens the form of a payment planned once, filled in with the purchase that was tried
  ///
  /// In fr, this message translates to:
  /// **'Prévoir cet achat'**
  String get affordPlan;

  /// Under the button that plans the purchase that was tried
  ///
  /// In fr, this message translates to:
  /// **'Il sera compté dans les jours à venir'**
  String get affordPlanHelp;

  /// Under an income that was expected and did not arrive: how many of its dates are behind
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} date passée} other{{count} dates passées}}'**
  String yearLateDates(int count);

  /// Button that reads the day before on the chart of a purchase that is tried.
  ///
  /// In fr, this message translates to:
  /// **'Jour précédent'**
  String get affordEarlier;

  /// Button that reads the day after on the chart of a purchase that is tried.
  ///
  /// In fr, this message translates to:
  /// **'Jour suivant'**
  String get affordLater;

  /// Label of the field for whom an account belongs to.
  ///
  /// In fr, this message translates to:
  /// **'Titulaire'**
  String get accountOwner;

  /// Shown in the empty field, and on the button that empties it: the account is the user's own.
  ///
  /// In fr, this message translates to:
  /// **'Moi'**
  String get accountOwnerMe;

  /// A suggestion: a trial is about to be paid for. The next line says how often.
  ///
  /// In fr, this message translates to:
  /// **'L’essai se termine le {day}, puis coûte {price}.'**
  String suggestTrial(String day, String price);

  /// An estimate, under a suggestion.
  ///
  /// In fr, this message translates to:
  /// **'Environ {amount} sur un an.'**
  String suggestOverYear(String amount);

  /// A suggestion, for what the user said they mean to leave.
  ///
  /// In fr, this message translates to:
  /// **'Le {day} est le dernier jour pour résilier avant le renouvellement à {price}.'**
  String suggestCancelBy(String day, String price);

  /// A suggestion: money goes to savings just before some is missing.
  ///
  /// In fr, this message translates to:
  /// **'Le {low}, il manquerait environ {missing}. Le {day}, un virement de {amount} est prévu.'**
  String suggestPutOff(String missing, String low, String amount, String day);

  /// A suggestion: money the user expects back.
  ///
  /// In fr, this message translates to:
  /// **'{amount} du {day} : ce n’est pas encore revenu.'**
  String suggestAwaited(String amount, String day);

  /// Under suggestAwaited, when there are several.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} somme est attendue} other{{count} sommes sont attendues}}, {total} en tout.'**
  String suggestAwaitedAll(int count, String total);

  /// A suggestion: a large charge that comes seldom.
  ///
  /// In fr, this message translates to:
  /// **'{price} à payer le {day} : mettre {each} de côté chaque mois, {times} fois, couvre cette somme.'**
  String suggestYearly(String price, String day, String each, int times);

  /// A button of a suggestion: the user ended the contract.
  ///
  /// In fr, this message translates to:
  /// **'C’est résilié'**
  String get suggestCancelled;

  /// A button of the suggestion about a trial.
  ///
  /// In fr, this message translates to:
  /// **'Je le garde'**
  String get suggestKeep;

  /// A button: opens the purchase, where the money that came back is chosen.
  ///
  /// In fr, this message translates to:
  /// **'C’est revenu'**
  String get suggestCameBack;

  /// A button: opens the form of a monthly transfer.
  ///
  /// In fr, this message translates to:
  /// **'Mettre de côté'**
  String get suggestSetAside;

  /// A button: one of the payments is expected back.
  ///
  /// In fr, this message translates to:
  /// **'C’est une erreur'**
  String get suggestMistake;

  /// A button: the payments that look the same are no mistake.
  ///
  /// In fr, this message translates to:
  /// **'Tout est juste'**
  String get suggestAllRight;

  /// A button of a suggestion.
  ///
  /// In fr, this message translates to:
  /// **'Pas maintenant'**
  String get suggestLater;

  /// A button of a suggestion: it is not said again before that day.
  ///
  /// In fr, this message translates to:
  /// **'Me le redire le {day}'**
  String suggestRemind(String day);

  /// A button of a suggestion: it is not said again before that.
  ///
  /// In fr, this message translates to:
  /// **'Dans deux semaines'**
  String get suggestTwoWeeks;

  /// What a screen reader says of the menu of a suggestion.
  ///
  /// In fr, this message translates to:
  /// **'Autres choix'**
  String get suggestMore;

  /// In the menu of a suggestion, and the title of what it opens.
  ///
  /// In fr, this message translates to:
  /// **'Pourquoi cette suggestion ?'**
  String get suggestWhy;

  /// In the menu of a suggestion.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus proposer ce type'**
  String get suggestNotThisKind;

  /// In the menu of a suggestion: the link is the one the user wrote.
  ///
  /// In fr, this message translates to:
  /// **'Copier le lien pour résilier'**
  String get suggestCopyLink;

  /// After the user answered a suggestion.
  ///
  /// In fr, this message translates to:
  /// **'C’est noté'**
  String get suggestNoted;

  /// After the user put a suggestion off.
  ///
  /// In fr, this message translates to:
  /// **'Pas proposé avant le {day}'**
  String suggestQuietUntil(String day);

  /// After the third refusal of the same kind.
  ///
  /// In fr, this message translates to:
  /// **'Trois refus de suite : ce type se tait jusqu’au {day}'**
  String suggestMuted(String day);

  /// After the user switched a kind off from a suggestion.
  ///
  /// In fr, this message translates to:
  /// **'Ce type ne sera plus proposé.'**
  String get suggestKindOff;

  /// After the user said that a payment is a mistake: its money is to come back.
  ///
  /// In fr, this message translates to:
  /// **'Attendu en retour'**
  String get suggestExpected;

  /// After the user said that a contract is cancelled: its last day.
  ///
  /// In fr, this message translates to:
  /// **'Se termine le {day}'**
  String suggestEndsOn(String day);

  /// Why a suggestion is made.
  ///
  /// In fr, this message translates to:
  /// **'L’application le dit quand un essai se termine dans les {days} jours. Le prix est celui que vous avez noté.'**
  String suggestWhyTrial(int days);

  /// Why a suggestion is made.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez noté que vous comptez résilier, et la date limite arrive dans les {days} jours. Elle vient du préavis ou de l’engagement que vous avez saisi.'**
  String suggestWhyCancelBy(int days);

  /// Why a suggestion is made.
  ///
  /// In fr, this message translates to:
  /// **'Le dernier paiement est au-dessus du prix convenu.'**
  String get suggestWhyPrice;

  /// Why a suggestion is made.
  ///
  /// In fr, this message translates to:
  /// **'Avec les paiements prévus et vos dépenses habituelles, le solde passerait sous zéro. Ce virement part avant. Le sauter ne change que cette date.'**
  String get suggestWhyPutOff;

  /// Why a suggestion is made.
  ///
  /// In fr, this message translates to:
  /// **'Le même montant est parti au même endroit, à deux jours d’écart au plus. Dire que c’est une erreur note que cet argent doit revenir : personne n’est contacté.'**
  String get suggestWhyDoubled;

  /// Why a suggestion is made.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez noté que cet argent doit revenir, et rien n’est revenu depuis {days} jours.'**
  String suggestWhyAwaited(int days);

  /// Why a suggestion is made.
  ///
  /// In fr, this message translates to:
  /// **'Cette charge revient rarement et arrive dans deux à six mois. La répartir évite un mois plus lourd.'**
  String get suggestWhyYearly;

  /// In the explanation of a suggestion: opens the bill, the subscription or the transfer.
  ///
  /// In fr, this message translates to:
  /// **'Voir l’échéance'**
  String get suggestSeeSeries;

  /// In the explanation of a suggestion: opens the payment.
  ///
  /// In fr, this message translates to:
  /// **'Voir l’opération'**
  String get suggestSeeEntry;

  /// In the explanation of a suggestion: opens the page of what is missing.
  ///
  /// In fr, this message translates to:
  /// **'Voir ce qui manquerait'**
  String get suggestSeeShortfall;

  /// A kind of suggestion that can be switched off.
  ///
  /// In fr, this message translates to:
  /// **'Fins d’essai'**
  String get insightsTrials;

  /// Under insightsTrials.
  ///
  /// In fr, this message translates to:
  /// **'Avant qu’un essai devienne payant.'**
  String get insightsTrialsHelp;

  /// A kind of suggestion that can be switched off.
  ///
  /// In fr, this message translates to:
  /// **'Dates limites de résiliation'**
  String get insightsCancelBy;

  /// A kind of suggestion that can be switched off.
  ///
  /// In fr, this message translates to:
  /// **'Épargne avant un manque'**
  String get insightsPutOff;

  /// Under insightsPutOff.
  ///
  /// In fr, this message translates to:
  /// **'Un virement de côté qui part juste avant qu’il manque de l’argent.'**
  String get insightsPutOffHelp;

  /// A kind of suggestion that can be switched off.
  ///
  /// In fr, this message translates to:
  /// **'Argent attendu'**
  String get insightsAwaited;

  /// Under insightsAwaited.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui devait revenir, après {days} jours sans rien.'**
  String insightsAwaitedHelp(int days);

  /// A kind of suggestion that can be switched off.
  ///
  /// In fr, this message translates to:
  /// **'Grosses charges à venir'**
  String get insightsYearly;

  /// Under insightsYearly.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui est à payer dans deux à six mois, à répartir chaque mois.'**
  String get insightsYearlyHelp;

  /// A kind of insight that can be switched off.
  ///
  /// In fr, this message translates to:
  /// **'Résiliations sans effet'**
  String get insightsBack;

  /// Under insightsBack.
  ///
  /// In fr, this message translates to:
  /// **'Quelque chose de terminé qui est de nouveau débité.'**
  String get insightsBackHelp;

  /// Under a kind of suggestion that was refused three times in a row.
  ///
  /// In fr, this message translates to:
  /// **'En pause jusqu’au {day}'**
  String insightsPausedUntil(String day);

  /// A button: a kind that is quiet is suggested again.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre'**
  String get insightsResume;

  /// An insight: something the user ended is still charged.
  ///
  /// In fr, this message translates to:
  /// **'Terminé le {day}, mais débité de nouveau depuis.'**
  String insightBack(String day);

  /// The page of what the user did to pay less, and what the payments say of it.
  ///
  /// In fr, this message translates to:
  /// **'Résultat de vos choix'**
  String get savingsTitle;

  /// Under savingsTitle, in a list.
  ///
  /// In fr, this message translates to:
  /// **'Ce que vous avez terminé ou fait baisser, vérifié dans vos opérations.'**
  String get savingsHelp;

  /// The page of the results, when there is none.
  ///
  /// In fr, this message translates to:
  /// **'Quand vous terminez un abonnement, faites baisser un prix ou suivez une suggestion, le résultat est vérifié ici d’après vos propres paiements.'**
  String get savingsEmpty;

  /// Above the total of each currency.
  ///
  /// In fr, this message translates to:
  /// **'Économisé, vérifié'**
  String get savingsTotal;

  /// In place of the totals.
  ///
  /// In fr, this message translates to:
  /// **'Rien de vérifié pour l’instant.'**
  String get savingsNoneYet;

  /// What the user did.
  ///
  /// In fr, this message translates to:
  /// **'Terminé le {day}'**
  String savingsEnded(String day);

  /// What the user did.
  ///
  /// In fr, this message translates to:
  /// **'Prix plus bas depuis le {day}'**
  String savingsPrice(String day);

  /// What the user did.
  ///
  /// In fr, this message translates to:
  /// **'Signalé comme erreur le {day}'**
  String savingsRefund(String day);

  /// The state of a result.
  ///
  /// In fr, this message translates to:
  /// **'À vérifier : jusqu’au {day}, aucun paiement ne doit arriver.'**
  String savingsPendingUntil(String day);

  /// The state of a result.
  ///
  /// In fr, this message translates to:
  /// **'À vérifier au prochain paiement.'**
  String get savingsPendingPrice;

  /// The state of a result.
  ///
  /// In fr, this message translates to:
  /// **'L’argent n’est pas encore revenu.'**
  String get savingsPendingRefund;

  /// The state of a result that was checked.
  ///
  /// In fr, this message translates to:
  /// **'{amount} économisés à ce jour.'**
  String savingsDone(String amount);

  /// The same, when the price differs each time.
  ///
  /// In fr, this message translates to:
  /// **'Environ {amount} économisés à ce jour.'**
  String savingsDoneAbout(String amount);

  /// The state of a result: money charged by mistake came back.
  ///
  /// In fr, this message translates to:
  /// **'{amount} récupérés.'**
  String savingsRefunded(String amount);

  /// The state of a result.
  ///
  /// In fr, this message translates to:
  /// **'Pas confirmé : un paiement est encore arrivé.'**
  String get savingsNotConfirmed;

  /// The state of a result.
  ///
  /// In fr, this message translates to:
  /// **'Débité de nouveau le {day}, après {amount} comptés.'**
  String savingsReversed(String day, String amount);

  /// What the app thought when the user acted.
  ///
  /// In fr, this message translates to:
  /// **'Estimation du moment : environ {amount} sur un an.'**
  String savingsEstimate(String amount);

  /// In the form of a transfer that sets money aside for something that is due.
  ///
  /// In fr, this message translates to:
  /// **'Le dernier virement part avant le {day}, puis l’échéance se termine.'**
  String seriesAsideUntil(String day);

  /// The name given to a monthly transfer that sets money aside for something that is due.
  ///
  /// In fr, this message translates to:
  /// **'De côté pour {name}'**
  String asideName(String name);

  /// Above what each of two accounts pays of one purchase.
  ///
  /// In fr, this message translates to:
  /// **'Payé par deux comptes'**
  String get sharesTitle;

  /// Above a purchase that another account pays whole, as the first one does not work that day.
  ///
  /// In fr, this message translates to:
  /// **'Payé par {account}'**
  String sharesOther(String account);

  /// What one of two accounts pays of a purchase.
  ///
  /// In fr, this message translates to:
  /// **'{account} : {amount}'**
  String sharesOf(String account, String amount);

  /// Above the keypad: the part of a purchase that the second account pays.
  ///
  /// In fr, this message translates to:
  /// **'Part payée par {account}'**
  String sharesAsk(String account);

  /// A button: the first account pays the whole purchase after all.
  ///
  /// In fr, this message translates to:
  /// **'Tout sur {account}'**
  String sharesAllFirst(String account);

  /// A button: the limits of the account say again what each account pays.
  ///
  /// In fr, this message translates to:
  /// **'Suivre les limites'**
  String get sharesByLimits;

  /// A button that changes the second account of a purchase.
  ///
  /// In fr, this message translates to:
  /// **'Le reste sur {account}'**
  String sharesAccount(String account);

  /// Why an account pays nothing of a purchase.
  ///
  /// In fr, this message translates to:
  /// **'{account} ne fonctionne pas le {weekday}.'**
  String limitWeekday(String account, String weekday);

  /// Why an account pays nothing of a purchase.
  ///
  /// In fr, this message translates to:
  /// **'{account} ne fonctionne pas les jours fériés.'**
  String limitHoliday(String account);

  /// Why an account does not pay all of a purchase: its most in one day.
  ///
  /// In fr, this message translates to:
  /// **'Il reste {amount} pour ce jour sur {account}.'**
  String limitDay(String amount, String account);

  /// Why an account does not pay all of a purchase: what it holds.
  ///
  /// In fr, this message translates to:
  /// **'Il reste {amount} sur {account} dans l’application.'**
  String limitBalance(String amount, String account);

  /// The title of the question before a purchase beyond a limit is saved.
  ///
  /// In fr, this message translates to:
  /// **'{account} ne paie pas tout'**
  String limitStopTitle(String account);

  /// A button: the purchase beyond the limit happened, and is saved.
  ///
  /// In fr, this message translates to:
  /// **'Payé quand même'**
  String get limitPaidAnyway;

  /// A button: back to the purchase that is beyond the limit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get limitChange;

  /// Under the name of an account that has a most in one day.
  ///
  /// In fr, this message translates to:
  /// **'reste {amount} aujourd’hui'**
  String limitedLeft(String amount);

  /// Under the name of an account, on a day of the week it does not work.
  ///
  /// In fr, this message translates to:
  /// **'ne fonctionne pas aujourd’hui'**
  String get limitedWeekday;

  /// Under the name of an account, on a public holiday.
  ///
  /// In fr, this message translates to:
  /// **'ne fonctionne pas aujourd’hui, jour férié'**
  String get limitedHoliday;

  /// Under the name of an account that is not in what can be spent.
  ///
  /// In fr, this message translates to:
  /// **'compté à part'**
  String get countedApart;

  /// After what one account paid of a purchase: the whole of it.
  ///
  /// In fr, this message translates to:
  /// **'sur {amount}'**
  String partOf(String amount);

  /// A switch in the form of an account.
  ///
  /// In fr, this message translates to:
  /// **'Ce compte a des limites'**
  String get accountLimits;

  /// A button that fills in the limits of a French meal card.
  ///
  /// In fr, this message translates to:
  /// **'Remplir pour un titre-restaurant'**
  String get accountMealCard;

  /// The most the purchases of an account take in one day.
  ///
  /// In fr, this message translates to:
  /// **'Maximum par jour'**
  String get accountDayMost;

  /// No most in one day.
  ///
  /// In fr, this message translates to:
  /// **'Aucun'**
  String get accountDayMostNone;

  /// Above the days of the week, in the form of an account.
  ///
  /// In fr, this message translates to:
  /// **'Jours où il ne fonctionne pas'**
  String get accountClosedDays;

  /// A chip beside the days of the week, in the form of an account.
  ///
  /// In fr, this message translates to:
  /// **'Jours fériés : {country}'**
  String accountHolidays(String country);

  /// Above what happens beyond the limits of an account.
  ///
  /// In fr, this message translates to:
  /// **'Au-delà des limites'**
  String get accountBeyond;

  /// A choice: what happens beyond the limits of an account.
  ///
  /// In fr, this message translates to:
  /// **'M’arrêter avant d’enregistrer'**
  String get beyondStop;

  /// A choice: what happens beyond the limits of an account.
  ///
  /// In fr, this message translates to:
  /// **'Prendre le reste sur un autre compte'**
  String get beyondRest;

  /// Under the choice of another account for the rest, when there is none.
  ///
  /// In fr, this message translates to:
  /// **'Aucun autre compte dans cette devise.'**
  String get beyondRestNone;

  /// The second account of the limits.
  ///
  /// In fr, this message translates to:
  /// **'Compte qui paie le reste'**
  String get beyondRestAccount;

  /// Under the second account of the limits, when it was put away.
  ///
  /// In fr, this message translates to:
  /// **'{account} ne peut plus payer le reste : l’application vous arrête à la place.'**
  String beyondRestGone(String account);

  /// On the button that saves an account whose limits have no second account.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez le compte du reste'**
  String get gapRest;

  /// A field among the limits of an account: the one place where its money works. Followed by the place.
  ///
  /// In fr, this message translates to:
  /// **'Seulement chez'**
  String get accountOnlyAt;

  /// In the empty field of the only place where the money of an account works.
  ///
  /// In fr, this message translates to:
  /// **'Par exemple, Amazon'**
  String get accountOnlyAtHint;

  /// The last day on which what an account started with can be used.
  ///
  /// In fr, this message translates to:
  /// **'Dernier jour pour utiliser ce solde'**
  String get accountBalanceUntil;

  /// Money that can be used on any day: nothing was given.
  ///
  /// In fr, this message translates to:
  /// **'Sans date limite'**
  String get noLastDay;

  /// The last day on which an amount can be used.
  ///
  /// In fr, this message translates to:
  /// **'valable jusqu’au {day}'**
  String validUntil(String day);

  /// The cross that takes away the last day on which an amount can be used.
  ///
  /// In fr, this message translates to:
  /// **'Retirer la date limite'**
  String get removeLastDay;

  /// What is left of an amount that has a last day of use.
  ///
  /// In fr, this message translates to:
  /// **'{amount} à utiliser jusqu’au {day}'**
  String leftUntil(String amount, String day);

  /// Of an account: money that was not used before its last day.
  ///
  /// In fr, this message translates to:
  /// **'{amount} dont la date est passée'**
  String leftPassed(String amount);

  /// The note of the expense that takes away money whose last day has passed.
  ///
  /// In fr, this message translates to:
  /// **'Argent non utilisé à temps'**
  String get notUsedInTime;

  /// Under what arrived on a gift card that was bought for less than it holds.
  ///
  /// In fr, this message translates to:
  /// **'dont {amount} de gagné'**
  String arrivalGain(String amount);

  /// Under what arrived, when it is less than what was sent.
  ///
  /// In fr, this message translates to:
  /// **'C’est moins que ce qui part. Pour une différence prise par la banque, ajoutez des frais.'**
  String get arrivalLess;

  /// On the button that saves, when less arrived than was sent.
  ///
  /// In fr, this message translates to:
  /// **'Le montant arrivé est trop petit'**
  String get gapLess;

  /// The note of the income that is saved with a transfer when more arrived than was sent.
  ///
  /// In fr, this message translates to:
  /// **'Remise gagnée'**
  String get discountGained;

  /// A kind of reminder that can be turned off.
  ///
  /// In fr, this message translates to:
  /// **'Argent à utiliser avant une date'**
  String get reminderKindExpires;

  /// Where the money of an account works.
  ///
  /// In fr, this message translates to:
  /// **'utilisable seulement : {place}'**
  String onlyAtPlace(String place);

  /// Over the amounts that are asked for, and of a date whose amount is.
  ///
  /// In fr, this message translates to:
  /// **'À vérifier'**
  String get toCheckTitle;

  /// Beside a balance: how many amounts of it are guesses until the user answers.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} montant à vérifier} other{{count} montants à vérifier}}'**
  String toCheckCount(int count);

  /// Beside a balance that holds entries only: how many amounts that are asked for are not in it.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Sans {count} montant à vérifier} other{Sans {count} montants à vérifier}}'**
  String toCheckWithout(int count);

  /// An answer: the usual amount is the real one.
  ///
  /// In fr, this message translates to:
  /// **'C’est bien {amount}'**
  String checkRight(String amount);

  /// An answer: the real amount is typed next.
  ///
  /// In fr, this message translates to:
  /// **'Donner le montant exact'**
  String get checkReal;

  /// An answer, about an income. The question comes back the next day.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore reçu'**
  String get checkNotReceived;

  /// An answer, about a bill. The question comes back the next day.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore payé'**
  String get checkNotPaid;

  /// Said after “Not received yet” or “Not paid yet”, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'La question revient demain'**
  String get checkAgain;

  /// Over an entry that may be the salary or the bill that is expected.
  ///
  /// In fr, this message translates to:
  /// **'Est-ce cette opération ?'**
  String get checkMaybe;

  /// The entry is the salary or the bill that is expected.
  ///
  /// In fr, this message translates to:
  /// **'Oui, c’est elle'**
  String get checkYes;

  /// The entry is not the salary or the bill that is expected.
  ///
  /// In fr, this message translates to:
  /// **'Non, c’est autre chose'**
  String get checkNo;

  /// In a notification.
  ///
  /// In fr, this message translates to:
  /// **'Prévu le {day}. Quel est le montant ?'**
  String reminderCheck(String day);

  /// In a notification, when it may show amounts.
  ///
  /// In fr, this message translates to:
  /// **'Prévu le {day}, environ {amount}. Quel est le montant ?'**
  String reminderCheckAmount(String day, String amount);

  /// A button under a notification. Short.
  ///
  /// In fr, this message translates to:
  /// **'Donner le montant'**
  String get reminderAmount;

  /// A switch, among what is announced.
  ///
  /// In fr, this message translates to:
  /// **'Montants à vérifier'**
  String get reminderKindCheck;

  /// Under that switch.
  ///
  /// In fr, this message translates to:
  /// **'Le jour prévu, quand le montant change à chaque fois'**
  String get reminderKindCheckNote;

  /// A field, when the amount changes each time.
  ///
  /// In fr, this message translates to:
  /// **'Montant habituel'**
  String get seriesUsualAmount;

  /// A switch, when the amount changes each time.
  ///
  /// In fr, this message translates to:
  /// **'Compter ce montant dès sa date'**
  String get seriesEstimate;

  /// Under that switch.
  ///
  /// In fr, this message translates to:
  /// **'Il est dans le solde, à vérifier, jusqu’à votre réponse. Sinon, rien ne compte avant elle.'**
  String get seriesEstimateHelp;

  /// A field: the least that an income can be.
  ///
  /// In fr, this message translates to:
  /// **'Montant le plus bas'**
  String get seriesLowest;

  /// A field: the most that a bill can be.
  ///
  /// In fr, this message translates to:
  /// **'Montant le plus haut'**
  String get seriesHighest;

  /// In a field that can stay empty.
  ///
  /// In fr, this message translates to:
  /// **'Facultatif'**
  String get seriesOptional;

  /// Under the lowest or the highest amount.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui peut être dépensé compte celui-ci tant que le montant n’est pas vérifié.'**
  String get seriesCarefulHelp;

  /// On the button, when the lowest amount is not below the usual one: what to change.
  ///
  /// In fr, this message translates to:
  /// **'Le plus bas est sous le montant habituel'**
  String get seriesGapLowest;

  /// On the button, when the highest amount is not above the usual one: what to change.
  ///
  /// In fr, this message translates to:
  /// **'Le plus haut dépasse le montant habituel'**
  String get seriesGapHighest;

  /// Over a card that proposes one.
  ///
  /// In fr, this message translates to:
  /// **'Un montant habituel plus juste'**
  String get usualTitle;

  /// What a card says of a bill or an income whose amount changes.
  ///
  /// In fr, this message translates to:
  /// **'Les {count} derniers montants sont autour de {now}. Vous comptez sur {before}.'**
  String usualSaid(int count, String now, String before);

  /// A button of that card.
  ///
  /// In fr, this message translates to:
  /// **'Compter sur {amount}'**
  String usualKeep(String amount);

  /// Said after that button, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'Montant habituel changé'**
  String get usualKept;

  /// Over the incomes that the balance counts until their amount is told.
  ///
  /// In fr, this message translates to:
  /// **'Ajouté, à vérifier'**
  String get safeAdded;

  /// Beside an income to check, where its lowest amount is counted.
  ///
  /// In fr, this message translates to:
  /// **'compté au plus bas'**
  String get countedLowest;

  /// Beside a bill, where its highest amount is counted.
  ///
  /// In fr, this message translates to:
  /// **'compté au plus haut'**
  String get countedHighest;

  /// A switch: whether a closer usual amount is proposed.
  ///
  /// In fr, this message translates to:
  /// **'Montants habituels à revoir'**
  String get insightsUsual;

  /// Under that switch.
  ///
  /// In fr, this message translates to:
  /// **'Un salaire ou une facture qui s’éloigne du montant habituel'**
  String get insightsUsualHelp;

  /// After a date, inside a line: the amount is asked for.
  ///
  /// In fr, this message translates to:
  /// **'à vérifier'**
  String get toCheckInside;

  /// Under the total of a currency: money of accounts with limits or places, which is not in it.
  ///
  /// In fr, this message translates to:
  /// **'À part : {amount} utilisables à certains endroits'**
  String pocketApart(String amount);

  /// In the limits of an account: until when the money that arrives there can be used. Under it, the rule.
  ///
  /// In fr, this message translates to:
  /// **'Date limite de ce qui arrive'**
  String get accountExpiry;

  /// In the page where that rule is chosen.
  ///
  /// In fr, this message translates to:
  /// **'Elle s’applique à tout ce qui arrive sur ce compte. La date d’un seul montant peut toujours être changée.'**
  String get accountExpiryHelp;

  /// A rule: what arrives works until that day, of the same year or of a later one.
  ///
  /// In fr, this message translates to:
  /// **'{years, plural, =0{{day}, la même année} =1{{day}, l’année suivante} other{{day}, {years} ans après}}'**
  String expiryEachYear(int years, String day);

  /// The last day of a month, for a rule that comes back each year.
  ///
  /// In fr, this message translates to:
  /// **'fin {month}'**
  String expiryEndOf(String month);

  /// A rule: how long what arrives can be used.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 jour après l’arrivée} other{{count} jours après l’arrivée}}'**
  String expiryAfterDays(int count);

  /// A rule: how long what arrives can be used.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 mois après l’arrivée} other{{count} mois après l’arrivée}}'**
  String expiryAfterMonths(int count);

  /// A rule: how long what arrives can be used.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 an après l’arrivée} other{{count} ans après l’arrivée}}'**
  String expiryAfterYears(int count);

  /// A choice of rule: the day is chosen under it.
  ///
  /// In fr, this message translates to:
  /// **'Un jour de l’année'**
  String get expiryYearly;

  /// A choice of rule: a number of days, months or years is typed under it.
  ///
  /// In fr, this message translates to:
  /// **'Une durée après l’arrivée'**
  String get expiryAfter;

  /// The day of the year of the rule.
  ///
  /// In fr, this message translates to:
  /// **'Quel jour'**
  String get expiryDay;

  /// The year of that day: that of the arrival.
  ///
  /// In fr, this message translates to:
  /// **'La même année'**
  String get expirySameYear;

  /// The year of that day: the one after the arrival.
  ///
  /// In fr, this message translates to:
  /// **'L’année suivante'**
  String get expiryNextYear;

  /// The field for the number of days, months or years.
  ///
  /// In fr, this message translates to:
  /// **'Combien'**
  String get expiryCount;

  /// The unit of that number.
  ///
  /// In fr, this message translates to:
  /// **'jours'**
  String get expiryDays;

  /// The unit of that number.
  ///
  /// In fr, this message translates to:
  /// **'mois'**
  String get expiryMonths;

  /// The unit of that number.
  ///
  /// In fr, this message translates to:
  /// **'ans'**
  String get expiryYears;

  /// The button that keeps the rule.
  ///
  /// In fr, this message translates to:
  /// **'Choisir'**
  String get expiryChoose;

  /// On an account with a rule: money that was there before it.
  ///
  /// In fr, this message translates to:
  /// **'{amount} sans date limite'**
  String expiryUndated(String amount);

  /// The button next to that, and in the question.
  ///
  /// In fr, this message translates to:
  /// **'Dater'**
  String get expiryDate;

  /// The title of a question, once the rule of an account that holds money was changed.
  ///
  /// In fr, this message translates to:
  /// **'Dater ce qui est déjà là ?'**
  String get expiryDateAsk;

  /// In that question.
  ///
  /// In fr, this message translates to:
  /// **'Avec la nouvelle règle, la date de {amount} serait déjà passée : l’application demandera ce qu’ils sont devenus.'**
  String expiryDatePassed(String amount);

  /// The other answer to that question.
  ///
  /// In fr, this message translates to:
  /// **'Laisser ainsi'**
  String get expiryDateNo;

  /// Said once it is done, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'Dates ajoutées'**
  String get expiryDated;

  /// Under the name of an account, next to an amount whose last day has passed.
  ///
  /// In fr, this message translates to:
  /// **'Date passée le {day}, à confirmer'**
  String passedOn(String day);

  /// The question about it.
  ///
  /// In fr, this message translates to:
  /// **'Qu’est devenu cet argent ?'**
  String get passedAsk;

  /// Under that question.
  ///
  /// In fr, this message translates to:
  /// **'Dont {amount} déjà gardés une fois. Vérifiez d’abord le solde réel.'**
  String passedKeptBefore(String amount);

  /// An answer: it can still be used. The day comes from the rule of the account.
  ///
  /// In fr, this message translates to:
  /// **'Gardé, jusqu’au {day}'**
  String passedKeptUntil(String day);

  /// An answer: the day is asked for.
  ///
  /// In fr, this message translates to:
  /// **'Gardé, avec une autre date'**
  String get passedKeptOther;

  /// An answer: the amount is asked for, then the day.
  ///
  /// In fr, this message translates to:
  /// **'Une partie seulement a été gardée'**
  String get passedPart;

  /// The title of the keypad.
  ///
  /// In fr, this message translates to:
  /// **'Montant gardé'**
  String get passedPartAsk;

  /// When more than what is left was typed.
  ///
  /// In fr, this message translates to:
  /// **'Il n’en reste que {amount}.'**
  String passedPartMost(String amount);

  /// The title of the days that are proposed.
  ///
  /// In fr, this message translates to:
  /// **'Jusqu’à quand ?'**
  String get passedUntilAsk;

  /// An answer: one expense takes it off.
  ///
  /// In fr, this message translates to:
  /// **'Perdu : le retirer du compte'**
  String get passedRemoved;

  /// An answer.
  ///
  /// In fr, this message translates to:
  /// **'Demander à nouveau dans une semaine'**
  String get passedWeek;

  /// An answer: the entry shown above it did.
  ///
  /// In fr, this message translates to:
  /// **'C’est cette opération qui l’a retiré'**
  String get passedEntry;

  /// Said once it is done, with an undo. Also a line of the page of an account.
  ///
  /// In fr, this message translates to:
  /// **'{amount} gardés jusqu’au {day}'**
  String passedDoneKept(String amount, String day);

  /// Said once it is done, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'{amount} retirés du compte'**
  String passedDoneRemoved(String amount);

  /// Said once it is done, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'La question reviendra le {day}'**
  String passedDoneLater(String day);

  /// Said once it is done, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'Opération reconnue'**
  String get passedDoneEntry;

  /// On what was kept after its last day.
  ///
  /// In fr, this message translates to:
  /// **'Changer la date'**
  String get keptChange;

  /// Said once it is done, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'Date changée'**
  String get keptChanged;

  /// On what was kept after its last day.
  ///
  /// In fr, this message translates to:
  /// **'Finalement, ce n’était pas gardé'**
  String get keptForget;

  /// Said once it is done, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'L’application demandera à nouveau'**
  String get keptForgotten;

  /// On the page of an account.
  ///
  /// In fr, this message translates to:
  /// **'{amount} retirés en trop : une dépense d’avant a été ajoutée depuis'**
  String tooMuchOff(String amount);

  /// The button next to that.
  ///
  /// In fr, this message translates to:
  /// **'Corriger'**
  String get tooMuchFix;

  /// Said once it is done, with an undo.
  ///
  /// In fr, this message translates to:
  /// **'Montant corrigé'**
  String get tooMuchFixed;

  /// A reminder of an account whose money cannot be used after a date.
  ///
  /// In fr, this message translates to:
  /// **'Dernier jour pour utiliser cet argent : {day}. Utilisez-le, ou vérifiez s’il peut être gardé après.'**
  String reminderExpires(String day);

  /// The same with the amount, when the user asked for amounts.
  ///
  /// In fr, this message translates to:
  /// **'Dernier jour pour utiliser {amount} : {day}. Utilisez-les, ou vérifiez s’ils peuvent être gardés après.'**
  String reminderExpiresAmount(String amount, String day);

  /// A reminder, the day after the last day of the money of an account.
  ///
  /// In fr, this message translates to:
  /// **'Cet argent était utilisable jusqu’au {day}. Qu’est-il devenu ?'**
  String reminderPassed(String day);

  /// Under the switch for the reminders of money that can be used until a date.
  ///
  /// In fr, this message translates to:
  /// **'Un mois avant, une semaine avant, puis le lendemain'**
  String get reminderKindExpiresNote;

  /// What the form of an account still needs, when it was said to have limits.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez au moins une limite'**
  String get gapLimits;

  /// An action of the question about money whose last day has passed.
  ///
  /// In fr, this message translates to:
  /// **'Voir le compte'**
  String get passedSee;

  /// What the rule gives for money that arrives today.
  ///
  /// In fr, this message translates to:
  /// **'Reçu aujourd’hui : valable jusqu’au {day}'**
  String expiryExample(String day);

  /// Money that is on an account whose rule was just set.
  ///
  /// In fr, this message translates to:
  /// **'{amount} sans date limite.'**
  String expiryDateUndated(String amount);

  /// Money that the rule of before had dated.
  ///
  /// In fr, this message translates to:
  /// **'{amount} avec une date de l’ancienne règle.'**
  String expiryDateRedated(String amount);

  /// A reminder the day after the last day of an amount.
  ///
  /// In fr, this message translates to:
  /// **'Argent à utiliser jusqu’au {day} : {amount}. Qu’est-il devenu ?'**
  String reminderPassedAmount(String amount, String day);

  /// What the limits of an account can be.
  ///
  /// In fr, this message translates to:
  /// **'Un maximum par jour, des jours où il ne fonctionne pas, un seul endroit où l’utiliser, ou une date limite.'**
  String get accountLimitsHelp;

  /// The answer about money whose day has passed does not fit any more.
  ///
  /// In fr, this message translates to:
  /// **'Quelque chose a changé depuis : rien n’a été modifié.'**
  String get passedChanged;

  /// The user typed zero as the part that was kept.
  ///
  /// In fr, this message translates to:
  /// **'Aucun montant saisi : rien n’a changé.'**
  String get passedPartNone;

  /// Which numbers the time after the arrival can be.
  ///
  /// In fr, this message translates to:
  /// **'Entre 1 et {most}'**
  String expiryRange(int most);

  /// The page that asks about last week's purchases and the use of subscriptions.
  ///
  /// In fr, this message translates to:
  /// **'Votre semaine'**
  String get reviewTitle;

  /// Opens the page of the questions.
  ///
  /// In fr, this message translates to:
  /// **'Répondre'**
  String get reviewOpen;

  /// Shown when there is nothing to ask about.
  ///
  /// In fr, this message translates to:
  /// **'Aucune question cette semaine.'**
  String get reviewNone;

  /// Above the purchases that are asked about.
  ///
  /// In fr, this message translates to:
  /// **'Ça valait le coup ?'**
  String get reviewPurchases;

  /// The days of the purchases that are asked about.
  ///
  /// In fr, this message translates to:
  /// **'Vos plus gros achats, du {from} au {to}'**
  String reviewPurchasesOf(String from, String to);

  /// Above the subscriptions whose use is asked about.
  ///
  /// In fr, this message translates to:
  /// **'Vous vous en servez ?'**
  String get reviewUses;

  /// The month whose use is asked about.
  ///
  /// In fr, this message translates to:
  /// **'Vos abonnements en {month}'**
  String reviewUsesOf(String month);

  /// Under the questions.
  ///
  /// In fr, this message translates to:
  /// **'Vos réponses restent dans l’application. Vous pouvez passer une question : cela ne change rien.'**
  String get reviewHelp;

  /// Gives no answer to a question.
  ///
  /// In fr, this message translates to:
  /// **'Passer'**
  String get reviewPass;

  /// Stops the question about the use of one subscription.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus demander'**
  String get reviewStop;

  /// Said once the question is stopped for one subscription.
  ///
  /// In fr, this message translates to:
  /// **'L’application ne demandera plus pour cet abonnement'**
  String get reviewNotAsked;

  /// What a subscription comes to in a month.
  ///
  /// In fr, this message translates to:
  /// **'{amount} par mois'**
  String reviewAMonth(String amount);

  /// A purchase was worth it.
  ///
  /// In fr, this message translates to:
  /// **'Oui'**
  String get worthIt;

  /// A purchase is regretted.
  ///
  /// In fr, this message translates to:
  /// **'Je regrette'**
  String get worthRegret;

  /// A subscription is used often.
  ///
  /// In fr, this message translates to:
  /// **'Souvent'**
  String get useOften;

  /// A subscription is used sometimes.
  ///
  /// In fr, this message translates to:
  /// **'Parfois'**
  String get useSometimes;

  /// A subscription is never used.
  ///
  /// In fr, this message translates to:
  /// **'Jamais'**
  String get useNever;

  /// Opens the field for how many times a subscription was used.
  ///
  /// In fr, this message translates to:
  /// **'Un nombre de fois'**
  String get useCount;

  /// Title of the sheet where the number of uses is typed.
  ///
  /// In fr, this message translates to:
  /// **'Combien de fois ?'**
  String get useCountTitle;

  /// The field where the number of uses is typed.
  ///
  /// In fr, this message translates to:
  /// **'Nombre'**
  String get useCountField;

  /// The switch of the weekly review.
  ///
  /// In fr, this message translates to:
  /// **'Votre semaine'**
  String get insightsReview;

  /// What the switch of the weekly review does.
  ///
  /// In fr, this message translates to:
  /// **'Chaque semaine, vos plus gros achats ; chaque mois, l’usage de vos abonnements. Jamais de notification'**
  String get insightsReviewHelp;

  /// A switch in the form of a subscription.
  ///
  /// In fr, this message translates to:
  /// **'Demander si vous l’utilisez'**
  String get seriesAskUse;

  /// What the switch does.
  ///
  /// In fr, this message translates to:
  /// **'Une fois par mois, dans « Votre semaine ».'**
  String get seriesAskUseHelp;

  /// A subscription that was not used for two months.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez répondu ne pas l’avoir utilisé en {first} ni en {last}. Prix : {price}.'**
  String suggestUnused(String first, String last, String price);

  /// Why an unused subscription is proposed.
  ///
  /// In fr, this message translates to:
  /// **'L’application le propose quand vous répondez « Jamais », ou zéro, deux mois de suite.'**
  String get suggestWhyUnused;

  /// A purchase was okay.
  ///
  /// In fr, this message translates to:
  /// **'Ça va'**
  String get worthOkay;

  /// Why a suggestion is made.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez répondu ne pas l’avoir utilisé, et la date limite arrive dans les {days} jours. Elle vient du préavis ou de l’engagement que vous avez saisi.'**
  String suggestWhyCancelUnused(int days);

  /// Under insightsCancelBy.
  ///
  /// In fr, this message translates to:
  /// **'Pour ce que vous comptez résilier, ou dites ne pas utiliser, deux semaines avant.'**
  String get insightsCancelByHelp;

  /// Under “Your week”, once that suggestion was refused three times in a row.
  ///
  /// In fr, this message translates to:
  /// **'Abonnements non utilisés : en pause jusqu’au {day}'**
  String insightsUnusedPausedUntil(String day);

  /// The price of something that comes back is in another currency.
  ///
  /// In fr, this message translates to:
  /// **'Le prix n’a pas bougé : {price}. Le {day}, il a coûté {now} au lieu de {before}, à cause du taux de change.'**
  String insightRate(String price, String day, String now, String before);

  /// What conversions cost together, in one currency.
  ///
  /// In fr, this message translates to:
  /// **'Coût : {amount} face au taux de référence'**
  String insightConversionsMore(String amount);

  /// What conversions gave more than the reference, in one currency.
  ///
  /// In fr, this message translates to:
  /// **'Gain : {amount} face au taux de référence'**
  String insightConversionsLess(String amount);

  /// The user opened this from a card, and then changed an entry.
  ///
  /// In fr, this message translates to:
  /// **'Il n’y a plus rien à dire de vos conversions des derniers jours.'**
  String get insightConversionsGone;

  /// Under the name of a cash account.
  ///
  /// In fr, this message translates to:
  /// **'Aucun comptage depuis le {day} : ce qui reste est calculé, pas vérifié.'**
  String insightNotCounted(String day);

  /// Button of a card.
  ///
  /// In fr, this message translates to:
  /// **'Voir les conversions'**
  String get insightSeeConversions;

  /// Button of a card.
  ///
  /// In fr, this message translates to:
  /// **'Voir les opérations'**
  String get insightSeeEntries;

  /// A switch.
  ///
  /// In fr, this message translates to:
  /// **'Taux et conversions'**
  String get insightsCurrencies;

  /// Under a switch.
  ///
  /// In fr, this message translates to:
  /// **'Un prix qui n’a pas bougé et qui coûte plus ou moins à cause du taux, et ce que coûtent vos conversions.'**
  String get insightsCurrenciesHelp;

  /// A switch: what the figures of the app do without.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui manque'**
  String get insightsMissing;

  /// Under a switch.
  ///
  /// In fr, this message translates to:
  /// **'Les opérations sans catégorie, et les espèces qui n’ont pas été comptées depuis longtemps.'**
  String get insightsMissingHelp;

  /// Before one line for each currency.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} conversion en {days} jours, frais compris :} other{{count} conversions en {days} jours, frais compris :}}'**
  String insightConversions(int count, int days);

  /// Some have no reference rate, or a fee without one.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Coût pas encore connu pour {count} autre} other{Coût pas encore connu pour {count} autres}}'**
  String insightConversionsUnknown(int count);

  /// How many entries wait for a category.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} opération n’a pas de catégorie : les limites par catégorie ne la comptent pas.} other{{count} opérations n’ont pas de catégorie : les limites par catégorie ne les comptent pas.}}'**
  String insightNoCategorySaid(int count);

  /// The user opened the list from a card, and gave a category to each.
  ///
  /// In fr, this message translates to:
  /// **'Toutes vos opérations ont une catégorie.'**
  String get insightNoCategoryNone;

  /// After the day of a purchase, in place of its amount.
  ///
  /// In fr, this message translates to:
  /// **'coût pas encore connu, faute de taux'**
  String get reviewCostUnknown;

  /// The user got more than the reference rate gives. Never called good.
  ///
  /// In fr, this message translates to:
  /// **'Gain : {amount} ({percent} %)'**
  String costBetter(String amount, String percent);

  /// The same, when the reference is too small for a percentage.
  ///
  /// In fr, this message translates to:
  /// **'Gain : {amount}'**
  String costBetterAlone(String amount);

  /// The same, when the user still got more than the reference rate gives.
  ///
  /// In fr, this message translates to:
  /// **'Avec les frais, gain : {amount}'**
  String costWithFeesBetter(String amount);

  /// What the periods before spent beyond their limit. It lowers this one.
  ///
  /// In fr, this message translates to:
  /// **'Dépassement d’avant, à déduire : {amount}'**
  String budgetCarriedLess(String amount);

  /// The title of a page.
  ///
  /// In fr, this message translates to:
  /// **'{currency} : les {days} prochains jours'**
  String horizonTitle(String currency, int days);

  /// In place of the list.
  ///
  /// In fr, this message translates to:
  /// **'Rien de prévu dans les {days} prochains jours'**
  String horizonNothing(int days);

  /// What a touch does, for a screen reader.
  ///
  /// In fr, this message translates to:
  /// **'voir les {days} prochains jours'**
  String horizonSee(int days);

  /// Under the name of another currency that has money.
  ///
  /// In fr, this message translates to:
  /// **'Jusqu’à {amount} à convertir sans manquer dans les {days} jours'**
  String shortfallConvert(String amount, int days);

  /// The page of a warning that is no longer true.
  ///
  /// In fr, this message translates to:
  /// **'Aucun manque prévu dans les {days} prochains jours'**
  String shortfallClear(int days);

  /// Under that kind of reminder.
  ///
  /// In fr, this message translates to:
  /// **'Quand vos comptes devraient passer sous zéro dans les {days} jours, une seule fois'**
  String reminderKindShortfallNote(int days);

  /// Why it is proposed.
  ///
  /// In fr, this message translates to:
  /// **'C’est le montant du milieu des {count} derniers. L’application le dit à partir de trois, quand il s’éloigne d’au moins {percent} % de celui sur lequel vous comptez.'**
  String usualWhy(int count, int percent);

  /// How many questions have no answer.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} question sur vos achats ou vos abonnements} other{{count} questions sur vos achats et vos abonnements}}'**
  String reviewWaits(int count);

  /// What one use of a subscription cost.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} fois : {amount}} other{{count} fois : {amount} à chaque fois}}'**
  String reviewEach(int count, String amount);

  /// How many times a subscription was used.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune fois} one{{count} fois} other{{count} fois}}'**
  String useTimes(int count);

  /// Under the choice of the dates that are shown.
  ///
  /// In fr, this message translates to:
  /// **'Les dates hégiriennes sont calculées. La lune ou une autorité peuvent dire un autre jour : vous pouvez alors déplacer le début d’un mois.'**
  String get hijriNote;

  /// The title of the list of months.
  ///
  /// In fr, this message translates to:
  /// **'Le premier jour de chaque mois'**
  String get hijriMonths;

  /// Beside the month that runs.
  ///
  /// In fr, this message translates to:
  /// **'Mois en cours'**
  String get hijriNow;

  /// A date: 12 rajab 1448.
  ///
  /// In fr, this message translates to:
  /// **'{day} {month} {year}'**
  String hijriDate(String day, String month, String year);

  /// A month of a year.
  ///
  /// In fr, this message translates to:
  /// **'{month} {year}'**
  String hijriMonthOf(String month, String year);

  /// A button above the list.
  ///
  /// In fr, this message translates to:
  /// **'Mois plus anciens'**
  String get hijriEarlier;

  /// A button under the list.
  ///
  /// In fr, this message translates to:
  /// **'Mois suivants'**
  String get hijriLater;

  /// How far a month is from its calculated start.
  ///
  /// In fr, this message translates to:
  /// **'{days, plural, one{{days} jour plus tôt} other{{days} jours plus tôt}}'**
  String hijriSooner(int days);

  /// The same.
  ///
  /// In fr, this message translates to:
  /// **'{days, plural, one{{days} jour plus tard} other{{days} jours plus tard}}'**
  String hijriAfter(int days);

  /// Under a month.
  ///
  /// In fr, this message translates to:
  /// **'{shift}, déplacé par vous'**
  String hijriMoved(String shift);

  /// Under a month.
  ///
  /// In fr, this message translates to:
  /// **'{shift}, à cause d’un mois voisin que vous avez déplacé'**
  String hijriFollows(String shift);

  /// A choice in the list of starts.
  ///
  /// In fr, this message translates to:
  /// **'Laissé au calcul'**
  String get hijriLeft;

  /// Under a choice that cannot be taken.
  ///
  /// In fr, this message translates to:
  /// **'Impossible : avec les mois que vous avez déplacés, l’un d’eux n’aurait pas 29 ou 30 jours'**
  String get hijriNoRoom;

  /// A month.
  ///
  /// In fr, this message translates to:
  /// **'mouharram'**
  String get hijri1;

  /// A month.
  ///
  /// In fr, this message translates to:
  /// **'safar'**
  String get hijri2;

  /// A month.
  ///
  /// In fr, this message translates to:
  /// **'rabia al awal'**
  String get hijri3;

  /// A month.
  ///
  /// In fr, this message translates to:
  /// **'rabia ath-thani'**
  String get hijri4;

  /// A month.
  ///
  /// In fr, this message translates to:
  /// **'joumada al oula'**
  String get hijri5;

  /// A month.
  ///
  /// In fr, this message translates to:
  /// **'joumada ath-thania'**
  String get hijri6;

  /// A month.
  ///
  /// In fr, this message translates to:
  /// **'rajab'**
  String get hijri7;

  /// A month.
  ///
  /// In fr, this message translates to:
  /// **'chaabane'**
  String get hijri8;

  /// A month.
  ///
  /// In fr, this message translates to:
  /// **'ramadan'**
  String get hijri9;

  /// A month.
  ///
  /// In fr, this message translates to:
  /// **'chawwal'**
  String get hijri10;

  /// A month.
  ///
  /// In fr, this message translates to:
  /// **'dhou al qi’da'**
  String get hijri11;

  /// A month.
  ///
  /// In fr, this message translates to:
  /// **'dhou al-hijja'**
  String get hijri12;

  /// What a conversion cost once its fees are counted, though it gave more than the reference rate before them.
  ///
  /// In fr, this message translates to:
  /// **'Avec les frais, coût : {amount}'**
  String costWithFeesMore(String amount);

  /// The title of a reminder on the locked screen. It says nothing of what the year is for.
  ///
  /// In fr, this message translates to:
  /// **'Une année lunaire est complète'**
  String get reminderLunar;

  /// Under reminderLunar. It says nothing of what the year is for.
  ///
  /// In fr, this message translates to:
  /// **'Elle s’achève le {day}. Le détail est dans l’application.'**
  String reminderLunarBody(String day);

  /// A kind of reminder, in the settings: the day the year of zakat is complete.
  ///
  /// In fr, this message translates to:
  /// **'Fin de l’année lunaire'**
  String get reminderKindLunar;

  /// Under reminderKindLunar.
  ///
  /// In fr, this message translates to:
  /// **'Pour la zakat, une fois choisis les comptes et le seuil. Le rappel ne dit ni son nom ni aucun montant.'**
  String get reminderKindLunarNote;

  /// The page about zakat on money.
  ///
  /// In fr, this message translates to:
  /// **'Zakat'**
  String get zakatTitle;

  /// Always on the page about zakat.
  ///
  /// In fr, this message translates to:
  /// **'L’application calcule à partir de ce que vous choisissez et saisissez. Elle ne donne aucun avis religieux : les écoles ne comptent pas toutes la même chose.'**
  String get zakatNote;

  /// Above what is to be done first on the page about zakat.
  ///
  /// In fr, this message translates to:
  /// **'Étape {number} sur 2'**
  String zakatStep(int number);

  /// The first step.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez les comptes qui comptent pour la zakat.'**
  String get zakatStepAccounts;

  /// The second step.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le seuil (nisab) donné par l’autorité que vous suivez. L’application n’en propose aucun.'**
  String get zakatStepThreshold;

  /// A button of the first step, and the title of the list it opens.
  ///
  /// In fr, this message translates to:
  /// **'Choisir les comptes'**
  String get zakatChooseAccounts;

  /// A button of the second step.
  ///
  /// In fr, this message translates to:
  /// **'Saisir le seuil'**
  String get zakatTypeThreshold;

  /// The first day of the lunar year that goes on, with its Hijri date.
  ///
  /// In fr, this message translates to:
  /// **'Année commencée le {day}'**
  String zakatStarted(String day);

  /// The last day of the lunar year, and how far it is (zakatLeft).
  ///
  /// In fr, this message translates to:
  /// **'Elle est complète le {day}, {left}.'**
  String zakatEnds(String day, String left);

  /// How far the end of the year is, inside zakatEnds.
  ///
  /// In fr, this message translates to:
  /// **'{days, plural, one{dans {days} jour} other{dans {days} jours}}'**
  String zakatLeft(int days);

  /// The total of today is below the nisab, and no year goes on.
  ///
  /// In fr, this message translates to:
  /// **'Sous le seuil'**
  String get zakatBelow;

  /// Under zakatBelow.
  ///
  /// In fr, this message translates to:
  /// **'Il manque {amount} pour l’atteindre. Une année commence ce jour-là.'**
  String zakatBelowBy(String amount);

  /// Under zakatBelow: what the last fall did.
  ///
  /// In fr, this message translates to:
  /// **'Le {day}, le total était sous le seuil, et l’année qui courait s’est arrêtée.'**
  String zakatFell(String day);

  /// While a year goes on and the total is below.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd’hui, il manque {amount} pour atteindre le seuil. Vous avez choisi que l’année continue : seuls le premier jour et le dernier comptent.'**
  String zakatBelowGoesOn(String amount);

  /// A rate is missing, and no year goes on.
  ///
  /// In fr, this message translates to:
  /// **'Total inconnu'**
  String get zakatUnknown;

  /// A rate is missing today.
  ///
  /// In fr, this message translates to:
  /// **'Aucun taux connu pour {currencies} : ce total n’est pas calculé.'**
  String zakatNoRate(String currencies);

  /// A lunar year that is over and of which no trace was kept.
  ///
  /// In fr, this message translates to:
  /// **'Année complète le {day}'**
  String zakatComplete(String day);

  /// Under zakatComplete.
  ///
  /// In fr, this message translates to:
  /// **'Elle avait commencé le {day}.'**
  String zakatCompleteFrom(String day);

  /// Where the amount due comes from.
  ///
  /// In fr, this message translates to:
  /// **'2,5 % de {total}'**
  String zakatDue(String total);

  /// In place of the amount due.
  ///
  /// In fr, this message translates to:
  /// **'Montant inconnu : aucun taux ce jour-là pour {currencies}.'**
  String zakatDueNoRate(String currencies);

  /// In place of the amount due.
  ///
  /// In fr, this message translates to:
  /// **'Montant inconnu : le solde de ce jour-là n’est pas connu pour {accounts}.'**
  String zakatDueUnknown(String accounts);

  /// On the last day of the year.
  ///
  /// In fr, this message translates to:
  /// **'La journée n’est pas finie : ce montant peut encore changer. La trace se garde à partir de demain.'**
  String get zakatDayNotOver;

  /// A button: the year, its total and what was due are kept, and never worked out again.
  ///
  /// In fr, this message translates to:
  /// **'Garder une trace'**
  String get zakatKeep;

  /// After zakatKeep.
  ///
  /// In fr, this message translates to:
  /// **'Trace gardée. Elle ne changera plus.'**
  String get zakatKept;

  /// A button: that year was settled outside the app.
  ///
  /// In fr, this message translates to:
  /// **'Déjà réglée'**
  String get zakatSettled;

  /// Above the total of today.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd’hui, estimé'**
  String get zakatToday;

  /// The total of today.
  ///
  /// In fr, this message translates to:
  /// **'Total de ce qui compte'**
  String get zakatTotal;

  /// What would be due if the year were complete today.
  ///
  /// In fr, this message translates to:
  /// **'Si c’était aujourd’hui : 2,5 %'**
  String get zakatIfToday;

  /// The nisab that applies today.
  ///
  /// In fr, this message translates to:
  /// **'Seuil du jour'**
  String get zakatThresholdNow;

  /// Since when the balances are known.
  ///
  /// In fr, this message translates to:
  /// **'Avant le {day}, tous les soldes ne sont pas connus.'**
  String zakatEarlier(String day);

  /// How many days could not be counted.
  ///
  /// In fr, this message translates to:
  /// **'{days, plural, one{{days} jour n’a pas de taux : il ne commence ni n’arrête une année.} other{{days} jours n’ont pas de taux : ils ne commencent ni n’arrêtent une année.}}'**
  String zakatDaysUnknown(int days);

  /// No threshold was typed for those days.
  ///
  /// In fr, this message translates to:
  /// **'Les jours avant le {day} sont comparés au premier seuil saisi.'**
  String zakatFirstThreshold(String day);

  /// Accounts that count and whose first balance nobody typed.
  ///
  /// In fr, this message translates to:
  /// **'Solde de départ non donné, compté à partir de zéro : {accounts}.'**
  String zakatNoOpening(String accounts);

  /// Above the accounts and what is outside them.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui compte'**
  String get zakatCounts;

  /// A button: gold, cash kept elsewhere, money lent, a debt that is due.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter hors des comptes'**
  String get zakatAdd;

  /// Under zakatAdd.
  ///
  /// In fr, this message translates to:
  /// **'Or, espèces gardées ailleurs, argent prêté, dette à payer.'**
  String get zakatAddNote;

  /// The first day something counts.
  ///
  /// In fr, this message translates to:
  /// **'Depuis le {day}'**
  String zakatSince(String day);

  /// The first day and the last one something counts.
  ///
  /// In fr, this message translates to:
  /// **'Du {from} au {until}'**
  String zakatUntil(String from, String until);

  /// A debt: it lowers the total.
  ///
  /// In fr, this message translates to:
  /// **'À déduire'**
  String get zakatOwed;

  /// Something owned: it adds to the total.
  ///
  /// In fr, this message translates to:
  /// **'S’ajoute au total'**
  String get zakatOwned;

  /// Above the threshold, the rule and the start of the year.
  ///
  /// In fr, this message translates to:
  /// **'Votre choix'**
  String get zakatSettings;

  /// Which country's nisab applies.
  ///
  /// In fr, this message translates to:
  /// **'Pays du seuil'**
  String get zakatCountry;

  /// The first day a nisab applies.
  ///
  /// In fr, this message translates to:
  /// **'Seuil à partir du {day}'**
  String zakatThresholdFrom(String day);

  /// A button: the nisab of another year.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un seuil'**
  String get zakatAddThreshold;

  /// The first day a threshold or an item counts, in its form.
  ///
  /// In fr, this message translates to:
  /// **'Premier jour'**
  String get zakatFirstDay;

  /// In the form of a threshold: where the figure was read. A short label.
  ///
  /// In fr, this message translates to:
  /// **'Son origine'**
  String get zakatSource;

  /// The title of the form of something that is in no account.
  ///
  /// In fr, this message translates to:
  /// **'Hors des comptes'**
  String get zakatItem;

  /// In the form of an item whose amount was changed.
  ///
  /// In fr, this message translates to:
  /// **'Ce montant compte à partir du'**
  String get zakatNewFrom;

  /// Under zakatNewFrom.
  ///
  /// In fr, this message translates to:
  /// **'Les jours d’avant gardent l’ancien montant.'**
  String get zakatNewFromNote;

  /// A button: an item counted until yesterday.
  ///
  /// In fr, this message translates to:
  /// **'Ne compte plus'**
  String get zakatStop;

  /// After zakatStop.
  ///
  /// In fr, this message translates to:
  /// **'« {name} » comptait jusqu’à hier.'**
  String zakatStopped(String name);

  /// After a threshold or an item was deleted.
  ///
  /// In fr, this message translates to:
  /// **'Supprimé, pour les jours passés aussi.'**
  String get zakatDeleted;

  /// What a fall below the threshold does.
  ///
  /// In fr, this message translates to:
  /// **'Sous le seuil en cours d’année'**
  String get zakatRule;

  /// One of the two rules.
  ///
  /// In fr, this message translates to:
  /// **'L’année s’arrête'**
  String get zakatRuleAgain;

  /// Under zakatRuleAgain.
  ///
  /// In fr, this message translates to:
  /// **'Une autre commence quand le total est de retour.'**
  String get zakatRuleAgainNote;

  /// The other rule.
  ///
  /// In fr, this message translates to:
  /// **'L’année continue'**
  String get zakatRuleEnds;

  /// Under zakatRuleEnds.
  ///
  /// In fr, this message translates to:
  /// **'Seuls le premier jour et le dernier comptent.'**
  String get zakatRuleEndsNote;

  /// The day the lunar year starts.
  ///
  /// In fr, this message translates to:
  /// **'Début de l’année'**
  String get zakatStart;

  /// The user typed no day.
  ///
  /// In fr, this message translates to:
  /// **'Trouvé par le calcul'**
  String get zakatStartFound;

  /// The user typed the day.
  ///
  /// In fr, this message translates to:
  /// **'{day}, indiqué par vous'**
  String zakatStartTyped(String day);

  /// A button that takes away the day that was typed.
  ///
  /// In fr, this message translates to:
  /// **'Laisser le calcul le trouver'**
  String get zakatStartClear;

  /// Above the years that were kept.
  ///
  /// In fr, this message translates to:
  /// **'Traces gardées'**
  String get zakatRecords;

  /// The last day of a year that was kept.
  ///
  /// In fr, this message translates to:
  /// **'Le {day}'**
  String zakatRecordOf(String day);

  /// The day of the entry that paid it.
  ///
  /// In fr, this message translates to:
  /// **'Payée le {day}'**
  String zakatPaid(String day);

  /// No entry is said to have paid it.
  ///
  /// In fr, this message translates to:
  /// **'Aucun paiement relié'**
  String get zakatNotLinked;

  /// A button of a year that was kept.
  ///
  /// In fr, this message translates to:
  /// **'Relier un paiement'**
  String get zakatLink;

  /// A button of a year that was kept.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus relier ce paiement'**
  String get zakatUnlink;

  /// Above the entries to pick from.
  ///
  /// In fr, this message translates to:
  /// **'Quelle opération l’a payée ?'**
  String get zakatLinkPick;

  /// No entry can have paid it.
  ///
  /// In fr, this message translates to:
  /// **'Aucune dépense depuis le {day}.'**
  String zakatLinkNone(String day);

  /// A button. The year is worked out again then.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cette trace'**
  String get zakatRecordDelete;

  /// Said once a lunar year of zakat was told to be settled.
  ///
  /// In fr, this message translates to:
  /// **'L’année repart du {day}, sans trace de ce qui précède.'**
  String zakatSettledDone(String day);

  /// Title of the question asked when several lunar years wait and one that is not the oldest is told to be settled.
  ///
  /// In fr, this message translates to:
  /// **'Les années d’avant aussi ?'**
  String get zakatSettleAll;

  /// Body of that question.
  ///
  /// In fr, this message translates to:
  /// **'L’année repart du {day}. Les années complètes d’avant, qui attendent encore, ne seront plus affichées non plus.'**
  String zakatSettleAllBody(String day);

  /// Under a threshold of zakat typed for the country that is not the chosen one.
  ///
  /// In fr, this message translates to:
  /// **'{country} : ne s’applique pas'**
  String zakatThresholdUnused(String country);

  /// Title of the question asked when a threshold of the same country already starts on that day.
  ///
  /// In fr, this message translates to:
  /// **'Remplacer l’autre seuil ?'**
  String get zakatThresholdTaken;

  /// Body of that question.
  ///
  /// In fr, this message translates to:
  /// **'Pour ce pays, un seuil commence déjà le {day}. Celui-ci prend sa place.'**
  String zakatThresholdTakenBody(String day);

  /// The button that agrees to it.
  ///
  /// In fr, this message translates to:
  /// **'Remplacer'**
  String get zakatThresholdReplace;

  /// Said once the record of a lunar year of zakat is deleted.
  ///
  /// In fr, this message translates to:
  /// **'Trace supprimée.'**
  String get zakatRecordDeleted;

  /// Zakat: under a year that was found, when the day before its first one is not known.
  ///
  /// In fr, this message translates to:
  /// **'L’application ne sait pas si le seuil était déjà atteint avant le {day} : l’année a pu commencer plus tôt. Si vous savez quand, le jour se change plus bas, dans « Début de l’année ».'**
  String zakatMaybeEarlier(String day);

  /// What can be spent: an income is near, but the money is lowest at the end of the days that are looked at.
  ///
  /// In fr, this message translates to:
  /// **'Compté jusqu’au {day}, avec les revenus prévus d’ici là'**
  String safeWholeHorizon(String day);

  /// What can be spent: above the incomes in another currency that could not be added.
  ///
  /// In fr, this message translates to:
  /// **'Revenu dont le taux manque, non compté'**
  String get safeIncomeNoRate;

  /// Title of the card of the first page with the payments that are not like the others. The amounts to check have a card of their own, with another title.
  ///
  /// In fr, this message translates to:
  /// **'À regarder'**
  String get homeInsights;

  /// Under the switch.
  ///
  /// In fr, this message translates to:
  /// **'Comme l’électricité ou un salaire : indiquez un montant habituel.'**
  String get seriesVariableHelp;

  /// Under the title of the weekly review, once every question has its answer.
  ///
  /// In fr, this message translates to:
  /// **'Vos réponses peuvent encore changer cette semaine.'**
  String get reviewAnswered;

  /// On the button of the form of an account, while it has no name.
  ///
  /// In fr, this message translates to:
  /// **'Donnez un nom au compte'**
  String get gapAccountName;

  /// On the button of the form of something that counts for the zakat, while it has no name.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez ce que c’est'**
  String get zakatGapLabel;

  /// Over the user's own money that comes from an account that is not to be spent, and what is paid back.
  ///
  /// In fr, this message translates to:
  /// **'Argent attendu d’ailleurs, non compté'**
  String get safeMoves;

  /// What can be spent: the amount for one day was divided over more days than the figure above counts, until this one.
  ///
  /// In fr, this message translates to:
  /// **'Le montant par jour compte jusqu’au {day}'**
  String safeLasts(String day);

  /// Heading over the incomes that were added to what can be spent, at the least that each can be.
  ///
  /// In fr, this message translates to:
  /// **'Revenus prévus, au plus bas'**
  String get safeIncomeAdded;

  /// Heading over what comes and goes after the days of what can be spent, and that the amount for one day rests on.
  ///
  /// In fr, this message translates to:
  /// **'Compté aussi pour le montant par jour, jusqu’au {day}'**
  String safeThen(String day);

  /// The sum that is divided to give the amount for one day.
  ///
  /// In fr, this message translates to:
  /// **'À répartir sur {days} jours'**
  String safeThenLeft(int days);

  /// What was spent today, added back before dividing: today is one of the days.
  ///
  /// In fr, this message translates to:
  /// **'Dépensé aujourd’hui, part de ces jours'**
  String get safeTodayBack;

  /// Each amount at its worst, bills at their most and incomes at their least, does not suffice, though the usual amounts do.
  ///
  /// In fr, this message translates to:
  /// **'Il peut manquer {amount} d’ici au {day}'**
  String affordMayLack(String amount, String day);

  /// Said when a form is saved while the same transaction was changed somewhere else since the form was opened.
  ///
  /// In fr, this message translates to:
  /// **'Rien n’a été enregistré : cette opération a changé entre-temps. Fermez-la, puis rouvrez-la.'**
  String get entryMovedOn;

  /// Said when a form about a series, an account or something typed for zakat is saved while the same thing was changed somewhere else since the form was opened.
  ///
  /// In fr, this message translates to:
  /// **'Rien n’a été enregistré : ceci a changé entre-temps. Fermez l’écran, puis rouvrez-le.'**
  String get formMovedOn;

  /// Each amount at its worst, bills at their most and incomes at their least, takes some of the reserve, though the usual amounts do not.
  ///
  /// In fr, this message translates to:
  /// **'Il peut rester moins que votre réserve de {amount} d’ici au {day}'**
  String affordMayReserve(String amount, String day);

  /// Under the amount a day: today is one of its days, so what was spent today is part of what is divided.
  ///
  /// In fr, this message translates to:
  /// **'Calculé avec les {amount} dépensés aujourd’hui'**
  String safeDaySpent(String amount);

  /// Under the figure of what can be spent: what is planned is covered by a part of the reserve, and nothing is missing.
  ///
  /// In fr, this message translates to:
  /// **'Prend {amount} sur votre réserve de {reserve}'**
  String safeFromReserve(String amount, String reserve);

  /// Under the figure of what can be spent: all of the reserve is not enough.
  ///
  /// In fr, this message translates to:
  /// **'Il manque {amount}, même avec votre réserve de {reserve}'**
  String safeShortReserve(String amount, String reserve);

  /// Under the figure, when a payment is not counted for want of a rate. The next line says how many.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui est compté est couvert'**
  String get safeCoveredKnown;

  /// On the page of the days ahead, when a payment is not counted for want of a rate. The next line says how many.
  ///
  /// In fr, this message translates to:
  /// **'Assez pour ce qui est compté'**
  String get horizonClearKnown;

  /// Button: one for each currency that has no rate.
  ///
  /// In fr, this message translates to:
  /// **'Saisir un taux : {currency}'**
  String zakatRateOf(String currency);

  /// In the settings. No full stop: a short month ends with one.
  ///
  /// In fr, this message translates to:
  /// **'L’application apprend depuis le {day}'**
  String forgetSince(String day);

  /// The answers of the weekly review, for a screen reader: several on the page have the same words.
  ///
  /// In fr, this message translates to:
  /// **'{name} : {answer}'**
  String reviewAnswerOf(String name, String answer);

  /// On the first page, when no bill is due in the next days but some of before today were not paid.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Rien à payer ces jours-ci.} one{Rien d’autre ces jours-ci. Un paiement attend.} other{Rien d’autre ces jours-ci. {count} paiements attendent.}}'**
  String homeSoonLate(int count);

  /// The days ahead, when a payment has no rate: it is in none of the figures.
  ///
  /// In fr, this message translates to:
  /// **'Assez pour ce qui est compté si vos dépenses restent habituelles, pas si elles sont élevées'**
  String get horizonDearWeekKnown;

  /// A period that is over, when no limit was passed and a transaction has no rate.
  ///
  /// In fr, this message translates to:
  /// **'Limites tenues pour ce qui est compté'**
  String get budgetKeptKnown;

  /// A price that the user said is lower, and that was not charged.
  ///
  /// In fr, this message translates to:
  /// **'Pas confirmé : aucun paiement n’est encore arrivé à ce prix.'**
  String get savingsNotYetLower;

  /// Section of the settings: accounts, categories, payees, zakat.
  ///
  /// In fr, this message translates to:
  /// **'Votre argent'**
  String get settingsMoney;

  /// Section of the settings: rates and what conversions cost.
  ///
  /// In fr, this message translates to:
  /// **'Devises'**
  String get settingsCurrencies;

  /// Section of the settings: reminders, first day of the week, Hijri dates.
  ///
  /// In fr, this message translates to:
  /// **'Rappels et dates'**
  String get settingsDates;

  /// Section of the settings: the categories it proposes.
  ///
  /// In fr, this message translates to:
  /// **'Ce que l’application apprend'**
  String get settingsLearned;

  /// Section of the settings: hidden amounts, lock, what is contacted.
  ///
  /// In fr, this message translates to:
  /// **'Confidentialité'**
  String get settingsPrivacy;

  /// Section of the settings: backup and data health.
  ///
  /// In fr, this message translates to:
  /// **'Vos données'**
  String get settingsData;

  /// Setting: which day weeks are counted from.
  ///
  /// In fr, this message translates to:
  /// **'Premier jour de la semaine'**
  String get settingsWeekStart;

  /// The day that was chosen, and what does not follow it.
  ///
  /// In fr, this message translates to:
  /// **'{day}\nUn budget à la semaine garde le sien.'**
  String settingsWeekStartNote(String day);

  /// Insights, when there is enough to know what is usual and nothing is odd.
  ///
  /// In fr, this message translates to:
  /// **'Rien à signaler pour l’instant.'**
  String get insightsQuiet;

  /// Insights while the app is learning, after 'nothing to point out for now': what is missing, and how far it is.
  ///
  /// In fr, this message translates to:
  /// **'L’application apprend vos dépenses habituelles : {weeks, plural, one{{weeks} semaine} other{{weeks} semaines}} sur {weeksNeeded}, {purchases, plural, one{{purchases} achat} other{{purchases} achats}} sur {purchasesNeeded}.'**
  String insightsLearning(
    int weeks,
    int weeksNeeded,
    int purchases,
    int purchasesNeeded,
  );

  /// The same with several currencies: the one that is known best.
  ///
  /// In fr, this message translates to:
  /// **'L’application apprend vos dépenses habituelles en {currency} : {weeks, plural, one{{weeks} semaine} other{{weeks} semaines}} sur {weeksNeeded}, {purchases, plural, one{{purchases} achat} other{{purchases} achats}} sur {purchasesNeeded}.'**
  String insightsLearningIn(
    String currency,
    int weeks,
    int weeksNeeded,
    int purchases,
    int purchasesNeeded,
  );

  /// Above the calendar.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un jour'**
  String get calendarTitle;

  /// On the page of a bill that was written down after some of its payments.
  ///
  /// In fr, this message translates to:
  /// **'Des paiements à {payee} sont déjà dans vos dépenses habituelles : pendant quelques semaines, les jours à venir peuvent sembler plus serrés qu’ils ne le sont.'**
  String seriesTwice(String payee);

  /// Under the amount of a purchase. It is saved all the same.
  ///
  /// In fr, this message translates to:
  /// **'C’est plus que ce qu’il reste sur {account} dans l’application : {amount}.'**
  String limitAboveHeld(String account, String amount);

  /// Title of the sheet, and button on an entry
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un ticket'**
  String get receiptAdd;

  /// Way to add a receipt
  ///
  /// In fr, this message translates to:
  /// **'Photographier le ticket'**
  String get receiptTake;

  /// Under the way to photograph
  ///
  /// In fr, this message translates to:
  /// **'Le papier est retrouvé tout seul'**
  String get receiptTakeHint;

  /// In place of the hint
  ///
  /// In fr, this message translates to:
  /// **'L’appareil photo ne s’est pas ouvert. Choisissez une photo déjà faite.'**
  String get receiptNoCamera;

  /// Way to add a receipt
  ///
  /// In fr, this message translates to:
  /// **'Une photo déjà faite'**
  String get receiptPick;

  /// Under the way to choose a photo
  ///
  /// In fr, this message translates to:
  /// **'Ou la capture d’écran d’une application'**
  String get receiptPickHint;

  /// At the bottom of the sheet
  ///
  /// In fr, this message translates to:
  /// **'Tout est lu sur ce téléphone. Rien n’est envoyé.'**
  String get receiptPrivate;

  /// Title over the receipts that were photographed and not saved
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get receiptWaiting;

  /// A receipt that waits
  ///
  /// In fr, this message translates to:
  /// **'Ajouté : {day}'**
  String receiptOf(String day);

  /// Title of the page that shows where the paper is
  ///
  /// In fr, this message translates to:
  /// **'Le papier est là ?'**
  String get receiptOutline;

  /// Under the photo
  ///
  /// In fr, this message translates to:
  /// **'Déplacez un coin s’il est mal placé.'**
  String get receiptOutlineHint;

  /// Button: turns the photo by a quarter
  ///
  /// In fr, this message translates to:
  /// **'Tourner'**
  String get receiptTurn;

  /// Button
  ///
  /// In fr, this message translates to:
  /// **'Lire ce ticket'**
  String get receiptRead;

  /// Button
  ///
  /// In fr, this message translates to:
  /// **'Reprendre la photo'**
  String get receiptRetake;

  /// Button
  ///
  /// In fr, this message translates to:
  /// **'Recadrer le papier'**
  String get receiptRecut;

  /// Spoken name of a corner of the paper
  ///
  /// In fr, this message translates to:
  /// **'Coin en haut à gauche'**
  String get cornerTopLeft;

  /// Spoken name of a corner of the paper
  ///
  /// In fr, this message translates to:
  /// **'Coin en haut à droite'**
  String get cornerTopRight;

  /// Spoken name of a corner of the paper
  ///
  /// In fr, this message translates to:
  /// **'Coin en bas à droite'**
  String get cornerBottomRight;

  /// Spoken name of a corner of the paper
  ///
  /// In fr, this message translates to:
  /// **'Coin en bas à gauche'**
  String get cornerBottomLeft;

  /// Spoken action on a corner
  ///
  /// In fr, this message translates to:
  /// **'Vers le haut'**
  String get cornerUp;

  /// Spoken action on a corner
  ///
  /// In fr, this message translates to:
  /// **'Vers le bas'**
  String get cornerDown;

  /// Spoken action on a corner
  ///
  /// In fr, this message translates to:
  /// **'Vers la gauche'**
  String get cornerLeft;

  /// Spoken action on a corner
  ///
  /// In fr, this message translates to:
  /// **'Vers la droite'**
  String get cornerRight;

  /// Title of the pages of a receipt
  ///
  /// In fr, this message translates to:
  /// **'Votre ticket'**
  String get receiptTitle;

  /// While it is read
  ///
  /// In fr, this message translates to:
  /// **'Lecture du ticket…'**
  String get receiptReading;

  /// Failure
  ///
  /// In fr, this message translates to:
  /// **'Cette image n’a pas pu être ouverte.'**
  String get receiptNotOpened;

  /// Failure
  ///
  /// In fr, this message translates to:
  /// **'Le téléphone n’a pas donné la clé qui protège vos tickets. Réessayez.'**
  String get receiptLocked;

  /// Failure
  ///
  /// In fr, this message translates to:
  /// **'Le ticket n’a pas pu être gardé. Réessayez.'**
  String get receiptFailed;

  /// Button
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get receiptAgain;

  /// In the place of the photo of a saved receipt while amounts are hidden. A touch shows them and the photo.
  ///
  /// In fr, this message translates to:
  /// **'Photo cachée avec les montants'**
  String get receiptPhotoHidden;

  /// Title of the whole photo
  ///
  /// In fr, this message translates to:
  /// **'Photo du ticket'**
  String get receiptPhoto;

  /// Button on the photo
  ///
  /// In fr, this message translates to:
  /// **'Agrandir'**
  String get receiptEnlarge;

  /// Above the form
  ///
  /// In fr, this message translates to:
  /// **'Le ticket n’a pas pu être ouvert. Ce qui a été lu est là.'**
  String get receiptNoPhoto;

  /// Above the form
  ///
  /// In fr, this message translates to:
  /// **'Ce ticket n’a pas pu être lu. Écrivez le total.'**
  String get receiptUnread;

  /// Above the form
  ///
  /// In fr, this message translates to:
  /// **'Le total n’a pas été trouvé. Écrivez-le.'**
  String get receiptNoTotal;

  /// When the total may be wrong
  ///
  /// In fr, this message translates to:
  /// **'Comparez le total avec le ticket avant d’enregistrer.'**
  String get receiptCheckTotal;

  /// When the receipt adds the other way to pay to an entry
  ///
  /// In fr, this message translates to:
  /// **'Ce paiement est déjà dans vos opérations pour {amount}. Il devient l’achat entier.'**
  String receiptCompletes(String amount);

  /// Title of the question
  ///
  /// In fr, this message translates to:
  /// **'Déjà dans vos opérations ?'**
  String get receiptAlready;

  /// The question
  ///
  /// In fr, this message translates to:
  /// **'Ce ticket de {amount} ressemble à un paiement déjà noté. Touchez-le pour lui joindre le ticket.'**
  String receiptAlreadyAsk(String amount);

  /// Asked before a save
  ///
  /// In fr, this message translates to:
  /// **'{payee}, {amount}, le {day} : la même dépense serait comptée deux fois.'**
  String receiptAlreadySame(String payee, String amount, String day);

  /// Beside a payment that one of two cards made
  ///
  /// In fr, this message translates to:
  /// **'une partie du ticket'**
  String get receiptPart;

  /// Button
  ///
  /// In fr, this message translates to:
  /// **'C’est une autre dépense'**
  String get receiptOther;

  /// Once done
  ///
  /// In fr, this message translates to:
  /// **'Ticket joint à l’opération'**
  String get receiptAttached;

  /// Once done, when the totals differ
  ///
  /// In fr, this message translates to:
  /// **'Ticket joint. Il dit {printed}, l’opération {paid}.'**
  String receiptAttachedOther(String printed, String paid);

  /// Over the two ways to pay
  ///
  /// In fr, this message translates to:
  /// **'Ce ticket a été payé de deux façons. Quel compte pour chacune ?'**
  String get receiptTwoWays;

  /// A way to pay as it is printed
  ///
  /// In fr, this message translates to:
  /// **'« {label} » : {amount}'**
  String receiptWay(String label, String amount);

  /// Button of a way to pay
  ///
  /// In fr, this message translates to:
  /// **'Quel compte ?'**
  String get receiptWhichAccount;

  /// Under the two ways to pay
  ///
  /// In fr, this message translates to:
  /// **'Votre réponse est retenue pour les prochains tickets.'**
  String get receiptWaysKept;

  /// Button
  ///
  /// In fr, this message translates to:
  /// **'Tout sur un seul compte'**
  String get receiptOneWay;

  /// Button
  ///
  /// In fr, this message translates to:
  /// **'Répartir entre deux comptes'**
  String get receiptSplitWays;

  /// In place of the save button. Two cards can print the same label
  ///
  /// In fr, this message translates to:
  /// **'Quel compte pour « {label} » ({amount}) ?'**
  String receiptGapWay(String label, String amount);

  /// Title of the lines
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{1 ligne lue} other{{count} lignes lues}}'**
  String receiptLines(int count);

  /// Under the title of the lines
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Une autre n’a pas pu être lue.} other{{count} autres n’ont pas pu être lues.}}'**
  String receiptLinesUnread(int count);

  /// Under the title of the lines
  ///
  /// In fr, this message translates to:
  /// **'Cochez celles d’une autre catégorie.'**
  String get receiptLinesHint;

  /// Button
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Choisir la catégorie de cette ligne} other{Choisir la catégorie de ces {count} lignes}}'**
  String receiptMove(int count);

  /// Why the lines were not moved
  ///
  /// In fr, this message translates to:
  /// **'Une remise seule ne fait pas une dépense. Cochez aussi l’article remisé.'**
  String get receiptOnlyDiscount;

  /// Why the lines were not moved
  ///
  /// In fr, this message translates to:
  /// **'Ces lignes valent {sum}, plus que le total de {total}.'**
  String receiptTooMuch(String sum, String total);

  /// In place of the save button
  ///
  /// In fr, this message translates to:
  /// **'Catégorie des lignes cochées'**
  String get receiptGapLines;

  /// In place of the save button
  ///
  /// In fr, this message translates to:
  /// **'Lignes cochées au-dessus du total'**
  String get receiptGapTooMuch;

  /// Under the lines
  ///
  /// In fr, this message translates to:
  /// **'Dont TVA : {amount}.'**
  String receiptTax(String amount);

  /// Under the lines
  ///
  /// In fr, this message translates to:
  /// **'Timbre fiscal : {amount}.'**
  String receiptDuty(String amount);

  /// Switch
  ///
  /// In fr, this message translates to:
  /// **'Garder la photo'**
  String get receiptKeep;

  /// Under the switch, when on
  ///
  /// In fr, this message translates to:
  /// **'Chiffrée, sur ce téléphone.'**
  String get receiptKept;

  /// Under the switch, when off
  ///
  /// In fr, this message translates to:
  /// **'La photo sera supprimée une fois la dépense enregistrée.'**
  String get receiptNotKept;

  /// Button
  ///
  /// In fr, this message translates to:
  /// **'Jeter ce ticket'**
  String get receiptDiscard;

  /// Title of the question
  ///
  /// In fr, this message translates to:
  /// **'Jeter ce ticket ?'**
  String get receiptDiscardTitle;

  /// Body of the question
  ///
  /// In fr, this message translates to:
  /// **'Le ticket et ce qui a été lu seront supprimés.'**
  String get receiptDiscardBody;

  /// Beside an entry of the list that has a receipt
  ///
  /// In fr, this message translates to:
  /// **'avec ticket'**
  String get hasReceipt;

  /// Switch of the settings
  ///
  /// In fr, this message translates to:
  /// **'Garder les photos et les PDF des tickets'**
  String get settingsPhotos;

  /// Under the switch
  ///
  /// In fr, this message translates to:
  /// **'Chiffrés, sur ce téléphone. Sinon, chacun est supprimé une fois la dépense enregistrée.'**
  String get settingsPhotosNote;

  /// The receipt of an entry
  ///
  /// In fr, this message translates to:
  /// **'Ticket'**
  String get receiptOne;

  /// Under it
  ///
  /// In fr, this message translates to:
  /// **'Voir le ticket et ses lignes'**
  String get receiptSee;

  /// In place of the photo
  ///
  /// In fr, this message translates to:
  /// **'La photo ou le PDF n’a pas été gardé.'**
  String get receiptPhotoGone;

  /// In place of the lines
  ///
  /// In fr, this message translates to:
  /// **'Aucune ligne n’a été lue.'**
  String get receiptNoLines;

  /// Button
  ///
  /// In fr, this message translates to:
  /// **'Détacher ce ticket'**
  String get receiptDetach;

  /// Title of the question
  ///
  /// In fr, this message translates to:
  /// **'Détacher ce ticket ?'**
  String get receiptDetachTitle;

  /// Body of the question
  ///
  /// In fr, this message translates to:
  /// **'L’opération ne change pas. Le ticket attend de nouveau sous « Ajouter un ticket ».'**
  String get receiptDetachBody;

  /// In place of the photo, after a backup was restored on another phone
  ///
  /// In fr, this message translates to:
  /// **'La photo n’est pas sur ce téléphone.'**
  String get receiptPhotoAway;

  /// On the pages of the backup and of the export, once a photo is kept
  ///
  /// In fr, this message translates to:
  /// **'Les photos et les PDF des tickets ne sont pas dans le fichier : ils restent sur ce téléphone.'**
  String get photosStay;

  /// The state of the limit in one currency, when a category has limits in several. {pace} is 'Limit exceeded', or when it runs out
  ///
  /// In fr, this message translates to:
  /// **'En {currency} : {pace}'**
  String budgetIn(String currency, String pace);

  /// Under a rate that the user types, when it is more than half as high again, or lower by as much. {rate} is '1 € = 3.3353 DT'
  ///
  /// In fr, this message translates to:
  /// **'Loin du taux connu : {rate}. Vérifiez-le.'**
  String rateFar(String rate);

  /// On the form of a receipt
  ///
  /// In fr, this message translates to:
  /// **'La date n’a pas été trouvée. Vérifiez celle qui est proposée.'**
  String get receiptNoDay;

  /// Two cards paid one receipt, and both payments are there
  ///
  /// In fr, this message translates to:
  /// **'{payee}, {amount}, le {day} : est-ce l’autre partie de ce ticket ?'**
  String receiptBothAsk(String payee, String amount, String day);

  /// Answer to receiptBothAsk
  ///
  /// In fr, this message translates to:
  /// **'Oui, les deux'**
  String get receiptBothYes;

  /// Answer to receiptBothAsk
  ///
  /// In fr, this message translates to:
  /// **'Non'**
  String get receiptBothNo;

  /// After receiptBothYes
  ///
  /// In fr, this message translates to:
  /// **'Ticket joint. Les deux paiements restent tels quels.'**
  String get receiptAttachedBoth;

  /// Said once, when the app starts again after the phone closed it while the user was at the camera or at their pictures, and no photo came back. The user may have left without one.
  ///
  /// In fr, this message translates to:
  /// **'La photo d’un ticket n’est pas arrivée : le téléphone avait fermé l’application. Si vous en aviez pris ou choisi une, recommencez.'**
  String get receiptPhotoLost;

  /// When a picture that was picked has too many points for the memory of a phone
  ///
  /// In fr, this message translates to:
  /// **'Cette image est trop grande pour être lue. Photographiez le ticket avec l’application.'**
  String get receiptTooLarge;

  /// Button: notes for whom an expense is paid. It is optional.
  ///
  /// In fr, this message translates to:
  /// **'Pour qui ?'**
  String get forWhom;

  /// A name, or several with a comma between, that an expense was paid for.
  ///
  /// In fr, this message translates to:
  /// **'Pour {name}'**
  String forName(String name);

  /// Choice: takes the name off an expense.
  ///
  /// In fr, this message translates to:
  /// **'Personne en particulier'**
  String get forNobody;

  /// Label of the field: the name of someone an expense is paid for.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get personName;

  /// Button: takes the name that was typed.
  ///
  /// In fr, this message translates to:
  /// **'Choisir ce nom'**
  String get addPerson;

  /// Title of the page with what was noted for each name in a month. Also the line that opens it.
  ///
  /// In fr, this message translates to:
  /// **'Pour qui'**
  String get peopleTitle;

  /// The page before any name was used.
  ///
  /// In fr, this message translates to:
  /// **'Aucun nom pour l’instant. Dans une dépense, touchez « Pour qui ? » : un enfant, un ami, vous-même. Vous verrez ici ce que vous avez payé pour chacun.'**
  String get peopleEmpty;

  /// What was spent and noted for nobody.
  ///
  /// In fr, this message translates to:
  /// **'Sans nom'**
  String get withoutName;

  /// Button beside a name, read aloud.
  ///
  /// In fr, this message translates to:
  /// **'Modifier {name}'**
  String changePerson(String name);

  /// Button in the page of a name.
  ///
  /// In fr, this message translates to:
  /// **'Retirer ce nom'**
  String get removePerson;

  /// Title of the question.
  ///
  /// In fr, this message translates to:
  /// **'Retirer {name} ?'**
  String removePersonTitle(String name);

  /// Body of the question.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune opération ne porte ce nom.} =1{1 opération ne portera plus ce nom. Elle reste dans vos dépenses.} other{{count} opérations ne porteront plus ce nom. Elles restent dans vos dépenses.}}'**
  String removePersonBody(int count);

  /// Button that agrees to the question.
  ///
  /// In fr, this message translates to:
  /// **'Retirer'**
  String get removeAction;

  /// Body of the question, when the new name is already the one of another.
  ///
  /// In fr, this message translates to:
  /// **'Tout ce qui est noté pour {from} le sera pour {into}. C’est définitif.'**
  String personMergeBody(String from, String into);

  /// Above the expenses noted for someone, which show their whole amounts.
  ///
  /// In fr, this message translates to:
  /// **'Un achat réparti ne compte ici que pour sa part, sans ce qui a été remboursé.'**
  String get paidForPart;

  /// On the button that saves, when a part of a divided expense has no amount.
  ///
  /// In fr, this message translates to:
  /// **'Une part n’a pas de montant'**
  String get gapEmptyPart;

  /// On the form of a receipt whose shop was not read.
  ///
  /// In fr, this message translates to:
  /// **'Le magasin n’a pas été trouvé. Écrivez-le.'**
  String get receiptNoShop;

  /// Under a discount that is certainly of one article
  ///
  /// In fr, this message translates to:
  /// **'Suit l’article au-dessus.'**
  String get receiptDiscountOwn;

  /// Under a discount that may be of the whole receipt
  ///
  /// In fr, this message translates to:
  /// **'Reste dans la catégorie principale : son article n’est pas certain.'**
  String get receiptDiscountWhole;

  /// Third way to add a receipt: the files of the phone
  ///
  /// In fr, this message translates to:
  /// **'Un fichier PDF ou une image'**
  String get receiptFile;

  /// Under the way to the files of the phone
  ///
  /// In fr, this message translates to:
  /// **'Le ticket de l’application du magasin'**
  String get receiptFileHint;

  /// A PDF or another file that is no receipt
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n’a pas pu être ouvert. Essayez avec une photo ou une capture d’écran.'**
  String get receiptFileNotOpened;

  /// A file that is not read
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier est trop lourd : 10 Mo au plus pour un PDF, 40 Mo pour une image.'**
  String get receiptFileTooLarge;

  /// A PDF that cannot be opened without a password
  ///
  /// In fr, this message translates to:
  /// **'Ce PDF demande un mot de passe. Faites-en une capture d’écran, puis choisissez-la ici.'**
  String get receiptPdfLocked;

  /// In the place of a PDF or a file that was picked
  ///
  /// In fr, this message translates to:
  /// **'Choisir un autre ticket'**
  String get receiptAnother;

  /// Title of the page that shows it
  ///
  /// In fr, this message translates to:
  /// **'PDF du ticket'**
  String get receiptPdf;

  /// A switch, on the form of a receipt
  ///
  /// In fr, this message translates to:
  /// **'Garder le PDF'**
  String get receiptKeepPdf;

  /// Under the switch, when it is off
  ///
  /// In fr, this message translates to:
  /// **'Le PDF sera supprimé une fois la dépense enregistrée.'**
  String get receiptNotKeptPdf;

  /// A receipt that came back from a backup without its file
  ///
  /// In fr, this message translates to:
  /// **'Le PDF n’est pas sur ce téléphone.'**
  String get receiptPdfAway;

  /// Under the switch to keep a PDF, when it is on
  ///
  /// In fr, this message translates to:
  /// **'Chiffré, sur ce téléphone.'**
  String get receiptKeptPdf;

  /// The title of a page where the user picks the normal dates, the Hijri dates or both, and its line in the settings.
  ///
  /// In fr, this message translates to:
  /// **'Dates affichées'**
  String get hijriTitle;

  /// Which dates are shown: the normal ones and the Hijri ones.
  ///
  /// In fr, this message translates to:
  /// **'Les deux'**
  String get datesBoth;

  /// Which dates are shown: no Hijri date.
  ///
  /// In fr, this message translates to:
  /// **'Normales seulement'**
  String get datesUsual;

  /// Which dates are shown: above the days of a list, only the Hijri date.
  ///
  /// In fr, this message translates to:
  /// **'Hégiriennes seulement'**
  String get datesHijri;

  /// Under the choice of the Hijri dates alone.
  ///
  /// In fr, this message translates to:
  /// **'Au-dessus des jours d’une liste. Une facture à venir et le jour choisi pour une opération gardent la date normale, celle de votre banque.'**
  String get datesHijriNote;

  /// Today or yesterday, with the date of that day.
  ///
  /// In fr, this message translates to:
  /// **'{word}, {date}'**
  String wordAndDate(String word, String date);

  /// The day of the week before a Hijri date.
  ///
  /// In fr, this message translates to:
  /// **'{weekday} {date}'**
  String weekdayAndDate(String weekday, String date);

  /// In the page of a PDF that is kept
  ///
  /// In fr, this message translates to:
  /// **'Ce PDF ne peut pas être affiché.'**
  String get receiptPdfNotShown;

  /// The transactions one under the other
  ///
  /// In fr, this message translates to:
  /// **'Liste'**
  String get viewList;

  /// The transactions day by day
  ///
  /// In fr, this message translates to:
  /// **'Calendrier'**
  String get viewCalendar;

  /// What a filled day of the calendar is
  ///
  /// In fr, this message translates to:
  /// **'Jusqu’à aujourd’hui'**
  String get calendarPast;

  /// What a day with a dashed edge is
  ///
  /// In fr, this message translates to:
  /// **'À venir'**
  String get calendarComing;

  /// What a dot on a day of the calendar is: a transfer, another currency
  ///
  /// In fr, this message translates to:
  /// **'Autre chose ce jour-là'**
  String get calendarOther;

  /// Under the calendar. The currency is written in full
  ///
  /// In fr, this message translates to:
  /// **'Arrondi, en {currency}'**
  String calendarRounded(String currency);

  /// Under the last month of the calendar
  ///
  /// In fr, this message translates to:
  /// **'Jusqu’au {day}, ce qui est prévu est connu.'**
  String calendarUntil(String day);

  /// Button under a day of the calendar
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une dépense ce jour-là'**
  String get calendarAdd;

  /// In the place of the entries of a day
  ///
  /// In fr, this message translates to:
  /// **'Rien n’est noté ce jour-là'**
  String get calendarNoneThen;

  /// Over what is expected on a day. The day can be: today, December 22
  ///
  /// In fr, this message translates to:
  /// **'Prévu : {day}'**
  String calendarPlanned(String day);

  /// The bills that are planned in the month
  ///
  /// In fr, this message translates to:
  /// **'Encore à payer'**
  String get calendarToPay;

  /// The income that is planned in the month
  ///
  /// In fr, this message translates to:
  /// **'Encore attendu'**
  String get calendarToCome;

  /// What the user dated after today
  ///
  /// In fr, this message translates to:
  /// **'Sorties déjà notées pour plus tard'**
  String get calendarLaterOut;

  /// What the user dated after today
  ///
  /// In fr, this message translates to:
  /// **'Entrées déjà notées pour plus tard'**
  String get calendarLaterIn;

  /// Read aloud for a day of the calendar, after its date
  ///
  /// In fr, this message translates to:
  /// **'sorties {amount}'**
  String calendarSaidOut(String amount);

  /// Read aloud for a day of the calendar, after its date
  ///
  /// In fr, this message translates to:
  /// **'entrées {amount}'**
  String calendarSaidIn(String amount);

  /// Read aloud for a day of the calendar, after its date
  ///
  /// In fr, this message translates to:
  /// **'à payer {amount}'**
  String calendarSaidToPay(String amount);

  /// Read aloud for a day of the calendar, after its date
  ///
  /// In fr, this message translates to:
  /// **'attendu {amount}'**
  String calendarSaidToCome(String amount);

  /// Read aloud for a day that holds a transfer, or another currency
  ///
  /// In fr, this message translates to:
  /// **'et autre chose'**
  String get calendarSaidOther;

  /// Read aloud for a day of the calendar, after its date
  ///
  /// In fr, this message translates to:
  /// **'rien'**
  String get calendarSaidNothing;

  /// Under the calendar of a month: the figures in italics are what is planned that day, not what was paid.
  ///
  /// In fr, this message translates to:
  /// **'En italique : prévu'**
  String get calendarItalic;

  /// Under the figures of a month of the calendar
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Un montant prévu sans taux n’est pas compté} other{{count} montants prévus sans taux ne sont pas comptés}}'**
  String calendarWithoutRate(int count);

  /// Under a month to come of the calendar
  ///
  /// In fr, this message translates to:
  /// **'Rien de prévu en {month}'**
  String calendarNothingAhead(String month);

  /// Above the form of a new entry, when it was asked for on a day of the calendar
  ///
  /// In fr, this message translates to:
  /// **'Votre saisie est revenue ({day}).'**
  String draftBackOn(String day);

  /// A switch of the page of the dates. The date of today in Arabic is written under it
  ///
  /// In fr, this message translates to:
  /// **'Mois hégiriens en arabe'**
  String get hijriArabic;

  /// A month of the Hijri calendar in Arabic letters, the same in each language
  ///
  /// In fr, this message translates to:
  /// **'محرم'**
  String get hijriArabic1;

  /// A month of the Hijri calendar in Arabic letters, the same in each language
  ///
  /// In fr, this message translates to:
  /// **'صفر'**
  String get hijriArabic2;

  /// A month of the Hijri calendar in Arabic letters, the same in each language
  ///
  /// In fr, this message translates to:
  /// **'ربيع الأول'**
  String get hijriArabic3;

  /// A month of the Hijri calendar in Arabic letters, the same in each language
  ///
  /// In fr, this message translates to:
  /// **'ربيع الثاني'**
  String get hijriArabic4;

  /// A month of the Hijri calendar in Arabic letters, the same in each language
  ///
  /// In fr, this message translates to:
  /// **'جمادى الأولى'**
  String get hijriArabic5;

  /// A month of the Hijri calendar in Arabic letters, the same in each language
  ///
  /// In fr, this message translates to:
  /// **'جمادى الثانية'**
  String get hijriArabic6;

  /// A month of the Hijri calendar in Arabic letters, the same in each language
  ///
  /// In fr, this message translates to:
  /// **'رجب'**
  String get hijriArabic7;

  /// A month of the Hijri calendar in Arabic letters, the same in each language
  ///
  /// In fr, this message translates to:
  /// **'شعبان'**
  String get hijriArabic8;

  /// A month of the Hijri calendar in Arabic letters, the same in each language
  ///
  /// In fr, this message translates to:
  /// **'رمضان'**
  String get hijriArabic9;

  /// A month of the Hijri calendar in Arabic letters, the same in each language
  ///
  /// In fr, this message translates to:
  /// **'شوال'**
  String get hijriArabic10;

  /// A month of the Hijri calendar in Arabic letters, the same in each language
  ///
  /// In fr, this message translates to:
  /// **'ذو القعدة'**
  String get hijriArabic11;

  /// A month of the Hijri calendar in Arabic letters, the same in each language
  ///
  /// In fr, this message translates to:
  /// **'ذو الحجة'**
  String get hijriArabic12;

  /// Under a coming month of which only the first days are known, when nothing is planned on them.
  ///
  /// In fr, this message translates to:
  /// **'Rien de prévu jusqu’au {day}'**
  String calendarNothingUntil(String day);

  /// In the place of what is planned on a day that is too far ahead to be worked out.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore connu'**
  String get calendarNotKnown;

  /// What a screen reader says after the date of a day that is too far ahead to be worked out.
  ///
  /// In fr, this message translates to:
  /// **'pas encore connu'**
  String get calendarSaidUnknown;

  /// Under the switch that writes Hijri months in Arabic, when the user reads usual dates only.
  ///
  /// In fr, this message translates to:
  /// **'Seule la page de la zakat montre alors la date hégirienne.'**
  String get hijriOnlyZakat;

  /// Mark the user puts on a transaction to come back to it later, and title of the page with the marked ones
  ///
  /// In fr, this message translates to:
  /// **'À revoir'**
  String get toReview;

  /// Line above the transactions. A tap shows only them
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Une opération à revoir} other{{count} opérations à revoir}}'**
  String toReviewCount(int count);

  /// On the page of the marked transactions, once none is left
  ///
  /// In fr, this message translates to:
  /// **'Plus rien à revoir.'**
  String get toReviewNone;

  /// Switch in the form of an expense
  ///
  /// In fr, this message translates to:
  /// **'Payé par carte'**
  String get paidByCard;

  /// Button beside the account of an expense, and title of the sheet it opens
  ///
  /// In fr, this message translates to:
  /// **'Quelle carte ?'**
  String get whichCard;

  /// At the foot of the sheet, when such a card is listed
  ///
  /// In fr, this message translates to:
  /// **'L’application ne sait pas quels magasins acceptent une carte qui ne sert qu’à certains endroits.'**
  String get whichCardPlaces;

  /// Said of an account, in a list of short facts: no capital
  ///
  /// In fr, this message translates to:
  /// **'un paiement par carte à faire ce mois-ci'**
  String get cardToUse;

  /// Said of an account, in a list of short facts: no capital
  ///
  /// In fr, this message translates to:
  /// **'un paiement par carte ou un retrait à faire ce mois-ci'**
  String get cardToUseOr;

  /// One of the two sentences before this one, with what the month costs without it
  ///
  /// In fr, this message translates to:
  /// **'{what} (sinon {amount} de frais)'**
  String cardToUseCost(String what, String amount);

  /// Said of an account with a most per day, on the day of the purchase
  ///
  /// In fr, this message translates to:
  /// **'paie encore {amount} ce jour-là'**
  String paysThatDay(String amount);

  /// Said of an account on the day of the purchase
  ///
  /// In fr, this message translates to:
  /// **'ne fonctionne pas ce jour-là'**
  String get closedThatDay;

  /// Said of an account on the day of the purchase
  ///
  /// In fr, this message translates to:
  /// **'ne fonctionne pas ce jour-là, jour férié'**
  String get closedThatHoliday;

  /// Said of an account whose most per day is used up
  ///
  /// In fr, this message translates to:
  /// **'plus rien à dépenser ce jour-là'**
  String get spentThatDay;

  /// Said of an account that holds nothing
  ///
  /// In fr, this message translates to:
  /// **'plus rien dessus'**
  String get nothingOnIt;

  /// Said of an account with limits, when it never paid such a category
  ///
  /// In fr, this message translates to:
  /// **'pas utilisé pour ce genre d’achat depuis un an'**
  String get neverPaidSuch;

  /// Said of an account that works in some places only
  ///
  /// In fr, this message translates to:
  /// **'pas utilisé à cet endroit depuis un an'**
  String get neverPaidThere;

  /// Said of an account that holds or pays less than the purchase
  ///
  /// In fr, this message translates to:
  /// **'ne peut payer que {amount}'**
  String paysLess(String amount);

  /// Switch in the form of an account that is free only if its card is used
  ///
  /// In fr, this message translates to:
  /// **'Demande un paiement par carte chaque mois'**
  String get accountCardUse;

  /// Under that switch
  ///
  /// In fr, this message translates to:
  /// **'Un rappel le 20, puis cinq jours avant la fin du mois. Payez quelques jours avant la fin : la banque peut compter le paiement le jour où elle le reçoit.'**
  String get accountCardUseHelp;

  /// Second switch, once the first one is on
  ///
  /// In fr, this message translates to:
  /// **'Un retrait compte aussi'**
  String get accountCashCounts;

  /// Amount asked once the switch is on. It may stay unknown
  ///
  /// In fr, this message translates to:
  /// **'Ce que coûte un mois sans'**
  String get accountCardFee;

  /// Under that line while no amount was typed
  ///
  /// In fr, this message translates to:
  /// **'Non indiqué'**
  String get accountCardFeeUnknown;

  /// On the page of an account, once a payment did it
  ///
  /// In fr, this message translates to:
  /// **'Paiement par carte du mois fait : {name}, {day}'**
  String cardUsedBy(String name, String day);

  /// On the page of an account, once a withdrawal did it
  ///
  /// In fr, this message translates to:
  /// **'Retrait du mois fait le {day}'**
  String cardUsedCash(String day);

  /// On the page of an account, when the user said so without a transaction
  ///
  /// In fr, this message translates to:
  /// **'Fait ce mois-ci, vous l’avez dit'**
  String get cardUsedSaid;

  /// Button on the page of an account
  ///
  /// In fr, this message translates to:
  /// **'Déjà fait ce mois-ci'**
  String get cardUsedAlready;

  /// Button that takes back the one before
  ///
  /// In fr, this message translates to:
  /// **'Pas encore fait'**
  String get cardUsedNot;

  /// Title above the payments of the month of which the app does not know it
  ///
  /// In fr, this message translates to:
  /// **'Par carte ou non ?'**
  String get cardAsk;

  /// Answer about one payment
  ///
  /// In fr, this message translates to:
  /// **'Par carte'**
  String get cardYes;

  /// Answer about one payment
  ///
  /// In fr, this message translates to:
  /// **'Pas par carte'**
  String get cardNo;

  /// What a screen reader says of the button, which payment included
  ///
  /// In fr, this message translates to:
  /// **'Par carte : {name}, {amount}'**
  String cardYesOf(String name, String amount);

  /// What a screen reader says of the button, which payment included
  ///
  /// In fr, this message translates to:
  /// **'Pas par carte : {name}, {amount}'**
  String cardNoOf(String name, String amount);

  /// Message after the answer, with a button to undo it
  ///
  /// In fr, this message translates to:
  /// **'Noté : payé par carte'**
  String get cardSaidYes;

  /// Message after the answer, with a button to undo it
  ///
  /// In fr, this message translates to:
  /// **'Noté : pas par carte'**
  String get cardSaidNo;

  /// Message after the user said so, with a button to undo it
  ///
  /// In fr, this message translates to:
  /// **'Noté : fait ce mois-ci'**
  String get cardSaidDone;

  /// Reminder. Its title is the name of the account
  ///
  /// In fr, this message translates to:
  /// **'Aucun paiement par carte noté en {month}.'**
  String reminderCardNone(String month);

  /// Reminder. Its title is the name of the account
  ///
  /// In fr, this message translates to:
  /// **'Aucun paiement par carte ni retrait noté en {month}.'**
  String reminderCardNoneOr(String month);

  /// Second sentence of the reminder, when the app does not know it of some
  ///
  /// In fr, this message translates to:
  /// **'L’un des paiements du mois était-il par carte ?'**
  String get reminderCardUnsure;

  /// Last sentence of the reminder, when the user shows the amounts
  ///
  /// In fr, this message translates to:
  /// **'Sinon, {amount} de frais.'**
  String reminderCardCost(String amount);

  /// Switch of a kind of reminder
  ///
  /// In fr, this message translates to:
  /// **'Carte à utiliser chaque mois'**
  String get reminderKindCard;

  /// Under the switch: why it is asked
  ///
  /// In fr, this message translates to:
  /// **'{account} compte les paiements par carte du mois.'**
  String paidByCardWhy(String account);

  /// In the line of a marked transaction, among other short facts: no capital
  ///
  /// In fr, this message translates to:
  /// **'à revoir'**
  String get toReviewMark;

  /// Under that switch
  ///
  /// In fr, this message translates to:
  /// **'À partir du vingt du mois, puis quelques jours avant la fin, tant qu’aucun paiement n’est noté'**
  String get reminderKindCardNote;

  /// On the save button, under its word: what is written with the expense
  ///
  /// In fr, this message translates to:
  /// **'payé par carte'**
  String get saveByCard;

  /// On the save button, under its word: what is written with the expense
  ///
  /// In fr, this message translates to:
  /// **'pas payé par carte'**
  String get saveNotByCard;

  /// Choice in the form of an entry: money that is lent, borrowed or given back.
  ///
  /// In fr, this message translates to:
  /// **'Prêt'**
  String get kindLoan;

  /// Choice: the user gives the money of a loan.
  ///
  /// In fr, this message translates to:
  /// **'Je donne'**
  String get loanGive;

  /// Choice: the user receives the money of a loan.
  ///
  /// In fr, this message translates to:
  /// **'Je reçois'**
  String get loanReceive;

  /// Button: picks who the money of a loan is given to.
  ///
  /// In fr, this message translates to:
  /// **'À qui ?'**
  String get loanGiveAsk;

  /// Button: picks who the money of a loan comes from.
  ///
  /// In fr, this message translates to:
  /// **'De qui ?'**
  String get loanReceiveAsk;

  /// The person that the money of a loan is given to.
  ///
  /// In fr, this message translates to:
  /// **'À {name}'**
  String loanTo(String name);

  /// The person that the money of a loan comes from.
  ///
  /// In fr, this message translates to:
  /// **'De {name}'**
  String loanFrom(String name);

  /// On the button that saves, when a loan names nobody.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez une personne'**
  String get gapPerson;

  /// What is owed between the user and a person. side is them, you or none.
  ///
  /// In fr, this message translates to:
  /// **'{side, select, them{{name} vous doit {amount}} you{Vous devez {amount} à {name}} other{Rien n’est dû entre vous et {name}}}'**
  String loanOwed(String side, String name, String amount);

  /// In the form of a loan: what is owed without it. side is them, you or none.
  ///
  /// In fr, this message translates to:
  /// **'{side, select, them{Avant : {name} vous doit {amount}} you{Avant : vous devez {amount} à {name}} other{Avant : rien n’est dû entre vous et {name}}}'**
  String loanBefore(String side, String name, String amount);

  /// In the form of a loan: what is owed with it. side is them, you or none.
  ///
  /// In fr, this message translates to:
  /// **'{side, select, them{Après : {name} vous doit {amount}} you{Après : vous devez {amount} à {name}} other{Après : rien n’est dû entre vous et {name}}}'**
  String loanAfter(String side, String name, String amount);

  /// Said once a loan was deleted, after the words that say so. side is them, you or none.
  ///
  /// In fr, this message translates to:
  /// **'{side, select, them{{name} vous doit maintenant {amount}} you{Vous devez maintenant {amount} à {name}} other{Rien n’est dû maintenant entre vous et {name}}}'**
  String loanNow(String side, String name, String amount);

  /// In a list, what an entry with a person was: lent, came back, borrowed or given back.
  ///
  /// In fr, this message translates to:
  /// **'{way, select, lent{prêté} cameBack{vous a rendu} borrowed{emprunté} other{vous avez rendu}}'**
  String loanWay(String way);

  /// Message: an expense or an income was made a loan. A button undoes it.
  ///
  /// In fr, this message translates to:
  /// **'C’est un prêt'**
  String get loanMade;

  /// Message: a loan was made an expense or an income. A button undoes it.
  ///
  /// In fr, this message translates to:
  /// **'Ce n’est plus un prêt'**
  String get loanUnmade;

  /// Message: the ledger refused to make a loan of an entry.
  ///
  /// In fr, this message translates to:
  /// **'Cette opération ne peut pas devenir un prêt'**
  String get loanRefused;

  /// Why an entry cannot become a loan. why is what keeps it from being one.
  ///
  /// In fr, this message translates to:
  /// **'{why, select, repayment{Ce ne peut pas être un prêt : un remboursement est lié à cette opération.} bill{Ce ne peut pas être un prêt : cette opération paie une échéance.} covered{Ce ne peut pas être un prêt : un autre compte en a payé une part.} fee{Ce ne peut pas être un prêt : il y a des frais.} zakat{Ce ne peut pas être un prêt : cette opération a payé une zakat.} counted{Ce ne peut pas être un prêt : cela vient d’un comptage des espèces.} other{Ce ne peut pas être un prêt : c’est de l’argent dont la date est passée.}}'**
  String loanBar(String why);

  /// Title of the page of loans, and the line that opens it.
  ///
  /// In fr, this message translates to:
  /// **'Prêts et emprunts'**
  String get loansTitle;

  /// Button: writes money lent, borrowed or given back.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau prêt'**
  String get loanNew;

  /// The page of loans when there is none.
  ///
  /// In fr, this message translates to:
  /// **'Notez ici l’argent que vous prêtez ou empruntez, et ce qui revient'**
  String get loansEmpty;

  /// On the page of loans.
  ///
  /// In fr, this message translates to:
  /// **'Un prêt n’est ni une dépense ni un revenu. Il change seulement le solde de son compte.'**
  String get loansHelp;

  /// Sum of what people owe the user in one currency.
  ///
  /// In fr, this message translates to:
  /// **'On vous doit {amount}'**
  String loansOwedYou(String amount);

  /// Sum of what the user owes in one currency.
  ///
  /// In fr, this message translates to:
  /// **'Vous devez {amount}'**
  String loansYouOwe(String amount);

  /// No loan is open in this currency.
  ///
  /// In fr, this message translates to:
  /// **'Rien n’est dû'**
  String get loansNone;

  /// Folded title: the people who owe and are owed nothing.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 personne avec qui rien n’est dû} other{{count} personnes avec qui rien n’est dû}}'**
  String loansSettled(int count);

  /// Under a name, before an amount. side is them, you or none.
  ///
  /// In fr, this message translates to:
  /// **'{side, select, them{vous doit} you{vous lui devez} other{rien n’est dû}}'**
  String loanSide(String side);

  /// Under a name: all that was given to the person.
  ///
  /// In fr, this message translates to:
  /// **'donné {amount}'**
  String loanGivenSum(String amount);

  /// Under a name: all that came from the person.
  ///
  /// In fr, this message translates to:
  /// **'reçu {amount}'**
  String loanReceivedSum(String amount);

  /// Under a name: what was owed before the app.
  ///
  /// In fr, this message translates to:
  /// **'dû avant l’application : {amount}'**
  String loanBeforeSum(String amount);

  /// What will be owed after the loans and returns with a day to come. side is them, you or none.
  ///
  /// In fr, this message translates to:
  /// **'{side, select, them{Avec ce qui est prévu, {name} vous devra {amount}} you{Avec ce qui est prévu, vous devrez {amount} à {name}} other{Avec ce qui est prévu, rien ne sera dû entre vous et {name}}}'**
  String loanExpected(String side, String name, String amount);

  /// Button: nothing is owed any more with this person.
  ///
  /// In fr, this message translates to:
  /// **'Tout est réglé'**
  String get loanSettle;

  /// Question before what is owed is brought to zero.
  ///
  /// In fr, this message translates to:
  /// **'Tout est réglé avec {name} ?'**
  String loanSettleAsk(String name);

  /// Under the question before what is owed is brought to zero. side is them or you.
  ///
  /// In fr, this message translates to:
  /// **'{side, select, them{{name} ne vous devra plus {amount}. Aucun compte ne change : ce n’est ni une dépense ni un revenu.} other{Vous ne devrez plus {amount} à {name}. Aucun compte ne change : ce n’est ni une dépense ni un revenu.}}'**
  String loanSettleBody(String side, String name, String amount);

  /// Message: a debt was settled. A button undoes it.
  ///
  /// In fr, this message translates to:
  /// **'Rien n’est plus dû entre vous et {name}'**
  String loanSettledNow(String name);

  /// Why a debt cannot be settled now.
  ///
  /// In fr, this message translates to:
  /// **'Un mouvement est prévu le {day} : rien ne se règle avant.'**
  String loanComing(String day);

  /// Button: a loan was a gift.
  ///
  /// In fr, this message translates to:
  /// **'C’était un cadeau'**
  String get loanWasGift;

  /// Above the loans to tick.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui était un cadeau'**
  String get loanGiftAsk;

  /// Message: loans were made gifts. A button undoes it.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{C’est un cadeau maintenant} other{Ce sont des cadeaux maintenant}}'**
  String loanGiftDone(int count);

  /// Title of the list of gifts on the page of a person.
  ///
  /// In fr, this message translates to:
  /// **'Donné en cadeau'**
  String get loanGifts;

  /// Button and title: what was owed before the app was used.
  ///
  /// In fr, this message translates to:
  /// **'Dû avant l’application'**
  String get loanStart;

  /// On the form of what was owed before the app.
  ///
  /// In fr, this message translates to:
  /// **'Pour ce qui a été prêté ou emprunté avant que vous ne notiez vos comptes ici. Aucun compte ne change.'**
  String get loanStartHelp;

  /// Choice: the person owed the user.
  ///
  /// In fr, this message translates to:
  /// **'On me devait'**
  String get loanStartThem;

  /// Choice: the user owed the person.
  ///
  /// In fr, this message translates to:
  /// **'Je devais'**
  String get loanStartYou;

  /// Field: who owed, or was owed.
  ///
  /// In fr, this message translates to:
  /// **'Personne'**
  String get loanStartWho;

  /// Field: how much was owed.
  ///
  /// In fr, this message translates to:
  /// **'Montant'**
  String get loanStartAmount;

  /// Field: the day on which it was owed.
  ///
  /// In fr, this message translates to:
  /// **'Jour'**
  String get loanStartDay;

  /// Button beside the last line that is no entry. what is the name of the line.
  ///
  /// In fr, this message translates to:
  /// **'Annuler : {what}'**
  String loanTakeBack(String what);

  /// Message: the last line was taken back. A button undoes it.
  ///
  /// In fr, this message translates to:
  /// **'C’est annulé'**
  String get loanTakenBack;

  /// Title of the list of all that changed what a person owes.
  ///
  /// In fr, this message translates to:
  /// **'Détail'**
  String get loanTrail;

  /// One line of the trail of a person.
  ///
  /// In fr, this message translates to:
  /// **'{way, select, lent{Prêté} cameBack{Vous a rendu} borrowed{Emprunté} givenBack{Vous avez rendu} start{Dû avant l’application} other{Réglé}}'**
  String loanLine(String way);

  /// In the trail of a person: the one other line that this one cancels. isBack is true for the return.
  ///
  /// In fr, this message translates to:
  /// **'{isBack, select, true{solde celui du {day}} other{soldé le {day}}}'**
  String loanPair(String isBack, String day);

  /// The page of a person once all of it was deleted.
  ///
  /// In fr, this message translates to:
  /// **'Il n’y a plus rien ici'**
  String get loanGone;

  /// Under the sum of a search.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 prêt ou retour n’est pas compté dans la somme} other{{count} prêts ou retours ne sont pas comptés dans la somme}}'**
  String foundLoans(int count);

  /// In place of the button that removes a name.
  ///
  /// In fr, this message translates to:
  /// **'{name} est dans vos prêts et emprunts : ce nom ne peut pas être retiré. Vous pouvez le changer.'**
  String personInLoans(String name);

  /// On the page of the names.
  ///
  /// In fr, this message translates to:
  /// **'Ce que vous avez noté pour chacun. Qui doit de l’argent à qui est dans « Prêts et emprunts », sur la page des comptes.'**
  String get peopleHelp;

  /// On the button, when no loan is ticked as a gift.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez un prêt'**
  String get gapLoan;

  /// Message: what was owed before the app is saved. A button undoes it.
  ///
  /// In fr, this message translates to:
  /// **'C’est noté'**
  String get loanStartDone;

  /// Before loans are made gifts: how many are ticked, and the months whose spending changes.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Ce sera une dépense, à son jour. Ce mois change : {months}.} other{Ce seront des dépenses, chacune dans son mois : {months}.}}'**
  String loanGiftMonths(int count, String months);

  /// On the page of a person, when no loan can be a gift.
  ///
  /// In fr, this message translates to:
  /// **'Une partie de ce qui a été prêté n’est déjà plus due : ce n’est plus un cadeau entier. Ce qui reste peut être réglé.'**
  String get loanNoGift;

  /// When the loans that are ticked cannot all be gifts.
  ///
  /// In fr, this message translates to:
  /// **'Ils ne peuvent pas être tous des cadeaux. Décochez-en au moins un.'**
  String get loanGiftMany;

  /// Title of the page with trips, parties and moves, and of the filter by one of them
  ///
  /// In fr, this message translates to:
  /// **'Événements'**
  String get eventsTitle;

  /// Under the way to the page of the events
  ///
  /// In fr, this message translates to:
  /// **'Un voyage, une fête, un déménagement : ce que chacun coûte'**
  String get eventsOpenHelp;

  /// The page of the events when there is none
  ///
  /// In fr, this message translates to:
  /// **'Aucun événement'**
  String get eventsEmpty;

  /// What an event is for, when there is none
  ///
  /// In fr, this message translates to:
  /// **'Un événement réunit les dépenses d’un voyage, d’une fête ou d’un déménagement, et dit ce qu’il a coûté. Il est proposé pour les nouvelles dépenses de ses dates.'**
  String get eventsHelp;

  /// Title above the events that go on today
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get eventsNow;

  /// Title above the events that start later
  ///
  /// In fr, this message translates to:
  /// **'À venir'**
  String get eventsAhead;

  /// Title above the events that ended
  ///
  /// In fr, this message translates to:
  /// **'Terminés'**
  String get eventsOver;

  /// Button that opens the form of a new event, and its title
  ///
  /// In fr, this message translates to:
  /// **'Nouvel événement'**
  String get eventNew;

  /// Button that opens the form of an event, and its title
  ///
  /// In fr, this message translates to:
  /// **'Modifier l’événement'**
  String get eventChange;

  /// Button that deletes an event
  ///
  /// In fr, this message translates to:
  /// **'Supprimer l’événement'**
  String get eventDelete;

  /// Said after an event was deleted, with a way to undo it
  ///
  /// In fr, this message translates to:
  /// **'Événement supprimé. Ses dépenses restent.'**
  String get eventDeleted;

  /// Said after an event was written or changed, with a way to undo it
  ///
  /// In fr, this message translates to:
  /// **'Événement enregistré'**
  String get eventSaved;

  /// The page of an event that was deleted meanwhile
  ///
  /// In fr, this message translates to:
  /// **'Cet événement n’est plus là'**
  String get eventGone;

  /// A kind of event
  ///
  /// In fr, this message translates to:
  /// **'Voyage'**
  String get eventTrip;

  /// A kind of event: a wedding, a birthday
  ///
  /// In fr, this message translates to:
  /// **'Fête'**
  String get eventParty;

  /// A kind of event: moving house
  ///
  /// In fr, this message translates to:
  /// **'Déménagement'**
  String get eventMove;

  /// A kind of event: none of the others
  ///
  /// In fr, this message translates to:
  /// **'Autre'**
  String get eventOther;

  /// Label of the field with the name of an event
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get eventName;

  /// On the button that saves an event, while its name is missing
  ///
  /// In fr, this message translates to:
  /// **'Donnez un nom à l’événement'**
  String get gapEventName;

  /// The day an event starts
  ///
  /// In fr, this message translates to:
  /// **'Premier jour'**
  String get eventFirst;

  /// On the button that saves an event, while its first day is missing
  ///
  /// In fr, this message translates to:
  /// **'Choisissez le premier jour'**
  String get gapEventFirst;

  /// The day an event ends
  ///
  /// In fr, this message translates to:
  /// **'Dernier jour'**
  String get eventLast;

  /// On the button that saves an event, while its last day is missing
  ///
  /// In fr, this message translates to:
  /// **'Choisissez le dernier jour'**
  String get gapEventLast;

  /// The currency the cost of an event is told in
  ///
  /// In fr, this message translates to:
  /// **'Devise du total'**
  String get eventCurrency;

  /// What the user means to spend on an event
  ///
  /// In fr, this message translates to:
  /// **'Montant prévu'**
  String get eventPlanned;

  /// No planned amount
  ///
  /// In fr, this message translates to:
  /// **'Aucun'**
  String get eventPlannedNone;

  /// Under the planned amount of an event
  ///
  /// In fr, this message translates to:
  /// **'Il est facultatif. Il n’est pas mis de côté : ce que vous pouvez dépenser n’en tient pas compte.'**
  String get eventPlannedHelp;

  /// Switch in the form of an event
  ///
  /// In fr, this message translates to:
  /// **'Le proposer pour les dépenses de ses dates'**
  String get eventPropose;

  /// Under the switch that proposes an event for new expenses
  ///
  /// In fr, this message translates to:
  /// **'À couper pour une fête ou un déménagement où les courses de tous les jours continuent.'**
  String get eventProposeHelp;

  /// How far an event is
  ///
  /// In fr, this message translates to:
  /// **'Jour {day} sur {days}'**
  String eventDay(int day, int days);

  /// After what an event cost: what was planned
  ///
  /// In fr, this message translates to:
  /// **'sur {planned} prévus'**
  String eventOf(String planned);

  /// Above what an event cost so far
  ///
  /// In fr, this message translates to:
  /// **'Dépensé'**
  String get eventSpent;

  /// Above what an event cost so far, when a rate of it is a guess
  ///
  /// In fr, this message translates to:
  /// **'Dépensé, environ'**
  String get eventSpentAbout;

  /// An event cost more than what was planned
  ///
  /// In fr, this message translates to:
  /// **'{amount} de plus que prévu'**
  String eventAbove(String amount);

  /// What is left of the planned amount of an event, and for each of its days that are left, today included
  ///
  /// In fr, this message translates to:
  /// **'{days, plural, =1{Reste {left} pour le dernier jour} other{Reste {left}, soit {perDay} par jour pendant {days} jours}}'**
  String eventLeftPerDay(String left, String perDay, int days);

  /// Expenses of an event that are dated later than today
  ///
  /// In fr, this message translates to:
  /// **'À venir : {amount}'**
  String eventComing(String amount);

  /// Button that ticks every line of a list
  ///
  /// In fr, this message translates to:
  /// **'Tout cocher'**
  String get tickAll;

  /// Button that takes every tick of a list away
  ///
  /// In fr, this message translates to:
  /// **'Tout décocher'**
  String get untickAll;

  /// Title above what was paid in each currency during an event
  ///
  /// In fr, this message translates to:
  /// **'Payé en'**
  String get eventPaid;

  /// The rate that a part of the cost of an event rests on
  ///
  /// In fr, this message translates to:
  /// **'à {rate}'**
  String eventRate(String rate);

  /// The cost of an event rests on more than one rate
  ///
  /// In fr, this message translates to:
  /// **'à plusieurs taux'**
  String get eventRates;

  /// Title above the categories of what an event cost
  ///
  /// In fr, this message translates to:
  /// **'Où c’est parti'**
  String get eventWhere;

  /// Title above the expenses of an event; the list says how many
  ///
  /// In fr, this message translates to:
  /// **'Ses dépenses'**
  String get eventExpenses;

  /// The list of the expenses of an event when it has none
  ///
  /// In fr, this message translates to:
  /// **'Aucune dépense dans cet événement'**
  String get eventNoExpense;

  /// Switch on the page of an event
  ///
  /// In fr, this message translates to:
  /// **'Laisser hors des dépenses habituelles'**
  String get eventOutOfUsual;

  /// Under the switch that leaves an event out of what is usual
  ///
  /// In fr, this message translates to:
  /// **'Ses dépenses comptent à part, sans que leur marque change.'**
  String get eventOutOfUsualHelp;

  /// Button that opens a new event filled like this one, without dates
  ///
  /// In fr, this message translates to:
  /// **'Refaire un événement semblable'**
  String get eventAgain;

  /// On the page of an event: the expenses of its dates that could be added
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 dépense de ces dates n’est dans aucun événement} other{{count} dépenses de ces dates ne sont dans aucun événement}}'**
  String eventLeftOut(int count);

  /// Under the number of expenses that are in no event
  ///
  /// In fr, this message translates to:
  /// **'Choisir celles à ajouter'**
  String get eventLeftOutHelp;

  /// Title of the page where the expenses of the dates of an event are ticked
  ///
  /// In fr, this message translates to:
  /// **'Ajouter des dépenses'**
  String get eventGather;

  /// Above the expenses to tick
  ///
  /// In fr, this message translates to:
  /// **'Cochez ce qui fait partie de « {name} ».'**
  String eventGatherHelp(String name);

  /// What the box of an expense says to a screen reader
  ///
  /// In fr, this message translates to:
  /// **'Fait partie de l’événement'**
  String get eventIsOfIt;

  /// Button that puts the ticked expenses in an event
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Ajouter 1 dépense} other{Ajouter {count} dépenses}}'**
  String eventAdd(int count);

  /// On the button that adds expenses to an event, while none is ticked
  ///
  /// In fr, this message translates to:
  /// **'Cochez au moins une dépense'**
  String get gapEventExpense;

  /// Said after expenses were put in an event, with a way to undo it
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Rien n’a changé} =1{1 dépense ajoutée} other{{count} dépenses ajoutées}}'**
  String eventGathered(int count);

  /// The page where expenses are ticked, when there is none left
  ///
  /// In fr, this message translates to:
  /// **'Toutes les dépenses de ces dates sont déjà dans un événement'**
  String get eventNoneLeftOut;

  /// Button in the form of an expense that puts it in an event
  ///
  /// In fr, this message translates to:
  /// **'Événement'**
  String get eventIn;

  /// Under the event that is proposed for a new expense
  ///
  /// In fr, this message translates to:
  /// **'Proposé car la date est dans l’événement. Touchez la croix pour l’enlever.'**
  String get eventProposed;

  /// Name of a kind of thing the app points out
  ///
  /// In fr, this message translates to:
  /// **'Un séjour à réunir'**
  String get insightsStays;

  /// What that kind is about
  ///
  /// In fr, this message translates to:
  /// **'Des dépenses rapprochées dans une autre devise que la vôtre, qui pourraient former un événement.'**
  String get insightsStaysHelp;

  /// A stay in another currency that goes on
  ///
  /// In fr, this message translates to:
  /// **'Vous payez en {currency} depuis le {day} : {count} dépenses. Les réunir dans un événement ?'**
  String insightStay(String currency, String day, int count);

  /// A stay in another currency that ended
  ///
  /// In fr, this message translates to:
  /// **'Vous avez payé en {currency} du {first} au {last} : {count} dépenses. Les réunir dans un événement ?'**
  String insightStayOver(String currency, String first, String last, int count);

  /// Button that opens the form of an event for a stay
  ///
  /// In fr, this message translates to:
  /// **'Créer l’événement'**
  String get insightStayAction;

  /// On the save button, under its word: the event that is proposed for the expense, which may be out of sight
  ///
  /// In fr, this message translates to:
  /// **'dans « {name} »'**
  String saveInEvent(String name);

  /// Under an entry that came from another app, where it only brought the balance of an account back to the real one
  ///
  /// In fr, this message translates to:
  /// **'Corrige seulement le solde du compte : ni dépensé, ni gagné. Choisissez une catégorie si vous savez ce que c’était.'**
  String get correctionWhy;

  /// Under an entry that came from another app: the category and the text it had there
  ///
  /// In fr, this message translates to:
  /// **'Dans l’autre application : {what}'**
  String formerSaid(String what);

  /// A line of the month: what the corrections of balances that came from another app add up to, neither spent nor earned
  ///
  /// In fr, this message translates to:
  /// **'Non expliqué'**
  String get monthUnexplained;

  /// Under the sum of what a search found: how many only corrected the balance of an account, in another app
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 correction de solde n’est pas comptée dans la somme} other{{count} corrections de solde ne sont pas comptées dans la somme}}'**
  String foundCorrections(int count);

  /// The page that brings the history of another app.
  ///
  /// In fr, this message translates to:
  /// **'Venir d’une autre application'**
  String get movingTitle;

  /// Under the name of the page, in the settings.
  ///
  /// In fr, this message translates to:
  /// **'Votre historique de Money Manager'**
  String get movingNote;

  /// How to make the file.
  ///
  /// In fr, this message translates to:
  /// **'Dans Money Manager, ouvrez la sauvegarde dans les réglages et gardez le fichier sur ce téléphone. Son nom finit par .mmbak.'**
  String get movingHow;

  /// A button.
  ///
  /// In fr, this message translates to:
  /// **'Choisir le fichier'**
  String get movingPick;

  /// A button.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un autre fichier'**
  String get movingPickOther;

  /// The file is not kept, the answers are.
  ///
  /// In fr, this message translates to:
  /// **'Vos réponses de la dernière fois sont gardées : elles reviennent avec le fichier.'**
  String get movingKept;

  /// While the file is read.
  ///
  /// In fr, this message translates to:
  /// **'Lecture du fichier…'**
  String get movingReading;

  /// Nothing can be brought in an empty app.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez d’abord votre premier compte.'**
  String get movingNoOwner;

  /// The file was refused.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n’est pas une sauvegarde de Money Manager.'**
  String get movingOther;

  /// The file was refused.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier est trop grand pour être lu.'**
  String get movingTooLarge;

  /// The file was refused.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier est abîmé. Refaites la sauvegarde dans Money Manager.'**
  String get movingBroken;

  /// The file was refused.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier prend trop de temps à lire.'**
  String get movingTooSlow;

  /// The file was not read.
  ///
  /// In fr, this message translates to:
  /// **'Le téléphone n’a pas donné ce fichier.'**
  String get movingNotRead;

  /// What the file holds.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Une ligne} other{{count} lignes}}, du {first} au {last}'**
  String movingPeriod(int count, String first, String last);

  /// Above the parts of the file.
  ///
  /// In fr, this message translates to:
  /// **'Tout a déjà une réponse. Ouvrez ce que vous voulez changer.'**
  String get movingHubHelp;

  /// How many things of a part may be wrong.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Rien à regarder} one{Une à regarder} other{{count} à regarder}}'**
  String movingLooks(int count);

  /// How many proposals are ticked.
  ///
  /// In fr, this message translates to:
  /// **'{chosen} sur {count}'**
  String movingChosen(int chosen, int count);

  /// What an old account becomes.
  ///
  /// In fr, this message translates to:
  /// **'Votre compte « {name} »'**
  String movingAccountIs(String name);

  /// What an old account becomes.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau compte'**
  String get movingAccountNew;

  /// About the accounts.
  ///
  /// In fr, this message translates to:
  /// **'Un compte du même nom et de la même devise est le même. Ce que le fichier dit remplace ce que vous aviez mis dessus ici.'**
  String get movingAccountsHelp;

  /// The title of a list.
  ///
  /// In fr, this message translates to:
  /// **'À regarder d’abord'**
  String get movingLookFirst;

  /// A button that confirms every proposal to look at.
  ///
  /// In fr, this message translates to:
  /// **'Tout est juste'**
  String get movingAllSeen;

  /// What an old category becomes.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle catégorie : {name}'**
  String movingToNew(String name);

  /// What an old category becomes.
  ///
  /// In fr, this message translates to:
  /// **'Une de mes catégories'**
  String get movingToMine;

  /// What an old category becomes.
  ///
  /// In fr, this message translates to:
  /// **'Prêts et emprunts'**
  String get movingToLoans;

  /// What an old category becomes.
  ///
  /// In fr, this message translates to:
  /// **'Dépensé pour {name}'**
  String movingToSomeone(String name);

  /// What an old category becomes.
  ///
  /// In fr, this message translates to:
  /// **'Dépensé pour quelqu’un'**
  String get movingToSomebody;

  /// What an old category becomes.
  ///
  /// In fr, this message translates to:
  /// **'Correction d’un solde'**
  String get movingToCorrection;

  /// What one text becomes.
  ///
  /// In fr, this message translates to:
  /// **'Comme toute la catégorie'**
  String get movingLikeCategory;

  /// About the texts of an old category.
  ///
  /// In fr, this message translates to:
  /// **'Touchez un texte pour l’envoyer ailleurs.'**
  String get movingTextsHelp;

  /// Entries without a text.
  ///
  /// In fr, this message translates to:
  /// **'Sans texte'**
  String get movingNoText;

  /// The side of an old category.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses'**
  String get movingOut;

  /// The side of an old category.
  ///
  /// In fr, this message translates to:
  /// **'Revenus'**
  String get movingIn;

  /// About the people.
  ///
  /// In fr, this message translates to:
  /// **'Un prêt n’est ni une dépense ni un revenu. Chacun est réglé, sauf ceux que vous marquez encore dus.'**
  String get movingPeopleHelp;

  /// Two names that look alike.
  ///
  /// In fr, this message translates to:
  /// **'{one} et {other} : la même personne ?'**
  String movingAlike(String one, String other);

  /// A button: two names are one person.
  ///
  /// In fr, this message translates to:
  /// **'La même'**
  String get movingSame;

  /// A button: two names are two people.
  ///
  /// In fr, this message translates to:
  /// **'Deux personnes'**
  String get movingTwo;

  /// A loan names nobody.
  ///
  /// In fr, this message translates to:
  /// **'Avec qui ?'**
  String get movingWho;

  /// A loan that is not over.
  ///
  /// In fr, this message translates to:
  /// **'Encore dû'**
  String get movingStillOwed;

  /// A loan that is over.
  ///
  /// In fr, this message translates to:
  /// **'Réglé'**
  String get movingSettled;

  /// Two people were made one, and only one of them still owed something.
  ///
  /// In fr, this message translates to:
  /// **'Une partie est déjà réglée'**
  String get movingPartSettled;

  /// Under the answer 'still owed', when only a part is counted. A touch counts all of it.
  ///
  /// In fr, this message translates to:
  /// **'Une partie est réglée. Touchez ici pour la compter aussi.'**
  String get movingPartSettledMore;

  /// An action on a person.
  ///
  /// In fr, this message translates to:
  /// **'Changer le nom'**
  String get movingRename;

  /// Why somebody of the other app cannot be given another name: an import before this one brought them in
  ///
  /// In fr, this message translates to:
  /// **'Cette personne existe déjà ici. Changez son nom dans « Pour qui », et il changera ici aussi.'**
  String get movingPersonHere;

  /// Why several people of the other app cannot be made one
  ///
  /// In fr, this message translates to:
  /// **'Plusieurs de ces personnes existent déjà ici. Réunissez-les d’abord dans « Pour qui ».'**
  String get movingPeopleHere;

  /// Whoever was lent to without a name.
  ///
  /// In fr, this message translates to:
  /// **'Quelqu’un'**
  String get movingSomebody;

  /// An empty list.
  ///
  /// In fr, this message translates to:
  /// **'Aucun prêt dans ce fichier.'**
  String get movingNobody;

  /// The loans that were gifts.
  ///
  /// In fr, this message translates to:
  /// **'Cadeaux'**
  String get movingGifts;

  /// About the gifts.
  ///
  /// In fr, this message translates to:
  /// **'Cochez ce qui était un cadeau, et non un prêt. Un cadeau reçu est un revenu, un cadeau fait est une dépense.'**
  String get movingGiftsHelp;

  /// About the gifts in a clean start
  ///
  /// In fr, this message translates to:
  /// **'Ce qui est coché était un cadeau, et non un prêt : il ne compte pas dans ce qui est dû.'**
  String get movingGiftsHelpClean;

  /// About the gifts of an account that is not brought in
  ///
  /// In fr, this message translates to:
  /// **'Un cadeau sur un compte que vous ne reprenez pas n’est écrit nulle part : il ne compte pas dans ce qui est dû, c’est tout.'**
  String get movingGiftsLeft;

  /// The events of the file.
  ///
  /// In fr, this message translates to:
  /// **'Événements'**
  String get movingEvents;

  /// About the events.
  ///
  /// In fr, this message translates to:
  /// **'Cochez ce qui devient un événement : ses dépenses restent dans leurs catégories et sont comptées à part.'**
  String get movingEventsHelp;

  /// From one day to another.
  ///
  /// In fr, this message translates to:
  /// **'{first} – {last}'**
  String movingSpan(String first, String last);

  /// Entries that may be there twice.
  ///
  /// In fr, this message translates to:
  /// **'Doublons possibles'**
  String get movingDoubles;

  /// About the doubles.
  ///
  /// In fr, this message translates to:
  /// **'Cochez ce qui est là deux fois : le solde ne change pas, mais ce n’est plus compté comme dépensé ou reçu.'**
  String get movingDoublesHelp;

  /// Why an entry looks double.
  ///
  /// In fr, this message translates to:
  /// **'Deux fois la même ligne'**
  String get movingDoubleSame;

  /// Why an entry looks double.
  ///
  /// In fr, this message translates to:
  /// **'Aussi un virement entre vos comptes'**
  String get movingDoubleMoved;

  /// Repeating entries of the file.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui revient'**
  String get movingRepeats;

  /// About the repeating entries.
  ///
  /// In fr, this message translates to:
  /// **'Cochez ce qui continue. Le reste ne sera pas attendu.'**
  String get movingRepeatsHelp;

  /// Why a repeating entry is not ticked.
  ///
  /// In fr, this message translates to:
  /// **'Vous l’avez déjà ici'**
  String get movingRepeatHere;

  /// Why a repeating entry cannot come.
  ///
  /// In fr, this message translates to:
  /// **'Son rythme n’est pas connu : ajoutez-le vous-même après.'**
  String get movingRepeatPace;

  /// Why a repeating entry cannot come.
  ///
  /// In fr, this message translates to:
  /// **'Il n’a pas pu être lu : ajoutez-le vous-même après.'**
  String get movingRepeatOther;

  /// Since when the app learns from the file.
  ///
  /// In fr, this message translates to:
  /// **'Vos habitudes'**
  String get movingHabits;

  /// Since when the app learns from the file.
  ///
  /// In fr, this message translates to:
  /// **'Apprises depuis le {day}'**
  String movingHabitsSince(String day);

  /// The app learns from all of the file.
  ///
  /// In fr, this message translates to:
  /// **'Apprises de tout l’historique'**
  String get movingHabitsAll;

  /// About the day the habits begin.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui est plus ancien reste dans l’historique, mais ne dit rien de ce que vous dépensez d’habitude : avant un déménagement, par exemple.'**
  String get movingHabitsHelp;

  /// An action.
  ///
  /// In fr, this message translates to:
  /// **'Choisir le jour'**
  String get movingHabitsPick;

  /// The lines of the file that are not brought in.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui reste dehors'**
  String get movingLeftOut;

  /// No line is left out.
  ///
  /// In fr, this message translates to:
  /// **'Tout vient : rien ne reste dehors.'**
  String get movingLeftNone;

  /// Why a line stays out.
  ///
  /// In fr, this message translates to:
  /// **'Montant de zéro'**
  String get movingLeftZero;

  /// Why a line stays out.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore arrivé'**
  String get movingLeftToCome;

  /// Why a line stays out.
  ///
  /// In fr, this message translates to:
  /// **'Virement d’un compte vers lui-même'**
  String get movingLeftSame;

  /// Why a line stays out.
  ///
  /// In fr, this message translates to:
  /// **'Virement dont l’autre compte manque'**
  String get movingLeftSide;

  /// Why a line stays out.
  ///
  /// In fr, this message translates to:
  /// **'Ligne qui n’a pas pu être lue'**
  String get movingLeftUnread;

  /// Why a line stays out.
  ///
  /// In fr, this message translates to:
  /// **'Montant trop grand'**
  String get movingLeftLarge;

  /// A button that opens the last check.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier'**
  String get movingCheck;

  /// The title of the last check.
  ///
  /// In fr, this message translates to:
  /// **'Avant d’importer'**
  String get movingCheckTitle;

  /// The ledger changed since the check.
  ///
  /// In fr, this message translates to:
  /// **'Vos données ont changé entre-temps. Vérifiez encore, puis importez.'**
  String get movingCheckAgain;

  /// A balance that the user typed.
  ///
  /// In fr, this message translates to:
  /// **'Corrigé de {amount}'**
  String movingCounted(String amount);

  /// An account that the file does not have.
  ///
  /// In fr, this message translates to:
  /// **'Pas dans le fichier : revient à son solde de départ'**
  String get movingNotInFile;

  /// A button that forgets the typed balance.
  ///
  /// In fr, this message translates to:
  /// **'Comme dans le fichier'**
  String get movingAsFile;

  /// The title of the entries of this app.
  ///
  /// In fr, this message translates to:
  /// **'Ce que vous avez mis ici'**
  String get movingHere;

  /// The ledger has no entry.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération ici : rien ne sera enlevé.'**
  String get movingHereNone;

  /// What the import takes out.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Une opération d’ici sera enlevée : Money Manager a raison.} other{{count} opérations d’ici seront enlevées : Money Manager a raison.}}'**
  String movingHereGoes(int count);

  /// Entries of both apps.
  ///
  /// In fr, this message translates to:
  /// **'Aussi dans le fichier : tickets et noms passent sur la ligne du fichier.'**
  String get movingHereOnce;

  /// Entries of this app that may be several ones.
  ///
  /// In fr, this message translates to:
  /// **'Plusieurs lignes du fichier se ressemblent : rien ne passe dessus.'**
  String get movingHereSeveral;

  /// Entries of this app alone.
  ///
  /// In fr, this message translates to:
  /// **'Pas dans le fichier : ajoutez-les là-bas d’abord, ou remettez-les après.'**
  String get movingHereNever;

  /// What goes with an entry.
  ///
  /// In fr, this message translates to:
  /// **'Perd : {what}'**
  String movingLoses(String what);

  /// What goes with an entry.
  ///
  /// In fr, this message translates to:
  /// **'votre avis'**
  String get movingLossRating;

  /// What goes with an entry.
  ///
  /// In fr, this message translates to:
  /// **'son lien avec la zakat'**
  String get movingLossZakat;

  /// What goes with an entry.
  ///
  /// In fr, this message translates to:
  /// **'sa part payée par un autre compte'**
  String get movingLossCover;

  /// What goes with an entry.
  ///
  /// In fr, this message translates to:
  /// **'ses frais'**
  String get movingLossFee;

  /// What goes with an entry.
  ///
  /// In fr, this message translates to:
  /// **'son remboursement'**
  String get movingLossRepayment;

  /// What goes with an entry.
  ///
  /// In fr, this message translates to:
  /// **'son ticket'**
  String get movingLossReceipt;

  /// Why the import cannot start.
  ///
  /// In fr, this message translates to:
  /// **'Faites d’abord une sauvegarde'**
  String get movingBackupFirst;

  /// About the backup before the import.
  ///
  /// In fr, this message translates to:
  /// **'Gardez une sauvegarde de ce téléphone avant : c’est le retour en arrière le plus sûr.'**
  String get movingBackupWhy;

  /// A button.
  ///
  /// In fr, this message translates to:
  /// **'Importer'**
  String get movingDo;

  /// A question.
  ///
  /// In fr, this message translates to:
  /// **'Importer tout l’historique ?'**
  String get movingAsk;

  /// What a yes does.
  ///
  /// In fr, this message translates to:
  /// **'{rows, plural, =0{Aucune opération ne vient} one{Une opération vient} other{{rows} opérations viennent}} du fichier.'**
  String movingAskBody(int rows);

  /// While the entries are written.
  ///
  /// In fr, this message translates to:
  /// **'{done} opérations sur {all}'**
  String movingWorking(int done, int all);

  /// At the end of the import.
  ///
  /// In fr, this message translates to:
  /// **'Vérification des soldes…'**
  String get movingChecking;

  /// The import was refused.
  ///
  /// In fr, this message translates to:
  /// **'Un historique est déjà importé. Annulez-le avant d’en importer un autre.'**
  String get movingThere;

  /// The import failed.
  ///
  /// In fr, this message translates to:
  /// **'Rien n’a été importé. Réessayez.'**
  String get movingFailed;

  /// What came.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune opération importée} one{Une opération importée} other{{count} opérations importées}}'**
  String movingDone(int count);

  /// From which file, and when.
  ///
  /// In fr, this message translates to:
  /// **'{name}, importé le {day}'**
  String movingDoneFrom(String name, String day);

  /// The days of what came.
  ///
  /// In fr, this message translates to:
  /// **'Du {first} au {last}'**
  String movingDoneOf(String first, String last);

  /// What was made.
  ///
  /// In fr, this message translates to:
  /// **'{accounts, plural, =0{Aucun nouveau compte} one{Un nouveau compte} other{{accounts} nouveaux comptes}} et {categories, plural, =0{aucune nouvelle catégorie} one{une nouvelle catégorie} other{{categories} nouvelles catégories}}'**
  String movingDoneNew(int accounts, int categories);

  /// What did not come.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Rien n’est resté dehors} one{Une ligne est restée dehors} other{{count} lignes sont restées dehors}}'**
  String movingDoneOut(int count);

  /// What to do after the import.
  ///
  /// In fr, this message translates to:
  /// **'Pendant deux semaines, notez dans les deux applications et comparez les soldes. S’ils sont égaux, vous pouvez quitter l’autre.'**
  String get movingDoneHelp;

  /// The title of a list.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui a été enlevé d’ici'**
  String get movingTaken;

  /// About the entries taken out.
  ///
  /// In fr, this message translates to:
  /// **'Touchez une opération pour la remettre : le solde change avec elle.'**
  String get movingTakenHelp;

  /// A question.
  ///
  /// In fr, this message translates to:
  /// **'Remettre cette opération ?'**
  String get movingBack;

  /// What a yes does.
  ///
  /// In fr, this message translates to:
  /// **'Le solde de son compte changera d’autant : il ne sera plus celui de Money Manager.'**
  String get movingBackBody;

  /// A button.
  ///
  /// In fr, this message translates to:
  /// **'Remettre'**
  String get movingBackDo;

  /// It was done.
  ///
  /// In fr, this message translates to:
  /// **'Opération remise'**
  String get movingBackDone;

  /// A button.
  ///
  /// In fr, this message translates to:
  /// **'Annuler l’import'**
  String get movingUndo;

  /// A question.
  ///
  /// In fr, this message translates to:
  /// **'Annuler tout l’import ?'**
  String get movingUndoAsk;

  /// What a yes does.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui est venu du fichier part, avec ce que vous y avez changé depuis. Ce qui avait été enlevé revient. Ce que vous avez ajouté depuis reste.'**
  String get movingUndoBody;

  /// While it is undone.
  ///
  /// In fr, this message translates to:
  /// **'Annulation de l’import…'**
  String get movingUndoing;

  /// It was done.
  ///
  /// In fr, this message translates to:
  /// **'L’import est annulé'**
  String get movingUndone;

  /// The undo was refused.
  ///
  /// In fr, this message translates to:
  /// **'Un relevé importé après repose sur cet historique. Annulez d’abord ce relevé.'**
  String get movingHeld;

  /// The undo failed.
  ///
  /// In fr, this message translates to:
  /// **'Rien n’a été annulé. Réessayez.'**
  String get movingUndoFailed;

  /// A button that confirms one proposal.
  ///
  /// In fr, this message translates to:
  /// **'C’est juste'**
  String get movingRight;

  /// A button above a list of boxes.
  ///
  /// In fr, this message translates to:
  /// **'Tout cocher'**
  String get movingTickAll;

  /// A button above a list of boxes.
  ///
  /// In fr, this message translates to:
  /// **'Tout décocher'**
  String get movingTickNone;

  /// Entries that were typed twice.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Une opération était dans les deux applications} other{{count} opérations étaient dans les deux applications}}'**
  String movingDoneBoth(int count);

  /// A person with whom it is not over.
  ///
  /// In fr, this message translates to:
  /// **'vous doit {amount}'**
  String movingOwesYou(String amount);

  /// A person with whom it is not over.
  ///
  /// In fr, this message translates to:
  /// **'vous devez {amount}'**
  String movingYouOwe(String amount);

  /// An account that the former app hides.
  ///
  /// In fr, this message translates to:
  /// **'Fermé'**
  String get movingClosed;

  /// An empty list.
  ///
  /// In fr, this message translates to:
  /// **'Aucune catégorie dans ce fichier.'**
  String get movingNoCategories;

  /// An empty list.
  ///
  /// In fr, this message translates to:
  /// **'Aucun cadeau repéré.'**
  String get movingNoGifts;

  /// An empty list.
  ///
  /// In fr, this message translates to:
  /// **'Aucun événement repéré.'**
  String get movingNoEvents;

  /// An empty list.
  ///
  /// In fr, this message translates to:
  /// **'Aucun doublon repéré.'**
  String get movingNoDoubles;

  /// An empty list.
  ///
  /// In fr, this message translates to:
  /// **'Rien ne revient dans ce fichier.'**
  String get movingNoRepeats;

  /// The title of a sheet.
  ///
  /// In fr, this message translates to:
  /// **'Où va « {name} » ?'**
  String movingTarget(String name);

  /// The title of a sheet.
  ///
  /// In fr, this message translates to:
  /// **'Quel compte est « {name} » ?'**
  String movingWhichAccount(String name);

  /// The title of a list.
  ///
  /// In fr, this message translates to:
  /// **'Prêts sans nom'**
  String get movingUnnamedPeople;

  /// The title of a list.
  ///
  /// In fr, this message translates to:
  /// **'Personnes'**
  String get movingPeople;

  /// What an old category becomes. The name is one of the movingTo texts or of a category.
  ///
  /// In fr, this message translates to:
  /// **'Devient : {name}'**
  String movingBecomes(String name);

  /// It was done, and something the user did since went with it.
  ///
  /// In fr, this message translates to:
  /// **'L’import est annulé. Ce qui a été confirmé, compté ou réglé depuis est à refaire.'**
  String get movingUndoneLost;

  /// On the button that checks, when the file holds no entry that can come.
  ///
  /// In fr, this message translates to:
  /// **'Rien à importer dans ce fichier'**
  String get movingNothing;

  /// The choice to learn habits only from a day on.
  ///
  /// In fr, this message translates to:
  /// **'À partir d’un jour'**
  String get movingHabitsFrom;

  /// How many accounts the file holds, and how many of them are not in this app yet.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun compte} one{Un compte} other{{count} comptes}}, {fresh, plural, =0{aucun nouveau} one{un nouveau} other{{fresh} nouveaux}}'**
  String movingAccountsNew(int count, int fresh);

  /// How many categories the file uses.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune catégorie} one{Une catégorie} other{{count} catégories}}'**
  String movingCategories(int count);

  /// How many loans the file holds.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun prêt} one{Un prêt} other{{count} prêts}}'**
  String movingLoans(int count);

  /// How many rows of the file stay out.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune ligne} one{Une ligne} other{{count} lignes}}'**
  String movingLines(int count);

  /// Gives each name of the file its own person again, after the user said that they were one.
  ///
  /// In fr, this message translates to:
  /// **'Ce sont plusieurs personnes'**
  String get movingSeparate;

  /// Under a repeating entry of the other app that is a loan, and is not made.
  ///
  /// In fr, this message translates to:
  /// **'C’est un prêt : ajoutez-le vous-même après.'**
  String get movingRepeatLoan;

  /// Heading of the accounts before the import, each with what it will be worth.
  ///
  /// In fr, this message translates to:
  /// **'Le solde de chaque compte'**
  String get movingBalances;

  /// Under the heading of the accounts before the import.
  ///
  /// In fr, this message translates to:
  /// **'Comparez avec votre banque. Touchez un compte pour taper son vrai solde.'**
  String get movingBalancesHelp;

  /// Title of the form where the user types what an account of the other app is really worth.
  ///
  /// In fr, this message translates to:
  /// **'Le vrai solde de ce compte'**
  String get movingReal;

  /// Why the import stopped: one account would not have the balance that the file gives it.
  ///
  /// In fr, this message translates to:
  /// **'Rien n’a été importé. Le solde de {name} serait {found}, et le fichier dit {expected}.'**
  String movingUnbalanced(String name, String found, String expected);

  /// The page where each account is compared with the bank, and what opens it
  ///
  /// In fr, this message translates to:
  /// **'Vérifier les comptes'**
  String get checksTitle;

  /// At the top of the page of the accounts to check
  ///
  /// In fr, this message translates to:
  /// **'Comparez ce que dit l’application avec votre banque ou votre porte-monnaie.'**
  String get checksHelp;

  /// At the top of the same page once nothing is left
  ///
  /// In fr, this message translates to:
  /// **'Tous vos comptes sont vérifiés ce mois-ci.'**
  String get checksAllDone;

  /// How many accounts are left to check this month
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} compte à vérifier} other{{count} comptes à vérifier}}'**
  String checksToDo(int count);

  /// Above the accounts that were checked this month
  ///
  /// In fr, this message translates to:
  /// **'Vérifiés'**
  String get checksDone;

  /// Above the accounts where nothing moved
  ///
  /// In fr, this message translates to:
  /// **'Rien à vérifier'**
  String get checksStill;

  /// After the names of some accounts: how many more there are
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{et {count} autre} other{et {count} autres}}'**
  String checksOthers(int count);

  /// When an account was last compared with the bank or counted
  ///
  /// In fr, this message translates to:
  /// **'Vérifié le {day}'**
  String checkedOn(String day);

  /// An account that was never compared with the bank
  ///
  /// In fr, this message translates to:
  /// **'Jamais vérifié'**
  String get checkedNever;

  /// The switch of the card of the first page that lists the accounts to check
  ///
  /// In fr, this message translates to:
  /// **'Sur l’accueil'**
  String get checksCardSwitch;

  /// Under the switch of that card
  ///
  /// In fr, this message translates to:
  /// **'Chaque mois à partir du {day}, tant qu’un compte est à vérifier'**
  String checksCardNote(int day);

  /// Puts the check of the accounts off until next month
  ///
  /// In fr, this message translates to:
  /// **'Pas ce mois-ci'**
  String get checksPutOff;

  /// Said once the check of the month was put off, and on its page
  ///
  /// In fr, this message translates to:
  /// **'C’est mis de côté jusqu’au mois prochain.'**
  String get checksIsPutOff;

  /// Takes back that the check of the month was put off
  ///
  /// In fr, this message translates to:
  /// **'Reprendre ce mois-ci'**
  String get checksResume;

  /// The question about one account, in a sheet
  ///
  /// In fr, this message translates to:
  /// **'L’application dit {amount}. Et votre banque ?'**
  String checkAsk(String amount);

  /// The same for cash
  ///
  /// In fr, this message translates to:
  /// **'L’application dit {amount}. Et votre porte-monnaie ?'**
  String checkAskCash(String amount);

  /// What saying that the bank has the same amount does
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Une opération sera confirmée.} other{{count} opérations seront confirmées.}}'**
  String checkConfirms(int count);

  /// The bank, or the wallet, has the amount that the app says
  ///
  /// In fr, this message translates to:
  /// **'C’est pareil'**
  String get checkSame;

  /// The bank, or the wallet, has another amount
  ///
  /// In fr, this message translates to:
  /// **'Autre montant'**
  String get checkOther;

  /// Said once an account was checked
  ///
  /// In fr, this message translates to:
  /// **'{account} est vérifié'**
  String checkDone(String account);

  /// Opens the page of the account
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir le compte'**
  String get checkOpenAccount;

  /// Why it cannot be said that the wallet has the same amount
  ///
  /// In fr, this message translates to:
  /// **'Un porte-monnaie ne peut pas être sous zéro : une opération manque ou est en trop.'**
  String get checkBelowZero;

  /// A button on the page of a statement, when a difference stays
  ///
  /// In fr, this message translates to:
  /// **'Noter l’écart comme « non expliqué »'**
  String get unexplainedNote;

  /// The title of the question that comes before
  ///
  /// In fr, this message translates to:
  /// **'Noter cet écart ?'**
  String get unexplainedAsk;

  /// The answer that writes it
  ///
  /// In fr, this message translates to:
  /// **'Noter'**
  String get unexplainedYes;

  /// Said once it is written
  ///
  /// In fr, this message translates to:
  /// **'L’écart est noté.'**
  String get unexplainedDone;

  /// Why the button is not there
  ///
  /// In fr, this message translates to:
  /// **'Cet écart pourra être noté une fois donnés les montants à vérifier : ils peuvent l’expliquer.'**
  String get unexplainedAsked;

  /// Why the button is not there
  ///
  /// In fr, this message translates to:
  /// **'Cet écart pourra être noté une fois connu le taux des opérations qui n’en ont pas encore : elles peuvent l’expliquer.'**
  String get unexplainedWaits;

  /// Why the button is not there
  ///
  /// In fr, this message translates to:
  /// **'Cet écart pourra être noté une fois corrigés ou décochés les montants estimés : ils peuvent l’expliquer.'**
  String get unexplainedEstimated;

  /// Asked when a new transaction can be what nobody could explain on a statement
  ///
  /// In fr, this message translates to:
  /// **'{account} : l’écart non expliqué du {day} était-il cette opération ?'**
  String statementHeldAsk(String account, String day);

  /// What a yes does
  ///
  /// In fr, this message translates to:
  /// **'Cet écart de {gap} deviendra {left}, et le relevé confirmera l’opération.'**
  String statementHeldBody(String gap, String left);

  /// The answer
  ///
  /// In fr, this message translates to:
  /// **'Oui, c’était elle'**
  String get statementHeldYes;

  /// The name of a reminder, in its list of switches
  ///
  /// In fr, this message translates to:
  /// **'Comptes à vérifier'**
  String get reminderKindAccounts;

  /// Under that switch
  ///
  /// In fr, this message translates to:
  /// **'Une fois par mois, à partir du {day}. Le rappel ne dit ni nom ni montant.'**
  String reminderKindAccountsNote(int day);

  /// The title of the reminder
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez vos comptes'**
  String get reminderAccounts;

  /// The text of the reminder
  ///
  /// In fr, this message translates to:
  /// **'L’application dit-elle la même chose que votre banque ?'**
  String get reminderAccountsBody;

  /// On the page of a bill: what it cost through time
  ///
  /// In fr, this message translates to:
  /// **'Prix payés'**
  String get pricesTitle;

  /// The same on the page of an income
  ///
  /// In fr, this message translates to:
  /// **'Montants reçus'**
  String get pricesReceived;

  /// Since when a price is paid
  ///
  /// In fr, this message translates to:
  /// **'Depuis le {day}'**
  String priceSince(String day);

  /// How a price differs from the one before
  ///
  /// In fr, this message translates to:
  /// **'{amount} de plus ({share})'**
  String priceMore(String amount, String share);

  /// How a price differs from the one before
  ///
  /// In fr, this message translates to:
  /// **'{amount} de moins ({share})'**
  String priceLess(String amount, String share);

  /// A single payment at another price
  ///
  /// In fr, this message translates to:
  /// **'Une seule fois, le {day}'**
  String priceOnce(String day);

  /// A price that was paid before the user followed the bill
  ///
  /// In fr, this message translates to:
  /// **'avant le suivi'**
  String get priceFound;

  /// How far an amount that varies went
  ///
  /// In fr, this message translates to:
  /// **'Entre {least} et {most} sur les {count} dernières fois, {average} en moyenne'**
  String priceRange(String least, String most, int count, String average);

  /// What a bill cost in a year and in the one before
  ///
  /// In fr, this message translates to:
  /// **'{last} sur douze mois jusqu’en {month}, {before} les douze mois d’avant'**
  String priceYears(String last, String month, String before);

  /// Which of the payments were found by the app
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Un paiement d’avant le suivi a été retrouvé : même compte, même catégorie, montant proche.} other{{count} paiements d’avant le suivi ont été retrouvés : même compte, même catégorie, montants proches.}}'**
  String pricesFound(int count);

  /// The same for a prepaid card or an electronic wallet
  ///
  /// In fr, this message translates to:
  /// **'L’application dit {amount}. Et le vrai solde ?'**
  String checkAskOther(String amount);

  /// What it does. The verdict is a whole sentence: the statement has 12,00 € less than the app
  ///
  /// In fr, this message translates to:
  /// **'{verdict} Une opération « non expliqué » du {day} sera ajoutée. Elle ne compte ni comme dépense ni comme revenu, et le relevé sera confirmé.'**
  String unexplainedBody(String verdict, String day);

  /// At the top of the same page when nothing was and nothing is to check
  ///
  /// In fr, this message translates to:
  /// **'Rien n’est à vérifier ce mois-ci.'**
  String get checksNothing;

  /// Beside an account in the list of the accounts to check: a salary or a bill waits for its real amount
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} montant attend votre réponse} other{{count} montants attendent votre réponse}}'**
  String checksAsked(int count);

  /// Why it cannot be said that the bank has the same amount: a salary or a bill waits for its real amount
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Un montant de ce compte attend d’abord votre réponse.} other{{count} montants de ce compte attendent d’abord votre réponse.}}'**
  String checkAmountsFirst(int count);

  /// Why an account cannot be checked: its first day was typed while the clock of the phone was ahead
  ///
  /// In fr, this message translates to:
  /// **'Ce compte ne commence que le {day}. Ce jour se change sur sa page.'**
  String checkLaterStart(String day);

  /// Why it cannot be said that the bank has the same amount: the amounts are hidden
  ///
  /// In fr, this message translates to:
  /// **'Affichez les montants pour répondre que c’est pareil.'**
  String get checkShowFirst;

  /// In a list of details about a cash account: an entry that was there when the cash was counted was changed since
  ///
  /// In fr, this message translates to:
  /// **'ne correspond plus au comptage du {day}'**
  String accountCountedNoMore(String day);

  /// Under a printed line of several articles: how many, and the price of one
  ///
  /// In fr, this message translates to:
  /// **'{count} × {price}'**
  String receiptByPiece(String count, String price);

  /// Under a printed line that was weighed
  ///
  /// In fr, this message translates to:
  /// **'{weight} kg × {price}/kg'**
  String receiptByKilo(String weight, String price);

  /// Under a printed line of a liquid, such as fuel
  ///
  /// In fr, this message translates to:
  /// **'{volume} L × {price}/L'**
  String receiptByLitre(String volume, String price);

  /// Name of the pencil beside a printed line
  ///
  /// In fr, this message translates to:
  /// **'Corriger {name}'**
  String receiptFix(String name);

  /// Title of the page that puts a printed line right
  ///
  /// In fr, this message translates to:
  /// **'Corriger cette ligne'**
  String get receiptFixTitle;

  /// What was read of a printed line, above its correction
  ///
  /// In fr, this message translates to:
  /// **'Lu sur le ticket : « {printed} », {amount}'**
  String receiptFixPrinted(String printed, String amount);

  /// The name of something bought, on the page that puts a printed line right
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get receiptFixName;

  /// Under the name of a printed line that is being corrected
  ///
  /// In fr, this message translates to:
  /// **'Le nom est retenu pour les prochains tickets de ce magasin.'**
  String get receiptFixKept;

  /// What a printed line cost, on the page that puts it right
  ///
  /// In fr, this message translates to:
  /// **'Prix'**
  String get receiptFixPrice;

  /// What a printed discount took off, on the page that puts it right
  ///
  /// In fr, this message translates to:
  /// **'Montant de la remise'**
  String get receiptFixDiscount;

  /// Why the price of a printed line of a saved entry cannot be corrected here
  ///
  /// In fr, this message translates to:
  /// **'Cette ligne a sa propre catégorie : son prix se change dans l’opération.'**
  String get receiptFixInEntry;

  /// Under the price of a printed line of a saved entry, on the page that puts it right
  ///
  /// In fr, this message translates to:
  /// **'Le total de l’opération ne change pas.'**
  String get receiptFixTotalStays;

  /// Button: takes back what the user corrected of a printed line
  ///
  /// In fr, this message translates to:
  /// **'Remettre comme sur le ticket'**
  String get receiptFixAsRead;

  /// On the button that saves a corrected line, while its name is missing
  ///
  /// In fr, this message translates to:
  /// **'Donnez un nom à cette ligne'**
  String get receiptFixGapName;

  /// On the button that saves a corrected line, while its amount is zero
  ///
  /// In fr, this message translates to:
  /// **'Donnez un montant à cette ligne'**
  String get receiptFixGapPrice;

  /// On the button that saves a corrected line, when a discount would be worth more than what it was given on
  ///
  /// In fr, this message translates to:
  /// **'Remise plus grande que l’article'**
  String get receiptFixGapDiscount;

  /// Above the printed lines of a receipt that is saved
  ///
  /// In fr, this message translates to:
  /// **'Touchez une ligne pour corriger son nom ou son prix.'**
  String get receiptFixHint;

  /// Above the printed lines, after the currency of the receipt changed
  ///
  /// In fr, this message translates to:
  /// **'Les prix que vous aviez corrigés sont de nouveau ceux du ticket : il est lu dans une autre devise.'**
  String get receiptPricesLost;

  /// Button on a receipt: opens what would be shared with whoever helps when it was misread
  ///
  /// In fr, this message translates to:
  /// **'Partager pour vérifier'**
  String get receiptShare;

  /// Title of the page that shows what would be shared
  ///
  /// In fr, this message translates to:
  /// **'Partager ce ticket'**
  String get receiptShareTitle;

  /// Top of the page that shows what would be shared
  ///
  /// In fr, this message translates to:
  /// **'Pour faire vérifier une erreur de lecture : un seul fichier, avec la photo et le texte lu. L’application n’envoie rien : vous choisissez à qui le donner.'**
  String get receiptShareWhy;

  /// Warning on the page that shows what would be shared
  ///
  /// In fr, this message translates to:
  /// **'Regardez avant de partager : un ticket peut porter un nom, une adresse ou la fin d’un numéro de carte.'**
  String get receiptShareLook;

  /// Part of the page that shows what would be shared
  ///
  /// In fr, this message translates to:
  /// **'La photo'**
  String get receiptSharePhoto;

  /// Under the photo that would be shared
  ///
  /// In fr, this message translates to:
  /// **'C’est la copie gardée, parfois plus petite que celle qui a été lue.'**
  String get receiptShareSmaller;

  /// Part of the page that shows what would be shared
  ///
  /// In fr, this message translates to:
  /// **'Le texte lu'**
  String get receiptShareText;

  /// In the place of the text that would be shared, while amounts are hidden
  ///
  /// In fr, this message translates to:
  /// **'Masqué avec les montants. Il sera dans le fichier.'**
  String get receiptShareHidden;

  /// Button: opens the sheet of the phone that gives a file to another app
  ///
  /// In fr, this message translates to:
  /// **'Choisir à qui l’envoyer'**
  String get receiptShareSend;

  /// The sheet of the phone did not open
  ///
  /// In fr, this message translates to:
  /// **'Le fichier n’a pas pu être partagé. Réessayez.'**
  String get receiptShareFailed;

  /// What the import of another app brings in
  ///
  /// In fr, this message translates to:
  /// **'Votre historique de Money Manager vient ici, ou seulement les soldes et les prêts d’aujourd’hui : vous choisissez une fois le fichier lu. Vous vérifiez avant, et tout s’annule après.'**
  String get movingWhat;

  /// Title above the two ways in of the import
  ///
  /// In fr, this message translates to:
  /// **'Comment commencer ici ?'**
  String get movingDoorAsk;

  /// One of the two ways in: only the balances of today
  ///
  /// In fr, this message translates to:
  /// **'Nouveau départ'**
  String get movingClean;

  /// What a clean start gives
  ///
  /// In fr, this message translates to:
  /// **'Chaque compte commence avec son solde d’aujourd’hui, en une seule somme. Les prêts encore dus viennent aussi.'**
  String get movingCleanHas;

  /// What a clean start does not give
  ///
  /// In fr, this message translates to:
  /// **'Aucune ancienne opération ne vient : les mois passés restent vides. Ce que vous avez mis ici reste.'**
  String get movingCleanLacks;

  /// One of the two ways in: every old entry
  ///
  /// In fr, this message translates to:
  /// **'Mon historique'**
  String get movingWhole;

  /// What the whole history gives
  ///
  /// In fr, this message translates to:
  /// **'Toutes vos opérations viennent, une fois les comptes, les noms et les catégories corrigés par vous.'**
  String get movingWholeHas;

  /// What the whole history costs
  ///
  /// In fr, this message translates to:
  /// **'Il y a plus à vérifier, et le fichier remplace ce que vous avez mis ici avant lui.'**
  String get movingWholeLacks;

  /// Under the two ways in
  ///
  /// In fr, this message translates to:
  /// **'Rien n’est définitif : l’import s’annule, et le même fichier peut revenir par l’autre chemin.'**
  String get movingDoorLater;

  /// Under the way in that was chosen
  ///
  /// In fr, this message translates to:
  /// **'Touchez pour voir l’autre chemin'**
  String get movingDoorChange;

  /// Above accounts, categories and loans
  ///
  /// In fr, this message translates to:
  /// **'Étape 1 sur 2 : les listes à corriger'**
  String get movingStepLists;

  /// Above habits, gifts, events and so on
  ///
  /// In fr, this message translates to:
  /// **'Étape 2 sur 2 : le reste'**
  String get movingStepRest;

  /// Button that puts a box on each line
  ///
  /// In fr, this message translates to:
  /// **'En choisir plusieurs'**
  String get movingSeveral;

  /// Button that takes the boxes away
  ///
  /// In fr, this message translates to:
  /// **'Ne plus choisir'**
  String get movingSeveralEnd;

  /// How many lines are chosen
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Cochez des lignes} one{Une ligne cochée} other{{count} lignes cochées}}'**
  String movingPicked(int count);

  /// Makes one of several lines
  ///
  /// In fr, this message translates to:
  /// **'Réunir'**
  String get movingJoin;

  /// Why accounts cannot be made one
  ///
  /// In fr, this message translates to:
  /// **'Ces comptes n’ont pas la même devise.'**
  String get movingJoinCurrency;

  /// Why categories cannot be made one
  ///
  /// In fr, this message translates to:
  /// **'Une dépense et un revenu ne peuvent pas être réunis.'**
  String get movingJoinWay;

  /// Asks for the name of what is made one
  ///
  /// In fr, this message translates to:
  /// **'Sous quel nom ?'**
  String get movingJoinName;

  /// The names an account has in the file
  ///
  /// In fr, this message translates to:
  /// **'Avant : {name}'**
  String movingWas(String name);

  /// Opens the accounts of this app
  ///
  /// In fr, this message translates to:
  /// **'Quel compte d’ici ?'**
  String get movingWhichHere;

  /// Takes apart accounts that were made one
  ///
  /// In fr, this message translates to:
  /// **'Ce sont plusieurs comptes'**
  String get movingSeparateAccounts;

  /// Takes apart events that were made one
  ///
  /// In fr, this message translates to:
  /// **'Ce sont plusieurs événements'**
  String get movingSeparateEvents;

  /// What removing an account of the file means
  ///
  /// In fr, this message translates to:
  /// **'Ses lignes ne viennent pas.'**
  String get movingRemoveMore;

  /// Heading over accounts that are not brought in
  ///
  /// In fr, this message translates to:
  /// **'Restent dehors'**
  String get movingStaysOut;

  /// Over the accounts that stay out of the history
  ///
  /// In fr, this message translates to:
  /// **'Touchez un compte pour le reprendre. Ce qui est passé entre lui et un autre va dans la somme de départ de l’autre.'**
  String get movingOutHelp;

  /// Over the accounts that stay out of a clean start
  ///
  /// In fr, this message translates to:
  /// **'Touchez un compte pour le prendre aussi.'**
  String get movingOutHelpClean;

  /// Why an account stays out
  ///
  /// In fr, this message translates to:
  /// **'Fermé dans l’autre application'**
  String get movingClosedThere;

  /// Why an account stays out
  ///
  /// In fr, this message translates to:
  /// **'Retiré par vous'**
  String get movingRemovedByYou;

  /// Heading over what the user removed
  ///
  /// In fr, this message translates to:
  /// **'Retiré'**
  String get movingRemoved;

  /// Over what the user removed
  ///
  /// In fr, this message translates to:
  /// **'Touchez une ligne pour la reprendre. Ce qu’elle a changé à vos soldes va dans leur somme de départ.'**
  String get movingRemovedHelp;

  /// Over the accounts of a clean start
  ///
  /// In fr, this message translates to:
  /// **'Chaque compte commence avec ce qu’il contient. Un compte du même nom et de la même devise est le même qu’ici, et garde ses opérations.'**
  String get movingAccountsHelpClean;

  /// Where an old category goes
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle catégorie, sous un autre nom'**
  String get movingToNamed;

  /// Where an old category goes: it is not brought in
  ///
  /// In fr, this message translates to:
  /// **'Somme de départ du compte'**
  String get movingToStart;

  /// What the starting sum means for a category
  ///
  /// In fr, this message translates to:
  /// **'Ne vient pas : ni dépensé, ni reçu'**
  String get movingToStartMore;

  /// Asks what several categories become
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Où va cette catégorie ?} other{Où vont ces {count} catégories ?}}'**
  String movingTargetOf(int count);

  /// Over the people of a clean start
  ///
  /// In fr, this message translates to:
  /// **'Seul ce qui est encore dû vient. Touchez une personne pour le dire.'**
  String get movingPeopleHelpClean;

  /// How many people something is open with
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Rien de dû} one{Encore dû avec une personne} other{Encore dû avec {count} personnes}}'**
  String movingOwedCount(int count);

  /// The sum between the user and a person
  ///
  /// In fr, this message translates to:
  /// **'Dû en tout aujourd’hui'**
  String get movingOwedInAll;

  /// The file and this app each say something of a person
  ///
  /// In fr, this message translates to:
  /// **'À dire : combien en tout ?'**
  String get movingOwedAsk;

  /// What is owed with one person, twice
  ///
  /// In fr, this message translates to:
  /// **'Dans le fichier : {file}. Déjà ici : {here}. Dites ce qui est dû en tout : seule la différence est ajoutée.'**
  String movingOwedHelp(String file, String here);

  /// Switch under the sum owed
  ///
  /// In fr, this message translates to:
  /// **'C’est moi qui dois'**
  String get movingIOwe;

  /// What removing a person means
  ///
  /// In fr, this message translates to:
  /// **'Ses prêts ne viennent pas.'**
  String get movingRemovePersonMore;

  /// The history says nothing of what is usual
  ///
  /// In fr, this message translates to:
  /// **'Rien n’est appris'**
  String get movingHabitsNone;

  /// What learning nothing means
  ///
  /// In fr, this message translates to:
  /// **'Aucun montant habituel et aucune catégorie ne viennent de l’historique : l’application apprend de ce que vous notez ici.'**
  String get movingHabitsNoneHelp;

  /// Title of the last look of a clean start
  ///
  /// In fr, this message translates to:
  /// **'Avant de commencer'**
  String get movingCheckClean;

  /// Button that writes a clean start
  ///
  /// In fr, this message translates to:
  /// **'Commencer ici'**
  String get movingDoClean;

  /// Asks before a clean start is written
  ///
  /// In fr, this message translates to:
  /// **'Commencer avec ces soldes ?'**
  String get movingAskClean;

  /// What a clean start writes
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Un compte commence avec ce solde.} other{{count} comptes commencent avec ces soldes.}}'**
  String movingAskCleanBody(int count);

  /// A clean start takes nothing out
  ///
  /// In fr, this message translates to:
  /// **'Toutes vos opérations restent. Un compte dont la somme change sera à vérifier de nouveau.'**
  String get movingCleanStays;

  /// Under an account that a clean start makes
  ///
  /// In fr, this message translates to:
  /// **'Commence aujourd’hui avec cette somme'**
  String get movingStartsToday;

  /// What an account holds before a clean start
  ///
  /// In fr, this message translates to:
  /// **'Ici maintenant : {amount}'**
  String movingHereNow(String amount);

  /// A clean start changes nothing of this account
  ///
  /// In fr, this message translates to:
  /// **'Déjà ce solde ici'**
  String get movingHereSame;

  /// Under an account with an amount to convert
  ///
  /// In fr, this message translates to:
  /// **'Un montant d’ici n’a pas encore de taux : ce solde changera avec lui.'**
  String get movingNoRateYet;

  /// What was removed from an account
  ///
  /// In fr, this message translates to:
  /// **'Somme de départ : {amount}'**
  String movingStartOf(String amount);

  /// The balance holds entries later than the file
  ///
  /// In fr, this message translates to:
  /// **'Avec ce que vous avez mis ici depuis'**
  String get movingWithLater;

  /// Heading over what is open with people
  ///
  /// In fr, this message translates to:
  /// **'Ce qui reste dû'**
  String get movingOwedAfter;

  /// Nobody owes anything after the import
  ///
  /// In fr, this message translates to:
  /// **'Rien : tous les prêts sont réglés.'**
  String get movingOwedNone;

  /// Button that is off until a sum is said
  ///
  /// In fr, this message translates to:
  /// **'Dites d’abord ce qui est dû en tout'**
  String get movingOwedFirst;

  /// Entries here whose row was removed
  ///
  /// In fr, this message translates to:
  /// **'Aussi dans le fichier, mais vous l’avez retiré.'**
  String get movingHereRemoved;

  /// An account here that an import from another app leaves as it is
  ///
  /// In fr, this message translates to:
  /// **'Pas dans le fichier : ne change pas'**
  String get movingNotInFileSame;

  /// The ledger has entries, and all of them stay
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération d’ici ne sera enlevée.'**
  String get movingHereKeeps;

  /// Above the people whose debt of before the app goes with the import
  ///
  /// In fr, this message translates to:
  /// **'Ce que vous aviez noté ici comme dû avant l’application sera enlevé : Money Manager a raison.'**
  String get movingUnsaid;

  /// Why two accounts of the other app cannot be made one yet
  ///
  /// In fr, this message translates to:
  /// **'Plusieurs de ces comptes existent déjà ici, chacun avec son argent. Touchez-en un et choisissez d’abord « Nouveau compte ».'**
  String get movingJoinHere;

  /// Why several things that come back cannot be made one
  ///
  /// In fr, this message translates to:
  /// **'Aucune de ces lignes ne peut être suivie.'**
  String get movingJoinFaulty;

  /// Entries here that are not taken out
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Une opération plus récente que le fichier reste.} other{{count} opérations plus récentes que le fichier restent.}}'**
  String movingStays(int count);

  /// Title once a clean start is written
  ///
  /// In fr, this message translates to:
  /// **'Nouveau départ fait'**
  String get movingDoneClean;

  /// How many accounts a clean start made
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun nouveau compte} one{Un nouveau compte} other{{count} nouveaux comptes}}'**
  String movingAccountsMade(int count);

  /// What undoing a clean start does
  ///
  /// In fr, this message translates to:
  /// **'Chaque compte reprend la somme d’avant. Les prêts et les opérations qui reviennent, s’ils viennent du fichier, partent. Ce que vous avez ajouté depuis reste.'**
  String get movingUndoCleanBody;

  /// What an undo left
  ///
  /// In fr, this message translates to:
  /// **'Ces comptes restent, car ils ont servi depuis : {names}.'**
  String movingKeptAccounts(String names);

  /// What an undo left
  ///
  /// In fr, this message translates to:
  /// **'Ce qui était dû avant reste, car d’autres prêts reposent dessus : {names}.'**
  String movingKeptPeople(String names);

  /// Button beside an event or something that comes back
  ///
  /// In fr, this message translates to:
  /// **'Modifier {name}'**
  String movingRenameOf(String name);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
