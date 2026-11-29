// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Home Ledger';

  @override
  String get homeTitle => 'Home';

  @override
  String get homeEmptyTitle => 'No entries yet';

  @override
  String get homeEmptyBody => 'Your spending, savings and gifts will show up here.';

  @override
  String get languageTitle => 'Choose your language';

  @override
  String get languageChangeLater => 'You can change this later.';

  @override
  String get languageNameEnglish => 'English';

  @override
  String get languageNameUrdu => 'اردو';

  @override
  String get languageTooltip => 'Language';

  @override
  String get signInTitle => 'Sign in to Home Ledger';

  @override
  String get signInBody =>
      'We\'ll email you a 6-digit code. New here? The same code creates your account.';

  @override
  String get signInEmailLabel => 'Email';

  @override
  String get signInEmailInvalid => 'Enter an email address like name@example.com.';

  @override
  String get signInSendCode => 'Send code';

  @override
  String get signInOr => 'or';

  @override
  String get signInGoogle => 'Continue with Google';

  @override
  String get codeTitle => 'Enter the code';

  @override
  String codeBody(String email) {
    return 'We sent a 6-digit code to $email. It expires in 5 minutes.';
  }

  @override
  String get codeLabel => '6-digit code';

  @override
  String get codeIncomplete => 'Enter all 6 digits.';

  @override
  String get codeVerify => 'Sign in';

  @override
  String codeResendIn(int seconds) {
    return 'Send a new code in $seconds s';
  }

  @override
  String get codeResend => 'Send a new code';

  @override
  String get codeResent => 'New code sent. Check your email.';

  @override
  String get codeChangeEmail => 'Use a different email';

  @override
  String get authErrorInvalidCode =>
      'That code is wrong or has expired. Check the latest email, or send a new code.';

  @override
  String get authErrorLocked => 'Too many wrong codes. Sign-in is paused for 15 minutes.';

  @override
  String get authErrorTooMany => 'Too many tries. Wait a minute, then try again.';

  @override
  String get authErrorEmailUnavailable =>
      'We couldn\'t send the email. Try again in a few minutes.';

  @override
  String get authErrorNetwork =>
      'Can\'t reach Home Ledger. Check your internet connection and try again.';

  @override
  String get authErrorGoogle =>
      'Google sign-in didn\'t work. Try again, or use your email instead.';

  @override
  String get authErrorUnknown => 'Something went wrong on our side. Try again.';

  @override
  String get homeMenuTooltip => 'More options';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutConfirmTitle => 'Sign out of Home Ledger?';

  @override
  String get signOutConfirmBody =>
      'Your entries stay on this phone. Sign in again to keep using the app.';

  @override
  String get signOutCancel => 'Stay signed in';

  @override
  String get homeMenuAppLock => 'App lock';

  @override
  String get appLockTitle => 'App lock';

  @override
  String get appLockIntro =>
      'Ask for a PIN when Home Ledger opens, and when you come back after a minute away.';

  @override
  String get appLockSetPin => 'Set a PIN';

  @override
  String get appLockNewPinLabel => 'New PIN (4 to 6 digits)';

  @override
  String get appLockConfirmPinLabel => 'Enter the PIN again';

  @override
  String get appLockPinInvalid => 'Use 4 to 6 digits.';

  @override
  String get appLockPinMismatch => 'The PINs don\'t match. Enter your new PIN again.';

  @override
  String get appLockNext => 'Next';

  @override
  String get appLockTurnOn => 'Turn on app lock';

  @override
  String get appLockOnStatus => 'App lock is on';

  @override
  String get appLockBiometricSwitch => 'Unlock with fingerprint';

  @override
  String get appLockBiometricUnavailable =>
      'To use your fingerprint here, set it up in your phone\'s settings first.';

  @override
  String get appLockTurnOff => 'Turn off app lock';

  @override
  String get appLockTurnOffTitle => 'Turn off app lock?';

  @override
  String get appLockTurnOffBody => 'Enter your PIN to turn it off.';

  @override
  String get appLockTurnOffConfirm => 'Turn off';

  @override
  String get appLockKeepOn => 'Keep it on';

  @override
  String get appLockWrongPin => 'That PIN is wrong.';

  @override
  String get appLockTurnedOn => 'App lock is on.';

  @override
  String get appLockTurnedOff => 'App lock is off.';

  @override
  String get lockTitle => 'Enter your PIN';

  @override
  String get lockPinLabel => 'PIN';

  @override
  String get lockUnlock => 'Unlock';

  @override
  String get lockUseBiometric => 'Use fingerprint';

  @override
  String get lockBiometricReason => 'Unlock Home Ledger';

  @override
  String lockWrongPin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wrong PIN. $count tries left before a short wait.',
      one: 'Wrong PIN. 1 try left before a short wait.',
    );
    return '$_temp0';
  }

  @override
  String lockWaitSeconds(int seconds) {
    return 'Too many wrong tries. Try again in $seconds s.';
  }

  @override
  String lockWaitMinutes(int minutes) {
    return 'Too many wrong tries. Try again in $minutes min.';
  }

  @override
  String get lockForgotPin => 'Forgot PIN?';

  @override
  String get lockForgotTitle => 'Sign out to reset your PIN?';

  @override
  String get lockForgotBody =>
      'You\'ll sign in again with your email or Google, then you can set a new PIN. Your entries stay on this phone.';

  @override
  String get lockForgotCancel => 'Go back';

  @override
  String categorySystemName(String key) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'food_groceries': 'Food & groceries',
      'eating_out': 'Eating out',
      'transport_fuel': 'Transport & fuel',
      'utilities': 'Utilities',
      'rent': 'Rent',
      'education': 'Education',
      'health': 'Health',
      'home_maintenance': 'Home maintenance',
      'clothing': 'Clothing',
      'entertainment': 'Entertainment',
      'family_gifts': 'Family & gifts',
      'charity': 'Charity, Sadaqah & Zakat',
      'savings': 'Savings',
      'debt_repayment': 'Debt repayment',
      'other_expense': 'Other',
      'salary': 'Salary',
      'business': 'Business',
      'pocket_money': 'Pocket money',
      'gift_eidi': 'Gift / Eidi',
      'refund': 'Refund',
      'loan_received': 'Loan received',
      'other_income': 'Other',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get homeMenuAccounts => 'Accounts';

  @override
  String get accountsTitle => 'Accounts';

  @override
  String get accountsTotalLabel => 'Total balance';

  @override
  String get accountsAdd => 'Add account';

  @override
  String get accountsEmptyTitle => 'Add where your money is';

  @override
  String get accountsEmptyBody =>
      'Start with the cash in your wallet, then add a bank account, JazzCash or Easypaisa.';

  @override
  String accountKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'cash': 'Cash',
      'bank': 'Bank',
      'jazzcash': 'JazzCash',
      'easypaisa': 'Easypaisa',
      'nayapay': 'NayaPay',
      'sadapay': 'SadaPay',
      'otherWallet': 'Other wallet',
      'card': 'Card',
      'gullak': 'Gullak',
      'other': 'Account',
    });
    return '$_temp0';
  }

  @override
  String get accountNewTitle => 'New account';

  @override
  String get accountEditTitle => 'Edit account';

  @override
  String get accountKindLabel => 'Type';

  @override
  String get accountNameLabel => 'Name';

  @override
  String get accountProviderLabel => 'Bank or wallet name (optional)';

  @override
  String get accountLast4Label => 'Last 4 digits (optional)';

  @override
  String get accountLast4Help => 'Only the last 4, never the full number.';

  @override
  String get accountOpeningLabel => 'Balance now';

  @override
  String get accountOpeningHelp =>
      'What is in it today. Use a minus sign for money owed on a card.';

  @override
  String get accountOpeningLocked =>
      'This account already has entries, so its starting balance and currency are fixed.';

  @override
  String get accountCurrencyLabel => 'Currency';

  @override
  String get accountSave => 'Save account';

  @override
  String get accountSaved => 'Account saved';

  @override
  String get accountErrorNameRequired => 'Enter a name';

  @override
  String get accountErrorNameTooLong => 'Use 60 characters or fewer';

  @override
  String get accountErrorAmount => 'Enter an amount like 1,500 or 1500.50';

  @override
  String get accountErrorLast4 => 'Enter exactly 4 digits';

  @override
  String get accountErrorNotFound => 'This account was removed.';

  @override
  String get accountErrorNotSignedIn => 'Sign in again to save.';

  @override
  String accountTileSemantics(String name, String kind, String amount) {
    return '$name, $kind, balance $amount';
  }

  @override
  String get homeAddEntry => 'Add entry';

  @override
  String get entryTitle => 'New entry';

  @override
  String entryType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'expense': 'Expense',
      'income': 'Income',
      'transfer': 'Transfer',
      'other': 'Entry',
    });
    return '$_temp0';
  }

  @override
  String get entryAmountLabel => 'Amount';

  @override
  String get entryAccountLabel => 'Account';

  @override
  String get entryCategoryLabel => 'Category';

  @override
  String get entryUncategorized => 'Uncategorized';

  @override
  String get entryMethodLabel => 'Payment method';

  @override
  String payMethod(String method) {
    String _temp0 = intl.Intl.selectLogic(method, {
      'cash': 'Cash',
      'card': 'Card',
      'cardOnline': 'Card (online)',
      'raast': 'Raast',
      'nayapay': 'NayaPay',
      'sadapay': 'SadaPay',
      'bankTransfer': 'Bank transfer',
      'jazzcash': 'JazzCash',
      'easypaisa': 'Easypaisa',
      'otherOnline': 'Other online',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String get entryDateLabel => 'Date';

  @override
  String get entryToday => 'Today';

  @override
  String get entryYesterday => 'Yesterday';

  @override
  String get entryPurposeLabel => 'This money was';

  @override
  String entryPurpose(String purpose) {
    String _temp0 = intl.Intl.selectLogic(purpose, {
      'spend': 'Spent',
      'save': 'Saved',
      'give': 'Given',
      'other': 'Spent',
    });
    return '$_temp0';
  }

  @override
  String get entryNoteLabel => 'Note: what was it for?';

  @override
  String get entrySave => 'Save';

  @override
  String entrySaved(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'expense': 'Expense saved',
      'income': 'Income saved',
      'transfer': 'Transfer saved',
      'other': 'Saved',
    });
    return '$_temp0';
  }

  @override
  String get entryUndo => 'Undo';

  @override
  String get entryErrorAmountRequired => 'Enter an amount';

  @override
  String get entryErrorAmountNotPositive => 'Enter an amount above zero';

  @override
  String get entryErrorAccountRequired => 'Choose an account';

  @override
  String get entryErrorNoteTooLong => 'Keep the note under 500 characters';

  @override
  String get entryErrorAccountMissing => 'That account was removed. Choose another.';

  @override
  String get entryNoAccountsTitle => 'Add an account first';

  @override
  String get entryNoAccountsBody =>
      'Every entry comes out of or goes into an account, like Cash or JazzCash.';

  @override
  String get entryFromAccountLabel => 'From account';

  @override
  String get entryToAccountLabel => 'To account';

  @override
  String get entryErrorToAccountRequired => 'Choose where the money goes';

  @override
  String get entryErrorSameAccount => 'Choose two different accounts';

  @override
  String get entryErrorCurrencyDiffers => 'Both accounts must use the same currency';

  @override
  String get entryTransferNeedsTwo => 'Add a second account to move money between them.';

  @override
  String get homeMenuActivity => 'Activity';

  @override
  String get activityTitle => 'Activity';

  @override
  String get activityEmptyTitle => 'No entries yet';

  @override
  String get activityEmptyBody => 'Your expenses, income and transfers will show here.';

  @override
  String activityTransfer(String from, String to) {
    return '$from to $to';
  }

  @override
  String activityRowSemantics(String title, String amount, String account) {
    return '$title, $amount, $account';
  }

  @override
  String get entryEditTitle => 'Edit entry';

  @override
  String get entryDelete => 'Delete entry';

  @override
  String get entryDeleted => 'Entry deleted';

  @override
  String get entryChangesSaved => 'Changes saved';

  @override
  String get entryCounterpartyLabel => 'Who or where (optional)';

  @override
  String get entryTagsLabel => 'Tags (optional)';

  @override
  String get entryTagsHelp => 'Separate with commas, like eid, school';

  @override
  String entryTagRemove(String tag) {
    return 'Remove tag $tag';
  }

  @override
  String get entryErrorTooManyTags => 'Use up to 10 tags';

  @override
  String get entryErrorTagTooLong => 'Keep each tag under 30 characters';

  @override
  String get entryErrorCounterpartyTooLong => 'Keep this under 100 characters';

  @override
  String get entryErrorNotFound => 'This entry was removed.';

  @override
  String get activitySearchHint => 'Search notes, places, tags, categories';

  @override
  String get activitySearchClear => 'Clear search';

  @override
  String get activityFilters => 'Filters';

  @override
  String activityFiltersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Filters, $count on',
      one: 'Filters, 1 on',
    );
    return '$_temp0';
  }

  @override
  String get activityClearFilters => 'Clear filters';

  @override
  String get activityNoMatchesTitle => 'No entries match';

  @override
  String get activityNoMatchesBody => 'Try other words or fewer filters.';

  @override
  String get activityShowingLatest =>
      'Showing the latest 200. Narrow the search to see older entries.';

  @override
  String get filterTypeLabel => 'Type';

  @override
  String get filterDateAny => 'Any time';

  @override
  String get filterThisMonth => 'This month';

  @override
  String get filterLastMonth => 'Last month';

  @override
  String get filterCustomRange => 'Choose dates';

  @override
  String get filterCategoriesLabel => 'Categories';

  @override
  String get filterMethodsLabel => 'Payment methods';

  @override
  String get filterAmountMin => 'At least';

  @override
  String get filterAmountMax => 'At most';

  @override
  String get filterTagLabel => 'Tag';

  @override
  String get filterShowResults => 'Show results';

  @override
  String get filterClearAll => 'Clear all';

  @override
  String get quickAddTitle => 'Quick add';

  @override
  String get quickAddMoreDetails => 'More details';

  @override
  String get quickAddBackspace => 'Delete last digit';

  @override
  String get quickAddDecimal => 'Decimal point';

  @override
  String quickAddAmountSemantics(String amount) {
    return 'Amount $amount';
  }

  @override
  String get quickAddNoteHint => 'Add a note';

  @override
  String get quickAddFavouritesLabel => 'Your usual';

  @override
  String quickAddFavourite(String label, String amount) {
    return '$label $amount';
  }

  @override
  String quickAddFavouriteSemantics(String label, String amount) {
    return 'Add $label, $amount, again now';
  }

  @override
  String get entryMethodOtherNamed => 'Other, type a name';

  @override
  String get entryMethodNameTitle => 'Name this payment method';

  @override
  String get entryMethodNameHint => 'For example: Meezan app';

  @override
  String get entryMethodNameSave => 'Use this name';

  @override
  String get entryErrorMethodLabelTooLong => 'Keep the name under 40 characters';

  @override
  String get quickAddLineHint => 'Or type it: chai 150 jazzcash';

  @override
  String get quickAddLineLabel => 'Type an entry';

  @override
  String get reconcileCardTitle => 'Is this still right?';

  @override
  String reconcileCardBody(String account, String amount) {
    return 'Your $account in the app is $amount.';
  }

  @override
  String get reconcileYes => 'Yes, it\'s right';

  @override
  String get reconcileFix => 'No, fix it';

  @override
  String get reconcileTitle => 'Check balance';

  @override
  String reconcileInApp(String amount) {
    return 'In the app: $amount';
  }

  @override
  String get reconcileActualLabel => 'Actual balance now';

  @override
  String get reconcileHelp =>
      'If it differs, one adjustment is added for the difference. Your past entries stay as they are.';

  @override
  String get reconcileSave => 'Save balance';

  @override
  String get reconcileConfirmed => 'Balance confirmed';

  @override
  String reconcileAdjusted(String amount) {
    return 'Balance adjusted by $amount';
  }

  @override
  String get activityAdjustment => 'Balance adjustment';

  @override
  String get activityDeleteAdjustment => 'Delete this adjustment';

  @override
  String get sameAsYesterday => 'Same as yesterday';

  @override
  String get sameAsYesterdayTitle => 'Yesterday\'s expenses';

  @override
  String get sameAsYesterdayBody => 'Untick any you don\'t want to add for today.';

  @override
  String sameAsYesterdayAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count entries',
      one: 'Add 1 entry',
      zero: 'Nothing to add',
    );
    return '$_temp0';
  }

  @override
  String sameAsYesterdayAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries added',
      one: '1 entry added',
    );
    return '$_temp0';
  }

  @override
  String get homeMenuBudgets => 'Budgets';

  @override
  String get budgetsTitle => 'Budgets';

  @override
  String get budgetsEmptyTitle => 'Plan this month\'s spending';

  @override
  String get budgetsEmptyBody =>
      'Set a monthly total, then add limits for the categories you want to watch.';

  @override
  String get budgetsSetTotal => 'Set a monthly budget';

  @override
  String get budgetsTotalName => 'Monthly total';

  @override
  String get budgetsTotalHelp => 'Counts all expenses except money you saved.';

  @override
  String get budgetsByCategory => 'By category';

  @override
  String get budgetsAddCategory => 'Add category budget';

  @override
  String budgetsSpentOf(String spent, String limit) {
    return '$spent of $limit';
  }

  @override
  String budgetsLeft(String amount) {
    return '$amount left';
  }

  @override
  String budgetsNear(int percent, String amount) {
    return '$percent% used, $amount left';
  }

  @override
  String budgetsOver(String amount) {
    return 'Over by $amount';
  }

  @override
  String budgetsCardSemantics(String name, String spent, String limit, String status) {
    return '$name, $spent of $limit, $status';
  }

  @override
  String get budgetsAmountLabel => 'Budget for each month';

  @override
  String get budgetsAmountHelp =>
      'Repeats every month until you change it. Earlier months stay as they were.';

  @override
  String get budgetsSave => 'Save budget';

  @override
  String get budgetsRemove => 'Remove budget';

  @override
  String get budgetsSaved => 'Budget saved';

  @override
  String get budgetsRemoved => 'Budget removed';

  @override
  String budgetNearMessage(String name, int percent) {
    return '$name: $percent% of this month\'s budget used';
  }

  @override
  String budgetOverMessage(String name, String amount) {
    return '$name: over this month\'s budget by $amount';
  }

  @override
  String get homeMoneyIn => 'Money in';

  @override
  String get homeMoneyOut => 'Money out';

  @override
  String get homeBudgetNone => 'No budget for this month yet';

  @override
  String homeBudgetAlerts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categories are near or over their budgets',
      one: '1 category is near or over its budget',
    );
    return '$_temp0';
  }

  @override
  String get homeRecent => 'Recent';

  @override
  String get homeSeeAll => 'See all';

  @override
  String get homeOpenAccounts => 'Open accounts';

  @override
  String get homeMenuInsights => 'Insights';

  @override
  String get insightsTitle => 'Insights';

  @override
  String insightsSpan(String span) {
    String _temp0 = intl.Intl.selectLogic(span, {
      'week': 'Week',
      'month': 'Month',
      'quarter': 'Quarter',
      'year': 'Year',
      'other': 'Period',
    });
    return '$_temp0';
  }

  @override
  String get insightsPrevious => 'Previous period';

  @override
  String get insightsNext => 'Next period';

  @override
  String get insightsEmpty => 'No spending in this period';

  @override
  String get insightsSplitTitle => 'Spent, saved and given';

  @override
  String insightsPurpose(String purpose) {
    String _temp0 = intl.Intl.selectLogic(purpose, {
      'spend': 'Spent',
      'save': 'Saved',
      'give': 'Given',
      'other': 'Spent',
    });
    return '$_temp0';
  }

  @override
  String get insightsOther => 'Other';

  @override
  String get insightsTopPlaces => 'Where money goes most often';

  @override
  String get insightsByAmount => 'By amount';

  @override
  String get insightsByCount => 'By how often';

  @override
  String insightsTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times',
      one: '1 time',
    );
    return '$_temp0';
  }

  @override
  String get insightsTrend => 'Money in and out';

  @override
  String insightsTrendSemantics(String label, String income, String expense) {
    return '$label: in $income, out $expense';
  }

  @override
  String get insightsByMethod => 'By payment method';

  @override
  String insightsRowSemantics(String name, String amount, int percent) {
    return '$name, $amount, $percent%';
  }

  @override
  String get homeMenuReminder => 'Evening reminder';

  @override
  String get reminderTitle => 'Evening reminder';

  @override
  String get reminderSwitch => 'Remind me to add today\'s spending';

  @override
  String get reminderTime => 'Time';

  @override
  String get reminderHelp =>
      'A notification at this time each day. Tap it to open quick add. Nothing is sent anywhere.';

  @override
  String get reminderPermissionDenied =>
      'Notifications are off for Home Ledger. Turn them on in your phone\'s settings.';

  @override
  String get nudgeTitle => 'Any cash spending today?';

  @override
  String get nudgeBody => 'Add it in a few seconds.';

  @override
  String get nudgeChannel => 'Evening reminder';

  @override
  String get shortcutAddExpense => 'Add cash expense';

  @override
  String get shortcutAddEidi => 'Add Eidi';

  @override
  String get homeMenuBackup => 'Export and backup';

  @override
  String get backupTitle => 'Export and backup';

  @override
  String get exportHeading => 'Export entries (CSV)';

  @override
  String get exportHelp => 'Opens in Excel or Google Sheets. You choose where to send it.';

  @override
  String exportPeriod(String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'thisMonth': 'This month',
      'lastMonth': 'Last month',
      'thisYear': 'This year',
      'all': 'Everything',
      'other': 'Everything',
    });
    return '$_temp0';
  }

  @override
  String get exportButton => 'Export';

  @override
  String get exportNothing => 'No entries in this period';

  @override
  String get csvHeader =>
      'Date|Type|Amount|Currency|Account|To account|Category|Payment method|Purpose|Note|Who or where|Tags';

  @override
  String get backupHeading => 'Backup';

  @override
  String get backupHelp =>
      'Saves everything on this phone to one file. Keep it somewhere safe, like Google Drive. It isn\'t encrypted, so don\'t share it with others.';

  @override
  String get backupButton => 'Back up now';

  @override
  String get backupFailed => 'Couldn\'t make the backup. Try again.';

  @override
  String get restoreButton => 'Restore from a backup';

  @override
  String get restoreConfirmTitle => 'Restore this backup?';

  @override
  String get restoreConfirmBody =>
      'Entries in the backup are added back. Nothing on this phone is deleted, and entries you added since stay.';

  @override
  String get restoreConfirm => 'Restore';

  @override
  String restoreDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Backup restored: $count entries added or updated.',
      one: 'Backup restored: 1 entry added or updated.',
      zero: 'Backup restored. Nothing new to add.',
    );
    return '$_temp0';
  }

  @override
  String get restoreErrorNotBackup => 'That file isn\'t a Home Ledger backup.';

  @override
  String get restoreErrorNewer =>
      'This backup is from a newer version of the app. Update the app, then try again.';

  @override
  String get restoreErrorOtherAccount => 'This backup belongs to a different account.';
}
