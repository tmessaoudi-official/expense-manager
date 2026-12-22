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
  String get planEmptyAction => 'Ajouter une échéance';

  @override
  String get insightsEmpty =>
      'Rien à signaler pour l’instant. Les conseils arrivent quand l’application connaît votre mois habituel.';

  @override
  String get insightsEmptyAction => 'Ajouter une dépense';

  @override
  String get addSheetTitle => 'Ajouter';

  @override
  String get addSheetNotReady =>
      'La saisie n’est pas encore disponible dans cette version.';

  @override
  String get close => 'Fermer';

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
}
