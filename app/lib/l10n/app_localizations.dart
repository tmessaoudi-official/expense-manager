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

  /// The one button of the empty plan.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une échéance'**
  String get planEmptyAction;

  /// Insights while the app is learning.
  ///
  /// In fr, this message translates to:
  /// **'Rien à signaler pour l’instant. Les conseils arrivent quand l’application connaît votre mois habituel.'**
  String get insightsEmpty;

  /// The one button of the empty insights.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une dépense'**
  String get insightsEmptyAction;

  /// Title of the sheet the add button opens.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get addSheetTitle;

  /// Until quick add is built (WPK-011).
  ///
  /// In fr, this message translates to:
  /// **'La saisie n’est pas encore disponible dans cette version.'**
  String get addSheetNotReady;

  /// Closes a sheet or a dialog.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get close;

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
  /// **'Une restauration s’est arrêtée en route. Ses fichiers ont été gardés.'**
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
