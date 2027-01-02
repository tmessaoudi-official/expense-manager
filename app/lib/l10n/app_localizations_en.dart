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
  String get insightsEmpty =>
      'Nothing to point out yet. Insights appear as the app learns your usual month.';

  @override
  String get insightsNone => 'Nothing else to point out for now.';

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
      'The file of your data is missing, but other files of it are here.';

  @override
  String get recoveryKeyNotKept =>
      'The phone did not keep the key meant to protect your data. Nothing has been recorded yet.';

  @override
  String get recoveryFailed => 'Opening failed. Your data was not changed.';

  @override
  String get recoveryKept => 'Nothing is erased until you ask for it.';

  @override
  String get startOver => 'Start over';

  @override
  String get startOverTitle => 'Erase all your data?';

  @override
  String startOverBody(String word) {
    return 'Accounts, transactions and settings will be erased from this phone. This cannot be undone. To confirm, type $word.';
  }

  @override
  String get startOverWord => 'ERASE';

  @override
  String get startOverField => 'Confirmation word';

  @override
  String get startOverConfirm => 'Erase';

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
    return '$currency. It cannot change any more: the account is already in use.';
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
  String spentIn(String country) {
    return 'Country: $country';
  }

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
  String pocketTotalBlocked(String amount) {
    return '$amount in all, savings, debts and blocked money included';
  }

  @override
  String get pocketAllLocalOnly => 'All of it stays in Tunisia';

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
  String get allCategories => 'All categories';

  @override
  String suggested(String category) {
    return '$category, suggested';
  }

  @override
  String refundTo(String category) {
    return '$category, refund';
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
    return '$count parts';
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
  String accountOpeningBefore(String day) {
    return 'Opening balance, on $day';
  }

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

  @override
  String purchaseCurrency(String currency) {
    return 'Currency paid: $currency';
  }

  @override
  String chargedAmount(String account) {
    return 'Taken from $account';
  }

  @override
  String creditedAmount(String account) {
    return 'Paid into $account';
  }

  @override
  String get bankAmount => 'Exact amount, read on the statement';

  @override
  String estimatedAt(String rate) {
    return 'Estimated at $rate';
  }

  @override
  String get estimatedHint =>
      'Tap to enter the exact amount from the statement.';

  @override
  String get notConverted =>
      'No rate is known: this will be counted when one arrives.';

  @override
  String arrivedOn(String account) {
    return 'Arrived on $account';
  }

  @override
  String get toFillIn => 'To fill in';

  @override
  String get gapArrived => 'Enter the amount that arrived';

  @override
  String get gapCharged => 'Enter the amount taken';

  @override
  String get gapCredited => 'Enter the amount paid in';

  @override
  String rateObtained(String rate) {
    return 'Rate you got: $rate';
  }

  @override
  String get useRate => 'Work it out from a rate';

  @override
  String get rateTitle => 'Rate applied';

  @override
  String rateFor(String currency, String quote) {
    return 'For 1 $currency, in $quote';
  }

  @override
  String get rateSwap => 'Swap the currencies';

  @override
  String get rateWrong => 'A number, with or without a decimal point';

  @override
  String costIs(String amount, String percent) {
    return 'Cost: $amount ($percent%)';
  }

  @override
  String costIsAlone(String amount) {
    return 'Cost: $amount';
  }

  @override
  String feesWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fees without a rate are not counted',
      one: 'One fee without a rate is not counted',
    );
    return '$_temp0';
  }

  @override
  String get costNone => 'At the reference rate: no cost';

  @override
  String get costUnknown => 'Cost unknown: no reference rate';

  @override
  String costWithFees(String amount) {
    return 'With the fees: $amount';
  }

  @override
  String get costWithFeesNone => 'With the fees: no cost';

  @override
  String referenceRate(String rate, String source, String day) {
    return 'Reference: $rate, $source, $day';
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
      other: '$days days before',
      one: 'the day before',
    );
    return '$_temp0';
  }

  @override
  String get feeAmount => 'Fees';

  @override
  String get feeAdd => 'Add fees';

  @override
  String feesAre(String amount) {
    return 'Fees: $amount';
  }

  @override
  String get exchangeMethod => 'How did you change the money?';

  @override
  String exchanged(String sent, String received) {
    return '$sent for $received';
  }

  @override
  String received(String amount) {
    return 'received $amount';
  }

  @override
  String sentAmount(String amount) {
    return 'sent $amount';
  }

  @override
  String get estimated => 'estimated';

  @override
  String get unconverted => 'unconverted';

  @override
  String holdsEstimates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Includes $count estimated amounts',
      one: 'Includes one estimated amount',
    );
    return '$_temp0';
  }

  @override
  String foundPaidBack(String amount) {
    return 'Paid back for these expenses: $amount';
  }

  @override
  String holdsUnconverted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions without a rate are not counted',
      one: 'One transaction without a rate is not counted',
    );
    return '$_temp0';
  }

  @override
  String combinedSwitch(String currency) {
    return 'Also see everything in $currency';
  }

  @override
  String combinedAt(String rate) {
    return 'Combined, at $rate';
  }

  @override
  String combinedLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count balances are left out: no rate is known',
      one: 'One balance is left out: no rate is known',
    );
    return '$_temp0';
  }

  @override
  String worth(String amount) {
    return 'worth $amount';
  }

  @override
  String get ratesTitle => 'Currencies and rates';

  @override
  String get ratesPurpose =>
      'These rates are for following your own budget. Your bank applies another one.';

  @override
  String get ratesInUse => 'Known rates';

  @override
  String get ratesNone =>
      'A rate will show here once you use a second currency.';

  @override
  String get rateMissing => 'No rate is known';

  @override
  String get rateAdd => 'Type a rate';

  @override
  String get rateAddHelp =>
      'It is only used when no source gives one for that day or before.';

  @override
  String get rateBase => 'For one unit of';

  @override
  String get rateQuote => 'In';

  @override
  String get rateValue => 'Rate';

  @override
  String get rateDay => 'Day';

  @override
  String get rateDayWaiting =>
      'That of the oldest transaction waiting for this rate';

  @override
  String get commonCurrency => 'Common currency';

  @override
  String get commonCurrencyHelp =>
      'To see everything together. Your amounts do not change.';

  @override
  String get sourceBct => 'Central Bank of Tunisia';

  @override
  String get sourceEcb => 'European Central Bank';

  @override
  String get sourceBlend => 'Indicative average of several sources';

  @override
  String get sourceUser => 'Typed by you';

  @override
  String sourceDerived(String source) {
    return '$source, through another currency';
  }

  @override
  String get sourceTwo => 'Indicative rate, worked out from two others';

  @override
  String get sourcesTitle => 'Where the rates come from';

  @override
  String get sourceBctUse => 'Everything that involves the dinar.';

  @override
  String get sourceEcbUse => 'The other currencies it publishes.';

  @override
  String get sourceBlendUse => 'The currencies neither of them publishes.';

  @override
  String get conversionsTitle => 'What conversions cost';

  @override
  String get conversionsEmpty =>
      'Your transfers between two currencies and your purchases abroad will show here, with what they cost.';

  @override
  String get conversionsHelp => 'Compared with the reference rate of the day.';

  @override
  String get contactsTitle => 'What this app contacts';

  @override
  String get contactsIntro =>
      'Two addresses: one for exchange rates, the other for your backups, if you connect Google Drive. Your accounts and transactions leave the phone only inside a closed backup.';

  @override
  String get contactsSends =>
      'What is sent: the codes of your currencies, of the one you try for a purchase and of the euro, the source of the rate and the days asked for.';

  @override
  String get contactsWhen =>
      'When: if you use two currencies or more, sometimes several times a day, even while the app is closed, and when a transaction, or a purchase you try, needs a currency or a day the phone does not have.';

  @override
  String get contactsWho =>
      'As with any address on the internet, this service sees the address of your connection.';

  @override
  String get clearSearch => 'Clear the search';

  @override
  String get filterButton => 'Filter';

  @override
  String removeFilter(String filter) {
    return 'Remove: $filter';
  }

  @override
  String foundCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString transactions',
      one: 'One transaction',
    );
    return '$_temp0';
  }

  @override
  String foundNone(String filter) {
    return 'No transaction for: $filter';
  }

  @override
  String get filterShow => 'Show the transactions';

  @override
  String get filterDays => 'Dates';

  @override
  String get periodMonth => 'This month';

  @override
  String get periodLastMonth => 'Last month';

  @override
  String get periodYear => 'This year';

  @override
  String get dayFirst => 'First day';

  @override
  String get dayLast => 'Last day';

  @override
  String daysBetween(String from, String to) {
    return '$from to $to';
  }

  @override
  String daysSince(String day) {
    return 'Since $day';
  }

  @override
  String daysUntil(String day) {
    return 'Until $day';
  }

  @override
  String get filterAmountHelp => 'Without a sign, in any currency.';

  @override
  String get amountLeast => 'At least';

  @override
  String get amountMost => 'At most';

  @override
  String amountBetween(String least, String most) {
    return '$least to $most';
  }

  @override
  String amountFrom(String amount) {
    return '$amount or more';
  }

  @override
  String amountUpTo(String amount) {
    return '$amount or less';
  }

  @override
  String get filterAmountWrong => 'A number, for example 12.50';

  @override
  String get gapFilterAmount => 'Correct the amount';

  @override
  String get filterAccount => 'Account';

  @override
  String get filterCategory => 'Category';

  @override
  String get filterStatus => 'State';

  @override
  String get statusPending => 'Not on a statement yet';

  @override
  String get statusCleared => 'Confirmed';

  @override
  String get statusReconciled => 'Reconciled';

  @override
  String get reconcileAction => 'Check against a statement';

  @override
  String get reconcileTitle => 'Reconcile';

  @override
  String get statementDay => 'Date of the statement';

  @override
  String get statementBalance => 'Balance on the statement';

  @override
  String get statementNegative => 'This balance is below zero';

  @override
  String get statementAgrees => 'Everything agrees.';

  @override
  String statementLess(String amount) {
    return 'The statement has $amount less than the app.';
  }

  @override
  String statementMore(String amount) {
    return 'The statement has $amount more than the app.';
  }

  @override
  String get statementLines => 'To look for on the statement';

  @override
  String get statementLinesHelp =>
      'Untick what the statement does not show yet.';

  @override
  String get statementClues => 'What could explain it';

  @override
  String get clueTwice => 'entered twice?';

  @override
  String get clueOtherSide => 'the wrong way round?';

  @override
  String get clueDayAfter => 'dated after the statement';

  @override
  String get clueNotYet => 'not on the statement yet?';

  @override
  String get isOnStatement => 'On the statement';

  @override
  String get gapStatement => 'Enter the balance of the statement';

  @override
  String gapDifference(String amount) {
    return '$amount still does not match';
  }

  @override
  String reconcileConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Confirm $count transactions',
      one: 'Confirm one transaction',
      zero: 'Save this statement',
    );
    return '$_temp0';
  }

  @override
  String openingToAgree(String amount) {
    return 'Set the opening balance to $amount';
  }

  @override
  String get countAction => 'Count';

  @override
  String get countTitle => 'Cash count';

  @override
  String get countExpected => 'According to the app';

  @override
  String get countFound => 'What you have';

  @override
  String get countAgrees => 'It adds up.';

  @override
  String countLess(String amount) {
    return '$amount is missing.';
  }

  @override
  String countMore(String amount) {
    return 'There is $amount too much.';
  }

  @override
  String countGoesTo(String category) {
    return 'The difference will go to the category “$category”.';
  }

  @override
  String get countGap => 'Enter what you have';

  @override
  String get countSave => 'Save this count';

  @override
  String get countSaveGap => 'Save this difference';

  @override
  String countHeldAsk(String account, String day) {
    return '$account: did the count of $day already include it?';
  }

  @override
  String countHeldBody(String gap, String left) {
    return 'This count left a difference of $gap. If the money had already moved that day, the difference becomes $left.';
  }

  @override
  String get countHeldYes => 'Yes, already counted';

  @override
  String get countHeldNo => 'No';

  @override
  String get balanceMoved =>
      'The balance has just changed. Check the difference before you try again.';

  @override
  String accountCounted(String day, String amount) {
    return 'Counted on $day: $amount';
  }

  @override
  String accountCountedOn(String day) {
    return 'counted on $day';
  }

  @override
  String accountStatement(String day, String amount) {
    return 'Statement of $day: $amount';
  }

  @override
  String get accountStatementBroken =>
      'Something changed since, and no longer agrees with this statement.';

  @override
  String accountReconciledOn(String day) {
    return 'statement of $day';
  }

  @override
  String accountReconciledNoMore(String day) {
    return 'no longer agrees with the statement of $day';
  }

  @override
  String get reconciledNotice => 'Confirmed by a statement';

  @override
  String get expectBack => 'I expect this back';

  @override
  String get awaited => 'Not paid back yet';

  @override
  String repays(String purchase) {
    return 'Pays back: $purchase';
  }

  @override
  String get repaid => 'Paid back';

  @override
  String get notRepaid => 'Not paid back yet';

  @override
  String get repaymentChoose => 'Choose the money that came in';

  @override
  String get nothingCameIn => 'Nothing has come in since this purchase';

  @override
  String get repaymentPick => 'Which money paid you back?';

  @override
  String notItsRepayment(String name, String amount) {
    return 'This is not its repayment: $name, $amount';
  }

  @override
  String get repaidInPart => 'Paid back in part';

  @override
  String get repaymentAdd => 'Add a repayment';

  @override
  String get cameBackSoFar => 'Received so far';

  @override
  String countsFor(String amount) {
    return 'counts for $amount';
  }

  @override
  String get countsNotYet =>
      'this income does not count yet, for want of a rate';

  @override
  String missingBack(String amount) {
    return '$amount still missing';
  }

  @override
  String missingKept(String amount) {
    return '$amount left for you to bear';
  }

  @override
  String missingAfter(String amount) {
    return '$amount will still be missing';
  }

  @override
  String get missingUnknown =>
      'what will be missing is not known yet, for lack of a rate';

  @override
  String get anotherCountsNotYet =>
      'another repayment does not count yet, for lack of a rate';

  @override
  String repaidBefore(String amount) {
    return 'already paid back: $amount';
  }

  @override
  String repaymentWorth(String amount) {
    return 'about $amount';
  }

  @override
  String get repaymentUnknown => 'no known rate, does not count yet';

  @override
  String repaidMore(String amount) {
    return '$amount more than the purchase';
  }

  @override
  String get reconciledAsk => 'Change what the statement confirms?';

  @override
  String get reconciledAskBody =>
      'A statement confirms this transaction. After this change, the account may no longer agree with it.';

  @override
  String get reconciledChange => 'Change';

  @override
  String get toConfirm => 'To confirm';

  @override
  String toConfirmCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categories to confirm',
      one: 'One category to confirm',
    );
    return '$_temp0';
  }

  @override
  String pairsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count possible transfers to confirm',
      one: 'A possible transfer to confirm',
    );
    return '$_temp0';
  }

  @override
  String get pairsTitle => 'One transfer?';

  @override
  String get pairsHint =>
      'The same amount left one account and arrived in another. A transfer counts neither as spending nor as income.';

  @override
  String get pairJoin => 'It is a transfer';

  @override
  String pairJoinOf(String amount, String from, String to) {
    return 'It is a transfer: $amount, from $from to $to';
  }

  @override
  String get pairDecline => 'Two transactions';

  @override
  String pairDeclineOf(String amount, String from, String to) {
    return 'Two separate transactions: $amount, $from and $to';
  }

  @override
  String get pairJoined => 'One transfer now';

  @override
  String get pairDeclined => 'Two separate transactions, as before';

  @override
  String get guessesTitle => 'Categories';

  @override
  String get transferPart => 'These are two separate transactions';

  @override
  String get transferParted => 'Two separate transactions now';

  @override
  String get allConfirmed => 'Everything is confirmed.';

  @override
  String get guessConfirm => 'Confirm';

  @override
  String get guessChange => 'Change';

  @override
  String guessConfirmOf(String category, String name) {
    return 'Confirm $category for $name';
  }

  @override
  String guessChangeOf(String name) {
    return 'Change the category of $name';
  }

  @override
  String guessConfirmed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categories confirmed',
      one: 'Category confirmed',
    );
    return '$_temp0';
  }

  @override
  String guessChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categories changed',
      one: 'Category changed',
    );
    return '$_temp0';
  }

  @override
  String get guessAskBody =>
      'A statement confirms at least one of these transactions. Only the category changes, not the amounts.';

  @override
  String get noLabel => 'No description';

  @override
  String autoCategory(String category) {
    return '$category (auto)';
  }

  @override
  String get whyUser => 'Category chosen by you';

  @override
  String get whyUsual => 'Usual category for this place';

  @override
  String get whyLearned => 'From your transactions at the same place';

  @override
  String whyWords(String words) {
    return 'From “$words” in your transactions';
  }

  @override
  String whyStarter(String words) {
    return 'From “$words” in the app’s list';
  }

  @override
  String get whyImported => 'Category of the imported file';

  @override
  String alwaysAsk(String category, String name) {
    return 'Always “$category” for $name?';
  }

  @override
  String get alwaysAskBody =>
      'The next transactions will have this category, and so will the past ones without any.';

  @override
  String get alwaysYes => 'Always';

  @override
  String get alwaysNo => 'No';

  @override
  String alwaysSet(String category) {
    return 'Always $category from now on';
  }

  @override
  String keptProposals(int kept, int all) {
    return 'Suggested categories you kept, among the latest: $kept of $all';
  }

  @override
  String get forgetTitle => 'Forget what the app learned';

  @override
  String get forgetNote =>
      'Suggested categories start from scratch. Your transactions do not change, nor does the usual category of a shop.';

  @override
  String get forgetDone => 'The app starts from scratch';

  @override
  String get healthTitle => 'Data health';

  @override
  String get healthFine => 'Your accounts and transactions add up.';

  @override
  String get healthDaily =>
      'The app checks this once a day, and each time you open this page.';

  @override
  String healthFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count problems in your data',
      one: 'One problem in your data',
    );
    return '$_temp0';
  }

  @override
  String get healthNoRepair =>
      'The app corrects nothing by itself. Open the transaction to check it.';

  @override
  String get healthParts => 'The parts do not add up to the total';

  @override
  String get healthCurrency => 'The currency is not that of the account';

  @override
  String get healthTransfer => 'A transfer does not have its two sides';

  @override
  String get healthRate => 'An amount was converted without a rate';

  @override
  String get healthCountable => 'A currency cannot be counted';

  @override
  String healthMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'And $count more',
      one: 'And one more',
    );
    return '$_temp0';
  }

  @override
  String get monthTitle => 'Result of the month';

  @override
  String get monthEach => 'Result of each month';

  @override
  String get monthPrevious => 'Previous month';

  @override
  String get monthNext => 'Next month';

  @override
  String monthSoFar(String month) {
    return '$month so far';
  }

  @override
  String get monthSoFarLabel => 'Money in less money out, so far';

  @override
  String monthSaved(String amount) {
    return 'Saved: $amount';
  }

  @override
  String get monthEven => 'About even';

  @override
  String monthMoreOut(String amount) {
    return '$amount more went out than came in';
  }

  @override
  String get monthNothingIn => 'Nothing came in';

  @override
  String get moneyIn => 'Money in';

  @override
  String get moneyOut => 'Money out';

  @override
  String get monthDifference => 'Difference';

  @override
  String get monthOccasional => 'Of which occasional';

  @override
  String monthWentTo(String currency) {
    return 'Moved to your accounts in $currency';
  }

  @override
  String monthCameFrom(String currency) {
    return 'Came from your accounts in $currency';
  }

  @override
  String get monthWithout => 'Without the occasional';

  @override
  String monthLeftOut(String amount) {
    return 'Occasional expenses left out: $amount';
  }

  @override
  String monthPaidBack(String amount) {
    return 'Paid back, and already taken off the money out: $amount';
  }

  @override
  String get monthBeyond =>
      'A repayment counts here only for what goes beyond the purchase.';

  @override
  String monthEmpty(String month) {
    return 'Nothing recorded in $month';
  }

  @override
  String monthOnlyMoves(String month) {
    return 'In $month there are only transfers between your accounts, or repayments. They are neither money in nor money out.';
  }

  @override
  String get monthByMonth => 'Month by month';

  @override
  String get monthNothing => 'Nothing';

  @override
  String monthSpoken(
    String month,
    String moneyIn,
    String moneyOut,
    String difference,
  ) {
    return '$month: money in $moneyIn, money out $moneyOut, difference $difference';
  }

  @override
  String get monthNoEntry => 'No transaction here any more';

  @override
  String get occasional => 'occasional';

  @override
  String get occasionalExpense => 'Occasional expense';

  @override
  String get settingsOccasional => 'Occasional expenses';

  @override
  String get settingsOccasionalOut =>
      'Leave them out of the result of the month';

  @override
  String get settingsOccasionalNote =>
      'The screen then says how much is left out. That of a month or of the budget can put it back.';

  @override
  String monthEmptySoFar(String month) {
    return 'Nothing so far in $month';
  }

  @override
  String get monthWithoutRate => 'Transactions without a rate';

  @override
  String get budgetTitle => 'Budgets';

  @override
  String budgetsOver(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count limits are exceeded',
      one: 'One limit is exceeded',
    );
    return '$_temp0';
  }

  @override
  String budgetsShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'At this pace, $count limits run out early',
      one: 'At this pace, one limit runs out early',
    );
    return '$_temp0';
  }

  @override
  String get budgetStart => 'Set a limit for one category to start.';

  @override
  String get budgetCostliest => 'What cost the most in the last three months';

  @override
  String get budgetAdd => 'Add a limit';

  @override
  String get budgetNone => 'No limit runs in this period.';

  @override
  String get budgetPrevious => 'Previous period';

  @override
  String get budgetNext => 'Next period';

  @override
  String budgetSpan(String first, String last) {
    return '$first to $last';
  }

  @override
  String budgetSpanInside(String first, String last) {
    return 'from $first to $last';
  }

  @override
  String limitWillLeave(String name, String period, String amount) {
    return '$name, $period: $amount will be left';
  }

  @override
  String limitWillExceed(String name, String period, String amount) {
    return '$name, $period: $amount over the limit';
  }

  @override
  String limitsOver(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count other limits are exceeded',
      one: 'Another limit is exceeded',
    );
    return '$_temp0';
  }

  @override
  String get homeLimits => 'Limits to watch';

  @override
  String limitIsOver(String amount) {
    return '$amount over the limit';
  }

  @override
  String get budgetSee => 'See the budget';

  @override
  String budgetsOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'See $count other limits',
      one: 'See another limit',
    );
    return '$_temp0';
  }

  @override
  String budgetTotalOver(String amount) {
    return '$amount over the limits';
  }

  @override
  String budgetTotalLeft(String amount) {
    return '$amount left in the others';
  }

  @override
  String get budgetPastNone =>
      'The last six periods had no limit of their own.';

  @override
  String get budgetAllKept => 'Every limit was kept';

  @override
  String get budgetPast => 'The periods before';

  @override
  String budgetLeft(String amount) {
    return '$amount left';
  }

  @override
  String budgetExceeded(String amount) {
    return '$amount over';
  }

  @override
  String budgetSpent(String spent, String limit) {
    return 'Spent $spent, limit $limit';
  }

  @override
  String budgetCarried(String amount) {
    return 'Carried over: $amount';
  }

  @override
  String get budgetOnTrack => 'On track';

  @override
  String budgetRunsOut(String span, String day) {
    String _temp0 = intl.Intl.selectLogic(span, {
      'month': 'At this month’s pace, runs out on $day',
      'week': 'At this week’s pace, runs out on $day',
      'year': 'At this year’s pace, runs out on $day',
      'other': 'At this period’s pace, runs out on $day',
    });
    return '$_temp0';
  }

  @override
  String get budgetOver => 'Over the limit';

  @override
  String get budgetKept => 'Limit kept';

  @override
  String budgetYear(String year) {
    return 'Limits for the year $year';
  }

  @override
  String get budgetLater => 'Later';

  @override
  String budgetFrom(String day, String amount) {
    return 'From $day: $amount';
  }

  @override
  String budgetUntil(String day) {
    return 'Stops before $day';
  }

  @override
  String get budgetEstimated =>
      'Includes an estimate: a rate can still change it';

  @override
  String get budgetCounts =>
      'Only the part in this category counts, less what was paid back.';

  @override
  String get budgetNoEntry => 'No expense counts here so far';

  @override
  String get budgetPeriods => 'Periods';

  @override
  String budgetMonthly(int day) {
    String _temp0 = intl.Intl.pluralLogic(
      day,
      locale: localeName,
      other: 'Every month, from day $day',
      one: 'Every month, from the 1st',
    );
    return '$_temp0';
  }

  @override
  String budgetWeekly(String weekday) {
    return 'Every week, from $weekday';
  }

  @override
  String get budgetPayday => 'From payday to payday';

  @override
  String get paydayHelp =>
      'A period begins on each day this income is expected.';

  @override
  String get paydayHelpRare =>
      'This income does not come every month: a period begins each month, on the same day as it does.';

  @override
  String get paydayNone =>
      'The periods follow the dates of a regular income, and none is recorded.';

  @override
  String get paydayAdd => 'Add an income';

  @override
  String get paydayGap => 'Add an income first';

  @override
  String get paydayGone => 'Deleted: its dates go on';

  @override
  String get everyPeriod => 'Every period';

  @override
  String get seriesBudget => 'The periods of the budget follow this income.';

  @override
  String get seriesBudgetLength =>
      'The periods of the budget follow this income and change length. The limits keep their amounts: correct them afterwards if needed.';

  @override
  String budgetPeriodsNext(String day, String cycle) {
    return 'From $day: $cycle';
  }

  @override
  String cyclePlanned(String day) {
    return 'Planned from $day';
  }

  @override
  String get cycleKeep => 'Keep the current periods';

  @override
  String get cycleTakenBack => 'The planned change will not happen.';

  @override
  String cycleBegins(String day) {
    return 'Begins on $day';
  }

  @override
  String get cycleBefore =>
      'The periods before keep their limits; the last one ends the day before.';

  @override
  String get cycleAmounts => 'The proposed amounts';

  @override
  String get cycleAmountsHelp =>
      'Worked out in proportion. Tap an amount to correct it.';

  @override
  String get cycleSameAmounts => 'Each limit keeps its amount.';

  @override
  String cycleInstead(String amount, String before) {
    return '$amount instead of $before';
  }

  @override
  String limitInProportion(String day, String amount) {
    return 'In proportion from $day: $amount';
  }

  @override
  String get everyMonth => 'Every month';

  @override
  String get everyWeek => 'Every week';

  @override
  String get wholeYear => 'The year';

  @override
  String get budgetStartDay => 'First day';

  @override
  String get limitNew => 'New limit';

  @override
  String get limitEdit => 'Change the limit';

  @override
  String get limitCategory => 'Category';

  @override
  String get limitCategoryNone => 'Choose a category';

  @override
  String get limitAmount => 'Amount';

  @override
  String get limitAmountNone => 'Give an amount';

  @override
  String get limitFor => 'A limit for';

  @override
  String get limitFrom => 'From';

  @override
  String get limitCarry => 'At the end of the period';

  @override
  String get carryNone => 'The next one starts afresh';

  @override
  String get carrySurplus => 'What is left is added to the next one';

  @override
  String get carryBoth => 'What is left is added, what is over is taken off';

  @override
  String get limitCarryNext => 'A change here counts from the next period on.';

  @override
  String get limitCounts => 'What counts';

  @override
  String countsAccounts(String currency) {
    return 'What leaves your accounts in $currency';
  }

  @override
  String countsPrices(String currency) {
    return 'Prices in $currency, whatever the account';
  }

  @override
  String get limitStop => 'Remove this limit';

  @override
  String get limitStopHelp => 'The periods before keep theirs.';

  @override
  String get limitStopped => 'Limit removed';

  @override
  String get settingsBudgetsOut => 'Leave them out of the budgets';

  @override
  String get planningOwn => 'your own rate';

  @override
  String planningAverage(String source) {
    return 'average of the period, $source';
  }

  @override
  String get planningChoose => 'Choose a rate';

  @override
  String get planningBack => 'Back to the average';

  @override
  String planningNone(String currency) {
    return 'No rate is known: the limits in $currency are not counted.';
  }

  @override
  String get planningNote => 'Each limit still counts in its own currency.';

  @override
  String budgetTogether(String currency) {
    return 'This period’s limits in $currency';
  }

  @override
  String budgetLeftOutBefore(String amount) {
    return 'Carried over without $amount of occasional expenses';
  }

  @override
  String get planningOnlyOne =>
      'Only one currency can have your own rate: choosing another one replaces it.';

  @override
  String get limitReplaces => 'Also replaces what was planned for later.';

  @override
  String get limitLater => 'Another choice is planned for later.';

  @override
  String limitFirst(String cycle) {
    return '$cycle. The periods are changed on the Budgets page.';
  }

  @override
  String get mergeLimitsBody =>
      'Both have a limit. Which one stays? In the periods that are over, the two are added up.';

  @override
  String mergeLimitPeriod(String currency) {
    return '$currency, for each period';
  }

  @override
  String mergeLimitYear(String currency, String year) {
    return '$currency, for the year $year';
  }

  @override
  String mergeLimitLater(String currency, String day) {
    return '$currency, every period from $day';
  }

  @override
  String get mergeLimitSum => 'Both together';

  @override
  String mergeLimitStays(String into) {
    return 'The one of $into';
  }

  @override
  String get mergeLimitOther => 'Another amount';

  @override
  String mergeLimitRules(String into) {
    return 'What counts and what is carried over: as $into says.';
  }

  @override
  String categoryMergeInside(String from, String into) {
    return 'The limit of $from ends. $into keeps what it had: its limit, or none.';
  }

  @override
  String categoryMergeLimits(String from, String into) {
    return 'Where only $from has a limit, $into takes it over.';
  }

  @override
  String get firstOfMonth => '1';

  @override
  String get backupTitle => 'Backup';

  @override
  String get backupNever => 'No backup yet';

  @override
  String backupLast(String when) {
    return 'Last backup: $when';
  }

  @override
  String backupSize(String size) {
    return 'Size of the file: $size';
  }

  @override
  String dayAndTime(String day, String time) {
    return '$day at $time';
  }

  @override
  String kilobytes(int count) {
    return '$count KB';
  }

  @override
  String megabytes(String size) {
    return '$size MB';
  }

  @override
  String get backupDue =>
      'Your last backup is getting old, and you have written since.';

  @override
  String get backupNone => 'Your data is on this phone only. Back it up.';

  @override
  String backupUnfinished(String when) {
    return 'The backup begun on $when did not finish. If you had chosen a place, its file may be empty.';
  }

  @override
  String get backupWhat =>
      'All your data in one file, closed with a passphrase you choose. It also opens on another phone, with this app.';

  @override
  String get backupNow => 'Back up now';

  @override
  String get backupBlocked =>
      'No backup for now: a mistake in your data would go with it. Correct it first.';

  @override
  String get backupRemind => 'Remind me after';

  @override
  String get remindWeek => '1 week';

  @override
  String get remindMonth => '1 month';

  @override
  String get remindQuarter => '3 months';

  @override
  String get remindNever => 'Never';

  @override
  String get passphrase => 'Passphrase';

  @override
  String get passphraseAgain => 'The same one again';

  @override
  String get passphraseHelp =>
      'A few words you will remember, at least 12 characters. Nobody can find them for you: keep them somewhere other than this phone.';

  @override
  String passphraseMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more characters',
      one: '1 more character',
    );
    return '$_temp0';
  }

  @override
  String get passphraseWeak => 'Easy to guess';

  @override
  String get passphraseGood => 'Fairly hard to guess';

  @override
  String get passphraseStrong => 'Very hard to guess';

  @override
  String get passphraseSpace =>
      'It ends with a space. The space is part of it.';

  @override
  String get passphraseSpaceOff => 'Take the space off';

  @override
  String get passphraseShow => 'Show the passphrase';

  @override
  String get passphraseHide => 'Hide the passphrase';

  @override
  String get passphraseTooShort => 'More characters are needed';

  @override
  String get passphraseDiffers => 'The two passphrases differ';

  @override
  String get backupWhere => 'Choose where to save it';

  @override
  String get backupWorking => 'Preparing the backup…';

  @override
  String get backupSaved => 'Backup saved';

  @override
  String get backupNotSaved =>
      'The backup was not saved. If you were replacing a file, it may be damaged: make another backup before you count on it.';

  @override
  String get restoreTitle => 'Restore a backup';

  @override
  String get haveBackup => 'I have a backup';

  @override
  String get restorePassphrase => 'Passphrase of this backup';

  @override
  String get restoreOpen => 'Open the backup';

  @override
  String get restoreOpening => 'Opening the backup…';

  @override
  String restoreFound(String when, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Backup of $when: $count transactions.',
      one: 'Backup of $when: 1 transaction.',
      zero: 'Backup of $when: no transactions.',
    );
    return '$_temp0';
  }

  @override
  String restoreFoundUndated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This backup does not say its date. It has $count transactions.',
      one: 'This backup does not say its date. It has 1 transaction.',
      zero: 'This backup does not say its date. It has no transactions.',
    );
    return '$_temp0';
  }

  @override
  String restoreReplaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The backup will replace everything on this phone ($count transactions). What it does not contain will be lost.',
      one: 'The backup will replace everything on this phone (1 transaction). What it does not contain will be lost.',
      zero: 'The backup will replace everything on this phone. What it does not contain will be lost.',
    );
    return '$_temp0';
  }

  @override
  String get restoreErases =>
      'What is on this phone does not open. The backup will take its place, and the rest will be erased.';

  @override
  String get restoreAsk => 'Replace your data?';

  @override
  String get restoreReplace => 'Restore';

  @override
  String get restoreDo => 'Restore this backup';

  @override
  String get restoreWorking => 'Restoring…';

  @override
  String restored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your backup is back, with $count transactions.',
      one: 'Your backup is back, with 1 transaction.',
      zero: 'Your backup is back. It had no transactions.',
    );
    return '$_temp0';
  }

  @override
  String get restoredNot =>
      'The backup did not come back, and this phone is empty. Restore it again: your file has not changed.';

  @override
  String get backupIsNone => 'This file is not a backup of this app.';

  @override
  String get backupIsNewer =>
      'This backup comes from a newer version. Update the app, then try again.';

  @override
  String get backupStaysClosed =>
      'This passphrase does not open the backup. Check each letter, the capitals and the spaces.';

  @override
  String get backupIsDamaged =>
      'This backup is damaged: it cannot be restored. Nothing has changed on this phone.';

  @override
  String get backupNotRead =>
      'This file could not be read. Copy it to this phone, then try again.';

  @override
  String get backupTooLarge =>
      'This file is too large to be a backup of this app.';

  @override
  String get restoreBusy =>
      'Another task is using your data. Nothing has changed: try again in a moment.';

  @override
  String get restoreNoSpace =>
      'There is not enough room on this phone. Nothing has changed: free some, then try again.';

  @override
  String get restoreFailed =>
      'The restore did not work. Nothing has changed on this phone.';

  @override
  String healthRestore(String when) {
    return 'If correcting is not enough, you can restore a backup. The last one is of $when: what you have written since would be lost.';
  }

  @override
  String backupReady(String size) {
    return 'Your backup is ready: $size.';
  }

  @override
  String get backupReadyNext =>
      'Choose where to keep it. Anywhere other than this phone, it stays even if you lose the phone.';

  @override
  String get backupPrepare => 'Prepare the backup';

  @override
  String get backupKeeping => 'Saving…';

  @override
  String get backupNotMade =>
      'The backup could not be prepared. Nothing was saved.';

  @override
  String get recoveryErased =>
      'The data on this phone was erased, but the backup is not back yet. Try again, then restore it: your file has not changed.';

  @override
  String get recoveryStartedOver =>
      'Your old data was erased, as you asked. The new ledger does not open yet. Try again.';

  @override
  String get recoveryRestored =>
      'Your backup has replaced the data on this phone, but it does not open yet. Try again.';

  @override
  String get driveTitle => 'Google Drive';

  @override
  String get driveWhat =>
      'A backup goes to your Google Drive by itself when something changed. Your passphrase closes it before it leaves the phone: Google cannot read it. The app sees only its own files there.';

  @override
  String get driveConnect => 'Connect Google Drive';

  @override
  String get driveConnecting => 'Connecting to Google…';

  @override
  String driveAccount(String address) {
    return 'Account: $address';
  }

  @override
  String get driveNoPassphrase =>
      'A passphrase is missing: nothing goes without one.';

  @override
  String get driveChoosePassphrase => 'Choose a passphrase';

  @override
  String get driveOffHere =>
      'Automatic backups are off for the data on this phone. Choose how often they go.';

  @override
  String get driveOffShort =>
      'Automatic backups to Google Drive are off for this data.';

  @override
  String get driveNeverSent => 'Nothing sent yet';

  @override
  String driveLastSent(String when) {
    return 'Last sent: $when';
  }

  @override
  String get driveHowOften => 'A backup goes';

  @override
  String get driveDaily => 'Every day';

  @override
  String get driveWeekly => 'Every week';

  @override
  String get driveMonthly => 'Every month';

  @override
  String get driveNever => 'Never';

  @override
  String driveOnlyChanges(int count) {
    return 'Only when something changed. Google Drive keeps the last $count of this phone: older ones go to its trash.';
  }

  @override
  String get driveSendNow => 'Send now';

  @override
  String get driveSending => 'Sending to Google Drive…';

  @override
  String get driveSent => 'The backup is on your Google Drive.';

  @override
  String get driveEmpty =>
      'There is nothing to back up yet. The first one goes as soon as there is something.';

  @override
  String get driveBusy => 'One is already on its way.';

  @override
  String get driveLater =>
      'Google Drive does not answer for now. The app will try again by itself.';

  @override
  String get driveNoAnswer =>
      'Google Drive does not answer. Check your connection, then try again.';

  @override
  String get driveReconnect =>
      'Google asks you to connect again. Nothing goes until then.';

  @override
  String get driveFull =>
      'Your Google Drive is full. Nothing goes until you make room there.';

  @override
  String get driveRefused =>
      'Google Drive refused the last backup, or did not keep it as it was. The app will try again.';

  @override
  String get driveKeyLost =>
      'The phone no longer has your passphrase. Give it again: nothing goes until then.';

  @override
  String get driveLate =>
      'Nothing has reached Google Drive for too long, and a backup is due.';

  @override
  String get driveNotAllowed => 'Google did not give access. Nothing changed.';

  @override
  String get driveNotKept =>
      'The secure storage of the phone did not answer. Try again.';

  @override
  String get driveGone => 'This backup is no longer on your Google Drive.';

  @override
  String get driveOtherPassphrase => 'Change the passphrase';

  @override
  String get drivePassphraseHelp =>
      'It closes each backup that goes. The phone keeps the key made from it, never the passphrase: remember it, nobody can find it again. Without it, a backup no longer opens.';

  @override
  String get drivePassphraseOld =>
      'Backups already sent keep their former passphrase.';

  @override
  String get driveStart => 'Start the backups';

  @override
  String get driveList => 'See the backups';

  @override
  String get driveListEmpty => 'No backup of this app on this Google Drive.';

  @override
  String get driveListHelp => 'Tap a backup to restore it.';

  @override
  String driveFileFrom(String size, String phone) {
    return '$size, $phone';
  }

  @override
  String get driveDownloading => 'Receiving the backup…';

  @override
  String driveDelete(String when) {
    return 'Delete the backup of $when';
  }

  @override
  String get driveDeleteAsk => 'Delete this backup?';

  @override
  String driveDeleteBody(String when) {
    return 'The one of $when. It goes to the trash of Google Drive, which keeps it for 30 days.';
  }

  @override
  String get driveLastOne => 'It is the only one left: it is not deleted.';

  @override
  String get driveDisconnect => 'Disconnect';

  @override
  String get driveDisconnectAsk => 'Disconnect Google Drive?';

  @override
  String get driveDisconnectBody =>
      'Nothing more will go. Your backups stay on your Google Drive. To take back the access too: the settings of your Google account, then the connected apps.';

  @override
  String get restoreWhere => 'Where is your backup?';

  @override
  String get restoreFromFile => 'In a file';

  @override
  String get contactsDriveSends =>
      'What is sent: your backups, closed by your passphrase, with their date, the model of the phone and a number drawn at random for this install.';

  @override
  String get contactsDriveWhen =>
      'When: never before you connect Google Drive. Then as often as you chose, and at each action you ask for on the page of Google Drive or in the list of your backups.';

  @override
  String get contactsDriveWho =>
      'Google sees the address of your connection and the account you chose. Google’s services on the phone make the connection to this account.';

  @override
  String get driveWhatShort => 'Backups that go by themselves';

  @override
  String get driveWorking => 'One moment…';

  @override
  String get driveNoServices =>
      'Up-to-date Google Play services are needed on this phone to use Google Drive here.';

  @override
  String get driveNotDone =>
      'That did not work. Your data is intact: try again.';

  @override
  String get drivePassphraseKept =>
      'This passphrase will close the next backups.';

  @override
  String get hideAmounts => 'Hide the amounts';

  @override
  String get hideAmountsNote =>
      'An eye on the page, or a tap on an amount, shows them all. They are hidden again when you leave the app.';

  @override
  String get hideAmountsBlocks => 'While this is on, screenshots are blocked.';

  @override
  String get screenshotsAlwaysBlocked =>
      'On this version of Android, screenshots are always blocked: the same setting of the phone hides the app in the list of open apps.';

  @override
  String get showAmounts => 'Show the amounts';

  @override
  String get amountIsHidden => 'hidden amount';

  @override
  String get lockTitle => 'App lock';

  @override
  String get lockHello => 'Your PIN';

  @override
  String lockDigits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count digits',
      one: '1 digit',
      zero: 'No digit',
    );
    return '$_temp0';
  }

  @override
  String get lockOpen => 'Open';

  @override
  String get lockFinger => 'Fingerprint or face';

  @override
  String get lockFingerReason => 'To confirm that it is you';

  @override
  String get lockFingerNo => 'Type the PIN';

  @override
  String get lockWrong => 'That is not the right PIN.';

  @override
  String lockWaitSeconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Too many tries. Try again in $count seconds.',
      one: 'Too many tries. Try again in 1 second.',
    );
    return '$_temp0';
  }

  @override
  String lockWaitMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Too many tries. Try again in $count minutes.',
      one: 'Too many tries. Try again in 1 minute.',
    );
    return '$_temp0';
  }

  @override
  String get lockNotTried =>
      'This could not be checked. The phone may have no room left: free some, then try again.';

  @override
  String get lockForgotten => 'Forgotten PIN';

  @override
  String get lockForgottenFinger =>
      'Your fingerprint or your face is enough to choose another PIN.';

  @override
  String lockForgottenPassphrase(String when) {
    return 'The passphrase of your last backup, of $when, lets you choose another one.';
  }

  @override
  String get lockPassphraseWrong =>
      'That is not the passphrase of this backup. Check each letter, the capitals and the spaces.';

  @override
  String get lockChooseOther => 'Choose another PIN';

  @override
  String get lockForgottenErase =>
      'Otherwise the only way is to erase the app, then restore a backup whose passphrase you know, if you have one.';

  @override
  String get lockForgottenOnly =>
      'The only way is to erase the app, then restore a backup whose passphrase you know, if you have one.';

  @override
  String get eraseBackupFirst => 'Make a backup first';

  @override
  String get eraseDriveKeeps =>
      'The app knows of no backup of this data. If there are already some on Google Drive, they stay there. Each one opens only with its own passphrase.';

  @override
  String get eraseDriveAccess =>
      'The access given to Google Drive stays in your Google account. To remove it: the settings of that account, then the connected apps.';

  @override
  String get lockErase => 'Erase everything';

  @override
  String lockEraseLast(String when) {
    return 'Your last backup is of $when. What you have written since will be lost.';
  }

  @override
  String get lockEraseNone =>
      'The app knows of no backup of this data. Without one, everything will be lost.';

  @override
  String get lockEraseKeeps =>
      'Your backups kept in a file or on Google Drive stay where they are. Each one opens only with its own passphrase.';

  @override
  String get lockNotErased => 'Nothing could be erased. Try again.';

  @override
  String get recoveryNotErased =>
      'What you asked to erase is not all gone yet. Try again.';

  @override
  String get lockChoose => 'Choose a PIN';

  @override
  String get lockChooseHelp => '4 to 12 digits';

  @override
  String get lockAgain => 'The same one again';

  @override
  String get lockDiffers => 'The two PINs differ. Start again.';

  @override
  String get next => 'Continue';

  @override
  String get lockWhat =>
      'The app asks for your fingerprint, your face or a PIN when you come back. This lock closes the screen. Your data is always encrypted, with or without it.';

  @override
  String get lockForgottenSay =>
      'Forgotten PIN: the passphrase of your last backup lets you choose another one. Without it, the only way is to erase the app, then restore a backup whose passphrase you know.';

  @override
  String get lockForgottenSayFinger =>
      'Forgotten PIN: your fingerprint or your face, or the passphrase of your last backup, lets you choose another one. With neither, the only way is to erase the app, then restore a backup whose passphrase you know.';

  @override
  String get lockForgottenSayFingerOnly =>
      'Forgotten PIN: your fingerprint or your face lets you choose another one. Otherwise the only way is to erase the app, then restore a backup whose passphrase you know, if you have one.';

  @override
  String get lockForgottenSayNothing =>
      'Forgotten PIN: for now, the only way is to erase the app. The passphrase of a backup will let you choose another one.';

  @override
  String get lockNoBackup =>
      'You have no backup yet. It is better to begin there.';

  @override
  String get lockOldBackup =>
      'Your last backup cannot replace a forgotten PIN yet. A new one will.';

  @override
  String get lockFingerAsk => 'Also open with your fingerprint or your face?';

  @override
  String get lockFingerAskBody =>
      'The PIN is still asked for when the phone does not recognise you.';

  @override
  String get lockFingerYes => 'Yes';

  @override
  String get lockFingerLater => 'The PIN is enough';

  @override
  String get lockFingerNotAsked =>
      'The phone reads no fingerprint or face for now. Try again later, or once the phone was unlocked with its own code.';

  @override
  String get lockFingerNot =>
      'The phone did not recognise you: nothing changed.';

  @override
  String get lockWhen => 'Locks after';

  @override
  String get lockAtOnce => 'On leaving';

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
  String get lockOff => 'Take the lock off';

  @override
  String get lockOffDone => 'The lock is off.';

  @override
  String get lockOnDone => 'The app now locks.';

  @override
  String get lockChanged => 'Your new PIN is saved.';

  @override
  String get lockShots =>
      'The preview of recent apps never shows your data. Up to Android 12, this also blocks screenshots.';

  @override
  String get lockShotsPhone =>
      'The preview of recent apps never shows your data.';

  @override
  String get lockOffer => 'Lock the app';

  @override
  String insightUnusual(String amount, String day, String usual, int count) {
    return '$amount on $day, while you usually pay about $usual there, based on $count payments.';
  }

  @override
  String insightAgainThatDay(String amount, int count, String day) {
    return '$count payments of $amount on $day: one may have been typed or charged twice.';
  }

  @override
  String insightAgain(String amount, int count, String first, String last) {
    return '$count payments of $amount between $first and $last: one may have been typed or charged twice.';
  }

  @override
  String get insightSee => 'See the payments';

  @override
  String get insightSeeLimit => 'See the limit';

  @override
  String get insightNormal => 'This is normal';

  @override
  String get insightPutAway => 'Hide';

  @override
  String get insightSeeDates => 'See the dates';

  @override
  String get insightSeeSubscriptions => 'See the subscriptions';

  @override
  String insightSubscriptions(int count, String month, String year) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count subscriptions',
      one: '$count subscription',
    );
    return '$_temp0: $month a month, $year a year.';
  }

  @override
  String get insightsPrices => 'Prices that change';

  @override
  String get insightsPricesHelp =>
      'A bill or a subscription charged at another price than the agreed one.';

  @override
  String get insightsSubscriptions => 'Total of the subscriptions';

  @override
  String get insightsSubscriptionsHelp =>
      'What they cost in a month and in a year, once there are two.';

  @override
  String get insightsWeek => 'Payments soon';

  @override
  String insightsWeekHelp(int days) {
    return 'On the first page, what is due within $days days.';
  }

  @override
  String homeSoon(int days) {
    return 'Due within $days days';
  }

  @override
  String get homeSoonNone => 'Nothing due these days.';

  @override
  String homeSoonNext(int count, String name, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count payments. Next: $name, $day',
      one: '$name, $day',
    );
    return '$_temp0';
  }

  @override
  String subscriptionYear(String amount) {
    return '$amount a year';
  }

  @override
  String get subscriptionsNone => 'No subscription goes on.';

  @override
  String get insightHidden => 'This will not be pointed out again.';

  @override
  String get insightGone =>
      'There is nothing left to point out about these payments.';

  @override
  String get insightsChoose => 'What is pointed out';

  @override
  String get insightsLimits => 'Limits to watch';

  @override
  String get insightsLimitsHelp =>
      'A limit that is over, or that will be before its period ends.';

  @override
  String get insightsUnusual => 'Unusual amounts';

  @override
  String get insightsUnusualHelp =>
      'A payment much higher than usual at the same place. The app compares from the seventh payment on.';

  @override
  String get insightsAgain => 'Payments made twice';

  @override
  String get insightsAgainHelp =>
      'The same amount at the same place, two days apart at most.';

  @override
  String insightsHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count insights are hidden.',
      one: '$count insight is hidden.',
    );
    return '$_temp0';
  }

  @override
  String get insightsBringBack => 'Point them out again';

  @override
  String get homeInsightsSee => 'See the insights';

  @override
  String insightUsualHere(String amount) {
    return 'You usually pay about $amount there.';
  }

  @override
  String get firstSteps => 'To see what is coming';

  @override
  String get firstIncome => 'Your next income';

  @override
  String get firstIncomeWhy => 'Its amount and its date';

  @override
  String get firstBills => 'Your first bills';

  @override
  String get firstBillsWhy =>
      'Rent, phone, a subscription: three are enough to begin';

  @override
  String firstBillsSome(int count, int most) {
    return '$count of $most recorded';
  }

  @override
  String get firstStepsHidden => 'It is hidden.';

  @override
  String get firstStepsHide => 'Hide';

  @override
  String get seriesAdd => 'Add something that comes back';

  @override
  String get seriesNew => 'New bill or income';

  @override
  String get seriesEdit => 'Edit';

  @override
  String get seriesBill => 'Bill';

  @override
  String get seriesSubscription => 'Subscription';

  @override
  String get seriesBills => 'Bills';

  @override
  String get seriesSubscriptions => 'Subscriptions';

  @override
  String get seriesOver => 'Over';

  @override
  String get seriesUpcoming => 'Upcoming';

  @override
  String get seriesHistory => 'Past dates';

  @override
  String get seriesNothingDue => 'Nothing due in the coming weeks.';

  @override
  String get seriesMoreWeeks => 'See three months';

  @override
  String get seriesMoreDates => 'See more dates';

  @override
  String get seriesWaiting => 'Still open';

  @override
  String get seriesThisWeek => 'This week';

  @override
  String get seriesNextWeek => 'Next week';

  @override
  String seriesWeekOf(String day) {
    return 'Week of $day';
  }

  @override
  String seriesToPay(String amounts) {
    return 'To pay: $amounts';
  }

  @override
  String seriesToGet(String amounts) {
    return 'To receive: $amounts';
  }

  @override
  String get seriesOnce => 'Only once';

  @override
  String get seriesTwoWeeks => 'Every two weeks';

  @override
  String seriesMonths(int count) {
    return 'Every $count months';
  }

  @override
  String get seriesEveryYear => 'Every year';

  @override
  String seriesWeekly(int count, String days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count weeks, on $days',
      one: 'Every week, on $days',
    );
    return '$_temp0';
  }

  @override
  String seriesMonthly(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count months, on day $day',
      one: 'Every month, on day $day',
    );
    return '$_temp0';
  }

  @override
  String seriesLastDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count months, on the last day',
      one: 'Every month, on the last day',
    );
    return '$_temp0';
  }

  @override
  String seriesYearly(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count years, on $day',
      one: 'Every year, on $day',
    );
    return '$_temp0';
  }

  @override
  String get seriesPaid => 'Paid';

  @override
  String get seriesReceived => 'Received';

  @override
  String get seriesMoved => 'Done';

  @override
  String get seriesMissed => 'Missed';

  @override
  String get seriesNotReceived => 'Not received';

  @override
  String get seriesSkipped => 'Skipped';

  @override
  String get seriesSkip => 'Skip this one';

  @override
  String get seriesUnskip => 'Do not skip';

  @override
  String get seriesUnskipped => 'Expected again';

  @override
  String get seriesLink => 'Choose the transaction';

  @override
  String get seriesLinked => 'Transaction linked';

  @override
  String get seriesRefuse => 'It is not this payment';

  @override
  String get seriesRefused => 'Payment set aside';

  @override
  String get seriesSeeEntry => 'See the transaction';

  @override
  String get seriesSee => 'See all its dates';

  @override
  String get seriesWhich => 'Which transaction?';

  @override
  String get seriesNoneNear => 'No free transaction around that day.';

  @override
  String get seriesWhenPaid => 'Paid on which day?';

  @override
  String get seriesWhenReceived => 'Received on which day?';

  @override
  String get anotherDay => 'Another day…';

  @override
  String seriesStateOn(String state, String day) {
    return '$state on $day';
  }

  @override
  String get seriesVariableShort => 'amount varies';

  @override
  String get seriesAutopayShort => 'charged automatically';

  @override
  String seriesNext(String day) {
    return 'next on $day';
  }

  @override
  String seriesTrialUntil(String day) {
    return 'trial until $day';
  }

  @override
  String seriesTrialThen(String day, String price) {
    return 'Trial until $day, then $price';
  }

  @override
  String seriesCancelBefore(String day) {
    return 'cancel by $day';
  }

  @override
  String seriesCancelBeforeFull(String day) {
    return 'Last day to cancel: $day';
  }

  @override
  String get seriesNoNotice =>
      'The notice period is not filled in: the last day to cancel is unknown.';

  @override
  String seriesPlanned(String day) {
    return 'to be cancelled on $day';
  }

  @override
  String seriesPlannedFull(String day) {
    return 'You plan to cancel on: $day';
  }

  @override
  String seriesCommitted(String day) {
    return 'Committed until $day';
  }

  @override
  String seriesEnds(String day) {
    return 'Ends on $day';
  }

  @override
  String seriesEnded(String day) {
    return 'Ended on $day';
  }

  @override
  String get seriesAccountClosed => 'Account archived: nothing is expected';

  @override
  String seriesLater(String day, String price) {
    return 'From $day: $price';
  }

  @override
  String get seriesNewPrice => 'The price has changed';

  @override
  String seriesPriceMore(
    String before,
    String now,
    String share,
    String amount,
  ) {
    return '$before before, $now now ($share). Over a year, about $amount more.';
  }

  @override
  String seriesPriceLess(
    String before,
    String now,
    String share,
    String amount,
  ) {
    return '$before before, $now now ($share). Over a year, about $amount less.';
  }

  @override
  String percent(String number) {
    return '$number%';
  }

  @override
  String get seriesKeepPrice => 'Keep this price';

  @override
  String get seriesPriceKept => 'New price saved';

  @override
  String get seriesPriceUnwatched => 'The price is not watched';

  @override
  String get seriesPriceUnwatchedWhy =>
      'The currency it is billed in is not known: a difference can come from the exchange rate. Fill it in with its price to be told of a rise.';

  @override
  String seriesRateEffect(String share) {
    return 'exchange rate: $share';
  }

  @override
  String get seriesLeaving => 'Cancelling';

  @override
  String get seriesLeavingHelp =>
      'Keep here what you need to cancel when the time comes. The app knows no link: this one is yours.';

  @override
  String get seriesLeavingLink => 'Link';

  @override
  String get seriesLeavingNotesHelp => 'Customer number, steps to follow.';

  @override
  String get seriesLeavingNotes => 'Notes';

  @override
  String get seriesLeavingEdit => 'Link and notes';

  @override
  String get seriesCopyLink => 'Copy the link';

  @override
  String get seriesLinkCopied => 'Link copied';

  @override
  String get seriesPlanToLeave => 'I plan to cancel';

  @override
  String get seriesPlanKept => 'Plan saved';

  @override
  String get seriesPlanNoMore => 'I no longer plan to cancel';

  @override
  String get seriesPlanGone => 'Plan removed';

  @override
  String get seriesEnd => 'It is over';

  @override
  String get seriesLastDate => 'Nothing more after which day?';

  @override
  String get seriesEndKept => 'Ended';

  @override
  String get seriesEndNoMore => 'Go on after that date';

  @override
  String get seriesEndGone => 'It goes on.';

  @override
  String get seriesResume => 'Start again';

  @override
  String get seriesDelete => 'Delete it';

  @override
  String get seriesDeleted => 'Deleted. The payments stay.';

  @override
  String get seriesAdded => 'Added';

  @override
  String get seriesChanged => 'Changed';

  @override
  String get seriesMovedOn =>
      'Nothing was saved: it has changed meanwhile. Close, then start again.';

  @override
  String get undoTooLate => 'Too late to undo: something has changed since.';

  @override
  String get seriesWhoHelp => 'A name is enough, such as “Rent”.';

  @override
  String get seriesGapWho => 'Say who is paid';

  @override
  String get seriesGapFrom => 'Say who pays';

  @override
  String get seriesGapDay => 'Choose the next date';

  @override
  String get seriesChargedIn => 'Billed in';

  @override
  String get seriesPaidIn => 'Paid in';

  @override
  String get seriesVariable => 'The amount changes each time';

  @override
  String get seriesWhen => 'When?';

  @override
  String get seriesWhere => 'On which account?';

  @override
  String get seriesFromWhere => 'From';

  @override
  String get seriesToWhere => 'To';

  @override
  String get seriesNextDate => 'Next due date';

  @override
  String get seriesNextIn => 'Next payment';

  @override
  String seriesFromEntry(String day) {
    return 'Begins with this payment of $day';
  }

  @override
  String seriesFromLater(String day) {
    return 'First date expected: $day';
  }

  @override
  String get seriesLastDaySwitch => 'Always the last day of the month';

  @override
  String get seriesKeepOpen => 'Keep the open dates before it';

  @override
  String seriesSkipsLost(String days) {
    return 'Expected again, though you had skipped it: $days';
  }

  @override
  String get seriesWho => 'Who is paid?';

  @override
  String get seriesAutopay => 'Pays itself';

  @override
  String get seriesAutopayHelp => 'By direct debit: nothing to do on the day.';

  @override
  String get seriesNameHelp => 'To tell two contracts with the same one apart.';

  @override
  String get seriesUnknownCharge => 'Billed in another currency, unknown';

  @override
  String get seriesUnknownChargeHelp => 'The price will not be watched.';

  @override
  String get seriesTrial => 'Trial';

  @override
  String get seriesTrialEnd => 'End of the trial';

  @override
  String get seriesTrialPrice => 'Price during the trial';

  @override
  String get seriesTrialFree => 'Free';

  @override
  String get seriesNotice => 'Notice, in days';

  @override
  String get seriesNoticeHelp => 'Leave empty when you do not know.';

  @override
  String get seriesCommitment => 'End of the commitment';

  @override
  String get seriesNoDay => 'None';

  @override
  String seriesTakeAway(String what) {
    return 'Take away: $what';
  }

  @override
  String get seriesRepeat => 'It comes back';

  @override
  String get exportTitle => 'Export';

  @override
  String get exportHint => 'An Excel, CSV or JSON file, to read elsewhere';

  @override
  String get exportNotSealed =>
      'The file is not protected: whoever opens it can read all of it. The app keeps no copy.';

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
      'To open in a spreadsheet. One line for each transaction, or for each part of one that is split. To change phones, make a backup instead.';

  @override
  String get exportCsvNote =>
      'For another program. One line for each transaction, or for each part of one that is split. To change phones, make a backup instead.';

  @override
  String get exportJsonNote =>
      'All the data of the app, for another program. To change phones, make a backup instead.';

  @override
  String get exportEverything =>
      'Choose nothing below, and everything is in the file.';

  @override
  String get exportNoTransfers =>
      'Transfers have no category: they will not be in the file.';

  @override
  String get exportNoOpenings =>
      'The opening balances will not be in the file.';

  @override
  String get exportWorking => 'Preparing the file…';

  @override
  String get exportNothing => 'No transaction matches these choices.';

  @override
  String get exportLeft =>
      'The app was left while the file was being prepared. Nothing was saved.';

  @override
  String get exportNotMade => 'The file could not be prepared. Try again.';

  @override
  String get exportFailed =>
      'The file could not be saved. Try again, or choose another place.';

  @override
  String get exportDone => 'File saved';

  @override
  String get remindersTitle => 'Reminders';

  @override
  String reminderDue(String day) {
    return 'Due on $day.';
  }

  @override
  String reminderDueAmount(String day, String amount) {
    return 'Due on $day: $amount.';
  }

  @override
  String reminderCharged(String day) {
    return 'Charged on $day.';
  }

  @override
  String reminderChargedAmount(String day, String amount) {
    return 'Charged on $day: $amount.';
  }

  @override
  String reminderMoves(String day) {
    return 'To move on $day.';
  }

  @override
  String reminderMovesAmount(String day, String amount) {
    return 'To move on $day: $amount.';
  }

  @override
  String reminderMissed(String day) {
    return 'Expected on $day, not in your transactions.';
  }

  @override
  String reminderTrialEnds(String day) {
    return 'The trial ends on $day.';
  }

  @override
  String reminderLastDay(String day) {
    return 'Last day to cancel: $day.';
  }

  @override
  String reminderPlanned(String day) {
    return 'You planned to cancel by $day.';
  }

  @override
  String get reminderTomorrow => 'Tomorrow';

  @override
  String get reminderSkip => 'Skip';

  @override
  String get reminderPlan => 'I plan to cancel';

  @override
  String get reminderEnded => 'It is cancelled';

  @override
  String reminderPutOff(String day) {
    return 'Reminder put off to $day';
  }

  @override
  String get reminderLater => 'Remind me later';

  @override
  String get reminderGone =>
      'This reminder is about nothing any more: what was expected is deleted.';

  @override
  String get reminderHour => 'Time of the reminders';

  @override
  String reminderHourQuiet(String time) {
    return 'That is a quiet hour: they come at $time.';
  }

  @override
  String get quietHours => 'Quiet hours';

  @override
  String get quietHoursNote =>
      'A reminder that falls between these two times waits for the end.';

  @override
  String get quietFrom => 'From';

  @override
  String get quietTo => 'To';

  @override
  String get reminderAmounts => 'Show amounts';

  @override
  String get reminderAmountsNote =>
      'A reminder can be read without opening the app.';

  @override
  String get reminderAmountsHidden =>
      'As long as amounts are hidden in the app, reminders show none.';

  @override
  String get reminderKinds => 'What is announced';

  @override
  String get reminderKindDue => 'Expected payments';

  @override
  String get reminderKindDueNote => 'As chosen for each one';

  @override
  String get reminderKindMissed => 'Missing transactions';

  @override
  String get reminderKindMissedNote =>
      'When something expected is still not there';

  @override
  String get reminderKindTrial => 'Ends of trials';

  @override
  String get reminderKindTrialNote => 'Three days before, then the day before';

  @override
  String get reminderKindLastDay => 'Last days to cancel';

  @override
  String get reminderKindLastDayNote => 'A week before, then the day before';

  @override
  String get reminderKindPlanned => 'Planned cancellations';

  @override
  String get reminderKindPlannedNote => 'Three days before the day you chose';

  @override
  String get remindersNext => 'Next reminders';

  @override
  String remindersNone(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'No reminder is planned in the next $days days.',
      one: 'No reminder is planned before tomorrow.',
    );
    return '$_temp0';
  }

  @override
  String reminderAt(String day, String time) {
    return 'On $day at $time';
  }

  @override
  String get remindersRefused => 'Reminders are not shown';

  @override
  String get remindersRefusedWhy =>
      'The phone does not let the app show notifications. The next reminders are still listed on this page.';

  @override
  String get remindersAllow => 'Allow';

  @override
  String get remindersLate => 'A reminder can come late';

  @override
  String get remindersLateWhy =>
      'The phone picks the moment. For the exact time, allow alarms.';

  @override
  String get remindersAsk => 'Show the reminders?';

  @override
  String get remindersAskBody =>
      'The phone will ask whether the app can show notifications. They are only used for your reminders.';

  @override
  String get remindersAskYes => 'Continue';

  @override
  String get remindersAskLater => 'Later';

  @override
  String get seriesRemind => 'Remind me';

  @override
  String get seriesRemindCharge => 'The day before the charge';

  @override
  String get seriesRemindAgain =>
      'And again on the day itself, if nothing is done.';

  @override
  String seriesLead(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days before',
      one: 'The day before',
      zero: 'The same day',
    );
    return '$_temp0';
  }

  @override
  String seriesReminder(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Reminder $days days before',
      one: 'Reminder the day before',
      zero: 'Reminder on the day',
    );
    return '$_temp0';
  }

  @override
  String get seriesReminded => 'with a reminder';

  @override
  String get missedTitle => 'You may have missed';

  @override
  String get missedClose => 'Seen';

  @override
  String missedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count more',
      one: 'Show 1 more',
    );
    return '$_temp0';
  }

  @override
  String reminderPace(String span, String day) {
    String _temp0 = intl.Intl.selectLogic(span, {
      'month': 'At this month’s pace, the limit is reached on $day.',
      'week': 'At this week’s pace, the limit is reached on $day.',
      'year': 'At this year’s pace, the limit is reached on $day.',
      'other': 'At this period’s pace, the limit is reached on $day.',
    });
    return '$_temp0';
  }

  @override
  String get reminderKindPace => 'Limits used up too soon';

  @override
  String get reminderKindPaceNote =>
      'When a limit will not last until its period ends, once in each period';

  @override
  String safeTitle(String currency) {
    return '$currency: to spend';
  }

  @override
  String safeUntil(String day, String name) {
    return 'Until $day: $name';
  }

  @override
  String safeUntilToday(String name) {
    return '$name: planned today, not here yet';
  }

  @override
  String safeNoIncome(int days) {
    return 'No income planned. Counted over $days days';
  }

  @override
  String safePerDay(String amount) {
    return '$amount a day';
  }

  @override
  String safePerDayLeft(String amount, String left) {
    return '$amount a day, $left left today';
  }

  @override
  String safePerDayOver(String amount, String over) {
    return '$amount a day, $over over today';
  }

  @override
  String get safeCovered => 'What is planned is covered';

  @override
  String get safeNothing => 'Nothing to pay until then';

  @override
  String get safeCareful => 'Tight compared with your usual spending';

  @override
  String safeShort(String amount) {
    return '$amount short';
  }

  @override
  String safeHeld(String amount) {
    return '$amount in your accounts';
  }

  @override
  String safeUnknown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Without $count payments that have no rate',
      one: 'Without $count payment that has no rate',
    );
    return '$_temp0';
  }

  @override
  String get safeSee => 'See how';

  @override
  String get safeOnAccounts => 'In your accounts';

  @override
  String safeTaken(String day) {
    return 'Taken off until $day';
  }

  @override
  String get safeLate => 'late';

  @override
  String get safeReserve => 'Reserve';

  @override
  String get safeReserveHelp => 'Never counted in what can be spent';

  @override
  String get safeReserveAdd => 'Keep a reserve';

  @override
  String safeReserveAsk(String currency) {
    return 'Reserve in $currency';
  }

  @override
  String get safeReserveDone => 'Reserve saved';

  @override
  String get safeResult => 'To spend';

  @override
  String safeDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'For $days days, today included',
      one: 'For today',
    );
    return '$_temp0';
  }

  @override
  String get safeEachDay => 'A day';

  @override
  String get safeToday => 'Left today';

  @override
  String get safeTodayOver => 'Over today';

  @override
  String get safeNoRate => 'No rate, not taken off';

  @override
  String get safeLateIncome => 'Expected, not here yet, not counted';

  @override
  String get seriesCountedOn => 'I count on it';

  @override
  String get seriesCountedOnHelp =>
      'Switch it off for an uncertain income. It is then never counted in advance.';

  @override
  String safeTodaySpent(String amount) {
    return 'Spent today without being planned: $amount';
  }

  @override
  String horizonOn(String day) {
    return 'on $day';
  }

  @override
  String get horizonToday => 'today';

  @override
  String horizonLow(String amount, String day) {
    return 'Lowest point: $amount $day';
  }

  @override
  String horizonLowAfter(String amount, String day, String out) {
    return 'Lowest point: $amount $day, after $out';
  }

  @override
  String horizonLowBefore(String amount, String day, String income) {
    return 'Lowest point: $amount $day, before $income';
  }

  @override
  String horizonLowBetween(
    String amount,
    String day,
    String out,
    String income,
  ) {
    return 'Lowest point: $amount $day, after $out and before $income';
  }

  @override
  String horizonRange(String low, String high, int weeks) {
    return 'Typical range: $low to $high spent a week, from $weeks weeks';
  }

  @override
  String get horizonTypical => 'Typical range';

  @override
  String get horizonOther => 'Possible income, not counted';

  @override
  String get horizonNotCounted => 'not counted';

  @override
  String get horizonNoRate => 'no rate, not counted';

  @override
  String get horizonTouch => 'Touch a day on the chart to see it alone';

  @override
  String get horizonAllDays => 'See all days';

  @override
  String get horizonNothingThen => 'Nothing planned on that day';

  @override
  String horizonExpected(String amount) {
    return '$amount expected at the end of the day';
  }

  @override
  String horizonExpectedBetween(String amount, String low, String high) {
    return '$amount expected at the end of the day, between $low and $high';
  }

  @override
  String horizonShort(String amount) {
    return '$amount would be missing on that day';
  }

  @override
  String horizonUnderReserve(String amount) {
    return 'Less than your reserve of $amount';
  }

  @override
  String get horizonDearWeek =>
      'Enough if you spend as usual, not if you spend more';

  @override
  String get horizonClear => 'Enough for all that is planned';

  @override
  String shortfallTitle(String currency) {
    return '$currency: not enough money';
  }

  @override
  String shortfallMissing(String amount, String day) {
    return '$amount would be missing $day';
  }

  @override
  String shortfallSince(String day) {
    return 'Below zero $day, if nothing changes';
  }

  @override
  String get shortfallWhy => 'What leads to it';

  @override
  String get shortfallUsual => 'Usual spending';

  @override
  String shortfallUsualDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'For $days days',
      one: 'For $days day',
    );
    return '$_temp0';
  }

  @override
  String get shortfallLowest => 'Lowest point';

  @override
  String get shortfallHelp => 'What can help';

  @override
  String shortfallTransfer(String day) {
    return '$day · to skip or lower';
  }

  @override
  String shortfallMaybe(String day) {
    return '$day · possible income, not counted';
  }

  @override
  String shortfallLate(String day) {
    return '$day · expected, not here yet';
  }

  @override
  String get shortfallThen => 'Next income';

  @override
  String get shortfallSee => 'See what to do';

  @override
  String reminderShortfall(String day) {
    return 'Your accounts are expected to go below zero on $day.';
  }

  @override
  String get reminderKindShortfall => 'Not enough money';

  @override
  String horizonLearning(
    int weeks,
    int weeksNeeded,
    int purchases,
    int purchasesNeeded,
  ) {
    return 'Only what is planned: the app is learning your usual spending ($weeks of $weeksNeeded weeks, $purchases of $purchasesNeeded purchases)';
  }

  @override
  String get shortfallTouch =>
      'Touch a payment if it is already made, or to skip it';

  @override
  String get pocketGone =>
      'No open account in this currency is used for spending';

  @override
  String get settingsUsualOut => 'Leave them out of the usual spending';

  @override
  String shortfallConvertStays(String amount) {
    return '$amount stays in Tunisia';
  }

  @override
  String shortfallConvertReserve(String amount) {
    return 'Without the reserve of $amount';
  }

  @override
  String monthEndOnAccounts(String month) {
    return 'In your accounts at the end of $month';
  }

  @override
  String estimateBetween(String low, String high) {
    return 'Estimate, between $low and $high';
  }

  @override
  String get estimatePlanned => 'Estimate, with only what is planned';

  @override
  String yearAtPace(String year) {
    return 'Result of $year at the usual pace';
  }

  @override
  String yearIfKept(String year) {
    return 'Result of $year if the limits are kept';
  }

  @override
  String yearResult(String year) {
    return 'Result of $year';
  }

  @override
  String yearWaits(int count, int needed) {
    return 'Estimated after $needed full months: $count of $needed months';
  }

  @override
  String yearLearning(
    int weeks,
    int weeksNeeded,
    int purchases,
    int purchasesNeeded,
  ) {
    return 'The app is learning your usual spending: $weeks of $weeksNeeded weeks, $purchases of $purchasesNeeded purchases';
  }

  @override
  String yearSoFar(String day) {
    return 'Result since $day';
  }

  @override
  String yearOccasional(String amount) {
    return 'Of which occasional expenses: $amount. The estimate foresees no other.';
  }

  @override
  String get yearRecorded => 'Already written down for the days to come';

  @override
  String get yearIncome => 'Income to come';

  @override
  String get yearNoIncome => 'No income is counted until the end of the year';

  @override
  String get yearBills => 'Bills and subscriptions to come';

  @override
  String get yearLimits => 'Limits, spent in full';

  @override
  String get yearUsualOthers => 'Usual spending of the other categories';

  @override
  String yearUsualDays(int days, String low, String high) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '$days day',
    );
    return '$_temp0, a usual week between $low and $high';
  }

  @override
  String yearEnd(String day) {
    return 'Result on $day';
  }

  @override
  String yearDates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dates',
      one: '$count date',
    );
    return '$_temp0 until the end of the year';
  }

  @override
  String get yearNoRate => 'No rate, not counted';

  @override
  String get yearAbout =>
      'The estimate changes with each transaction and each bill.';

  @override
  String get yearGone =>
      'The app no longer knows enough to estimate this result';

  @override
  String get estimateOnly => 'Estimate';

  @override
  String get yearAtPaceHere => 'At the usual pace';

  @override
  String get yearIfKeptHere => 'If the limits are kept';

  @override
  String get affordTitle => 'Can I afford it?';

  @override
  String get affordOpen => 'Try a purchase';

  @override
  String get affordOpenHelp =>
      'See what it would change, without saving anything';

  @override
  String get affordHelp =>
      'Enter an amount: the app shows what this purchase would change. Nothing is saved.';

  @override
  String get affordDay => 'Day of the purchase';

  @override
  String get affordWith => 'Paid with';

  @override
  String get affordResult => 'With this purchase';

  @override
  String get affordWithout => 'Without this purchase';

  @override
  String affordBefore(String amount) {
    return '$amount without this purchase';
  }

  @override
  String get affordSame => 'Does not change: the purchase comes later';

  @override
  String affordLow(String day) {
    return 'Lowest point, $day';
  }

  @override
  String affordBeforeOn(String amount, String day) {
    return '$amount $day without this purchase';
  }

  @override
  String affordInto(String amount, String rate) {
    return 'About $amount, estimated at $rate';
  }

  @override
  String get affordNoRate =>
      'No rate is known between these two currencies: what the purchase would change cannot be worked out';

  @override
  String get affordTouch => 'Touch a day on the chart to compare the two lines';

  @override
  String get affordPlan => 'Plan this purchase';

  @override
  String get affordPlanHelp => 'It will be counted in the days ahead';

  @override
  String yearLateDates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dates that have passed',
      one: '$count date that has passed',
    );
    return '$_temp0';
  }

  @override
  String get affordEarlier => 'Day before';

  @override
  String get affordLater => 'Day after';

  @override
  String get accountOwner => 'Belongs to';

  @override
  String get accountOwnerMe => 'Me';

  @override
  String suggestTrial(String day, String price) {
    return 'The trial ends on $day, then costs $price.';
  }

  @override
  String suggestOverYear(String amount) {
    return 'About $amount over a year.';
  }

  @override
  String suggestCancelBy(String day, String price) {
    return '$day is the last day to cancel before it renews for $price.';
  }

  @override
  String suggestPutOff(String missing, String low, String amount, String day) {
    return 'About $missing would be missing on $low. A transfer of $amount is planned on $day.';
  }

  @override
  String suggestAwaited(String amount, String day) {
    return '$amount from $day has not come back yet.';
  }

  @override
  String suggestAwaitedAll(int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count amounts are',
      one: '$count amount is',
    );
    return '$_temp0 expected, $total in all.';
  }

  @override
  String suggestYearly(String price, String day, String each, int times) {
    return '$price is due on $day. Putting $each aside each month, $times times, covers it.';
  }

  @override
  String get suggestCancelled => 'I cancelled it';

  @override
  String get suggestKeep => 'Keep it';

  @override
  String get suggestCameBack => 'It came back';

  @override
  String get suggestSetAside => 'Set it aside';

  @override
  String get suggestMistake => 'It is a mistake';

  @override
  String get suggestAllRight => 'They are right';

  @override
  String get suggestLater => 'Not now';

  @override
  String suggestRemind(String day) {
    return 'Tell me on $day';
  }

  @override
  String get suggestTwoWeeks => 'In two weeks';

  @override
  String get suggestMore => 'More choices';

  @override
  String get suggestWhy => 'Why this suggestion?';

  @override
  String get suggestNotThisKind => 'Do not suggest this kind';

  @override
  String get suggestCopyLink => 'Copy the link to cancel';

  @override
  String get suggestNoted => 'Noted';

  @override
  String suggestQuietUntil(String day) {
    return 'Not suggested before $day';
  }

  @override
  String suggestMuted(String day) {
    return 'Three times no in a row: this kind is quiet until $day';
  }

  @override
  String get suggestKindOff => 'This kind will not be suggested any more.';

  @override
  String get suggestExpected => 'Expected back';

  @override
  String suggestEndsOn(String day) {
    return 'Ends on $day';
  }

  @override
  String suggestWhyTrial(int days) {
    return 'The app says so when a trial ends within $days days. The price is the one you wrote.';
  }

  @override
  String suggestWhyCancelBy(int days) {
    return 'You wrote that you mean to cancel, and the last day is within $days days. It comes from the notice or the commitment you typed.';
  }

  @override
  String get suggestWhyPrice => 'The last payment is above the agreed price.';

  @override
  String get suggestWhyPutOff =>
      'With the planned payments and your usual spending, the balance would go under zero. This transfer leaves before that. Skipping it changes this date only.';

  @override
  String get suggestWhyDoubled =>
      'The same amount went to the same place, two days apart at most. Saying it is a mistake notes that you expect this money: nobody is contacted.';

  @override
  String suggestWhyAwaited(int days) {
    return 'You wrote that you expect this money, and nothing came back for $days days.';
  }

  @override
  String get suggestWhyYearly =>
      'This charge comes seldom and is due in two to six months. Spreading it avoids one heavy month.';

  @override
  String get suggestSeeSeries => 'See the plan';

  @override
  String get suggestSeeEntry => 'See the transaction';

  @override
  String get suggestSeeShortfall => 'See what would be missing';

  @override
  String get insightsTrials => 'Trials that end';

  @override
  String get insightsTrialsHelp => 'Before a trial has to be paid for.';

  @override
  String get insightsCancelBy => 'Last days to cancel';

  @override
  String get insightsPutOff => 'Savings before a shortage';

  @override
  String get insightsPutOffHelp =>
      'A transfer to savings that leaves just before money is missing.';

  @override
  String get insightsAwaited => 'Money expected back';

  @override
  String insightsAwaitedHelp(int days) {
    return 'What was to come back, after $days days without anything.';
  }

  @override
  String get insightsYearly => 'Large charges to come';

  @override
  String get insightsYearlyHelp =>
      'What is due in two to six months, to be spread over them.';

  @override
  String get insightsBack => 'Cancellations without effect';

  @override
  String get insightsBackHelp => 'Something that ended and is charged again.';

  @override
  String insightsPausedUntil(String day) {
    return 'Quiet until $day';
  }

  @override
  String get insightsResume => 'Resume';

  @override
  String insightBack(String day) {
    return 'Ended on $day, but charged again since.';
  }

  @override
  String get savingsTitle => 'What your choices changed';

  @override
  String get savingsHelp =>
      'What you ended or paid less for, checked against your transactions.';

  @override
  String get savingsEmpty =>
      'When you end a subscription, pay less or follow a suggestion, the result is checked here against your own payments.';

  @override
  String get savingsTotal => 'Saved, checked';

  @override
  String get savingsNoneYet => 'Nothing checked yet.';

  @override
  String savingsEnded(String day) {
    return 'Ended on $day';
  }

  @override
  String savingsPrice(String day) {
    return 'Lower price since $day';
  }

  @override
  String savingsRefund(String day) {
    return 'Called a mistake on $day';
  }

  @override
  String savingsPendingUntil(String day) {
    return 'To be checked: no payment should come until $day.';
  }

  @override
  String get savingsPendingPrice => 'To be checked with the next payment.';

  @override
  String get savingsPendingRefund => 'The money has not come back yet.';

  @override
  String savingsDone(String amount) {
    return '$amount saved so far.';
  }

  @override
  String savingsDoneAbout(String amount) {
    return 'About $amount saved so far.';
  }

  @override
  String savingsRefunded(String amount) {
    return '$amount came back.';
  }

  @override
  String get savingsNotConfirmed => 'Not confirmed: a payment still came.';

  @override
  String savingsReversed(String day, String amount) {
    return 'Charged again on $day. Counted until then: $amount.';
  }

  @override
  String savingsEstimate(String amount) {
    return 'Estimate at the time: about $amount over a year.';
  }

  @override
  String seriesAsideUntil(String day) {
    return 'The last transfer is before $day. The plan ends there.';
  }

  @override
  String asideName(String name) {
    return 'Set aside for $name';
  }

  @override
  String get sharesTitle => 'Paid by two accounts';

  @override
  String sharesOther(String account) {
    return 'Paid by $account';
  }

  @override
  String sharesOf(String account, String amount) {
    return '$account: $amount';
  }

  @override
  String sharesAsk(String account) {
    return 'What $account pays';
  }

  @override
  String sharesAllFirst(String account) {
    return 'All from $account';
  }

  @override
  String get sharesByLimits => 'Follow the limits';

  @override
  String sharesAccount(String account) {
    return 'The rest from $account';
  }

  @override
  String limitWeekday(String account, String weekday) {
    return '$account does not work on ${weekday}s.';
  }

  @override
  String limitHoliday(String account) {
    return '$account does not work on public holidays.';
  }

  @override
  String limitDay(String amount, String account) {
    return '$amount left for that day on $account.';
  }

  @override
  String limitBalance(String amount, String account) {
    return '$amount left on $account in the app.';
  }

  @override
  String limitStopTitle(String account) {
    return '$account does not pay all of it';
  }

  @override
  String get limitPaidAnyway => 'It was really paid';

  @override
  String get limitChange => 'Change it';

  @override
  String limitedLeft(String amount) {
    return '$amount left today';
  }

  @override
  String get limitedWeekday => 'does not work today';

  @override
  String get limitedHoliday => 'does not work today, public holiday';

  @override
  String get countedApart => 'counted apart';

  @override
  String partOf(String amount) {
    return 'of $amount';
  }

  @override
  String get accountLimits => 'This account has limits';

  @override
  String get accountMealCard => 'Fill in for a French meal card';

  @override
  String get accountDayMost => 'Maximum per day';

  @override
  String get accountDayMostNone => 'None';

  @override
  String get accountClosedDays => 'Days it does not work';

  @override
  String accountHolidays(String country) {
    return 'Public holidays: $country';
  }

  @override
  String get accountBeyond => 'Beyond the limits';

  @override
  String get beyondStop => 'Stop me before it is saved';

  @override
  String get beyondRest => 'Take the rest from another account';

  @override
  String get beyondRestNone => 'No other account in this currency.';

  @override
  String get beyondRestAccount => 'Account that pays the rest';

  @override
  String beyondRestGone(String account) {
    return '$account can no longer pay the rest: the app stops you instead.';
  }

  @override
  String get gapRest => 'Choose the account for the rest';

  @override
  String get accountOnlyAt => 'Only at';

  @override
  String get accountOnlyAtHint => 'For instance, Amazon';

  @override
  String get accountBalanceUntil => 'Last day to use this balance';

  @override
  String get noLastDay => 'No last day';

  @override
  String validUntil(String day) {
    return 'valid until $day';
  }

  @override
  String get removeLastDay => 'Remove the last day';

  @override
  String leftUntil(String amount, String day) {
    return '$amount to use until $day';
  }

  @override
  String leftPassed(String amount) {
    return '$amount past its date';
  }

  @override
  String get notUsedInTime => 'Money not used in time';

  @override
  String arrivalGain(String amount) {
    return '$amount of it gained';
  }

  @override
  String get arrivalLess =>
      'This is less than what leaves. For a difference that the bank took, add a fee.';

  @override
  String get gapLess => 'The amount that arrived is too small';

  @override
  String get discountGained => 'Discount gained';

  @override
  String get reminderKindExpires => 'Money to use before a date';

  @override
  String onlyAtPlace(String place) {
    return 'usable only at: $place';
  }

  @override
  String get toCheckTitle => 'To check';

  @override
  String toCheckCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count amounts to check',
      one: '$count amount to check',
    );
    return '$_temp0';
  }

  @override
  String toCheckWithout(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Without $count amounts to check',
      one: 'Without $count amount to check',
    );
    return '$_temp0';
  }

  @override
  String checkRight(String amount) {
    return 'It is $amount';
  }

  @override
  String get checkReal => 'Give the exact amount';

  @override
  String get checkNotReceived => 'Not received yet';

  @override
  String get checkNotPaid => 'Not paid yet';

  @override
  String get checkAgain => 'Asked again tomorrow';

  @override
  String get checkMaybe => 'Is it this transaction?';

  @override
  String get checkYes => 'Yes, this one';

  @override
  String get checkNo => 'No, something else';

  @override
  String reminderCheck(String day) {
    return 'Expected on $day. What is the amount?';
  }

  @override
  String reminderCheckAmount(String day, String amount) {
    return 'Expected on $day, about $amount. What is the amount?';
  }

  @override
  String get reminderAmount => 'Give the amount';

  @override
  String get reminderKindCheck => 'Amounts to check';

  @override
  String get reminderKindCheckNote =>
      'On its day, when the amount changes each time';

  @override
  String get seriesUsualAmount => 'Usual amount';

  @override
  String get seriesEstimate => 'Count this amount from its day on';

  @override
  String get seriesEstimateHelp =>
      'It is in the balance, to check, until you answer. Otherwise nothing counts before that.';

  @override
  String get seriesLowest => 'Lowest amount';

  @override
  String get seriesHighest => 'Highest amount';

  @override
  String get seriesOptional => 'Optional';

  @override
  String get seriesCarefulHelp =>
      'What can be spent counts this one until the amount is checked.';

  @override
  String get seriesGapLowest => 'The lowest is below the usual amount';

  @override
  String get seriesGapHighest => 'The highest is above the usual amount';

  @override
  String get usualTitle => 'A closer usual amount';

  @override
  String usualSaid(int count, String now, String before) {
    return 'The last $count amounts are about $now. You count on $before.';
  }

  @override
  String usualKeep(String amount) {
    return 'Count on $amount';
  }

  @override
  String get usualKept => 'Usual amount changed';

  @override
  String get safeAdded => 'Added, to check';

  @override
  String get countedLowest => 'counted at its lowest';

  @override
  String get countedHighest => 'counted at its highest';

  @override
  String get insightsUsual => 'Usual amounts to look at again';

  @override
  String get insightsUsualHelp =>
      'A salary or a bill that has moved away from its usual amount';

  @override
  String get toCheckInside => 'to check';

  @override
  String pocketApart(String amount) {
    return 'Apart: $amount that only works in some places';
  }

  @override
  String get accountExpiry => 'Last day for what arrives';

  @override
  String get accountExpiryHelp =>
      'It applies to all that arrives on this account. The day of a single amount can still be changed.';

  @override
  String expiryEachYear(int years, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$day, $years years after',
      one: '$day, the next year',
      zero: '$day, the same year',
    );
    return '$_temp0';
  }

  @override
  String expiryEndOf(String month) {
    return 'end of $month';
  }

  @override
  String expiryAfterDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days after it arrives',
      one: '1 day after it arrives',
    );
    return '$_temp0';
  }

  @override
  String expiryAfterMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months after it arrives',
      one: '1 month after it arrives',
    );
    return '$_temp0';
  }

  @override
  String expiryAfterYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years after it arrives',
      one: '1 year after it arrives',
    );
    return '$_temp0';
  }

  @override
  String get expiryYearly => 'A day of the year';

  @override
  String get expiryAfter => 'Some time after it arrives';

  @override
  String get expiryDay => 'Which day';

  @override
  String get expirySameYear => 'The same year';

  @override
  String get expiryNextYear => 'The next year';

  @override
  String get expiryCount => 'How many';

  @override
  String get expiryDays => 'days';

  @override
  String get expiryMonths => 'months';

  @override
  String get expiryYears => 'years';

  @override
  String get expiryChoose => 'Choose';

  @override
  String expiryUndated(String amount) {
    return '$amount without a last day';
  }

  @override
  String get expiryDate => 'Give it a day';

  @override
  String get expiryDateAsk => 'Date what is already there?';

  @override
  String expiryDatePassed(String amount) {
    return 'With the new rule, the day of $amount would have passed: the app will ask what became of it.';
  }

  @override
  String get expiryDateNo => 'Leave it';

  @override
  String get expiryDated => 'Days added';

  @override
  String passedOn(String day) {
    return 'Expired on $day, to be confirmed';
  }

  @override
  String get passedAsk => 'What became of this money?';

  @override
  String passedKeptBefore(String amount) {
    return '$amount of it was already kept once. Check the real balance first.';
  }

  @override
  String passedKeptUntil(String day) {
    return 'Kept, until $day';
  }

  @override
  String get passedKeptOther => 'Kept, with another day';

  @override
  String get passedPart => 'Only a part was kept';

  @override
  String get passedPartAsk => 'Amount that was kept';

  @override
  String passedPartMost(String amount) {
    return 'Only $amount is left.';
  }

  @override
  String get passedUntilAsk => 'Until when?';

  @override
  String get passedRemoved => 'Lost: take it off the account';

  @override
  String get passedWeek => 'Ask again in a week';

  @override
  String get passedEntry => 'This transaction took it off';

  @override
  String passedDoneKept(String amount, String day) {
    return '$amount kept until $day';
  }

  @override
  String passedDoneRemoved(String amount) {
    return '$amount taken off the account';
  }

  @override
  String passedDoneLater(String day) {
    return 'The question comes back on $day';
  }

  @override
  String get passedDoneEntry => 'Transaction recognised';

  @override
  String get keptChange => 'Change the day';

  @override
  String get keptChanged => 'Day changed';

  @override
  String get keptForget => 'It was not kept after all';

  @override
  String get keptForgotten => 'The app will ask again';

  @override
  String tooMuchOff(String amount) {
    return '$amount too much was taken off: an earlier expense was added since';
  }

  @override
  String get tooMuchFix => 'Correct it';

  @override
  String get tooMuchFixed => 'Amount corrected';

  @override
  String reminderExpires(String day) {
    return 'Last day to use this money: $day. Use it, or check whether it can be kept after.';
  }

  @override
  String reminderExpiresAmount(String amount, String day) {
    return 'Last day to use $amount: $day. Use it, or check whether it can be kept after.';
  }

  @override
  String reminderPassed(String day) {
    return 'This money could be used until $day. What became of it?';
  }

  @override
  String get reminderKindExpiresNote =>
      'A month before, a week before, then the day after';

  @override
  String get gapLimits => 'Set at least one limit';

  @override
  String get passedSee => 'See the account';

  @override
  String expiryExample(String day) {
    return 'Received today: can be used until $day';
  }

  @override
  String expiryDateUndated(String amount) {
    return '$amount has no last day.';
  }

  @override
  String expiryDateRedated(String amount) {
    return '$amount has a day of the old rule.';
  }

  @override
  String reminderPassedAmount(String amount, String day) {
    return '$amount could be used until $day. What became of it?';
  }

  @override
  String get accountLimitsHelp =>
      'A maximum per day, days it does not work, one place where it works, or a last day.';

  @override
  String get passedChanged =>
      'Something has changed since: nothing was modified.';

  @override
  String get passedPartNone => 'No amount typed: nothing has changed.';

  @override
  String expiryRange(int most) {
    return 'Between 1 and $most';
  }

  @override
  String get reviewTitle => 'Your week';

  @override
  String get reviewOpen => 'Answer';

  @override
  String get reviewNone => 'No question this week.';

  @override
  String get reviewPurchases => 'Was it worth it?';

  @override
  String reviewPurchasesOf(String from, String to) {
    return 'Your largest purchases, from $from to $to';
  }

  @override
  String get reviewUses => 'Do you use it?';

  @override
  String reviewUsesOf(String month) {
    return 'Your subscriptions in $month';
  }

  @override
  String get reviewHelp =>
      'Your answers stay in the app. You can pass any question: it changes nothing.';

  @override
  String get reviewPass => 'Pass';

  @override
  String get reviewStop => 'Do not ask again';

  @override
  String get reviewNotAsked =>
      'The app will not ask about this subscription again';

  @override
  String reviewAMonth(String amount) {
    return '$amount a month';
  }

  @override
  String get worthIt => 'Yes';

  @override
  String get worthRegret => 'I regret it';

  @override
  String get useOften => 'Often';

  @override
  String get useSometimes => 'Sometimes';

  @override
  String get useNever => 'Never';

  @override
  String get useCount => 'A number of times';

  @override
  String get useCountTitle => 'How many times?';

  @override
  String get useCountField => 'Number';

  @override
  String get insightsReview => 'Your week';

  @override
  String get insightsReviewHelp =>
      'Each week, your largest purchases; each month, how much you use your subscriptions. Never a notification';

  @override
  String get seriesAskUse => 'Ask whether you use it';

  @override
  String get seriesAskUseHelp => 'Once a month, in “Your week”.';

  @override
  String suggestUnused(String first, String last, String price) {
    return 'You answered that you did not use it in $first or $last. Price: $price.';
  }

  @override
  String get suggestWhyUnused =>
      'The app proposes it when you answer “Never”, or zero, two months in a row.';

  @override
  String get worthOkay => 'Okay';

  @override
  String suggestWhyCancelUnused(int days) {
    return 'You answered that you did not use it, and the last day is within $days days. It comes from the notice or the commitment you typed.';
  }

  @override
  String get insightsCancelByHelp =>
      'For what you mean to cancel, or say you do not use, two weeks before.';

  @override
  String insightsUnusedPausedUntil(String day) {
    return 'Subscriptions you do not use: quiet until $day';
  }

  @override
  String insightRate(String price, String day, String now, String before) {
    return 'The price did not move: $price. On $day it cost $now instead of $before, because of the exchange rate.';
  }

  @override
  String insightConversionsMore(String amount) {
    return 'Cost: $amount against the reference rate';
  }

  @override
  String insightConversionsLess(String amount) {
    return 'Gain: $amount against the reference rate';
  }

  @override
  String get insightConversionsGone =>
      'There is nothing left to say of your conversions of the last days.';

  @override
  String insightNotCounted(String day) {
    return 'Not counted since $day: what is left is worked out, not checked.';
  }

  @override
  String get insightSeeConversions => 'See the conversions';

  @override
  String get insightSeeEntries => 'See the transactions';

  @override
  String get insightsCurrencies => 'Rates and conversions';

  @override
  String get insightsCurrenciesHelp =>
      'A price that did not move and costs more or less because of the rate, and what your conversions cost.';

  @override
  String get insightsMissing => 'What is missing';

  @override
  String get insightsMissingHelp =>
      'Transactions without a category, and cash that was not counted for long.';

  @override
  String insightConversions(int count, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conversions in $days days, fees included:',
      one: '$count conversion in $days days, fees included:',
    );
    return '$_temp0';
  }

  @override
  String insightConversionsUnknown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cost not known yet for $count others',
      one: 'Cost not known yet for $count other',
    );
    return '$_temp0';
  }

  @override
  String insightNoCategorySaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count transactions have no category: the limits of a category do not count them.',
      one:
          '$count transaction has no category: the limits of a category do not count it.',
    );
    return '$_temp0';
  }

  @override
  String get insightNoCategoryNone => 'All your transactions have a category.';

  @override
  String get reviewCostUnknown => 'cost not known yet, for want of a rate';

  @override
  String costBetter(String amount, String percent) {
    return 'Gain: $amount ($percent%)';
  }

  @override
  String costBetterAlone(String amount) {
    return 'Gain: $amount';
  }

  @override
  String costWithFeesBetter(String amount) {
    return 'With the fees, gain: $amount';
  }

  @override
  String budgetCarriedLess(String amount) {
    return 'Over the limit before, taken off: $amount';
  }

  @override
  String horizonTitle(String currency, int days) {
    return '$currency: the next $days days';
  }

  @override
  String horizonNothing(int days) {
    return 'Nothing planned in the next $days days';
  }

  @override
  String horizonSee(int days) {
    return 'see the next $days days';
  }

  @override
  String shortfallConvert(String amount, int days) {
    return 'Up to $amount to convert without running short in the $days days';
  }

  @override
  String shortfallClear(int days) {
    return 'Nothing will be missing in the next $days days';
  }

  @override
  String reminderKindShortfallNote(int days) {
    return 'When your accounts are expected to go below zero within $days days, only once';
  }

  @override
  String usualWhy(int count, int percent) {
    return 'It is the middle one of the last $count amounts. The app says so from three on, when it is at least $percent% away from the one you count on.';
  }

  @override
  String reviewWaits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions about your purchases and subscriptions',
      one: '$count question about your purchases or subscriptions',
    );
    return '$_temp0';
  }

  @override
  String reviewEach(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times: $amount each time',
      one: 'Once: $amount',
    );
    return '$_temp0';
  }

  @override
  String useTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times',
      one: 'Just once',
      zero: 'Not once',
    );
    return '$_temp0';
  }

  @override
  String get hijriNote =>
      'Hijri dates are calculated. The moon or an authority may say another day: you can then move the start of a month.';

  @override
  String get hijriMonths => 'The first day of each month';

  @override
  String get hijriNow => 'Current month';

  @override
  String hijriDate(String day, String month, String year) {
    return '$day $month $year';
  }

  @override
  String hijriMonthOf(String month, String year) {
    return '$month $year';
  }

  @override
  String get hijriEarlier => 'Earlier months';

  @override
  String get hijriLater => 'Later months';

  @override
  String hijriSooner(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days earlier',
      one: '$days day earlier',
    );
    return '$_temp0';
  }

  @override
  String hijriAfter(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days later',
      one: '$days day later',
    );
    return '$_temp0';
  }

  @override
  String hijriMoved(String shift) {
    return '$shift, moved by you';
  }

  @override
  String hijriFollows(String shift) {
    return '$shift, because of a nearby month that you moved';
  }

  @override
  String get hijriLeft => 'Left to the calculation';

  @override
  String get hijriNoRoom =>
      'Not possible: with the months you moved, one of them would not have 29 or 30 days';

  @override
  String get hijri1 => 'Muharram';

  @override
  String get hijri2 => 'Safar';

  @override
  String get hijri3 => 'Rabi al-Awwal';

  @override
  String get hijri4 => 'Rabi al-Thani';

  @override
  String get hijri5 => 'Jumada al-Ula';

  @override
  String get hijri6 => 'Jumada al-Thani';

  @override
  String get hijri7 => 'Rajab';

  @override
  String get hijri8 => 'Shaban';

  @override
  String get hijri9 => 'Ramadan';

  @override
  String get hijri10 => 'Shawwal';

  @override
  String get hijri11 => 'Dhu al-Qadah';

  @override
  String get hijri12 => 'Dhu al-Hijjah';

  @override
  String costWithFeesMore(String amount) {
    return 'With the fees, cost: $amount';
  }

  @override
  String get reminderLunar => 'A lunar year is complete';

  @override
  String reminderLunarBody(String day) {
    return 'It ends on $day. The detail is in the app.';
  }

  @override
  String get reminderKindLunar => 'End of the lunar year';

  @override
  String get reminderKindLunarNote =>
      'For zakat, once its accounts and its threshold are chosen. The reminder says neither its name nor any amount.';

  @override
  String get zakatTitle => 'Zakat';

  @override
  String get zakatNote =>
      'The app works from what you choose and type. It gives no religious ruling: schools do not all count the same things.';

  @override
  String zakatStep(int number) {
    return 'Step $number of 2';
  }

  @override
  String get zakatStepAccounts => 'Choose the accounts that count for zakat.';

  @override
  String get zakatStepThreshold =>
      'Type the threshold (nisab) given by the authority you follow. The app proposes none.';

  @override
  String get zakatChooseAccounts => 'Choose the accounts';

  @override
  String get zakatTypeThreshold => 'Type the threshold';

  @override
  String zakatStarted(String day) {
    return 'Year started on $day';
  }

  @override
  String zakatEnds(String day, String left) {
    return 'It is complete on $day, $left.';
  }

  @override
  String zakatLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'in $days days',
      one: 'in $days day',
    );
    return '$_temp0';
  }

  @override
  String get zakatBelow => 'Below the threshold';

  @override
  String zakatBelowBy(String amount) {
    return '$amount is missing to reach it. A year starts that day.';
  }

  @override
  String zakatFell(String day) {
    return 'On $day the total was below the threshold, and the year that ran stopped.';
  }

  @override
  String zakatBelowGoesOn(String amount) {
    return 'Today $amount is missing to reach the threshold. You chose that the year goes on: only the first day and the last one count.';
  }

  @override
  String get zakatUnknown => 'Total not known';

  @override
  String zakatNoRate(String currencies) {
    return 'No rate is known for $currencies: this total is not worked out.';
  }

  @override
  String zakatComplete(String day) {
    return 'Year complete on $day';
  }

  @override
  String zakatCompleteFrom(String day) {
    return 'It started on $day.';
  }

  @override
  String zakatDue(String total) {
    return '2.5% of $total';
  }

  @override
  String zakatDueNoRate(String currencies) {
    return 'Amount not known: no rate that day for $currencies.';
  }

  @override
  String zakatDueUnknown(String accounts) {
    return 'Amount not known: the balance of that day is not known for $accounts.';
  }

  @override
  String get zakatDayNotOver =>
      'The day is not over: this amount can still change. A trace can be kept from tomorrow on.';

  @override
  String get zakatKeep => 'Keep a record';

  @override
  String get zakatKept => 'Record kept. It will not change any more.';

  @override
  String get zakatSettled => 'Already settled';

  @override
  String get zakatToday => 'Today, estimated';

  @override
  String get zakatTotal => 'Total of what counts';

  @override
  String get zakatIfToday => 'If it were today: 2.5%';

  @override
  String get zakatThresholdNow => 'Threshold of today';

  @override
  String zakatEarlier(String day) {
    return 'Before $day, not every balance is known.';
  }

  @override
  String zakatDaysUnknown(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days have no rate: they neither start nor stop a year.',
      one: '$days day has no rate: it neither starts nor stops a year.',
    );
    return '$_temp0';
  }

  @override
  String zakatFirstThreshold(String day) {
    return 'The days before $day are compared with the first threshold typed.';
  }

  @override
  String zakatNoOpening(String accounts) {
    return 'First balance not given, counted from zero: $accounts.';
  }

  @override
  String get zakatCounts => 'What counts';

  @override
  String get zakatAdd => 'Add from outside the accounts';

  @override
  String get zakatAddNote =>
      'Gold, cash kept elsewhere, money lent, a debt to pay.';

  @override
  String zakatSince(String day) {
    return 'Since $day';
  }

  @override
  String zakatUntil(String from, String until) {
    return 'From $from to $until';
  }

  @override
  String get zakatOwed => 'Taken off';

  @override
  String get zakatOwned => 'Added to the total';

  @override
  String get zakatSettings => 'Your choice';

  @override
  String get zakatCountry => 'Country of the threshold';

  @override
  String zakatThresholdFrom(String day) {
    return 'Threshold from $day';
  }

  @override
  String get zakatAddThreshold => 'Add a threshold';

  @override
  String get zakatFirstDay => 'First day';

  @override
  String get zakatSource => 'Where from';

  @override
  String get zakatItem => 'Outside the accounts';

  @override
  String get zakatNewFrom => 'This amount counts from';

  @override
  String get zakatNewFromNote => 'The days before keep the old amount.';

  @override
  String get zakatStop => 'No longer counts';

  @override
  String zakatStopped(String name) {
    return '“$name” counted until yesterday.';
  }

  @override
  String get zakatDeleted => 'Deleted, for past days too.';

  @override
  String get zakatRule => 'Below the threshold during the year';

  @override
  String get zakatRuleAgain => 'The year stops';

  @override
  String get zakatRuleAgainNote => 'Another starts when the total is back.';

  @override
  String get zakatRuleEnds => 'The year goes on';

  @override
  String get zakatRuleEndsNote => 'Only the first day and the last one count.';

  @override
  String get zakatStart => 'Start of the year';

  @override
  String get zakatStartFound => 'Found by the calculation';

  @override
  String zakatStartTyped(String day) {
    return '$day, said by you';
  }

  @override
  String get zakatStartClear => 'Let the calculation find it';

  @override
  String get zakatRecords => 'Records kept';

  @override
  String zakatRecordOf(String day) {
    return '$day';
  }

  @override
  String zakatPaid(String day) {
    return 'Paid on $day';
  }

  @override
  String get zakatNotLinked => 'No payment linked';

  @override
  String get zakatLink => 'Link a payment';

  @override
  String get zakatUnlink => 'Unlink this payment';

  @override
  String get zakatLinkPick => 'Which transaction paid it?';

  @override
  String zakatLinkNone(String day) {
    return 'No expense since $day.';
  }

  @override
  String get zakatRecordDelete => 'Delete this record';

  @override
  String zakatSettledDone(String day) {
    return 'The year starts again from $day, with no record of what came before.';
  }

  @override
  String get zakatSettleAll => 'The years before it too?';

  @override
  String zakatSettleAllBody(String day) {
    return 'The year starts again from $day. The complete years before it, which are still waiting, will not be shown any more either.';
  }

  @override
  String zakatThresholdUnused(String country) {
    return '$country: does not apply';
  }

  @override
  String get zakatThresholdTaken => 'Replace the other threshold?';

  @override
  String zakatThresholdTakenBody(String day) {
    return 'A threshold of this country already starts on $day. This one takes its place.';
  }

  @override
  String get zakatThresholdReplace => 'Replace';

  @override
  String get zakatRecordDeleted => 'Record deleted.';

  @override
  String zakatMaybeEarlier(String day) {
    return 'The app does not know whether the threshold was already reached before $day: the year may have started earlier. If you know when, the day can be changed further down, in “Start of the year”.';
  }

  @override
  String safeWholeHorizon(String day) {
    return 'Counted until $day, with the income planned by then';
  }

  @override
  String get safeIncomeNoRate => 'Income that has no rate, not counted';

  @override
  String get homeInsights => 'Worth a check';

  @override
  String get seriesVariableHelp =>
      'Like electricity or a salary: give a usual amount.';

  @override
  String get reviewAnswered => 'Your answers can still be changed this week.';

  @override
  String get gapAccountName => 'Give the account a name';

  @override
  String get zakatGapLabel => 'Say what it is';

  @override
  String get safeMoves => 'Money expected from elsewhere, not counted';

  @override
  String safeLasts(String day) {
    return 'The amount a day counts until $day';
  }

  @override
  String get safeIncomeAdded => 'Planned income, at its lowest';

  @override
  String safeThen(String day) {
    return 'Also counted for the amount a day, until $day';
  }

  @override
  String safeThenLeft(int days) {
    return 'To divide over $days days';
  }

  @override
  String get safeTodayBack => 'Spent today, part of these days';

  @override
  String affordMayLack(String amount, String day) {
    return '$amount may be missing by $day';
  }

  @override
  String get entryMovedOn =>
      'Nothing was saved: this transaction has changed meanwhile. Close it, then open it again.';

  @override
  String get formMovedOn =>
      'Nothing was saved: this has changed meanwhile. Close the screen, then open it again.';

  @override
  String affordMayReserve(String amount, String day) {
    return 'Less than your reserve of $amount may be left by $day';
  }

  @override
  String safeDaySpent(String amount) {
    return 'Worked out with the $amount spent today';
  }

  @override
  String safeFromReserve(String amount, String reserve) {
    return 'Takes $amount out of your reserve of $reserve';
  }

  @override
  String safeShortReserve(String amount, String reserve) {
    return '$amount short, even with your reserve of $reserve';
  }

  @override
  String get safeCoveredKnown => 'What is counted is covered';

  @override
  String get horizonClearKnown => 'Enough for what is counted';

  @override
  String zakatRateOf(String currency) {
    return 'Type a rate: $currency';
  }

  @override
  String forgetSince(String day) {
    return 'The app has been learning since $day';
  }

  @override
  String reviewAnswerOf(String name, String answer) {
    return '$name: $answer';
  }

  @override
  String homeSoonLate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nothing else these days. $count payments are still open.',
      one: 'Nothing else these days. One payment is still open.',
      zero: 'Nothing due these days.',
    );
    return '$_temp0';
  }

  @override
  String get horizonDearWeekKnown =>
      'Enough for what is counted if you spend as usual, not if you spend more';

  @override
  String get budgetKeptKnown => 'Limits kept for what is counted';

  @override
  String get savingsNotYetLower =>
      'Not confirmed: no payment came at this price yet.';

  @override
  String get settingsMoney => 'Your money';

  @override
  String get settingsCurrencies => 'Currencies';

  @override
  String get settingsDates => 'Reminders and dates';

  @override
  String get settingsLearned => 'What the app learns';

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String get settingsData => 'Your data';

  @override
  String get settingsWeekStart => 'First day of the week';

  @override
  String settingsWeekStartNote(String day) {
    return '$day\nA weekly budget keeps its own.';
  }

  @override
  String get insightsQuiet => 'Nothing to point out for now.';

  @override
  String insightsLearning(
    int weeks,
    int weeksNeeded,
    int purchases,
    int purchasesNeeded,
  ) {
    return 'The app is learning your usual spending: $weeks of $weeksNeeded weeks, $purchases of $purchasesNeeded purchases.';
  }

  @override
  String insightsLearningIn(
    String currency,
    int weeks,
    int weeksNeeded,
    int purchases,
    int purchasesNeeded,
  ) {
    return 'The app is learning your usual spending in $currency: $weeks of $weeksNeeded weeks, $purchases of $purchasesNeeded purchases.';
  }

  @override
  String get calendarTitle => 'Pick a day';

  @override
  String seriesTwice(String payee) {
    return 'Payments to $payee are already in your usual spending: for some weeks, the days ahead may look tighter than they are.';
  }

  @override
  String limitAboveHeld(String account, String amount) {
    return 'It is more than what is left on $account in the app: $amount.';
  }

  @override
  String get receiptAdd => 'Add a receipt';

  @override
  String get receiptTake => 'Photograph the receipt';

  @override
  String get receiptTakeHint => 'The paper is found by itself';

  @override
  String get receiptNoCamera =>
      'The camera did not open. Choose a photo you already have.';

  @override
  String get receiptPick => 'A photo you already have';

  @override
  String get receiptPickHint => 'Or the screenshot of an app';

  @override
  String get receiptPrivate =>
      'Everything is read on this phone. Nothing is sent.';

  @override
  String get receiptWaiting => 'Waiting';

  @override
  String receiptOf(String day) {
    return 'Added: $day';
  }

  @override
  String get receiptOutline => 'Is the paper here?';

  @override
  String get receiptOutlineHint => 'Move a corner that is in the wrong place.';

  @override
  String get receiptTurn => 'Turn';

  @override
  String get receiptRead => 'Read this receipt';

  @override
  String get receiptRetake => 'Take the photo again';

  @override
  String get receiptRecut => 'Set the edges of the paper';

  @override
  String get cornerTopLeft => 'Top left corner';

  @override
  String get cornerTopRight => 'Top right corner';

  @override
  String get cornerBottomRight => 'Bottom right corner';

  @override
  String get cornerBottomLeft => 'Bottom left corner';

  @override
  String get cornerUp => 'Move up';

  @override
  String get cornerDown => 'Move down';

  @override
  String get cornerLeft => 'Move left';

  @override
  String get cornerRight => 'Move right';

  @override
  String get receiptTitle => 'Your receipt';

  @override
  String get receiptReading => 'Reading the receipt…';

  @override
  String get receiptNotOpened => 'This picture could not be opened.';

  @override
  String get receiptLocked =>
      'The phone did not give the key that protects your receipts. Try again.';

  @override
  String get receiptFailed => 'The receipt could not be kept. Try again.';

  @override
  String get receiptAgain => 'Try again';

  @override
  String get receiptPhotoHidden => 'Photo hidden with the amounts';

  @override
  String get receiptPhoto => 'Photo of the receipt';

  @override
  String get receiptEnlarge => 'Enlarge';

  @override
  String get receiptNoPhoto =>
      'The receipt could not be opened. What was read is here.';

  @override
  String get receiptUnread => 'This receipt could not be read. Type the total.';

  @override
  String get receiptNoTotal => 'The total was not found. Type it.';

  @override
  String get receiptCheckTotal =>
      'Compare the total with the receipt before you save.';

  @override
  String receiptCompletes(String amount) {
    return 'This payment is already in your transactions for $amount. It becomes the whole purchase.';
  }

  @override
  String get receiptAlready => 'Already in your transactions?';

  @override
  String receiptAlreadyAsk(String amount) {
    return 'This receipt of $amount looks like a payment you already have. Tap it to attach the receipt.';
  }

  @override
  String receiptAlreadySame(String payee, String amount, String day) {
    return '$payee, $amount, on $day: the same expense would be counted twice.';
  }

  @override
  String get receiptPart => 'part of the receipt';

  @override
  String get receiptOther => 'It is another expense';

  @override
  String get receiptAttached => 'Receipt attached to the transaction';

  @override
  String receiptAttachedOther(String printed, String paid) {
    return 'Receipt attached. It says $printed, the transaction $paid.';
  }

  @override
  String get receiptTwoWays =>
      'This receipt was paid in two ways. Which account for each?';

  @override
  String receiptWay(String label, String amount) {
    return '“$label”: $amount';
  }

  @override
  String get receiptWhichAccount => 'Which account?';

  @override
  String get receiptWaysKept => 'Your answer is kept for the next receipts.';

  @override
  String get receiptOneWay => 'All on one account';

  @override
  String get receiptSplitWays => 'Split between two accounts';

  @override
  String receiptGapWay(String label, String amount) {
    return 'Which account for “$label” ($amount)?';
  }

  @override
  String receiptLines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines read',
      one: '1 line read',
    );
    return '$_temp0';
  }

  @override
  String receiptLinesUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more could not be read.',
      one: 'One more could not be read.',
    );
    return '$_temp0';
  }

  @override
  String get receiptLinesHint => 'Tick those of another category.';

  @override
  String receiptMove(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Choose the category of these $count lines',
      one: 'Choose the category of this line',
    );
    return '$_temp0';
  }

  @override
  String get receiptOnlyDiscount =>
      'A discount alone is no expense. Tick the item it was given on too.';

  @override
  String receiptTooMuch(String sum, String total) {
    return 'These lines are worth $sum, more than the total of $total.';
  }

  @override
  String get receiptGapLines => 'Category of the ticked lines';

  @override
  String get receiptGapTooMuch => 'Ticked lines above the total';

  @override
  String receiptTax(String amount) {
    return 'VAT included: $amount.';
  }

  @override
  String receiptDuty(String amount) {
    return 'Stamp duty: $amount.';
  }

  @override
  String get receiptKeep => 'Keep the photo';

  @override
  String get receiptKept => 'Encrypted, on this phone.';

  @override
  String get receiptNotKept =>
      'The photo will be deleted once the expense is saved.';

  @override
  String get receiptDiscard => 'Throw this receipt away';

  @override
  String get receiptDiscardTitle => 'Throw this receipt away?';

  @override
  String get receiptDiscardBody =>
      'The receipt and what was read will be deleted.';

  @override
  String get hasReceipt => 'with receipt';

  @override
  String get settingsPhotos => 'Keep the photos and the PDFs of receipts';

  @override
  String get settingsPhotosNote =>
      'Encrypted, on this phone. Otherwise each one is deleted once the expense is saved.';

  @override
  String get receiptOne => 'Receipt';

  @override
  String get receiptSee => 'See the receipt and its lines';

  @override
  String get receiptPhotoGone => 'The photo or the PDF was not kept.';

  @override
  String get receiptNoLines => 'No line was read.';

  @override
  String get receiptDetach => 'Detach this receipt';

  @override
  String get receiptDetachTitle => 'Detach this receipt?';

  @override
  String get receiptDetachBody =>
      'The transaction does not change. The receipt goes back under “Add a receipt”.';

  @override
  String get receiptPhotoAway => 'The photo is not on this phone.';

  @override
  String get photosStay =>
      'The photos and the PDFs of the receipts are not in the file: they stay on this phone.';

  @override
  String budgetIn(String currency, String pace) {
    return 'In $currency: $pace';
  }

  @override
  String rateFar(String rate) {
    return 'Far from the known rate: $rate. Check it.';
  }

  @override
  String get receiptNoDay => 'The date was not found. Check the one proposed.';

  @override
  String receiptBothAsk(String payee, String amount, String day) {
    return '$payee, $amount, $day: is it the other part of this receipt?';
  }

  @override
  String get receiptBothYes => 'Yes, both';

  @override
  String get receiptBothNo => 'No';

  @override
  String get receiptAttachedBoth =>
      'Receipt attached. Both payments stay as they are.';

  @override
  String get receiptPhotoLost =>
      'The photo of a receipt did not arrive: the phone had closed the app. If you had taken or picked one, start again.';

  @override
  String get receiptTooLarge =>
      'This picture is too large to be read. Take a photo of the receipt with the app.';

  @override
  String get forWhom => 'For whom?';

  @override
  String forName(String name) {
    return 'For $name';
  }

  @override
  String get forNobody => 'Nobody in particular';

  @override
  String get personName => 'Name';

  @override
  String get addPerson => 'Choose this name';

  @override
  String get peopleTitle => 'For whom';

  @override
  String get peopleEmpty =>
      'No name yet. In an expense, tap “For whom?”: a child, a friend, yourself. You will see here what you paid for each one.';

  @override
  String get withoutName => 'No name';

  @override
  String changePerson(String name) {
    return 'Change $name';
  }

  @override
  String get removePerson => 'Remove this name';

  @override
  String removePersonTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String removePersonBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count transactions will no longer have this name. They stay in your spending.',
      one: '1 transaction will no longer have this name. It stays in your spending.',
      zero: 'No transaction has this name.',
    );
    return '$_temp0';
  }

  @override
  String get removeAction => 'Remove';

  @override
  String personMergeBody(String from, String into) {
    return 'Everything noted for $from will be for $into. This cannot be undone.';
  }

  @override
  String get paidForPart =>
      'A divided purchase counts here only for its part, without what was paid back.';

  @override
  String get gapEmptyPart => 'A part has no amount';

  @override
  String get receiptNoShop => 'The shop was not found. Type it.';

  @override
  String get receiptDiscountOwn => 'Follows the item above.';

  @override
  String get receiptDiscountWhole =>
      'Stays in the main category: its item is not certain.';

  @override
  String get receiptFile => 'A PDF file or an image';

  @override
  String get receiptFileHint => 'The receipt from the shop’s app';

  @override
  String get receiptFileNotOpened =>
      'This file could not be opened. Try with a photo or a screenshot.';

  @override
  String get receiptFileTooLarge =>
      'This file is too large: at most 10 MB for a PDF, 40 MB for an image.';

  @override
  String get receiptPdfLocked =>
      'This PDF asks for a password. Take a screenshot of it, then choose it here.';

  @override
  String get receiptAnother => 'Choose another receipt';

  @override
  String get receiptPdf => 'PDF of the receipt';

  @override
  String get receiptKeepPdf => 'Keep the PDF';

  @override
  String get receiptNotKeptPdf =>
      'The PDF will be deleted once the expense is saved.';

  @override
  String get receiptPdfAway => 'The PDF is not on this phone.';

  @override
  String get receiptKeptPdf => 'Encrypted and on this phone.';

  @override
  String get hijriTitle => 'Dates shown';

  @override
  String get datesBoth => 'Both';

  @override
  String get datesUsual => 'Normal only';

  @override
  String get datesHijri => 'Hijri only';

  @override
  String get datesHijriNote =>
      'Above the days of a list. A bill to come and the day picked for an entry keep the normal date, the one your bank uses.';

  @override
  String wordAndDate(String word, String date) {
    return '$word, $date';
  }

  @override
  String weekdayAndDate(String weekday, String date) {
    return '$weekday, $date';
  }

  @override
  String get receiptPdfNotShown => 'This PDF cannot be shown.';

  @override
  String get viewList => 'List';

  @override
  String get viewCalendar => 'Calendar';

  @override
  String get calendarPast => 'Until today';

  @override
  String get calendarComing => 'To come';

  @override
  String get calendarOther => 'Something else that day';

  @override
  String calendarRounded(String currency) {
    return 'Rounded, in $currency';
  }

  @override
  String calendarUntil(String day) {
    return 'What is planned is known until $day.';
  }

  @override
  String get calendarAdd => 'Add an expense on that day';

  @override
  String get calendarNoneThen => 'Nothing is recorded on that day';

  @override
  String calendarPlanned(String day) {
    return 'Planned: $day';
  }

  @override
  String get calendarToPay => 'Still to pay';

  @override
  String get calendarToCome => 'Still expected';

  @override
  String get calendarLaterOut => 'Money out already recorded for later';

  @override
  String get calendarLaterIn => 'Money in already recorded for later';

  @override
  String calendarSaidOut(String amount) {
    return 'money out $amount';
  }

  @override
  String calendarSaidIn(String amount) {
    return 'money in $amount';
  }

  @override
  String calendarSaidToPay(String amount) {
    return 'to pay $amount';
  }

  @override
  String calendarSaidToCome(String amount) {
    return 'expected $amount';
  }

  @override
  String get calendarSaidOther => 'and something else';

  @override
  String get calendarSaidNothing => 'nothing';

  @override
  String get calendarItalic => 'In italics: planned';

  @override
  String calendarWithoutRate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count planned amounts without a rate are not counted',
      one: 'One planned amount without a rate is not counted',
    );
    return '$_temp0';
  }

  @override
  String calendarNothingAhead(String month) {
    return 'Nothing planned in $month';
  }

  @override
  String draftBackOn(String day) {
    return 'What you were typing is back, on $day.';
  }

  @override
  String get hijriArabic => 'Hijri months in Arabic';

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
    return 'Nothing planned up to and including $day';
  }

  @override
  String get calendarNotKnown => 'Not known yet';

  @override
  String get calendarSaidUnknown => 'not known yet';

  @override
  String get hijriOnlyZakat => 'Then only the zakat page shows the Hijri date.';

  @override
  String get toReview => 'To review';

  @override
  String toReviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions to review',
      one: 'One transaction to review',
    );
    return '$_temp0';
  }

  @override
  String get toReviewNone => 'Nothing to review any more.';

  @override
  String get paidByCard => 'Paid by card';

  @override
  String get whichCard => 'Which card?';

  @override
  String get whichCardPlaces =>
      'The app does not know which shops take a card that only works in some places.';

  @override
  String get cardToUse => 'a card payment to make this month';

  @override
  String get cardToUseOr => 'a card payment or a withdrawal to make this month';

  @override
  String cardToUseCost(String what, String amount) {
    return '$what (otherwise $amount in fees)';
  }

  @override
  String paysThatDay(String amount) {
    return 'still pays $amount that day';
  }

  @override
  String get closedThatDay => 'does not work that day';

  @override
  String get closedThatHoliday => 'does not work that day, public holiday';

  @override
  String get spentThatDay => 'nothing left to spend that day';

  @override
  String get nothingOnIt => 'nothing left on it';

  @override
  String get neverPaidSuch => 'not used for this kind of purchase for a year';

  @override
  String get neverPaidThere => 'not used at this place for a year';

  @override
  String paysLess(String amount) {
    return 'can only pay $amount';
  }

  @override
  String get accountCardUse => 'Needs a card payment every month';

  @override
  String get accountCardUseHelp =>
      'A reminder on the 20th, then five days before the end of the month. Pay some days before the end: the bank may count the payment on the day it receives it.';

  @override
  String get accountCashCounts => 'A withdrawal counts too';

  @override
  String get accountCardFee => 'What a month without it costs';

  @override
  String get accountCardFeeUnknown => 'Not given';

  @override
  String cardUsedBy(String name, String day) {
    return 'Card payment of the month made: $name, $day';
  }

  @override
  String cardUsedCash(String day) {
    return 'Withdrawal of the month made on $day';
  }

  @override
  String get cardUsedSaid => 'Done this month, you said so';

  @override
  String get cardUsedAlready => 'Already done this month';

  @override
  String get cardUsedNot => 'Not done yet';

  @override
  String get cardAsk => 'By card or not?';

  @override
  String get cardYes => 'By card';

  @override
  String get cardNo => 'Not by card';

  @override
  String cardYesOf(String name, String amount) {
    return 'By card: $name, $amount';
  }

  @override
  String cardNoOf(String name, String amount) {
    return 'Not by card: $name, $amount';
  }

  @override
  String get cardSaidYes => 'Noted: paid by card';

  @override
  String get cardSaidNo => 'Noted: not by card';

  @override
  String get cardSaidDone => 'Noted: done this month';

  @override
  String reminderCardNone(String month) {
    return 'No card payment noted in $month.';
  }

  @override
  String reminderCardNoneOr(String month) {
    return 'No card payment or withdrawal noted in $month.';
  }

  @override
  String get reminderCardUnsure =>
      'Was one of the payments of the month by card?';

  @override
  String reminderCardCost(String amount) {
    return 'Otherwise, $amount in fees.';
  }

  @override
  String get reminderKindCard => 'Card to use every month';

  @override
  String paidByCardWhy(String account) {
    return '$account counts the card payments of the month.';
  }

  @override
  String get toReviewMark => 'to review';

  @override
  String get reminderKindCardNote =>
      'On the twentieth of the month, then a few days before its end, while no payment is noted';

  @override
  String get saveByCard => 'paid by card';

  @override
  String get saveNotByCard => 'not paid by card';

  @override
  String get kindLoan => 'Loan';

  @override
  String get loanGive => 'I give';

  @override
  String get loanReceive => 'I receive';

  @override
  String get loanGiveAsk => 'To whom?';

  @override
  String get loanReceiveAsk => 'From whom?';

  @override
  String loanTo(String name) {
    return 'To $name';
  }

  @override
  String loanFrom(String name) {
    return 'From $name';
  }

  @override
  String get gapPerson => 'Choose a person';

  @override
  String loanOwed(String side, String name, String amount) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'them': '$name owes you $amount',
      'you': 'You owe $name $amount',
      'other': 'Nothing is owed between you and $name',
    });
    return '$_temp0';
  }

  @override
  String loanBefore(String side, String name, String amount) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'them': 'Before: $name owes you $amount',
      'you': 'Before: you owe $name $amount',
      'other': 'Before: nothing is owed between you and $name',
    });
    return '$_temp0';
  }

  @override
  String loanAfter(String side, String name, String amount) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'them': 'After: $name owes you $amount',
      'you': 'After: you owe $name $amount',
      'other': 'After: nothing is owed between you and $name',
    });
    return '$_temp0';
  }

  @override
  String loanNow(String side, String name, String amount) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'them': '$name now owes you $amount',
      'you': 'You now owe $name $amount',
      'other': 'Nothing is now owed between you and $name',
    });
    return '$_temp0';
  }

  @override
  String loanWay(String way) {
    String _temp0 = intl.Intl.selectLogic(way, {
      'lent': 'lent',
      'cameBack': 'came back',
      'borrowed': 'borrowed',
      'other': 'given back',
    });
    return '$_temp0';
  }

  @override
  String get loanMade => 'This is a loan now';

  @override
  String get loanUnmade => 'This is not a loan any more';

  @override
  String get loanRefused => 'This entry cannot become a loan';

  @override
  String loanBar(String why) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'repayment':
          'This cannot be a loan: a repayment is linked to this entry.',
      'bill': 'This cannot be a loan: this entry pays a bill.',
      'covered': 'This cannot be a loan: another account paid a part of it.',
      'fee': 'This cannot be a loan: there is a fee.',
      'zakat': 'This cannot be a loan: this entry paid a zakat.',
      'counted': 'This cannot be a loan: it comes from a count of the cash.',
      'other':
          'This cannot be a loan: this is money whose last day has passed.',
    });
    return '$_temp0';
  }

  @override
  String get loansTitle => 'Lent and borrowed';

  @override
  String get loanNew => 'New loan';

  @override
  String get loansEmpty =>
      'Note here the money you lend or borrow, and what comes back';

  @override
  String get loansHelp =>
      'A loan is neither an expense nor an income. It only changes the balance of its account.';

  @override
  String loansOwedYou(String amount) {
    return 'You are owed $amount';
  }

  @override
  String loansYouOwe(String amount) {
    return 'You owe $amount';
  }

  @override
  String get loansNone => 'Nothing is owed';

  @override
  String loansSettled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people with nothing owed',
      one: '1 person with nothing owed',
    );
    return '$_temp0';
  }

  @override
  String loanSide(String side) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'them': 'owes you',
      'you': 'you owe them',
      'other': 'nothing owed',
    });
    return '$_temp0';
  }

  @override
  String loanGivenSum(String amount) {
    return 'given $amount';
  }

  @override
  String loanReceivedSum(String amount) {
    return 'received $amount';
  }

  @override
  String loanBeforeSum(String amount) {
    return 'owed before the app: $amount';
  }

  @override
  String loanExpected(String side, String name, String amount) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'them': 'With what is planned, $name will owe you $amount',
      'you': 'With what is planned, you will owe $name $amount',
      'other':
          'With what is planned, nothing will be owed between you and $name',
    });
    return '$_temp0';
  }

  @override
  String get loanSettle => 'All settled';

  @override
  String loanSettleAsk(String name) {
    return 'All settled with $name?';
  }

  @override
  String loanSettleBody(String side, String name, String amount) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'them':
          '$name will not owe you $amount any more. No account changes: it is neither an expense nor an income.',
      'other':
          'You will not owe $name $amount any more. No account changes: it is neither an expense nor an income.',
    });
    return '$_temp0';
  }

  @override
  String loanSettledNow(String name) {
    return 'Nothing is owed any more between you and $name';
  }

  @override
  String loanComing(String day) {
    return 'Something is planned on $day: nothing can be settled before.';
  }

  @override
  String get loanWasGift => 'It was a gift';

  @override
  String get loanGiftAsk => 'What was a gift';

  @override
  String loanGiftDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'They are gifts now',
      one: 'It is a gift now',
    );
    return '$_temp0';
  }

  @override
  String get loanGifts => 'Given as a gift';

  @override
  String get loanStart => 'Owed before the app';

  @override
  String get loanStartHelp =>
      'For what was lent or borrowed before you kept your accounts here. No account changes.';

  @override
  String get loanStartThem => 'I was owed';

  @override
  String get loanStartYou => 'I owed';

  @override
  String get loanStartWho => 'Person';

  @override
  String get loanStartAmount => 'Amount';

  @override
  String get loanStartDay => 'Day';

  @override
  String loanTakeBack(String what) {
    return 'Take back: $what';
  }

  @override
  String get loanTakenBack => 'Taken back';

  @override
  String get loanTrail => 'Details';

  @override
  String loanLine(String way) {
    String _temp0 = intl.Intl.selectLogic(way, {
      'lent': 'Lent',
      'cameBack': 'Came back',
      'borrowed': 'Borrowed',
      'givenBack': 'Given back',
      'start': 'Owed before the app',
      'other': 'Settled',
    });
    return '$_temp0';
  }

  @override
  String loanPair(String isBack, String day) {
    String _temp0 = intl.Intl.selectLogic(isBack, {
      'true': 'pays back the one of $day',
      'other': 'paid back on $day',
    });
    return '$_temp0';
  }

  @override
  String get loanGone => 'There is nothing here any more';

  @override
  String foundLoans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count loans or returns are not counted in the sum',
      one: '1 loan or return is not counted in the sum',
    );
    return '$_temp0';
  }

  @override
  String personInLoans(String name) {
    return '$name is in what you lent and borrowed: this name cannot be removed. You can change it.';
  }

  @override
  String get peopleHelp =>
      'What you noted for each person. Who owes money to whom is in “Lent and borrowed”, on the accounts page.';

  @override
  String get gapLoan => 'Choose a loan';

  @override
  String get loanStartDone => 'Written down';

  @override
  String loanGiftMonths(int count, String months) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'They will be expenses, each in its month: $months.',
      one: 'It will be an expense, on its day. This month changes: $months.',
    );
    return '$_temp0';
  }

  @override
  String get loanNoGift =>
      'A part of what was lent is owed no more: it is no whole gift any more. What is left can be settled.';

  @override
  String get loanGiftMany => 'They cannot all be gifts. Untick at least one.';

  @override
  String get eventsTitle => 'Events';

  @override
  String get eventsOpenHelp => 'A trip, a party, a move: what each one costs';

  @override
  String get eventsEmpty => 'No event yet';

  @override
  String get eventsHelp =>
      'An event keeps the expenses of a trip, a party or a move together, and says what it cost. It is proposed for the new expenses of its dates.';

  @override
  String get eventsNow => 'Going on';

  @override
  String get eventsAhead => 'To come';

  @override
  String get eventsOver => 'Over';

  @override
  String get eventNew => 'New event';

  @override
  String get eventChange => 'Change the event';

  @override
  String get eventDelete => 'Delete the event';

  @override
  String get eventDeleted => 'Event deleted. Its expenses stay.';

  @override
  String get eventSaved => 'Event saved';

  @override
  String get eventGone => 'This event is not here any more';

  @override
  String get eventTrip => 'Trip';

  @override
  String get eventParty => 'Party';

  @override
  String get eventMove => 'Move';

  @override
  String get eventOther => 'Other';

  @override
  String get eventName => 'Name';

  @override
  String get gapEventName => 'Give the event a name';

  @override
  String get eventFirst => 'First day';

  @override
  String get gapEventFirst => 'Choose the first day';

  @override
  String get eventLast => 'Last day';

  @override
  String get gapEventLast => 'Choose the last day';

  @override
  String get eventCurrency => 'Currency of the total';

  @override
  String get eventPlanned => 'Planned amount';

  @override
  String get eventPlannedNone => 'None';

  @override
  String get eventPlannedHelp =>
      'It is optional. It is not set aside: what you can spend takes no account of it.';

  @override
  String get eventPropose => 'Propose it for the expenses of its dates';

  @override
  String get eventProposeHelp =>
      'Turn it off for a party or a move during which everyday shopping goes on.';

  @override
  String eventDay(int day, int days) {
    return 'Day $day of $days';
  }

  @override
  String eventOf(String planned) {
    return 'out of $planned planned';
  }

  @override
  String get eventSpent => 'Spent';

  @override
  String get eventSpentAbout => 'Spent, about';

  @override
  String eventAbove(String amount) {
    return '$amount more than planned';
  }

  @override
  String eventLeftPerDay(String left, String perDay, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$left left, which is $perDay a day for $days days',
      one: '$left left for the last day',
    );
    return '$_temp0';
  }

  @override
  String eventComing(String amount) {
    return 'Still to come: $amount';
  }

  @override
  String get tickAll => 'Tick all';

  @override
  String get untickAll => 'Untick all';

  @override
  String get eventPaid => 'Paid in';

  @override
  String eventRate(String rate) {
    return 'at $rate';
  }

  @override
  String get eventRates => 'at several rates';

  @override
  String get eventWhere => 'Where it went';

  @override
  String get eventExpenses => 'Its expenses';

  @override
  String get eventNoExpense => 'No expense in this event';

  @override
  String get eventOutOfUsual => 'Leave out of what is usual';

  @override
  String get eventOutOfUsualHelp =>
      'Its expenses count apart, without changing their own mark.';

  @override
  String get eventAgain => 'Do a similar one again';

  @override
  String eventLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses of these dates are in no event',
      one: '1 expense of these dates is in no event',
    );
    return '$_temp0';
  }

  @override
  String get eventLeftOutHelp => 'Choose the ones to add';

  @override
  String get eventGather => 'Add expenses';

  @override
  String eventGatherHelp(String name) {
    return 'Tick what is a part of “$name”.';
  }

  @override
  String get eventIsOfIt => 'Is a part of the event';

  @override
  String eventAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count expenses',
      one: 'Add 1 expense',
    );
    return '$_temp0';
  }

  @override
  String get gapEventExpense => 'Tick at least one expense';

  @override
  String eventGathered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses added',
      one: '1 expense added',
      zero: 'Nothing changed',
    );
    return '$_temp0';
  }

  @override
  String get eventNoneLeftOut =>
      'Every expense of these dates is in an event already';

  @override
  String get eventIn => 'Event';

  @override
  String get eventProposed =>
      'Proposed because the date is in the event. Touch the cross to remove it.';

  @override
  String get insightsStays => 'A stay to keep together';

  @override
  String get insightsStaysHelp =>
      'Expenses close to each other in another currency than yours, which could be an event.';

  @override
  String insightStay(String currency, String day, int count) {
    return 'You have been paying in $currency since $day: $count expenses. Keep them together as an event?';
  }

  @override
  String insightStayOver(
    String currency,
    String first,
    String last,
    int count,
  ) {
    return 'You paid in $currency from $first to $last: $count expenses. Keep them together as an event?';
  }

  @override
  String get insightStayAction => 'Make the event';

  @override
  String saveInEvent(String name) {
    return 'in “$name”';
  }

  @override
  String get correctionWhy =>
      'Only corrects the balance of the account: neither spent nor earned. Choose a category if you know what it was.';

  @override
  String formerSaid(String what) {
    return 'In the other app: $what';
  }

  @override
  String get monthUnexplained => 'Not explained';

  @override
  String foundCorrections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count balance corrections are not counted in the sum',
      one: '1 balance correction is not counted in the sum',
    );
    return '$_temp0';
  }

  @override
  String get movingTitle => 'Come from another app';

  @override
  String get movingNote => 'Your history of Money Manager';

  @override
  String get movingHow =>
      'In Money Manager, open the backup in the settings and keep the file on this phone. Its name ends in .mmbak.';

  @override
  String get movingPick => 'Choose the file';

  @override
  String get movingPickOther => 'Choose another file';

  @override
  String get movingKept =>
      'Your answers of last time are kept: they come back with the file.';

  @override
  String get movingReading => 'Reading the file…';

  @override
  String get movingNoOwner => 'Add your first account first.';

  @override
  String get movingOther => 'This file is not a backup of Money Manager.';

  @override
  String get movingTooLarge => 'This file is too large to be read.';

  @override
  String get movingBroken =>
      'This file is damaged. Make the backup again in Money Manager.';

  @override
  String get movingTooSlow => 'This file takes too long to read.';

  @override
  String get movingNotRead => 'The phone did not give this file.';

  @override
  String movingPeriod(int count, String first, String last) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString lines',
      one: 'One line',
    );
    return '$_temp0, from $first to $last';
  }

  @override
  String get movingHubHelp =>
      'Everything has an answer already. Open what you want to change.';

  @override
  String movingLooks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count to look at',
      one: 'One to look at',
      zero: 'Nothing to look at',
    );
    return '$_temp0';
  }

  @override
  String movingChosen(int chosen, int count) {
    return '$chosen of $count';
  }

  @override
  String movingAccountIs(String name) {
    return 'Your account “$name”';
  }

  @override
  String get movingAccountNew => 'New account';

  @override
  String get movingAccountsHelp =>
      'An account of the same name and currency is the same one. What the file says takes the place of what you put on it here.';

  @override
  String get movingLookFirst => 'To look at first';

  @override
  String get movingAllSeen => 'All of it is right';

  @override
  String movingToNew(String name) {
    return 'New category: $name';
  }

  @override
  String get movingToMine => 'One of my categories';

  @override
  String get movingToLoans => 'Loans';

  @override
  String movingToSomeone(String name) {
    return 'Spent for $name';
  }

  @override
  String get movingToSomebody => 'Spent for somebody';

  @override
  String get movingToCorrection => 'Correction of a balance';

  @override
  String get movingLikeCategory => 'As the whole category';

  @override
  String get movingTextsHelp => 'Touch a text to send it elsewhere.';

  @override
  String get movingNoText => 'No text';

  @override
  String get movingOut => 'Spending';

  @override
  String get movingIn => 'Income';

  @override
  String get movingPeopleHelp =>
      'A loan is neither spending nor income. Everybody is settled, save those you mark as still owed.';

  @override
  String movingAlike(String one, String other) {
    return '$one and $other: the same person?';
  }

  @override
  String get movingSame => 'The same';

  @override
  String get movingTwo => 'Two people';

  @override
  String get movingWho => 'With whom?';

  @override
  String get movingStillOwed => 'Still owed';

  @override
  String get movingSettled => 'Settled';

  @override
  String get movingPartSettled => 'A part is settled already';

  @override
  String get movingPartSettledMore =>
      'A part is settled. Touch here to count it too.';

  @override
  String get movingRename => 'Change the name';

  @override
  String get movingPersonHere =>
      'This person is here already. Change their name in “For whom”, and it changes here too.';

  @override
  String get movingPeopleHere =>
      'Several of these people are here already. Make them one in “For whom” first.';

  @override
  String get movingSomebody => 'Somebody';

  @override
  String get movingNobody => 'No loan in this file.';

  @override
  String get movingGifts => 'Gifts';

  @override
  String get movingGiftsHelp =>
      'Tick what was a gift and no loan. A gift received is income, one given is spending.';

  @override
  String get movingGiftsHelpClean =>
      'What is ticked was a gift and no loan: it is not counted in what is owed.';

  @override
  String get movingGiftsLeft =>
      'A gift on an account that you do not bring in is written nowhere: it is not counted in what is owed, and that is all.';

  @override
  String get movingEvents => 'Events';

  @override
  String get movingEventsHelp =>
      'Tick what becomes an event: what it cost stays in its categories and is counted apart.';

  @override
  String movingSpan(String first, String last) {
    return '$first – $last';
  }

  @override
  String get movingDoubles => 'Possible doubles';

  @override
  String get movingDoublesHelp =>
      'Tick what is there twice: the balance does not change, but it is no longer counted as spent or received.';

  @override
  String get movingDoubleSame => 'The same line twice';

  @override
  String get movingDoubleMoved => 'Also a transfer between your accounts';

  @override
  String get movingRepeats => 'What comes back';

  @override
  String get movingRepeatsHelp =>
      'Tick what goes on. The rest will not be expected.';

  @override
  String get movingRepeatHere => 'You have it here already';

  @override
  String get movingRepeatPace =>
      'Its pace is not known: add it yourself afterwards.';

  @override
  String get movingRepeatOther =>
      'It could not be read: add it yourself afterwards.';

  @override
  String get movingHabits => 'Your habits';

  @override
  String movingHabitsSince(String day) {
    return 'Learned since $day';
  }

  @override
  String get movingHabitsAll => 'Learned from the whole history';

  @override
  String get movingHabitsHelp =>
      'What is older stays in the history, but says nothing of what you usually spend: before a move, for example.';

  @override
  String get movingHabitsPick => 'Choose the day';

  @override
  String get movingLeftOut => 'What stays out';

  @override
  String get movingLeftNone => 'Everything comes: nothing stays out.';

  @override
  String get movingLeftZero => 'Amount of zero';

  @override
  String get movingLeftToCome => 'Not there yet';

  @override
  String get movingLeftSame => 'Transfer from an account to itself';

  @override
  String get movingLeftSide => 'Transfer whose other account is missing';

  @override
  String get movingLeftUnread => 'Line that could not be read';

  @override
  String get movingLeftLarge => 'Amount too large';

  @override
  String get movingCheck => 'Check';

  @override
  String get movingCheckTitle => 'Before the import';

  @override
  String get movingCheckAgain =>
      'Your data changed in between. Check again, then import.';

  @override
  String movingCounted(String amount) {
    return 'Corrected by $amount';
  }

  @override
  String get movingNotInFile =>
      'Not in the file: goes back to its opening balance';

  @override
  String get movingAsFile => 'As in the file';

  @override
  String get movingHere => 'What you put here';

  @override
  String get movingHereNone => 'No entry here: nothing will be taken out.';

  @override
  String movingHereGoes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString entries here will be taken out: Money Manager is right.',
      one: 'One entry here will be taken out: Money Manager is right.',
    );
    return '$_temp0';
  }

  @override
  String get movingHereOnce =>
      'Also in the file: receipts and names go to the line of the file.';

  @override
  String get movingHereSeveral =>
      'Several lines of the file look the same: nothing goes to them.';

  @override
  String get movingHereNever =>
      'Not in the file: add them there first, or put them back afterwards.';

  @override
  String movingLoses(String what) {
    return 'Loses: $what';
  }

  @override
  String get movingLossRating => 'your rating';

  @override
  String get movingLossZakat => 'its link with the zakat';

  @override
  String get movingLossCover => 'its part paid by another account';

  @override
  String get movingLossFee => 'its fee';

  @override
  String get movingLossRepayment => 'its repayment';

  @override
  String get movingLossReceipt => 'its receipt';

  @override
  String get movingBackupFirst => 'Make a backup first';

  @override
  String get movingBackupWhy =>
      'Keep a backup of this phone before: it is the safest way back.';

  @override
  String get movingDo => 'Import';

  @override
  String get movingAsk => 'Import the whole history?';

  @override
  String movingAskBody(int rows) {
    final intl.NumberFormat rowsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String rowsString = rowsNumberFormat.format(rows);

    String _temp0 = intl.Intl.pluralLogic(
      rows,
      locale: localeName,
      other: '$rowsString entries come',
      one: 'One entry comes',
      zero: 'No entry comes',
    );
    return '$_temp0 from the file.';
  }

  @override
  String movingWorking(int done, int all) {
    return '$done entries of $all';
  }

  @override
  String get movingChecking => 'Checking the balances…';

  @override
  String get movingThere =>
      'A history is imported already. Undo it before you import another.';

  @override
  String get movingFailed => 'Nothing was imported. Try again.';

  @override
  String movingDone(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString entries imported',
      one: 'One entry imported',
      zero: 'No entry imported',
    );
    return '$_temp0';
  }

  @override
  String movingDoneFrom(String name, String day) {
    return '$name, imported on $day';
  }

  @override
  String movingDoneOf(String first, String last) {
    return 'From $first to $last';
  }

  @override
  String movingDoneNew(int accounts, int categories) {
    String _temp0 = intl.Intl.pluralLogic(
      accounts,
      locale: localeName,
      other: '$accounts new accounts',
      one: 'One new account',
      zero: 'No new account',
    );
    String _temp1 = intl.Intl.pluralLogic(
      categories,
      locale: localeName,
      other: '$categories new categories',
      one: 'one new category',
      zero: 'no new category',
    );
    return '$_temp0 and $_temp1';
  }

  @override
  String movingDoneOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString lines stayed out',
      one: 'One line stayed out',
      zero: 'Nothing stayed out',
    );
    return '$_temp0';
  }

  @override
  String get movingDoneHelp =>
      'For two weeks, write in both apps and compare the balances. If they are equal, you can leave the other one.';

  @override
  String get movingTaken => 'What was taken out of here';

  @override
  String get movingTakenHelp =>
      'Touch an entry to put it back: the balance changes with it.';

  @override
  String get movingBack => 'Put this entry back?';

  @override
  String get movingBackBody =>
      'The balance of its account changes by as much: it is no longer the one of Money Manager.';

  @override
  String get movingBackDo => 'Put back';

  @override
  String get movingBackDone => 'Entry put back';

  @override
  String get movingUndo => 'Undo the import';

  @override
  String get movingUndoAsk => 'Undo the whole import?';

  @override
  String get movingUndoBody =>
      'What came from the file goes, with what you changed in it since. What was taken out comes back. What you added since stays.';

  @override
  String get movingUndoing => 'Undoing the import…';

  @override
  String get movingUndone => 'The import is undone';

  @override
  String get movingHeld =>
      'A statement imported later rests on this history. Undo that statement first.';

  @override
  String get movingUndoFailed => 'Nothing was undone. Try again.';

  @override
  String get movingRight => 'This is right';

  @override
  String get movingTickAll => 'Tick all';

  @override
  String get movingTickNone => 'Untick all';

  @override
  String movingDoneBoth(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString entries were in both apps',
      one: 'One entry was in both apps',
    );
    return '$_temp0';
  }

  @override
  String movingOwesYou(String amount) {
    return 'owes you $amount';
  }

  @override
  String movingYouOwe(String amount) {
    return 'you owe $amount';
  }

  @override
  String get movingClosed => 'Closed';

  @override
  String get movingNoCategories => 'No category in this file.';

  @override
  String get movingNoGifts => 'No gift was found.';

  @override
  String get movingNoEvents => 'No event was found.';

  @override
  String get movingNoDoubles => 'No double was found.';

  @override
  String get movingNoRepeats => 'Nothing comes back in this file.';

  @override
  String movingTarget(String name) {
    return 'Where does “$name” go?';
  }

  @override
  String movingWhichAccount(String name) {
    return 'Which account is “$name”?';
  }

  @override
  String get movingUnnamedPeople => 'Loans without a name';

  @override
  String get movingPeople => 'People';

  @override
  String movingBecomes(String name) {
    return 'Becomes: $name';
  }

  @override
  String get movingUndoneLost =>
      'The import is undone. What was confirmed, counted or settled since is to be done again.';

  @override
  String get movingNothing => 'Nothing to import in this file';

  @override
  String get movingHabitsFrom => 'From a day on';

  @override
  String movingAccountsNew(int count, int fresh) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accounts',
      one: 'One account',
      zero: 'No account',
    );
    String _temp1 = intl.Intl.pluralLogic(
      fresh,
      locale: localeName,
      other: '$fresh new',
      one: 'one new',
      zero: 'none new',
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
      other: '$countString categories',
      one: 'One category',
      zero: 'No category',
    );
    return '$_temp0';
  }

  @override
  String movingLoans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count loans',
      one: 'One loan',
      zero: 'No loan',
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
      other: '$countString rows',
      one: 'One row',
      zero: 'No row',
    );
    return '$_temp0';
  }

  @override
  String get movingSeparate => 'They are several people';

  @override
  String get movingRepeatLoan => 'It is a loan: add it yourself afterwards.';

  @override
  String get movingBalances => 'The balance of each account';

  @override
  String get movingBalancesHelp =>
      'Compare with your bank. Touch an account to type its real balance.';

  @override
  String get movingReal => 'The real balance of this account';

  @override
  String movingUnbalanced(String name, String found, String expected) {
    return 'Nothing was imported. The balance of $name would be $found, and the file says $expected.';
  }

  @override
  String get checksTitle => 'Check the accounts';

  @override
  String get checksHelp =>
      'Compare what the app says with your bank or your wallet.';

  @override
  String get checksAllDone => 'All your accounts are checked this month.';

  @override
  String checksToDo(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString accounts to check',
      one: '$countString account to check',
    );
    return '$_temp0';
  }

  @override
  String get checksDone => 'Checked';

  @override
  String get checksStill => 'Nothing to check';

  @override
  String checksOthers(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $countString more',
      one: 'and $countString more',
    );
    return '$_temp0';
  }

  @override
  String checkedOn(String day) {
    return 'Checked on $day';
  }

  @override
  String get checkedNever => 'Never checked';

  @override
  String get checksCardSwitch => 'On the home page';

  @override
  String checksCardNote(int day) {
    return 'Each month from day $day, while an account is left to check';
  }

  @override
  String get checksPutOff => 'Not this month';

  @override
  String get checksIsPutOff => 'It is put aside until next month.';

  @override
  String get checksResume => 'Take it up this month';

  @override
  String checkAsk(String amount) {
    return 'The app says $amount. And your bank?';
  }

  @override
  String checkAskCash(String amount) {
    return 'The app says $amount. And your wallet?';
  }

  @override
  String checkConfirms(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString transactions will be confirmed.',
      one: 'One transaction will be confirmed.',
    );
    return '$_temp0';
  }

  @override
  String get checkSame => 'It is the same';

  @override
  String get checkOther => 'Another amount';

  @override
  String checkDone(String account) {
    return '$account is checked';
  }

  @override
  String get checkOpenAccount => 'Open the account';

  @override
  String get checkBelowZero =>
      'A wallet cannot be below zero: a transaction is missing, or is one too many.';

  @override
  String get unexplainedNote => 'Note the difference as “not explained”';

  @override
  String get unexplainedAsk => 'Note this difference?';

  @override
  String get unexplainedYes => 'Note it';

  @override
  String get unexplainedDone => 'The difference is noted.';

  @override
  String get unexplainedAsked =>
      'This difference can be noted once the amounts to check are given: they may explain it.';

  @override
  String get unexplainedWaits =>
      'This difference can be noted once the transactions without a rate have one: they may explain it.';

  @override
  String get unexplainedEstimated =>
      'This difference can be noted once the estimated amounts are put right or unticked: they may explain it.';

  @override
  String statementHeldAsk(String account, String day) {
    return '$account: was the unexplained difference of $day this transaction?';
  }

  @override
  String statementHeldBody(String gap, String left) {
    return 'This difference of $gap becomes $left, and the statement confirms the transaction.';
  }

  @override
  String get statementHeldYes => 'Yes, it was';

  @override
  String get reminderKindAccounts => 'Accounts to check';

  @override
  String reminderKindAccountsNote(int day) {
    return 'Once a month, from day $day. The reminder says no name and no amount.';
  }

  @override
  String get reminderAccounts => 'Check your accounts';

  @override
  String get reminderAccountsBody => 'Does the app say the same as your bank?';

  @override
  String get pricesTitle => 'Prices paid';

  @override
  String get pricesReceived => 'Amounts received';

  @override
  String priceSince(String day) {
    return 'Since $day';
  }

  @override
  String priceMore(String amount, String share) {
    return '$amount more ($share)';
  }

  @override
  String priceLess(String amount, String share) {
    return '$amount less ($share)';
  }

  @override
  String priceOnce(String day) {
    return 'Only once, on $day';
  }

  @override
  String get priceFound => 'before it was followed';

  @override
  String priceRange(String least, String most, int count, String average) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Between $least and $most over the last $countString times, $average on average';
  }

  @override
  String priceYears(String last, String month, String before) {
    return '$last over twelve months until $month, $before over the twelve before';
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
          '$countString payments from before you followed it were found: same account, same category, close amounts.',
      one: 'One payment from before you followed it was found: same account, same category, a close amount.',
    );
    return '$_temp0';
  }

  @override
  String checkAskOther(String amount) {
    return 'The app says $amount. And the real balance?';
  }

  @override
  String unexplainedBody(String verdict, String day) {
    return '$verdict One “not explained” transaction of $day will be added. It counts neither as spent nor as earned, and the statement will be confirmed.';
  }

  @override
  String get checksNothing => 'Nothing to check this month.';

  @override
  String checksAsked(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString amounts ask for your answer',
      one: '$countString amount asks for your answer',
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
      other: '$countString amounts of this account ask for your answer first.',
      one: 'One amount of this account asks for your answer first.',
    );
    return '$_temp0';
  }

  @override
  String checkLaterStart(String day) {
    return 'This account only begins on $day. That day can be changed on its page.';
  }

  @override
  String get checkShowFirst =>
      'Show the amounts to answer that it is the same.';

  @override
  String accountCountedNoMore(String day) {
    return 'no longer agrees with the count of $day';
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
    return 'Correct $name';
  }

  @override
  String get receiptFixTitle => 'Correct this line';

  @override
  String receiptFixPrinted(String printed, String amount) {
    return 'Read on the receipt: “$printed”, $amount';
  }

  @override
  String get receiptFixName => 'Name';

  @override
  String get receiptFixKept =>
      'The name is remembered for the next receipts of this shop.';

  @override
  String get receiptFixPrice => 'Price';

  @override
  String get receiptFixDiscount => 'Amount of the discount';

  @override
  String get receiptFixInEntry =>
      'This line has a category of its own: its price is changed in the transaction.';

  @override
  String get receiptFixTotalStays =>
      'The total of the transaction does not change.';

  @override
  String get receiptFixAsRead => 'Put back as on the receipt';

  @override
  String get receiptFixGapName => 'Give this line a name';

  @override
  String get receiptFixGapPrice => 'Give this line an amount';

  @override
  String get receiptFixGapDiscount => 'Discount larger than the article';

  @override
  String get receiptFixHint => 'Touch a line to correct its name or its price.';

  @override
  String get receiptPricesLost =>
      'The prices that you had corrected are those of the receipt again: it is read in another currency.';

  @override
  String get receiptShare => 'Share to have it checked';

  @override
  String get receiptShareTitle => 'Share this receipt';

  @override
  String get receiptShareWhy =>
      'To have a reading error checked: one file, with the photo and the text that was read. The app sends nothing: you choose who to give it to.';

  @override
  String get receiptShareLook =>
      'Look before you share: a receipt can hold a name, an address or the end of a card number.';

  @override
  String get receiptSharePhoto => 'The photo';

  @override
  String get receiptShareSmaller =>
      'This is the copy that is kept, sometimes smaller than the one that was read.';

  @override
  String get receiptShareText => 'The text that was read';

  @override
  String get receiptShareHidden =>
      'Hidden with the amounts. It will be in the file.';

  @override
  String get receiptShareSend => 'Choose who to send it to';

  @override
  String get receiptShareFailed => 'The file could not be shared. Try again.';

  @override
  String get movingWhat =>
      'Your history of Money Manager comes here, or only the balances and the loans of today: you choose once the file is read. You check it before, and all of it can be undone after.';

  @override
  String get movingDoorAsk => 'How do you start here?';

  @override
  String get movingClean => 'Clean start';

  @override
  String get movingCleanHas =>
      'Each account starts with its balance of today, as one sum. The loans still owed come too.';

  @override
  String get movingCleanLacks =>
      'No old entry comes: the past months stay empty. What you put here stays.';

  @override
  String get movingWhole => 'My history';

  @override
  String get movingWholeHas =>
      'All your entries come, once you put the accounts, the names and the categories right.';

  @override
  String get movingWholeLacks =>
      'There is more to check, and the file takes the place of what you put here before it.';

  @override
  String get movingDoorLater =>
      'Nothing is final: the import can be undone, and the same file can come the other way.';

  @override
  String get movingDoorChange => 'Touch to see the other way';

  @override
  String get movingStepLists => 'Step 1 of 2: the lists to put right';

  @override
  String get movingStepRest => 'Step 2 of 2: the rest';

  @override
  String get movingSeveral => 'Choose several';

  @override
  String get movingSeveralEnd => 'Stop choosing';

  @override
  String movingPicked(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString lines ticked',
      one: 'One line ticked',
      zero: 'Tick some lines',
    );
    return '$_temp0';
  }

  @override
  String get movingJoin => 'Make one';

  @override
  String get movingJoinCurrency =>
      'These accounts are not in the same currency.';

  @override
  String get movingJoinWay => 'Spending and income cannot be made one.';

  @override
  String get movingJoinName => 'Under which name?';

  @override
  String movingWas(String name) {
    return 'Before: $name';
  }

  @override
  String get movingWhichHere => 'Which account here?';

  @override
  String get movingSeparateAccounts => 'They are several accounts';

  @override
  String get movingSeparateEvents => 'They are several events';

  @override
  String get movingRemoveMore => 'Its rows do not come.';

  @override
  String get movingStaysOut => 'Stay out';

  @override
  String get movingOutHelp =>
      'Touch an account to take it back. What went between it and another goes into the starting sum of the other.';

  @override
  String get movingOutHelpClean => 'Touch an account to take it too.';

  @override
  String get movingClosedThere => 'Closed in the other app';

  @override
  String get movingRemovedByYou => 'Removed by you';

  @override
  String get movingRemoved => 'Removed';

  @override
  String get movingRemovedHelp =>
      'Touch a line to take it back. What it did to your balances goes into their starting sum.';

  @override
  String get movingAccountsHelpClean =>
      'Each account starts with what it holds. An account of the same name and currency is the same as here, and keeps its entries.';

  @override
  String get movingToNamed => 'New category, under another name';

  @override
  String get movingToStart => 'Starting sum of the account';

  @override
  String get movingToStartMore => 'Does not come: neither spent nor received';

  @override
  String movingTargetOf(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Where do these $countString categories go?',
      one: 'Where does this category go?',
    );
    return '$_temp0';
  }

  @override
  String get movingPeopleHelpClean =>
      'Only what is still owed comes. Touch a person to say so.';

  @override
  String movingOwedCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Still owed with $countString people',
      one: 'Still owed with one person',
      zero: 'Nothing owed',
    );
    return '$_temp0';
  }

  @override
  String get movingOwedInAll => 'Owed in all today';

  @override
  String get movingOwedAsk => 'To say: how much in all?';

  @override
  String movingOwedHelp(String file, String here) {
    return 'In the file: $file. Here already: $here. Say what is owed in all: only the difference is added.';
  }

  @override
  String get movingIOwe => 'I am the one who owes';

  @override
  String get movingRemovePersonMore => 'Their loans do not come.';

  @override
  String get movingHabitsNone => 'Nothing is learned';

  @override
  String get movingHabitsNoneHelp =>
      'No usual amount and no category comes from the history: the app learns from what you write here.';

  @override
  String get movingCheckClean => 'Before you start';

  @override
  String get movingDoClean => 'Start here';

  @override
  String get movingAskClean => 'Start with these balances?';

  @override
  String movingAskCleanBody(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString accounts start with these balances.',
      one: 'One account starts with this balance.',
    );
    return '$_temp0';
  }

  @override
  String get movingCleanStays =>
      'All your entries stay. An account whose sum changes is to be checked again.';

  @override
  String get movingStartsToday => 'Starts today with this sum';

  @override
  String movingHereNow(String amount) {
    return 'Here now: $amount';
  }

  @override
  String get movingHereSame => 'Already this balance here';

  @override
  String get movingNoRateYet =>
      'An amount here has no rate yet: this balance will change with it.';

  @override
  String movingStartOf(String amount) {
    return 'Starting sum: $amount';
  }

  @override
  String get movingWithLater => 'With what you put here since';

  @override
  String get movingOwedAfter => 'What is still owed';

  @override
  String get movingOwedNone => 'Nothing: every loan is settled.';

  @override
  String get movingOwedFirst => 'Say first what is owed in all';

  @override
  String get movingHereRemoved => 'Also in the file, but you removed it.';

  @override
  String get movingNotInFileSame => 'Not in the file: does not change';

  @override
  String get movingHereKeeps => 'No entry here will be taken out.';

  @override
  String get movingUnsaid =>
      'What you had noted here as owed before the app will be taken out: Money Manager is right.';

  @override
  String get movingJoinHere =>
      'Several of these accounts are here already, each with its money. Touch one and choose “New account” first.';

  @override
  String get movingJoinFaulty => 'None of these lines can be followed.';

  @override
  String movingStays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString entries later than the file stay.',
      one: 'One entry later than the file stays.',
    );
    return '$_temp0';
  }

  @override
  String get movingDoneClean => 'Clean start done';

  @override
  String movingAccountsMade(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString new accounts',
      one: 'One new account',
      zero: 'No new account',
    );
    return '$_temp0';
  }

  @override
  String get movingUndoCleanBody =>
      'Each account takes back its former sum. The loans and the repeating entries that came from the file go. What you added since stays.';

  @override
  String movingKeptAccounts(String names) {
    return 'These accounts stay, since they were used: $names.';
  }

  @override
  String movingKeptPeople(String names) {
    return 'What was owed before stays, since other loans rest on it: $names.';
  }

  @override
  String movingRenameOf(String name) {
    return 'Change $name';
  }
}
