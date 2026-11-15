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
