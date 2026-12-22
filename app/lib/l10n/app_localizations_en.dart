// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Expense Manager';

  @override
  String get tabHome => 'Home';

  @override
  String get tabTransactions => 'Transactions';

  @override
  String get tabPlan => 'Plan';

  @override
  String get tabInsights => 'Insights';

  @override
  String tabPosition(int position, int count) {
    return 'Tab $position of $count';
  }

  @override
  String get addButton => 'Add';

  @override
  String get settingsButton => 'Settings';

  @override
  String get homeEmpty => 'Add an account to see what you can spend.';

  @override
  String get homeEmptyAction => 'Add an account';

  @override
  String get transactionsEmpty => 'Nothing recorded yet.';

  @override
  String get transactionsEmptyAction => 'Add an expense';

  @override
  String get planEmpty =>
      'Add your rent, a subscription or your salary to see what is coming.';

  @override
  String get planEmptyAction => 'Add a bill';

  @override
  String get insightsEmpty =>
      'Nothing to point out yet. Insights appear as the app learns your usual month.';

  @override
  String get insightsEmptyAction => 'Add an expense';

  @override
  String get addSheetTitle => 'Add';

  @override
  String get addSheetNotReady =>
      'Recording is not available in this version yet.';

  @override
  String get close => 'Close';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageSystem => 'Phone language';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageEnglish => 'English';

  @override
  String get opening => 'Opening your data';

  @override
  String get tryAgain => 'Try again';

  @override
  String get recoveryTitle => 'Your data does not open';

  @override
  String get recoveryKeyAbsent =>
      'The phone no longer has the key that protects your data. The data is still here, but cannot be read without it.';

  @override
  String get recoveryKeyUnreadable =>
      'The phone cannot read the key that protects your data. Restarting the phone is sometimes enough.';

  @override
  String get recoveryDoesNotOpen =>
      'The file that holds your data is damaged, or protected by another key.';

  @override
  String get recoveryHalfRestored =>
      'A restore stopped halfway. Its files were kept.';

  @override
  String get recoveryKeyNotKept =>
      'The phone did not keep the key meant to protect your data. Nothing has been recorded yet.';

  @override
  String get recoveryFailed => 'Opening failed. Your data was not changed.';

  @override
  String get recoveryKept => 'Nothing is deleted until you ask for it.';

  @override
  String get startOver => 'Start over';

  @override
  String get startOverTitle => 'Delete all your data?';

  @override
  String startOverBody(String word) {
    return 'Accounts, transactions and settings will be deleted from this phone. This cannot be undone. To confirm, type $word.';
  }

  @override
  String get startOverWord => 'DELETE';

  @override
  String get startOverField => 'Confirmation word';

  @override
  String get startOverConfirm => 'Delete';

  @override
  String get cancel => 'Cancel';

  @override
  String get newerTitle => 'Update the app';

  @override
  String get newerBody =>
      'Your data was saved by a newer version. It will open after the update.';

  @override
  String get lockedTitle => 'Unlock the phone';

  @override
  String get lockedBody => 'Your data opens once the phone is unlocked.';
}
