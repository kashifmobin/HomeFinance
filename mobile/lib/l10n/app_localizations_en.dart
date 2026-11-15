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
}
