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
      'Your rent, your subscriptions and your salary will appear here before their date.';

  @override
  String get insightsEmpty =>
      'Nothing to point out yet. Insights appear as the app learns your usual month.';

  @override
  String get insightsEmptyAction => 'Add an expense';

  @override
  String get addSheetTitle => 'Add';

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

  @override
  String get accountsTitle => 'Accounts';

  @override
  String get accountNew => 'New account';

  @override
  String get accountEdit => 'Edit account';

  @override
  String get accountName => 'Name';

  @override
  String get accountNameHint => 'For instance, the name of the bank';

  @override
  String get accountType => 'Type';

  @override
  String get typeCash => 'Cash';

  @override
  String get typeCurrent => 'Current';

  @override
  String get typeSavings => 'Savings';

  @override
  String get typeCard => 'Card';

  @override
  String get typeWallet => 'Online';

  @override
  String get typeLoan => 'Loan';

  @override
  String get accountCurrency => 'Currency';

  @override
  String accountCurrencyFixed(String currency) {
    return '$currency. It cannot change any more: the account already has transactions.';
  }

  @override
  String get accountOpening => 'Balance now';

  @override
  String get accountOpeningUnknown => 'Not given: counted as zero';

  @override
  String get accountOpeningNotSet => 'Opening balance not set';

  @override
  String get accountOpeningSet => 'Set the opening balance';

  @override
  String get accountDebt => 'This is what I owe';

  @override
  String get accountOnBudget => 'Count in what I can spend';

  @override
  String get accountOnBudgetHelp => 'Turn it off for savings you do not touch.';

  @override
  String get accountCountry => 'Country';

  @override
  String get countryFrance => 'France';

  @override
  String get countryTunisia => 'Tunisia';

  @override
  String get countryOther => 'Other';

  @override
  String get accountConvertible =>
      'Can this money be changed into another currency?';

  @override
  String get convertible => 'Yes';

  @override
  String get localOnly => 'Stays in Tunisia';

  @override
  String get blocked => 'Blocked';

  @override
  String get convertibleUnknown => 'I do not know';

  @override
  String get accountArchiveHelp =>
      'An archived account leaves the lists and the totals. Its history stays.';

  @override
  String get accountArchivedHelp =>
      'This account is archived: it no longer counts in the totals.';

  @override
  String get accountArchived => 'Account archived';

  @override
  String get accountsArchived => 'Archived accounts';

  @override
  String get archive => 'Archive';

  @override
  String get bringBack => 'Put back in the list';

  @override
  String pocketSpendable(String currency) {
    return '$currency: in your accounts';
  }

  @override
  String pocketTotal(String amount) {
    return '$amount in all, savings and debts included';
  }

  @override
  String get pocketLocalOnly => 'Part of it stays in Tunisia';

  @override
  String get needsAccount =>
      'Add an account first: a bank, a card or your cash.';

  @override
  String get entryTitle => 'Transaction';

  @override
  String get kindExpense => 'Expense';

  @override
  String get kindIncome => 'Income';

  @override
  String get kindTransfer => 'Transfer';

  @override
  String get kindExpenses => 'Expenses';

  @override
  String get kindIncomes => 'Income';

  @override
  String get kindTransfers => 'Transfers';

  @override
  String get amount => 'Amount';

  @override
  String get decimalKey => 'Decimal separator';

  @override
  String get eraseKey => 'Erase a digit';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String fromAccount(String account) {
    return 'From: $account';
  }

  @override
  String toAccount(String account) {
    return 'To: $account';
  }

  @override
  String fromTo(String from, String to) {
    return '$from to $to';
  }

  @override
  String get pickDestination => 'To which account?';

  @override
  String get noOtherAccount =>
      'No other account in this currency. Transfers between two currencies are coming soon.';

  @override
  String get allCategories => 'All categories';

  @override
  String suggested(String category) {
    return '$category, suggested';
  }

  @override
  String get noCategory => 'No category';

  @override
  String get pickCategory => 'Choose a category';

  @override
  String get payee => 'Where?';

  @override
  String get payeeOfIncome => 'From whom?';

  @override
  String get moreFields => 'More';

  @override
  String get note => 'Note';

  @override
  String get addTag => 'Add a tag';

  @override
  String get tagName => 'Tag';

  @override
  String removeTag(String tag) {
    return 'Remove $tag';
  }

  @override
  String get divide => 'Split';

  @override
  String partsCount(int count) {
    return '$count categories';
  }

  @override
  String partAmount(int number) {
    return 'Amount of part $number';
  }

  @override
  String removePart(int number) {
    return 'Remove part $number';
  }

  @override
  String get addPart => 'Add a part';

  @override
  String get shareEqually => 'Equal parts';

  @override
  String get nothingLeft => 'Nothing left to assign';

  @override
  String tooMuch(String amount) {
    return '$amount too much';
  }

  @override
  String gapParts(String amount) {
    return '$amount left to assign';
  }

  @override
  String get gapAmount => 'Enter an amount';

  @override
  String get gapAccount => 'Choose an account';

  @override
  String get gapDestination => 'Choose the account it goes to';

  @override
  String get save => 'Save';

  @override
  String get done => 'Done';

  @override
  String get duplicate => 'Duplicate';

  @override
  String get delete => 'Delete';

  @override
  String get undo => 'Undo';

  @override
  String get draftBack => 'What you were typing is back.';

  @override
  String get draftStartOver => 'Start over';

  @override
  String get entrySaved => 'Saved';

  @override
  String get entryDeleted => 'Deleted';

  @override
  String get notSaved =>
      'Nothing was saved: the phone refused to write. Try again.';

  @override
  String get notRead =>
      'Your data could not be read. Close the app and open it again.';

  @override
  String get search => 'Search';

  @override
  String get categoriesTitle => 'Categories';

  @override
  String get categoriesEmpty => 'The categories come with your first account.';

  @override
  String get categoriesArchived => 'Archived categories';

  @override
  String get categoryNew => 'New category';

  @override
  String get categoryNewGroup => 'New group';

  @override
  String get categoryEdit => 'Edit category';

  @override
  String get categoryName => 'Name';

  @override
  String get categoryKind => 'For';

  @override
  String get categoryNature => 'This spending is';

  @override
  String get natureFixed => 'Fixed';

  @override
  String get natureFixedHelp => 'Rent, subscriptions: decided in advance.';

  @override
  String get natureEssential => 'Essential';

  @override
  String get natureEssentialHelp =>
      'Groceries, health: the amount moves, the need stays.';

  @override
  String get natureDiscretionary => 'Optional';

  @override
  String get natureDiscretionaryHelp =>
      'Going out, leisure: the only ones the app questions.';

  @override
  String get categoryPicture => 'Picture';

  @override
  String get categoryColour => 'Colour';

  @override
  String choicePosition(String name, int position, int count) {
    return '$name, $position of $count';
  }

  @override
  String get categorySystem =>
      'The app uses this category: it cannot be archived.';

  @override
  String get merge => 'Merge';

  @override
  String get mergeInto => 'Merge into…';

  @override
  String mergeTitle(String from, String into) {
    return 'Merge $from into $into?';
  }

  @override
  String categoryMergeBody(String from, String into) {
    return 'Everything in $from moves to $into. This cannot be undone.';
  }

  @override
  String payeeMergeBody(String from, String into) {
    return 'Everything from $from will be named $into. This cannot be undone.';
  }

  @override
  String get payeesTitle => 'Shops and people';

  @override
  String get payeesEmpty =>
      'The names you write in your transactions will appear here.';

  @override
  String get payeeName => 'Name';

  @override
  String get payeeUsualCategory => 'Usual category';

  @override
  String get payeeNoUsualCategory => 'The one used last time';

  @override
  String get payeeForgetCategory => 'Stop suggesting it';

  @override
  String get payeeAliases => 'Written like this by the bank';

  @override
  String get accountOpeningBefore => 'Opening balance';

  @override
  String get leaveTitle => 'Leave without saving?';

  @override
  String get leaveBody => 'What you changed will be lost.';

  @override
  String get leave => 'Leave';

  @override
  String get notAccepted =>
      'Nothing was saved: the account or the category no longer exists. Choose another one.';

  @override
  String get categoryArchived => 'Category archived';

  @override
  String get categoryGroupEmpty => 'No category in this group.';

  @override
  String get iconHome => 'House';

  @override
  String get iconBuilding => 'Building';

  @override
  String get iconEnergy => 'Electricity';

  @override
  String get iconWater => 'Water';

  @override
  String get iconSofa => 'Armchair';

  @override
  String get iconShield => 'Shield';

  @override
  String get iconFood => 'Restaurant';

  @override
  String get iconBasket => 'Basket';

  @override
  String get iconBakery => 'Croissant';

  @override
  String get iconCoffee => 'Cup';

  @override
  String get iconTransport => 'Bus';

  @override
  String get iconCar => 'Car';

  @override
  String get iconTaxi => 'Taxi';

  @override
  String get iconParking => 'Parking';

  @override
  String get iconFuel => 'Fuel pump';

  @override
  String get iconHealth => 'First aid kit';

  @override
  String get iconPharmacy => 'Medicine';

  @override
  String get iconPhone => 'Phone';

  @override
  String get iconInternet => 'Wi-Fi';

  @override
  String get iconScreen => 'Television';

  @override
  String get iconFamily => 'Family';

  @override
  String get iconChild => 'Child';

  @override
  String get iconSchool => 'School';

  @override
  String get iconGift => 'Gift';

  @override
  String get iconPerson => 'Person';

  @override
  String get iconClothes => 'Hanger';

  @override
  String get iconPets => 'Paw';

  @override
  String get iconLeisure => 'Theatre';

  @override
  String get iconSport => 'Ball';

  @override
  String get iconBooks => 'Book';

  @override
  String get iconTravel => 'Plane';

  @override
  String get iconBank => 'Bank';

  @override
  String get iconSavings => 'Piggy bank';

  @override
  String get iconCash => 'Banknotes';

  @override
  String get iconCard => 'Bank card';

  @override
  String get iconWallet => 'Wallet';

  @override
  String get iconLoan => 'Contract';

  @override
  String get iconTools => 'Wrench';

  @override
  String get iconIncome => 'Money in';

  @override
  String get iconTransfer => 'Two arrows';

  @override
  String get iconOther => 'Shapes';

  @override
  String get colourBlue => 'Blue';

  @override
  String get colourTeal => 'Teal';

  @override
  String get colourGreen => 'Green';

  @override
  String get colourOrange => 'Orange';

  @override
  String get colourRed => 'Red';

  @override
  String get colourPink => 'Pink';

  @override
  String get colourPurple => 'Purple';

  @override
  String get colourIndigo => 'Indigo';

  @override
  String get colourBrown => 'Brown';

  @override
  String get colourGrey => 'Grey';
}
