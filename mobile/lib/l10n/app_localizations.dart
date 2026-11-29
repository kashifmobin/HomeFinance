import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ur.dart';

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
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('ur')];

  /// App name shown in the task switcher and app bar.
  ///
  /// In en, this message translates to:
  /// **'Home Ledger'**
  String get appTitle;

  /// Title of the Home tab.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTitle;

  /// Heading on Home before the user has added any money entries.
  ///
  /// In en, this message translates to:
  /// **'No entries yet'**
  String get homeEmptyTitle;

  /// Explanation under the empty Home heading.
  ///
  /// In en, this message translates to:
  /// **'Your spending, savings and gifts will show up here.'**
  String get homeEmptyBody;

  /// Title of the language screen (first run and when changing language later).
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get languageTitle;

  /// Note under the language title on first run.
  ///
  /// In en, this message translates to:
  /// **'You can change this later.'**
  String get languageChangeLater;

  /// Name of the English language, always written in English.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageNameEnglish;

  /// Name of the Urdu language, always written in Urdu script.
  ///
  /// In en, this message translates to:
  /// **'اردو'**
  String get languageNameUrdu;

  /// Tooltip and screen-reader label of the app-bar button that opens the language screen.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTooltip;

  /// Title of the sign-in screen.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Home Ledger'**
  String get signInTitle;

  /// Explains email sign-in under the title.
  ///
  /// In en, this message translates to:
  /// **'We\'ll email you a 6-digit code. New here? The same code creates your account.'**
  String get signInBody;

  /// Label of the email field.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get signInEmailLabel;

  /// Shown when the email address is not valid.
  ///
  /// In en, this message translates to:
  /// **'Enter an email address like name@example.com.'**
  String get signInEmailInvalid;

  /// Button that emails a sign-in code.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get signInSendCode;

  /// Separator between email sign-in and Google sign-in.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get signInOr;

  /// Button that signs in with a Google account.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get signInGoogle;

  /// Title of the screen where the emailed code is typed.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get codeTitle;

  /// Explains where the code was sent.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {email}. It expires in 5 minutes.'**
  String codeBody(String email);

  /// Label of the code field.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get codeLabel;

  /// Shown when fewer than 6 digits were typed.
  ///
  /// In en, this message translates to:
  /// **'Enter all 6 digits.'**
  String get codeIncomplete;

  /// Button that checks the code and signs in.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get codeVerify;

  /// Disabled resend button with a countdown in seconds.
  ///
  /// In en, this message translates to:
  /// **'Send a new code in {seconds} s'**
  String codeResendIn(int seconds);

  /// Button that emails another code.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get codeResend;

  /// Shown after a new code was sent.
  ///
  /// In en, this message translates to:
  /// **'New code sent. Check your email.'**
  String get codeResent;

  /// Button that goes back to change the email address.
  ///
  /// In en, this message translates to:
  /// **'Use a different email'**
  String get codeChangeEmail;

  /// Error: wrong or expired code.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired. Check the latest email, or send a new code.'**
  String get authErrorInvalidCode;

  /// Error: account temporarily locked.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong codes. Sign-in is paused for 15 minutes.'**
  String get authErrorLocked;

  /// Error: rate limited.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a minute, then try again.'**
  String get authErrorTooMany;

  /// Error: the server could not send the code email.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t send the email. Try again in a few minutes.'**
  String get authErrorEmailUnavailable;

  /// Error: no connection to the server.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach Home Ledger. Check your internet connection and try again.'**
  String get authErrorNetwork;

  /// Error: Google sign-in failed.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in didn\'t work. Try again, or use your email instead.'**
  String get authErrorGoogle;

  /// Error: anything unexpected.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on our side. Try again.'**
  String get authErrorUnknown;

  /// Tooltip of the Home app-bar menu button.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get homeMenuTooltip;

  /// Menu item and confirm button that signs out.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// Title of the sign-out confirmation.
  ///
  /// In en, this message translates to:
  /// **'Sign out of Home Ledger?'**
  String get signOutConfirmTitle;

  /// Explains what signing out does.
  ///
  /// In en, this message translates to:
  /// **'Your entries stay on this phone. Sign in again to keep using the app.'**
  String get signOutConfirmBody;

  /// Button that closes the sign-out confirmation.
  ///
  /// In en, this message translates to:
  /// **'Stay signed in'**
  String get signOutCancel;

  /// Home menu item that opens the app lock settings.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get homeMenuAppLock;

  /// Title of the app lock settings screen.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get appLockTitle;

  /// Explains what app lock does.
  ///
  /// In en, this message translates to:
  /// **'Ask for a PIN when Home Ledger opens, and when you come back after a minute away.'**
  String get appLockIntro;

  /// Button that starts setting an app lock PIN.
  ///
  /// In en, this message translates to:
  /// **'Set a PIN'**
  String get appLockSetPin;

  /// Label of the field for a new PIN.
  ///
  /// In en, this message translates to:
  /// **'New PIN (4 to 6 digits)'**
  String get appLockNewPinLabel;

  /// Label of the field that confirms the new PIN.
  ///
  /// In en, this message translates to:
  /// **'Enter the PIN again'**
  String get appLockConfirmPinLabel;

  /// Error: the PIN is too short or too long.
  ///
  /// In en, this message translates to:
  /// **'Use 4 to 6 digits.'**
  String get appLockPinInvalid;

  /// Error: the confirmation PIN differs; the user starts over.
  ///
  /// In en, this message translates to:
  /// **'The PINs don\'t match. Enter your new PIN again.'**
  String get appLockPinMismatch;

  /// Button that moves from the new PIN to confirming it.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get appLockNext;

  /// Button that saves the PIN and turns the lock on.
  ///
  /// In en, this message translates to:
  /// **'Turn on app lock'**
  String get appLockTurnOn;

  /// Status line on the settings screen when the lock is on.
  ///
  /// In en, this message translates to:
  /// **'App lock is on'**
  String get appLockOnStatus;

  /// Switch that allows fingerprint unlock (phones only offer apps the fingerprint; Face ID may come with iPhone).
  ///
  /// In en, this message translates to:
  /// **'Unlock with fingerprint'**
  String get appLockBiometricSwitch;

  /// Shown when the phone has no fingerprint set up.
  ///
  /// In en, this message translates to:
  /// **'To use your fingerprint here, set it up in your phone\'s settings first.'**
  String get appLockBiometricUnavailable;

  /// Button that starts turning the lock off.
  ///
  /// In en, this message translates to:
  /// **'Turn off app lock'**
  String get appLockTurnOff;

  /// Title of the dialog that turns the lock off.
  ///
  /// In en, this message translates to:
  /// **'Turn off app lock?'**
  String get appLockTurnOffTitle;

  /// Body of the dialog that turns the lock off.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN to turn it off.'**
  String get appLockTurnOffBody;

  /// Dialog button that turns the lock off.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get appLockTurnOffConfirm;

  /// Dialog button that closes without turning the lock off.
  ///
  /// In en, this message translates to:
  /// **'Keep it on'**
  String get appLockKeepOn;

  /// Error: wrong PIN when turning the lock off.
  ///
  /// In en, this message translates to:
  /// **'That PIN is wrong.'**
  String get appLockWrongPin;

  /// Snackbar after the lock is turned on.
  ///
  /// In en, this message translates to:
  /// **'App lock is on.'**
  String get appLockTurnedOn;

  /// Snackbar after the lock is turned off.
  ///
  /// In en, this message translates to:
  /// **'App lock is off.'**
  String get appLockTurnedOff;

  /// Title of the lock screen.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN'**
  String get lockTitle;

  /// Label of the PIN field on the lock screen and in dialogs.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get lockPinLabel;

  /// Button that checks the PIN.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get lockUnlock;

  /// Button that shows the fingerprint prompt.
  ///
  /// In en, this message translates to:
  /// **'Use fingerprint'**
  String get lockUseBiometric;

  /// Reason shown in the system fingerprint prompt.
  ///
  /// In en, this message translates to:
  /// **'Unlock Home Ledger'**
  String get lockBiometricReason;

  /// Error after a wrong PIN, with tries left before a wait.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Wrong PIN. 1 try left before a short wait.} other{Wrong PIN. {count} tries left before a short wait.}}'**
  String lockWrongPin(int count);

  /// Shown while PIN entry is paused, countdown in seconds.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong tries. Try again in {seconds} s.'**
  String lockWaitSeconds(int seconds);

  /// Shown while PIN entry is paused, in whole minutes (rounded up).
  ///
  /// In en, this message translates to:
  /// **'Too many wrong tries. Try again in {minutes} min.'**
  String lockWaitMinutes(int minutes);

  /// Button on the lock screen for a forgotten PIN.
  ///
  /// In en, this message translates to:
  /// **'Forgot PIN?'**
  String get lockForgotPin;

  /// Title of the forgot-PIN dialog.
  ///
  /// In en, this message translates to:
  /// **'Sign out to reset your PIN?'**
  String get lockForgotTitle;

  /// Explains what happens after signing out to reset the PIN.
  ///
  /// In en, this message translates to:
  /// **'You\'ll sign in again with your email or Google, then you can set a new PIN. Your entries stay on this phone.'**
  String get lockForgotBody;

  /// Button that closes the forgot-PIN dialog.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get lockForgotCancel;

  /// Name of a default category, by its system_key (shared/system_categories.json). Empty for an unknown key; the app then shows the stored English name.
  ///
  /// In en, this message translates to:
  /// **'{key, select, food_groceries{Food & groceries} eating_out{Eating out} transport_fuel{Transport & fuel} utilities{Utilities} rent{Rent} education{Education} health{Health} home_maintenance{Home maintenance} clothing{Clothing} entertainment{Entertainment} family_gifts{Family & gifts} charity{Charity, Sadaqah & Zakat} savings{Savings} debt_repayment{Debt repayment} other_expense{Other} salary{Salary} business{Business} pocket_money{Pocket money} gift_eidi{Gift / Eidi} refund{Refund} loan_received{Loan received} other_income{Other} other{}}'**
  String categorySystemName(String key);

  /// Home menu item that opens the accounts list.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get homeMenuAccounts;

  /// Title of the accounts list screen.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get accountsTitle;

  /// Label above the total of all account balances.
  ///
  /// In en, this message translates to:
  /// **'Total balance'**
  String get accountsTotalLabel;

  /// Button that opens the new-account form.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get accountsAdd;

  /// Empty accounts list title.
  ///
  /// In en, this message translates to:
  /// **'Add where your money is'**
  String get accountsEmptyTitle;

  /// Empty accounts list body.
  ///
  /// In en, this message translates to:
  /// **'Start with the cash in your wallet, then add a bank account, JazzCash or Easypaisa.'**
  String get accountsEmptyBody;

  /// Kind of account. Gullak (گلک) is a traditional clay money pot; keep the word Gullak.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, cash{Cash} bank{Bank} jazzcash{JazzCash} easypaisa{Easypaisa} nayapay{NayaPay} sadapay{SadaPay} otherWallet{Other wallet} card{Card} gullak{Gullak} other{Account}}'**
  String accountKind(String kind);

  /// Title of the new-account form.
  ///
  /// In en, this message translates to:
  /// **'New account'**
  String get accountNewTitle;

  /// Title of the edit-account form.
  ///
  /// In en, this message translates to:
  /// **'Edit account'**
  String get accountEditTitle;

  /// Label for the account type choices.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get accountKindLabel;

  /// Account name field label.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get accountNameLabel;

  /// Optional provider name field, e.g. HBL.
  ///
  /// In en, this message translates to:
  /// **'Bank or wallet name (optional)'**
  String get accountProviderLabel;

  /// Optional last 4 digits of a card or account number.
  ///
  /// In en, this message translates to:
  /// **'Last 4 digits (optional)'**
  String get accountLast4Label;

  /// Help under the last-4 field.
  ///
  /// In en, this message translates to:
  /// **'Only the last 4, never the full number.'**
  String get accountLast4Help;

  /// Opening balance field label.
  ///
  /// In en, this message translates to:
  /// **'Balance now'**
  String get accountOpeningLabel;

  /// Help under the opening balance field.
  ///
  /// In en, this message translates to:
  /// **'What is in it today. Use a minus sign for money owed on a card.'**
  String get accountOpeningHelp;

  /// Shown when the opening balance cannot be edited.
  ///
  /// In en, this message translates to:
  /// **'This account already has entries, so its starting balance and currency are fixed.'**
  String get accountOpeningLocked;

  /// Currency picker label.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get accountCurrencyLabel;

  /// Save button on the account form.
  ///
  /// In en, this message translates to:
  /// **'Save account'**
  String get accountSave;

  /// Snackbar after saving an account.
  ///
  /// In en, this message translates to:
  /// **'Account saved'**
  String get accountSaved;

  /// Validation: empty name.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get accountErrorNameRequired;

  /// Validation: name too long.
  ///
  /// In en, this message translates to:
  /// **'Use 60 characters or fewer'**
  String get accountErrorNameTooLong;

  /// Validation: amount not understood.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount like 1,500 or 1500.50'**
  String get accountErrorAmount;

  /// Validation: last 4 digits.
  ///
  /// In en, this message translates to:
  /// **'Enter exactly 4 digits'**
  String get accountErrorLast4;

  /// Saving an account that no longer exists.
  ///
  /// In en, this message translates to:
  /// **'This account was removed.'**
  String get accountErrorNotFound;

  /// Saving while signed out.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to save.'**
  String get accountErrorNotSignedIn;

  /// Screen-reader label for an account row.
  ///
  /// In en, this message translates to:
  /// **'{name}, {kind}, balance {amount}'**
  String accountTileSemantics(String name, String kind, String amount);

  /// Home button that opens the new expense/income form.
  ///
  /// In en, this message translates to:
  /// **'Add entry'**
  String get homeAddEntry;

  /// Title of the expense/income form.
  ///
  /// In en, this message translates to:
  /// **'New entry'**
  String get entryTitle;

  /// Expense, income or transfer toggle.
  ///
  /// In en, this message translates to:
  /// **'{type, select, expense{Expense} income{Income} transfer{Transfer} other{Entry}}'**
  String entryType(String type);

  /// Amount field label.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get entryAmountLabel;

  /// Account row label.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get entryAccountLabel;

  /// Category row label.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get entryCategoryLabel;

  /// Shown when no category is chosen.
  ///
  /// In en, this message translates to:
  /// **'Uncategorized'**
  String get entryUncategorized;

  /// Payment method row label.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get entryMethodLabel;

  /// Payment method name.
  ///
  /// In en, this message translates to:
  /// **'{method, select, cash{Cash} card{Card} cardOnline{Card (online)} raast{Raast} nayapay{NayaPay} sadapay{SadaPay} bankTransfer{Bank transfer} jazzcash{JazzCash} easypaisa{Easypaisa} otherOnline{Other online} other{Other}}'**
  String payMethod(String method);

  /// Date row label.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get entryDateLabel;

  /// Date value for today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get entryToday;

  /// Date value for yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get entryYesterday;

  /// Label for spent / saved / given.
  ///
  /// In en, this message translates to:
  /// **'This money was'**
  String get entryPurposeLabel;

  /// Purpose of an expense: spent, saved or given to charity.
  ///
  /// In en, this message translates to:
  /// **'{purpose, select, spend{Spent} save{Saved} give{Given} other{Spent}}'**
  String entryPurpose(String purpose);

  /// Optional note field.
  ///
  /// In en, this message translates to:
  /// **'Note: what was it for?'**
  String get entryNoteLabel;

  /// Save button on the entry form.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get entrySave;

  /// Snackbar after saving an entry.
  ///
  /// In en, this message translates to:
  /// **'{type, select, expense{Expense saved} income{Income saved} transfer{Transfer saved} other{Saved}}'**
  String entrySaved(String type);

  /// Snackbar action that removes the entry just saved.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get entryUndo;

  /// Validation: no amount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount'**
  String get entryErrorAmountRequired;

  /// Validation: zero or negative amount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero'**
  String get entryErrorAmountNotPositive;

  /// Validation: no account.
  ///
  /// In en, this message translates to:
  /// **'Choose an account'**
  String get entryErrorAccountRequired;

  /// Validation: note too long.
  ///
  /// In en, this message translates to:
  /// **'Keep the note under 500 characters'**
  String get entryErrorNoteTooLong;

  /// Saving to an account that no longer exists.
  ///
  /// In en, this message translates to:
  /// **'That account was removed. Choose another.'**
  String get entryErrorAccountMissing;

  /// Entry form when there are no accounts.
  ///
  /// In en, this message translates to:
  /// **'Add an account first'**
  String get entryNoAccountsTitle;

  /// Entry form when there are no accounts.
  ///
  /// In en, this message translates to:
  /// **'Every entry comes out of or goes into an account, like Cash or JazzCash.'**
  String get entryNoAccountsBody;

  /// Transfer: account the money leaves.
  ///
  /// In en, this message translates to:
  /// **'From account'**
  String get entryFromAccountLabel;

  /// Transfer: account the money goes into.
  ///
  /// In en, this message translates to:
  /// **'To account'**
  String get entryToAccountLabel;

  /// Validation: transfer has no destination.
  ///
  /// In en, this message translates to:
  /// **'Choose where the money goes'**
  String get entryErrorToAccountRequired;

  /// Validation: transfer to the same account.
  ///
  /// In en, this message translates to:
  /// **'Choose two different accounts'**
  String get entryErrorSameAccount;

  /// Transfer between accounts in different currencies.
  ///
  /// In en, this message translates to:
  /// **'Both accounts must use the same currency'**
  String get entryErrorCurrencyDiffers;

  /// Transfer chosen with only one account.
  ///
  /// In en, this message translates to:
  /// **'Add a second account to move money between them.'**
  String get entryTransferNeedsTwo;

  /// Home menu item that opens the list of entries.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get homeMenuActivity;

  /// Title of the entries list.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activityTitle;

  /// Empty entries list title.
  ///
  /// In en, this message translates to:
  /// **'No entries yet'**
  String get activityEmptyTitle;

  /// Empty entries list body.
  ///
  /// In en, this message translates to:
  /// **'Your expenses, income and transfers will show here.'**
  String get activityEmptyBody;

  /// Title of a transfer row: source and destination account names.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String activityTransfer(String from, String to);

  /// Screen-reader label for an entry row.
  ///
  /// In en, this message translates to:
  /// **'{title}, {amount}, {account}'**
  String activityRowSemantics(String title, String amount, String account);

  /// Title of the form when editing an entry.
  ///
  /// In en, this message translates to:
  /// **'Edit entry'**
  String get entryEditTitle;

  /// Delete button (tooltip) on the edit form.
  ///
  /// In en, this message translates to:
  /// **'Delete entry'**
  String get entryDelete;

  /// Snackbar after deleting an entry.
  ///
  /// In en, this message translates to:
  /// **'Entry deleted'**
  String get entryDeleted;

  /// Snackbar after editing an entry.
  ///
  /// In en, this message translates to:
  /// **'Changes saved'**
  String get entryChangesSaved;

  /// Optional person, shop or place.
  ///
  /// In en, this message translates to:
  /// **'Who or where (optional)'**
  String get entryCounterpartyLabel;

  /// Optional tags field.
  ///
  /// In en, this message translates to:
  /// **'Tags (optional)'**
  String get entryTagsLabel;

  /// Help under the tags field.
  ///
  /// In en, this message translates to:
  /// **'Separate with commas, like eid, school'**
  String get entryTagsHelp;

  /// Screen-reader label for removing a tag chip.
  ///
  /// In en, this message translates to:
  /// **'Remove tag {tag}'**
  String entryTagRemove(String tag);

  /// Validation: too many tags.
  ///
  /// In en, this message translates to:
  /// **'Use up to 10 tags'**
  String get entryErrorTooManyTags;

  /// Validation: a tag is too long.
  ///
  /// In en, this message translates to:
  /// **'Keep each tag under 30 characters'**
  String get entryErrorTagTooLong;

  /// Validation: who/where too long.
  ///
  /// In en, this message translates to:
  /// **'Keep this under 100 characters'**
  String get entryErrorCounterpartyTooLong;

  /// Editing an entry that no longer exists.
  ///
  /// In en, this message translates to:
  /// **'This entry was removed.'**
  String get entryErrorNotFound;

  /// Search field hint on the entries list.
  ///
  /// In en, this message translates to:
  /// **'Search notes, places, tags, categories'**
  String get activitySearchHint;

  /// Button that clears the search text.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get activitySearchClear;

  /// Button that opens the filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get activityFilters;

  /// Filters button label when some are on.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Filters, 1 on} other{Filters, {count} on}}'**
  String activityFiltersCount(int count);

  /// Removes all filters but keeps the search text.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get activityClearFilters;

  /// No search results.
  ///
  /// In en, this message translates to:
  /// **'No entries match'**
  String get activityNoMatchesTitle;

  /// No search results.
  ///
  /// In en, this message translates to:
  /// **'Try other words or fewer filters.'**
  String get activityNoMatchesBody;

  /// Shown when the results hit the limit.
  ///
  /// In en, this message translates to:
  /// **'Showing the latest 200. Narrow the search to see older entries.'**
  String get activityShowingLatest;

  /// Filter section: entry type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get filterTypeLabel;

  /// Date filter: no limit.
  ///
  /// In en, this message translates to:
  /// **'Any time'**
  String get filterDateAny;

  /// Date filter preset.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get filterThisMonth;

  /// Date filter preset.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get filterLastMonth;

  /// Date filter: pick a range.
  ///
  /// In en, this message translates to:
  /// **'Choose dates'**
  String get filterCustomRange;

  /// Filter section: categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get filterCategoriesLabel;

  /// Filter section: payment methods.
  ///
  /// In en, this message translates to:
  /// **'Payment methods'**
  String get filterMethodsLabel;

  /// Minimum amount field.
  ///
  /// In en, this message translates to:
  /// **'At least'**
  String get filterAmountMin;

  /// Maximum amount field.
  ///
  /// In en, this message translates to:
  /// **'At most'**
  String get filterAmountMax;

  /// Tag filter field.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get filterTagLabel;

  /// Applies the filters.
  ///
  /// In en, this message translates to:
  /// **'Show results'**
  String get filterShowResults;

  /// Clears every filter in the sheet.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get filterClearAll;

  /// Title of the quick-add screen.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get quickAddTitle;

  /// Opens the full entry form instead.
  ///
  /// In en, this message translates to:
  /// **'More details'**
  String get quickAddMoreDetails;

  /// Keypad backspace (screen reader).
  ///
  /// In en, this message translates to:
  /// **'Delete last digit'**
  String get quickAddBackspace;

  /// Keypad decimal point (screen reader).
  ///
  /// In en, this message translates to:
  /// **'Decimal point'**
  String get quickAddDecimal;

  /// Screen-reader label for the typed amount.
  ///
  /// In en, this message translates to:
  /// **'Amount {amount}'**
  String quickAddAmountSemantics(String amount);

  /// Chip that opens the note field.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get quickAddNoteHint;

  /// Heading over one-tap repeat entries suggested from history.
  ///
  /// In en, this message translates to:
  /// **'Your usual'**
  String get quickAddFavouritesLabel;

  /// A one-tap repeat entry, e.g. "Chai Rs 150".
  ///
  /// In en, this message translates to:
  /// **'{label} {amount}'**
  String quickAddFavourite(String label, String amount);

  /// Screen-reader label for a one-tap repeat entry.
  ///
  /// In en, this message translates to:
  /// **'Add {label}, {amount}, again now'**
  String quickAddFavouriteSemantics(String label, String amount);

  /// Payment method picker: other, with a name the person types.
  ///
  /// In en, this message translates to:
  /// **'Other, type a name'**
  String get entryMethodOtherNamed;

  /// Dialog title for an own payment method name.
  ///
  /// In en, this message translates to:
  /// **'Name this payment method'**
  String get entryMethodNameTitle;

  /// Hint in the own payment method name field.
  ///
  /// In en, this message translates to:
  /// **'For example: Meezan app'**
  String get entryMethodNameHint;

  /// Confirms the own payment method name.
  ///
  /// In en, this message translates to:
  /// **'Use this name'**
  String get entryMethodNameSave;

  /// Validation: own method name too long.
  ///
  /// In en, this message translates to:
  /// **'Keep the name under 40 characters'**
  String get entryErrorMethodLabelTooLong;

  /// One-line entry field on quick add.
  ///
  /// In en, this message translates to:
  /// **'Or type it: chai 150 jazzcash'**
  String get quickAddLineHint;

  /// Label of the one-line entry field.
  ///
  /// In en, this message translates to:
  /// **'Type an entry'**
  String get quickAddLineLabel;

  /// Reminder card asking to check a balance.
  ///
  /// In en, this message translates to:
  /// **'Is this still right?'**
  String get reconcileCardTitle;

  /// Reminder card body.
  ///
  /// In en, this message translates to:
  /// **'Your {account} in the app is {amount}.'**
  String reconcileCardBody(String account, String amount);

  /// Confirms the balance without changes.
  ///
  /// In en, this message translates to:
  /// **'Yes, it\'s right'**
  String get reconcileYes;

  /// Opens the balance check to enter the real amount.
  ///
  /// In en, this message translates to:
  /// **'No, fix it'**
  String get reconcileFix;

  /// Title and button for checking an account balance.
  ///
  /// In en, this message translates to:
  /// **'Check balance'**
  String get reconcileTitle;

  /// The balance the app has.
  ///
  /// In en, this message translates to:
  /// **'In the app: {amount}'**
  String reconcileInApp(String amount);

  /// Field for the real balance.
  ///
  /// In en, this message translates to:
  /// **'Actual balance now'**
  String get reconcileActualLabel;

  /// Explains what saving a balance check does.
  ///
  /// In en, this message translates to:
  /// **'If it differs, one adjustment is added for the difference. Your past entries stay as they are.'**
  String get reconcileHelp;

  /// Saves the balance check.
  ///
  /// In en, this message translates to:
  /// **'Save balance'**
  String get reconcileSave;

  /// Snackbar when the balance was already right.
  ///
  /// In en, this message translates to:
  /// **'Balance confirmed'**
  String get reconcileConfirmed;

  /// Snackbar after an adjustment.
  ///
  /// In en, this message translates to:
  /// **'Balance adjusted by {amount}'**
  String reconcileAdjusted(String amount);

  /// Title of an adjustment entry.
  ///
  /// In en, this message translates to:
  /// **'Balance adjustment'**
  String get activityAdjustment;

  /// Action on an adjustment entry.
  ///
  /// In en, this message translates to:
  /// **'Delete this adjustment'**
  String get activityDeleteAdjustment;

  /// Quick add chip that copies yesterday's expenses.
  ///
  /// In en, this message translates to:
  /// **'Same as yesterday'**
  String get sameAsYesterday;

  /// Sheet title.
  ///
  /// In en, this message translates to:
  /// **'Yesterday\'s expenses'**
  String get sameAsYesterdayTitle;

  /// Sheet help text.
  ///
  /// In en, this message translates to:
  /// **'Untick any you don\'t want to add for today.'**
  String get sameAsYesterdayBody;

  /// Button that adds the ticked entries.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing to add} =1{Add 1 entry} other{Add {count} entries}}'**
  String sameAsYesterdayAdd(int count);

  /// Snackbar after adding them.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry added} other{{count} entries added}}'**
  String sameAsYesterdayAdded(int count);

  /// Home menu item that opens budgets.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get homeMenuBudgets;

  /// Title of the budgets screen.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get budgetsTitle;

  /// Empty budgets title.
  ///
  /// In en, this message translates to:
  /// **'Plan this month\'s spending'**
  String get budgetsEmptyTitle;

  /// Empty budgets body.
  ///
  /// In en, this message translates to:
  /// **'Set a monthly total, then add limits for the categories you want to watch.'**
  String get budgetsEmptyBody;

  /// Button to set the month total budget.
  ///
  /// In en, this message translates to:
  /// **'Set a monthly budget'**
  String get budgetsSetTotal;

  /// Name of the month total budget.
  ///
  /// In en, this message translates to:
  /// **'Monthly total'**
  String get budgetsTotalName;

  /// What the total budget counts.
  ///
  /// In en, this message translates to:
  /// **'Counts all expenses except money you saved.'**
  String get budgetsTotalHelp;

  /// Heading for category budgets.
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get budgetsByCategory;

  /// Button to add a category budget.
  ///
  /// In en, this message translates to:
  /// **'Add category budget'**
  String get budgetsAddCategory;

  /// Spent of the budget.
  ///
  /// In en, this message translates to:
  /// **'{spent} of {limit}'**
  String budgetsSpentOf(String spent, String limit);

  /// Budget remaining (under 80%).
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String budgetsLeft(String amount);

  /// Budget 80-100% used.
  ///
  /// In en, this message translates to:
  /// **'{percent}% used, {amount} left'**
  String budgetsNear(int percent, String amount);

  /// Budget exceeded.
  ///
  /// In en, this message translates to:
  /// **'Over by {amount}'**
  String budgetsOver(String amount);

  /// Screen-reader label of a budget card.
  ///
  /// In en, this message translates to:
  /// **'{name}, {spent} of {limit}, {status}'**
  String budgetsCardSemantics(String name, String spent, String limit, String status);

  /// Budget amount field.
  ///
  /// In en, this message translates to:
  /// **'Budget for each month'**
  String get budgetsAmountLabel;

  /// Explains how a budget repeats.
  ///
  /// In en, this message translates to:
  /// **'Repeats every month until you change it. Earlier months stay as they were.'**
  String get budgetsAmountHelp;

  /// Saves a budget.
  ///
  /// In en, this message translates to:
  /// **'Save budget'**
  String get budgetsSave;

  /// Removes a budget from this month on.
  ///
  /// In en, this message translates to:
  /// **'Remove budget'**
  String get budgetsRemove;

  /// Snackbar after saving a budget.
  ///
  /// In en, this message translates to:
  /// **'Budget saved'**
  String get budgetsSaved;

  /// Snackbar after removing a budget.
  ///
  /// In en, this message translates to:
  /// **'Budget removed'**
  String get budgetsRemoved;

  /// Shown after saving an expense that brings a budget to 80-100%.
  ///
  /// In en, this message translates to:
  /// **'{name}: {percent}% of this month\'s budget used'**
  String budgetNearMessage(String name, int percent);

  /// Shown after saving an expense that goes over a budget.
  ///
  /// In en, this message translates to:
  /// **'{name}: over this month\'s budget by {amount}'**
  String budgetOverMessage(String name, String amount);

  /// This month income on Home.
  ///
  /// In en, this message translates to:
  /// **'Money in'**
  String get homeMoneyIn;

  /// This month expenses on Home.
  ///
  /// In en, this message translates to:
  /// **'Money out'**
  String get homeMoneyOut;

  /// Home budget section when there is none.
  ///
  /// In en, this message translates to:
  /// **'No budget for this month yet'**
  String get homeBudgetNone;

  /// Home: category budgets at 80% or more.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 category is near or over its budget} other{{count} categories are near or over their budgets}}'**
  String homeBudgetAlerts(int count);

  /// Heading for the latest entries on Home.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get homeRecent;

  /// Opens the full entries list.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get homeSeeAll;

  /// Screen-reader hint on the total balance.
  ///
  /// In en, this message translates to:
  /// **'Open accounts'**
  String get homeOpenAccounts;

  /// Home menu item that opens Insights.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get homeMenuInsights;

  /// Title of the Insights screen.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get insightsTitle;

  /// Period length choice.
  ///
  /// In en, this message translates to:
  /// **'{span, select, week{Week} month{Month} quarter{Quarter} year{Year} other{Period}}'**
  String insightsSpan(String span);

  /// Button: show the previous period.
  ///
  /// In en, this message translates to:
  /// **'Previous period'**
  String get insightsPrevious;

  /// Button: show the next period.
  ///
  /// In en, this message translates to:
  /// **'Next period'**
  String get insightsNext;

  /// Shown when a period has no expenses.
  ///
  /// In en, this message translates to:
  /// **'No spending in this period'**
  String get insightsEmpty;

  /// Card: spent vs saved vs given.
  ///
  /// In en, this message translates to:
  /// **'Spent, saved and given'**
  String get insightsSplitTitle;

  /// Purpose names in Insights.
  ///
  /// In en, this message translates to:
  /// **'{purpose, select, spend{Spent} save{Saved} give{Given} other{Spent}}'**
  String insightsPurpose(String purpose);

  /// Smaller categories folded together.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get insightsOther;

  /// Card: top places and notes.
  ///
  /// In en, this message translates to:
  /// **'Where money goes most often'**
  String get insightsTopPlaces;

  /// Rank by amount.
  ///
  /// In en, this message translates to:
  /// **'By amount'**
  String get insightsByAmount;

  /// Rank by number of entries.
  ///
  /// In en, this message translates to:
  /// **'By how often'**
  String get insightsByCount;

  /// How many entries.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 time} other{{count} times}}'**
  String insightsTimes(int count);

  /// Card: income vs expense over time.
  ///
  /// In en, this message translates to:
  /// **'Money in and out'**
  String get insightsTrend;

  /// Screen-reader label of a trend group.
  ///
  /// In en, this message translates to:
  /// **'{label}: in {income}, out {expense}'**
  String insightsTrendSemantics(String label, String income, String expense);

  /// Card: spending by payment method.
  ///
  /// In en, this message translates to:
  /// **'By payment method'**
  String get insightsByMethod;

  /// Screen-reader label of a ranked row.
  ///
  /// In en, this message translates to:
  /// **'{name}, {amount}, {percent}%'**
  String insightsRowSemantics(String name, String amount, int percent);

  /// Home menu item for the evening reminder.
  ///
  /// In en, this message translates to:
  /// **'Evening reminder'**
  String get homeMenuReminder;

  /// Title of the reminder settings.
  ///
  /// In en, this message translates to:
  /// **'Evening reminder'**
  String get reminderTitle;

  /// Switch that turns the reminder on.
  ///
  /// In en, this message translates to:
  /// **'Remind me to add today\'s spending'**
  String get reminderSwitch;

  /// Reminder time row label.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get reminderTime;

  /// Explains the reminder.
  ///
  /// In en, this message translates to:
  /// **'A notification at this time each day. Tap it to open quick add. Nothing is sent anywhere.'**
  String get reminderHelp;

  /// When notification permission is refused.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for Home Ledger. Turn them on in your phone\'s settings.'**
  String get reminderPermissionDenied;

  /// The evening reminder notification title.
  ///
  /// In en, this message translates to:
  /// **'Any cash spending today?'**
  String get nudgeTitle;

  /// The evening reminder notification body.
  ///
  /// In en, this message translates to:
  /// **'Add it in a few seconds.'**
  String get nudgeBody;

  /// Android notification channel name.
  ///
  /// In en, this message translates to:
  /// **'Evening reminder'**
  String get nudgeChannel;

  /// App icon long-press shortcut.
  ///
  /// In en, this message translates to:
  /// **'Add cash expense'**
  String get shortcutAddExpense;

  /// App icon long-press shortcut: income such as Eidi.
  ///
  /// In en, this message translates to:
  /// **'Add Eidi'**
  String get shortcutAddEidi;

  /// Home menu item for export and backup.
  ///
  /// In en, this message translates to:
  /// **'Export and backup'**
  String get homeMenuBackup;

  /// Title of the export and backup screen.
  ///
  /// In en, this message translates to:
  /// **'Export and backup'**
  String get backupTitle;

  /// Section heading.
  ///
  /// In en, this message translates to:
  /// **'Export entries (CSV)'**
  String get exportHeading;

  /// Explains the CSV export.
  ///
  /// In en, this message translates to:
  /// **'Opens in Excel or Google Sheets. You choose where to send it.'**
  String get exportHelp;

  /// Export period choice.
  ///
  /// In en, this message translates to:
  /// **'{period, select, thisMonth{This month} lastMonth{Last month} thisYear{This year} all{Everything} other{Everything}}'**
  String exportPeriod(String period);

  /// Creates the CSV and opens the share sheet.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportButton;

  /// Nothing to export.
  ///
  /// In en, this message translates to:
  /// **'No entries in this period'**
  String get exportNothing;

  /// CSV column headers, separated by | (keep 12 columns in this order).
  ///
  /// In en, this message translates to:
  /// **'Date|Type|Amount|Currency|Account|To account|Category|Payment method|Purpose|Note|Who or where|Tags'**
  String get csvHeader;

  /// Section heading.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backupHeading;

  /// Explains the backup.
  ///
  /// In en, this message translates to:
  /// **'Saves everything on this phone to one file. Keep it somewhere safe, like Google Drive. It isn\'t encrypted, so don\'t share it with others.'**
  String get backupHelp;

  /// Creates the backup file and opens the share sheet.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get backupButton;

  /// Backup failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t make the backup. Try again.'**
  String get backupFailed;

  /// Picks a backup file to restore.
  ///
  /// In en, this message translates to:
  /// **'Restore from a backup'**
  String get restoreButton;

  /// Confirmation dialog title.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup?'**
  String get restoreConfirmTitle;

  /// Confirmation dialog body.
  ///
  /// In en, this message translates to:
  /// **'Entries in the backup are added back. Nothing on this phone is deleted, and entries you added since stay.'**
  String get restoreConfirmBody;

  /// Confirms the restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreConfirm;

  /// After a restore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Backup restored. Nothing new to add.} =1{Backup restored: 1 entry added or updated.} other{Backup restored: {count} entries added or updated.}}'**
  String restoreDone(int count);

  /// Restore refused: wrong file.
  ///
  /// In en, this message translates to:
  /// **'That file isn\'t a Home Ledger backup.'**
  String get restoreErrorNotBackup;

  /// Restore refused: newer backup.
  ///
  /// In en, this message translates to:
  /// **'This backup is from a newer version of the app. Update the app, then try again.'**
  String get restoreErrorNewer;

  /// Restore refused: other account.
  ///
  /// In en, this message translates to:
  /// **'This backup belongs to a different account.'**
  String get restoreErrorOtherAccount;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'ur'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ur':
      return AppLocalizationsUr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
